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
test "GlobalProtocol copy owns defensive arrays" {
  let original = @protocol_ast.axis_authority_protocol()
  let copied = original.copy()
  original.messages.clear()
  original.terminal_labels.clear()
  assert_eq(copied.messages.length(), 4)
  assert_true(copied.terminal_labels == ["axis.lifecycle.fault"])
}

///|
test "LocalProtocol and monitor own defensive arrays" {
  let projection = @protocol_ast.axis_authority_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let copied = projection.copy()
  let monitor = @protocol_ast.ProtocolMonitor::new(local_protocol=projection)
  projection.steps.clear()
  projection.terminal_labels.clear()
  assert_eq(copied.steps.length(), 4)
  assert_true(copied.terminal_labels == ["axis.lifecycle.fault"])
  assert_eq(monitor.protocol.steps.length(), 4)
  assert_true(monitor.protocol.terminal_labels == ["axis.lifecycle.fault"])
}

///|
test "protocol monitor can bind role projection to device trace identity" {
  let projection = @protocol_ast.axis_authority_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let device_trace = @trace.TraceLog::new()
  for event in positive_axis_trace().events {
    device_trace.append(
      trace_event(
        event.event_id,
        event.label,
        "cell-0",
        event.direction,
        event.vtime.ns(),
        event.raw_ns,
        event.payload_digest,
      ),
    )
  }
  let default_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(device_trace)
  assert_false(default_report.passes())
  let bound = @protocol_ast.ProtocolMonitor::new(local_protocol=projection).bind_trace_node_id(
    "cell-0",
  )
  assert_eq(bound.trace_node_id, "cell-0")
  let bound_report = bound.check_trace(device_trace)
  assert_true(bound_report.passes())
  assert_eq(bound_report.matched_steps, 4)
  let wrong_report = bound
    .bind_trace_node_id("axis-1")
    .check_trace(device_trace)
  assert_false(wrong_report.passes())

  let wrong_terminal_trace = @trace.TraceLog::new()
  for event in device_trace.events {
    wrong_terminal_trace.append(event)
  }
  wrong_terminal_trace.append(
    trace_event(
      5,
      "axis.lifecycle.fault",
      "axis-1",
      @trace.Fault,
      400L,
      400L,
      None,
    ),
  )
  let wrong_terminal_report = bound.check_trace(wrong_terminal_trace)
  assert_false(wrong_terminal_report.passes())
  assert_eq(
    wrong_terminal_report.violations[0].reason,
    "unexpected terminal trace identity",
  )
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
fn axis_observer_backend() -> @protocol_ast.ObserverBackend {
  @protocol_ast.ObserverBackend::new(
    registry=@isocontract.axis_authority_contracts(),
    protocol=@protocol_ast.axis_authority_protocol(),
    roles=[@protocol_ast.role(name="controller")],
  )
}

///|
fn assert_first_failure(
  report : @protocol_ast.ConformanceReport,
  source : @protocol_ast.ConformanceFailureSource,
  event_id : Int,
  reason : String,
) -> Unit raise {
  guard report.first_failure is Some(failure) else {
    fail("expected first conformance failure")
  }
  assert_true(failure.source == source)
  assert_true(failure.event_id == Some(event_id))
  assert_eq(failure.reason, reason)
}

///|
test "observer backend combines object and protocol verdicts" {
  let report = axis_observer_backend().check_trace(positive_axis_trace())
  assert_true(report.passes())
  assert_eq(report.protocol_id, "AxisAuthority")
  assert_eq(report.checked_events, 4)
  assert_eq(report.matched_steps, 4)
  assert_true(report.object_report.passes())
  assert_eq(report.protocol_reports.length(), 1)
  assert_true(report.protocol_reports[0].passes())
  assert_eq(report.protocol_reports[0].matched_steps, 4)
  assert_true(report.first_failure is None)
}

///|
test "observer backend reports orphan receive as protocol failure" {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      30,
      "axis.statusword.ack",
      "controller",
      @trace.Rx,
      0L,
      0L,
      Some(10),
    ),
  )
  let report = axis_observer_backend().check_trace(log)
  assert_true(!report.passes())
  assert_true(report.object_report.passes())
  assert_eq(report.protocol_reports[0].violations.length(), 2)
  assert_first_failure(
    report,
    @protocol_ast.ProtocolContractFailure,
    30,
    "unexpected protocol message",
  )
}

///|
test "observer backend reports mixed role protocol event" {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      31,
      "axis.lifecycle.enable",
      "controller",
      @trace.Tx,
      0L,
      0L,
      None,
    ),
  )
  log.append(
    trace_event(32, "axis.statusword.ack", "drive", @trace.Rx, 1L, 1L, Some(10)),
  )
  let report = axis_observer_backend().check_trace(log)
  assert_true(!report.passes())
  assert_true(report.object_report.passes())
  assert_eq(report.protocol_reports[0].matched_steps, 1)
  assert_first_failure(
    report,
    @protocol_ast.ProtocolContractFailure,
    32,
    "unexpected protocol message",
  )
}

///|
test "observer backend reports stale command as object failure" {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      40,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      0L,
      1_500_000L,
      Some(1234),
    ),
  )
  let report = axis_observer_backend().check_trace(log)
  assert_true(!report.passes())
  assert_eq(report.object_report.violations.length(), 2)
  assert_first_failure(
    report,
    @protocol_ast.ObjectContractFailure,
    40,
    "max_age_ns exceeded",
  )
}

