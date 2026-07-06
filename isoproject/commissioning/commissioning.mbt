///|
/// Offline commissioning report skeleton for IsoProject run plans.

///|
pub fn package_id() -> String {
  "isoproject/commissioning"
}

///|
pub(all) enum CommissioningEvidenceStatus {
  Present
  Missing
  Blocked
} derive(Eq, Debug)

///|
pub fn CommissioningEvidenceStatus::label(
  self : CommissioningEvidenceStatus,
) -> String {
  match self {
    Present => "present"
    Missing => "missing"
    Blocked => "blocked"
  }
}

///|
pub(all) enum CommissioningEvidenceKind {
  DeviceScan
  ProjectImport
  ProjectCheck
  RunPlanDigest
  OfflineRunSlot
  TraceDigestEvidence
  ObserverVerdict
  RecordingArtifact
  ReplayArtifact
  WasmTimelineArtifact
  CommissioningReportArtifact
  BottomLayerOperatorAcceptanceEvidence
  LiveNicEvidence
  PcapTsharkEvidence
  CertificationEvidence
  RealDeviceInteropEvidence
} derive(Eq, Debug)

///|
pub fn CommissioningEvidenceKind::label(
  self : CommissioningEvidenceKind,
) -> String {
  match self {
    DeviceScan => "device-scan"
    ProjectImport => "project-import"
    ProjectCheck => "project-check"
    RunPlanDigest => "run-plan-digest"
    OfflineRunSlot => "offline-run-slot"
    TraceDigestEvidence => "trace-digest"
    ObserverVerdict => "observer-verdict"
    RecordingArtifact => "recording-artifact"
    ReplayArtifact => "replay-artifact"
    WasmTimelineArtifact => "wasm-timeline-artifact"
    CommissioningReportArtifact => "commissioning-report-artifact"
    BottomLayerOperatorAcceptanceEvidence => "bottom-layer-operator-acceptance"
    LiveNicEvidence => "live-nic-evidence"
    PcapTsharkEvidence => "pcap-tshark-evidence"
    CertificationEvidence => "certification-evidence"
    RealDeviceInteropEvidence => "real-device-interop-evidence"
  }
}

///|
pub(all) struct CommissioningEvidenceSlot {
  id : String
  kind : CommissioningEvidenceKind
  status : CommissioningEvidenceStatus
  route : String
  schema : String
  source_ref : String
  blocker_id : String
  note : String
  offline_only : Bool
  required : Bool
} derive(Eq, Debug)

///|
pub fn CommissioningEvidenceSlot::make(
  id~ : String,
  kind~ : CommissioningEvidenceKind,
  status~ : CommissioningEvidenceStatus,
  route? : String = "",
  schema? : String = "",
  source_ref? : String = "",
  blocker_id? : String = "",
  note? : String = "",
  offline_only? : Bool = true,
  required? : Bool = true,
) -> CommissioningEvidenceSlot {
  {
    id,
    kind,
    status,
    route,
    schema,
    source_ref,
    blocker_id,
    note,
    offline_only,
    required,
  }
}

///|
pub(all) struct CommissioningReport {
  project_id : String
  plan_id : String
  seed : Int
  plan_digest_state : Int64
  plan_digest_events : Int
  profile_count : Int
  evidence_slots : Array[CommissioningEvidenceSlot]
  present_count : Int
  missing_count : Int
  blocked_count : Int
  timeline_artifact_slot_count : Int
  no_live_io : Bool
  live_execution_attempted : Bool
  pcap_tshark_evidence : Bool
  device_interop_evidence : Bool
  certification_evidence : Bool
  bottom_layer_operator_acceptance_present : Bool
  bottom_layer_operator_acceptance_passed : Bool
  bottom_layer_operator_acceptance_failure_count : Int
} derive(Eq, Debug)

///|
pub fn CommissioningReport::has_kind(
  self : CommissioningReport,
  kind : CommissioningEvidenceKind,
) -> Bool {
  self.evidence_slots.any(fn(slot) { slot.kind == kind })
}

