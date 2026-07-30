///|
/// Read-only MoonECAT medium evidence consumer for MC1E.

///|
pub fn package_id() -> String {
  "fieldbus_core/moonecat_medium_evidence_adapter"
}

///|
pub fn moonecat_medium_evidence_medium_id() -> String {
  "moonecat.medium.evidence"
}

///|
pub(all) struct MoonEcatMediumEvidenceMonitorInput {
  registry : @isocontract.ContractRegistry
  protocol : @protocol_ast.GlobalProtocol
  roles : Array[@protocol_ast.Role]
  trace : @trace.RunTraceArtifact
}

///|
pub(all) struct MoonEcatMediumEvidenceAdapterReport {
  provider_id : String
  provider_kind : String
  section_count : Int
  covers_sixpack : Bool
  live_claimed : Bool
  read_only : Bool
  trace_event_count : Int
  object_checked_events : Int
  protocol_matched_steps : Int
  monitor_passes : Bool
  runtime_oracle_covers_mc1d : Bool
  runtime_envelope_artifact_ref : String
  oracle_artifact_ref : String
  trace_digest : String
} derive(Eq, Debug)

///|
pub fn moonecat_runtime_envelope_oracle_report() -> @medium_envelope_oracle_evidence.RuntimeEnvelopeOracleEvidenceReport {
  @medium_envelope_oracle_evidence.runtime_envelope_oracle_evidence_report()
}

///|
pub fn moonecat_medium_evidence_trace(
  report : @medium_evidence.MediumEvidenceReport,
) -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed=901,
    backend_mode=@core.ReplayMode,
    source="moonecat-medium-evidence",
  )
  for index, section in report.sections {
    let event_id = index + 1
    section_event(recorder, section, event_id)
  }
  try! recorder.finish_committed()
}

///|
pub fn moonecat_medium_evidence_contracts() -> @isocontract.ContractRegistry {
  let registry = @isocontract.ContractRegistry::new()
  registry.register(stage_contract(@medium_evidence.MediumTransport))
  registry.register(stage_contract(@medium_evidence.NodeModel))
  registry.register(stage_contract(@medium_evidence.ObjectBinding))
  registry.register(stage_contract(@medium_evidence.RuntimeEnvelope))
  registry.register(stage_contract(@medium_evidence.OracleArtifact))
  registry.register(stage_contract(@medium_evidence.ProfileProtocol))
  registry
}

///|
pub fn moonecat_medium_evidence_protocol() -> @protocol_ast.GlobalProtocol {
  let provider = moonecat_medium_evidence_provider_role()
  let adapter = moonecat_medium_evidence_adapter_role()
  @protocol_ast.GlobalProtocol::new(
    protocol_id="MoonEcatMediumEvidenceReadOnly",
  )
  .send(
    from=provider,
    to=adapter,
    label=stage_label(@medium_evidence.MediumTransport),
    object_id=stage_object_id(@medium_evidence.MediumTransport),
  )
  .send(
    from=provider,
    to=adapter,
    label=stage_label(@medium_evidence.NodeModel),
    object_id=stage_object_id(@medium_evidence.NodeModel),
  )
  .send(
    from=provider,
    to=adapter,
    label=stage_label(@medium_evidence.ObjectBinding),
    object_id=stage_object_id(@medium_evidence.ObjectBinding),
  )
  .send(
    from=provider,
    to=adapter,
    label=stage_label(@medium_evidence.RuntimeEnvelope),
    object_id=stage_object_id(@medium_evidence.RuntimeEnvelope),
  )
  .send(
    from=provider,
    to=adapter,
    label=stage_label(@medium_evidence.OracleArtifact),
    object_id=stage_object_id(@medium_evidence.OracleArtifact),
  )
  .send(
    from=provider,
    to=adapter,
    label=stage_label(@medium_evidence.ProfileProtocol),
    object_id=stage_object_id(@medium_evidence.ProfileProtocol),
  )
}

///|
pub fn moonecat_medium_evidence_monitor_input(
  report : @medium_evidence.MediumEvidenceReport,
) -> MoonEcatMediumEvidenceMonitorInput {
  {
    registry: moonecat_medium_evidence_contracts(),
    protocol: moonecat_medium_evidence_protocol(),
    roles: [moonecat_medium_evidence_adapter_role()],
    trace: moonecat_medium_evidence_trace(report),
  }
}

///|
pub fn MoonEcatMediumEvidenceMonitorInput::observer_backend(
  self : MoonEcatMediumEvidenceMonitorInput,
) -> @protocol_ast.ObserverBackend {
  @protocol_ast.ObserverBackend::new(
    registry=self.registry,
    protocol=self.protocol,
    roles=self.roles,
  )
}

///|
pub fn MoonEcatMediumEvidenceMonitorInput::object_report(
  self : MoonEcatMediumEvidenceMonitorInput,
) -> @isocontract.ObjectMonitorReport {
  @isocontract.ObjectMonitor::new(registry=self.registry).check_trace(
    self.trace,
  )
}

///|
pub fn MoonEcatMediumEvidenceMonitorInput::conformance_report(
  self : MoonEcatMediumEvidenceMonitorInput,
) -> @protocol_ast.ConformanceReport {
  self.observer_backend().check_trace(self.trace)
}

