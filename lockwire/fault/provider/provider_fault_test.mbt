///|
fn provider_test_domain() -> @clock.DomainId {
  @clock.DomainId::new(name="provider-fault-test")
}

///|
fn provider_test_instant(ns : Int64) -> @clock.Instant[@clock.SimTruth] {
  @clock.Instant::new(domain=provider_test_domain(), ns~)
}

///|
fn provider_live_fixture(
  max_hits? : Int = 1,
) -> (
  @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth],
  @session.RunEpoch[@clock.SimTruth],
  @session.LiveFaultGrant,
  @fault.BoundedFaultPlan,
) raise Error {
  let plan = @fault.BoundedFaultPlan::new(
    seed=41,
    rules=[
      @fault.SessionFaultRule::new(kind=@fault.Drop, schedule=@fault.Always),
    ],
    budget=@fault.FaultBufferBudget::new(
      max_frames=2,
      max_octets=1024,
      max_hold_ns=0L,
    ),
  )
  let plan_digest = @session.FaultPlanDigest::new(plan.digest())
  let pipeline = @session.DecoratorPipeline::new([
    @session.RecordingDecorator,
    @session.FaultDecorator,
    @session.SessionBackend,
  ])
  let endpoint = "provider://test/live"
  let config = @session.RunEpochConfig::new(
    epoch_id=@session.EpochId::new(91L),
    seed=41,
    started_at=provider_test_instant(100L),
    decorator_pipeline=pipeline,
    fault_plan=@session.FaultPlanBinding::new(digest=plan_digest, required_mechanisms=[
      @session.Drop,
    ]),
    recording_policy=@session.Forensic,
    resource_budget=@session.RunResourceBudget::new(
      max_leases=4,
      max_in_flight=2,
    ),
    execution=@session.LiveRun,
    backend_id="provider.test.live",
    endpoint~,
  )
  let capabilities = @session.SessionCapabilities::new(
    schema=@session.capability_schema_v1(),
    family=@session.Ethernet,
    limits=@session.LinkLimits::new(
      max_frame_octets=1518,
      max_leases=8,
      max_in_flight=4,
    ),
    timing=@session.TimingCapabilities::new(
      clock_domain=provider_test_domain(),
      resolution_ns=1L,
      monotonic=true,
      typed_deadline=true,
    ),
    truth_points=[
      @session.ProtocolTx,
      @session.WireTx,
      @session.WireRx,
      @session.ProtocolRx,
    ],
    recording_policies=[@session.Forensic],
    fault_mechanisms=[@session.Drop],
    copy_paths=[@session.MaterializedBytes],
    determinism=@session.DeterminismCapabilities::new(
      seeded_ordering=true,
      strict_replay=true,
      stable_digest=true,
    ),
    execution_class=@session.LiveCapable,
  )
  let session : @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth] = @session.LinkSession::new(
    capabilities,
  )
  let epoch = session.begin_epoch(
    config,
    @session.CapabilityRequirements::new(
      schema=@session.capability_schema_v1(),
      family=@session.Ethernet,
      minimum_frame_octets=64,
      minimum_leases=2,
      minimum_in_flight=1,
      required_truth_points=[@session.WireRx],
      allowed_recording_policies=[@session.Forensic],
      required_fault_mechanisms=[@session.Drop],
      required_copy_paths=[@session.MaterializedBytes],
      require_monotonic=true,
      require_typed_deadline=true,
      require_seeded_ordering=true,
      require_strict_replay=true,
      required_execution_class=@session.LiveCapable,
    ),
    @session.CapabilityEvidence::new(
      capability_digest=capabilities.digest(),
      level=@session.Observed,
      provenance="provider fault structure test; no NIC",
    ),
    @session.RunAuthorization::live_io(
      authorization_id="provider-test-live-io",
      endpoint~,
      issued_at_ns=0L,
      expires_at_ns=1_000L,
      nonce="provider-test-run-nonce",
    ),
  )
  let scope = @session.LiveFaultScope::new(
    truth_point=@session.WireRx,
    direction=@session.FaultRx,
    target="provider://test/live/wire-rx",
    mechanisms=[@session.Drop],
    max_hits~,
    max_octets=128,
    max_hold_ns=0L,
  )
  let authorization = @session.LiveFaultAuthorization::new(
    authorization_id="provider-test-fault",
    epoch_id=epoch.epoch_id(),
    run_config_digest=epoch.config_digest(),
    backend_id=epoch.backend_id(),
    endpoint=epoch.endpoint(),
    fault_plan_digest=plan_digest,
    scope~,
    operator_identity="test-operator",
    authorization_source="provider structure test",
    issued_at_ns=0L,
    expires_at_ns=900L,
    nonce="provider-test-fault-nonce",
  )
  let grant = session.authorize_live_fault(
    epoch,
    authorization,
    scope,
    now_ns=100L,
  )
  (session, epoch, grant, plan)
}

