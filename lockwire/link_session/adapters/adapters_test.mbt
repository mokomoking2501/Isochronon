///|
fn adapter_test_domain() -> @clock.DomainId {
  @clock.DomainId::new(name="adapter-sim")
}

///|
fn adapter_test_instant(ns : Int64) -> @clock.Instant[@clock.SimTruth] {
  @clock.Instant::new(domain=adapter_test_domain(), ns~)
}

///|
fn adapter_test_capabilities(
  execution_class? : @session.ExecutionClass = @session.Offline,
) -> @session.SessionCapabilities raise @session.SessionError {
  @session.SessionCapabilities::new(
    schema=@session.capability_schema_v1(),
    family=@session.Ethernet,
    limits=@session.LinkLimits::new(
      max_frame_octets=1518,
      max_leases=8,
      max_in_flight=4,
    ),
    timing=@session.TimingCapabilities::new(
      clock_domain=adapter_test_domain(),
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
    recording_policies=[
      @session.DigestOnly,
      @session.Replayable,
      @session.Forensic,
    ],
    fault_mechanisms=[@session.Corrupt],
    copy_paths=[@session.MaterializedBytes, @session.RecordingCopy],
    determinism=@session.DeterminismCapabilities::new(
      seeded_ordering=true,
      strict_replay=true,
      stable_digest=true,
    ),
    execution_class~,
  )
}

///|
fn adapter_test_requirements() -> @session.CapabilityRequirements raise @session.SessionError {
  @session.CapabilityRequirements::new(
    schema=@session.capability_schema_v1(),
    family=@session.Ethernet,
    minimum_frame_octets=64,
    minimum_leases=2,
    minimum_in_flight=1,
    required_truth_points=[
      @session.ProtocolTx,
      @session.WireTx,
      @session.WireRx,
      @session.ProtocolRx,
    ],
    allowed_recording_policies=[@session.Replayable],
    required_fault_mechanisms=[@session.Corrupt],
    required_copy_paths=[@session.MaterializedBytes],
    require_monotonic=true,
    require_typed_deadline=true,
    require_seeded_ordering=true,
    require_strict_replay=true,
  )
}

///|
fn adapter_test_envelope(
  payload : Bytes,
) -> @session.EthernetEnvelope raise @session.SessionError {
  @session.EthernetEnvelope::new(
    source_mac=b"\x02\x00\x00\x00\x00\x01",
    destination_mac=b"\x02\x00\x00\x00\x00\x02",
    ether_type=0x88b5,
    payload~,
  )
}

///|
fn adapter_test_context(
  epoch_id : @session.EpochId,
  sequence : Int64,
  logical_ns : Int64,
) -> @session.OperationContext[@clock.SimTruth] raise @session.SessionError {
  @session.OperationContext::new(
    epoch_id~,
    task_id=@session.TaskId::new(1),
    channel_id=@core.ChannelId(1),
    logical_time=adapter_test_instant(logical_ns),
    local_sequence=sequence,
  )
}

///|
fn adapter_test_config(
  epoch_value : Int64,
  composition : @adapters.AdapterComposition,
  fault_digest : Int64,
  family_executors? : Array[@session.FamilyFaultExecutorBinding] = [],
) -> @session.RunEpochConfig[@clock.SimTruth] raise @session.SessionError {
  @session.RunEpochConfig::new(
    epoch_id=@session.EpochId::new(epoch_value),
    seed=17,
    started_at=adapter_test_instant(100L),
    decorator_pipeline=composition.pipeline(),
    fault_plan=@session.FaultPlanBinding::new(
      digest=@session.FaultPlanDigest::new(fault_digest),
      required_mechanisms=[@session.Corrupt],
      family_executors~,
    ),
    recording_policy=@session.Replayable,
    resource_budget=@session.RunResourceBudget::new(
      max_leases=4,
      max_in_flight=2,
    ),
    backend_id=composition.backend_id(),
  )
}

///|
test "B6 FaultAdapter fails closed on deferred family executor delegation" {
  let capabilities = adapter_test_capabilities()
  let composition = @adapters.AdapterComposition::sim(
    recording=true,
    fault=true,
  )
  let plan = @fault.BoundedFaultPlan::new(
    seed=3,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Corrupt(offset=14, value=b'\x09'),
        schedule=@fault.Once,
      ),
    ],
    budget=@fault.FaultBufferBudget::new(
      max_frames=2,
      max_octets=128,
      max_hold_ns=0L,
    ),
  )
  let family_binding = @session.FamilyFaultExecutorBinding::new(
    extension_id="test.family",
    schema_version=1,
    capability_digest=701L,
  )
  let session : @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth] = @session.LinkSession::new(
    capabilities,
  )
  let epoch = adapter_begin_epoch(
    session,
    capabilities,
    adapter_test_config(3L, composition, plan.digest(), family_executors=[
      family_binding,
    ]),
  )
  let rejected : Result[
    @adapters.FaultAdapter[@session.EthernetEnvelope],
    Error,
  ] = Result::Ok(
    @adapters.FaultAdapter::new(
      epoch,
      composition,
      truth_point=@session.WireTx,
      direction=@session.FaultTx,
      codec=@adapters.ethernet_envelope_codec(),
      plan~,
    ),
  ) catch {
    error => Err(error)
  }
  guard rejected is Err(@session.SessionError::Unsupported(_)) else {
    fail("B6 generic decorator must not discard a frozen family executor")
  }
  ignore(
    session.drain(epoch, @session.Deadline::at(adapter_test_instant(200L))),
  )
}

