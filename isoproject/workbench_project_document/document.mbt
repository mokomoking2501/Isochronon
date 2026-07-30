///|
/// Bounded project document preview/current store and canonical JSON owner.

///|
const PROJECT_DOCUMENT_BYTE_CAPACITY : Int = 65_536

///|
const PROJECT_DOCUMENT_ISSUE_CAPACITY : Int = 64

///|
priv struct WorkbenchProjectPreviewCandidate {
  sequence : Int
  base_project_revision : Int
  digest : String
  workbench_composition_generation : Int
  manifest_bundle_catalog_digest : String
  manifest_bundle_resolution_digest : String
  activation_ready : Bool
  project : @project.IsoProject
}

///|
pub struct WorkbenchProjectDocumentStore {
  priv mut current_project : @project.IsoProject
  priv mut current : WorkbenchProjectDocumentResource
  priv manifest_bundle_catalog : @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog
  priv mut preview_sequence : Int
  priv mut preview : WorkbenchProjectPreviewCandidate?
}

///|
pub fn workbench_project_document_byte_capacity() -> Int {
  PROJECT_DOCUMENT_BYTE_CAPACITY
}

///|
pub fn workbench_project_document_issue_capacity() -> Int {
  PROJECT_DOCUMENT_ISSUE_CAPACITY
}

///|
pub fn WorkbenchProjectDocumentStore::new(
  project : @project.IsoProject,
  manifest_bundle_catalog? : @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog = @protocol_monitor.default_workbench_protocol_adapter_manifest_bundle_catalog(),
) -> WorkbenchProjectDocumentStore {
  let project = copy_project(project)
  let manifest_bundle_catalog = copy_manifest_bundle_catalog(
    manifest_bundle_catalog,
  )
  {
    current_project: project,
    current: active_resource(project, 1, manifest_bundle_catalog),
    manifest_bundle_catalog,
    preview_sequence: 0,
    preview: None,
  }
}

///|
pub fn WorkbenchProjectDocumentStore::current(
  self : WorkbenchProjectDocumentStore,
) -> WorkbenchProjectDocumentResource {
  self.current
}

///|
pub fn WorkbenchProjectDocumentStore::project(
  self : WorkbenchProjectDocumentStore,
) -> @project.IsoProject {
  copy_project(self.current_project)
}

///|
pub fn WorkbenchProjectDocumentStore::preview(
  self : WorkbenchProjectDocumentStore,
  text : String,
) -> WorkbenchProjectDocumentPreviewResponse {
  self.preview_sequence += 1
  self.preview = None
  let sequence = self.preview_sequence
  let input_byte_count = @utf8.encode(text).length()
  if input_byte_count > PROJECT_DOCUMENT_BYTE_CAPACITY {
    return preview_error_response(
      self,
      "too-large",
      413,
      sequence,
      self.current.project_revision,
      "unknown",
      input_byte_count,
      "document-too-large",
      "project document exceeds the 65536 byte preview limit",
    )
  }
  let source_format = if text[:].trim().has_prefix("{") {
    "json"
  } else {
    "yaml-like"
  }
  let project = @ingest.parse_iso_project_text(text) catch {
    error =>
      return preview_error_response(
        self,
        "parse-error",
        400,
        sequence,
        self.current.project_revision,
        source_format,
        input_byte_count,
        "parse-error",
        Repr(error).to_string(),
      )
  }
  let project = copy_project(project)
  let lint = @ingest.lint_ingested_project(project)
  let bundle_assessment = @protocol_monitor.resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    project_revision=self.current.project_revision + 1,
    catalog=self.manifest_bundle_catalog,
  ).assessment()
  let adapter_assessment = bundle_assessment.registry
  let canonical = canonical_project_json(project)
  let digest = project_document_content_digest(canonical).to_hex()
  let all_issues = project_document_lint_issues(lint, bundle_assessment)
  let issues = bounded_lint_issues(all_issues)
  let ready = all_issues.is_empty() && adapter_assessment.status == "valid"
  self.preview = Some({
    sequence,
    base_project_revision: self.current.project_revision,
    digest,
    workbench_composition_generation: bundle_assessment.workbench_composition_generation,
    manifest_bundle_catalog_digest: bundle_assessment.catalog_digest,
    manifest_bundle_resolution_digest: bundle_assessment.resolution_digest,
    activation_ready: ready,
    project,
  })
  {
    schema: @shared.ProjectPreview.response_schema(),
    status: if ready {
      "preview-ready"
    } else {
      "lint-invalid"
    },
    http_status: if ready {
      200
    } else {
      422
    },
    preview_sequence: sequence,
    base_project_revision: self.current.project_revision,
    source_format,
    input_byte_count,
    document_digest: digest,
    workbench_composition_generation: bundle_assessment.workbench_composition_generation,
    manifest_bundle_catalog_digest: bundle_assessment.catalog_digest,
    manifest_bundle_resolution_digest: bundle_assessment.resolution_digest,
    document_text: canonical,
    activation_ready: ready,
    lint_issue_count: all_issues.length(),
    retained_issue_count: issues.length(),
    dropped_issue_count: all_issues.length() - issues.length(),
    issues,
    summary: Some(project_summary(project, lint, adapter_assessment)),
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    runtime_observation_verified: false,
    live_evidence_claim: false,
  }
}

