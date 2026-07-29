///|
/// Typed process-local commissioning report resources. These resources bind
/// existing E4 offline evidence semantics to one workbench project revision
/// and one deterministic runner source session.

///|
pub fn workbench_commissioning_report_history_capacity() -> Int {
  16
}

///|
pub(all) struct WorkbenchCommissioningEvidenceSlotResource {
  id : String
  kind : String
  status : String
  route : String
  schema : String
  source_ref : String
  blocker_id : String
  note : String
  offline_only : Bool
  required : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchCommissioningReport {
  schema : String
  status : String
  report_sequence : Int
  report_digest : String
  project_id : String
  project_revision : Int
  plan_id : String
  plan_seed : Int
  plan_digest_state : String
  plan_digest_events : Int
  profile_count : Int
  runner_status : String
  runner_session_id : String
  runner_session_sequence : Int
  runner_variant : String
  actual_runner_executed : Bool
  scenario_conformance_status : String
  scenario_failure_reason : String
  project_contract_status : String
  project_contract_violation_count : Int
  project_protocol_status : String
  protocol_mapping_id : String
  protocol_manifest_id : String
  protocol_manifest_provider_id : String
  protocol_manifest_digest : String
  protocol_manifest_bundle_asset_id : String
  protocol_manifest_source_package_id : String
  protocol_manifest_source_symbol : String
  workbench_composition_generation : Int
  manifest_bundle_catalog_digest : String
  manifest_bundle_resolution_digest : String
  protocol_adapter_binding_id : String
  protocol_provider_slot_id : String
  protocol_application_id : String
  protocol_asset_id : String
  protocol_trace_source_id : String
  project_protocol_violation_count : Int
  runtime_status : String
  runtime_source_id : String
  runtime_source_status : String
  runtime_sequence : Int
  runtime_task_count : Int
  runtime_failed_count : Int
  runtime_artifact_count : Int
  runtime_reported_artifact_count : Int
  runtime_blocked_artifact_count : Int
  runtime_verified_artifact_count : Int
  contract_status : String
  contract_monitor_sequence : Int
  protocol_monitor_sequence : Int
  protocol_monitor_count : Int
  protocol_passing_monitor_count : Int
  protocol_mapping_gap_count : Int
  contract_covered_object_count : Int
  contract_violation_count : Int
  timeout_action_evaluation_count : Int
  timeout_action_matched_count : Int
  base_present_count : Int
  base_missing_count : Int
  base_blocked_count : Int
  timeline_artifact_slot_count : Int
  evidence_slots : Array[WorkbenchCommissioningEvidenceSlotResource]
  offline_acceptance_passed : Bool
  commissioning_complete : Bool
  runner_reported : Bool
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  pcap_tshark_evidence : Bool
  device_interop_evidence : Bool
  certification_evidence : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchCommissioningReport::to_json_text(
  self : WorkbenchCommissioningReport,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchCommissioningReport::passes_no_live_boundary(
  self : WorkbenchCommissioningReport,
) -> Bool {
  self.schema == "isoproject.workbench.commissioning-report.v2" &&
  self.report_sequence > 0 &&
  self.report_digest.length() > 0 &&
  self.project_id.length() > 0 &&
  self.project_revision > 0 &&
  self.runner_session_id.length() > 0 &&
  self.actual_runner_executed &&
  self.protocol_monitor_sequence > 0 &&
  self.protocol_mapping_id.length() > 0 &&
  self.protocol_manifest_id.length() > 0 &&
  self.protocol_manifest_provider_id.length() > 0 &&
  self.protocol_manifest_digest.length() > 0 &&
  self.protocol_manifest_bundle_asset_id.length() > 0 &&
  self.protocol_manifest_source_package_id.length() > 0 &&
  self.protocol_manifest_source_symbol.length() > 0 &&
  self.workbench_composition_generation > 0 &&
  self.manifest_bundle_catalog_digest.length() > 0 &&
  self.manifest_bundle_resolution_digest.length() > 0 &&
  self.protocol_adapter_binding_id.length() > 0 &&
  self.protocol_provider_slot_id.length() > 0 &&
  self.protocol_application_id.length() > 0 &&
  self.protocol_asset_id.length() > 0 &&
  self.protocol_trace_source_id.length() > 0 &&
  self.protocol_trace_source_id == self.runtime_source_id &&
  self.protocol_monitor_count > 0 &&
  self.protocol_passing_monitor_count >= 0 &&
  self.protocol_passing_monitor_count <= self.protocol_monitor_count &&
  self.project_protocol_violation_count >= 0 &&
  self.protocol_mapping_gap_count >= 0 &&
  self.offline_acceptance_passed &&
  !self.commissioning_complete &&
  self.runner_reported &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  self.runtime_verified_artifact_count == 0 &&
  !self.pcap_tshark_evidence &&
  !self.device_interop_evidence &&
  !self.certification_evidence &&
  !self.live_evidence_claim &&
  self.evidence_slots.all(slot => {
    slot.offline_only ||
    (slot.status == "blocked" && slot.blocker_id.length() > 0)
  })
}

///|
pub(all) struct WorkbenchCommissioningReportSummary {
  report_sequence : Int
  report_digest : String
  status : String
  project_id : String
  project_revision : Int
  runner_session_id : String
  runner_session_sequence : Int
  runner_variant : String
  scenario_conformance_status : String
  project_contract_status : String
  project_protocol_status : String
  protocol_mapping_id : String
  protocol_manifest_id : String
  protocol_adapter_binding_id : String
  protocol_provider_slot_id : String
  runtime_sequence : Int
  contract_monitor_sequence : Int
  protocol_monitor_sequence : Int
  base_present_count : Int
  base_missing_count : Int
  base_blocked_count : Int
  commissioning_complete : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchCommissioningReportCollection {
  schema : String
  status : String
  project_id : String
  project_revision : Int
  history_capacity : Int
  report_count : Int
  dropped_report_count : Int
  next_report_sequence : Int
  current : WorkbenchCommissioningReport?
  reports : Array[WorkbenchCommissioningReportSummary]
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchCommissioningReportCollection::to_json_text(
  self : WorkbenchCommissioningReportCollection,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchCommissioningReportCollection::passes_no_live_boundary(
  self : WorkbenchCommissioningReportCollection,
) -> Bool {
  self.schema == "isoproject.workbench.commissioning-reports.v2" &&
  self.project_id.length() > 0 &&
  self.project_revision > 0 &&
  self.history_capacity == workbench_commissioning_report_history_capacity() &&
  self.report_count == self.reports.length() &&
  self.report_count <= self.history_capacity &&
  self.dropped_report_count >= 0 &&
  self.next_report_sequence == self.report_count + self.dropped_report_count + 1 &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim &&
  (match self.current {
    Some(report) => report.passes_no_live_boundary()
    None => self.report_count == 0
  })
}

///|
pub(all) struct WorkbenchCommissioningReportActionResponse {
  schema : String
  status : String
  http_status : Int
  created : Bool
  idempotent : Bool
  issues : Array[String]
  resource : WorkbenchCommissioningReportCollection
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchCommissioningReportActionResponse::to_json_text(
  self : WorkbenchCommissioningReportActionResponse,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchCommissioningReportActionResponse::passes_no_live_boundary(
  self : WorkbenchCommissioningReportActionResponse,
) -> Bool {
  self.schema == "isoproject.workbench.commissioning-report-action.v2" &&
  self.resource.passes_no_live_boundary() &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
pub(all) struct WorkbenchCommissioningReportExport {
  schema : String
  report : WorkbenchCommissioningReport
  base_commissioning_report_text : String
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchCommissioningReportExport::to_json_text(
  self : WorkbenchCommissioningReportExport,
) -> String {
  self.to_json().stringify()
}

///|
pub fn workbench_commissioning_report_export_from_json(
  text : String,
) -> WorkbenchCommissioningReportExport? {
  Some(@json.from_json(@json.parse(text[:]))) catch {
    _ => None
  }
}

///|
pub fn WorkbenchCommissioningReportExport::passes_no_live_boundary(
  self : WorkbenchCommissioningReportExport,
) -> Bool {
  self.schema == "isoproject.workbench.commissioning-report-export.v2" &&
  self.report.passes_no_live_boundary() &&
  self.base_commissioning_report_text.contains(
    "schema=isoproject.commissioning-report.v1",
  ) &&
  self.base_commissioning_report_text.contains("no_live_io=true") &&
  self.base_commissioning_report_text.contains("live_execution_attempted=false") &&
  self.passes_report_integrity() &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
pub(all) enum WorkbenchCommissioningReportExportLookup {
  Found(WorkbenchCommissioningReportExport, String)
  StaleContext
  NotFound
} derive(Debug)

///|
pub(all) struct WorkbenchCommissioningReportExportError {
  schema : String
  status : String
  http_status : Int
  report_sequence : Int
  issues : Array[String]
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchCommissioningReportExportError::to_json_text(
  self : WorkbenchCommissioningReportExportError,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchCommissioningReportExportError::passes_no_live_boundary(
  self : WorkbenchCommissioningReportExportError,
) -> Bool {
  self.schema == "isoproject.workbench.commissioning-report-export-error.v1" &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}
