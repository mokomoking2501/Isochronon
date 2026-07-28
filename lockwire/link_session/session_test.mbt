///|
fn test_instant(
  domain : @clock.DomainId,
  ns : Int64,
) -> @clock.Instant[@clock.SimTruth] {
  @clock.Instant::new(domain~, ns~)
}

///|
fn test_envelope(
  payload? : Bytes = [1, 2, 3],
) -> EthernetEnvelope raise SessionError {
  EthernetEnvelope::new(
    source_mac=[0x02, 0, 0, 0, 0, 1],
    destination_mac=[0x02, 0, 0, 0, 0, 2],
    ether_type=0x88b5,
    payload~,
  )
}

///|
fn test_epoch_config(
  domain : @clock.DomainId,
  epoch_value? : Int64 = 1L,
  pipeline? : DecoratorPipeline = DecoratorPipeline::plain(),
  fault_plan? : FaultPlanBinding,
  execution? : RunExecution = OfflineRun,
  backend_id? : String = "",
  endpoint? : String = "",
) -> RunEpochConfig[@clock.SimTruth] raise SessionError {
  let epoch_id = EpochId::new(epoch_value)
  let started_at = test_instant(domain, 100L)
  let resource_budget = RunResourceBudget::new(max_leases=4, max_in_flight=2)
  match fault_plan {
    Some(value) =>
      RunEpochConfig::new(
        epoch_id~,
        seed=42,
        started_at~,
        decorator_pipeline=pipeline,
        fault_plan=value,
        recording_policy=DigestOnly,
        resource_budget~,
        execution~,
        backend_id~,
        endpoint~,
      )
    None =>
      RunEpochConfig::new(
        epoch_id~,
        seed=42,
        started_at~,
        decorator_pipeline=pipeline,
        recording_policy=DigestOnly,
        resource_budget~,
        execution~,
        backend_id~,
        endpoint~,
      )
  }
}

///|
fn test_context(
  domain : @clock.DomainId,
  epoch_value? : Int64 = 1L,
  sequence? : Int64 = 1L,
  logical_ns? : Int64 = 100L,
) -> OperationContext[@clock.SimTruth] raise SessionError {
  OperationContext::new(
    epoch_id=EpochId::new(epoch_value),
    task_id=TaskId::new(1),
    channel_id=@core.ChannelId(7),
    logical_time=test_instant(domain, logical_ns),
    local_sequence=sequence,
  )
}

///|
fn begin_test_epoch(
  session : LinkSession[EthernetEnvelope, @clock.SimTruth],
  domain : @clock.DomainId,
  config? : RunEpochConfig[@clock.SimTruth],
) -> RunEpoch[@clock.SimTruth] raise SessionError {
  let config = match config {
    Some(value) => value
    None => test_epoch_config(domain)
  }
  session.begin_epoch(
    config,
    CapabilityRequirements::minimum(Ethernet),
    CapabilityEvidence::new(
      capability_digest=session.capabilities().digest(),
      level=Declared,
      provenance="unit-test",
    ),
    RunAuthorization::offline(),
  )
}