///|
fn adapter_begin_epoch(
  session : @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth],
  capabilities : @session.SessionCapabilities,
  config : @session.RunEpochConfig[@clock.SimTruth],
) -> @session.RunEpoch[@clock.SimTruth] raise @session.SessionError {
  session.begin_epoch(
    config,
    adapter_test_requirements(),
    @session.CapabilityEvidence::new(
      capability_digest=capabilities.digest(),
      level=@session.Declared,
      provenance="offline adapter test",
    ),
    @session.RunAuthorization::offline(),
  )
}

///|
test "built-in typed codecs round trip Ethernet CAN and Serial envelopes" {
  let ethernet = @session.EthernetEnvelope::new(
    source_mac=b"\x02\x00\x00\x00\x00\x01",
    destination_mac=b"\x02\x00\x00\x00\x00\x02",
    ether_type=0x88b5,
    vlan_tci=7,
    payload=b"\x01\x02",
  )
  let ethernet_codec = @adapters.ethernet_envelope_codec()
  let ethernet_roundtrip = ethernet_codec.decode(
    ethernet_codec.encode(ethernet),
  )
  assert_eq(ethernet_roundtrip.source_mac(), ethernet.source_mac())
  assert_eq(ethernet_roundtrip.destination_mac(), ethernet.destination_mac())
  assert_eq(ethernet_roundtrip.vlan_tci(), Some(7))
  assert_eq(ethernet_roundtrip.ether_type(), 0x88b5)
  assert_eq(ethernet_roundtrip.payload(), b"\x01\x02")
  let can = @session.CanEnvelope::new(
    arbitration_id=0x1abc,
    extended=true,
    fd=true,
    dlc=9,
    payload=b"\x00\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0a\x0b",
  )
  let can_codec = @adapters.can_envelope_codec()
  let encoded_can = can_codec.encode(can)
  assert_eq(encoded_can.length(), 72)
  let can_roundtrip = can_codec.decode(encoded_can)
  assert_eq(can_roundtrip.arbitration_id(), can.arbitration_id())
  assert_true(can_roundtrip.is_extended())
  assert_true(can_roundtrip.is_fd())
  assert_eq(can_roundtrip.dlc(), 9)
  assert_eq(can_roundtrip.payload(), can.payload())
  let remote = @session.CanEnvelope::new(
    arbitration_id=0x321,
    extended=false,
    remote=true,
    dlc=8,
    payload=b"",
  )
  let encoded_remote = can_codec.encode(remote)
  assert_eq(encoded_remote.length(), 16)
  let remote_roundtrip = can_codec.decode(encoded_remote)
  assert_true(remote_roundtrip.is_remote())
  assert_eq(remote_roundtrip.dlc(), 8)
  assert_eq(remote_roundtrip.payload(), b"")
  let serial = @session.SerialChunk::new(
    direction=@session.Ingress,
    start=adapter_test_instant(1L),
    end=adapter_test_instant(2L),
    payload=b"abc",
  )
  let serial_codec = @adapters.serial_chunk_codec()
  let serial_roundtrip = serial_codec.decode(serial_codec.encode(serial))
  assert_eq(serial_roundtrip.direction(), @session.Ingress)
  assert_eq(serial_roundtrip.start().domain(), adapter_test_domain())
  assert_eq(serial_roundtrip.start().ns(), 1L)
  assert_eq(serial_roundtrip.end().ns(), 2L)
  assert_eq(serial_roundtrip.payload(), b"abc")
}