///|
pub fn WorkbenchProjectDocumentStore::reject_too_large(
  self : WorkbenchProjectDocumentStore,
  observed_byte_count : Int,
) -> WorkbenchProjectDocumentPreviewResponse {
  self.preview_sequence += 1
  self.preview = None
  preview_error_response(
    self,
    "too-large",
    413,
    self.preview_sequence,
    self.current.project_revision,
    "unknown",
    observed_byte_count,
    "document-too-large",
    "project document exceeds the 65536 byte preview limit",
  )
}

///|
pub fn WorkbenchProjectDocumentStore::activate(
  self : WorkbenchProjectDocumentStore,
  request : @shared.WorkbenchProjectActivateRequest,
  blocker? : String = "",
) -> WorkbenchProjectActivationOutcome {
  let request_issues = @shared.workbench_project_activate_request_issues(
    request,
  )
  if !request_issues.is_empty() {
    return activation_outcome(
      self, request, "validation-error", 422, request_issues,
    )
  }
  if blocker.length() > 0 {
    return activation_outcome(self, request, "runner-active", 409, [blocker])
  }
  guard self.preview is Some(candidate) else {
    return activation_outcome(self, request, "no-preview", 409, [
      "no current project preview is available",
    ])
  }
  let current_resolution = @protocol_monitor.resolve_workbench_protocol_adapter_manifest_bundle(
    candidate.project,
    project_revision=self.current.project_revision + 1,
    catalog=self.manifest_bundle_catalog,
  ).assessment()
  if request.preview_sequence != candidate.sequence ||
    request.preview_digest != candidate.digest ||
    candidate.base_project_revision != self.current.project_revision ||
    candidate.workbench_composition_generation !=
    current_resolution.workbench_composition_generation ||
    candidate.manifest_bundle_catalog_digest !=
    current_resolution.catalog_digest ||
    candidate.manifest_bundle_resolution_digest !=
    current_resolution.resolution_digest {
    return activation_outcome(self, request, "stale-preview", 409, [
      "activation request does not match the latest preview",
    ])
  }
  if !candidate.activation_ready {
    return activation_outcome(self, request, "preview-invalid", 422, [
      "latest preview does not pass project lint",
    ])
  }
  let project = copy_project(candidate.project)
  self.current_project = project
  self.current = active_resource(
    project,
    self.current.project_revision + 1,
    self.manifest_bundle_catalog,
  )
  self.preview = None
  let response = activation_response(self, request, "activated", 202, [], true)
  { response, project: Some(copy_project(project)) }
}

