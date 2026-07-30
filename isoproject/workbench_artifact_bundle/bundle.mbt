///|
struct StoredWorkbenchOfflineArtifactBundle {
  bundle : WorkbenchOfflineArtifactBundle
  export_text : String
  resource : WorkbenchOfflineArtifactBundleResource
}

///|
pub struct WorkbenchOfflineArtifactBundleStore {
  priv project_id : String
  priv project_revision : Int
  priv mut current : StoredWorkbenchOfflineArtifactBundle?
  priv mut next_bundle_sequence : Int
}

///|
pub fn WorkbenchOfflineArtifactBundleStore::new(
  project_id~ : String,
  project_revision~ : Int,
) -> WorkbenchOfflineArtifactBundleStore {
  { project_id, project_revision, current: None, next_bundle_sequence: 1 }
}

///|
pub fn WorkbenchOfflineArtifactBundleStore::resource(
  self : WorkbenchOfflineArtifactBundleStore,
) -> WorkbenchOfflineArtifactBundleResource {
  match self.current {
    Some(stored) => stored.resource
    None => empty_bundle_resource(self.project_id, self.project_revision)
  }
}

///|
pub fn WorkbenchOfflineArtifactBundleStore::generate(
  self : WorkbenchOfflineArtifactBundleStore,
  request : @shared.WorkbenchOfflineArtifactBundleGenerateRequest,
  document : @document.WorkbenchProjectDocumentResource,
  project : @project.IsoProject,
  report_export : @report.WorkbenchCommissioningReportExport,
  report_export_text : String,
) -> WorkbenchOfflineArtifactBundleActionResponse {
  let request_issues = @shared.workbench_offline_artifact_bundle_generate_request_issues(
    request,
  )
  if !request_issues.is_empty() {
    return bundle_action(
      self, "validation-error", 422, false, false, request_issues,
    )
  }
  let context_issues = generation_context_issues(
    self, request, document, project, report_export, report_export_text,
  )
  if !context_issues.is_empty() {
    return bundle_action(
      self, "stale-context", 409, false, false, context_issues,
    )
  }
  let report = report_export.report
  let plan = @plan.iso_project_run_test_plan(project, seed=report.plan_seed)
  if !plan.passes_offline_boundary() ||
    plan.plan_id != report.plan_id ||
    plan.digest.state_digest.to_string() != report.plan_digest_state ||
    plan.digest.event_count != report.plan_digest_events {
    return bundle_action(self, "not-ready", 422, false, false, [
      "deterministic run plan does not match the retained commissioning report",
    ])
  }
  match self.current {
    Some(stored) =>
      if stored.resource.report_sequence == request.report_sequence &&
        stored.resource.report_digest == request.report_digest &&
        stored.resource.source_session_id == request.source_session_id &&
        stored.resource.project_revision == request.project_revision {
        return bundle_action(self, "idempotent", 200, false, true, [])
      }
    None => ()
  }
  let payload = {
    project_document_text: document.document_text,
    run_test_plan_text: plan.to_text(),
    commissioning_report_export_text: report_export_text,
  }
  let members = bundle_members(payload)
  let payload_byte_count = members.fold(init=0, (sum, item) => {
    sum + item.byte_count
  })
  if payload_byte_count >
    workbench_offline_artifact_bundle_payload_byte_capacity() {
    return bundle_action(self, "too-large", 413, false, false, [
      "offline artifact bundle payload exceeds capacity",
    ])
  }
  let manifest = {
    schema: "isoproject.workbench.offline-artifact-manifest.v1",
    project_id: request.project_id,
    project_revision: request.project_revision,
    project_document_digest: document.document_digest,
    plan_id: plan.plan_id,
    plan_seed: plan.seed,
    report_sequence: request.report_sequence,
    report_digest: request.report_digest,
    source_session_id: request.source_session_id,
    bundle_sequence: self.next_bundle_sequence,
    member_count: members.length(),
    payload_byte_count,
    bundle_integrity_digest: "",
    members,
    commissioning_complete: false,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
  let unsigned = make_bundle(manifest, payload)
  let bundle_digest = run_artifact_bundle_content_digest(
    unsigned.to_json_text(),
  ).to_hex()
  let bundle = make_bundle(
    { ..manifest, bundle_integrity_digest: bundle_digest },
    payload,
  )
  let export_text = bundle.to_json_text()
  if @utf8.encode(export_text).length() >
    workbench_offline_artifact_bundle_wire_byte_capacity() {
    return bundle_action(self, "too-large", 413, false, false, [
      "offline artifact bundle export exceeds wire capacity",
    ])
  }
  let resource = bundle_resource(bundle, @utf8.encode(export_text).length())
  self.current = Some({ bundle, export_text, resource })
  self.next_bundle_sequence += 1
  bundle_action(self, "created", 201, true, false, [])
}

///|
pub fn WorkbenchOfflineArtifactBundleStore::lookup_export(
  self : WorkbenchOfflineArtifactBundleStore,
  project_revision : Int,
  report_sequence : Int,
  source_session_id : String,
  bundle_integrity_digest : String,
) -> WorkbenchOfflineArtifactBundleExportLookup {
  if project_revision != self.project_revision {
    return StaleContext
  }
  guard self.current is Some(stored) else { return NotFound }
  let resource = stored.resource
  if resource.project_revision != project_revision ||
    resource.report_sequence != report_sequence ||
    resource.source_session_id != source_session_id ||
    resource.bundle_integrity_digest != bundle_integrity_digest {
    return StaleContext
  }
  Found(clone_bundle(stored.bundle), stored.export_text)
}

///|
pub fn WorkbenchOfflineArtifactBundleStore::verify(
  self : WorkbenchOfflineArtifactBundleStore,
  text : String,
  document : @document.WorkbenchProjectDocumentResource,
  project : @project.IsoProject,
) -> WorkbenchOfflineArtifactBundleVerifyResponse {
  let wire_bytes = @utf8.encode(text).length()
  if wire_bytes > workbench_offline_artifact_bundle_wire_byte_capacity() {
    return verify_response("too-large", 413, false, [
      "offline artifact bundle exceeds wire capacity",
    ])
  }
  guard workbench_offline_artifact_bundle_from_json(text) is Some(bundle) else {
    return verify_response("invalid-json", 400, false, [
      "request body is not valid WorkbenchOfflineArtifactBundle JSON",
    ])
  }
  if bundle.schema != "isoproject.workbench.offline-artifact-bundle.v2" ||
    bundle.manifest.schema !=
    "isoproject.workbench.offline-artifact-manifest.v1" {
    return verify_response_for_bundle(
      bundle,
      "unsupported-schema",
      422,
      false,
      ["offline artifact bundle schema is not supported"],
    )
  }
  let integrity_issues = bundle_integrity_issues(bundle)
  if !integrity_issues.is_empty() {
    return verify_response_for_bundle(
      bundle, "tampered", 422, false, integrity_issues,
    )
  }
  guard @report.workbench_commissioning_report_export_from_json(
      bundle.payload.commissioning_report_export_text,
    )
    is Some(report_export) else {
    return verify_response_for_bundle(bundle, "tampered", 422, false, [
      "embedded commissioning report export is invalid JSON",
    ])
  }
  if !report_export.passes_no_live_boundary() {
    return verify_response_for_bundle(bundle, "tampered", 422, false, [
      "embedded commissioning report crosses the offline boundary",
    ])
  }
  if report_export.to_json_text() !=
    bundle.payload.commissioning_report_export_text {
    return verify_response_for_bundle(bundle, "tampered", 422, false, [
      "embedded commissioning report export is not canonical",
    ])
  }
  let context_issues = verify_context_issues(
    self, bundle, document, project, report_export,
  )
  if !context_issues.is_empty() {
    return verify_response_for_bundle(
      bundle, "stale-context", 409, false, context_issues,
    )
  }
  verify_response_for_bundle(bundle, "verified", 200, true, [])
}

///|
/// Validate an exported bundle without consulting process-local workbench
/// state. A ready outcome carries only the embedded canonical project text for
/// the backend to pass to the existing project-document preview owner.
pub fn workbench_offline_artifact_bundle_inspect_for_import(
  text : String,
) -> WorkbenchOfflineArtifactBundleImportInspectionOutcome {
  let wire_bytes = @utf8.encode(text).length()
  if wire_bytes > workbench_offline_artifact_bundle_wire_byte_capacity() {
    return ImportRejected(
      import_inspection("too-large", 413, false, [
        "offline artifact bundle exceeds wire capacity",
      ]),
    )
  }
  guard workbench_offline_artifact_bundle_from_json(text) is Some(bundle) else {
    return ImportRejected(
      import_inspection("invalid-json", 400, false, [
        "request body is not valid WorkbenchOfflineArtifactBundle JSON",
      ]),
    )
  }
  if bundle.schema != "isoproject.workbench.offline-artifact-bundle.v2" ||
    bundle.manifest.schema !=
    "isoproject.workbench.offline-artifact-manifest.v1" {
    return ImportRejected(
      import_inspection_for_bundle(bundle, "unsupported-schema", 422, false, [
        "offline artifact bundle schema is not supported",
      ]),
    )
  }
  let integrity_issues = bundle_integrity_issues(bundle)
  if !integrity_issues.is_empty() {
    return ImportRejected(
      import_inspection_for_bundle(
        bundle, "tampered", 422, false, integrity_issues,
      ),
    )
  }
  guard @report.workbench_commissioning_report_export_from_json(
      bundle.payload.commissioning_report_export_text,
    )
    is Some(report_export) else {
    return ImportRejected(
      import_inspection_for_bundle(bundle, "tampered", 422, false, [
        "embedded commissioning report export is invalid JSON",
      ]),
    )
  }
  if !report_export.passes_no_live_boundary() ||
    report_export.to_json_text() !=
    bundle.payload.commissioning_report_export_text {
    return ImportRejected(
      import_inspection_for_bundle(bundle, "tampered", 422, false, [
        "embedded commissioning report is not canonical offline evidence",
      ]),
    )
  }
  let embedded_project = @ingest.parse_iso_project_text(
    bundle.payload.project_document_text,
  ) catch {
    _ =>
      return ImportRejected(
        import_inspection_for_bundle(bundle, "tampered", 422, false, [
          "embedded project document cannot be parsed",
        ]),
      )
  }
  let detached_document_store = @document.WorkbenchProjectDocumentStore::new(
    embedded_project,
  )
  let detached_preview = detached_document_store.preview(
    bundle.payload.project_document_text,
  )
  let content_issues = detached_content_issues(
    bundle, embedded_project, detached_preview, report_export,
  )
  if !content_issues.is_empty() {
    return ImportRejected(
      import_inspection_for_bundle(
        bundle, "tampered", 422, false, content_issues,
      ),
    )
  }
  ImportReady(
    {
      ..import_inspection_for_bundle(bundle, "inspection-ready", 200, true, []),
      source_workbench_composition_generation: report_export.report.workbench_composition_generation,
      source_manifest_bundle_catalog_digest: report_export.report.manifest_bundle_catalog_digest,
      source_manifest_bundle_resolution_digest: report_export.report.manifest_bundle_resolution_digest,
    },
    bundle.payload.project_document_text,
  )
}

///|
pub fn WorkbenchOfflineArtifactBundleImportInspection::to_import_response(
  self : WorkbenchOfflineArtifactBundleImportInspection,
  active_document : @document.WorkbenchProjectDocumentResource,
  preview? : @document.WorkbenchProjectDocumentPreviewResponse? = None,
) -> WorkbenchOfflineArtifactBundleImportResponse {
  let source_context_current = self.integrity_verified &&
    self.project_id == active_document.summary.project_id &&
    self.project_revision == active_document.project_revision &&
    self.project_document_digest == active_document.document_digest &&
    self.source_workbench_composition_generation ==
    active_document.workbench_composition_generation &&
    self.source_manifest_bundle_catalog_digest ==
    active_document.manifest_bundle_catalog_digest &&
    self.source_manifest_bundle_resolution_digest ==
    active_document.manifest_bundle_resolution_digest
  let (status, http_status, issues) = match preview {
    Some(value) =>
      if value.activation_ready &&
        value.workbench_composition_generation ==
        self.source_workbench_composition_generation &&
        value.manifest_bundle_catalog_digest ==
        self.source_manifest_bundle_catalog_digest &&
        value.manifest_bundle_resolution_digest ==
        self.source_manifest_bundle_resolution_digest {
        ("import-preview-ready", 200, [])
      } else if value.activation_ready {
        (
          "composition-mismatch",
          409,
          [
            "current workbench composition does not match the archived manifest bundle resolution",
          ],
        )
      } else {
        let issues = value.issues.map(issue => {
          issue.code + " / " + issue.target + ": " + issue.message
        })
        ("project-preview-rejected", value.http_status, issues)
      }
    None => (self.status, self.http_status, self.issues.copy())
  }
  {
    schema: "isoproject.workbench.offline-artifact-import.v2",
    status,
    http_status,
    detached_integrity_verified: self.integrity_verified,
    source_context_current: if preview is Some(_) {
      source_context_current
    } else {
      false
    },
    issues,
    source_project_id: self.project_id,
    source_project_revision: self.project_revision,
    source_project_document_digest: self.project_document_digest,
    source_plan_id: self.plan_id,
    source_plan_seed: self.plan_seed,
    source_report_sequence: self.report_sequence,
    source_report_digest: self.report_digest,
    source_session_id: self.source_session_id,
    source_workbench_composition_generation: self.source_workbench_composition_generation,
    source_manifest_bundle_catalog_digest: self.source_manifest_bundle_catalog_digest,
    source_manifest_bundle_resolution_digest: self.source_manifest_bundle_resolution_digest,
    source_bundle_sequence: self.bundle_sequence,
    source_bundle_integrity_digest: self.bundle_integrity_digest,
    active_project_id: active_document.summary.project_id,
    active_project_revision: active_document.project_revision,
    preview,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
}

///|
pub fn workbench_offline_artifact_bundle_import_too_large_response(
  active_document : @document.WorkbenchProjectDocumentResource,
) -> WorkbenchOfflineArtifactBundleImportResponse {
  import_inspection("too-large", 413, false, [
    "offline artifact bundle exceeds wire capacity",
  ]).to_import_response(active_document)
}

///|
pub fn workbench_offline_artifact_bundle_from_json(
  text : String,
) -> WorkbenchOfflineArtifactBundle? {
  Some(@json.from_json(@json.parse(text[:]))) catch {
    _ => None
  }
}

///|
pub fn workbench_offline_artifact_bundle_invalid_generate_json_response(
  store : WorkbenchOfflineArtifactBundleStore,
) -> WorkbenchOfflineArtifactBundleActionResponse {
  bundle_action(store, "invalid-json", 400, false, false, [
    "request body is not valid WorkbenchOfflineArtifactBundleGenerateRequest JSON",
  ])
}

///|
pub fn workbench_offline_artifact_bundle_generate_error_response(
  store : WorkbenchOfflineArtifactBundleStore,
  status : String,
  http_status : Int,
  issues : Array[String],
) -> WorkbenchOfflineArtifactBundleActionResponse {
  bundle_action(store, status, http_status, false, false, issues)
}

///|
pub fn workbench_offline_artifact_bundle_verify_too_large_response() -> WorkbenchOfflineArtifactBundleVerifyResponse {
  verify_response("too-large", 413, false, [
    "offline artifact bundle exceeds wire capacity",
  ])
}

///|
pub fn workbench_offline_artifact_bundle_export_error(
  status : String,
  http_status : Int,
  issues : Array[String],
) -> WorkbenchOfflineArtifactBundleExportError {
  {
    schema: "isoproject.workbench.offline-artifact-export-error.v1",
    status,
    http_status,
    issues,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
fn generation_context_issues(
  store : WorkbenchOfflineArtifactBundleStore,
  request : @shared.WorkbenchOfflineArtifactBundleGenerateRequest,
  document : @document.WorkbenchProjectDocumentResource,
  project : @project.IsoProject,
  report_export : @report.WorkbenchCommissioningReportExport,
  report_export_text : String,
) -> Array[String] {
  let issues : Array[String] = []
  let report = report_export.report
  if request.project_id != store.project_id ||
    request.project_id != project.id ||
    request.project_id != document.summary.project_id ||
    request.project_id != report.project_id {
    issues.push("project_id does not match the active bundle context")
  }
  if request.project_revision != store.project_revision ||
    request.project_revision != document.project_revision ||
    request.project_revision != report.project_revision {
    issues.push("project_revision does not match the active bundle context")
  }
  if request.report_sequence != report.report_sequence {
    issues.push("report_sequence does not match the retained report")
  }
  if request.report_digest != report.report_digest {
    issues.push("report_digest does not match the retained report")
  }
  if request.source_session_id != report.runner_session_id {
    issues.push("source_session_id does not match the retained report")
  }
  if !document.passes_no_live_boundary() ||
    !report_export.passes_no_live_boundary() {
    issues.push("bundle source crossed the offline boundary")
  }
  if report.workbench_composition_generation !=
    document.workbench_composition_generation ||
    report.manifest_bundle_catalog_digest !=
    document.manifest_bundle_catalog_digest ||
    report.manifest_bundle_resolution_digest !=
    document.manifest_bundle_resolution_digest {
    issues.push("report composition does not match the active project document")
  }
  if report_export_text != report_export.to_json_text() {
    issues.push("retained report export text does not match its typed payload")
  }
  issues
}

///|
fn bundle_members(
  payload : WorkbenchOfflineArtifactBundlePayload,
) -> Array[WorkbenchOfflineArtifactMember] {
  [
    artifact_member(
      "project/project.json",
      "isoproject.project.v1",
      "application/json; charset=utf-8",
      payload.project_document_text,
    ),
    artifact_member(
      "plan/run-test-plan.txt",
      "isoproject.run-test-plan.v1",
      "text/plain; charset=utf-8",
      payload.run_test_plan_text,
    ),
    artifact_member(
      "reports/commissioning-report.json",
      "isoproject.workbench.commissioning-report-export.v2",
      "application/json; charset=utf-8",
      payload.commissioning_report_export_text,
    ),
  ]
}

///|
fn artifact_member(
  path : String,
  schema : String,
  media_type : String,
  text : String,
) -> WorkbenchOfflineArtifactMember {
  {
    path,
    schema,
    media_type,
    byte_count: @utf8.encode(text).length(),
    integrity_digest: run_artifact_member_content_digest(text).to_hex(),
    offline_only: true,
  }
}

///|
fn make_bundle(
  manifest : WorkbenchOfflineArtifactBundleManifest,
  payload : WorkbenchOfflineArtifactBundlePayload,
) -> WorkbenchOfflineArtifactBundle {
  {
    schema: "isoproject.workbench.offline-artifact-bundle.v2",
    manifest,
    payload,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
fn bundle_integrity_issues(
  bundle : WorkbenchOfflineArtifactBundle,
) -> Array[String] {
  let issues : Array[String] = []
  if !bundle.passes_no_live_boundary() {
    issues.push("offline artifact bundle boundary or manifest is invalid")
  }
  let expected_members = bundle_members(bundle.payload)
  if bundle.manifest.members != expected_members {
    issues.push("offline artifact member manifest does not match payload")
  }
  let expected_payload_bytes = expected_members.fold(init=0, (sum, item) => {
    sum + item.byte_count
  })
  if bundle.manifest.payload_byte_count != expected_payload_bytes {
    issues.push("offline artifact payload byte count does not match members")
  }
  let unsigned = make_bundle(
    { ..bundle.manifest, bundle_integrity_digest: "" },
    bundle.payload,
  )
  if bundle.manifest.bundle_integrity_digest !=
    run_artifact_bundle_content_digest(unsigned.to_json_text()).to_hex() {
    issues.push("offline artifact bundle integrity digest mismatch")
  }
  issues
}

///|
fn detached_content_issues(
  bundle : WorkbenchOfflineArtifactBundle,
  project : @project.IsoProject,
  preview : @document.WorkbenchProjectDocumentPreviewResponse,
  report_export : @report.WorkbenchCommissioningReportExport,
) -> Array[String] {
  let issues : Array[String] = []
  let manifest = bundle.manifest
  let report = report_export.report
  if !preview.passes_no_live_boundary() ||
    !preview.activation_ready ||
    preview.source_format != "json" {
    issues.push(
      "embedded project document does not produce a ready JSON preview",
    )
  }
  if preview.document_text != bundle.payload.project_document_text ||
    preview.document_digest != manifest.project_document_digest {
    issues.push("embedded project document is not canonical or digest-bound")
  }
  if manifest.project_id != project.id ||
    manifest.project_id != report.project_id ||
    !(preview.summary is Some(summary) &&
    summary.project_id == manifest.project_id) {
    issues.push("bundle project identity does not match embedded content")
  }
  if manifest.project_revision != report.project_revision {
    issues.push("bundle project revision does not match embedded report")
  }
  if manifest.report_sequence != report.report_sequence ||
    manifest.report_digest != report.report_digest ||
    manifest.source_session_id != report.runner_session_id {
    issues.push("bundle report identity does not match embedded report")
  }
  let plan = @plan.iso_project_run_test_plan(project, seed=manifest.plan_seed)
  if manifest.plan_id != report.plan_id ||
    manifest.plan_seed != report.plan_seed ||
    report.plan_digest_state != plan.digest.state_digest.to_string() ||
    report.plan_digest_events != plan.digest.event_count ||
    manifest.plan_id != plan.plan_id ||
    bundle.payload.run_test_plan_text != plan.to_text() {
    issues.push("bundle run plan does not match embedded project and report")
  }
  issues
}

///|
fn verify_context_issues(
  store : WorkbenchOfflineArtifactBundleStore,
  bundle : WorkbenchOfflineArtifactBundle,
  document : @document.WorkbenchProjectDocumentResource,
  project : @project.IsoProject,
  report_export : @report.WorkbenchCommissioningReportExport,
) -> Array[String] {
  let issues : Array[String] = []
  let manifest = bundle.manifest
  let report = report_export.report
  if manifest.project_id != store.project_id ||
    manifest.project_id != project.id ||
    manifest.project_id != document.summary.project_id ||
    manifest.project_id != report.project_id {
    issues.push("bundle project_id does not match the active project")
  }
  if manifest.project_revision != store.project_revision ||
    manifest.project_revision != document.project_revision ||
    manifest.project_revision != report.project_revision {
    issues.push("bundle project_revision does not match the active project")
  }
  if manifest.project_document_digest != document.document_digest ||
    bundle.payload.project_document_text != document.document_text {
    issues.push("bundle project document does not match the active document")
  }
  if report.workbench_composition_generation !=
    document.workbench_composition_generation ||
    report.manifest_bundle_catalog_digest !=
    document.manifest_bundle_catalog_digest ||
    report.manifest_bundle_resolution_digest !=
    document.manifest_bundle_resolution_digest {
    issues.push("bundle report composition does not match the active document")
  }
  if manifest.report_sequence != report.report_sequence ||
    manifest.report_digest != report.report_digest ||
    manifest.source_session_id != report.runner_session_id {
    issues.push("bundle report identity does not match embedded report")
  }
  let plan = @plan.iso_project_run_test_plan(project, seed=manifest.plan_seed)
  if manifest.plan_id != report.plan_id ||
    manifest.plan_seed != report.plan_seed ||
    report.plan_digest_state != plan.digest.state_digest.to_string() ||
    report.plan_digest_events != plan.digest.event_count ||
    manifest.plan_id != plan.plan_id ||
    bundle.payload.run_test_plan_text != plan.to_text() {
    issues.push("bundle run plan does not match the active project")
  }
  issues
}

///|
fn bundle_action(
  store : WorkbenchOfflineArtifactBundleStore,
  status : String,
  http_status : Int,
  created : Bool,
  idempotent : Bool,
  issues : Array[String],
) -> WorkbenchOfflineArtifactBundleActionResponse {
  {
    schema: "isoproject.workbench.offline-artifact-action.v2",
    status,
    http_status,
    created,
    idempotent,
    issues,
    resource: store.resource(),
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
fn empty_bundle_resource(
  project_id : String,
  project_revision : Int,
) -> WorkbenchOfflineArtifactBundleResource {
  {
    schema: "isoproject.workbench.offline-artifacts.v2",
    status: "empty",
    project_id,
    project_revision,
    project_document_digest: "",
    plan_id: "",
    plan_seed: 0,
    report_sequence: 0,
    report_digest: "",
    source_session_id: "",
    bundle_sequence: 0,
    bundle_integrity_digest: "",
    member_count: 0,
    payload_byte_count: 0,
    export_byte_count: 0,
    integrity_verified: false,
    commissioning_complete: false,
    runtime_observation_verified: false,
    trace_source_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
fn bundle_resource(
  bundle : WorkbenchOfflineArtifactBundle,
  export_byte_count : Int,
) -> WorkbenchOfflineArtifactBundleResource {
  let manifest = bundle.manifest
  {
    schema: "isoproject.workbench.offline-artifacts.v2",
    status: "available",
    project_id: manifest.project_id,
    project_revision: manifest.project_revision,
    project_document_digest: manifest.project_document_digest,
    plan_id: manifest.plan_id,
    plan_seed: manifest.plan_seed,
    report_sequence: manifest.report_sequence,
    report_digest: manifest.report_digest,
    source_session_id: manifest.source_session_id,
    bundle_sequence: manifest.bundle_sequence,
    bundle_integrity_digest: manifest.bundle_integrity_digest,
    member_count: manifest.member_count,
    payload_byte_count: manifest.payload_byte_count,
    export_byte_count,
    integrity_verified: true,
    commissioning_complete: false,
    runtime_observation_verified: false,
    trace_source_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
}

///|
fn verify_response(
  status : String,
  http_status : Int,
  integrity_verified : Bool,
  issues : Array[String],
) -> WorkbenchOfflineArtifactBundleVerifyResponse {
  {
    schema: "isoproject.workbench.offline-artifact-verify.v1",
    status,
    http_status,
    integrity_verified,
    issues,
    project_id: "",
    project_revision: 0,
    report_sequence: 0,
    report_digest: "",
    source_session_id: "",
    bundle_sequence: 0,
    bundle_integrity_digest: "",
    member_count: 0,
    payload_byte_count: 0,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
}

///|
fn verify_response_for_bundle(
  bundle : WorkbenchOfflineArtifactBundle,
  status : String,
  http_status : Int,
  integrity_verified : Bool,
  issues : Array[String],
) -> WorkbenchOfflineArtifactBundleVerifyResponse {
  {
    ..verify_response(status, http_status, integrity_verified, issues),
    project_id: bundle.manifest.project_id,
    project_revision: bundle.manifest.project_revision,
    report_sequence: bundle.manifest.report_sequence,
    report_digest: bundle.manifest.report_digest,
    source_session_id: bundle.manifest.source_session_id,
    bundle_sequence: bundle.manifest.bundle_sequence,
    bundle_integrity_digest: bundle.manifest.bundle_integrity_digest,
    member_count: bundle.manifest.member_count,
    payload_byte_count: bundle.manifest.payload_byte_count,
  }
}

///|
fn import_inspection(
  status : String,
  http_status : Int,
  integrity_verified : Bool,
  issues : Array[String],
) -> WorkbenchOfflineArtifactBundleImportInspection {
  {
    schema: "isoproject.workbench.offline-artifact-import-inspection.v1",
    status,
    http_status,
    integrity_verified,
    issues,
    project_id: "",
    project_revision: 0,
    project_document_digest: "",
    plan_id: "",
    plan_seed: 0,
    report_sequence: 0,
    report_digest: "",
    source_session_id: "",
    source_workbench_composition_generation: 0,
    source_manifest_bundle_catalog_digest: "",
    source_manifest_bundle_resolution_digest: "",
    bundle_sequence: 0,
    bundle_integrity_digest: "",
    member_count: 0,
    payload_byte_count: 0,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
}

///|
fn import_inspection_for_bundle(
  bundle : WorkbenchOfflineArtifactBundle,
  status : String,
  http_status : Int,
  integrity_verified : Bool,
  issues : Array[String],
) -> WorkbenchOfflineArtifactBundleImportInspection {
  {
    ..import_inspection(status, http_status, integrity_verified, issues),
    project_id: bundle.manifest.project_id,
    project_revision: bundle.manifest.project_revision,
    project_document_digest: bundle.manifest.project_document_digest,
    plan_id: bundle.manifest.plan_id,
    plan_seed: bundle.manifest.plan_seed,
    report_sequence: bundle.manifest.report_sequence,
    report_digest: bundle.manifest.report_digest,
    source_session_id: bundle.manifest.source_session_id,
    bundle_sequence: bundle.manifest.bundle_sequence,
    bundle_integrity_digest: bundle.manifest.bundle_integrity_digest,
    member_count: bundle.manifest.member_count,
    payload_byte_count: bundle.manifest.payload_byte_count,
  }
}

///|
fn clone_bundle(
  bundle : WorkbenchOfflineArtifactBundle,
) -> WorkbenchOfflineArtifactBundle {
  {
    ..bundle,
    manifest: { ..bundle.manifest, members: bundle.manifest.members.copy() },
  }
}

///|
priv enum RunArtifactBundleContentDomain {
  RunArtifactBundleContentDomain
}

///|
priv enum RunArtifactMemberContentDomain {
  RunArtifactMemberContentDomain
}

///|
impl @isocontent.ContentDomain for RunArtifactBundleContentDomain with fn separator(
  _self,
) {
  "isochronon.run-artifact-bundle"
}

///|
impl @isocontent.ContentDomain for RunArtifactMemberContentDomain with fn separator(
  _self,
) {
  "isochronon.run-artifact-member"
}

///|
fn run_artifact_bundle_content_digest(
  text : String,
) -> @isocontent.ContentDigest[RunArtifactBundleContentDomain] {
  (try! @isocontent.CanonicalBytes::new(
    RunArtifactBundleContentDomain,
    schema_version=1,
    @utf8.encode(text),
  )).digest()
}

///|
fn run_artifact_member_content_digest(
  text : String,
) -> @isocontent.ContentDigest[RunArtifactMemberContentDomain] {
  (try! @isocontent.CanonicalBytes::new(
    RunArtifactMemberContentDomain,
    schema_version=1,
    @utf8.encode(text),
  )).digest()
}