///|
test "adapter composition must equal frozen decorator order and backend" {
  let capabilities = adapter_test_capabilities()
  let wrong_pipeline = @session.DecoratorPipeline::new([
    @session.FaultDecorator,
    @session.RecordingDecorator,
    @session.SessionBackend,
  ])
  let plan = @fault.BoundedFaultPlan::new(
    seed=1,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Corrupt(offset=14, value=b'\x09'),
        schedule=@fault.Once,
      ),
    ],
    budget=@fault.FaultBufferBudget::new(
      max_frames=2,
      max_octets=128,
      max_hold_ns=0L,
    ),
  )
  let config = @session.RunEpochConfig::new(
    epoch_id=@session.EpochId::new(1L),
    seed=1,
    started_at=adapter_test_instant(100L),
    decorator_pipeline=wrong_pipeline,
    fault_plan=@session.FaultPlanBinding::new(
      digest=@session.FaultPlanDigest::new(plan.digest()),
      required_mechanisms=[@session.Corrupt],
    ),
    recording_policy=@session.Replayable,
    resource_budget=@session.RunResourceBudget::new(
      max_leases=4,
      max_in_flight=2,
    ),
    backend_id="lockwire.sim",
  )
  let session : @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth] = @session.LinkSession::new(
    capabilities,
  )
  let epoch = adapter_begin_epoch(session, capabilities, config)
  let expected = @adapters.AdapterComposition::sim(recording=true, fault=true)
  let result : Result[Unit, Error] = Result::Ok(expected.validate_epoch(epoch)) catch {
    error => Err(error)
  }
  guard result is Err(@session.SessionError::InvalidLifecycle(_)) else {
    fail("decorator order mismatch must fail closed")
  }
  ignore(
    session.drain(epoch, @session.Deadline::at(adapter_test_instant(200L))),
  )
}