///|
pub fn workbench_project_activation_invalid_json_response(
  store : WorkbenchProjectDocumentStore,
) -> WorkbenchProjectActivationResponse {
  activation_response(
    store,
    { preview_sequence: 0, preview_digest: "" },
    "invalid-json",
    400,
    ["request body is not valid WorkbenchProjectActivateRequest JSON"],
    false,
  )
}

///|
fn active_resource(
  project : @project.IsoProject,
  project_revision : Int,
  manifest_bundle_catalog : @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog,
) -> WorkbenchProjectDocumentResource {
  let canonical = canonical_project_json(project)
  let lint = @ingest.lint_ingested_project(project)
  let bundle_assessment = @protocol_monitor.resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    project_revision~,
    catalog=manifest_bundle_catalog,
  ).assessment()
  let adapter_assessment = bundle_assessment.registry
  let issues = project_document_lint_issues(lint, bundle_assessment)
  {
    schema: @shared.ProjectDocument.response_schema(),
    status: "active",
    project_revision,
    source_format: "json",
    document_digest: project_document_content_digest(canonical).to_hex(),
    workbench_composition_generation: bundle_assessment.workbench_composition_generation,
    manifest_bundle_catalog_digest: bundle_assessment.catalog_digest,
    manifest_bundle_resolution_digest: bundle_assessment.resolution_digest,
    document_text: canonical,
    input_byte_count: @utf8.encode(canonical).length(),
    lint_status: if issues.is_empty() && adapter_assessment.status == "valid" {
      "pass"
    } else {
      "fail"
    },
    lint_issue_count: issues.length(),
    summary: project_summary(project, lint, adapter_assessment),
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    runtime_observation_verified: false,
    live_evidence_claim: false,
  }
}

///|
fn preview_error_response(
  store : WorkbenchProjectDocumentStore,
  status : String,
  http_status : Int,
  preview_sequence : Int,
  base_project_revision : Int,
  source_format : String,
  input_byte_count : Int,
  code : String,
  message : String,
) -> WorkbenchProjectDocumentPreviewResponse {
  let bundle = @protocol_monitor.resolve_workbench_protocol_adapter_manifest_bundle(
    store.current_project,
    project_revision=store.current.project_revision + 1,
    catalog=store.manifest_bundle_catalog,
  ).assessment()
  {
    schema: @shared.ProjectPreview.response_schema(),
    status,
    http_status,
    preview_sequence,
    base_project_revision,
    source_format,
    input_byte_count,
    document_digest: "",
    workbench_composition_generation: bundle.workbench_composition_generation,
    manifest_bundle_catalog_digest: bundle.catalog_digest,
    manifest_bundle_resolution_digest: bundle.resolution_digest,
    document_text: "",
    activation_ready: false,
    lint_issue_count: 1,
    retained_issue_count: 1,
    dropped_issue_count: 0,
    issues: [{ code, target: "document", message }],
    summary: None,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    runtime_observation_verified: false,
    live_evidence_claim: false,
  }
}

///|
fn activation_outcome(
  store : WorkbenchProjectDocumentStore,
  request : @shared.WorkbenchProjectActivateRequest,
  status : String,
  http_status : Int,
  issues : Array[String],
) -> WorkbenchProjectActivationOutcome {
  {
    response: activation_response(
      store, request, status, http_status, issues, false,
    ),
    project: None,
  }
}

///|
fn activation_response(
  store : WorkbenchProjectDocumentStore,
  request : @shared.WorkbenchProjectActivateRequest,
  status : String,
  http_status : Int,
  issues : Array[String],
  activated : Bool,
) -> WorkbenchProjectActivationResponse {
  {
    schema: @shared.ProjectActivate.response_schema(),
    status,
    http_status,
    issue_count: issues.length(),
    issues,
    requested_preview_sequence: request.preview_sequence,
    requested_preview_digest: request.preview_digest,
    activated,
    project_tree_reset: activated,
    runtime_store_reset: activated,
    contract_monitor_reset: activated,
    runner_store_reset: activated,
    report_store_reset: activated,
    artifact_bundle_store_reset: activated,
    current: store.current(),
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    runtime_observation_verified: false,
    live_evidence_claim: false,
  }
}

