///|
/// Scenario-driven CiA 402 closed-loop fixture for offline conformance.
///
/// Protocol semantics stay in this provider package. Lockwire owns only the
/// SimulationKernel, fault execution chain, and canonical RunTrace.

///|
pub fn package_id() -> String {
  "fieldbus_core/cia402_scenario_loop"
}

///|
pub(all) enum Cia402ScenarioVariant {
  Nominal
  StaleCommand
  OutOfOrderStatus
  InjectedFault
} derive(Eq, Debug)

///|
pub fn Cia402ScenarioVariant::label(self : Cia402ScenarioVariant) -> String {
  match self {
    Nominal => "nominal"
    StaleCommand => "stale_command"
    OutOfOrderStatus => "out_of_order_status"
    InjectedFault => "injected_fault"
  }
}

///|
pub(all) struct Cia402ScenarioReport {
  seed : Int
  backend : @core.BackendMode
  variant : Cia402ScenarioVariant
  trace : @trace.RunTraceArtifact
  scenario_fingerprint : @core.SimulationFingerprint
  fault_report : @fault.FaultReport
  conformance : @isoconformance.ConformanceVerdict
}

///|
pub(all) struct Cia402ConformanceArtifact {
  scenario : Cia402ScenarioReport
  trace_artifact : @trace.RunTraceArtifact
  summary : String
}

///|
pub fn Cia402ScenarioReport::passes(self : Cia402ScenarioReport) -> Bool {
  self.conformance.passes() && @trace.TraceChecker::new(self.trace).passes()
}

///|
pub fn Cia402ScenarioReport::conformance_summary(
  self : Cia402ScenarioReport,
) -> String {
  "scenario=cia402" +
  "|variant=" +
  self.variant.label() +
  "|seed=" +
  self.seed.to_string() +
  "|backend=" +
  self.backend.label() +
  "|passes=" +
  bool_text(self.passes()) +
  "|event_count=" +
  self.trace.event_count().to_string() +
  "|matched_interactions=" +
  self.conformance.matched_interaction_count().to_string() +
  "|first_failure=" +
  conformance_failure_text(self.conformance.violations().get(0))
}

///|
pub fn Cia402ScenarioReport::to_conformance_artifact(
  self : Cia402ScenarioReport,
) -> Cia402ConformanceArtifact {
  {
    scenario: self,
    trace_artifact: self.trace,
    summary: self.conformance_summary(),
  }
}

///|
pub fn Cia402ConformanceArtifact::passes(
  self : Cia402ConformanceArtifact,
) -> Bool {
  self.scenario.passes() &&
  @trace.TraceChecker::new(self.trace_artifact).passes()
}

///|
pub fn run_cia402_conformance_artifact(
  seed~ : Int,
  backend? : @core.BackendMode = @core.SimulationMode,
  variant? : Cia402ScenarioVariant = Nominal,
) -> Cia402ConformanceArtifact {
  run_cia402_scenario(seed~, backend~, variant~).to_conformance_artifact()
}