///|
test "observer backend reports command after fault in both verdicts" {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      50,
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
      51,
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
      52,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      2L,
      2L,
      Some(1),
    ),
  )
  let report = axis_observer_backend().check_trace(log)
  assert_true(!report.passes())
  assert_true(!report.object_report.passes())
  assert_true(!report.protocol_reports[0].passes())
  assert_first_failure(
    report,
    @protocol_ast.ObjectContractFailure,
    52,
    "command observed after terminal fault",
  )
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
  let report = @protocol_ast.ProtocolMonitor::new(local_protocol=projection).check_trace(
    log,
  )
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
  let protocol = @protocol_ast.GlobalProtocol::new(protocol_id="bad").send(
    from=@protocol_ast.role(name="controller"),
    to=@protocol_ast.role(name="drive"),
    label="bad",
    object_id="missing.object",
  )
  let report = protocol.lint(@isocontract.axis_authority_contracts())
  assert_true(!report.passes())
}

///|
fn axis_protocol_json_fixture() -> String {
  let text =
    #|{
    #|  "protocol_id": "AxisAuthority",
    #|  "messages": [
    #|    {
    #|      "from": "controller",
    #|      "to": "drive",
    #|      "label": "axis.lifecycle.enable",
    #|      "object_id": "axis.lifecycle"
    #|    },
    #|    {
    #|      "from": "drive",
    #|      "to": "controller",
    #|      "label": "axis.statusword.ack",
    #|      "object_id": "axis.statusword"
    #|    },
    #|    {
    #|      "from": "controller",
    #|      "to": "drive",
    #|      "label": "axis.target_position.command",
    #|      "object_id": "axis.target_position"
    #|    },
    #|    {
    #|      "from": "drive",
    #|      "to": "controller",
    #|      "label": "axis.actual_position.signal",
    #|      "object_id": "axis.actual_position"
    #|    }
    #|  ],
    #|  "terminal_labels": ["axis.lifecycle.fault"]
    #|}
  text
}

///|
fn axis_protocol_yaml_fixture() -> String {
  let text =
    #|protocol_id: AxisAuthority
    #|message: controller,drive,axis.lifecycle.enable,axis.lifecycle
    #|message: drive,controller,axis.statusword.ack,axis.statusword
    #|message: controller,drive,axis.target_position.command,axis.target_position
    #|message: drive,controller,axis.actual_position.signal,axis.actual_position
    #|terminal_label: axis.lifecycle.fault
  text
}

///|
fn assert_axis_protocol_equivalent(
  loaded : @protocol_ast.GlobalProtocol,
) -> Unit raise {
  let expected = @protocol_ast.axis_authority_protocol()
  assert_eq(loaded.protocol_id, expected.protocol_id)
  assert_eq(loaded.messages.length(), expected.messages.length())
  for index in 0..<expected.messages.length() {
    assert_true(loaded.messages[index] == expected.messages[index])
  }
  assert_eq(loaded.terminal_labels.length(), expected.terminal_labels.length())
  for index in 0..<expected.terminal_labels.length() {
    assert_eq(loaded.terminal_labels[index], expected.terminal_labels[index])
  }
  assert_true(loaded.lint(@isocontract.axis_authority_contracts()).passes())
  assert_eq(
    loaded.project(@protocol_ast.role(name="controller")).steps.length(),
    4,
  )
}

///|
test "protocol ingest loads axis JSON fixture equivalent to typed builder" {
  assert_axis_protocol_equivalent(
    @protocol_ast.parse_global_protocol_json(axis_protocol_json_fixture()),
  )
}

///|
test "protocol ingest loads axis YAML fixture equivalent to typed builder" {
  assert_axis_protocol_equivalent(
    @protocol_ast.parse_global_protocol_yaml(axis_protocol_yaml_fixture()),
  )
}

///|
test "protocol ingest text auto-detects JSON and YAML fixtures" {
  assert_axis_protocol_equivalent(
    @protocol_ast.parse_global_protocol_text(axis_protocol_json_fixture()),
  )
  assert_axis_protocol_equivalent(
    @protocol_ast.parse_global_protocol_text(axis_protocol_yaml_fixture()),
  )
}

///|
test "protocol ingest rejects empty role" {
  let bad =
    #|protocol_id: AxisAuthority
    #|message: ,drive,axis.lifecycle.enable,axis.lifecycle
  let result : Result[@protocol_ast.GlobalProtocol, Error] = Result::Ok(
    @protocol_ast.parse_global_protocol_yaml(bad),
  ) catch {
    err => Result::Err(err)
  }
  guard result is Err(@protocol_ast.ProtocolIngestError::InvalidField(_, _)) else {
    fail("expected invalid role ingest error")
  }
}

///|
test "protocol ingest lint reports self send" {
  let text =
    #|protocol_id: AxisAuthority
    #|message: controller,controller,axis.lifecycle.enable,axis.lifecycle
  let protocol = @protocol_ast.parse_global_protocol_yaml(text)
  let report = protocol.lint(@isocontract.axis_authority_contracts())
  assert_true(!report.passes())
  assert_eq(report.issues[0].message, "self send is not allowed")
}

///|
test "protocol ingest lint reports unknown object" {
  let text =
    #|{
    #|  "protocol_id": "AxisAuthority",
    #|  "messages": [
    #|    {
    #|      "from": "controller",
    #|      "to": "drive",
    #|      "label": "axis.bad",
    #|      "object_id": "axis.missing"
    #|    }
    #|  ]
    #|}
  let protocol = @protocol_ast.parse_global_protocol_json(text)
  let report = protocol.lint(@isocontract.axis_authority_contracts())
  assert_true(!report.passes())
  assert_eq(report.issues[0].message, "unknown object_id axis.missing")
}