///|
fn bounded_lint_issues(
  issues : ArrayView[WorkbenchProjectDocumentLintIssue],
) -> Array[WorkbenchProjectDocumentLintIssue] {
  let out : Array[WorkbenchProjectDocumentLintIssue] = []
  for issue in issues {
    if out.length() < PROJECT_DOCUMENT_ISSUE_CAPACITY {
      out.push(issue)
    }
  }
  out
}

///|
fn project_document_lint_issues(
  lint : @project.ProjectLintReport,
  bundle : @protocol_monitor.WorkbenchProtocolAdapterManifestBundleAssessment,
) -> Array[WorkbenchProjectDocumentLintIssue] {
  let issues : Array[WorkbenchProjectDocumentLintIssue] = []
  for issue in lint.issues {
    issues.push({
      code: issue.code,
      target: issue.target,
      message: issue.message,
    })
  }
  for issue in bundle.issues {
    push_project_document_lint_issue(
      issues,
      code="protocol-adapter-manifest-bundle-" + issue.code,
      target=issue.target_id,
      message=issue.message,
    )
  }
  issues.sort_by((left, right) => {
    project_document_lint_issue_key(left).compare(
      project_document_lint_issue_key(right),
    )
  })
  issues
}

///|
fn push_project_document_lint_issue(
  issues : Array[WorkbenchProjectDocumentLintIssue],
  code~ : String,
  target~ : String,
  message~ : String,
) -> Unit {
  let issue = { code, target, message }
  if !issues.contains(issue) {
    issues.push(issue)
  }
}

///|
fn project_document_lint_issue_key(
  issue : WorkbenchProjectDocumentLintIssue,
) -> String {
  key_part(issue.target) + key_part(issue.code) + key_part(issue.message)
}

///|
fn project_summary(
  project : @project.IsoProject,
  lint : @project.ProjectLintReport,
  adapter : @protocol_monitor.WorkbenchProtocolAdapterManifestRegistryAssessment,
) -> WorkbenchProjectDocumentSummary {
  {
    project_id: project.id,
    project_name: project.name,
    root_id: project.device_tree.root_id,
    node_count: project.device_tree.devices.length(),
    application_count: project.applications.length(),
    task_count: project.tasks.length(),
    asset_count: project.libraries.assets.length(),
    provider_slot_count: project.libraries.provider_slots.length(),
    protocol_adapter_binding_count: adapter.binding_count,
    valid_protocol_adapter_binding_count: adapter.valid_binding_count,
    invalid_protocol_adapter_binding_count: adapter.invalid_binding_count,
    protocol_adapter_binding_issue_count: adapter.binding_issue_count,
    protocol_adapter_binding_digest: adapter.binding_digest,
    runtime_profile_count: project.runtime_profiles.length(),
    live_profile_count: lint.live_profile_count,
    capability_vector_count: project.device_tree.devices
    .filter(device => device.capabilities is Some(_))
    .length(),
    missing_capability_count: lint.missing_capability_count,
    incompatible_capability_binding_count: lint.incompatible_capability_binding_count,
    unresolved_object_contract_registry_count: lint.unresolved_object_contract_registry_count,
    incompatible_object_contract_binding_count: lint.incompatible_object_contract_binding_count,
    unresolved_protocol_session_count: lint.unresolved_protocol_session_count,
    incompatible_protocol_edge_count: lint.incompatible_protocol_edge_count,
    deterministic_runner_compatible: project.tasks.length() == 1 &&
    project.tasks[0].id == "fast-cycle",
  }
}

///|
fn copy_manifest_bundle_catalog(
  catalog : @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog,
) -> @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog {
  let mut copy = @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog::new(
    workbench_composition_generation=catalog.generation(),
  )
  for asset in catalog.assets() {
    copy = copy.with_asset(asset)
  }
  copy
}

