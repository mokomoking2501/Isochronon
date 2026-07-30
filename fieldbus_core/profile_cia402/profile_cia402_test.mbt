///|
fn trace_event(
  recorder : @trace.TraceRecorder,
  label : String,
  node_id : String,
  direction : @trace.RunDirection,
  vtime_ns : Int64,
  observed_ns : Int64,
  payload_digest : Int?,
) -> Unit {
  let blob_digest = match payload_digest {
    Some(value) => Some(try! recorder.record_text_blob(value.to_string()))
    None => None
  }
  ignore(
    try! recorder.record(
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="simulation"),
        ns=vtime_ns,
      ),
      kind=match direction {
        @trace.TxDirection => @trace.TxSubmitted
        @trace.RxDirection => @trace.RxPolled
        @trace.FaultDirection => @trace.FaultDecision
        @trace.MetaDirection | @trace.ProbeDirection =>
          @trace.ScenarioTransition
      },
      backend_mode=@core.SimulationMode,
      lease_id=None,
      blob_digest~,
      source=node_id,
      medium="trace",
      channel_id=None,
      direction~,
      observed_ns=Some(observed_ns),
      detail=label,
    ),
  )
}

///|
fn cia402_trace() -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed=402,
    source="profile-cia402",
  )
  trace_event(
    recorder,
    "cia402.controlword.write",
    "controller",
    @trace.TxDirection,
    0L,
    0L,
    Some(0x0006),
  )
  trace_event(
    recorder,
    "cia402.statusword.read",
    "controller",
    @trace.RxDirection,
    10L,
    10L,
    Some(0x0021),
  )
  trace_event(
    recorder,
    "cia402.mode.write",
    "controller",
    @trace.TxDirection,
    20L,
    20L,
    Some(8),
  )
  trace_event(
    recorder,
    "cia402.target_position.write",
    "controller",
    @trace.TxDirection,
    30L,
    30L,
    Some(607_000),
  )
  trace_event(
    recorder,
    "cia402.actual_position.read",
    "controller",
    @trace.RxDirection,
    40L,
    40L,
    Some(606_400),
  )
  trace_event(
    recorder,
    "cia402.fault.detected",
    "controller",
    @trace.RxDirection,
    50L,
    50L,
    Some(1),
  )
  trace_event(
    recorder,
    "cia402.controlword.write",
    "controller",
    @trace.TxDirection,
    60L,
    60L,
    Some(0x0080),
  )
  trace_event(
    recorder,
    "cia402.statusword.read",
    "controller",
    @trace.RxDirection,
    70L,
    70L,
    Some(0x0040),
  )
  try! recorder.finish_committed()
}

///|
test "state machine enable fault reset flow" {
  let disabled = @profile_cia402.DriveSwitchOnDisabled::new(axis_id="axis")
  let ready = disabled.shutdown()
  let switched = ready.switch_on()
  let enabled = switched.enable_operation()
  let fault = enabled.fault_detected()
  let reset = fault.fault_reset()
  assert_eq(reset.axis_id, "axis")
  assert_true(
    @profile_cia402.transition(
      @profile_cia402.SwitchOnDisabled,
      @profile_cia402.Shutdown,
    ).is_accepted(),
  )
  assert_true(
    !@profile_cia402.transition(
      @profile_cia402.SwitchOnDisabled,
      @profile_cia402.EnableOperation,
    ).is_accepted(),
  )
}

///|
test "statusword decode and controlword constants match cia402 assets" {
  assert_eq(@profile_cia402.cia402_controlword_index, 0x6040U)
  assert_eq(@profile_cia402.cia402_statusword_index, 0x6041U)
  assert_eq(@profile_cia402.cia402_mode_of_operation_index, 0x6060U)
  assert_eq(@profile_cia402.cia402_target_position_index, 0x607AU)
  assert_eq(@profile_cia402.cia402_actual_position_index, 0x6064U)
  assert_true(
    @profile_cia402.decode_statusword(0x0027U)
    is Some(@profile_cia402.OperationEnabled),
  )
  assert_true(
    @profile_cia402.decode_statusword(0x000FU)
    is Some(@profile_cia402.FaultReactionActive),
  )
  assert_true(
    @profile_cia402.decode_statusword(0x0008U) is Some(@profile_cia402.Fault),
  )
  assert_true(
    @profile_cia402.ControlwordCommand::EnableOperation.controlword_value()
    is Some(0x000FU),
  )
}

///|
test "cia402 object contracts and protocol lint" {
  let contracts = @profile_cia402.cia402_object_contracts()
  assert_eq(contracts.contract_count(), 6)
  assert_true(
    contracts.contains(try! @isocontract.ContractId::new("axis.controlword")),
  )
  let bindings = @profile_cia402.cia402_coe_bindings()
  assert_eq(bindings.length(), 6)
  assert_eq(bindings[0].address(), "coe:0x6040:0")
  assert_eq(bindings[0].provider_id(), "provider.moonecat")
  let protocol = @profile_cia402.cia402_enable_fault_reset_protocol()
  assert_true(protocol.lint(contracts).passes())
  assert_eq(protocol.interactions().length(), 8)
  let projection = try! protocol.project(
    try! @protocol_ast.role(name="controller"),
  )
  assert_eq(projection.protocol_id(), "CiA402EnableFaultReset")
}

///|
test "cia402 trace passes unified conformance checker" {
  let trace = cia402_trace()
  let verdict = try! @adapter.check_trace(
    contracts=@profile_cia402.cia402_object_contracts(),
    protocol=@profile_cia402.cia402_enable_fault_reset_protocol(),
    bindings=@profile_cia402.cia402_coe_bindings(),
    trace~,
  )
  assert_true(verdict.status() == @isoconformance.Pass)
  assert_eq(verdict.checked_object_fact_count(), 8)
  assert_eq(verdict.matched_interaction_count(), 8)
}

///|
test "cia402 conformance checker rejects stale controlword" {
  let recorder = @trace.TraceRecorder::fixture(
    seed=403,
    source="profile-cia402-stale",
  )
  trace_event(
    recorder,
    "cia402.controlword.write",
    "controller",
    @trace.TxDirection,
    0L,
    2_000_001L,
    Some(0x0006),
  )
  let log = try! recorder.finish_committed()
  let verdict = try! @adapter.check_trace(
    contracts=@profile_cia402.cia402_object_contracts(),
    protocol=@profile_cia402.cia402_enable_fault_reset_protocol(),
    bindings=@profile_cia402.cia402_coe_bindings(),
    trace=log,
  )
  assert_true(verdict.status() == @isoconformance.Fail)
}
