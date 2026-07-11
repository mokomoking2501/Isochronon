///|
/// JS build member installed before the native workbench behavior script. It
/// exports the shared manifest and typed DTO serializers to the actual page.

///|
fn frontend_contract_manifest_text() -> String {
  @shared.workbench_api_contract_manifest_json()
}

///|
fn frontend_decode_response_text(
  endpoint_id : String,
  http_status : Int,
  text : String,
) -> String {
  @response_boundary.workbench_decode_state_response(
    endpoint_id, http_status, text,
  ).to_json_text()
}

///|
fn frontend_project_activate_request_text(
  preview_sequence : Int,
  preview_digest : String,
) -> String {
  @shared.WorkbenchProjectActivateRequest::make(
    preview_sequence~,
    preview_digest~,
  ).to_json_text()
}

///|
fn frontend_runner_start_request_text(
  project_id : String,
  project_revision : Int,
  seed : Int,
  variant : String,
  pace_ms : Int,
) -> String {
  @shared.WorkbenchRunnerStartRequest::make(
    project_id~,
    project_revision~,
    seed~,
    variant~,
    pace_ms~,
  ).to_json_text()
}

///|
fn frontend_live_action_request_text(
  adapter : String,
  interface_name : String,
  confirm_interface_name : String,
  allow_live : Bool,
  artifact_dir : String,
) -> String {
  @shared.WorkbenchLiveActionRequest::make(
    adapter~,
    interface_name~,
    confirm_interface_name~,
    allow_live~,
    artifact_dir~,
  ).to_json_text()
}

///|
fn frontend_commissioning_report_generate_request_text(
  project_id : String,
  project_revision : Int,
  source_session_id : String,
) -> String {
  @shared.WorkbenchCommissioningReportGenerateRequest::make(
    project_id~,
    project_revision~,
    source_session_id~,
  ).to_json_text()
}

///|
fn frontend_offline_artifact_bundle_generate_request_text(
  project_id : String,
  project_revision : Int,
  report_sequence : Int,
  source_session_id : String,
  report_digest : String,
) -> String {
  @shared.WorkbenchOfflineArtifactBundleGenerateRequest::make(
    project_id~,
    project_revision~,
    report_sequence~,
    source_session_id~,
    report_digest~,
  ).to_json_text()
}

///|
extern "js" fn install_workbench_contract(
  manifest_json : String,
  project_activate_builder : (Int, String) -> String,
  runner_start_builder : (String, Int, Int, String, Int) -> String,
  live_action_builder : (String, String, String, Bool, String) -> String,
  commissioning_report_builder : (String, Int, String) -> String,
  offline_artifact_builder : (String, Int, Int, String, String) -> String,
) -> Unit =
  #|function(manifestJson, projectActivateBuilder, runnerStartBuilder, liveActionBuilder, commissioningReportBuilder, offlineArtifactBuilder) {
  #|  const manifest = JSON.parse(manifestJson);
  #|  if (manifest.schema !== "isoproject.workbench.api-contract.v1") {
  #|    throw new Error("workbench contract manifest schema mismatch");
  #|  }
  #|  globalThis.IsoProjectWorkbenchApiContract = manifest;
  #|  globalThis.IsoProjectWorkbenchApiRequests = Object.freeze({
  #|    projectActivate: (sequence, digest) => JSON.parse(projectActivateBuilder(sequence, digest)),
  #|    runnerStart: (projectId, revision, seed, variant, paceMs) => JSON.parse(runnerStartBuilder(projectId, revision, seed, variant, paceMs)),
  #|    liveAction: (adapter, interfaceName, confirmation, allowLive, artifactDir) => JSON.parse(liveActionBuilder(adapter, interfaceName, confirmation, allowLive, artifactDir)),
  #|    commissioningReportGenerate: (projectId, revision, sourceSessionId) => JSON.parse(commissioningReportBuilder(projectId, revision, sourceSessionId)),
  #|    offlineArtifactBundleGenerate: (projectId, revision, reportSequence, sourceSessionId, reportDigest) => JSON.parse(offlineArtifactBuilder(projectId, revision, reportSequence, sourceSessionId, reportDigest)),
  #|  });
  #|  const epochCurrent = (currentEpoch, operationEpoch) => Number.isInteger(currentEpoch) && currentEpoch === operationEpoch;
  #|  globalThis.IsoProjectWorkbenchOperationGuards = Object.freeze({
  #|    epochCurrent,
  #|    reportCurrent: (currentEpoch, operationEpoch, current, expected) => epochCurrent(currentEpoch, operationEpoch) && Boolean(current && expected) && current.project_revision === expected.project_revision && current.report_sequence === expected.report_sequence && current.runner_session_id === expected.runner_session_id && current.report_digest === expected.report_digest,
  #|    artifactCurrent: (currentEpoch, operationEpoch, current, expected) => epochCurrent(currentEpoch, operationEpoch) && Boolean(current && expected) && current.project_revision === expected.project_revision && current.bundle_sequence === expected.bundle_sequence && current.report_sequence === expected.report_sequence && current.source_session_id === expected.source_session_id && current.bundle_integrity_digest === expected.bundle_integrity_digest,
  #|  });
  #|}

///|
extern "js" fn install_workbench_response_decoder(
  decoder : (String, Int, String) -> String,
) -> Unit =
  #|function(decoder) {
  #|  globalThis.IsoProjectWorkbenchApiResponses = Object.freeze({
  #|    decode: (endpointId, httpStatus, text) => JSON.parse(decoder(endpointId, httpStatus, text)),
  #|  });
  #|}

///|
fn main {
  install_workbench_contract(
    frontend_contract_manifest_text(),
    frontend_project_activate_request_text,
    frontend_runner_start_request_text,
    frontend_live_action_request_text,
    frontend_commissioning_report_generate_request_text,
    frontend_offline_artifact_bundle_generate_request_text,
  )
  install_workbench_response_decoder(frontend_decode_response_text)
  if workbench_document_available() {
    install_workbench_document(workbench_document_html)
    install_workbench_behavior()
  }
}