///|
priv enum ProjectDocumentContentDomain {
  ProjectDocumentContentDomain
}

///|
impl @isocontent.ContentDomain for ProjectDocumentContentDomain with fn separator(
  _self,
) {
  "isochronon.project-document"
}

///|
fn project_document_content_digest(
  text : String,
) -> @isocontent.ContentDigest[ProjectDocumentContentDomain] {
  (try! @isocontent.CanonicalBytes::new(
    ProjectDocumentContentDomain,
    schema_version=1,
    @utf8.encode(text),
  )).digest()
}

///|
fn canonical_project_json(project : @project.IsoProject) -> String {
  let buf = StringBuilder::new()
  buf.write_string("{\"id\":")
  write_json_string(buf, project.id)
  buf.write_string(",\"name\":")
  write_json_string(buf, project.name)
  buf.write_string(",\"device_tree\":{\"root_id\":")
  write_json_string(buf, project.device_tree.root_id)
  buf.write_string(",\"devices\":[")
  let devices = project.device_tree.devices.copy()
  devices.sort_by((left, right) => left.id.compare(right.id))
  for index, device in devices {
    write_separator(buf, index)
    buf.write_string("{\"id\":")
    write_json_string(buf, device.id)
    buf.write_string(",\"label\":")
    write_json_string(buf, device.label)
    buf.write_string(",\"family\":")
    write_json_string(buf, device.family)
    buf.write_string(",\"provider_slot\":")
    write_json_string(buf, device.provider_slot)
    buf.write_string(",\"runtime_target\":")
    write_json_string(buf, device.runtime_target)
    match device.capabilities {
      Some(capabilities) => {
        buf.write_string(",\"capabilities\":{\"single_initiator\":")
        buf.write_string(
          if capabilities.single_initiator {
            "true"
          } else {
            "false"
          },
        )
        buf.write_string(",\"bounded_delay\":")
        buf.write_string(
          if capabilities.bounded_delay {
            "true"
          } else {
            "false"
          },
        )
        buf.write_string(",\"total_order_delivery\":")
        buf.write_string(
          if capabilities.total_order_delivery {
            "true"
          } else {
            "false"
          },
        )
        buf.write_string(",\"partition_possible\":")
        buf.write_string(
          if capabilities.partition_possible {
            "true"
          } else {
            "false"
          },
        )
        buf.write_string(",\"clock_sync\":")
        write_json_string(buf, capabilities.clock_sync.label())
        buf.write_char('}')
      }
      None => ()
    }
    match device.parent_id {
      Some(parent_id) => {
        buf.write_string(",\"parent_id\":")
        write_json_string(buf, parent_id)
      }
      None => ()
    }
    buf.write_char('}')
  }
  buf.write_string("]},\"applications\":[")
  let applications = project.applications.copy()
  applications.sort_by((left, right) => left.id.compare(right.id))
  for index, app in applications {
    write_separator(buf, index)
    buf.write_string("{\"id\":")
    write_json_string(buf, app.id)
    buf.write_string(",\"label\":")
    write_json_string(buf, app.label)
    buf.write_string(",\"device_id\":")
    write_json_string(buf, app.device_id)
    buf.write_string(",\"task_ids\":")
    write_sorted_string_array(buf, app.task_ids)
    buf.write_string(",\"object_set_assets\":")
    write_sorted_string_array(buf, app.object_set_assets)
    buf.write_string(",\"protocol_session_assets\":")
    write_sorted_string_array(buf, app.protocol_session_assets)
    buf.write_string(",\"protocol_role_bindings\":[")
    let role_bindings = app.protocol_role_bindings.copy()
    role_bindings.sort_by((left, right) => {
      protocol_role_binding_key(left).compare(protocol_role_binding_key(right))
    })
    for binding_index, binding in role_bindings {
      write_separator(buf, binding_index)
      buf.write_string("{\"protocol_asset_id\":")
      write_json_string(buf, binding.protocol_asset_id)
      buf.write_string(",\"role\":")
      write_json_string(buf, binding.role)
      buf.write_string(",\"device_id\":")
      write_json_string(buf, binding.device_id)
      buf.write_char('}')
    }
    buf.write_char(']')
    buf.write_string(",\"library_assets\":")
    write_sorted_string_array(buf, app.library_assets)
    buf.write_char('}')
  }
  buf.write_string("],\"tasks\":[")
  let tasks = project.tasks.copy()
  tasks.sort_by((left, right) => left.id.compare(right.id))
  for index, task in tasks {
    write_separator(buf, index)
    buf.write_string("{\"id\":")
    write_json_string(buf, task.id)
    buf.write_string(",\"runtime_profile_id\":")
    write_json_string(buf, task.runtime_profile_id)
    match task.period_ns {
      Some(value) => buf.write_string(",\"period_ns\":" + value.to_string())
      None => ()
    }
    buf.write_string(",\"priority\":" + task.priority.to_string())
    match task.deadline_ns {
      Some(value) => buf.write_string(",\"deadline_ns\":" + value.to_string())
      None => ()
    }
    buf.write_string(",\"clock_domain\":")
    write_json_string(buf, task.clock_domain)
    buf.write_char('}')
  }
  buf.write_string("],\"libraries\":{\"assets\":[")
  let assets = project.libraries.assets.copy()
  assets.sort_by((left, right) => left.id.compare(right.id))
  for index, asset in assets {
    write_separator(buf, index)
    buf.write_string("{\"id\":")
    write_json_string(buf, asset.id)
    buf.write_string(",\"kind\":")
    write_json_string(buf, asset.kind.label())
    buf.write_string(",\"package_id\":")
    write_json_string(buf, asset.package_id)
    buf.write_string(",\"symbol\":")
    write_json_string(buf, asset.symbol)
    buf.write_string(",\"source_path\":")
    write_json_string(buf, asset.source_path)
    match asset.provider_slot {
      Some(provider_slot) => {
        buf.write_string(",\"provider_slot\":")
        write_json_string(buf, provider_slot)
      }
      None => ()
    }
    buf.write_char('}')
  }
  buf.write_string("],\"provider_slots\":[")
  let slots = project.libraries.provider_slots.copy()
  slots.sort_by((left, right) => left.id.compare(right.id))
  for index, slot in slots {
    write_separator(buf, index)
    buf.write_string("{\"id\":")
    write_json_string(buf, slot.id)
    buf.write_string(",\"provider_id\":")
    write_json_string(buf, slot.provider_id)
    buf.write_char('}')
  }
  buf.write_string("],\"protocol_adapter_bindings\":[")
  let adapter_bindings = project.libraries.protocol_adapter_bindings.copy()
  adapter_bindings.sort_by((left, right) => {
    protocol_adapter_binding_key(left).compare(
      protocol_adapter_binding_key(right),
    )
  })
  for index, binding in adapter_bindings {
    write_separator(buf, index)
    buf.write_string("{\"id\":")
    write_json_string(buf, binding.id)
    buf.write_string(",\"application_id\":")
    write_json_string(buf, binding.application_id)
    buf.write_string(",\"protocol_asset_id\":")
    write_json_string(buf, binding.protocol_asset_id)
    buf.write_string(",\"provider_slot_id\":")
    write_json_string(buf, binding.provider_slot_id)
    buf.write_string(",\"manifest_id\":")
    write_json_string(buf, binding.manifest_id)
    buf.write_string(",\"trace_source_id\":")
    write_json_string(buf, binding.trace_source_id)
    buf.write_string(",\"manifest_digest\":")
    write_json_string(buf, binding.manifest_digest)
    buf.write_char('}')
  }
  buf.write_string("]},\"runtime_profiles\":[")
  let profiles = project.runtime_profiles.copy()
  profiles.sort_by((left, right) => left.id.compare(right.id))
  for index, profile in profiles {
    write_separator(buf, index)
    buf.write_string("{\"id\":")
    write_json_string(buf, profile.id)
    buf.write_string(",\"kind\":")
    write_json_string(buf, profile.kind.label())
    buf.write_string(",\"lockwire_backend\":")
    write_json_string(buf, profile.lockwire_backend)
    buf.write_string(",\"trace_route\":")
    write_json_string(buf, profile.trace_route)
    buf.write_string(",\"evidence_policy\":")
    write_json_string(buf, profile.evidence_policy)
    buf.write_string(",\"live_io_required\":")
    buf.write_string(if profile.live_io_required { "true" } else { "false" })
    buf.write_char('}')
  }
  buf.write_string("]}")
  buf.to_string()
}