///|
fn provider_live_recorder(
  epoch : @session.RunEpoch[@clock.SimTruth],
  bound? : Bool = true,
) -> @trace.SessionRecorder raise Error {
  let header = @trace.SessionTraceHeader::new(
    epoch_id=epoch.epoch_id().value(),
    epoch_generation=epoch.generation(),
    run_config_digest=epoch.config_digest(),
    negotiated_capabilities_digest=epoch.negotiated_capabilities_digest(),
    decorator_pipeline_digest=epoch.decorator_pipeline_digest(),
    recording_policy=epoch.recording_policy(),
    replay_view=@trace.WireView,
    link_family=epoch.family(),
  )
  let budget = @trace.TraceBudget::new(
    max_events=8,
    max_payload_octets=256,
    chunk_event_count=4,
    chunk_octets=128,
    max_pending_chunks=4,
  )
  if bound {
    @trace.SessionRecorder::new(
      header~,
      budget~,
      failure_policy=@trace.AbortOnLoss,
      sink=@trace.MemoryTraceSink::new(),
      recording_instance_authority=epoch.claim_recording_instance(),
    )
  } else {
    @trace.SessionRecorder::new(
      header~,
      budget~,
      failure_policy=@trace.AbortOnLoss,
      sink=@trace.MemoryTraceSink::new(),
    )
  }
}

///|
test "live provider transfer requires the unique epoch recorder first" {
  let (session, epoch, grant, plan) = provider_live_fixture()
  let offline_bypass : Result[ProviderFaultExecutor, Error] = Result::Ok(
    ProviderFaultExecutor::offline(
      epoch,
      @session.WireRx,
      @session.FaultRx,
      "provider://test/live/wire-rx",
      plan,
    ),
  ) catch {
    error => Err(error)
  }
  assert_true(
    offline_bypass is Err(ProviderFaultError::InvalidProviderBinding(_)),
  )
  let rejected : Result[@session.LiveFaultProviderGrant, Error] = Result::Ok(
    session.claim_live_fault_provider(epoch, grant),
  ) catch {
    error => Err(error)
  }
  assert_true(rejected is Err(@session.SessionError::PermissionDenied(_)))
  let _recorder = provider_live_recorder(epoch)
  ignore(session.claim_live_fault_provider(epoch, grant))
  ignore(
    session.drain(epoch, @session.Deadline::at(provider_test_instant(200L))),
  )
}