///|
pub fn CommissioningReport::blocker_count(
  self : CommissioningReport,
  blocker_id : String,
) -> Int {
  let mut count = 0
  for slot in self.evidence_slots {
    if slot.blocker_id == blocker_id {
      count += 1
    }
  }
  count
}

///|
pub fn CommissioningReport::passes_offline_acceptance(
  self : CommissioningReport,
) -> Bool {
  self.no_live_io &&
  !self.live_execution_attempted &&
  !self.pcap_tshark_evidence &&
  !self.device_interop_evidence &&
  !self.certification_evidence &&
  self.plan_digest_events > 0 &&
  self.has_kind(RunPlanDigest) &&
  self.has_kind(TraceDigestEvidence) &&
  self.has_kind(ObserverVerdict) &&
  self.blocker_count("D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED") > 0 &&
  self.blocker_count("W5V-PROFINET-LIVE-ART-NETLOAD-LOCKED") > 0
}

///|
pub fn CommissioningReport::passes_operator_handoff_acceptance(
  self : CommissioningReport,
) -> Bool {
  self.passes_offline_acceptance() &&
  self.bottom_layer_operator_acceptance_present &&
  self.bottom_layer_operator_acceptance_passed &&
  self.bottom_layer_operator_acceptance_failure_count == 0 &&
  self.has_kind(BottomLayerOperatorAcceptanceEvidence)
}

///|
pub fn CommissioningReport::to_text(self : CommissioningReport) -> String {
  let buf = StringBuilder::new()
  buf.write_string("schema=isoproject.commissioning-report.v1\n")
  buf.write_string("project_id=" + self.project_id + "\n")
  buf.write_string("plan_id=" + self.plan_id + "\n")
  buf.write_string("seed=" + self.seed.to_string() + "\n")
  buf.write_string(
    "plan_digest_state=" + self.plan_digest_state.to_string() + "\n",
  )
  buf.write_string(
    "plan_digest_events=" + self.plan_digest_events.to_string() + "\n",
  )
  buf.write_string("profile_count=" + self.profile_count.to_string() + "\n")
  buf.write_string("present_count=" + self.present_count.to_string() + "\n")
  buf.write_string("missing_count=" + self.missing_count.to_string() + "\n")
  buf.write_string("blocked_count=" + self.blocked_count.to_string() + "\n")
  buf.write_string(
    "timeline_artifact_slot_count=" +
    self.timeline_artifact_slot_count.to_string() +
    "\n",
  )
  buf.write_string("no_live_io=" + bool_text(self.no_live_io) + "\n")
  buf.write_string(
    "live_execution_attempted=" +
    bool_text(self.live_execution_attempted) +
    "\n",
  )
  buf.write_string(
    "bottom_layer_operator_acceptance_present=" +
    bool_text(self.bottom_layer_operator_acceptance_present) +
    "\n",
  )
  buf.write_string(
    "bottom_layer_operator_acceptance_passed=" +
    bool_text(self.bottom_layer_operator_acceptance_passed) +
    "\n",
  )
  buf.write_string(
    "bottom_layer_operator_acceptance_failure_count=" +
    self.bottom_layer_operator_acceptance_failure_count.to_string() +
    "\n",
  )
  for slot in self.evidence_slots {
    buf.write_string("slot=" + slot.to_text_line() + "\n")
  }
  buf.to_string()
}

///|
pub fn iso_project_commissioning_report(
  plan : @plan.RunTestPlan,
) -> CommissioningReport {
  let slots : Array[CommissioningEvidenceSlot] = []
  add_base_slots(slots, plan)
  for profile in plan.profile_plans {
    for artifact in profile.artifact_refs {
      slots.push(slot_for_plan_artifact(profile, artifact))
    }
    if profile.runtime_kind.label() == "replay" {
      slots.push(replay_slot(profile))
    }
  }
  add_locked_live_slots(slots)
  {
    project_id: plan.project_id,
    plan_id: plan.plan_id,
    seed: plan.seed,
    plan_digest_state: plan.digest.state_digest,
    plan_digest_events: plan.digest.event_count,
    profile_count: plan.profile_count(),
    evidence_slots: slots,
    present_count: count_status(slots, Present),
    missing_count: count_status(slots, Missing),
    blocked_count: count_status(slots, Blocked),
    timeline_artifact_slot_count: count_kind(slots, WasmTimelineArtifact),
    no_live_io: plan.passes_offline_boundary(),
    live_execution_attempted: false,
    pcap_tshark_evidence: false,
    device_interop_evidence: false,
    certification_evidence: false,
    bottom_layer_operator_acceptance_present: false,
    bottom_layer_operator_acceptance_passed: false,
    bottom_layer_operator_acceptance_failure_count: 0,
  }
}

