///|
struct ContractTraceSpec {
  label : String
  source : String
  direction : @trace.RunDirection
  at_ns : Int64
  observed_ns : Int64
  payload_value : Int?
}

///|
fn contract_trace(specs : Array[ContractTraceSpec]) -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed=42,
    source="isocontract-test",
  )
  for spec in specs {
    let blob_digest = match spec.payload_value {
      Some(value) => Some(try! recorder.record_text_blob(value.to_string()))
      None => None
    }
    ignore(
      try! recorder.record(
        parent_id=None,
        at=@clock.DomainInstant::new(
          domain=@clock.DomainId::new(name="simulation"),
          ns=spec.at_ns,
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
        observed_ns=Some(spec.observed_ns),
        detail=spec.label,
      ),
    )
  }
  try! recorder.finish_committed()
}

///|
fn axis_trace() -> @trace.RunTraceArtifact {
  contract_trace([
    {
      label: "axis.lifecycle.enable",
      source: "controller",
      direction: @trace.TxDirection,
      at_ns: 0L,
      observed_ns: 0L,
      payload_value: None,
    },
    {
      label: "axis.statusword.ack",
      source: "controller",
      direction: @trace.RxDirection,
      at_ns: 100L,
      observed_ns: 100L,
      payload_value: Some(10),
    },
    {
      label: "axis.target_position.command",
      source: "controller",
      direction: @trace.TxDirection,
      at_ns: 200L,
      observed_ns: 200L,
      payload_value: Some(1234),
    },
    {
      label: "axis.actual_position.signal",
      source: "controller",
      direction: @trace.RxDirection,
      at_ns: 300L,
      observed_ns: 300L,
      payload_value: Some(1200),
    },
  ])
}

///|
test "axis authority registry lints and accepts canonical RunTrace input" {
  let registry = @isocontract.axis_authority_contracts()
  assert_true(registry.lint().passes())
  let report = @isocontract.ObjectMonitor::new(registry~).check_trace(
    axis_trace(),
  )
  assert_true(report.passes())
  assert_eq(report.checked_events, 4)
}

///|
test "object monitor rejects stale and unauthorized command" {
  let registry = @isocontract.axis_authority_contracts()
  let trace = contract_trace([
    {
      label: "axis.target_position.command",
      source: "remote",
      direction: @trace.TxDirection,
      at_ns: 0L,
      observed_ns: 2_000_001L,
      payload_value: Some(123),
    },
  ])
  let report = @isocontract.ObjectMonitor::new(registry~).check_trace(trace)
  assert_false(report.passes())
  assert_true(
    report.violations.any(violation => {
      violation.kind == @isocontract.AuthorityViolation
    }),
  )
  assert_true(
    report.violations.any(violation => {
      violation.kind == @isocontract.TimingViolation
    }),
  )
}

///|
test "object monitor rejects command after terminal fault" {
  let trace = contract_trace([
    {
      label: "axis.lifecycle.fault",
      source: "controller",
      direction: @trace.FaultDirection,
      at_ns: 0L,
      observed_ns: 0L,
      payload_value: None,
    },
    {
      label: "axis.target_position.command",
      source: "controller",
      direction: @trace.TxDirection,
      at_ns: 10L,
      observed_ns: 10L,
      payload_value: Some(1),
    },
  ])
  let report = @isocontract.ObjectMonitor::new(
    registry=@isocontract.axis_authority_contracts(),
  ).check_trace(trace)
  assert_false(report.passes())
  assert_true(
    report.violations.any(violation => {
      violation.kind == @isocontract.TerminalFaultViolation
    }),
  )
}

///|
test "timeout action assessment binds the canonical event id" {
  let trace = contract_trace([
    {
      label: "axis.target_position.command",
      source: "controller",
      direction: @trace.TxDirection,
      at_ns: 0L,
      observed_ns: 2_000_001L,
      payload_value: Some(123),
    },
  ])
  let assessment = @isocontract.ObjectMonitor::new(
    registry=@isocontract.axis_authority_contracts(),
  ).assess_trace(trace, [
    @isocontract.ObjectTimeoutActionObservation::make(
      object_id="axis.target_position",
      trigger_event_id=1,
      action="hold_last",
    ),
  ])
  assert_eq(assessment.timeout_action_matched_count, 1)
  assert_eq(assessment.timeout_action_missing_count, 0)
}

///|
test "binding lint rejects direction mismatch and empty timeout action" {
  let command = @isocontract.ObjectContract::make(
    id="axis.bad-command",
    kind=@isocontract.Command,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(valid_for_ns=1_000L),
    safety=@isocontract.SafetyContract::make(
      authority=@isocontract.Role("controller"),
      timeout_action="",
    ),
  ).with_binding(
    @isocontract.ObjectBinding::make(
      object_id="axis.bad-command",
      binding_id="trace.axis.bad-command",
      medium_id="trace",
      label="axis.bad-command",
      direction=@trace.RxDirection,
      authority=@isocontract.Role("controller"),
    ),
  )
  let report = @isocontract.ContractRegistry::new().with_object(command).lint()
  assert_false(report.passes())
  assert_true(report.issues.length() >= 2)
}
