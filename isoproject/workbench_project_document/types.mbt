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
  runtime_profile_count : Int
  live_profile_count : Int
  deterministic_runner_compatible : Bool
} derive(Eq, Debug, ToJson)

///|
pub(all) struct WorkbenchProjectDocumentLintIssue {
  code : String
  target : String
  message : String
} derive(Eq, Debug, ToJson)

///|
pub(all) struct WorkbenchProjectDocumentResource {
  schema : String
  status : String
  project_revision : Int
  source_format : String
  document_digest : String
  document_text : String
  input_byte_count : Int
  lint_status : String
  lint_issue_count : Int
  summary : WorkbenchProjectDocumentSummary
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson)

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
  self.schema == "isoproject.workbench.project-document.v1" &&
  self.status == "active" &&
  self.project_revision > 0 &&
  self.source_format == "json" &&
  self.document_digest.length() > 0 &&
  self.input_byte_count == @utf8.encode(self.document_text).length() &&
  self.lint_issue_count >= 0 &&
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
} derive(Eq, Debug, ToJson)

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
  self.schema == "isoproject.workbench.project-preview.v1" &&
  self.preview_sequence > 0 &&
  self.base_project_revision > 0 &&
  self.input_byte_count >= 0 &&
  self.lint_issue_count >= 0 &&
  self.retained_issue_count == self.issues.length() &&
  self.lint_issue_count == self.retained_issue_count + self.dropped_issue_count &&
  self.activation_ready == (self.status == "preview-ready") &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.runtime_observation_verified &&
  !self.live_evidence_claim
}

///|
pub(all) struct WorkbenchProjectActivateRequest {
  preview_sequence : Int
  preview_digest : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProjectActivateRequest::make(
  preview_sequence~ : Int,
  preview_digest~ : String,
) -> WorkbenchProjectActivateRequest {
  { preview_sequence, preview_digest }
}

///|
pub fn WorkbenchProjectActivateRequest::to_json_text(
  self : WorkbenchProjectActivateRequest,
) -> String {
  self.to_json().stringify()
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
  current : WorkbenchProjectDocumentResource
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson)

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
  self.schema == "isoproject.workbench.project-activation.v1" &&
  self.issue_count == self.issues.length() &&
  self.current.passes_no_live_boundary() &&
  self.activated ==
  (
    self.status == "activated" &&
    self.http_status == 202 &&
    self.project_tree_reset &&
    self.runtime_store_reset &&
    self.contract_monitor_reset &&
    self.runner_store_reset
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

///|
pub fn workbench_project_activate_request_from_json(
  text : String,
) -> WorkbenchProjectActivateRequest? {
  Some(@json.from_json(@json.parse(text[:]))) catch {
    _ => None
  }
}