///|
test "same LinkSession contract composes Sim Fault Recording and strict Replay" {
  let capabilities = adapter_test_capabilities()
  let sim_composition = @adapters.AdapterComposition::sim(
    recording=true,
    fault=true,
  )
  let bounded_plan = @fault.BoundedFaultPlan::new(
    seed=17,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Corrupt(offset=14, value=b'\x09'),
        schedule=@fault.Once,
      ),
    ],
    budget=@fault.FaultBufferBudget::new(
      max_frames=2,
      max_octets=256,
      max_hold_ns=0L,
    ),
  )
  let plan_digest = bounded_plan.digest()
  let sim_session : @session.LinkSession[
    @session.EthernetEnvelope,
    @clock.SimTruth,
  ] = @session.LinkSession::new(capabilities)
  let sim_epoch = adapter_begin_epoch(
    sim_session,
    capabilities,
    adapter_test_config(11L, sim_composition, plan_digest),
  )
  let codec = @adapters.ethernet_envelope_codec()
  let recording = @adapters.RecordingAdapter::new(
    sim_epoch,
    sim_composition,
    codec~,
    view=@trace.ProtocolView,
    budget=@trace.TraceBudget::new(
      max_events=16,
      max_payload_octets=4096,
      chunk_event_count=4,
      chunk_octets=1024,
      max_pending_chunks=4,
    ),
    failure_policy=@trace.AbortOnLoss,
    sink=@trace.MemoryTraceSink::new(),
  )
  let foreign_record : Result[@trace.RecordOutcome?, Error] = Result::Ok(
    recording.observe(
      adapter_test_context(@session.EpochId::new(999L), 1L, 109L),
      @session.ProtocolTx,
      @trace.TranscriptTx,
      adapter_test_envelope(b"\x00"),
    ),
  ) catch {
    error => Err(error)
  }
  guard foreign_record is Err(@session.SessionError::InvalidLifecycle(_)) else {
    fail("RecordingAdapter must reject a foreign Run Epoch context")
  }
  let fault = @adapters.FaultAdapter::new(
    sim_epoch,
    sim_composition,
    truth_point=@session.WireTx,
    direction=@session.FaultTx,
    codec~,
    plan=bounded_plan,
  )
  let sim : @adapters.SimAdapter[@session.EthernetEnvelope, @clock.SimTruth] = @adapters.SimAdapter::new(
    composition=sim_composition,
  )
  sim.validate_epoch(sim_epoch)
  let tx = adapter_test_envelope(b"\x01\x02")
  let tx_context = adapter_test_context(sim_epoch.epoch_id(), 1L, 110L)
  let tx_lease = sim_session.acquire_tx(sim_epoch, @session.MaterializedBytes)
  sim_session.write_tx(sim_epoch, tx_lease, tx)
  let submitted = sim_session.submit_tx(sim_epoch, tx_lease, tx_context)
  ignore(
    recording.observe(
      tx_context,
      @session.ProtocolTx,
      @trace.TranscriptTx,
      tx,
      label="protocol.tx",
    ),
  )
  let faulted = fault.apply(@session.WireTx, @session.FaultTx, tx, 110L)
  assert_eq(faulted.frame_count(), 1)
  guard faulted.frame_at(0) is Some(wire_tx) else {
    fail("missing fault output")
  }
  assert_eq(wire_tx.payload(), b"\x09\x02")
  assert_true(
    recording.observe(
      tx_context,
      @session.WireTx,
      @trace.TranscriptTx,
      wire_tx,
      label="wire.tx",
    )
    is None,
  )
  sim.transmit(wire_tx)
  sim_session.complete_tx(sim_epoch, submitted)
  assert_eq(sim.transmitted_count(), 1)
  let rx = adapter_test_envelope(b"\x03\x04")
  let rx_context = adapter_test_context(sim_epoch.epoch_id(), 2L, 120L)
  sim.inject_rx(
    envelope=rx,
    context=rx_context,
    ready_at=adapter_test_instant(120L),
  )
  let simulated_rx = sim.poll_rx(
    @session.Deadline::at(adapter_test_instant(130L)),
  )
  assert_true(
    recording.observe(
      simulated_rx.context(),
      @session.WireRx,
      @trace.TranscriptRx,
      simulated_rx.envelope(),
      label="wire.rx",
    )
    is None,
  )
  ignore(
    recording.observe(
      simulated_rx.context(),
      @session.ProtocolRx,
      @trace.TranscriptRx,
      simulated_rx.envelope(),
      label="protocol.rx",
    ),
  )
  sim_session.stage_rx(
    sim_epoch,
    simulated_rx.envelope(),
    simulated_rx.copy_path(),
    simulated_rx.context(),
    simulated_rx.ready_at(),
  )
  let pump = sim_session.open_receive_pump(sim_epoch, @session.TaskId::new(1))
  let rx_lease = sim_session.poll_rx(
    sim_epoch,
    pump,
    @session.TaskId::new(1),
    @session.Deadline::at(adapter_test_instant(130L)),
  )
  assert_eq(sim_session.read_rx(sim_epoch, rx_lease).payload(), b"\x03\x04")
  sim_session.release_rx(sim_epoch, rx_lease)
  let sim_close = sim_session.drain(
    sim_epoch,
    @session.Deadline::at(adapter_test_instant(200L)),
  )
  fault.finish()
  let artifact = recording.commit_after_drain(sim_close)
  assert_true(artifact.is_complete())
  assert_eq(artifact.event_count(), 2)
  let pcapng = artifact.to_session_pcapng()
  let parsed = @trace.parse_session_trace_pcapng(pcapng)
  assert_true(parsed.is_complete())
  let replay_composition = @adapters.AdapterComposition::replay(
    recording=true,
    fault=true,
  )
  let replay_plan = @fault.BoundedFaultPlan::new(
    seed=17,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Corrupt(offset=14, value=b'\x09'),
        schedule=@fault.Once,
      ),
    ],
    budget=@fault.FaultBufferBudget::new(
      max_frames=2,
      max_octets=256,
      max_hold_ns=0L,
    ),
  )
  let replay_session : @session.LinkSession[
    @session.EthernetEnvelope,
    @clock.SimTruth,
  ] = @session.LinkSession::new(capabilities)
  let replay_epoch = adapter_begin_epoch(
    replay_session,
    capabilities,
    adapter_test_config(12L, replay_composition, replay_plan.digest()),
  )
  let replay = @adapters.ReplayAdapter::new(
    replay_epoch,
    composition=replay_composition,
    codec=@adapters.ethernet_envelope_codec(),
    artifact=parsed,
    view=@trace.ProtocolView,
  )
  replay.expect_tx(@session.ProtocolTx, 110L, tx)
  let replay_rx = replay.next_rx(130L)
  assert_eq(replay_rx.payload(), b"\x03\x04")
  replay.finish()
  ignore(
    replay_session.drain(
      replay_epoch,
      @session.Deadline::at(adapter_test_instant(200L)),
    ),
  )
}

