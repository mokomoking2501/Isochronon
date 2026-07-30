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
pub(all) struct MoonEcatMediumEvidenceConformanceInput {
  contracts : @isocontract.ContractSet
  protocol : @protocol_ast.GlobalProtocol
  bindings : Array[@adapter.ResolvedProviderBinding]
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
  checked_object_facts : Int
  matched_interactions : Int
  conformance_passes : Bool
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
pub fn moonecat_medium_evidence_contracts() -> @isocontract.ContractSet {
  try! @isocontract.ContractSet::new([
    stage_contract(@medium_evidence.MediumTransport),
    stage_contract(@medium_evidence.NodeModel),
    stage_contract(@medium_evidence.ObjectBinding),
    stage_contract(@medium_evidence.RuntimeEnvelope),
    stage_contract(@medium_evidence.OracleArtifact),
    stage_contract(@medium_evidence.ProfileProtocol),
  ])
}

///|
pub fn moonecat_medium_evidence_bindings() -> Array[
  @adapter.ResolvedProviderBinding,
] {
  [
    @medium_evidence.MediumTransport,
    @medium_evidence.NodeModel,
    @medium_evidence.ObjectBinding,
    @medium_evidence.RuntimeEnvelope,
    @medium_evidence.OracleArtifact,
    @medium_evidence.ProfileProtocol,
  ].map(stage_binding)
}

///|
pub fn moonecat_medium_evidence_protocol() -> @protocol_ast.GlobalProtocol {
  let provider = moonecat_medium_evidence_provider_role()
  let adapter = moonecat_medium_evidence_adapter_role()
  let stages = [
    @medium_evidence.MediumTransport,
    @medium_evidence.NodeModel,
    @medium_evidence.ObjectBinding,
    @medium_evidence.RuntimeEnvelope,
    @medium_evidence.OracleArtifact,
    @medium_evidence.ProfileProtocol,
  ]
  let interactions = stages.map(stage => {
    try! @protocol_ast.Interaction::new(
      from=provider,
      to=adapter,
      label=stage_label(stage),
      contract_id=try! @isocontract.ContractId::new(stage_object_id(stage)),
    )
  })
  try! @protocol_ast.GlobalProtocol::linear(
    protocol_id="MoonEcatMediumEvidenceReadOnly",
    interactions~,
  )
}

///|
pub fn moonecat_medium_evidence_conformance_input(
  report : @medium_evidence.MediumEvidenceReport,
) -> MoonEcatMediumEvidenceConformanceInput {
  {
    contracts: moonecat_medium_evidence_contracts(),
    protocol: moonecat_medium_evidence_protocol(),
    bindings: moonecat_medium_evidence_bindings(),
    trace: moonecat_medium_evidence_trace(report),
  }
}

///|
pub fn MoonEcatMediumEvidenceConformanceInput::verdict(
  self : MoonEcatMediumEvidenceConformanceInput,
) -> @isoconformance.ConformanceVerdict {
  try! @adapter.check_trace(
    contracts=self.contracts,
    protocol=self.protocol,
    bindings=self.bindings,
    trace=self.trace,
  )
}

///|
pub fn moonecat_medium_evidence_adapter_report(
  source : @medium_evidence.MediumEvidenceReport,
) -> MoonEcatMediumEvidenceAdapterReport {
  let conformance_input = moonecat_medium_evidence_conformance_input(source)
  let conformance = conformance_input.verdict()
  let runtime_oracle = moonecat_runtime_envelope_oracle_report()
  {
    provider_id: source.provider_id,
    provider_kind: source.provider_kind,
    section_count: source.section_count(),
    covers_sixpack: source.covers_sixpack(),
    live_claimed: source.live_claimed,
    read_only: true,
    trace_event_count: conformance_input.trace.event_count(),
    checked_object_facts: conformance.checked_object_fact_count(),
    matched_interactions: conformance.matched_interaction_count(),
    conformance_passes: conformance.passes(),
    runtime_oracle_covers_mc1d: runtime_oracle.covers_required_mc1d(),
    runtime_envelope_artifact_ref: section_artifact_ref(
      source,
      @medium_evidence.RuntimeEnvelope,
    ),
    oracle_artifact_ref: section_artifact_ref(
      source,
      @medium_evidence.OracleArtifact,
    ),
    trace_digest: conformance_input.trace.digest().to_hex(),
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
  self.checked_object_facts == 6 &&
  self.matched_interactions == 6 &&
  self.conformance_passes &&
  self.runtime_oracle_covers_mc1d &&
  self.runtime_envelope_artifact_ref != "" &&
  self.oracle_artifact_ref != ""
}

///|
pub fn moonecat_medium_evidence_provider_role() -> @protocol_ast.Role {
  try! @protocol_ast.role(name="moonecat-provider")
}

///|
pub fn moonecat_medium_evidence_adapter_role() -> @protocol_ast.Role {
  try! @protocol_ast.role(name="isochronon-adapter")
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
  try! @isocontract.ObjectContract::new(
    id=try! @isocontract.ContractId::new(stage_object_id(stage)),
    kind=@isocontract.Event,
    schema=@isocontract.TextValue,
    authority=@isocontract.ReadOnly,
  )
}

///|
fn stage_binding(
  stage : @medium_evidence.MediumEvidenceStage,
) -> @adapter.ResolvedProviderBinding {
  try! @adapter.ResolvedProviderBinding::new(
    contract_id=try! @isocontract.ContractId::new(stage_object_id(stage)),
    binding_id="moonecat.medium.evidence." + stage_label(stage),
    provider_id="provider.moonecat",
    medium_id=moonecat_medium_evidence_medium_id(),
    label=stage_label(stage),
    direction=@trace.RxDirection,
    producer=moonecat_medium_evidence_provider_role(),
    address="medium-evidence:" + stage_label(stage),
    codec="moonecat.medium-evidence-text.v1",
    value_source=@adapter.BlobText,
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