///|
pub fn run_cia402_scenario(
  seed~ : Int,
  backend? : @core.BackendMode = @core.SimulationMode,
  variant? : Cia402ScenarioVariant = Nominal,
) -> Cia402ScenarioReport {
  let kernel = @sim.SimulationKernel::new(
    domain=@clock.DomainId::new(name="simulation"),
    seed~,
  )
  let recorder = @trace.TraceRecorder::fixture(
    seed~,
    backend_mode=backend,
    source="cia402-deterministic-runner",
  )
  let fault_plan = @fault.FaultPlan::new(seed~)
  if variant is InjectedFault {
    fault_plan.add_rule(try! @fault.FaultRule::new(@fault.Drop, @fault.Once))
  }
  let fault_engine = @fault.FaultEngine::offline(fault_plan.compile())
  match variant {
    OutOfOrderStatus => {
      emit_profile_event(
        kernel,
        recorder,
        backend,
        delay_ns=0L,
        label="cia402.statusword.read",
        direction=@trace.RxDirection,
        payload_value=Some(0x0021),
      )
      emit_profile_event(
        kernel,
        recorder,
        backend,
        delay_ns=10L,
        label="cia402.controlword.write",
        direction=@trace.TxDirection,
        payload_value=Some(0x0006),
      )
    }
    _ => {
      emit_profile_event(
        kernel,
        recorder,
        backend,
        delay_ns=0L,
        observed_offset_ns=if variant is StaleCommand { 2_000_001L } else { 0L },
        label="cia402.controlword.write",
        direction=@trace.TxDirection,
        payload_value=Some(0x0006),
      )
      emit_profile_event(
        kernel,
        recorder,
        backend,
        delay_ns=10L,
        label="cia402.statusword.read",
        direction=@trace.RxDirection,
        payload_value=Some(0x0021),
      )
    }
  }
  emit_profile_event(
    kernel,
    recorder,
    backend,
    delay_ns=10L,
    label="cia402.mode.write",
    direction=@trace.TxDirection,
    payload_value=Some(0x08),
  )
  emit_profile_event(
    kernel,
    recorder,
    backend,
    delay_ns=10L,
    label="cia402.target_position.write",
    direction=@trace.TxDirection,
    payload_value=Some(607_000),
  )
  emit_profile_event(
    kernel,
    recorder,
    backend,
    delay_ns=10L,
    label="cia402.actual_position.read",
    direction=@trace.RxDirection,
    payload_value=Some(606_400),
  )
  emit_profile_event(
    kernel,
    recorder,
    backend,
    delay_ns=10L,
    label="cia402.fault.detected",
    direction=@trace.RxDirection,
    payload_value=Some(1),
  )
  if variant is InjectedFault {
    let outcome = try! fault_engine.apply(
      @fault.TxFaultLane,
      b"cia402.injected-fault",
    )
    match outcome.hit {
      Some(hit) =>
        ignore(
          try! recorder.record(
            parent_id=None,
            at=kernel.now(),
            kind=@trace.FaultDecision,
            backend_mode=backend,
            lease_id=None,
            blob_digest=None,
            source="gateway",
            medium="trace",
            channel_id=None,
            direction=@trace.FaultDirection,
            observed_ns=Some(kernel.now().ns()),
            detail=hit.label,
          ),
        )
      None => ()
    }
  }
  emit_profile_event(
    kernel,
    recorder,
    backend,
    delay_ns=10L,
    label="cia402.controlword.write",
    direction=@trace.TxDirection,
    payload_value=Some(0x0080),
  )
  emit_profile_event(
    kernel,
    recorder,
    backend,
    delay_ns=10L,
    label="cia402.statusword.read",
    direction=@trace.RxDirection,
    payload_value=Some(0x0040),
  )
  let trace = try! recorder.finish_committed()
  {
    seed,
    backend,
    variant,
    trace,
    scenario_fingerprint: kernel.fingerprint(),
    fault_report: fault_engine.report(),
    conformance: @moonecat_cia402_adapter.moonecat_cia402_conformance_verdict_for_trace(
      trace,
    ),
  }
}

///|
fn emit_profile_event(
  kernel : @sim.SimulationKernel,
  recorder : @trace.TraceRecorder,
  backend : @core.BackendMode,
  delay_ns~ : Int64,
  observed_offset_ns? : Int64 = 0L,
  label~ : String,
  direction~ : @trace.RunDirection,
  payload_value~ : Int?,
) -> Unit {
  let target_ns = kernel.now().ns() + delay_ns
  ignore(
    try! kernel.schedule(
      logical_time_ns=target_ns,
      priority=0,
      label="cia402.scenario-step",
    ),
  )
  try! kernel.advance(target_ns)
  ignore(kernel.next_ready())
  let blob_digest = match payload_value {
    Some(value) => Some(try! recorder.record_text_blob(value.to_string()))
    None => None
  }
  ignore(
    try! recorder.record(
      parent_id=None,
      at=kernel.now(),
      kind=direction_event_kind(direction),
      backend_mode=backend,
      lease_id=None,
      blob_digest~,
      source="controller",
      medium="trace",
      channel_id=None,
      direction~,
      observed_ns=Some(target_ns + observed_offset_ns),
      detail=label,
    ),
  )
}

///|
fn direction_event_kind(direction : @trace.RunDirection) -> @trace.RunEventKind {
  match direction {
    @trace.TxDirection => @trace.TxSubmitted
    @trace.RxDirection => @trace.RxPolled
    @trace.FaultDirection => @trace.FaultDecision
    @trace.MetaDirection => @trace.ScenarioTransition
    @trace.ProbeDirection => @trace.ScenarioTransition
  }
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
fn conformance_failure_text(
  failure : @isoconformance.ConformanceViolation?,
) -> String {
  match failure {
    None => "none"
    Some(failure) =>
      failure.kind.label() +
      ":" +
      event_option_text(failure.event_id) +
      ":" +
      string_option_text(failure.role) +
      ":" +
      failure.message
  }
}

///|
fn event_option_text(value : Int64?) -> String {
  match value {
    Some(event_id) => event_id.to_string()
    None => "none"
  }
}

///|
fn string_option_text(value : String?) -> String {
  match value {
    Some(value) => value
    None => "none"
  }
}