///|
test "SimAdapter ordering is deterministic across producer task and channel" {
  let composition = @adapters.AdapterComposition::sim()
  let capabilities = adapter_test_capabilities()
  let session : @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth] = @session.LinkSession::new(
    capabilities,
  )
  let config = @session.RunEpochConfig::new(
    epoch_id=@session.EpochId::new(1L),
    seed=1,
    started_at=adapter_test_instant(100L),
    decorator_pipeline=composition.pipeline(),
    recording_policy=@session.DigestOnly,
    resource_budget=@session.RunResourceBudget::new(
      max_leases=4,
      max_in_flight=2,
    ),
    backend_id=composition.backend_id(),
  )
  let epoch = session.begin_epoch(
    config,
    @session.CapabilityRequirements::minimum(@session.Ethernet),
    @session.CapabilityEvidence::new(
      capability_digest=capabilities.digest(),
      level=@session.Declared,
      provenance="offline sim ordering test",
    ),
    @session.RunAuthorization::offline(),
  )
  let sim : @adapters.SimAdapter[@session.EthernetEnvelope, @clock.SimTruth] = @adapters.SimAdapter::new(
    composition~,
  )
  sim.validate_epoch(epoch)
  let epoch_id = epoch.epoch_id()
  let foreign_injection : Result[Unit, Error] = Result::Ok(
    sim.inject_rx(
      envelope=adapter_test_envelope(b"\xff"),
      context=adapter_test_context(@session.EpochId::new(999L), 1L, 110L),
      ready_at=adapter_test_instant(120L),
    ),
  ) catch {
    error => Err(error)
  }
  guard foreign_injection is Err(@session.SessionError::InvalidLifecycle(_)) else {
    fail("SimAdapter must reject a foreign Run Epoch context")
  }
  let later_task = @session.OperationContext::new(
    epoch_id~,
    task_id=@session.TaskId::new(2),
    channel_id=@core.ChannelId(0),
    logical_time=adapter_test_instant(110L),
    local_sequence=1L,
  )
  let earlier_task = @session.OperationContext::new(
    epoch_id~,
    task_id=@session.TaskId::new(1),
    channel_id=@core.ChannelId(9),
    logical_time=adapter_test_instant(110L),
    local_sequence=1L,
  )
  sim.inject_rx(
    envelope=adapter_test_envelope(b"\x02"),
    context=later_task,
    ready_at=adapter_test_instant(120L),
  )
  sim.inject_rx(
    envelope=adapter_test_envelope(b"\x01"),
    context=earlier_task,
    ready_at=adapter_test_instant(120L),
  )
  assert_eq(
    sim
    .poll_rx(@session.Deadline::at(adapter_test_instant(120L)))
    .envelope()
    .payload(),
    b"\x01",
  )
  ignore(
    session.drain(epoch, @session.Deadline::at(adapter_test_instant(200L))),
  )
}