///|
fn write_sorted_string_array(
  buf : StringBuilder,
  values : ArrayView[String],
) -> Unit {
  let sorted = values.to_owned()
  sorted.sort_by((left, right) => left.compare(right))
  buf.write_char('[')
  for index, value in sorted {
    write_separator(buf, index)
    write_json_string(buf, value)
  }
  buf.write_char(']')
}

///|
fn write_separator(buf : StringBuilder, index : Int) -> Unit {
  if index > 0 {
    buf.write_char(',')
  }
}

///|
fn write_json_string(buf : StringBuilder, text : String) -> Unit {
  buf.write_char('"')
  for char in text {
    match char {
      '"' => buf.write_string("\\\"")
      '\\' => buf.write_string("\\\\")
      '\n' => buf.write_string("\\n")
      '\r' => buf.write_string("\\r")
      '\t' => buf.write_string("\\t")
      _ =>
        if char.to_int() < 0x20 {
          buf.write_string("\\u00")
          buf.write_char(hex_digit((char.to_int() >> 4) & 0x0f))
          buf.write_char(hex_digit(char.to_int() & 0x0f))
        } else {
          buf.write_char(char)
        }
    }
  }
  buf.write_char('"')
}

///|
fn hex_digit(value : Int) -> Char {
  if value < 10 {
    ('0'.to_int() + value).unsafe_to_char()
  } else {
    ('a'.to_int() + value - 10).unsafe_to_char()
  }
}

