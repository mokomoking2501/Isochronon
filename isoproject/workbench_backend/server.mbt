///|
/// Native HTTP backend for the IsoProject engineering workbench.
///
/// This server exposes the E5A workbench plan, E5C1 read-only project/task
/// resources, the browser shell, E5C2 typed live-action handoffs, and the E5C3A
/// runner-reported runtime observation store, the E5C4 Object Contract monitor,
/// the E5C3B1 local deterministic runner stream, E5C5 bounded Npcap interface
/// discovery, E5C6 bounded project document preview/activation, and E5C8
/// process-local offline commissioning report history plus deterministic
/// attachment export, E5C9 revision-bound offline artifact bundles, E5C10
/// detached bundle import-to-preview, and the E5C11 frontend-owned gzip bundle.
/// E6 adds declaration-only library registry inspection for the active project.
/// E7 adds declaration-only E3 run-profile plan inspection.
/// E9 adds declaration-only link capability matrix inspection.
/// E10 adds static Object Contract requirement/capability binding inspection.
/// It
/// starts a localhost listener and enumerates host
/// interface names, but it does not run a handoff command, open a NIC, execute
/// live I/O, scan devices, capture frames, verify a runtime or trace source, or
/// claim live evidence.

///|
struct WorkbenchBackendConfig {
  workbench_config : @workbench.WorkbenchServerConfig
} derive(Eq, Debug)

///|
fn workbench_backend_config(
  host? : String = "127.0.0.1",
  port? : Int = 8765,
  adapter? : String = "windows-npcap",
  interface_name? : String = "",
  confirm_interface_name? : String = "",
  allow_live? : Bool = false,
  artifact_dir? : String = "_build/isoproject-workbench",
) -> WorkbenchBackendConfig {
  {
    workbench_config: @workbench.workbench_server_config(
      host~,
      port~,
      adapter~,
      interface_name~,
      confirm_interface_name~,
      allow_live~,
      artifact_dir~,
    ),
  }
}

///|
let workbench_frontend_headers : Map[String, String] = {
  "Cache-Control": "no-cache",
  "Content-Encoding": "gzip",
  "Content-Type": "text/javascript; charset=utf-8",
  "Vary": "Accept-Encoding",
  "X-Content-Type-Options": "nosniff",
}

///|
struct WorkbenchBackendProjectState {
  manifest_bundle_catalog : @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog
  document_store : @document.WorkbenchProjectDocumentStore
  mut runtime_store : @runtime.WorkbenchRuntimeStore
  mut contract_monitor_store : @contract_monitor.WorkbenchContractMonitorStore
  mut protocol_monitor_store : @protocol_monitor.WorkbenchProtocolMonitorStore
  mut runner_store : @runner.WorkbenchRunnerStore
  mut report_store : @report.WorkbenchCommissioningReportStore
  mut artifact_bundle_store : @artifact_bundle.WorkbenchOfflineArtifactBundleStore
}

///|
struct WorkbenchRunnerTaskHandle {
  session_id : String
  project_revision : Int
  active : Ref[Bool]
  task : @async.Task[Unit]
}

///|
priv enum WorkbenchBoundedRequestText {
  Text(String)
  TooLarge(Int)
  InvalidUtf8
}

///|
fn WorkbenchBackendProjectState::new(
  project : @project.IsoProject,
) -> WorkbenchBackendProjectState {
  let manifest_bundle_catalog = workbench_backend_manifest_bundle_catalog()
  let document_store = @document.WorkbenchProjectDocumentStore::new(
    project,
    manifest_bundle_catalog~,
  )
  let revision = document_store.current().project_revision
  {
    manifest_bundle_catalog,
    document_store,
    runtime_store: workbench_backend_runtime_store(project),
    contract_monitor_store: workbench_backend_contract_monitor_store(project),
    protocol_monitor_store: @protocol_monitor.WorkbenchProtocolMonitorStore::new(
      project,
      project_revision=revision,
      manifest_bundle_catalog~,
    ),
    runner_store: workbench_backend_runner_store(
      project, revision, manifest_bundle_catalog,
    ),
    report_store: @report.WorkbenchCommissioningReportStore::new(
      project_id=project.id,
      project_revision=revision,
    ),
    artifact_bundle_store: @artifact_bundle.WorkbenchOfflineArtifactBundleStore::new(
      project_id=project.id,
      project_revision=revision,
    ),
  }
}

///|
fn WorkbenchBackendProjectState::activate(
  self : WorkbenchBackendProjectState,
  request : @shared.WorkbenchProjectActivateRequest,
  blocker : String,
) -> @document.WorkbenchProjectActivationResponse {
  let outcome = self.document_store.activate(request, blocker~)
  match outcome.project {
    Some(project) => {
      let revision = outcome.response.current.project_revision
      self.runtime_store = @runtime.WorkbenchRuntimeStore::new(project)
      self.contract_monitor_store = @contract_monitor.workbench_axis_contract_monitor_store(
        project,
      )
      self.protocol_monitor_store = @protocol_monitor.WorkbenchProtocolMonitorStore::new(
        project,
        project_revision=revision,
        manifest_bundle_catalog=self.manifest_bundle_catalog,
      )
      self.runner_store = @runner.WorkbenchRunnerStore::new(
        project,
        project_revision=revision,
        manifest_bundle_catalog=self.manifest_bundle_catalog,
      )
      self.report_store = @report.WorkbenchCommissioningReportStore::new(
        project_id=project.id,
        project_revision=revision,
      )
      self.artifact_bundle_store = @artifact_bundle.WorkbenchOfflineArtifactBundleStore::new(
        project_id=project.id,
        project_revision=revision,
      )
    }
    None => ()
  }
  outcome.response
}

///|
fn workbench_backend_addr(config : WorkbenchBackendConfig) -> String {
  "\{config.workbench_config.host}:\{config.workbench_config.port}"
}

///|
fn workbench_backend_project() -> @project.IsoProject {
  @project.iso_project_fixture()
}

///|
fn workbench_backend_runtime_store(
  project : @project.IsoProject,
) -> @runtime.WorkbenchRuntimeStore {
  @runtime.WorkbenchRuntimeStore::new(project)
}

///|
fn workbench_backend_contract_monitor_store(
  project : @project.IsoProject,
) -> @contract_monitor.WorkbenchContractMonitorStore {
  @contract_monitor.workbench_axis_contract_monitor_store(project)
}

