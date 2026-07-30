///|
struct StoredWorkbenchCommissioningReport {
  resource : WorkbenchCommissioningReport
  payload : WorkbenchCommissioningReportExport
  export_text : String
}

///|
pub struct WorkbenchCommissioningReportStore {
  priv project_id : String
  priv project_revision : Int
  priv history : Array[StoredWorkbenchCommissioningReport]
  priv mut next_report_sequence : Int
  priv mut dropped_report_count : Int
}

///|
pub fn WorkbenchCommissioningReportStore::new(
  project_id~ : String,
  project_revision~ : Int,
) -> WorkbenchCommissioningReportStore {
  {
    project_id,
    project_revision,
    history: [],
    next_report_sequence: 1,
    dropped_report_count: 0,
  }
}

///|
pub fn WorkbenchCommissioningReportStore::collection(
  self : WorkbenchCommissioningReportStore,
) -> WorkbenchCommissioningReportCollection {
  let reports : Array[WorkbenchCommissioningReportSummary] = []
  for offset in 0..<self.history.length() {
    let index = self.history.length() - offset - 1
    reports.push(report_summary(self.history[index].resource))
  }
  let current = if self.history.is_empty() {
    None
  } else {
    Some(clone_report(self.history[self.history.length() - 1].resource))
  }
  {
    schema: "isoproject.workbench.commissioning-reports.v2",
    status: if self.history.is_empty() {
      "empty"
    } else {
      "available"
    },
    project_id: self.project_id,
    project_revision: self.project_revision,
    history_capacity: workbench_commissioning_report_history_capacity(),
    report_count: reports.length(),
    dropped_report_count: self.dropped_report_count,
    next_report_sequence: self.next_report_sequence,
    current,
    reports,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
pub fn WorkbenchCommissioningReportStore::generate(
  self : WorkbenchCommissioningReportStore,
  request : @shared.WorkbenchCommissioningReportGenerateRequest,
  project : @project.IsoProject,
  runner : @runner.WorkbenchRunnerResource,
  runtime : @runtime.WorkbenchRuntimeSnapshot,
  evidence : @runtime.WorkbenchRuntimeEvidenceResource,
  contract : @contract_monitor.WorkbenchContractMonitorResource,
  protocol : @protocol_monitor.WorkbenchProtocolMonitorResource,
) -> WorkbenchCommissioningReportActionResponse {
  let request_issues = @shared.workbench_commissioning_report_generate_request_issues(
    request,
  )
  if !request_issues.is_empty() {
    return report_action(
      self, "validation-error", 422, false, false, request_issues,
    )
  }
  let stale_issues = report_request_context_issues(
    self, request, project, runner,
  )
  if !stale_issues.is_empty() {
    return report_action(self, "stale-context", 409, false, false, stale_issues)
  }
  let readiness_issues = report_readiness_issues(
    runner, runtime, evidence, contract, protocol,
  )
  if !readiness_issues.is_empty() {
    return report_action(self, "not-ready", 422, false, false, readiness_issues)
  }
  let resource_issues = report_resource_context_issues(
    runner, runtime, evidence, contract, protocol,
  )
  if !resource_issues.is_empty() {
    return report_action(
      self, "stale-context", 409, false, false, resource_issues,
    )
  }
  for stored in self.history {
    let existing = stored.resource
    if existing.runner_session_id == runner.source_session_id &&
      existing.runtime_sequence == runner.runtime_sequence &&
      existing.contract_monitor_sequence == runner.monitor_sequence &&
      existing.protocol_monitor_sequence == runner.protocol_monitor_sequence &&
      existing.protocol_mapping_id == runner.protocol_mapping_id &&
      existing.protocol_manifest_digest == runner.protocol_manifest_digest &&
      existing.protocol_adapter_binding_id == runner.protocol_adapter_binding_id &&
      existing.protocol_provider_slot_id == runner.protocol_provider_slot_id {
      return report_action(self, "idempotent", 200, false, true, [])
    }
  }
  let base = @commissioning.iso_project_commissioning_report_for_project(
    project,
    seed=runner.seed,
  )
  if !base.passes_offline_acceptance() {
    return report_action(self, "not-ready", 422, false, false, [
      "E4 commissioning report did not pass the offline acceptance boundary",
    ])
  }
  let report_without_digest = make_report(
    self.next_report_sequence,
    self.project_revision,
    base,
    runner,
    runtime,
    evidence,
    contract,
    protocol,
  )
  let unsigned_export = make_report_export(
    report_without_digest,
    base.to_text(),
  )
  let payload = unsigned_export.with_computed_digest()
  let report = payload.report
  let stored = {
    resource: report,
    payload,
    export_text: payload.to_json_text(),
  }
  self.history.push(stored)
  self.next_report_sequence += 1
  if self.history.length() > workbench_commissioning_report_history_capacity() {
    ignore(self.history.remove(0))
    self.dropped_report_count += 1
  }
  report_action(self, "created", 201, true, false, [])
}

///|
fn WorkbenchCommissioningReportStore::report_export(
  self : WorkbenchCommissioningReportStore,
  report_sequence : Int,
) -> WorkbenchCommissioningReportExport? {
  for stored in self.history {
    if stored.resource.report_sequence == report_sequence {
      return Some(clone_export(stored.payload))
    }
  }
  None
}

///|
fn WorkbenchCommissioningReportStore::export_text(
  self : WorkbenchCommissioningReportStore,
  report_sequence : Int,
) -> String? {
  for stored in self.history {
    if stored.resource.report_sequence == report_sequence {
      return Some(stored.export_text)
    }
  }
  None
}

///|
pub fn WorkbenchCommissioningReportStore::lookup_export(
  self : WorkbenchCommissioningReportStore,
  project_revision : Int,
  report_sequence : Int,
  source_session_id : String,
) -> WorkbenchCommissioningReportExportLookup {
  if project_revision != self.project_revision {
    return StaleContext
  }
  guard self.report_export(report_sequence) is Some(payload) else {
    return NotFound
  }
  if payload.report.project_revision != project_revision ||
    payload.report.runner_session_id != source_session_id {
    return StaleContext
  }
  guard self.export_text(report_sequence) is Some(text) else { return NotFound }
  Found(payload, text)
}

///|
pub fn workbench_commissioning_report_invalid_json_response(
  store : WorkbenchCommissioningReportStore,
) -> WorkbenchCommissioningReportActionResponse {
  report_action(store, "invalid-json", 400, false, false, [
    "request body is not valid WorkbenchCommissioningReportGenerateRequest JSON",
  ])
}

///|
pub fn workbench_commissioning_report_export_error(
  status : String,
  http_status : Int,
  report_sequence : Int,
  issues : Array[String],
) -> WorkbenchCommissioningReportExportError {
  {
    schema: "isoproject.workbench.commissioning-report-export-error.v1",
    status,
    http_status,
    report_sequence,
    issues,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
fn report_request_context_issues(
  store : WorkbenchCommissioningReportStore,
  request : @shared.WorkbenchCommissioningReportGenerateRequest,
  project : @project.IsoProject,
  runner : @runner.WorkbenchRunnerResource,
) -> Array[String] {
  let issues : Array[String] = []
  if request.project_id != store.project_id || project.id != store.project_id {
    issues.push("project_id does not match the active report store")
  }
  if request.project_revision != store.project_revision {
    issues.push("project_revision does not match the active report store")
  }
  if runner.project_id != store.project_id ||
    runner.project_revision != store.project_revision {
    issues.push("runner project context does not match the active report store")
  }
  if request.source_session_id != runner.source_session_id {
    issues.push("source_session_id does not match the current runner session")
  }
  issues
}

///|
fn report_resource_context_issues(
  runner : @runner.WorkbenchRunnerResource,
  runtime : @runtime.WorkbenchRuntimeSnapshot,
  evidence : @runtime.WorkbenchRuntimeEvidenceResource,
  contract : @contract_monitor.WorkbenchContractMonitorResource,
  protocol : @protocol_monitor.WorkbenchProtocolMonitorResource,
) -> Array[String] {
  let issues : Array[String] = []
  if runtime.project_id != runner.project_id ||
    evidence.project_id != runner.project_id ||
    contract.project_id != runner.project_id ||
    protocol.project_id != runner.project_id ||
    protocol.project_revision != runner.project_revision {
    issues.push(
      "runtime, evidence, and contract project context is inconsistent",
    )
  }
  if runtime.source_id != runner.source_id ||
    evidence.source_id != runner.source_id ||
    contract.source_id != runner.source_id ||
    protocol.source_id != runner.source_id {
    issues.push("runtime, evidence, and contract source_id is inconsistent")
  }
  if runtime.source_session_id != runner.source_session_id ||
    evidence.source_session_id != runner.source_session_id ||
    contract.source_session_id != runner.source_session_id ||
    protocol.source_session_id != runner.source_session_id {
    issues.push(
      "runtime, evidence, and contract source session is inconsistent",
    )
  }
  if runtime.sequence != runner.runtime_sequence ||
    evidence.sequence != runner.runtime_sequence ||
    contract.runtime_sequence != runner.runtime_sequence ||
    protocol.runtime_sequence != runner.runtime_sequence {
    issues.push(
      "runtime and contract sequence does not match the runner resource",
    )
  }
  if contract.monitor_sequence != runner.monitor_sequence {
    issues.push("contract monitor sequence does not match the runner resource")
  }
  if protocol.monitor_sequence != runner.protocol_monitor_sequence {
    issues.push("protocol monitor sequence does not match the runner resource")
  }
  if protocol.mapping_id != runner.protocol_mapping_id ||
    protocol.manifest_id != runner.protocol_manifest_id ||
    protocol.manifest_provider_id != runner.protocol_manifest_provider_id ||
    protocol.manifest_digest != runner.protocol_manifest_digest ||
    protocol.manifest_bundle_asset_id !=
    runner.protocol_manifest_bundle_asset_id ||
    protocol.manifest_source_package_id !=
    runner.protocol_manifest_source_package_id ||
    protocol.manifest_source_symbol != runner.protocol_manifest_source_symbol ||
    protocol.workbench_composition_generation !=
    runner.workbench_composition_generation ||
    protocol.manifest_bundle_catalog_digest !=
    runner.manifest_bundle_catalog_digest ||
    protocol.manifest_bundle_resolution_digest !=
    runner.manifest_bundle_resolution_digest ||
    protocol.project_binding_id != runner.protocol_adapter_binding_id ||
    protocol.provider_slot_id != runner.protocol_provider_slot_id ||
    protocol.application_id != runner.protocol_application_id ||
    protocol.asset_id != runner.protocol_asset_id ||
    protocol.trace_source_id != runner.protocol_trace_source_id {
    issues.push("protocol mapping identity does not match the runner resource")
  }
  issues
}

///|
fn report_readiness_issues(
  runner : @runner.WorkbenchRunnerResource,
  runtime : @runtime.WorkbenchRuntimeSnapshot,
  evidence : @runtime.WorkbenchRuntimeEvidenceResource,
  contract : @contract_monitor.WorkbenchContractMonitorResource,
  protocol : @protocol_monitor.WorkbenchProtocolMonitorResource,
) -> Array[String] {
  let issues : Array[String] = []
  if !runner.is_terminal() ||
    !(runner.status == "completed" || runner.status == "failed") {
    issues.push("runner must be completed or failed before report generation")
  }
  if !runner.actual_runner_executed {
    issues.push("runner has not executed the deterministic scenario")
  }
  if runner.runtime_sequence <= 0 ||
    runner.monitor_sequence <= 0 ||
    runner.protocol_monitor_sequence <= 0 {
    issues.push(
      "runner has not published runtime and contract terminal sequences",
    )
  }
  if !contract.evaluation_performed {
    issues.push("Object Contract evaluation has not been performed")
  }
  if !protocol.evaluation_performed {
    issues.push("Protocol Contract evaluation has not been performed")
  }
  if !runner.passes_no_live_boundary() ||
    !runtime.passes_no_evidence_boundary() ||
    !evidence.passes_no_evidence_boundary() ||
    !contract.passes_no_live_boundary() ||
    !protocol.passes_no_live_boundary() {
    issues.push("source resources crossed the workbench no-live boundary")
  }
  if evidence.verified_count != 0 {
    issues.push("runtime evidence unexpectedly contains verified artifacts")
  }
  issues
}

///|
fn make_report(
  report_sequence : Int,
  project_revision : Int,
  base : @commissioning.CommissioningReport,
  runner : @runner.WorkbenchRunnerResource,
  runtime : @runtime.WorkbenchRuntimeSnapshot,
  evidence : @runtime.WorkbenchRuntimeEvidenceResource,
  contract : @contract_monitor.WorkbenchContractMonitorResource,
  protocol : @protocol_monitor.WorkbenchProtocolMonitorResource,
) -> WorkbenchCommissioningReport {
  let offline_pass = runner.scenario_conformance_status == "pass" &&
    runner.project_contract_status == "pass" &&
    runner.project_protocol_status == "pass" &&
    contract.status == "pass" &&
    protocol.status == "pass" &&
    protocol.mapping_gap_count == 0 &&
    protocol.missing_global_edge_count == 0 &&
    protocol.duplicate_global_edge_count == 0 &&
    protocol.passing_monitor_count == protocol.monitor_count &&
    runtime.failed_count == 0
  {
    schema: "isoproject.workbench.commissioning-report.v2",
    status: if offline_pass {
      "offline-pass"
    } else {
      "offline-fail"
    },
    report_sequence,
    report_digest: "",
    project_id: runner.project_id,
    project_revision,
    plan_id: base.plan_id,
    plan_seed: base.seed,
    plan_digest_state: base.plan_digest_state.to_string(),
    plan_digest_events: base.plan_digest_events,
    profile_count: base.profile_count,
    runner_status: runner.status,
    runner_session_id: runner.source_session_id,
    runner_session_sequence: runner.session_sequence,
    runner_variant: runner.variant,
    actual_runner_executed: runner.actual_runner_executed,
    scenario_conformance_status: runner.scenario_conformance_status,
    scenario_failure_reason: runner.scenario_failure_reason,
    project_contract_status: runner.project_contract_status,
    project_contract_violation_count: runner.project_contract_violation_count,
    project_protocol_status: runner.project_protocol_status,
    protocol_mapping_id: protocol.mapping_id,
    protocol_manifest_id: protocol.manifest_id,
    protocol_manifest_provider_id: protocol.manifest_provider_id,
    protocol_manifest_digest: protocol.manifest_digest,
    protocol_manifest_bundle_asset_id: protocol.manifest_bundle_asset_id,
    protocol_manifest_source_package_id: protocol.manifest_source_package_id,
    protocol_manifest_source_symbol: protocol.manifest_source_symbol,
    workbench_composition_generation: protocol.workbench_composition_generation,
    manifest_bundle_catalog_digest: protocol.manifest_bundle_catalog_digest,
    manifest_bundle_resolution_digest: protocol.manifest_bundle_resolution_digest,
    protocol_adapter_binding_id: protocol.project_binding_id,
    protocol_provider_slot_id: protocol.provider_slot_id,
    protocol_application_id: protocol.application_id,
    protocol_asset_id: protocol.asset_id,
    protocol_trace_source_id: protocol.trace_source_id,
    project_protocol_violation_count: runner.project_protocol_violation_count,
    runtime_status: runtime.status,
    runtime_source_id: runtime.source_id,
    runtime_source_status: runtime.source_status,
    runtime_sequence: runtime.sequence,
    runtime_task_count: runtime.task_count,
    runtime_failed_count: runtime.failed_count,
    runtime_artifact_count: evidence.artifact_count,
    runtime_reported_artifact_count: evidence.reported_count,
    runtime_blocked_artifact_count: evidence.blocked_count,
    runtime_verified_artifact_count: evidence.verified_count,
    contract_status: contract.status,
    contract_monitor_sequence: contract.monitor_sequence,
    protocol_monitor_sequence: protocol.monitor_sequence,
    protocol_monitor_count: protocol.monitor_count,
    protocol_passing_monitor_count: protocol.passing_monitor_count,
    protocol_mapping_gap_count: protocol.mapping_gap_count +
    protocol.missing_global_edge_count +
    protocol.duplicate_global_edge_count,
    contract_covered_object_count: contract.covered_object_count,
    contract_violation_count: contract.violation_count,
    timeout_action_evaluation_count: contract.timeout_action_evaluation_count,
    timeout_action_matched_count: contract.timeout_action_matched_count,
    base_present_count: base.present_count,
    base_missing_count: base.missing_count,
    base_blocked_count: base.blocked_count,
    timeline_artifact_slot_count: base.timeline_artifact_slot_count,
    evidence_slots: base.evidence_slots.map(project_evidence_slot),
    offline_acceptance_passed: base.passes_offline_acceptance(),
    commissioning_complete: false,
    runner_reported: true,
    runtime_observation_verified: false,
    trace_source_verified: false,
    pcap_tshark_evidence: false,
    device_interop_evidence: false,
    certification_evidence: false,
    live_evidence_claim: false,
  }
}

///|
fn project_evidence_slot(
  slot : @commissioning.CommissioningEvidenceSlot,
) -> WorkbenchCommissioningEvidenceSlotResource {
  {
    id: slot.id,
    kind: slot.kind.label(),
    status: slot.status.label(),
    route: slot.route,
    schema: slot.schema,
    source_ref: slot.source_ref,
    blocker_id: slot.blocker_id,
    note: slot.note,
    offline_only: slot.offline_only,
    required: slot.required,
  }
}

///|
fn make_report_export(
  report : WorkbenchCommissioningReport,
  base_commissioning_report_text : String,
) -> WorkbenchCommissioningReportExport {
  {
    schema: "isoproject.workbench.commissioning-report-export.v2",
    report,
    base_commissioning_report_text,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
fn report_action(
  store : WorkbenchCommissioningReportStore,
  status : String,
  http_status : Int,
  created : Bool,
  idempotent : Bool,
  issues : Array[String],
) -> WorkbenchCommissioningReportActionResponse {
  {
    schema: "isoproject.workbench.commissioning-report-action.v2",
    status,
    http_status,
    created,
    idempotent,
    issues: issues.copy(),
    resource: store.collection(),
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
fn report_summary(
  report : WorkbenchCommissioningReport,
) -> WorkbenchCommissioningReportSummary {
  {
    report_sequence: report.report_sequence,
    report_digest: report.report_digest,
    status: report.status,
    project_id: report.project_id,
    project_revision: report.project_revision,
    runner_session_id: report.runner_session_id,
    runner_session_sequence: report.runner_session_sequence,
    runner_variant: report.runner_variant,
    scenario_conformance_status: report.scenario_conformance_status,
    project_contract_status: report.project_contract_status,
    project_protocol_status: report.project_protocol_status,
    protocol_mapping_id: report.protocol_mapping_id,
    protocol_manifest_id: report.protocol_manifest_id,
    protocol_adapter_binding_id: report.protocol_adapter_binding_id,
    protocol_provider_slot_id: report.protocol_provider_slot_id,
    runtime_sequence: report.runtime_sequence,
    contract_monitor_sequence: report.contract_monitor_sequence,
    protocol_monitor_sequence: report.protocol_monitor_sequence,
    base_present_count: report.base_present_count,
    base_missing_count: report.base_missing_count,
    base_blocked_count: report.base_blocked_count,
    commissioning_complete: report.commissioning_complete,
    live_evidence_claim: report.live_evidence_claim,
  }
}

///|
fn clone_report(
  report : WorkbenchCommissioningReport,
) -> WorkbenchCommissioningReport {
  { ..report, evidence_slots: report.evidence_slots.copy() }
}

///|
fn clone_export(
  payload : WorkbenchCommissioningReportExport,
) -> WorkbenchCommissioningReportExport {
  { ..payload, report: clone_report(payload.report) }
}

///|
pub fn WorkbenchCommissioningReportExport::passes_report_integrity(
  self : WorkbenchCommissioningReportExport,
) -> Bool {
  self.report.report_digest == self.with_computed_digest().report.report_digest
}

///|
/// Return a copy whose report carries the canonical content digest.
pub fn WorkbenchCommissioningReportExport::with_computed_digest(
  self : WorkbenchCommissioningReportExport,
) -> WorkbenchCommissioningReportExport {
  let unsigned_report = { ..clone_report(self.report), report_digest: "" }
  let unsigned_export = make_report_export(
    unsigned_report,
    self.base_commissioning_report_text,
  )
  {
    ..unsigned_export,
    report: {
      ..unsigned_report,
      report_digest: commissioning_report_content_digest(
        unsigned_export.to_json_text(),
      ).to_hex(),
    },
  }
}

///|
priv enum CommissioningReportContentDomain {
  CommissioningReportContentDomain
}

///|
impl @isocontent.ContentDomain for CommissioningReportContentDomain with fn separator(
  _self,
) {
  "isochronon.commissioning-report"
}

///|
fn commissioning_report_content_digest(
  text : String,
) -> @isocontent.ContentDigest[CommissioningReportContentDomain] {
  (try! @isocontent.CanonicalBytes::new(
    CommissioningReportContentDomain,
    schema_version=1,
    @utf8.encode(text),
  )).digest()
}