///|
pub fn CommissioningReport::with_bottom_layer_operator_acceptance(
  self : CommissioningReport,
  acceptance : @operator.BottomLayerOperatorAcceptancePolicyReport,
) -> CommissioningReport {
  let slots = commissioning_slots_without_bottom_layer_operator_acceptance(
    self.evidence_slots,
  )
  slots.push(bottom_layer_operator_acceptance_slot(self.plan_id, acceptance))
  let failure_count = bottom_layer_operator_acceptance_failure_count(acceptance)
  {
    ..self,
    evidence_slots: slots,
    present_count: count_status(slots, Present),
    missing_count: count_status(slots, Missing),
    blocked_count: count_status(slots, Blocked),
    bottom_layer_operator_acceptance_present: true,
    bottom_layer_operator_acceptance_passed: acceptance.passes(),
    bottom_layer_operator_acceptance_failure_count: failure_count,
  }
}

///|
fn commissioning_slots_without_bottom_layer_operator_acceptance(
  evidence_slots : ArrayView[CommissioningEvidenceSlot],
) -> Array[CommissioningEvidenceSlot] {
  let slots : Array[CommissioningEvidenceSlot] = []
  for slot in evidence_slots {
    if slot.kind != BottomLayerOperatorAcceptanceEvidence {
      slots.push(slot)
    }
  }
  slots
}

///|
pub fn iso_project_commissioning_fixture(
  seed? : Int = 901,
) -> CommissioningReport {
  iso_project_commissioning_report(@plan.iso_project_run_plan_fixture(seed~))
}

///|
pub fn iso_project_commissioning_report_for_project(
  project : @project.IsoProject,
  seed? : Int = 901,
) -> CommissioningReport {
  iso_project_commissioning_report(
    @plan.iso_project_run_test_plan(project, seed~),
  )
}

///|
fn add_base_slots(
  slots : Array[CommissioningEvidenceSlot],
  plan : @plan.RunTestPlan,
) -> Unit {
  slots.push(
    CommissioningEvidenceSlot::make(
      id=plan.project_id + ".scan.live-device",
      kind=DeviceScan,
      status=Blocked,
      blocker_id="D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED",
      note="live scan requires explicit native adapter evidence",
      offline_only=false,
    ),
  )
  slots.push(
    CommissioningEvidenceSlot::make(
      id=plan.project_id + ".import.typed-project",
      kind=ProjectImport,
      status=Present,
      route="project.typed",
      schema="isoproject.model.v1",
      source_ref=plan.project_id,
      note="typed project has already produced a run plan",
    ),
  )
  slots.push(
    CommissioningEvidenceSlot::make(
      id=plan.project_id + ".check.offline-boundary",
      kind=ProjectCheck,
      status=Present,
      route="project.check",
      schema="isoproject.lint-report.v1",
      source_ref=plan.plan_id,
      note="report checks the plan offline boundary, not live hardware",
    ),
  )
  slots.push(
    CommissioningEvidenceSlot::make(
      id=plan.plan_id + ".digest",
      kind=RunPlanDigest,
      status=Present,
      route="plan.digest",
      schema="isoproject.run-test-plan.v1",
      source_ref=plan.plan_id,
      note="deterministic digest from E3 run/test plan",
    ),
  )
  slots.push(
    CommissioningEvidenceSlot::make(
      id=plan.plan_id + ".run.plan-only",
      kind=OfflineRunSlot,
      status=Present,
      route="run.offline.plan-only",
      schema="isoproject.offline-run-slot.v1",
      source_ref=plan.plan_id,
      note="offline run slot exists; no Lockwire runner executed here",
    ),
  )
  slots.push(
    CommissioningEvidenceSlot::make(
      id=plan.plan_id + ".record.trace-digest",
      kind=RecordingArtifact,
      status=Present,
      route="record.trace-digest",
      schema="lockwire.recording.plan-slot.v1",
      source_ref=plan.plan_id,
      note="recording slot is trace-digest based; no pcap recording executed",
    ),
  )
  slots.push(
    CommissioningEvidenceSlot::make(
      id=plan.plan_id + ".report",
      kind=CommissioningReportArtifact,
      status=Present,
      route="report.commissioning",
      schema="isoproject.commissioning-report.v1",
      source_ref=plan.plan_id,
      note="this report skeleton is the commissioning artifact",
    ),
  )
}