///|
fn copy_project(project : @project.IsoProject) -> @project.IsoProject {
  @project.IsoProject::make(
    id=project.id,
    name=project.name,
    device_tree=@project.DeviceTree::make(
      root_id=project.device_tree.root_id,
      devices=project.device_tree.devices.copy(),
    ),
    applications=project.applications.map(app => {
      @project.Application::make(
        id=app.id,
        label=app.label,
        device_id=app.device_id,
        task_ids=app.task_ids.copy(),
        object_set_assets=app.object_set_assets.copy(),
        protocol_session_assets=app.protocol_session_assets.copy(),
        protocol_role_bindings=app.protocol_role_bindings.copy(),
        library_assets=app.library_assets.copy(),
      )
    }),
    tasks=project.tasks.copy(),
    libraries=@project.LibraryRegistry::make(
      assets=project.libraries.assets.copy(),
      provider_slots=project.libraries.provider_slots.copy(),
      protocol_adapter_bindings=project.libraries.protocol_adapter_bindings.copy(),
    ),
    runtime_profiles=project.runtime_profiles.copy(),
  )
}

///|
fn protocol_role_binding_key(binding : @project.ProtocolRoleBinding) -> String {
  key_part(binding.protocol_asset_id) +
  key_part(binding.role) +
  key_part(binding.device_id)
}

///|
fn protocol_adapter_binding_key(
  binding : @project.ProtocolAdapterBinding,
) -> String {
  key_part(binding.id) +
  key_part(binding.application_id) +
  key_part(binding.protocol_asset_id) +
  key_part(binding.provider_slot_id) +
  key_part(binding.manifest_id) +
  key_part(binding.trace_source_id) +
  key_part(binding.manifest_digest)
}

///|
fn key_part(value : String) -> String {
  value.length().to_string() + ":" + value + "|"
}
