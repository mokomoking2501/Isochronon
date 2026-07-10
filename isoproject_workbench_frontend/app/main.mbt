///|
/// JS build member installed before the native workbench behavior script. It
/// exports the shared manifest and typed DTO serializers to the actual page.

///|
fn frontend_contract_manifest_text() -> String {
  @shared.workbench_api_contract_manifest_json()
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
extern "js" fn install_workbench_contract(
  manifest_json : String,
  project_activate_builder : (Int, String) -> String,
  runner_start_builder : (String, Int, Int, String, Int) -> String,
  live_action_builder : (String, String, String, Bool, String) -> String,
) -> Unit =
  #|function(manifestJson, projectActivateBuilder, runnerStartBuilder, liveActionBuilder) {
  #|  const manifest = JSON.parse(manifestJson);
  #|  if (manifest.schema !== "isoproject.workbench.api-contract.v1") {
  #|    throw new Error("workbench contract manifest schema mismatch");
  #|  }
  #|  globalThis.IsoProjectWorkbenchApiContract = manifest;
  #|  globalThis.IsoProjectWorkbenchApiRequests = Object.freeze({
  #|    projectActivate: (sequence, digest) => JSON.parse(projectActivateBuilder(sequence, digest)),
  #|    runnerStart: (projectId, revision, seed, variant, paceMs) => JSON.parse(runnerStartBuilder(projectId, revision, seed, variant, paceMs)),
  #|    liveAction: (adapter, interfaceName, confirmation, allowLive, artifactDir) => JSON.parse(liveActionBuilder(adapter, interfaceName, confirmation, allowLive, artifactDir)),
  #|  });
  #|}

///|
fn main {
  install_workbench_contract(
    frontend_contract_manifest_text(),
    frontend_project_activate_request_text,
    frontend_runner_start_request_text,
    frontend_live_action_request_text,
  )
}