///|
fn slot_for_plan_artifact(
  profile : @plan.RunProfilePlan,
  artifact : @plan.RunPlanArtifact,
) -> CommissioningEvidenceSlot {
  let kind = evidence_kind_for_artifact(artifact)
  let status = evidence_status_for_artifact(kind)
  let note = evidence_note_for_artifact(kind)
  CommissioningEvidenceSlot::make(
    id=profile.id + "." + artifact.kind.label(),
    kind~,
    status~,
    route=artifact.route,
    schema=artifact.schema,
    source_ref=artifact.id,
    note~,
    offline_only=artifact.offline_only,
  )
}

///|
fn replay_slot(profile : @plan.RunProfilePlan) -> CommissioningEvidenceSlot {
  CommissioningEvidenceSlot::make(
    id=profile.id + ".replay.plan-only",
    kind=ReplayArtifact,
    status=Present,
    route=profile.trace_route,
    schema="lockwire.replay.plan-slot.v1",
    source_ref=profile.id,
    note="replay profile is planned; no replay runner executed here",
  )
}

///|
fn add_locked_live_slots(slots : Array[CommissioningEvidenceSlot]) -> Unit {
  slots.push(
    CommissioningEvidenceSlot::make(
      id="live.nic.raw-adapter",
      kind=LiveNicEvidence,
      status=Blocked,
      blocker_id="D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED",
      note="requires real Npcap/libpcap/raw socket adapter evidence",
      offline_only=false,
    ),
  )
  slots.push(
    CommissioningEvidenceSlot::make(
      id="live.pcap.tshark-oracle",
      kind=PcapTsharkEvidence,
      status=Blocked,
      blocker_id="W5V-PROFINET-LIVE-ART-NETLOAD-LOCKED",
      note="requires live pcap artifact and TShark/Wireshark oracle",
      offline_only=false,
    ),
  )
  slots.push(
    CommissioningEvidenceSlot::make(
      id="live.real-device-interop",
      kind=RealDeviceInteropEvidence,
      status=Blocked,
      blocker_id="D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED",
      note="requires real device and explicit live-open authorization",
      offline_only=false,
    ),
  )
  slots.push(
    CommissioningEvidenceSlot::make(
      id="live.certification",
      kind=CertificationEvidence,
      status=Blocked,
      blocker_id="W5V-PROFINET-LIVE-ART-NETLOAD-LOCKED",
      note="requires external ART/PI certification path",
      offline_only=false,
    ),
  )
}

///|
fn bottom_layer_operator_acceptance_slot(
  plan_id : String,
  acceptance : @operator.BottomLayerOperatorAcceptancePolicyReport,
) -> CommissioningEvidenceSlot {
  let passed = acceptance.passes()
  CommissioningEvidenceSlot::make(
    id=plan_id + ".bottom-layer.operator-acceptance",
    kind=BottomLayerOperatorAcceptanceEvidence,
    status=if passed { Present } else { Blocked },
    route="bottom-layer.operator-acceptance",
    schema=@operator.bottom_layer_operator_acceptance_policy_schema(),
    source_ref=acceptance.schema,
    blocker_id=if passed { "" } else { "D77-MBT-EVIDENCE-TEST-MIGRATION" },
    note=if passed {
      "Lockwire bottom-layer gate and fieldbus provider operator package passed"
    } else {
      "bottom-layer operator acceptance report did not pass"
    },
    offline_only=true,
  )
}