///|
test "Recording Commit requires an opaque matching drain completion" {
  let capabilities = adapter_test_capabilities()
  let composition = @adapters.AdapterComposition::sim(
    recording=true,
    fault=true,
  )
  let plan = @fault.BoundedFaultPlan::new(
    seed=73,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Corrupt(offset=14, value=b'\x09'),
        schedule=@fault.Once,
      ),
    ],
    budget=@fault.FaultBufferBudget::new(
      max_frames=2,
      max_octets=128,
      max_hold_ns=0L,
    ),
  )
  let first : @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth] = @session.LinkSession::new(
    capabilities,
  )
  let second : @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth] = @session.LinkSession::new(
    capabilities,
  )
  let first_epoch = adapter_begin_epoch(
    first,
    capabilities,
    adapter_test_config(73L, composition, plan.digest()),
  )
  let second_epoch = adapter_begin_epoch(
    second,
    capabilities,
    adapter_test_config(73L, composition, plan.digest()),
  )
  let first_recording = @adapters.RecordingAdapter::new(
    first_epoch,
    composition,
    codec=@adapters.ethernet_envelope_codec(),
    view=@trace.WireView,
    budget=@trace.TraceBudget::new(
      max_events=2,
      max_payload_octets=128,
      chunk_event_count=1,
      chunk_octets=128,
      max_pending_chunks=2,
    ),
    failure_policy=@trace.AbortOnLoss,
    sink=@trace.MemoryTraceSink::new(),
  )
  let second_recording = @adapters.RecordingAdapter::new(
    second_epoch,
    composition,
    codec=@adapters.ethernet_envelope_codec(),
    view=@trace.WireView,
    budget=@trace.TraceBudget::new(
      max_events=2,
      max_payload_octets=128,
      chunk_event_count=1,
      chunk_octets=128,
      max_pending_chunks=2,
    ),
    failure_policy=@trace.AbortOnLoss,
    sink=@trace.MemoryTraceSink::new(),
  )
  let first_completion = first.drain(
    first_epoch,
    @session.Deadline::at(adapter_test_instant(200L)),
  )
  let second_completion = second.drain(
    second_epoch,
    @session.Deadline::at(adapter_test_instant(200L)),
  )
  let first_rejected : Result[@trace.SessionTraceArtifact, Error] = Result::Ok(
    first_recording.commit_after_drain(second_completion),
  ) catch {
    error => Err(error)
  }
  guard first_rejected is Err(@trace.SessionTraceError::TranscriptIncomplete(_)) else {
    fail("a matching-looking completion from another Session must fail closed")
  }
  let reverse_rejected : Result[@trace.SessionTraceArtifact, Error] = Result::Ok(
    second_recording.commit_after_drain(first_completion),
  ) catch {
    error => Err(error)
  }
  guard reverse_rejected
    is Err(@trace.SessionTraceError::TranscriptIncomplete(_)) else {
    fail("two-way completion swapping must not synchronize commit authority")
  }
  ignore(first_recording.abort("foreign completion rejected"))
  ignore(second_recording.abort("foreign completion rejected"))
}

