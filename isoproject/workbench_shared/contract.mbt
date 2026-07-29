///|
/// Target-independent HTTP contract shared by the native workbench backend and
/// JS frontend contract consumer.

///|
pub(all) enum WorkbenchApiEndpoint {
  WorkbenchPlan
  WorkbenchContract
  Interfaces
  InterfacesRefresh
  ProjectDocument
  ProjectPreview
  ProjectArtifactImport
  ProjectActivate
  ProjectTree
  Tasks
  RuntimeResources
  RuntimeSnapshot
  RuntimeDiagnostics
  RuntimeEvidence
  RuntimeContracts
  RuntimeProtocols
  RuntimeRunner
  RuntimeRunnerStart
  RuntimeRunnerStop
  RuntimeRunnerStream
  RuntimeObservations
  RuntimeContractObservations
  CommissioningReports
  CommissioningReportGenerate
  CommissioningReportExport
  CommissioningArtifactBundles
  CommissioningArtifactBundleGenerate
  CommissioningArtifactBundleExport
  CommissioningArtifactBundleVerify
  ProfinetScan
  MoonEcatScan
  LiveCommissioning
  DiagnosticsCapture
  ProjectLibraries
  ProjectRunPlans
  ProjectValidation
  ProjectCapabilities
  ProjectContractRequirements
  ProjectProtocolSessions
  WorkbenchLiveRoute
} derive(Eq, Debug)