///|
fn workbench_backend_runner_store(
  project : @project.IsoProject,
  project_revision : Int,
  manifest_bundle_catalog : @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog,
) -> @runner.WorkbenchRunnerStore {
  @runner.WorkbenchRunnerStore::new(
    project,
    project_revision~,
    manifest_bundle_catalog~,
  )
}

///|
fn workbench_backend_manifest_bundle_catalog() -> @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog {
  @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog::new(
    workbench_composition_generation=1,
  ).with_asset(@scenario.cia402_protocol_runtime_adapter_manifest_asset())
}

///|
fn workbench_backend_interface_store() -> @interfaces.WorkbenchInterfaceDiscoveryStore {
  @interfaces.WorkbenchInterfaceDiscoveryStore::new()
}

///|
fn workbench_backend_project_tree_json(project : @project.IsoProject) -> String {
  @view.workbench_project_tree_resource(project).to_json_text()
}

///|
fn workbench_backend_tasks_json(project : @project.IsoProject) -> String {
  @view.workbench_task_resource(project).to_json_text()
}

///|
fn workbench_backend_libraries_json(
  project : @project.IsoProject,
  project_revision : Int,
  manifest_bundle_catalog : @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog,
) -> String {
  let manifest_bundle = @protocol_monitor.resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    project_revision~,
    catalog=manifest_bundle_catalog,
  ).assessment()
  @libraries.workbench_library_registry_resource(
    project,
    project_revision,
    manifest_bundle=Some(manifest_bundle),
  ).to_json_text()
}

///|
fn workbench_backend_run_plans_json(
  project : @project.IsoProject,
  project_revision : Int,
) -> String {
  @run_plans.workbench_run_plan_resource(project, project_revision).to_json_text()
}

///|
fn workbench_backend_project_validation_json(
  project : @project.IsoProject,
  project_revision : Int,
) -> String {
  @validation.workbench_project_validation_resource(project, project_revision).to_json_text()
}

///|
fn workbench_backend_capabilities_json(
  project : @project.IsoProject,
  project_revision : Int,
) -> String {
  @capabilities.workbench_capability_matrix_resource(project, project_revision).to_json_text()
}

///|
fn workbench_backend_contract_requirements_json(
  project : @project.IsoProject,
  project_revision : Int,
) -> String {
  @contract_requirements.workbench_contract_requirement_resource(
    project, project_revision,
  ).to_json_text()
}

///|
fn workbench_backend_protocol_sessions_json(
  project : @project.IsoProject,
  project_revision : Int,
) -> String {
  @protocol_sessions.workbench_protocol_session_resource(
    project, project_revision,
  ).to_json_text()
}

///|
fn workbench_backend_plan_text(config : WorkbenchBackendConfig) -> String {
  let plan = @workbench.workbench_server_plan(config=config.workbench_config)
  "schema=" +
  @shared.WorkbenchPlan.response_schema() +
  " endpoint=" +
  @shared.WorkbenchPlan.path() +
  " status=ok\n" +
  join_lines(@workbench.workbench_server_plan_lines(plan))
}

///|
fn workbench_backend_interfaces_json(
  interface_store : @interfaces.WorkbenchInterfaceDiscoveryStore,
) -> String {
  interface_store.snapshot().to_json_text()
}

///|
fn workbench_backend_refresh_interfaces_json(
  interface_store : @interfaces.WorkbenchInterfaceDiscoveryStore,
) -> String {
  interface_store.refresh().to_json_text()
}

///|
fn workbench_backend_live_route_refusal_text(
  config : WorkbenchBackendConfig,
) -> String {
  let plan = @workbench.workbench_server_plan(config=config.workbench_config)
  "schema=" +
  @shared.WorkbenchLiveRoute.response_schema() +
  " endpoint=" +
  @shared.WorkbenchLiveRoute.path() +
  " status=refused http_status=403\n" +
  "reason=E5B native server exposes plan and refusal only; live route execution remains deferred\n" +
  "deployment_status=\{plan.deployment_status} allow_live=\{bool_text(plan.config.allow_live)} live_gate_satisfied=\{bool_text(plan.live_gate_satisfied)}\n" +
  "boundary server_executes_live_io_now=false server_route_may_open_nic_now=false live_evidence_claim=false\n"
}

///|
fn workbench_backend_not_found_text(path : String) -> String {
  "schema=isoproject.workbench-backend.error.v1 status=not-found path=\{path}\n"
}

///|
fn workbench_backend_http_method(request : @http.Request) -> String {
  match request.meth {
    Get => "GET"
    Post => "POST"
    _ => ""
  }
}