///|
test "tx lease follows consuming lifecycle and drains" {
  let domain = @clock.DomainId::new(name="sim")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let epoch = begin_test_epoch(session, domain)
  let lease = session.acquire_tx(epoch, MaterializedBytes)
  assert_eq(session.lease_copy_path(epoch, lease), MaterializedBytes)
  session.write_tx(epoch, lease, test_envelope())
  let submitted = session.submit_tx(epoch, lease, test_context(domain))
  let stale_submit : Result[SubmittedFrame[EthernetEnvelope], Error] = Result::Ok(
    session.submit_tx(epoch, lease, test_context(domain, sequence=2L)),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(stale_submit is Err(SessionError::InvalidLifecycle(_)))
  session.complete_tx(epoch, submitted)
  let stale_complete : Result[Unit, Error] = Result::Ok(
    session.complete_tx(epoch, submitted),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(stale_complete is Err(SessionError::InvalidLifecycle(_)))
  let completion = session.drain(
    epoch,
    Deadline::at(test_instant(domain, 200L)),
  )
  let report = completion.report()
  assert_eq(report.disposition(), Drained)
  assert_eq(report.acquired_lease_count(), 1)
  assert_eq(report.reclaimed_lease_count(), 1)
  assert_true(report.all_resources_reclaimed())
  assert_true(!report.transcript_complete_claim())
}

///|
test "unsubmitted tx lease can be reclaimed exactly once" {
  let domain = @clock.DomainId::new(name="sim")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let epoch = begin_test_epoch(session, domain)
  let lease = session.acquire_tx(epoch, MaterializedBytes)
  session.release_tx(epoch, lease)
  let duplicate : Result[Unit, Error] = Result::Ok(
    session.release_tx(epoch, lease),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(duplicate is Err(SessionError::InvalidLifecycle(_)))
  let report = session
    .drain(epoch, Deadline::at(test_instant(domain, 200L)))
    .report()
  assert_true(report.all_resources_reclaimed())
}

///|
test "typed envelope family cannot cross session capability" {
  let domain = @clock.DomainId::new(name="sim")
  let capabilities = test_capabilities(domain)
  let session : LinkSession[CanEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let epoch = session.begin_epoch(
    test_epoch_config(domain),
    CapabilityRequirements::minimum(Ethernet),
    CapabilityEvidence::new(
      capability_digest=capabilities.digest(),
      level=Declared,
      provenance="unit-test",
    ),
    RunAuthorization::offline(),
  )
  let lease = session.acquire_tx(epoch, MaterializedBytes)
  let wrong_family : Result[Unit, Error] = Result::Ok(
    session.write_tx(
      epoch,
      lease,
      CanEnvelope::new(
        arbitration_id=0x123,
        extended=false,
        remote=false,
        fd=false,
        dlc=1,
        payload=[1],
      ),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(wrong_family is Err(SessionError::InvalidEnvelope(_)))
  session.release_tx(epoch, lease)
  ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
}

///|
test "single receive pump orders rx by deadline and releases leases" {
  let domain = @clock.DomainId::new(name="sim")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let epoch = begin_test_epoch(session, domain)
  let pump = session.open_receive_pump(epoch, TaskId::new(9))
  let duplicate_pump : Result[ReceivePump[@clock.SimTruth], Error] = Result::Ok(
    session.open_receive_pump(epoch, TaskId::new(10)),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(duplicate_pump is Err(SessionError::InvalidLifecycle(_)))
  let foreign_consumer : Result[FrameLease[EthernetEnvelope], Error] = Result::Ok(
    session.poll_rx(
      epoch,
      pump,
      TaskId::new(10),
      Deadline::at(test_instant(domain, 150L)),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(foreign_consumer is Err(SessionError::InvalidLifecycle(_)))
  session.stage_rx(
    epoch,
    test_envelope(payload=[9]),
    MaterializedBytes,
    test_context(domain),
    test_instant(domain, 150L),
  )
  let too_early : Result[FrameLease[EthernetEnvelope], Error] = Result::Ok(
    session.poll_rx(
      epoch,
      pump,
      TaskId::new(9),
      Deadline::at(test_instant(domain, 149L)),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(too_early is Err(SessionError::DeadlineExceeded))
  let lease = session.poll_rx(
    epoch,
    pump,
    TaskId::new(9),
    Deadline::at(test_instant(domain, 150L)),
  )
  guard lease.event_id() is Some(receive_event) else {
    fail("RX lease must expose its event id")
  }
  assert_eq(receive_event.value(), 1L)
  assert_eq(session.read_rx(epoch, lease).payload()[0].to_int(), 9)
  session.release_rx(epoch, lease)
  let duplicate_release : Result[Unit, Error] = Result::Ok(
    session.release_rx(epoch, lease),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(duplicate_release is Err(SessionError::InvalidLifecycle(_)))
  assert_true(
    session
    .drain(epoch, Deadline::at(test_instant(domain, 200L)))
    .report()
    .all_resources_reclaimed(),
  )
}

///|
test "rx ordering follows task order instead of staging race" {
  let domain = @clock.DomainId::new(name="sim")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let epoch = begin_test_epoch(session, domain)
  let pump_task = TaskId::new(9)
  let pump = session.open_receive_pump(epoch, pump_task)
  let task_two = OperationContext::new(
    epoch_id=EpochId::new(1L),
    task_id=TaskId::new(2),
    channel_id=@core.ChannelId(7),
    logical_time=test_instant(domain, 110L),
    local_sequence=1L,
  )
  let task_one = OperationContext::new(
    epoch_id=EpochId::new(1L),
    task_id=TaskId::new(1),
    channel_id=@core.ChannelId(7),
    logical_time=test_instant(domain, 110L),
    local_sequence=1L,
  )
  session.stage_rx(
    epoch,
    test_envelope(payload=[2]),
    MaterializedBytes,
    task_two,
    test_instant(domain, 120L),
  )
  session.stage_rx(
    epoch,
    test_envelope(payload=[1]),
    MaterializedBytes,
    task_one,
    test_instant(domain, 120L),
  )
  let first = session.poll_rx(
    epoch,
    pump,
    pump_task,
    Deadline::at(test_instant(domain, 120L)),
  )
  assert_eq(session.read_rx(epoch, first).payload()[0].to_int(), 1)
  session.release_rx(epoch, first)
  let second = session.poll_rx(
    epoch,
    pump,
    pump_task,
    Deadline::at(test_instant(domain, 120L)),
  )
  assert_eq(session.read_rx(epoch, second).payload()[0].to_int(), 2)
  session.release_rx(epoch, second)
  ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
}

///|
test "one active epoch rejects foreign and stale handles" {
  let domain = @clock.DomainId::new(name="sim")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let first = begin_test_epoch(session, domain)
  let second_attempt : Result[RunEpoch[@clock.SimTruth], Error] = Result::Ok(
    begin_test_epoch(
      session,
      domain,
      config=test_epoch_config(domain, epoch_value=2L),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(second_attempt is Err(SessionError::InvalidLifecycle(_)))
  ignore(session.drain(first, Deadline::at(test_instant(domain, 200L))))
  let second = begin_test_epoch(
    session,
    domain,
    config=test_epoch_config(domain, epoch_value=2L),
  )
  let stale : Result[FrameLease[EthernetEnvelope], Error] = Result::Ok(
    session.acquire_tx(first, MaterializedBytes),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(stale is Err(SessionError::InvalidLifecycle(_)))
  ignore(session.drain(second, Deadline::at(test_instant(domain, 200L))))
}

///|
test "parent event must belong to the active epoch" {
  let domain = @clock.DomainId::new(name="sim")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let first_epoch = begin_test_epoch(session, domain)
  let first_lease = session.acquire_tx(first_epoch, MaterializedBytes)
  session.write_tx(first_epoch, first_lease, test_envelope())
  let first_event = session.submit_tx(
    first_epoch,
    first_lease,
    test_context(domain),
  )
  session.complete_tx(first_epoch, first_event)
  ignore(session.drain(first_epoch, Deadline::at(test_instant(domain, 200L))))
  let second_epoch = begin_test_epoch(
    session,
    domain,
    config=test_epoch_config(domain, epoch_value=1L),
  )
  let current_lease = session.acquire_tx(second_epoch, MaterializedBytes)
  session.write_tx(second_epoch, current_lease, test_envelope())
  let current_event = session.submit_tx(
    second_epoch,
    current_lease,
    test_context(domain),
  )
  assert_eq(current_event.event_id().value(), first_event.event_id().value())
  session.complete_tx(second_epoch, current_event)
  let stale_lease = session.acquire_tx(second_epoch, MaterializedBytes)
  session.write_tx(second_epoch, stale_lease, test_envelope())
  let stale_parent = OperationContext::new(
    epoch_id=EpochId::new(1L),
    task_id=TaskId::new(1),
    channel_id=@core.ChannelId(7),
    logical_time=test_instant(domain, 110L),
    local_sequence=2L,
    parent_event_id=first_event.event_id(),
  )
  let rejected : Result[SubmittedFrame[EthernetEnvelope], Error] = Result::Ok(
    session.submit_tx(second_epoch, stale_lease, stale_parent),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(rejected is Err(SessionError::InvalidOrdering(_)))
  session.release_tx(second_epoch, stale_lease)
  ignore(session.drain(second_epoch, Deadline::at(test_instant(domain, 200L))))
}

///|
test "operation context ordering is exact per task and channel" {
  let domain = @clock.DomainId::new(name="sim")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let epoch = begin_test_epoch(session, domain)
  let first = session.acquire_tx(epoch, MaterializedBytes)
  session.write_tx(epoch, first, test_envelope())
  let skipped : Result[SubmittedFrame[EthernetEnvelope], Error] = Result::Ok(
    session.submit_tx(
      epoch,
      first,
      test_context(domain, sequence=2L, logical_ns=110L),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(skipped is Err(SessionError::InvalidOrdering(_)))
  let submitted = session.submit_tx(
    epoch,
    first,
    test_context(domain, logical_ns=110L),
  )
  assert_eq(submitted.event_id().value(), 1L)
  session.complete_tx(epoch, submitted)
  let causal_lease = session.acquire_tx(epoch, MaterializedBytes)
  session.write_tx(epoch, causal_lease, test_envelope())
  let before_parent = OperationContext::new(
    epoch_id=EpochId::new(1L),
    task_id=TaskId::new(2),
    channel_id=@core.ChannelId(7),
    logical_time=test_instant(domain, 109L),
    local_sequence=1L,
    parent_event_id=submitted.event_id(),
  )
  let causal_error : Result[SubmittedFrame[EthernetEnvelope], Error] = Result::Ok(
    session.submit_tx(epoch, causal_lease, before_parent),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(causal_error is Err(SessionError::InvalidOrdering(_)))
  session.release_tx(epoch, causal_lease)
  let second = session.acquire_tx(epoch, MaterializedBytes)
  session.write_tx(epoch, second, test_envelope())
  let reused : Result[SubmittedFrame[EthernetEnvelope], Error] = Result::Ok(
    session.submit_tx(epoch, second, test_context(domain, logical_ns=111L)),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(reused is Err(SessionError::InvalidOrdering(_)))
  let regressed = OperationContext::new(
    epoch_id=EpochId::new(1L),
    task_id=TaskId::new(1),
    channel_id=@core.ChannelId(7),
    logical_time=test_instant(domain, 109L),
    local_sequence=2L,
    parent_event_id=submitted.event_id(),
  )
  let backward : Result[SubmittedFrame[EthernetEnvelope], Error] = Result::Ok(
    session.submit_tx(epoch, second, regressed),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(backward is Err(SessionError::InvalidOrdering(_)))
  let caused = OperationContext::new(
    epoch_id=EpochId::new(1L),
    task_id=TaskId::new(1),
    channel_id=@core.ChannelId(7),
    logical_time=test_instant(domain, 111L),
    local_sequence=2L,
    parent_event_id=submitted.event_id(),
  )
  let second_submitted = session.submit_tx(epoch, second, caused)
  assert_eq(second_submitted.event_id().value(), 2L)
  session.complete_tx(epoch, second_submitted)
  ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
}

///|
test "deadline and operation context enforce runtime clock domain" {
  let domain = @clock.DomainId::new(name="sim")
  let other = @clock.DomainId::new(name="other")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let epoch = begin_test_epoch(session, domain)
  let lease = session.acquire_tx(epoch, MaterializedBytes)
  session.write_tx(epoch, lease, test_envelope())
  let wrong_context : Result[SubmittedFrame[EthernetEnvelope], Error] = Result::Ok(
    session.submit_tx(epoch, lease, test_context(other)),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(wrong_context is Err(SessionError::ClockDomainMismatch(_, _)))
  session.release_tx(epoch, lease)
  let wrong_deadline : Result[DrainCompletion, Error] = Result::Ok(
    session.drain(epoch, Deadline::at(test_instant(other, 200L))),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(wrong_deadline is Err(SessionError::ClockDomainMismatch(_, _)))
  ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
}

///|
test "rx ready time and channel identity fail closed" {
  let domain = @clock.DomainId::new(name="sim")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let epoch = begin_test_epoch(session, domain)
  let before_epoch : Result[Unit, Error] = Result::Ok(
    session.stage_rx(
      epoch,
      test_envelope(),
      MaterializedBytes,
      test_context(domain),
      test_instant(domain, 99L),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(before_epoch is Err(SessionError::InvalidOrdering(_)))
  let before_context : Result[Unit, Error] = Result::Ok(
    session.stage_rx(
      epoch,
      test_envelope(),
      MaterializedBytes,
      test_context(domain, logical_ns=110L),
      test_instant(domain, 109L),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(before_context is Err(SessionError::InvalidOrdering(_)))
  let invalid_channel : Result[OperationContext[@clock.SimTruth], Error] = Result::Ok(
    OperationContext::new(
      epoch_id=EpochId::new(1L),
      task_id=TaskId::new(1),
      channel_id=@core.ChannelId(-1),
      logical_time=test_instant(domain, 110L),
      local_sequence=1L,
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(invalid_channel is Err(SessionError::InvalidOrdering(_)))
  ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
}

///|
test "drain stops new input and resumes after resources return" {
  let domain = @clock.DomainId::new(name="sim")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let epoch = begin_test_epoch(session, domain)
  let lease = session.acquire_tx(epoch, MaterializedBytes)
  let pending : Result[DrainCompletion, Error] = Result::Ok(
    session.drain(epoch, Deadline::at(test_instant(domain, 200L))),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(pending is Err(SessionError::DeadlineExceeded))
  let rejected : Result[FrameLease[EthernetEnvelope], Error] = Result::Ok(
    session.acquire_tx(epoch, MaterializedBytes),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(rejected is Err(SessionError::InvalidLifecycle(_)))
  session.release_tx(epoch, lease)
  assert_true(
    session
    .drain(epoch, Deadline::at(test_instant(domain, 200L)))
    .report()
    .all_resources_reclaimed(),
  )
}

///|
test "abort reclaims tx and rx resources without transcript claim" {
  let domain = @clock.DomainId::new(name="sim")
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    test_capabilities(domain),
  )
  let epoch = begin_test_epoch(session, domain)
  let tx = session.acquire_tx(epoch, MaterializedBytes)
  session.write_tx(epoch, tx, test_envelope())
  ignore(session.submit_tx(epoch, tx, test_context(domain)))
  session.stage_rx(
    epoch,
    test_envelope(),
    MaterializedBytes,
    test_context(domain, sequence=2L),
    test_instant(domain, 120L),
  )
  let report = session.abort(epoch, Requested("test"))
  assert_eq(report.disposition(), Aborted)
  assert_eq(report.abort_reason(), Some(Requested("test")))
  assert_eq(report.outstanding_before_close(), 2)
  assert_eq(report.outstanding_after_close(), 0)
  assert_eq(report.incomplete_event_count(), 2)
  assert_eq(report.incomplete_event_at(0).unwrap().value(), 1L)
  assert_eq(report.incomplete_event_at(1).unwrap().value(), 2L)
  assert_eq(report.reclaimed_lease_count(), 2)
  assert_true(report.all_resources_reclaimed())
  assert_true(!report.transcript_complete_claim())
}

///|
test "negotiated digest and decorator order freeze into epoch config" {
  let domain = @clock.DomainId::new(name="sim")
  let capabilities = test_capabilities(domain)
  let requirements = CapabilityRequirements::minimum(Ethernet)
  let negotiated = match negotiate_capabilities(capabilities, requirements) {
    Ok(value) => value
    Err(_) => fail("expected negotiation")
  }
  let stages : Array[DecoratorKind] = [
    RecordingDecorator,
    FaultDecorator,
    SessionBackend,
  ]
  let pipeline = DecoratorPipeline::new(stages)
  stages[0] = FaultDecorator
  assert_eq(pipeline.stage_at(0), Some(RecordingDecorator))
  let first_binding = FaultPlanBinding::new(digest=FaultPlanDigest::new(90L), required_mechanisms=[
    Delay,
  ])
  let first_config = test_epoch_config(
    domain,
    pipeline~,
    fault_plan=first_binding,
  )
  let reverse = DecoratorPipeline::new([
    FaultDecorator,
    RecordingDecorator,
    SessionBackend,
  ])
  let second_config = test_epoch_config(
    domain,
    pipeline=reverse,
    fault_plan=first_binding,
  )
  assert_true(first_config.config_digest() != second_config.config_digest())
  let second_binding = FaultPlanBinding::new(digest=FaultPlanDigest::new(91L), required_mechanisms=[
    Delay,
  ])
  let fault_config = test_epoch_config(
    domain,
    pipeline~,
    fault_plan=second_binding,
  )
  assert_true(first_config.config_digest() != fault_config.config_digest())
  assert_eq(fault_config.fault_plan_digest(), Some(FaultPlanDigest::new(91L)))
  guard fault_config.fault_plan_binding() is Some(frozen_binding) else {
    fail("fault plan binding must freeze into Run Epoch config")
  }
  assert_eq(frozen_binding.required_mechanism_at(0), Some(Delay))
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let runtime_config = test_epoch_config(domain)
  let epoch = begin_test_epoch(session, domain, config=runtime_config)
  assert_eq(epoch.negotiated_capabilities_digest(), negotiated.digest())
  assert_eq(epoch.config_digest(), runtime_config.config_digest())
  ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
}

///|
test "fault decorator requires binding and negotiated mechanisms" {
  let domain = @clock.DomainId::new(name="sim")
  let missing_recording_decorator : Result[
    RunEpochConfig[@clock.SimTruth],
    Error,
  ] = Result::Ok(
    RunEpochConfig::new(
      epoch_id=EpochId::new(1L),
      seed=42,
      started_at=test_instant(domain, 100L),
      decorator_pipeline=DecoratorPipeline::plain(),
      recording_policy=Replayable,
      resource_budget=RunResourceBudget::new(max_leases=4, max_in_flight=2),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(
    missing_recording_decorator is Err(SessionError::InvalidLifecycle(_)),
  )
  let fault_pipeline = DecoratorPipeline::new([FaultDecorator, SessionBackend])
  let missing_binding : Result[RunEpochConfig[@clock.SimTruth], Error] = Result::Ok(
    RunEpochConfig::new(
      epoch_id=EpochId::new(1L),
      seed=42,
      started_at=test_instant(domain, 100L),
      decorator_pipeline=fault_pipeline,
      recording_policy=DigestOnly,
      resource_budget=RunResourceBudget::new(max_leases=4, max_in_flight=2),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(missing_binding is Err(SessionError::InvalidLifecycle(_)))
  let binding = FaultPlanBinding::new(digest=FaultPlanDigest::new(92L), required_mechanisms=[
    Delay,
  ])
  let config = test_epoch_config(
    domain,
    pipeline=fault_pipeline,
    fault_plan=binding,
  )
  let capabilities = test_capabilities(domain)
  let unnegotiated : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let rejected : Result[RunEpoch[@clock.SimTruth], Error] = Result::Ok(
    begin_test_epoch(unnegotiated, domain, config~),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(rejected is Err(SessionError::Unsupported(_)))
  let requirements = CapabilityRequirements::new(
    schema=capability_schema_v1(),
    family=Ethernet,
    minimum_frame_octets=1,
    minimum_leases=1,
    minimum_in_flight=1,
    required_truth_points=[ProtocolTx, ProtocolRx],
    allowed_recording_policies=[DigestOnly],
    required_fault_mechanisms=[Delay],
    required_copy_paths=[MaterializedBytes],
    require_monotonic=true,
    require_typed_deadline=true,
    require_seeded_ordering=true,
  )
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let epoch = session.begin_epoch(
    config,
    requirements,
    CapabilityEvidence::new(
      capability_digest=capabilities.digest(),
      level=Declared,
      provenance="unit-test",
    ),
    RunAuthorization::offline(),
  )
  ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
}

///|
test "evidence or authorization cannot substitute missing capability" {
  let domain = @clock.DomainId::new(name="sim")
  let capabilities = test_capabilities(domain)
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let live_requirements = CapabilityRequirements::new(
    schema=capability_schema_v1(),
    family=Ethernet,
    minimum_frame_octets=1,
    minimum_leases=1,
    minimum_in_flight=1,
    required_truth_points=[ProtocolTx, ProtocolRx],
    allowed_recording_policies=[DigestOnly],
    required_copy_paths=[MaterializedBytes],
    require_monotonic=true,
    require_typed_deadline=true,
    require_seeded_ordering=true,
    required_execution_class=LiveCapable,
  )
  let attempt : Result[RunEpoch[@clock.SimTruth], Error] = Result::Ok(
    session.begin_epoch(
      test_epoch_config(
        domain,
        execution=LiveRun,
        backend_id="test.live",
        endpoint="eth:test",
      ),
      live_requirements,
      CapabilityEvidence::new(
        capability_digest=capabilities.digest(),
        level=Verified,
        provenance="signed-lab-report",
      ),
      RunAuthorization::live_io(
        authorization_id="grant",
        endpoint="eth:test",
        issued_at_ns=90L,
        expires_at_ns=200L,
        nonce="n1",
      ),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(attempt is Err(SessionError::CapabilityMismatch(_)))
}

///|
test "family fault executor bindings are canonical frozen and config-digested" {
  let domain = @clock.DomainId::new(name="sim")
  let first = FamilyFaultExecutorBinding::new(
    extension_id="family.z",
    schema_version=1,
    capability_digest=901L,
  )
  let second = FamilyFaultExecutorBinding::new(
    extension_id="family.a",
    schema_version=2,
    capability_digest=902L,
  )
  let mutable_bindings = [first, second]
  let binding = FaultPlanBinding::new(
    digest=FaultPlanDigest::new(903L),
    required_mechanisms=[Drop],
    family_executors=mutable_bindings,
  )
  mutable_bindings[0] = FamilyFaultExecutorBinding::new(
    extension_id="mutated",
    schema_version=9,
    capability_digest=999L,
  )
  assert_eq(binding.family_executor_count(), 2)
  assert_eq(binding.family_executor_at(0).unwrap().extension_id(), "family.a")
  let pipeline = DecoratorPipeline::new([FaultDecorator, SessionBackend])
  let config = RunEpochConfig::new(
    epoch_id=EpochId::new(77L),
    seed=1,
    started_at=test_instant(domain, 100L),
    decorator_pipeline=pipeline,
    fault_plan=binding,
    recording_policy=DigestOnly,
    resource_budget=RunResourceBudget::new(max_leases=4, max_in_flight=2),
    backend_id="lockwire.sim",
  )
  let reversed = RunEpochConfig::new(
    epoch_id=EpochId::new(77L),
    seed=1,
    started_at=test_instant(domain, 100L),
    decorator_pipeline=pipeline,
    fault_plan=FaultPlanBinding::new(
      digest=FaultPlanDigest::new(903L),
      required_mechanisms=[Drop],
      family_executors=[second, first],
    ),
    recording_policy=DigestOnly,
    resource_budget=RunResourceBudget::new(max_leases=4, max_in_flight=2),
    backend_id="lockwire.sim",
  )
  assert_eq(config.config_digest(), reversed.config_digest())
  let changed = RunEpochConfig::new(
    epoch_id=EpochId::new(77L),
    seed=1,
    started_at=test_instant(domain, 100L),
    decorator_pipeline=pipeline,
    fault_plan=FaultPlanBinding::new(
      digest=FaultPlanDigest::new(903L),
      required_mechanisms=[Drop],
      family_executors=[
        second,
        FamilyFaultExecutorBinding::new(
          extension_id="family.z",
          schema_version=1,
          capability_digest=904L,
        ),
      ],
    ),
    recording_policy=DigestOnly,
    resource_budget=RunResourceBudget::new(max_leases=4, max_in_flight=2),
    backend_id="lockwire.sim",
  )
  assert_true(config.config_digest() != changed.config_digest())
  let capabilities = test_capabilities(domain)
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let epoch = session.begin_epoch(
    config,
    CapabilityRequirements::new(
      schema=capability_schema_v1(),
      family=Ethernet,
      minimum_frame_octets=1,
      minimum_leases=1,
      minimum_in_flight=1,
      required_truth_points=[ProtocolTx],
      allowed_recording_policies=[DigestOnly],
      required_fault_mechanisms=[Drop],
      required_copy_paths=[MaterializedBytes],
      require_monotonic=true,
      require_typed_deadline=true,
      require_seeded_ordering=true,
    ),
    CapabilityEvidence::new(
      capability_digest=capabilities.digest(),
      level=Declared,
      provenance="family executor freeze test",
    ),
    RunAuthorization::offline(),
  )
  assert_eq(epoch.family_fault_executor_count(), 2)
  assert_eq(
    epoch.family_fault_executor_at(0).unwrap().extension_id(),
    "family.a",
  )
  ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
}

///|
test "live epoch requires exact endpoint and time authorization" {
  let domain = @clock.DomainId::new(name="sim")
  let capabilities = test_capabilities(domain, execution_class=LiveCapable)
  let wrong_session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let wrong : Result[RunEpoch[@clock.SimTruth], Error] = Result::Ok(
    wrong_session.begin_epoch(
      test_epoch_config(
        domain,
        execution=LiveRun,
        backend_id="test.live",
        endpoint="eth:test",
      ),
      CapabilityRequirements::minimum(Ethernet),
      CapabilityEvidence::new(
        capability_digest=capabilities.digest(),
        level=Declared,
        provenance="descriptor",
      ),
      RunAuthorization::live_io(
        authorization_id="wrong",
        endpoint="eth:other",
        issued_at_ns=90L,
        expires_at_ns=200L,
        nonce="n1",
      ),
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(wrong is Err(SessionError::PermissionDenied(_)))
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let epoch = session.begin_epoch(
    test_epoch_config(
      domain,
      execution=LiveRun,
      backend_id="test.live",
      endpoint="eth:test",
    ),
    CapabilityRequirements::minimum(Ethernet),
    CapabilityEvidence::new(
      capability_digest=capabilities.digest(),
      level=Declared,
      provenance="descriptor",
    ),
    RunAuthorization::live_io(
      authorization_id="exact",
      endpoint="eth:test",
      issued_at_ns=90L,
      expires_at_ns=200L,
      nonce="n2",
    ),
  )
  assert_true(
    session
    .drain(epoch, Deadline::at(test_instant(domain, 200L)))
    .report()
    .all_resources_reclaimed(),
  )
}