///|
fn bottom_layer_operator_acceptance_failure_count(
  acceptance : @operator.BottomLayerOperatorAcceptancePolicyReport,
) -> Int {
  if acceptance.passes() {
    0
  } else {
    acceptance.failed_gate_count +
    acceptance.bottom_layer_acceptance_failure_count +
    acceptance.bottom_layer_script_migration_failure_count +
    acceptance.bottom_layer_runner_failure_count +
    acceptance.bottom_layer_live_chain_failure_count +
    acceptance.bottom_layer_chain_command_flow_failure_count +
    acceptance.bottom_layer_chain_artifact_intake_failure_count +
    acceptance.bottom_layer_chain_provider_composition_failure_count +
    acceptance.bottom_layer_chain_pcap_tshark_failure_count +
    acceptance.provider_operator_package_failure_count +
    acceptance.provider_catalog_failure_count +
    acceptance.provider_handoff_failure_count +
    acceptance.provider_cli_coverage_failure_count +
    acceptance.execution_boundary_failure_count +
    acceptance.live_evidence_claim_count
  }
}

///|
fn evidence_kind_for_artifact(
  artifact : @plan.RunPlanArtifact,
) -> CommissioningEvidenceKind {
  match artifact.kind.label() {
    "trace-digest" => TraceDigestEvidence
    "observer-report" => ObserverVerdict
    "run-report" => CommissioningReportArtifact
    "wasm-timeline-event-stream" => WasmTimelineArtifact
    "wasm-timeline-viewer" => WasmTimelineArtifact
    "bottom-layer-operator-acceptance" => BottomLayerOperatorAcceptanceEvidence
    _ => RecordingArtifact
  }
}

///|
fn evidence_status_for_artifact(
  kind : CommissioningEvidenceKind,
) -> CommissioningEvidenceStatus {
  match kind {
    ObserverVerdict | BottomLayerOperatorAcceptanceEvidence => Missing
    _ => Present
  }
}

///|
fn evidence_note_for_artifact(kind : CommissioningEvidenceKind) -> String {
  match kind {
    TraceDigestEvidence => "trace digest route is declared by the run plan"
    ObserverVerdict =>
      "observer verdict slot is declared but no observer backend has run"
    CommissioningReportArtifact => "profile report route is declared"
    WasmTimelineArtifact =>
      "offline wasm timeline artifact slot; browser UI is not executed"
    BottomLayerOperatorAcceptanceEvidence =>
      "bottom-layer operator gate slot is declared; attach an operator acceptance report to satisfy it"
    _ => "artifact slot is declared by the run plan"
  }
}

///|
fn count_status(
  slots : ArrayView[CommissioningEvidenceSlot],
  status : CommissioningEvidenceStatus,
) -> Int {
  let mut count = 0
  for slot in slots {
    if slot.status == status {
      count += 1
    }
  }
  count
}

///|
fn count_kind(
  slots : ArrayView[CommissioningEvidenceSlot],
  kind : CommissioningEvidenceKind,
) -> Int {
  let mut count = 0
  for slot in slots {
    if slot.kind == kind {
      count += 1
    }
  }
  count
}

///|
fn CommissioningEvidenceSlot::to_text_line(
  self : CommissioningEvidenceSlot,
) -> String {
  self.id +
  "|kind=" +
  self.kind.label() +
  "|status=" +
  self.status.label() +
  "|route=" +
  self.route +
  "|schema=" +
  self.schema +
  "|source=" +
  self.source_ref +
  "|blocker=" +
  self.blocker_id +
  "|offline_only=" +
  bool_text(self.offline_only) +
  "|required=" +
  bool_text(self.required) +
  "|note=" +
  self.note
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