///|
async fn handle_workbench_request(
  root : @async.TaskGroup[Unit],
  config : WorkbenchBackendConfig,
  project_state : WorkbenchBackendProjectState,
  interface_store : @interfaces.WorkbenchInterfaceDiscoveryStore,
  runner_task_slot : Ref[WorkbenchRunnerTaskHandle?],
  request : @http.Request,
  body : &@io.Reader,
  conn : @http.ServerConnection,
) -> Unit {
  if request.meth == Get && request.path == "/" {
    send_content(
      conn, 200, "OK", "text/html; charset=utf-8", workbench_index_html,
    )
    return
  }
  if request.meth == Get && request.path == "/frontend.js" {
    send_binary(
      conn, 200, "OK", workbench_frontend_headers, embedded_workbench_frontend_js_gz,
    )
    return
  }
  guard @shared.workbench_api_endpoint_for_request(
      workbench_backend_http_method(request),
      request.path,
    )
    is Some(endpoint) else {
    send_text(
      conn,
      404,
      "NotFound",
      workbench_backend_not_found_text(request.path),
    )
    return
  }
  match endpoint {
    @shared.WorkbenchPlan =>
      send_api_text(
        conn,
        @shared.WorkbenchPlan,
        200,
        "OK",
        workbench_backend_plan_text(config),
      )
    @shared.WorkbenchContract =>
      send_api_content(
        conn,
        @shared.WorkbenchContract,
        200,
        "OK",
        "application/json; charset=utf-8",
        @shared.workbench_api_contract_manifest_json(),
      )
    @shared.Interfaces =>
      send_api_content(
        conn,
        @shared.Interfaces,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_interfaces_json(interface_store),
      )
    @shared.InterfacesRefresh =>
      send_api_content(
        conn,
        @shared.InterfacesRefresh,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_refresh_interfaces_json(interface_store),
      )
    @shared.ProjectDocument =>
      send_api_content(
        conn,
        @shared.ProjectDocument,
        200,
        "OK",
        "application/json; charset=utf-8",
        project_state.document_store.current().to_json_text(),
      )
    @shared.ProjectPreview =>
      respond_project_document_preview(
        request,
        conn,
        project_state.document_store,
        body,
      )
    @shared.ProjectArtifactImport =>
      respond_project_artifact_import(
        request,
        conn,
        project_state.document_store,
        body,
      )
    @shared.ProjectActivate =>
      respond_project_document_activate(
        conn, project_state, runner_task_slot, body,
      )
    @shared.ProjectTree =>
      send_api_content(
        conn,
        @shared.ProjectTree,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_project_tree_json(
          project_state.document_store.project(),
        ),
      )
    @shared.ProjectLibraries =>
      send_api_content(
        conn,
        @shared.ProjectLibraries,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_libraries_json(
          project_state.document_store.project(),
          project_state.document_store.current().project_revision,
          project_state.manifest_bundle_catalog,
        ),
      )
    @shared.ProjectRunPlans =>
      send_api_content(
        conn,
        @shared.ProjectRunPlans,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_run_plans_json(
          project_state.document_store.project(),
          project_state.document_store.current().project_revision,
        ),
      )
    @shared.ProjectValidation =>
      send_api_content(
        conn,
        @shared.ProjectValidation,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_project_validation_json(
          project_state.document_store.project(),
          project_state.document_store.current().project_revision,
        ),
      )
    @shared.ProjectCapabilities =>
      send_api_content(
        conn,
        @shared.ProjectCapabilities,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_capabilities_json(
          project_state.document_store.project(),
          project_state.document_store.current().project_revision,
        ),
      )
    @shared.ProjectContractRequirements =>
      send_api_content(
        conn,
        @shared.ProjectContractRequirements,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_contract_requirements_json(
          project_state.document_store.project(),
          project_state.document_store.current().project_revision,
        ),
      )
    @shared.ProjectProtocolSessions =>
      send_api_content(
        conn,
        @shared.ProjectProtocolSessions,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_protocol_sessions_json(
          project_state.document_store.project(),
          project_state.document_store.current().project_revision,
        ),
      )
    @shared.Tasks =>
      send_api_content(
        conn,
        @shared.Tasks,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_tasks_json(project_state.document_store.project()),
      )
    @shared.RuntimeResources =>
      send_api_content(
        conn,
        @shared.RuntimeResources,
        200,
        "OK",
        "application/json; charset=utf-8",
        project_state.runtime_store.resources().to_json_text(),
      )
    @shared.RuntimeSnapshot =>
      send_api_content(
        conn,
        @shared.RuntimeSnapshot,
        200,
        "OK",
        "application/json; charset=utf-8",
        project_state.runtime_store.snapshot().to_json_text(),
      )
    @shared.RuntimeDiagnostics =>
      send_api_content(
        conn,
        @shared.RuntimeDiagnostics,
        200,
        "OK",
        "application/json; charset=utf-8",
        project_state.runtime_store.diagnostics().to_json_text(),
      )
    @shared.RuntimeEvidence =>
      send_api_content(
        conn,
        @shared.RuntimeEvidence,
        200,
        "OK",
        "application/json; charset=utf-8",
        project_state.runtime_store.evidence().to_json_text(),
      )
    @shared.RuntimeContracts =>
      send_api_content(
        conn,
        @shared.RuntimeContracts,
        200,
        "OK",
        "application/json; charset=utf-8",
        project_state.contract_monitor_store.resource().to_json_text(),
      )
    @shared.RuntimeProtocols =>
      send_api_content(
        conn,
        @shared.RuntimeProtocols,
        200,
        "OK",
        "application/json; charset=utf-8",
        project_state.protocol_monitor_store.resource().to_json_text(),
      )
    @shared.RuntimeRunner =>
      send_api_content(
        conn,
        @shared.RuntimeRunner,
        200,
        "OK",
        "application/json; charset=utf-8",
        project_state.runner_store.resource().to_json_text(),
      )
    @shared.RuntimeRunnerStart =>
      respond_runner_start(
        root,
        conn,
        project_state.runner_store,
        runner_task_slot,
        project_state.runtime_store,
        project_state.contract_monitor_store,
        project_state.protocol_monitor_store,
        body,
      )
    @shared.RuntimeRunnerStop =>
      respond_runner_stop(
        conn,
        project_state.runner_store,
        runner_task_slot,
        project_state.runtime_store,
        project_state.protocol_monitor_store,
      )
    @shared.RuntimeRunnerStream =>
      respond_runner_stream(request, conn, project_state.runner_store)
    @shared.RuntimeObservations =>
      respond_runtime_observation(conn, project_state.runtime_store, body)
    @shared.RuntimeContractObservations =>
      respond_contract_monitor_observation(
        conn,
        project_state.contract_monitor_store,
        project_state.runtime_store,
        body,
      )
    @shared.CommissioningReports =>
      send_api_content(
        conn,
        @shared.CommissioningReports,
        200,
        "OK",
        "application/json; charset=utf-8",
        project_state.report_store.collection().to_json_text(),
      )
    @shared.CommissioningReportGenerate =>
      respond_commissioning_report_generate(conn, project_state, body)
    @shared.CommissioningReportExport =>
      respond_commissioning_report_export(request, conn, project_state)
    @shared.CommissioningArtifactBundles =>
      send_api_content(
        conn,
        @shared.CommissioningArtifactBundles,
        200,
        "OK",
        "application/json; charset=utf-8",
        project_state.artifact_bundle_store.resource().to_json_text(),
      )
    @shared.CommissioningArtifactBundleGenerate =>
      respond_offline_artifact_bundle_generate(conn, project_state, body)
    @shared.CommissioningArtifactBundleExport =>
      respond_offline_artifact_bundle_export(request, conn, project_state)
    @shared.CommissioningArtifactBundleVerify =>
      respond_offline_artifact_bundle_verify(request, conn, project_state, body)
    @shared.ProfinetScan =>
      respond_live_action(
        conn,
        @shared.ProfinetScan,
        @view.ProfinetScan,
        interface_store,
        body,
      )
    @shared.MoonEcatScan =>
      respond_live_action(
        conn,
        @shared.MoonEcatScan,
        @view.MoonEcatScan,
        interface_store,
        body,
      )
    @shared.LiveCommissioning =>
      respond_live_action(
        conn,
        @shared.LiveCommissioning,
        @view.LiveCommissioning,
        interface_store,
        body,
      )
    @shared.DiagnosticsCapture =>
      respond_live_action(
        conn,
        @shared.DiagnosticsCapture,
        @view.DiagnosticsCapture,
        interface_store,
        body,
      )
    @shared.WorkbenchLiveRoute =>
      send_api_text(
        conn,
        @shared.WorkbenchLiveRoute,
        403,
        "Forbidden",
        workbench_backend_live_route_refusal_text(config),
      )
  }
}