///|
pub(all) struct WorkbenchApiEndpointContract {
  id : String
  http_method : String
  path : String
  request_media_type : String
  request_shape : String
  request_fields : Array[String]
  response_schemas : Array[String]
  status_codes : Array[Int]
  stateful : Bool
  stream : Bool
  route_may_open_nic_when_executed : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchApiEndpointContract::to_json_text(
  self : WorkbenchApiEndpointContract,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchApiEndpoint::path(self : WorkbenchApiEndpoint) -> String {
  self.contract().path
}

///|
pub fn WorkbenchApiEndpoint::response_schema(
  self : WorkbenchApiEndpoint,
  index? : Int = 0,
) -> String {
  let schemas = self.contract().response_schemas
  guard index >= 0 && index < schemas.length() else { return "" }
  schemas[index]
}

///|
pub fn WorkbenchApiEndpointContract::accepts_status(
  self : WorkbenchApiEndpointContract,
  status : Int,
) -> Bool {
  self.status_codes.contains(status)
}

///|
pub fn WorkbenchApiEndpoint::accepts_status(
  self : WorkbenchApiEndpoint,
  status : Int,
) -> Bool {
  self.contract().accepts_status(status)
}

///|
pub fn WorkbenchApiEndpointContract::passes_no_live_boundary(
  self : WorkbenchApiEndpointContract,
) -> Bool {
  self.id.length() > 0 &&
  (self.http_method == "GET" || self.http_method == "POST") &&
  self.path.has_prefix("/api/") &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim &&
  (
    !self.route_may_open_nic_when_executed ||
    self.request_shape == "live-action"
  )
}

///|
pub(all) struct WorkbenchApiContractManifest {
  schema : String
  endpoint_count : Int
  endpoints : Array[WorkbenchApiEndpointContract]
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchApiContractManifest::to_json_text(
  self : WorkbenchApiContractManifest,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchApiContractManifest::passes_no_live_boundary(
  self : WorkbenchApiContractManifest,
) -> Bool {
  self.schema == "isoproject.workbench.api-contract.v1" &&
  self.endpoint_count == self.endpoints.length() &&
  self.endpoint_count == 40 &&
  self.endpoints.all(endpoint => endpoint.passes_no_live_boundary()) &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
fn endpoint_contract(
  id : String,
  http_method : String,
  path : String,
  response_schemas : Array[String],
  status_codes : Array[Int],
  request_media_type? : String = "",
  request_shape? : String = "none",
  request_fields? : Array[String] = [],
  stateful? : Bool = false,
  stream? : Bool = false,
  route_may_open_nic_when_executed? : Bool = false,
) -> WorkbenchApiEndpointContract {
  {
    id,
    http_method,
    path,
    request_media_type,
    request_shape,
    request_fields,
    response_schemas,
    status_codes,
    stateful,
    stream,
    route_may_open_nic_when_executed,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
pub fn WorkbenchApiEndpoint::contract(
  self : WorkbenchApiEndpoint,
) -> WorkbenchApiEndpointContract {
  match self {
    WorkbenchPlan =>
      endpoint_contract(
        "workbench-plan",
        "GET",
        "/api/workbench/plan",
        ["isoproject.workbench-backend.plan-api.v1"],
        [200],
      )
    WorkbenchContract =>
      endpoint_contract(
        "workbench-contract",
        "GET",
        "/api/workbench/contract",
        ["isoproject.workbench.api-contract.v1"],
        [200],
      )
    Interfaces =>
      endpoint_contract(
        "interfaces",
        "GET",
        "/api/interfaces",
        ["isoproject.workbench.npcap-interfaces.v1"],
        [200],
      )
    InterfacesRefresh =>
      endpoint_contract(
        "interfaces-refresh",
        "POST",
        "/api/interfaces/refresh",
        ["isoproject.workbench.npcap-interfaces.v1"],
        [200],
        stateful=true,
      )
    ProjectDocument =>
      endpoint_contract(
        "project-document",
        "GET",
        "/api/project/document",
        ["isoproject.workbench.project-document.v3"],
        [200],
      )
    ProjectPreview =>
      endpoint_contract(
        "project-preview",
        "POST",
        "/api/project/document/preview",
        ["isoproject.workbench.project-preview.v3"],
        [200, 400, 413, 422],
        request_media_type="text/plain; charset=utf-8",
        request_shape="project-document-text",
        stateful=true,
      )
    ProjectArtifactImport =>
      endpoint_contract(
        "project-artifact-import",
        "POST",
        "/api/project/document/import-artifact",
        ["isoproject.workbench.offline-artifact-import.v2"],
        [200, 400, 409, 413, 422],
        request_media_type="application/json",
        request_shape="offline-artifact-bundle-json",
        stateful=true,
      )
    ProjectActivate =>
      endpoint_contract(
        "project-activate",
        "POST",
        "/api/project/document/activate",
        ["isoproject.workbench.project-activation.v3"],
        [202, 400, 409, 422],
        request_media_type="application/json",
        request_shape="project-activate",
        request_fields=["preview_sequence", "preview_digest"],
        stateful=true,
      )
    ProjectTree =>
      endpoint_contract(
        "project-tree",
        "GET",
        "/api/project/tree",
        ["isoproject.workbench.project-tree.v1"],
        [200],
      )
    Tasks =>
      endpoint_contract(
        "tasks",
        "GET",
        "/api/tasks",
        ["isoproject.workbench.tasks.v1"],
        [200],
      )
    RuntimeResources =>
      endpoint_contract(
        "runtime-resources",
        "GET",
        "/api/runtime",
        [
          "isoproject.workbench.runtime-resources.v1", "isoproject.workbench.runtime-snapshot.v1",
          "isoproject.workbench.runtime-diagnostics.v1", "isoproject.workbench.runtime-evidence.v1",
        ],
        [200],
      )
    RuntimeSnapshot =>
      endpoint_contract(
        "runtime-snapshot",
        "GET",
        "/api/runtime/snapshot",
        ["isoproject.workbench.runtime-snapshot.v1"],
        [200],
      )
    RuntimeDiagnostics =>
      endpoint_contract(
        "runtime-diagnostics",
        "GET",
        "/api/runtime/diagnostics",
        ["isoproject.workbench.runtime-diagnostics.v1"],
        [200],
      )
    RuntimeEvidence =>
      endpoint_contract(
        "runtime-evidence",
        "GET",
        "/api/runtime/evidence",
        ["isoproject.workbench.runtime-evidence.v1"],
        [200],
      )
    RuntimeContracts =>
      endpoint_contract(
        "runtime-contracts",
        "GET",
        "/api/runtime/contracts",
        ["isoproject.workbench.contract-monitor.v1"],
        [200],
      )
    RuntimeProtocols =>
      endpoint_contract(
        "runtime-protocols",
        "GET",
        "/api/runtime/protocols",
        ["isoproject.workbench.protocol-monitor.v5"],
        [200],
      )
    RuntimeRunner =>
      endpoint_contract(
        "runtime-runner",
        "GET",
        "/api/runtime/runner",
        ["isoproject.workbench.runner.v2"],
        [200],
      )
    RuntimeRunnerStart =>
      endpoint_contract(
        "runtime-runner-start",
        "POST",
        "/api/runtime/runner/start",
        ["isoproject.workbench.runner-action.v2"],
        [202, 400, 409, 422],
        request_media_type="application/json",
        request_shape="runner-start",
        request_fields=[
          "project_id", "project_revision", "seed", "variant", "pace_ms",
        ],
        stateful=true,
      )
    RuntimeRunnerStop =>
      endpoint_contract(
        "runtime-runner-stop",
        "POST",
        "/api/runtime/runner/stop",
        ["isoproject.workbench.runner-action.v2"],
        [200, 202],
        stateful=true,
      )
    RuntimeRunnerStream =>
      endpoint_contract(
        "runtime-runner-stream",
        "GET",
        "/api/runtime/runner/stream",
        [
          "isoproject.workbench.runner-event.v2", "isoproject.workbench.runner-gap.v1",
          "isoproject.workbench.runner-stream-error.v1",
        ],
        [101, 409],
        stream=true,
      )
    RuntimeObservations =>
      endpoint_contract(
        "runtime-observations",
        "POST",
        "/api/runtime/observations",
        ["isoproject.workbench.runtime-ingest.v1"],
        [202, 400, 409, 422],
        request_media_type="application/json",
        request_shape="runtime-observation",
        stateful=true,
      )
    RuntimeContractObservations =>
      endpoint_contract(
        "runtime-contract-observations",
        "POST",
        "/api/runtime/contracts/observations",
        ["isoproject.workbench.contract-monitor-ingest.v1"],
        [202, 400, 409, 422],
        request_media_type="application/json",
        request_shape="contract-trace-observation",
        stateful=true,
      )
    CommissioningReports =>
      endpoint_contract(
        "commissioning-reports",
        "GET",
        "/api/commissioning/reports",
        ["isoproject.workbench.commissioning-reports.v2"],
        [200],
      )
    CommissioningReportGenerate =>
      endpoint_contract(
        "commissioning-report-generate",
        "POST",
        "/api/commissioning/reports",
        ["isoproject.workbench.commissioning-report-action.v2"],
        [200, 201, 400, 409, 422],
        request_media_type="application/json",
        request_shape="commissioning-report-generate",
        request_fields=["project_id", "project_revision", "source_session_id"],
        stateful=true,
      )
    CommissioningReportExport =>
      endpoint_contract(
        "commissioning-report-export",
        "GET",
        "/api/commissioning/reports/export",
        [
          "isoproject.workbench.commissioning-report-export.v2", "isoproject.workbench.commissioning-report-export-error.v1",
        ],
        [200, 400, 404, 409],
        request_shape="commissioning-report-export-query",
        request_fields=["project_revision", "sequence", "source_session_id"],
      )
    CommissioningArtifactBundles =>
      endpoint_contract(
        "commissioning-artifacts",
        "GET",
        "/api/commissioning/artifacts",
        ["isoproject.workbench.offline-artifacts.v2"],
        [200],
      )
    CommissioningArtifactBundleGenerate =>
      endpoint_contract(
        "commissioning-artifact-generate",
        "POST",
        "/api/commissioning/artifacts",
        ["isoproject.workbench.offline-artifact-action.v2"],
        [200, 201, 400, 404, 409, 413, 422],
        request_media_type="application/json",
        request_shape="offline-artifact-generate",
        request_fields=[
          "project_id", "project_revision", "report_sequence", "source_session_id",
          "report_digest",
        ],
        stateful=true,
      )
    CommissioningArtifactBundleExport =>
      endpoint_contract(
        "commissioning-artifact-export",
        "GET",
        "/api/commissioning/artifacts/export",
        [
          "isoproject.workbench.offline-artifact-bundle.v2", "isoproject.workbench.offline-artifact-export-error.v1",
        ],
        [200, 400, 404, 409],
        request_shape="offline-artifact-export-query",
        request_fields=[
          "project_revision", "report_sequence", "source_session_id", "bundle_integrity_digest",
        ],
      )
    CommissioningArtifactBundleVerify =>
      endpoint_contract(
        "commissioning-artifact-verify",
        "POST",
        "/api/commissioning/artifacts/verify",
        ["isoproject.workbench.offline-artifact-verify.v1"],
        [200, 400, 409, 413, 422],
        request_media_type="application/json",
        request_shape="offline-artifact-bundle-json",
      )
    ProfinetScan =>
      live_action_contract("profinet-scan", "/api/provider/profinet/scan")
    MoonEcatScan =>
      live_action_contract("moonecat-scan", "/api/provider/moonecat/scan")
    LiveCommissioning =>
      live_action_contract("live-commissioning", "/api/commissioning/live")
    DiagnosticsCapture =>
      live_action_contract("diagnostics-capture", "/api/diagnostics/capture")
    ProjectLibraries =>
      endpoint_contract(
        "project-libraries",
        "GET",
        "/api/project/libraries",
        ["isoproject.workbench.library-registry.v3"],
        [200],
      )
    ProjectRunPlans =>
      endpoint_contract(
        "project-run-plans",
        "GET",
        "/api/project/run-plans",
        ["isoproject.workbench.run-plans.v1"],
        [200],
      )
    ProjectValidation =>
      endpoint_contract(
        "project-validation",
        "GET",
        "/api/project/validation",
        ["isoproject.workbench.project-validation.v1"],
        [200],
      )
    ProjectCapabilities =>
      endpoint_contract(
        "project-capabilities",
        "GET",
        "/api/project/capabilities",
        ["isoproject.workbench.capability-matrix.v1"],
        [200],
      )
    ProjectContractRequirements =>
      endpoint_contract(
        "project-contract-requirements",
        "GET",
        "/api/project/contract-requirements",
        ["isoproject.workbench.contract-requirements.v1"],
        [200],
      )
    ProjectProtocolSessions =>
      endpoint_contract(
        "project-protocol-sessions",
        "GET",
        "/api/project/protocol-sessions",
        ["isoproject.workbench.protocol-sessions.v1"],
        [200],
      )
    WorkbenchLiveRoute =>
      endpoint_contract(
        "workbench-live-route",
        "POST",
        "/api/workbench/live-route",
        ["isoproject.workbench-backend.live-route.v1"],
        [403],
      )
  }
}

///|
fn live_action_contract(
  id : String,
  path : String,
) -> WorkbenchApiEndpointContract {
  endpoint_contract(
    id,
    "POST",
    path,
    ["isoproject.workbench.live-action.v1"],
    [202, 400, 403, 422],
    request_media_type="application/json",
    request_shape="live-action",
    request_fields=[
      "adapter", "interface_name", "confirm_interface_name", "allow_live", "artifact_dir",
    ],
    stateful=true,
    route_may_open_nic_when_executed=true,
  )
}

///|
pub fn workbench_api_endpoints() -> Array[WorkbenchApiEndpoint] {
  [
    WorkbenchPlan,
    WorkbenchContract,
    Interfaces,
    InterfacesRefresh,
    ProjectDocument,
    ProjectPreview,
    ProjectArtifactImport,
    ProjectActivate,
    ProjectTree,
    Tasks,
    RuntimeResources,
    RuntimeSnapshot,
    RuntimeDiagnostics,
    RuntimeEvidence,
    RuntimeContracts,
    RuntimeProtocols,
    RuntimeRunner,
    RuntimeRunnerStart,
    RuntimeRunnerStop,
    RuntimeRunnerStream,
    RuntimeObservations,
    RuntimeContractObservations,
    CommissioningReports,
    CommissioningReportGenerate,
    CommissioningReportExport,
    CommissioningArtifactBundles,
    CommissioningArtifactBundleGenerate,
    CommissioningArtifactBundleExport,
    CommissioningArtifactBundleVerify,
    ProfinetScan,
    MoonEcatScan,
    LiveCommissioning,
    DiagnosticsCapture,
    ProjectLibraries,
    ProjectRunPlans,
    ProjectValidation,
    ProjectCapabilities,
    ProjectContractRequirements,
    ProjectProtocolSessions,
    WorkbenchLiveRoute,
  ]
}

///|
pub fn workbench_api_contract_manifest() -> WorkbenchApiContractManifest {
  let endpoints = workbench_api_endpoints().map(endpoint => endpoint.contract())
  {
    schema: "isoproject.workbench.api-contract.v1",
    endpoint_count: endpoints.length(),
    endpoints,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
pub fn workbench_api_contract_manifest_json() -> String {
  workbench_api_contract_manifest().to_json_text()
}

///|
pub fn workbench_api_endpoint_by_id(id : String) -> WorkbenchApiEndpoint? {
  for endpoint in workbench_api_endpoints() {
    if endpoint.contract().id == id {
      return Some(endpoint)
    }
  }
  None
}

///|
pub fn workbench_api_endpoint_for_request(
  http_method : String,
  request_path : String,
) -> WorkbenchApiEndpoint? {
  let parts = request_path.split("?").to_array()
  let path = if parts.is_empty() { request_path } else { parts[0].to_owned() }
  for endpoint in workbench_api_endpoints() {
    let contract = endpoint.contract()
    if contract.http_method == http_method && contract.path == path {
      return Some(endpoint)
    }
  }
  None
}
