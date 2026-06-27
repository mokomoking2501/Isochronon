///|
fn trace_event(
  id : Int,
  label : String,
  node_id : String,
  direction : @trace.TraceDirection,
  vtime_ns : Int64,
  raw_ns : Int64,
  payload_digest : Int?,
) -> @trace.TraceEvent {
  @trace.TraceEvent::make(
    event_id=id,
    parent_id=None,
    vtime=@core.VTime::from_ns(vtime_ns),
    clock_domain="sim",
    raw_ns~,
    node_id~,
    medium_id="trace",
    channel_id=None,
    direction~,
    payload_digest~,
    rng_step=id,
    seed=402,
    backend=@core.SimNative,
    label~,
  )
}

///|
fn cia402_trace() -> @trace.TraceLog {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(1, "cia402.controlword.write", "controller", @trace.Tx, 0L, 0L, Some(0x0006)),
  )
  log.append(
    trace_event(2, "cia402.statusword.read", "controller", @trace.Rx, 10L, 10L, Some(0x0021)),
  )
  log.append(
    trace_event(3, "cia402.mode.write", "controller", @trace.Tx, 20L, 20L, Some(8)),
  )
  log.append(
    trace_event(
      4,
      "cia402.target_position.write",
      "controller",
      @trace.Tx,
      30L,
      30L,
      Some(607_000),
    ),
  )
  log.append(
    trace_event(
      5,
      "cia402.actual_position.read",
      "controller",
      @trace.Rx,
      40L,
      40L,
      Some(606_400),
    ),
  )
  log.append(
    trace_event(6, "cia402.fault.detected", "controller", @trace.Rx, 50L, 50L, Some(1)),
  )
  log.append(
    trace_event(7, "cia402.controlword.write", "controller", @trace.Tx, 60L, 60L, Some(0x0080)),
  )
  log.append(
    trace_event(8, "cia402.statusword.read", "controller", @trace.Rx, 70L, 70L, Some(0x0040)),
  )
  log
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
    @profile_cia402.decode_statusword(0x0027U) is
    Some(@profile_cia402.OperationEnabled),
  )
  assert_true(
    @profile_cia402.decode_statusword(0x000FU) is
    Some(@profile_cia402.FaultReactionActive),
  )
  assert_true(
    @profile_cia402.decode_statusword(0x0008U) is Some(@profile_cia402.Fault),
  )
  assert_true(
    @profile_cia402.ControlwordCommand::EnableOperation.controlword_value() is
    Some(0x000FU),
  )
}

///|
test "cia402 object contracts and protocol lint" {
  let registry = @profile_cia402.cia402_object_contracts()
  assert_eq(registry.objects.length(), 6)
  assert_true(registry.lint().passes())
  let protocol = @profile_cia402.cia402_enable_fault_reset_protocol()
  assert_true(protocol.lint(registry).passes())
  let projection = protocol.project(@protocol_ast.role(name="controller"))
  assert_eq(projection.steps.length(), 8)
}

///|
test "cia402 trace passes object and protocol monitors" {
  let trace = cia402_trace()
  let registry = @profile_cia402.cia402_object_contracts()
  let object_report = @isocontract.ObjectMonitor::new(registry~).check_trace(trace)
  assert_true(object_report.passes())
  assert_eq(object_report.checked_events, 8)
  let projection = @profile_cia402.cia402_enable_fault_reset_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let protocol_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(trace)
  assert_true(protocol_report.passes())
  assert_eq(protocol_report.matched_steps, 8)
}

///|
test "cia402 object monitor rejects stale controlword" {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      100,
      "cia402.controlword.write",
      "controller",
      @trace.Tx,
      0L,
      2_000_001L,
      Some(0x0006),
    ),
  )
  let report = @isocontract.ObjectMonitor::new(
    registry=@profile_cia402.cia402_object_contracts(),
  ).check_trace(log)
  assert_true(!report.passes())
}