///|
async fn respond_project_document_preview(
  request : @http.Request,
  conn : @http.ServerConnection,
  document_store : @document.WorkbenchProjectDocumentStore,
  body : &@io.Reader,
) -> Unit {
  let byte_capacity = @document.workbench_project_document_byte_capacity()
  let mut close_connection = false
  let response = if request_declared_body_exceeds(request, byte_capacity) {
    close_connection = true
    document_store.reject_too_large(byte_capacity + 1)
  } else {
    match read_bounded_request_text(body, byte_capacity) {
      Text(raw_body) => document_store.preview(raw_body)
      TooLarge(observed_byte_count) => {
        close_connection = true
        document_store.reject_too_large(observed_byte_count)
      }
      InvalidUtf8 => document_store.preview("")
    }
  }
  if response.http_status == 413 && close_connection {
    send_api_content_and_close(
      conn,
      @shared.ProjectPreview,
      response.http_status,
      http_reason(response.http_status),
      "application/json; charset=utf-8",
      response.to_json_text(),
    )
  } else {
    send_api_content(
      conn,
      @shared.ProjectPreview,
      response.http_status,
      http_reason(response.http_status),
      "application/json; charset=utf-8",
      response.to_json_text(),
    )
  }
}

///|
async fn respond_project_artifact_import(
  request : @http.Request,
  conn : @http.ServerConnection,
  document_store : @document.WorkbenchProjectDocumentStore,
  body : &@io.Reader,
) -> Unit {
  let capacity = @artifact_bundle.workbench_offline_artifact_bundle_wire_byte_capacity()
  let mut close_connection = false
  let response = if request_declared_body_exceeds(request, capacity) {
    close_connection = true
    workbench_project_artifact_import_too_large_response(document_store)
  } else {
    match read_bounded_request_text(body, capacity) {
      Text(text) =>
        workbench_project_artifact_import_response(document_store, text)
      TooLarge(_) => {
        close_connection = true
        workbench_project_artifact_import_too_large_response(document_store)
      }
      InvalidUtf8 =>
        workbench_project_artifact_import_response(document_store, "{")
    }
  }
  if response.http_status == 413 && close_connection {
    send_api_content_and_close(
      conn,
      @shared.ProjectArtifactImport,
      response.http_status,
      http_reason(response.http_status),
      "application/json; charset=utf-8",
      response.to_json_text(),
    )
  } else {
    send_api_content(
      conn,
      @shared.ProjectArtifactImport,
      response.http_status,
      http_reason(response.http_status),
      "application/json; charset=utf-8",
      response.to_json_text(),
    )
  }
}

///|
fn workbench_project_artifact_import_response(
  document_store : @document.WorkbenchProjectDocumentStore,
  text : String,
) -> @artifact_bundle.WorkbenchOfflineArtifactBundleImportResponse {
  match
    @artifact_bundle.workbench_offline_artifact_bundle_inspect_for_import(text) {
    @artifact_bundle.ImportReady(inspection, project_text) => {
      let active_document = document_store.current()
      let preview = document_store.preview(project_text)
      inspection.to_import_response(active_document, preview=Some(preview))
    }
    @artifact_bundle.ImportRejected(inspection) => {
      let active_document = document_store.current()
      inspection.to_import_response(active_document)
    }
  }
}

///|
fn workbench_project_artifact_import_too_large_response(
  document_store : @document.WorkbenchProjectDocumentStore,
) -> @artifact_bundle.WorkbenchOfflineArtifactBundleImportResponse {
  @artifact_bundle.workbench_offline_artifact_bundle_import_too_large_response(
    document_store.current(),
  )
}

///|
fn request_declared_body_exceeds(
  request : @http.Request,
  byte_capacity : Int,
) -> Bool {
  guard request.headers.get("content-length") is Some(text) else {
    return false
  }
  let bytes = @utf8.encode(text)
  guard !bytes.is_empty() else { return false }
  let mut value = 0
  for byte in bytes {
    if byte < b'0' || byte > b'9' {
      return false
    }
    value = value * 10 + byte.to_int() - b'0'.to_int()
    if value > byte_capacity {
      return true
    }
  }
  false
}

///|
async fn read_bounded_request_text(
  body : &@io.Reader,
  byte_capacity : Int,
) -> WorkbenchBoundedRequestText {
  let limit = byte_capacity + 1
  let buffer = FixedArray::make(limit, b'0')
  let mut received = 0
  while received < limit {
    let count = body.read(buffer, offset=received, max_len=limit - received)
    if count == 0 {
      break
    }
    received += count
  }
  if received > byte_capacity {
    return TooLarge(received)
  }
  let bytes = buffer.unsafe_reinterpret_as_bytes()[:received]
  let text = @utf8.decode(bytes) catch { _ => return InvalidUtf8 }
  Text(text)
}

