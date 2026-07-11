///|
/// Browser-to-backend request DTOs. These types intentionally have no native,
/// HTTP, project-store, runner-store, or provider dependencies.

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
pub fn workbench_project_activate_request_from_json(
  text : String,
) -> WorkbenchProjectActivateRequest? {
  Some(@json.from_json(@json.parse(text[:]))) catch {
    _ => None
  }
}

///|
pub fn workbench_project_activate_request_issues(
  request : WorkbenchProjectActivateRequest,
) -> Array[String] {
  let issues : Array[String] = []
  if request.preview_sequence <= 0 {
    issues.push("preview_sequence must be positive")
  }
  if request.preview_digest.trim().length() == 0 {
    issues.push("preview_digest is required")
  }
  issues
}

///|
pub(all) struct WorkbenchRunnerStartRequest {
  project_id : String
  project_revision : Int
  seed : Int
  variant : String
  pace_ms : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRunnerStartRequest::make(
  project_id~ : String,
  project_revision? : Int = 1,
  seed~ : Int,
  variant? : String = "nominal",
  pace_ms? : Int = 20,
) -> WorkbenchRunnerStartRequest {
  { project_id, project_revision, seed, variant, pace_ms }
}

///|
pub fn WorkbenchRunnerStartRequest::to_json_text(
  self : WorkbenchRunnerStartRequest,
) -> String {
  self.to_json().stringify()
}

///|
pub fn workbench_runner_start_request_from_json(
  text : String,
) -> WorkbenchRunnerStartRequest? {
  Some(@json.from_json(@json.parse(text[:]))) catch {
    _ => None
  }
}

///|
pub fn workbench_runner_start_request_issues(
  request : WorkbenchRunnerStartRequest,
) -> Array[String] {
  let issues : Array[String] = []
  if request.project_id.trim().length() == 0 {
    issues.push("project_id is required")
  }
  if request.project_revision <= 0 {
    issues.push("project_revision must be positive")
  }
  if request.seed < 0 {
    issues.push("seed must be non-negative")
  }
  if !["nominal", "stale-command", "out-of-order-status", "injected-fault"].contains(
      request.variant,
    ) {
    issues.push("variant is not supported")
  }
  if request.pace_ms < 1 || request.pace_ms > 1000 {
    issues.push("pace_ms must be in 1..1000")
  }
  issues
}

///|
pub(all) struct WorkbenchLiveActionRequest {
  adapter : String
  interface_name : String
  confirm_interface_name : String
  allow_live : Bool
  artifact_dir : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchLiveActionRequest::make(
  adapter? : String = "windows-npcap",
  interface_name? : String = "",
  confirm_interface_name? : String = "",
  allow_live? : Bool = false,
  artifact_dir? : String = "_build/isoproject-workbench",
) -> WorkbenchLiveActionRequest {
  { adapter, interface_name, confirm_interface_name, allow_live, artifact_dir }
}

///|
pub fn WorkbenchLiveActionRequest::to_json_text(
  self : WorkbenchLiveActionRequest,
) -> String {
  self.to_json().stringify()
}

///|
pub fn workbench_live_action_request_from_json(
  text : String,
) -> WorkbenchLiveActionRequest? {
  Some(@json.from_json(@json.parse(text[:]))) catch {
    _ => None
  }
}

///|
pub fn workbench_live_action_request_issues(
  request : WorkbenchLiveActionRequest,
) -> Array[String] {
  let issues : Array[String] = []
  if request.adapter.trim().length() == 0 {
    issues.push("adapter is required")
  }
  if request.artifact_dir.trim().length() == 0 {
    issues.push("artifact_dir is required")
  }
  if request.allow_live {
    if request.interface_name.trim().length() == 0 {
      issues.push("interface_name is required when allow_live=true")
    }
    if request.confirm_interface_name != request.interface_name {
      issues.push("confirm_interface_name must exactly match interface_name")
    }
  }
  issues
}

///|
pub(all) struct WorkbenchCommissioningReportGenerateRequest {
  project_id : String
  project_revision : Int
  source_session_id : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchCommissioningReportGenerateRequest::make(
  project_id~ : String,
  project_revision~ : Int,
  source_session_id~ : String,
) -> WorkbenchCommissioningReportGenerateRequest {
  { project_id, project_revision, source_session_id }
}

///|
pub fn WorkbenchCommissioningReportGenerateRequest::to_json_text(
  self : WorkbenchCommissioningReportGenerateRequest,
) -> String {
  self.to_json().stringify()
}

///|
pub fn workbench_commissioning_report_generate_request_from_json(
  text : String,
) -> WorkbenchCommissioningReportGenerateRequest? {
  Some(@json.from_json(@json.parse(text[:]))) catch {
    _ => None
  }
}

///|
pub fn workbench_commissioning_report_generate_request_issues(
  request : WorkbenchCommissioningReportGenerateRequest,
) -> Array[String] {
  let issues : Array[String] = []
  if request.project_id.trim().length() == 0 {
    issues.push("project_id is required")
  }
  if request.project_revision <= 0 {
    issues.push("project_revision must be positive")
  }
  if request.source_session_id.trim().length() == 0 {
    issues.push("source_session_id is required")
  }
  issues
}

///|
pub(all) struct WorkbenchOfflineArtifactBundleGenerateRequest {
  project_id : String
  project_revision : Int
  report_sequence : Int
  source_session_id : String
  report_digest : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchOfflineArtifactBundleGenerateRequest::make(
  project_id~ : String,
  project_revision~ : Int,
  report_sequence~ : Int,
  source_session_id~ : String,
  report_digest~ : String,
) -> WorkbenchOfflineArtifactBundleGenerateRequest {
  {
    project_id,
    project_revision,
    report_sequence,
    source_session_id,
    report_digest,
  }
}

///|
pub fn WorkbenchOfflineArtifactBundleGenerateRequest::to_json_text(
  self : WorkbenchOfflineArtifactBundleGenerateRequest,
) -> String {
  self.to_json().stringify()
}

///|
pub fn workbench_offline_artifact_bundle_generate_request_from_json(
  text : String,
) -> WorkbenchOfflineArtifactBundleGenerateRequest? {
  Some(@json.from_json(@json.parse(text[:]))) catch {
    _ => None
  }
}

///|
pub fn workbench_offline_artifact_bundle_generate_request_issues(
  request : WorkbenchOfflineArtifactBundleGenerateRequest,
) -> Array[String] {
  let issues : Array[String] = []
  if request.project_id.trim().length() == 0 {
    issues.push("project_id is required")
  }
  if request.project_revision <= 0 {
    issues.push("project_revision must be positive")
  }
  if request.report_sequence <= 0 {
    issues.push("report_sequence must be positive")
  }
  if request.source_session_id.trim().length() == 0 {
    issues.push("source_session_id is required")
  }
  if request.report_digest.trim().length() == 0 {
    issues.push("report_digest is required")
  }
  issues
}