///|
test "live provider grant is one-shot and actual outcome consumes quota" {
  let (session, epoch, grant, plan) = provider_live_fixture()
  let recorder = provider_live_recorder(epoch)
  let duplicate_recording_authority : Result[
    @session.RecordingInstanceAuthority,
    Error,
  ] = Result::Ok(epoch.claim_recording_instance()) catch { error => Err(error) }
  assert_true(
    duplicate_recording_authority
    is Err(@session.SessionError::InvalidLifecycle(_)),
  )
  let provider_grant = session.claim_live_fault_provider(epoch, grant)
  let duplicate : Result[@session.LiveFaultProviderGrant, Error] = Result::Ok(
    session.claim_live_fault_provider(epoch, grant),
  ) catch {
    error => Err(error)
  }
  guard duplicate is Err(@session.SessionError::PermissionDenied(_)) else {
    fail("live provider grant must transfer exactly once")
  }
  let executor = ProviderFaultExecutor::live(epoch, provider_grant, plan)
  let duplicate_executor : Result[ProviderFaultExecutor, Error] = Result::Ok(
    ProviderFaultExecutor::live(epoch, provider_grant, plan),
  ) catch {
    error => Err(error)
  }
  assert_true(
    duplicate_executor is Err(ProviderFaultError::InvalidProviderBinding(_)),
  )
  let unrecorded : Result[ProviderFaultOutcome, Error] = Result::Ok(
    executor.apply(
      @session.WireRx,
      @session.FaultRx,
      "provider://test/live/wire-rx",
      b"actual-provider-input",
      110L,
    ),
  ) catch {
    error => Err(error)
  }
  assert_true(unrecorded is Err(ProviderFaultError::InvalidProviderBinding(_)))
  let unrecorded_release : Result[Array[Bytes], Error] = Result::Ok(
    executor.release_ready(110L),
  ) catch {
    error => Err(error)
  }
  assert_true(
    unrecorded_release is Err(ProviderFaultError::InvalidProviderBinding(_)),
  )
  let throwaway = provider_live_recorder(epoch, bound=false)
  let throwaway_result : Result[ProviderFaultOutcome, Error] = Result::Ok(
    executor.apply_recorded(
      throwaway,
      @session.WireRx,
      @session.FaultRx,
      "provider://test/live/wire-rx",
      b"actual-provider-input",
      110L,
      task_id=1,
      channel_id=1,
      local_sequence=1L,
      parent_event_id=None,
    ),
  ) catch {
    error => Err(error)
  }
  assert_true(
    throwaway_result is Err(ProviderFaultError::InvalidProviderBinding(_)),
  )
  let (foreign_session, foreign_epoch, _foreign_grant, _foreign_plan) = provider_live_fixture()
  let foreign_recorder = provider_live_recorder(foreign_epoch)
  let foreign_result : Result[ProviderFaultOutcome, Error] = Result::Ok(
    executor.apply_recorded(
      foreign_recorder,
      @session.WireRx,
      @session.FaultRx,
      "provider://test/live/wire-rx",
      b"actual-provider-input",
      110L,
      task_id=1,
      channel_id=1,
      local_sequence=1L,
      parent_event_id=None,
    ),
  ) catch {
    error => Err(error)
  }
  assert_true(
    foreign_result is Err(ProviderFaultError::InvalidProviderBinding(_)),
  )
  ignore(
    foreign_session.drain(
      foreign_epoch,
      @session.Deadline::at(provider_test_instant(200L)),
    ),
  )
  let outcome = executor.apply_recorded(
    recorder,
    @session.WireRx,
    @session.FaultRx,
    "provider://test/live/wire-rx",
    b"actual-provider-input",
    110L,
    task_id=1,
    channel_id=1,
    local_sequence=1L,
    parent_event_id=None,
  )
  assert_true(outcome.is_dropped())
  guard outcome.recorded_fact() is Some(fact) else {
    fail("live provider output requires a flushed recording fact")
  }
  assert_true(fact.is_live())
  assert_eq(fact.epoch_id(), epoch.epoch_id().value())
  assert_eq(fact.epoch_generation(), epoch.generation())
  assert_eq(fact.run_config_digest(), epoch.config_digest())
  assert_true(fact.truth_point() is @session.WireRx)
  assert_true(fact.direction() is @session.FaultRx)
  assert_eq(fact.target(), "provider://test/live/wire-rx")
  assert_eq(fact.plan_digest(), plan.digest())
  assert_true(fact.mechanism() is @session.Drop)
  assert_eq(fact.output_digest_count(), 0)
  assert_eq(fact.live_used_hits(), Some(1))
  assert_eq(fact.live_remaining_hits(), Some(0))
  assert_eq(fact.live_used_octets(), Some(b"actual-provider-input".length()))
  assert_eq(
    fact.live_remaining_octets(),
    Some(128 - b"actual-provider-input".length()),
  )
  let duplicate_fact : Result[ProviderFaultFact, Error] = Result::Ok(
    outcome.claim_fact(),
  ) catch {
    error => Err(error)
  }
  assert_true(
    duplicate_fact is Err(ProviderFaultError::FaultFactAlreadyClaimed),
  )
  let exhausted : Result[ProviderFaultOutcome, Error] = Result::Ok(
    executor.apply_recorded(
      recorder,
      @session.WireRx,
      @session.FaultRx,
      "provider://test/live/wire-rx",
      b"second",
      120L,
      task_id=1,
      channel_id=1,
      local_sequence=2L,
      parent_event_id=None,
    ),
  ) catch {
    error => Err(error)
  }
  assert_true(exhausted is Err(ProviderFaultError::LiveFaultQuotaExhausted(_)))
  ignore(
    session.drain(epoch, @session.Deadline::at(provider_test_instant(200L))),
  )
}

///|
test "revocation reaches an already transferred provider grant" {
  let (session, epoch, grant, plan) = provider_live_fixture()
  let _recorder = provider_live_recorder(epoch)
  let provider_grant = session.claim_live_fault_provider(epoch, grant)
  session.revoke_live_fault_grant(epoch, grant)
  assert_true(provider_grant.is_revoked())
  let rejected : Result[ProviderFaultExecutor, Error] = Result::Ok(
    ProviderFaultExecutor::live(epoch, provider_grant, plan),
  ) catch {
    error => Err(error)
  }
  assert_true(rejected is Err(ProviderFaultError::LiveFaultGrantRevoked))
  ignore(
    session.drain(epoch, @session.Deadline::at(provider_test_instant(200L))),
  )
}