///|
async fn respond_project_document_activate(
  conn : @http.ServerConnection,
  project_state : WorkbenchBackendProjectState,
  runner_task_slot : Ref[WorkbenchRunnerTaskHandle?],
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  guard @shared.workbench_project_activate_request_from_json(raw_body)
    is Some(request) else {
    let response = @document.workbench_project_activation_invalid_json_response(
      project_state.document_store,
    )
    send_api_content(
      conn,
      @shared.ProjectActivate,
      response.http_status,
      http_reason(response.http_status),
      "application/json; charset=utf-8",
      response.to_json_text(),
    )
    return
  }
  let runner_resource = project_state.runner_store.resource()
  let mut blocker = ""
  if !runner_resource.is_terminal() {
    blocker = "project activation is blocked while the deterministic runner is active"
  } else {
    match runner_task_slot.val {
      Some(handle) =>
        if handle.active.val {
          blocker = "project activation is blocked while the runner task slot is active"
        } else {
          handle.task.cancel()
          runner_task_slot.val = None
        }
      None => ()
    }
  }
  let response = project_state.activate(request, blocker)
  send_api_content(
    conn,
    @shared.ProjectActivate,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
async fn respond_runner_start(
  root : @async.TaskGroup[Unit],
  conn : @http.ServerConnection,
  runner_store : @runner.WorkbenchRunnerStore,
  runner_task_slot : Ref[WorkbenchRunnerTaskHandle?],
  runtime_store : @runtime.WorkbenchRuntimeStore,
  contract_monitor_store : @contract_monitor.WorkbenchContractMonitorStore,
  protocol_monitor_store : @protocol_monitor.WorkbenchProtocolMonitorStore,
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  let outcome = match
    @shared.workbench_runner_start_request_from_json(raw_body) {
    Some(request) => runner_store.start(request, protocol_monitor_store)
    None => {
      let response = @runner.workbench_runner_invalid_json_response(
        runner_store,
      )
      send_runner_action(conn, @shared.RuntimeRunnerStart, response)
      return
    }
  }
  match outcome.session {
    Some(session) => {
      match runner_task_slot.val {
        Some(previous) => previous.task.cancel()
        None => ()
      }
      let task_active = Ref(true)
      let task = root.spawn(no_wait=true, allow_failure=true, () => {
        defer {
          task_active.val = false
          match runner_task_slot.val {
            Some(current) =>
              if current.session_id == session.id() &&
                current.project_revision == session.project_revision() {
                runner_task_slot.val = None
              }
            None => ()
          }
        }
        try {
          guard runner_store.mark_running(session, runtime_store) else {
            return
          }
          let execution = @runner.workbench_runner_execute(session)
          guard runner_store.mark_executed(session, execution) else { return }
          for index in 0..<execution.event_count() {
            @async.sleep(session.pace_ms())
            guard runner_store.record_trace_event(session, execution, index) else {
              return
            }
          }
          ignore(
            runner_store.complete(
              session, execution, runtime_store, contract_monitor_store, protocol_monitor_store,
            ),
          )
        } catch {
          error =>
            runner_store.fail_if_active(
              session,
              runtime_store,
              "runner task failed: " + to_repr(error).to_string(),
            )
        }
      })
      runner_task_slot.val = Some({
        session_id: session.id(),
        project_revision: session.project_revision(),
        active: task_active,
        task,
      })
    }
    None => ()
  }
  send_runner_action(conn, @shared.RuntimeRunnerStart, outcome.response)
}

///|
async fn respond_runner_stop(
  conn : @http.ServerConnection,
  runner_store : @runner.WorkbenchRunnerStore,
  runner_task_slot : Ref[WorkbenchRunnerTaskHandle?],
  runtime_store : @runtime.WorkbenchRuntimeStore,
  protocol_monitor_store : @protocol_monitor.WorkbenchProtocolMonitorStore,
) -> Unit {
  let response = runner_store.stop(runtime_store, protocol_monitor_store)
  if response.status == "stopped" {
    match runner_task_slot.val {
      Some(handle) => {
        handle.task.cancel()
        handle.task.wait() catch {
          _ => ()
        }
      }
      None => ()
    }
  }
  send_runner_action(conn, @shared.RuntimeRunnerStop, response)
}

///|
async fn send_runner_action(
  conn : @http.ServerConnection,
  endpoint : @shared.WorkbenchApiEndpoint,
  response : @runner.WorkbenchRunnerActionResponse,
) -> Unit {
  send_api_content(
    conn,
    endpoint,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
async fn respond_runner_stream(
  request : @http.Request,
  conn : @http.ServerConnection,
  runner_store : @runner.WorkbenchRunnerStore,
) -> Unit {
  let resource = runner_store.resource()
  let session_id = resource.source_session_id
  let requested_revision = runner_stream_revision(request.path)
  if requested_revision != resource.project_revision {
    send_api_content(
      conn,
      @shared.RuntimeRunnerStream,
      409,
      "Conflict",
      "application/json; charset=utf-8",
      "{\"schema\":\"" +
      @shared.RuntimeRunnerStream.response_schema(index=2) +
      "\",\"status\":\"project-revision-mismatch\",\"project_revision\":" +
      resource.project_revision.to_string() +
      ",\"live_evidence_claim\":false}",
    )
    return
  }
  if session_id.length() == 0 {
    send_api_content(
      conn,
      @shared.RuntimeRunnerStream,
      409,
      "Conflict",
      "application/json; charset=utf-8",
      "{\"schema\":\"" +
      @shared.RuntimeRunnerStream.response_schema(index=2) +
      "\",\"status\":\"no-session\",\"live_evidence_claim\":false}",
    )
    return
  }
  if !workbench_backend_api_status_allowed(@shared.RuntimeRunnerStream, 101) {
    send_content(
      conn, 500, "Internal Server Error", "text/plain; charset=utf-8", "workbench shared API status contract violation",
    )
    return
  }
  let ws = @websocket.Conn::from_http_server(request, conn)
  defer ws.close()
  let mut cursor = runner_stream_cursor(request.path)
  try {
    for ;; {
      let page = runner_store.events_after(session_id, cursor)
      match page.gap_frame() {
        Some(gap) => ws.send_text(gap.to_json_text())
        None => ()
      }
      for event in page.events {
        ws.send_text(event.to_json_text())
      }
      cursor = page.next_sequence
      if page.terminal {
        ws.send_close() catch {
          _ => ()
        }
        return
      }
      @async.sleep(25)
    }
  } catch {
    _ => ws.send_close() catch { _ => () }
  }
}

///|
fn runner_stream_cursor(path : String) -> Int {
  runner_stream_query_int(path, "after")
}

///|
fn runner_stream_revision(path : String) -> Int {
  runner_stream_query_int(path, "revision")
}

///|
fn runner_stream_query_int(path : String, name : String) -> Int {
  parse_positive_int_text(runner_stream_query_text(path, name))
}

///|
fn runner_stream_query_text(path : String, name : String) -> String {
  let path_parts = path.split("?").to_array()
  if path_parts.length() < 2 {
    return ""
  }
  for field in path_parts[1].split("&") {
    let pair = field.split("=").to_array()
    if pair.length() == 2 && pair[0] == name {
      return decode_query_component(pair[1].to_owned())
    }
  }
  ""
}

///|
fn decode_query_component(text : String) -> String {
  let bytes = @utf8.encode(text)
  let decoded : Array[Byte] = []
  let mut index = 0
  while index < bytes.length() {
    if bytes[index] == b'%' && index + 2 < bytes.length() {
      let high = query_hex_digit(bytes[index + 1])
      let low = query_hex_digit(bytes[index + 2])
      if high >= 0 && low >= 0 {
        decoded.push(((high << 4) | low).to_byte())
        index += 3
        continue
      }
    }
    if bytes[index] == b'+' {
      decoded.push(b' ')
    } else {
      decoded.push(bytes[index])
    }
    index += 1
  }
  @utf8.decode(Bytes::from_array(decoded)) catch {
    _ => text
  }
}

///|
fn query_hex_digit(byte : Byte) -> Int {
  if byte >= b'0' && byte <= b'9' {
    byte.to_int() - b'0'.to_int()
  } else if byte >= b'a' && byte <= b'f' {
    byte.to_int() - b'a'.to_int() + 10
  } else if byte >= b'A' && byte <= b'F' {
    byte.to_int() - b'A'.to_int() + 10
  } else {
    -1
  }
}

///|
async fn respond_runtime_observation(
  conn : @http.ServerConnection,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  let response = workbench_runtime_response_from_text(runtime_store, raw_body)
  send_api_content(
    conn,
    @shared.RuntimeObservations,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
fn workbench_runtime_response_from_text(
  runtime_store : @runtime.WorkbenchRuntimeStore,
  raw_body : String,
) -> @runtime.WorkbenchRuntimeIngestResponse {
  match @runtime.workbench_runtime_observation_request_from_json(raw_body) {
    Some(request) => runtime_store.ingest(request)
    None =>
      @runtime.workbench_runtime_invalid_json_response(
        runtime_store.snapshot().sequence,
      )
  }
}

///|
async fn respond_contract_monitor_observation(
  conn : @http.ServerConnection,
  contract_monitor_store : @contract_monitor.WorkbenchContractMonitorStore,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  let response = workbench_contract_monitor_response_from_text(
    contract_monitor_store, runtime_store, raw_body,
  )
  send_api_content(
    conn,
    @shared.RuntimeContractObservations,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
async fn respond_commissioning_report_generate(
  conn : @http.ServerConnection,
  project_state : WorkbenchBackendProjectState,
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  let response = match
    @shared.workbench_commissioning_report_generate_request_from_json(raw_body) {
    Some(request) =>
      project_state.report_store.generate(
        request,
        project_state.document_store.project(),
        project_state.runner_store.resource(),
        project_state.runtime_store.snapshot(),
        project_state.runtime_store.evidence(),
        project_state.contract_monitor_store.resource(),
        project_state.protocol_monitor_store.resource(),
      )
    None =>
      @report.workbench_commissioning_report_invalid_json_response(
        project_state.report_store,
      )
  }
  send_api_content(
    conn,
    @shared.CommissioningReportGenerate,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
async fn respond_commissioning_report_export(
  request : @http.Request,
  conn : @http.ServerConnection,
  project_state : WorkbenchBackendProjectState,
) -> Unit {
  let project_revision = commissioning_report_export_revision(request.path)
  let report_sequence = commissioning_report_export_sequence(request.path)
  let source_session_id = commissioning_report_export_session(request.path)
  if project_revision <= 0 ||
    report_sequence <= 0 ||
    source_session_id.length() == 0 {
    let error = @report.workbench_commissioning_report_export_error(
      "invalid-query",
      400,
      report_sequence,
      [
        "project_revision and sequence must be positive and source_session_id is required",
      ],
    )
    send_api_content(
      conn,
      @shared.CommissioningReportExport,
      error.http_status,
      http_reason(error.http_status),
      "application/json; charset=utf-8",
      error.to_json_text(),
    )
    return
  }
  match
    project_state.report_store.lookup_export(
      project_revision, report_sequence, source_session_id,
    ) {
    @report.Found(_, export_text) =>
      send_api_download(
        conn,
        @shared.CommissioningReportExport,
        200,
        "OK",
        "isoproject-commissioning-report-" +
        report_sequence.to_string() +
        ".json",
        "application/json; charset=utf-8",
        export_text,
      )
    @report.StaleContext => {
      let error = @report.workbench_commissioning_report_export_error(
        "stale-context",
        409,
        report_sequence,
        ["commissioning report export context does not match retained report"],
      )
      send_api_content(
        conn,
        @shared.CommissioningReportExport,
        error.http_status,
        http_reason(error.http_status),
        "application/json; charset=utf-8",
        error.to_json_text(),
      )
    }
    @report.NotFound => {
      let error = @report.workbench_commissioning_report_export_error(
        "not-found",
        404,
        report_sequence,
        ["commissioning report sequence is not retained"],
      )
      send_api_content(
        conn,
        @shared.CommissioningReportExport,
        error.http_status,
        http_reason(error.http_status),
        "application/json; charset=utf-8",
        error.to_json_text(),
      )
    }
  }
}

///|
fn commissioning_report_export_revision(path : String) -> Int {
  runner_stream_query_int(path, "project_revision")
}

///|
fn commissioning_report_export_sequence(path : String) -> Int {
  runner_stream_query_int(path, "sequence")
}

///|
fn commissioning_report_export_session(path : String) -> String {
  runner_stream_query_text(path, "source_session_id")
}

///|
async fn respond_offline_artifact_bundle_generate(
  conn : @http.ServerConnection,
  project_state : WorkbenchBackendProjectState,
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  let response = match
    @shared.workbench_offline_artifact_bundle_generate_request_from_json(
      raw_body,
    ) {
    Some(request) => {
      let issues = @shared.workbench_offline_artifact_bundle_generate_request_issues(
        request,
      )
      if !issues.is_empty() {
        @artifact_bundle.workbench_offline_artifact_bundle_generate_error_response(
          project_state.artifact_bundle_store,
          "validation-error",
          422,
          issues,
        )
      } else if request.project_id !=
        project_state.document_store.current().summary.project_id ||
        request.project_revision !=
        project_state.document_store.current().project_revision {
        @artifact_bundle.workbench_offline_artifact_bundle_generate_error_response(
          project_state.artifact_bundle_store,
          "stale-context",
          409,
          [
            "offline artifact request does not match the active project revision",
          ],
        )
      } else {
        match
          project_state.report_store.lookup_export(
            request.project_revision,
            request.report_sequence,
            request.source_session_id,
          ) {
          @report.Found(payload, export_text) =>
            project_state.artifact_bundle_store.generate(
              request,
              project_state.document_store.current(),
              project_state.document_store.project(),
              payload,
              export_text,
            )
          @report.StaleContext =>
            @artifact_bundle.workbench_offline_artifact_bundle_generate_error_response(
              project_state.artifact_bundle_store,
              "stale-context",
              409,
              ["commissioning report context does not match retained report"],
            )
          @report.NotFound =>
            @artifact_bundle.workbench_offline_artifact_bundle_generate_error_response(
              project_state.artifact_bundle_store,
              "not-found",
              404,
              ["commissioning report sequence is not retained"],
            )
        }
      }
    }
    None =>
      @artifact_bundle.workbench_offline_artifact_bundle_invalid_generate_json_response(
        project_state.artifact_bundle_store,
      )
  }
  send_api_content(
    conn,
    @shared.CommissioningArtifactBundleGenerate,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
async fn respond_offline_artifact_bundle_export(
  request : @http.Request,
  conn : @http.ServerConnection,
  project_state : WorkbenchBackendProjectState,
) -> Unit {
  let project_revision = runner_stream_query_int(
    request.path,
    "project_revision",
  )
  let report_sequence = runner_stream_query_int(request.path, "report_sequence")
  let source_session_id = runner_stream_query_text(
    request.path,
    "source_session_id",
  )
  let bundle_digest = runner_stream_query_text(
    request.path,
    "bundle_integrity_digest",
  )
  if project_revision <= 0 ||
    report_sequence <= 0 ||
    source_session_id.length() == 0 ||
    bundle_digest.length() == 0 {
    let error = @artifact_bundle.workbench_offline_artifact_bundle_export_error(
      "invalid-query",
      400,
      [
        "project_revision and report_sequence must be positive; source_session_id and bundle_integrity_digest are required",
      ],
    )
    send_api_content(
      conn,
      @shared.CommissioningArtifactBundleExport,
      error.http_status,
      http_reason(error.http_status),
      "application/json; charset=utf-8",
      error.to_json_text(),
    )
    return
  }
  match
    project_state.artifact_bundle_store.lookup_export(
      project_revision, report_sequence, source_session_id, bundle_digest,
    ) {
    @artifact_bundle.Found(_, export_text) =>
      send_api_download(
        conn,
        @shared.CommissioningArtifactBundleExport,
        200,
        "OK",
        "isoproject-offline-artifacts-r" +
        project_revision.to_string() +
        "-report-" +
        report_sequence.to_string() +
        ".json",
        "application/json; charset=utf-8",
        export_text,
      )
    @artifact_bundle.StaleContext => {
      let error = @artifact_bundle.workbench_offline_artifact_bundle_export_error(
        "stale-context",
        409,
        ["offline artifact export context does not match current bundle"],
      )
      send_api_content(
        conn,
        @shared.CommissioningArtifactBundleExport,
        error.http_status,
        http_reason(error.http_status),
        "application/json; charset=utf-8",
        error.to_json_text(),
      )
    }
    @artifact_bundle.NotFound => {
      let error = @artifact_bundle.workbench_offline_artifact_bundle_export_error(
        "not-found",
        404,
        ["offline artifact bundle is not available"],
      )
      send_api_content(
        conn,
        @shared.CommissioningArtifactBundleExport,
        error.http_status,
        http_reason(error.http_status),
        "application/json; charset=utf-8",
        error.to_json_text(),
      )
    }
  }
}

///|
async fn respond_offline_artifact_bundle_verify(
  request : @http.Request,
  conn : @http.ServerConnection,
  project_state : WorkbenchBackendProjectState,
  body : &@io.Reader,
) -> Unit {
  let capacity = @artifact_bundle.workbench_offline_artifact_bundle_wire_byte_capacity()
  let mut close_connection = false
  let response = if request_declared_body_exceeds(request, capacity) {
    close_connection = true
    @artifact_bundle.workbench_offline_artifact_bundle_verify_too_large_response()
  } else {
    match read_bounded_request_text(body, capacity) {
      Text(text) =>
        project_state.artifact_bundle_store.verify(
          text,
          project_state.document_store.current(),
          project_state.document_store.project(),
        )
      TooLarge(_) => {
        close_connection = true
        @artifact_bundle.workbench_offline_artifact_bundle_verify_too_large_response()
      }
      InvalidUtf8 =>
        project_state.artifact_bundle_store.verify(
          "{",
          project_state.document_store.current(),
          project_state.document_store.project(),
        )
    }
  }
  if response.http_status == 413 && close_connection {
    send_api_content_and_close(
      conn,
      @shared.CommissioningArtifactBundleVerify,
      response.http_status,
      http_reason(response.http_status),
      "application/json; charset=utf-8",
      response.to_json_text(),
    )
  } else {
    send_api_content(
      conn,
      @shared.CommissioningArtifactBundleVerify,
      response.http_status,
      http_reason(response.http_status),
      "application/json; charset=utf-8",
      response.to_json_text(),
    )
  }
}

///|
fn workbench_contract_monitor_response_from_text(
  contract_monitor_store : @contract_monitor.WorkbenchContractMonitorStore,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  raw_body : String,
) -> @contract_monitor.WorkbenchContractMonitorIngestResponse {
  match @contract_monitor.workbench_contract_trace_request_from_json(raw_body) {
    Some(request) =>
      contract_monitor_store.ingest(request, runtime_store.snapshot())
    None =>
      @contract_monitor.workbench_contract_monitor_invalid_json_response(
        contract_monitor_store.resource().monitor_sequence,
      )
  }
}

///|
async fn respond_live_action(
  conn : @http.ServerConnection,
  endpoint : @shared.WorkbenchApiEndpoint,
  kind : @view.WorkbenchLiveActionKind,
  interface_store : @interfaces.WorkbenchInterfaceDiscoveryStore,
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  let response = workbench_live_action_response_from_text(
    kind,
    raw_body,
    interface_store.snapshot(),
  )
  send_api_content(
    conn,
    endpoint,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
fn workbench_live_action_response_from_text(
  kind : @view.WorkbenchLiveActionKind,
  raw_body : String,
  interface_snapshot : @interfaces.WorkbenchInterfaceDiscoverySnapshot,
) -> @view.WorkbenchLiveActionResponse {
  match @shared.workbench_live_action_request_from_json(raw_body) {
    Some(request) =>
      @view.workbench_live_action_response(kind, request).with_interfaces_observed(
        interface_snapshot.contains_exact(request.interface_name),
      )
    None => @view.workbench_live_action_invalid_json_response(kind)
  }
}

///|
fn http_reason(status : Int) -> String {
  match status {
    201 => "Created"
    413 => "Content Too Large"
    202 => "Accepted"
    400 => "Bad Request"
    409 => "Conflict"
    403 => "Forbidden"
    422 => "Unprocessable Entity"
    404 => "Not Found"
    _ => "Error"
  }
}

///|
fn workbench_backend_api_status_allowed(
  endpoint : @shared.WorkbenchApiEndpoint,
  status : Int,
) -> Bool {
  endpoint.accepts_status(status)
}

///|
async fn send_api_text(
  conn : @http.ServerConnection,
  endpoint : @shared.WorkbenchApiEndpoint,
  code : Int,
  reason : String,
  body : String,
) -> Unit {
  send_api_content(
    conn, endpoint, code, reason, "text/plain; charset=utf-8", body,
  )
}

///|
async fn send_api_content(
  conn : @http.ServerConnection,
  endpoint : @shared.WorkbenchApiEndpoint,
  code : Int,
  reason : String,
  content_type : String,
  body : String,
) -> Unit {
  if !workbench_backend_api_status_allowed(endpoint, code) {
    send_content(
      conn, 500, "Internal Server Error", "text/plain; charset=utf-8", "workbench shared API status contract violation",
    )
    return
  }
  send_content(conn, code, reason, content_type, body)
}

///|
async fn send_api_content_and_close(
  conn : @http.ServerConnection,
  endpoint : @shared.WorkbenchApiEndpoint,
  code : Int,
  reason : String,
  content_type : String,
  body : String,
) -> Unit {
  if !workbench_backend_api_status_allowed(endpoint, code) {
    send_content_and_close(
      conn, 500, "Internal Server Error", "text/plain; charset=utf-8", "workbench shared API status contract violation",
    )
    return
  }
  send_content_and_close(conn, code, reason, content_type, body)
}

///|
async fn send_api_download(
  conn : @http.ServerConnection,
  endpoint : @shared.WorkbenchApiEndpoint,
  code : Int,
  reason : String,
  file_name : String,
  content_type : String,
  body : String,
) -> Unit {
  if !workbench_backend_api_status_allowed(endpoint, code) {
    send_content(
      conn, 500, "Internal Server Error", "text/plain; charset=utf-8", "workbench shared API status contract violation",
    )
    return
  }
  conn
  ..send_response(code, reason, extra_headers={
    "Cache-Control": "no-store",
    "Content-Disposition": "attachment; filename=\"" + file_name + "\"",
    "Content-Type": content_type,
    "X-Content-Type-Options": "nosniff",
  })
  ..write(body)
  .end_response()
}

///|
async fn send_text(
  conn : @http.ServerConnection,
  code : Int,
  reason : String,
  body : String,
) -> Unit {
  send_content(conn, code, reason, "text/plain; charset=utf-8", body)
}

///|
async fn send_content(
  conn : @http.ServerConnection,
  code : Int,
  reason : String,
  content_type : String,
  body : String,
) -> Unit {
  conn
  ..send_response(code, reason, extra_headers={
    "Cache-Control": "no-store",
    "Content-Type": content_type,
    "X-Content-Type-Options": "nosniff",
  })
  ..write(body)
  .end_response()
}

///|
async fn send_binary(
  conn : @http.ServerConnection,
  code : Int,
  reason : String,
  headers : Map[String, String],
  body : Bytes,
) -> Unit {
  conn
  ..send_response(code, reason, extra_headers=headers)
  ..write(body)
  .end_response()
}

///|
/// A bounded rejection must not leave an unread oversized body on a keep-alive
/// connection. Closing after the complete response prevents the async HTTP
/// server from trying to drain an attacker-controlled remainder before the next
/// request.
async fn send_content_and_close(
  conn : @http.ServerConnection,
  code : Int,
  reason : String,
  content_type : String,
  body : String,
) -> Unit {
  conn
  ..send_response(code, reason, extra_headers={
    "Cache-Control": "no-store",
    "Connection": "close",
    "Content-Type": content_type,
    "X-Content-Type-Options": "nosniff",
  })
  ..write(body)
  .end_response()
  conn.close()
}

///|
fn join_lines(lines : Array[String]) -> String {
  let mut text = ""
  for i in 0..<lines.length() {
    text = text + lines[i] + "\n"
  }
  text
}

///|
fn parse_backend_config(args : Array[String]) -> WorkbenchBackendConfig {
  let host = parse_text_option(args, "--host", default="127.0.0.1")
  let port = parse_int_option(args, "--port", 8765)
  let adapter = parse_text_option(args, "--adapter", default="windows-npcap")
  let iface = parse_text_option(
    args,
    "--iface",
    default=parse_text_option(args, "--interface", default=""),
  )
  let confirm = parse_text_option(
    args,
    "--confirm-interface",
    default=parse_text_option(args, "--confirm", default=""),
  )
  let artifact_dir = parse_text_option(
    args,
    "--artifact-dir",
    default="_build/isoproject-workbench",
  )
  workbench_backend_config(
    host~,
    port~,
    adapter~,
    interface_name=iface,
    confirm_interface_name=confirm,
    allow_live=has_flag(args, "--allow-live"),
    artifact_dir~,
  )
}

///|
fn parse_int_option(args : Array[String], name : String, default : Int) -> Int {
  for i in 0..<args.length() {
    if args[i] == name && i + 1 < args.length() {
      return parse_positive_int_text(args[i + 1])
    }
  }
  default
}

///|
fn parse_positive_int_text(text : String) -> Int {
  if text == "" {
    return 0
  }
  let bytes = @utf8.encode(text)
  let mut value = 0
  for ch in bytes {
    if ch < b'0' || ch > b'9' {
      return 0
    }
    value = value * 10 + ch.to_int() - b'0'.to_int()
  }
  value
}

///|
fn parse_text_option(
  args : Array[String],
  name : String,
  default~ : String,
) -> String {
  for i in 0..<args.length() {
    if args[i] == name && i + 1 < args.length() {
      return args[i + 1]
    }
  }
  default
}

///|
fn has_flag(args : Array[String], name : String) -> Bool {
  args.any(fn(arg) { arg == name })
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
async fn main {
  let config = parse_backend_config(@env.args())
  let project_state = WorkbenchBackendProjectState::new(
    workbench_backend_project(),
  )
  let interface_store = workbench_backend_interface_store()
  let runner_task_slot : Ref[WorkbenchRunnerTaskHandle?] = Ref(None)
  let addr = workbench_backend_addr(config)
  let server = @http.Server(@socket.Addr::parse(addr), reuse_addr=true, headers={
    "Server": "isoproject-workbench-backend",
  })
  println(
    "schema=isoproject.workbench-backend.start.v1 status=listening addr=http://\{addr}",
  )
  @async.with_task_group(root => {
    server.run_forever((request, body, conn) => {
      handle_workbench_request(
        root, config, project_state, interface_store, runner_task_slot, request,
        body, conn,
      )
    })
  }) catch {
    err =>
      println(
        "schema=isoproject.workbench-backend.stop.v1 status=terminated error=\{err}",
      )
  }
}
