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
    seed=42,
    backend=@core.SimNative,
    label~,
  )
}

///|
fn positive_axis_trace() -> @trace.TraceLog {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      1,
      "axis.lifecycle.enable",
      "controller",
      @trace.Tx,
      0L,
      0L,
      None,
    ),
  )
  log.append(
    trace_event(
      2,
      "axis.statusword.ack",
      "controller",
      @trace.Rx,
      100L,
      100L,
      Some(10),
    ),
  )
  log.append(
    trace_event(
      3,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      200L,
      200L,
      Some(1234),
    ),
  )
  log.append(
    trace_event(
      4,
      "axis.actual_position.signal",
      "controller",
      @trace.Rx,
      300L,
      300L,
      Some(1200),
    ),
  )
  log
}

///|
test "axis authority protocol projects and lints" {
  let protocol = @protocol_ast.axis_authority_protocol()
  let contracts = @isocontract.axis_authority_contracts()
  assert_true(protocol.lint(contracts).passes())
  let projection = protocol.project(@protocol_ast.role(name="controller"))
  assert_eq(projection.protocol_id, "AxisAuthority")
  assert_eq(projection.steps.length(), 4)
  assert_eq(projection.steps[0].label, "axis.lifecycle.enable")
  assert_true(projection.steps[0].direction is @protocol_ast.Send)
  assert_true(projection.steps[1].direction is @protocol_ast.Receive)
}

///|
test "same trace passes object monitor and protocol monitor" {
  let trace = positive_axis_trace()
  let object_report = @isocontract.ObjectMonitor::new(
    registry=@isocontract.axis_authority_contracts(),
  ).check_trace(trace)
  let projection = @protocol_ast.axis_authority_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let protocol_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(trace)
  assert_true(object_report.passes())
  assert_true(protocol_report.passes())
  assert_eq(protocol_report.matched_steps, 4)
}

///|
test "protocol monitor rejects out of order ack" {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      10,
      "axis.statusword.ack",
      "controller",
      @trace.Rx,
      0L,
      0L,
      Some(10),
    ),
  )
  log.append(
    trace_event(
      11,
      "axis.lifecycle.enable",
      "controller",
      @trace.Tx,
      1L,
      1L,
      None,
    ),
  )
  let projection = @protocol_ast.axis_authority_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(log)
  assert_true(!report.passes())
  assert_eq(report.violations[0].observed_label, "axis.statusword.ack")
}

///|
test "protocol and object monitors reject command after fault" {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      20,
      "axis.lifecycle.enable",
      "controller",
      @trace.Tx,
      0L,
      0L,
      None,
    ),
  )
  log.append(
    trace_event(
      21,
      "axis.lifecycle.fault",
      "controller",
      @trace.Fault,
      1L,
      1L,
      None,
    ),
  )
  log.append(
    trace_event(
      22,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      2L,
      2L,
      Some(1),
    ),
  )
  let object_report = @isocontract.ObjectMonitor::new(
    registry=@isocontract.axis_authority_contracts(),
  ).check_trace(log)
  let projection = @protocol_ast.axis_authority_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let protocol_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(log)
  assert_true(!object_report.passes())
  assert_true(!protocol_report.passes())
}

///|
test "protocol lint rejects unknown object" {
  let protocol = @protocol_ast.GlobalProtocol::new(protocol_id="bad")
    .send(
      from=@protocol_ast.role(name="controller"),
      to=@protocol_ast.role(name="drive"),
      label="bad",
      object_id="missing.object",
    )
  let report = protocol.lint(@isocontract.axis_authority_contracts())
  assert_true(!report.passes())
}
