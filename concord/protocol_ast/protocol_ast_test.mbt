///|
struct ProtocolTraceSpec {
  label : String
  source : String
  direction : @trace.RunDirection
  payload_value : Int?
}

///|
fn protocol_trace(specs : Array[ProtocolTraceSpec]) -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed=42,
    source="protocol-ast-test",
  )
  for index, spec in specs {
    let blob_digest = match spec.payload_value {
      Some(value) => Some(try! recorder.record_text_blob(value.to_string()))
      None => None
    }
    ignore(
      try! recorder.record(
        parent_id=None,
        at=@clock.DomainInstant::new(
          domain=@clock.DomainId::new(name="simulation"),
          ns=index.to_int64() * 100L,
        ),
        kind=match spec.direction {
          @trace.TxDirection => @trace.TxSubmitted
          @trace.RxDirection => @trace.RxPolled
          @trace.FaultDirection => @trace.FaultDecision
          @trace.MetaDirection | @trace.ProbeDirection =>
            @trace.ScenarioTransition
        },
        backend_mode=@core.SimulationMode,
        lease_id=None,
        blob_digest~,
        source=spec.source,
        medium="trace",
        channel_id=None,
        direction=spec.direction,
        observed_ns=Some(index.to_int64() * 100L),
        detail=spec.label,
      ),
    )
  }
  try! recorder.finish_committed()
}

///|
fn positive_axis_trace() -> @trace.RunTraceArtifact {
  protocol_trace([
    {
      label: "axis.lifecycle.enable",
      source: "controller",
      direction: @trace.TxDirection,
      payload_value: None,
    },
    {
      label: "axis.statusword.ack",
      source: "controller",
      direction: @trace.RxDirection,
      payload_value: Some(10),
    },
    {
      label: "axis.target_position.command",
      source: "controller",
      direction: @trace.TxDirection,
      payload_value: Some(1234),
    },
    {
      label: "axis.actual_position.signal",
      source: "controller",
      direction: @trace.RxDirection,
      payload_value: Some(1200),
    },
  ])
}

///|
test "global protocol projects, lints, and defensively copies" {
  let protocol = @protocol_ast.axis_authority_protocol()
  assert_true(protocol.lint(@isocontract.axis_authority_contracts()).passes())
  let projection = protocol.project(@protocol_ast.role(name="controller"))
  assert_eq(projection.steps.length(), 4)
  assert_true(projection.steps[0].direction is @protocol_ast.Send)
  let copied = protocol.copy()
  protocol.messages.clear()
  assert_eq(copied.messages.length(), 4)
}

///|
test "same RunTrace passes object, protocol, and combined checks" {
  let trace = positive_axis_trace()
  let object_report = @isocontract.ObjectMonitor::new(
    registry=@isocontract.axis_authority_contracts(),
  ).check_trace(trace)
  let protocol_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=@protocol_ast.axis_authority_protocol().project(
      @protocol_ast.role(name="controller"),
    ),
  ).check_trace(trace)
  let combined = @protocol_ast.ObserverBackend::new(
    registry=@isocontract.axis_authority_contracts(),
    protocol=@protocol_ast.axis_authority_protocol(),
    roles=[@protocol_ast.role(name="controller")],
  ).check_trace(trace)
  assert_true(object_report.passes())
  assert_true(protocol_report.passes())
  assert_true(combined.passes())
  assert_eq(combined.matched_steps, 4)
}

///|
test "protocol monitor rejects out-of-order message" {
  let trace = protocol_trace([
    {
      label: "axis.statusword.ack",
      source: "controller",
      direction: @trace.RxDirection,
      payload_value: Some(10),
    },
    {
      label: "axis.lifecycle.enable",
      source: "controller",
      direction: @trace.TxDirection,
      payload_value: None,
    },
  ])
  let report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=@protocol_ast.axis_authority_protocol().project(
      @protocol_ast.role(name="controller"),
    ),
  ).check_trace(trace)
  assert_false(report.passes())
  assert_eq(report.violations[0].reason, "unexpected protocol message")
}

///|
test "trace identity binding is explicit" {
  let device_trace = protocol_trace([
    {
      label: "axis.lifecycle.enable",
      source: "cell-0",
      direction: @trace.TxDirection,
      payload_value: None,
    },
    {
      label: "axis.statusword.ack",
      source: "cell-0",
      direction: @trace.RxDirection,
      payload_value: Some(10),
    },
    {
      label: "axis.target_position.command",
      source: "cell-0",
      direction: @trace.TxDirection,
      payload_value: Some(1234),
    },
    {
      label: "axis.actual_position.signal",
      source: "cell-0",
      direction: @trace.RxDirection,
      payload_value: Some(1200),
    },
  ])
  let projection = @protocol_ast.axis_authority_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  assert_false(
    @protocol_ast.ProtocolMonitor::new(local_protocol=projection)
    .check_trace(device_trace)
    .passes(),
  )
  assert_true(
    @protocol_ast.ProtocolMonitor::new(local_protocol=projection)
    .bind_trace_node_id("cell-0")
    .check_trace(device_trace)
    .passes(),
  )
}

///|
test "terminal event prevents later protocol messages" {
  let trace = protocol_trace([
    {
      label: "axis.lifecycle.fault",
      source: "controller",
      direction: @trace.FaultDirection,
      payload_value: None,
    },
    {
      label: "axis.lifecycle.enable",
      source: "controller",
      direction: @trace.TxDirection,
      payload_value: None,
    },
  ])
  let report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=@protocol_ast.axis_authority_protocol().project(
      @protocol_ast.role(name="controller"),
    ),
  ).check_trace(trace)
  assert_false(report.passes())
  assert_true(
    report.violations.any(violation => {
      violation.reason == "protocol message observed after terminal label"
    }),
  )
}