///|
test "provider-bound live fault fact records once and survives pcapng roundtrip" {
  let capabilities = adapter_test_capabilities(
    execution_class=@session.LiveCapable,
  )
  let composition = @adapters.AdapterComposition::sim(
    recording=true,
    fault=true,
  )
  let plan = @fault.BoundedFaultPlan::new(
    seed=88,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Corrupt(offset=14, value=b'\x09'),
        schedule=@fault.Once,
      ),
    ],
    budget=@fault.FaultBufferBudget::new(
      max_frames=2,
      max_octets=256,
      max_hold_ns=0L,
    ),
  )
  let plan_digest = @session.FaultPlanDigest::new(plan.digest())
  let endpoint = "provider://adapter/live-structure-test"
  let config = @session.RunEpochConfig::new(
    epoch_id=@session.EpochId::new(88L),
    seed=88,
    started_at=adapter_test_instant(100L),
    decorator_pipeline=composition.pipeline(),
    fault_plan=@session.FaultPlanBinding::new(digest=plan_digest, required_mechanisms=[
      @session.Corrupt,
    ]),
    recording_policy=@session.Forensic,
    resource_budget=@session.RunResourceBudget::new(
      max_leases=4,
      max_in_flight=2,
    ),
    execution=@session.LiveRun,
    backend_id=composition.backend_id(),
    endpoint~,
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
      required_fault_mechanisms=[@session.Corrupt],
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
      provenance="live provider structure test; no NIC",
    ),
    @session.RunAuthorization::live_io(
      authorization_id="adapter-live-run",
      endpoint~,
      issued_at_ns=0L,
      expires_at_ns=1_000L,
      nonce="adapter-live-run-nonce",
    ),
  )
  let scope = @session.LiveFaultScope::new(
    truth_point=@session.WireRx,
    direction=@session.FaultRx,
    target="provider://adapter/live-structure-test/wire-rx",
    mechanisms=[@session.Corrupt],
    max_hits=1,
    max_octets=256,
    max_hold_ns=0L,
  )
  let authorization = @session.LiveFaultAuthorization::new(
    authorization_id="adapter-live-fault",
    epoch_id=epoch.epoch_id(),
    run_config_digest=epoch.config_digest(),
    backend_id=epoch.backend_id(),
    endpoint=epoch.endpoint(),
    fault_plan_digest=plan_digest,
    scope~,
    operator_identity="test-operator",
    authorization_source="adapter structure test",
    issued_at_ns=0L,
    expires_at_ns=900L,
    nonce="adapter-live-fault-nonce",
  )
  let grant = session.authorize_live_fault(
    epoch,
    authorization,
    scope,
    now_ns=100L,
  )
  let codec = @adapters.ethernet_envelope_codec()
  let offline_bypass : Result[
    @adapters.FaultAdapter[@session.EthernetEnvelope],
    Error,
  ] = Result::Ok(
    @adapters.FaultAdapter::new(
      epoch,
      composition,
      truth_point=@session.WireRx,
      direction=@session.FaultRx,
      target="provider://adapter/live-structure-test/wire-rx",
      codec~,
      plan~,
    ),
  ) catch {
    error => Err(error)
  }
  assert_true(offline_bypass is Err(@session.SessionError::PermissionDenied(_)))
  let recording = @adapters.RecordingAdapter::new(
    epoch,
    composition,
    codec~,
    view=@trace.WireView,
    budget=@trace.TraceBudget::new(
      max_events=8,
      max_payload_octets=1024,
      chunk_event_count=4,
      chunk_octets=512,
      max_pending_chunks=4,
    ),
    failure_policy=@trace.AbortOnLoss,
    sink=@trace.MemoryTraceSink::new(),
  )
  let provider_grant = session.claim_live_fault_provider(epoch, grant)
  let fault = @adapters.FaultAdapter::new_live(
    epoch,
    composition,
    codec~,
    plan~,
    grant=provider_grant,
  )
  let context = @session.OperationContext::new(
    epoch_id=epoch.epoch_id(),
    task_id=@session.TaskId::new(1),
    channel_id=@core.ChannelId(9),
    logical_time=adapter_test_instant(110L),
    local_sequence=1L,
  )
  let unrecorded : Result[
    @adapters.FaultedFrames[@session.EthernetEnvelope],
    Error,
  ] = Result::Ok(
    fault.apply(
      @session.WireRx,
      @session.FaultRx,
      adapter_test_envelope(b"\x01"),
      110L,
    ),
  ) catch {
    error => Err(error)
  }
  assert_true(unrecorded is Err(@session.SessionError::PermissionDenied(_)))
  let outcome = fault.apply_recorded(
    recording,
    context,
    @session.WireRx,
    @session.FaultRx,
    adapter_test_envelope(b"\x01"),
    110L,
  )
  guard outcome.provider_fact() is Some(fact) else {
    fail("recorded live fault output must carry its provider fact")
  }
  assert_true(fact.is_live())
  assert_eq(outcome.frame_count(), 1)
  let duplicate : Result[@trace.RecordOutcome, Error] = Result::Ok(
    recording.observe_fault_fact(context, fact),
  ) catch {
    error => Err(error)
  }
  assert_true(
    duplicate
    is Err(@fault_provider.ProviderFaultError::FaultFactAlreadyClaimed),
  )
  fault.finish()
  let completion = session.drain(
    epoch,
    @session.Deadline::at(adapter_test_instant(200L)),
  )
  let artifact = recording.commit_after_drain(completion)
  assert_true(artifact.is_complete())
  assert_eq(artifact.event_count(), 1)
  guard artifact.event_at(0) is Some(event) else {
    fail("missing provider live fault trace event")
  }
  assert_true(event.event_kind is @trace.LiveFaultFact)
  assert_true(event.fault_input_digest is Some(_))
  assert_true(event.fault_output_digest is Some(_))
  assert_eq(event.live_fault_used_hits, Some(1L))
  assert_eq(event.live_fault_remaining_hits, Some(0L))
  assert_eq(event.label, "provider-fault.v2")
  assert_eq(event.fault_epoch_generation, Some(epoch.generation()))
  assert_eq(
    event.fault_target,
    Some("provider://adapter/live-structure-test/wire-rx"),
  )
  assert_eq(event.fault_plan_digest, Some(plan.digest()))
  assert_eq(event.fault_copied, Some(true))
  assert_eq(event.fault_held, Some(false))
  assert_eq(event.fault_dropped, Some(false))
  let parsed = @trace.parse_session_trace_pcapng(artifact.to_session_pcapng())
  assert_true(parsed.is_complete())
  assert_eq(parsed.event_count(), 1)
  assert_true(
    parsed.event_at(0).map(fn(item) { item.event_kind is @trace.LiveFaultFact }) ==
    Some(true),
  )
}
