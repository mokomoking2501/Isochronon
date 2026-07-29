///|
/// Typed E5C6 project document resources for preview and explicit activation.

///|
pub(all) struct WorkbenchProjectDocumentSummary {
  project_id : String
  project_name : String
  root_id : String
  node_count : Int
  application_count : Int
  task_count : Int
  asset_count : Int
  provider_slot_count : Int
  protocol_adapter_binding_count : Int
  valid_protocol_adapter_binding_count : Int
  invalid_protocol_adapter_binding_count : Int
  protocol_adapter_binding_issue_count : Int
  protocol_adapter_binding_digest : String
  runtime_profile_count : Int
  live_profile_count : Int
  capability_vector_count : Int
  missing_capability_count : Int
  incompatible_capability_binding_count : Int
  unresolved_object_contract_registry_count : Int
  incompatible_object_contract_binding_count : Int
  unresolved_protocol_session_count : Int
  incompatible_protocol_edge_count : Int
  deterministic_runner_compatible : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProjectDocumentLintIssue {
  code : String
  target : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProjectDocumentResource {
  schema : String
  status : String
  project_revision : Int
  source_format : String
  document_digest : String
  workbench_composition_generation : Int
  manifest_bundle_catalog_digest : String
  manifest_bundle_resolution_digest : String
  document_text : String
  input_byte_count : Int
  lint_status : String
  lint_issue_count : Int
  summary : WorkbenchProjectDocumentSummary
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProjectDocumentResource::to_json_text(
  self : WorkbenchProjectDocumentResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchProjectDocumentResource::passes_no_live_boundary(
  self : WorkbenchProjectDocumentResource,
) -> Bool {
  self.schema == @shared.ProjectDocument.response_schema() &&
  self.status == "active" &&
  self.project_revision > 0 &&
  self.source_format == "json" &&
  self.document_digest.length() > 0 &&
  self.workbench_composition_generation > 0 &&
  self.manifest_bundle_catalog_digest.length() > 0 &&
  self.manifest_bundle_resolution_digest.length() > 0 &&
  self.input_byte_count == @utf8.encode(self.document_text).length() &&
  self.lint_issue_count >= 0 &&
  self.lint_status == (if self.lint_issue_count == 0 { "pass" } else { "fail" }) &&
  self.summary.protocol_adapter_binding_count >= 0 &&
  self.summary.valid_protocol_adapter_binding_count +
  self.summary.invalid_protocol_adapter_binding_count ==
  self.summary.protocol_adapter_binding_count &&
  self.summary.protocol_adapter_binding_issue_count >= 0 &&
  self.summary.protocol_adapter_binding_digest.length() > 0 &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.runtime_observation_verified &&
  !self.live_evidence_claim
}

///|
pub(all) struct WorkbenchProjectDocumentPreviewResponse {
  schema : String
  status : String
  http_status : Int
  preview_sequence : Int
  base_project_revision : Int
  source_format : String
  input_byte_count : Int
  document_digest : String
  workbench_composition_generation : Int
  manifest_bundle_catalog_digest : String
  manifest_bundle_resolution_digest : String
  document_text : String
  activation_ready : Bool
  lint_issue_count : Int
  retained_issue_count : Int
  dropped_issue_count : Int
  issues : Array[WorkbenchProjectDocumentLintIssue]
  summary : WorkbenchProjectDocumentSummary?
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProjectDocumentPreviewResponse::to_json_text(
  self : WorkbenchProjectDocumentPreviewResponse,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchProjectDocumentPreviewResponse::passes_no_live_boundary(
  self : WorkbenchProjectDocumentPreviewResponse,
) -> Bool {
  self.schema == @shared.ProjectPreview.response_schema() &&
  self.preview_sequence > 0 &&
  self.base_project_revision > 0 &&
  self.input_byte_count >= 0 &&
  self.workbench_composition_generation > 0 &&
  self.manifest_bundle_catalog_digest.length() > 0 &&
  self.manifest_bundle_resolution_digest.length() > 0 &&
  self.lint_issue_count >= 0 &&
  self.retained_issue_count == self.issues.length() &&
  self.lint_issue_count == self.retained_issue_count + self.dropped_issue_count &&
  self.activation_ready == (self.status == "preview-ready") &&
  (match self.summary {
    Some(summary) =>
      summary.protocol_adapter_binding_count >= 0 &&
      summary.valid_protocol_adapter_binding_count +
      summary.invalid_protocol_adapter_binding_count ==
      summary.protocol_adapter_binding_count &&
      summary.protocol_adapter_binding_issue_count >= 0 &&
      summary.protocol_adapter_binding_digest.length() > 0
    None => true
  }) &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.runtime_observation_verified &&
  !self.live_evidence_claim
}

///|
pub(all) struct WorkbenchProjectActivationResponse {
  schema : String
  status : String
  http_status : Int
  issue_count : Int
  issues : Array[String]
  requested_preview_sequence : Int
  requested_preview_digest : String
  activated : Bool
  project_tree_reset : Bool
  runtime_store_reset : Bool
  contract_monitor_reset : Bool
  runner_store_reset : Bool
  report_store_reset : Bool
  artifact_bundle_store_reset : Bool
  current : WorkbenchProjectDocumentResource
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProjectActivationResponse::to_json_text(
  self : WorkbenchProjectActivationResponse,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchProjectActivationResponse::passes_no_live_boundary(
  self : WorkbenchProjectActivationResponse,
) -> Bool {
  self.schema == @shared.ProjectActivate.response_schema() &&
  self.issue_count == self.issues.length() &&
  self.current.passes_no_live_boundary() &&
  self.activated ==
  (
    self.status == "activated" &&
    self.http_status == 202 &&
    self.project_tree_reset &&
    self.runtime_store_reset &&
    self.contract_monitor_reset &&
    self.runner_store_reset &&
    self.report_store_reset &&
    self.artifact_bundle_store_reset
  ) &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.runtime_observation_verified &&
  !self.live_evidence_claim
}

///|
pub(all) struct WorkbenchProjectActivationOutcome {
  response : WorkbenchProjectActivationResponse
  project : @project.IsoProject?
}