///|
pub fn moonecat_medium_evidence_adapter_report(
  source : @medium_evidence.MediumEvidenceReport,
) -> MoonEcatMediumEvidenceAdapterReport {
  let monitor_input = moonecat_medium_evidence_monitor_input(source)
  let conformance = monitor_input.conformance_report()
  let runtime_oracle = moonecat_runtime_envelope_oracle_report()
  {
    provider_id: source.provider_id,
    provider_kind: source.provider_kind,
    section_count: source.section_count(),
    covers_sixpack: source.covers_sixpack(),
    live_claimed: source.live_claimed,
    read_only: true,
    trace_event_count: monitor_input.trace.event_count(),
    object_checked_events: conformance.checked_events,
    protocol_matched_steps: conformance.matched_steps,
    monitor_passes: conformance.passes(),
    runtime_oracle_covers_mc1d: runtime_oracle.covers_required_mc1d(),
    runtime_envelope_artifact_ref: section_artifact_ref(
      source,
      @medium_evidence.RuntimeEnvelope,
    ),
    oracle_artifact_ref: section_artifact_ref(
      source,
      @medium_evidence.OracleArtifact,
    ),
    trace_digest: monitor_input.trace.digest().to_hex(),
  }
}

///|
pub fn MoonEcatMediumEvidenceAdapterReport::passes(
  self : MoonEcatMediumEvidenceAdapterReport,
) -> Bool {
  self.read_only &&
  self.covers_sixpack &&
  !self.live_claimed &&
  self.trace_event_count == 6 &&
  self.object_checked_events == 6 &&
  self.protocol_matched_steps == 6 &&
  self.monitor_passes &&
  self.runtime_oracle_covers_mc1d &&
  self.runtime_envelope_artifact_ref != "" &&
  self.oracle_artifact_ref != ""
}

///|
pub fn moonecat_medium_evidence_provider_role() -> @protocol_ast.Role {
  @protocol_ast.role(name="moonecat-provider")
}

///|
pub fn moonecat_medium_evidence_adapter_role() -> @protocol_ast.Role {
  @protocol_ast.role(name="isochronon-adapter")
}

///|
fn section_event(
  recorder : @trace.TraceRecorder,
  section : @medium_evidence.MediumEvidenceSection,
  event_id : Int,
) -> Unit {
  let time_ns = Int64::from_int(event_id) * 1_000_000L
  let blob_digest = try! recorder.record_text_blob(
    section_digest(section, event_id).to_string(),
  )
  ignore(
    try! recorder.record(
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="simulation"),
        ns=time_ns,
      ),
      kind=@trace.RxPolled,
      backend_mode=@core.ReplayMode,
      lease_id=None,
      blob_digest=Some(blob_digest),
      source=moonecat_medium_evidence_adapter_role().label(),
      medium=moonecat_medium_evidence_medium_id(),
      channel_id=None,
      direction=@trace.RxDirection,
      observed_ns=Some(time_ns),
      detail=stage_label(section.stage),
    ),
  )
}

///|
fn stage_contract(
  stage : @medium_evidence.MediumEvidenceStage,
) -> @isocontract.ObjectContract {
  @isocontract.ObjectContract::make(
    id=stage_object_id(stage),
    kind=@isocontract.Event,
    schema=@isocontract.Text,
    timing=@isocontract.TimingContract::make(max_age_ns=1_000_000L),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  ).with_binding(stage_binding(stage))
}

///|
fn stage_binding(
  stage : @medium_evidence.MediumEvidenceStage,
) -> @isocontract.ObjectBinding {
  @isocontract.ObjectBinding::make(
    object_id=stage_object_id(stage),
    binding_id="moonecat.medium.evidence." + stage_label(stage),
    medium_id=moonecat_medium_evidence_medium_id(),
    label=stage_label(stage),
    direction=@trace.RxDirection,
  )
}

///|
fn stage_label(stage : @medium_evidence.MediumEvidenceStage) -> String {
  @medium_evidence.medium_evidence_stage_label(stage)
}

///|
fn stage_object_id(stage : @medium_evidence.MediumEvidenceStage) -> String {
  "moonecat." + stage_label(stage)
}

///|
fn section_digest(
  section : @medium_evidence.MediumEvidenceSection,
  event_id : Int,
) -> Int {
  event_id * 1000 +
  stage_code(section.stage) * 100 +
  boundary_code(section.boundary) * 10 +
  artifact_flag(section.artifact_ref)
}

///|
fn stage_code(stage : @medium_evidence.MediumEvidenceStage) -> Int {
  match stage {
    @medium_evidence.MediumTransport => 1
    @medium_evidence.NodeModel => 2
    @medium_evidence.ObjectBinding => 3
    @medium_evidence.RuntimeEnvelope => 4
    @medium_evidence.OracleArtifact => 5
    @medium_evidence.ProfileProtocol => 6
  }
}

///|
fn boundary_code(boundary : @medium_evidence.MediumEvidenceBoundary) -> Int {
  match boundary {
    @medium_evidence.StaticSchema => 1
    @medium_evidence.MockSimulation => 2
    @medium_evidence.Replay => 3
    @medium_evidence.NativeOffline => 4
    @medium_evidence.LiveHardware => 5
    @medium_evidence.ExternalTool => 6
  }
}

///|
fn artifact_flag(value : String?) -> Int {
  match value {
    Some(_) => 1
    None => 0
  }
}

///|
fn section_artifact_ref(
  report : @medium_evidence.MediumEvidenceReport,
  stage : @medium_evidence.MediumEvidenceStage,
) -> String {
  for section in report.sections {
    if section.stage == stage {
      match section.artifact_ref {
        Some(value) => return value
        None => return ""
      }
    }
  }
  ""
}
