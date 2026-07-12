///|
/// Active-project lint and binding inspection for the engineering workbench.
///
/// This package only projects the typed IsoProject model. It does not inspect
/// source files, load providers, execute a runtime or open a NIC.

///|
pub(all) struct WorkbenchProjectDeclaration {
  kind : String
  id : String
  label : String
  status : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProjectBinding {
  kind : String
  source_kind : String
  source_id : String
  target_kind : String
  target_id : String
  status : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProjectValidationIssue {
  severity : String
  origin : String
  code : String
  target_kind : String
  target_id : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProjectValidationResource {
  schema : String
  status : String
  source : String
  project_id : String
  project_revision : Int
  lint_status : String
  model_lint_issue_count : Int
  inspection_issue_count : Int
  issue_count : Int
  missing_device_count : Int
  missing_application_count : Int
  missing_task_count : Int
  missing_library_count : Int
  missing_capability_count : Int
  invalid_binding_count : Int
  incompatible_capability_binding_count : Int
  unresolved_object_contract_registry_count : Int
  incompatible_object_contract_binding_count : Int
  unresolved_protocol_session_count : Int
  incompatible_protocol_edge_count : Int
  live_profile_count : Int
  declaration_count : Int
  device_count : Int
  application_count : Int
  task_count : Int
  asset_count : Int
  provider_slot_count : Int
  runtime_profile_count : Int
  binding_count : Int
  resolved_binding_count : Int
  unresolved_binding_count : Int
  declaration_valid : Bool
  binding_valid : Bool
  source_files_verified : Bool
  provider_runtime_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
  declarations : Array[WorkbenchProjectDeclaration]
  bindings : Array[WorkbenchProjectBinding]
  issues : Array[WorkbenchProjectValidationIssue]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProjectValidationResource::to_json_text(
  self : WorkbenchProjectValidationResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchProjectValidationResource::passes_no_live_boundary(
  self : WorkbenchProjectValidationResource,
) -> Bool {
  let model_issues = self.issues.filter(issue => issue.origin == "model-lint")
  let inspection_issues = self.issues.filter(issue => {
    issue.origin == "inspection"
  })
  self.schema == @shared.ProjectValidation.response_schema() &&
  self.source == "isoproject.active-project-validation" &&
  self.project_revision > 0 &&
  (self.lint_status == "pass" || self.lint_status == "fail") &&
  self.lint_status ==
  (if self.model_lint_issue_count == 0 { "pass" } else { "fail" }) &&
  self.status == (if self.issue_count == 0 { "valid" } else { "invalid" }) &&
  self.model_lint_issue_count == model_issues.length() &&
  self.inspection_issue_count == inspection_issues.length() &&
  self.issue_count == self.issues.length() &&
  self.issue_count == self.model_lint_issue_count + self.inspection_issue_count &&
  self.missing_device_count >= 0 &&
  self.missing_application_count >= 0 &&
  self.missing_task_count >= 0 &&
  self.missing_library_count >= 0 &&
  self.missing_capability_count >= 0 &&
  self.invalid_binding_count >= 0 &&
  self.incompatible_capability_binding_count >= 0 &&
  self.unresolved_object_contract_registry_count >= 0 &&
  self.incompatible_object_contract_binding_count >= 0 &&
  self.unresolved_protocol_session_count >= 0 &&
  self.incompatible_protocol_edge_count >= 0 &&
  self.live_profile_count >= 0 &&
  self.declaration_count == self.declarations.length() &&
  declaration_kind_count(self.declarations, "project") == 1 &&
  declaration_kind_count(self.declarations, "device") == self.device_count &&
  declaration_kind_count(self.declarations, "application") ==
  self.application_count &&
  declaration_kind_count(self.declarations, "task") == self.task_count &&
  declaration_kind_count(self.declarations, "asset") == self.asset_count &&
  declaration_kind_count(self.declarations, "provider-slot") ==
  self.provider_slot_count &&
  declaration_kind_count(self.declarations, "runtime-profile") ==
  self.runtime_profile_count &&
  declaration_count(self.declarations, "project", self.project_id) == 1 &&
  self.declarations.all(declaration => {
    valid_declaration_kind(declaration.kind) &&
    declaration.status == declaration_status(self.declarations, declaration)
  }) &&
  self.binding_count == self.bindings.length() &&
  self.resolved_binding_count ==
  self.bindings.filter(binding => binding.status == "resolved").length() &&
  self.unresolved_binding_count ==
  self.binding_count - self.resolved_binding_count &&
  self.bindings.all(binding => {
    valid_binding_kind(binding.kind) &&
    valid_declaration_kind(binding.source_kind) &&
    valid_declaration_kind(binding.target_kind) &&
    binding.status == binding_status(self.declarations, binding)
  }) &&
  self.declaration_valid ==
  self.declarations.all(declaration => declaration.status == "valid") &&
  self.binding_valid == (self.unresolved_binding_count == 0) &&
  self.issues.all(valid_issue) &&
  inspection_issues ==
  expected_inspection_issues(self.declarations, self.bindings) &&
  arrays_are_sorted(self) &&
  !self.source_files_verified &&
  !self.provider_runtime_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.runtime_observation_verified &&
  !self.live_evidence_claim
}

///|
pub fn workbench_project_validation_resource(
  project : @project.IsoProject,
  project_revision : Int,
) -> WorkbenchProjectValidationResource {
  let lint = @ingest.lint_ingested_project(project)
  let declarations = project_declarations(project)
  let bindings = project_bindings(project, declarations)
  let issues = model_lint_issues(lint)
  let inspection_issues = expected_inspection_issues(declarations, bindings)
  for issue in inspection_issues {
    issues.push(issue)
  }
  issues.sort_by((left, right) => issue_key(left).compare(issue_key(right)))
  let resolved_binding_count = bindings
    .filter(binding => binding.status == "resolved")
    .length()
  {
    schema: @shared.ProjectValidation.response_schema(),
    status: if issues.is_empty() {
      "valid"
    } else {
      "invalid"
    },
    source: "isoproject.active-project-validation",
    project_id: project.id,
    project_revision,
    lint_status: if lint.passes() {
      "pass"
    } else {
      "fail"
    },
    model_lint_issue_count: lint.issue_count,
    inspection_issue_count: inspection_issues.length(),
    issue_count: issues.length(),
    missing_device_count: lint.missing_device_count,
    missing_application_count: lint.missing_application_count,
    missing_task_count: lint.missing_task_count,
    missing_library_count: lint.missing_library_count,
    missing_capability_count: lint.missing_capability_count,
    invalid_binding_count: lint.invalid_binding_count,
    incompatible_capability_binding_count: lint.incompatible_capability_binding_count,
    unresolved_object_contract_registry_count: lint.unresolved_object_contract_registry_count,
    incompatible_object_contract_binding_count: lint.incompatible_object_contract_binding_count,
    unresolved_protocol_session_count: lint.unresolved_protocol_session_count,
    incompatible_protocol_edge_count: lint.incompatible_protocol_edge_count,
    live_profile_count: lint.live_profile_count,
    declaration_count: declarations.length(),
    device_count: project.device_tree.devices.length(),
    application_count: project.applications.length(),
    task_count: project.tasks.length(),
    asset_count: project.libraries.assets.length(),
    provider_slot_count: project.libraries.provider_slots.length(),
    runtime_profile_count: project.runtime_profiles.length(),
    binding_count: bindings.length(),
    resolved_binding_count,
    unresolved_binding_count: bindings.length() - resolved_binding_count,
    declaration_valid: declarations.all(declaration => {
      declaration.status == "valid"
    }),
    binding_valid: resolved_binding_count == bindings.length(),
    source_files_verified: false,
    provider_runtime_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    runtime_observation_verified: false,
    live_evidence_claim: false,
    declarations,
    bindings,
    issues,
  }
}

///|
pub fn workbench_project_validation_fixture_resource(
  project_revision : Int,
) -> WorkbenchProjectValidationResource {
  workbench_project_validation_resource(
    @project.iso_project_fixture(),
    project_revision,
  )
}

///|
priv struct DeclarationSeed {
  kind : String
  id : String
  label : String
}

///|
priv struct BindingSeed {
  kind : String
  source_kind : String
  source_id : String
  target_kind : String
  target_id : String
}

///|
fn project_declarations(
  project : @project.IsoProject,
) -> Array[WorkbenchProjectDeclaration] {
  let seeds : Array[DeclarationSeed] = [
    { kind: "project", id: project.id, label: project.name },
  ]
  for device in project.device_tree.devices {
    seeds.push({ kind: "device", id: device.id, label: device.label })
  }
  for application in project.applications {
    seeds.push({
      kind: "application",
      id: application.id,
      label: application.label,
    })
  }
  for task in project.tasks {
    seeds.push({ kind: "task", id: task.id, label: task.clock_domain })
  }
  for asset in project.libraries.assets {
    seeds.push({
      kind: "asset",
      id: asset.id,
      label: asset.package_id + "/" + asset.symbol,
    })
  }
  for slot in project.libraries.provider_slots {
    seeds.push({ kind: "provider-slot", id: slot.id, label: slot.provider_id })
  }
  for profile in project.runtime_profiles {
    seeds.push({
      kind: "runtime-profile",
      id: profile.id,
      label: profile.kind.label(),
    })
  }
  seeds.sort_by((left, right) => {
    declaration_seed_key(left).compare(declaration_seed_key(right))
  })
  let declarations = seeds.map(seed => {
    kind: seed.kind,
    id: seed.id,
    label: seed.label,
    status: "pending",
  })
  declarations.map(declaration => {
    ..declaration,
    status: declaration_status(declarations, declaration),
  })
}

///|
fn project_bindings(
  project : @project.IsoProject,
  declarations : ArrayView[WorkbenchProjectDeclaration],
) -> Array[WorkbenchProjectBinding] {
  let seeds : Array[BindingSeed] = [
    {
      kind: "project-root",
      source_kind: "project",
      source_id: project.id,
      target_kind: "device",
      target_id: project.device_tree.root_id,
    },
  ]
  for device in project.device_tree.devices {
    match device.parent_id {
      Some(parent_id) =>
        seeds.push({
          kind: "device-parent",
          source_kind: "device",
          source_id: device.id,
          target_kind: "device",
          target_id: parent_id,
        })
      None => ()
    }
    if device.provider_slot.length() > 0 {
      seeds.push({
        kind: "device-provider",
        source_kind: "device",
        source_id: device.id,
        target_kind: "provider-slot",
        target_id: device.provider_slot,
      })
    }
  }
  for binding in project.libraries.protocol_adapter_bindings {
    seeds.push({
      kind: "protocol-adapter-provider",
      source_kind: "application",
      source_id: binding.application_id,
      target_kind: "provider-slot",
      target_id: binding.provider_slot_id,
    })
  }
  for application in project.applications {
    seeds.push({
      kind: "application-device",
      source_kind: "application",
      source_id: application.id,
      target_kind: "device",
      target_id: application.device_id,
    })
    for task_id in application.task_ids {
      seeds.push({
        kind: "application-task",
        source_kind: "application",
        source_id: application.id,
        target_kind: "task",
        target_id: task_id,
      })
    }
    append_asset_bindings(seeds, application.id, application.object_set_assets)
    append_asset_bindings(
      seeds,
      application.id,
      application.protocol_session_assets,
    )
    append_asset_bindings(seeds, application.id, application.library_assets)
  }
  for task in project.tasks {
    seeds.push({
      kind: "task-profile",
      source_kind: "task",
      source_id: task.id,
      target_kind: "runtime-profile",
      target_id: task.runtime_profile_id,
    })
  }
  for asset in project.libraries.assets {
    match asset.provider_slot {
      Some(provider_slot) =>
        seeds.push({
          kind: "asset-provider",
          source_kind: "asset",
          source_id: asset.id,
          target_kind: "provider-slot",
          target_id: provider_slot,
        })
      None => ()
    }
  }
  seeds.sort_by((left, right) => {
    binding_seed_key(left).compare(binding_seed_key(right))
  })
  seeds.map(seed => {
    let binding : WorkbenchProjectBinding = {
      kind: seed.kind,
      source_kind: seed.source_kind,
      source_id: seed.source_id,
      target_kind: seed.target_kind,
      target_id: seed.target_id,
      status: "pending",
    }
    { ..binding, status: binding_status(declarations, binding) }
  })
}

///|
fn append_asset_bindings(
  seeds : Array[BindingSeed],
  application_id : String,
  asset_ids : ArrayView[String],
) -> Unit {
  for asset_id in asset_ids {
    seeds.push({
      kind: "application-asset",
      source_kind: "application",
      source_id: application_id,
      target_kind: "asset",
      target_id: asset_id,
    })
  }
}

///|
fn model_lint_issues(
  lint : @project.ProjectLintReport,
) -> Array[WorkbenchProjectValidationIssue] {
  lint.issues.map(issue => {
    severity: "error",
    origin: "model-lint",
    code: issue.code,
    target_kind: model_issue_target_kind(issue.code),
    target_id: display_id(issue.target),
    message: issue.message,
  })
}

///|
fn expected_inspection_issues(
  declarations : ArrayView[WorkbenchProjectDeclaration],
  bindings : ArrayView[WorkbenchProjectBinding],
) -> Array[WorkbenchProjectValidationIssue] {
  let issues : Array[WorkbenchProjectValidationIssue] = []
  for declaration in declarations {
    if declaration.status != "valid" {
      issues.push({
        severity: "error",
        origin: "inspection",
        code: declaration.status,
        target_kind: declaration.kind,
        target_id: display_id(declaration.id),
        message: if declaration.status == "empty-declaration-id" {
          declaration.kind + " declaration id is empty"
        } else {
          declaration.kind + " declaration id is ambiguous"
        },
      })
    }
  }
  for binding in bindings {
    if binding.status != "resolved" {
      issues.push({
        severity: "error",
        origin: "inspection",
        code: "binding-" + binding.status,
        target_kind: "binding",
        target_id: binding_target_id(binding),
        message: binding.kind + " binding is " + binding.status,
      })
    }
  }
  issues.sort_by((left, right) => issue_key(left).compare(issue_key(right)))
  issues
}

///|
fn declaration_status(
  declarations : ArrayView[WorkbenchProjectDeclaration],
  declaration : WorkbenchProjectDeclaration,
) -> String {
  if declaration.id.trim().length() == 0 {
    "empty-declaration-id"
  } else if declaration_count(declarations, declaration.kind, declaration.id) >
    1 {
    "duplicate-declaration-id"
  } else {
    "valid"
  }
}

///|
fn binding_status(
  declarations : ArrayView[WorkbenchProjectDeclaration],
  binding : WorkbenchProjectBinding,
) -> String {
  let source_count = declaration_count(
    declarations,
    binding.source_kind,
    binding.source_id,
  )
  let target_count = declaration_count(
    declarations,
    binding.target_kind,
    binding.target_id,
  )
  if source_count == 0 {
    if target_count == 0 {
      "missing-both"
    } else if target_count == 1 {
      "missing-source"
    } else {
      "missing-source-ambiguous-target"
    }
  } else if source_count == 1 {
    if target_count == 0 {
      "missing-target"
    } else if target_count == 1 {
      "resolved"
    } else {
      "ambiguous-target"
    }
  } else if target_count == 0 {
    "ambiguous-source-missing-target"
  } else if target_count == 1 {
    "ambiguous-source"
  } else {
    "ambiguous-both"
  }
}

///|
fn declaration_count(
  declarations : ArrayView[WorkbenchProjectDeclaration],
  kind : String,
  id : String,
) -> Int {
  declarations
  .filter(declaration => declaration.kind == kind && declaration.id == id)
  .length()
}

///|
fn declaration_kind_count(
  declarations : ArrayView[WorkbenchProjectDeclaration],
  kind : String,
) -> Int {
  declarations.filter(declaration => declaration.kind == kind).length()
}

///|
fn valid_declaration_kind(kind : String) -> Bool {
  kind == "project" ||
  kind == "device" ||
  kind == "application" ||
  kind == "task" ||
  kind == "asset" ||
  kind == "provider-slot" ||
  kind == "runtime-profile"
}

///|
fn valid_binding_kind(kind : String) -> Bool {
  kind == "project-root" ||
  kind == "device-parent" ||
  kind == "device-provider" ||
  kind == "application-device" ||
  kind == "application-task" ||
  kind == "application-asset" ||
  kind == "task-profile" ||
  kind == "asset-provider" ||
  kind == "protocol-adapter-provider"
}

///|
fn valid_issue(issue : WorkbenchProjectValidationIssue) -> Bool {
  issue.severity == "error" &&
  (issue.origin == "model-lint" || issue.origin == "inspection") &&
  issue.code.length() > 0 &&
  issue.target_kind.length() > 0 &&
  issue.target_id.length() > 0 &&
  issue.message.length() > 0 &&
  (
    issue.origin != "model-lint" ||
    (
      valid_model_issue_code(issue.code) &&
      issue.target_kind == model_issue_target_kind(issue.code)
    )
  )
}

///|
fn valid_model_issue_code(code : String) -> Bool {
  code == "missing-device-tree" ||
  code == "missing-application" ||
  code == "missing-task" ||
  code == "missing-library" ||
  code == "missing-runtime-profile" ||
  code == "missing-capability-vector" ||
  code == "unknown-provider-slot" ||
  code == "unknown-runtime-profile" ||
  code == "invalid-task-priority" ||
  code == "invalid-task-period" ||
  code == "invalid-task-deadline" ||
  code == "unknown-application-device" ||
  code == "missing-application-task-binding" ||
  code == "unknown-task-binding" ||
  code == "missing-object-set-binding" ||
  code == "unknown-object-set-asset" ||
  code == "missing-protocol-session-binding" ||
  code == "unknown-protocol-session-asset" ||
  code == "missing-library-binding" ||
  code == "unknown-library-asset" ||
  code == "hard-deadline-on-unbounded-link" ||
  code == "physical-clock-without-physical-sync" ||
  code == "duplicate-device-id" ||
  code == "duplicate-application-id" ||
  code == "duplicate-task-id" ||
  code == "duplicate-asset-id" ||
  code == "duplicate-provider-slot-id" ||
  code == "duplicate-runtime-profile-id" ||
  code == "duplicate-object-set-binding" ||
  code == "missing-object-set-asset" ||
  code == "ambiguous-object-set-asset" ||
  code == "object-set-asset-kind-mismatch" ||
  code == "unresolved-object-contract-registry" ||
  code == "ambiguous-object-contract-registry" ||
  code == "invalid-object-contract-registry" ||
  code == "missing-object-requirement-device" ||
  code == "ambiguous-object-requirement-device" ||
  code == "missing-object-requirement-capability" ||
  code == "object-bounded-timing-on-unbounded-link" ||
  code == "object-physical-clock-without-physical-sync" ||
  is_protocol_session_issue_code(code) ||
  is_protocol_adapter_binding_issue_code(code)
}

///|
fn is_protocol_adapter_binding_issue_code(code : String) -> Bool {
  code == "missing-protocol-adapter-binding" ||
  code == "ambiguous-protocol-adapter-binding" ||
  code == "empty-protocol-adapter-binding-field" ||
  code == "duplicate-protocol-adapter-binding-id" ||
  code == "orphan-protocol-adapter-binding" ||
  code == "unknown-protocol-adapter-provider-slot" ||
  code == "ambiguous-protocol-adapter-provider-slot" ||
  code == "protocol-adapter-provider-mismatch"
}

///|
fn is_protocol_session_issue_code(code : String) -> Bool {
  code == "duplicate-protocol-session-binding" ||
  code == "missing-protocol-session-asset" ||
  code == "ambiguous-protocol-session-asset" ||
  code == "protocol-session-asset-kind-mismatch" ||
  code == "unresolved-protocol-contract" ||
  code == "ambiguous-protocol-contract" ||
  code == "invalid-protocol-contract" ||
  code == "orphan-protocol-role-binding" ||
  code == "unknown-protocol-role-binding" ||
  code == "missing-protocol-role-binding" ||
  code == "duplicate-protocol-role-binding" ||
  code == "missing-protocol-role-device" ||
  code == "ambiguous-protocol-role-device" ||
  code == "missing-protocol-role-capability" ||
  code == "protocol-edge-sender-unresolved" ||
  code == "protocol-edge-receiver-unresolved" ||
  code == "missing-protocol-message-object" ||
  code == "ambiguous-protocol-message-object" ||
  code == "protocol-message-authority-mismatch" ||
  code == "protocol-bounded-message-on-unbounded-sender" ||
  code == "protocol-bounded-message-on-unbounded-receiver" ||
  code == "protocol-physical-message-without-sender-sync" ||
  code == "protocol-physical-message-without-receiver-sync"
}

///|
fn model_issue_target_kind(code : String) -> String {
  if is_protocol_adapter_binding_issue_code(code) {
    "protocol-adapter-binding"
  } else if is_protocol_session_target_issue_code(code) {
    "protocol-session"
  } else if is_protocol_role_target_issue_code(code) {
    "protocol-role"
  } else if is_protocol_edge_target_issue_code(code) {
    "protocol-edge"
  } else if code == "duplicate-device-id" ||
    code == "unknown-provider-slot" ||
    code == "missing-capability-vector" {
    "device"
  } else if code == "duplicate-task-id" ||
    code == "unknown-runtime-profile" ||
    code.has_prefix("invalid-task-") {
    "task"
  } else if code == "duplicate-asset-id" {
    "asset"
  } else if code == "duplicate-provider-slot-id" {
    "provider-slot"
  } else if code == "duplicate-runtime-profile-id" {
    "runtime-profile"
  } else if code == "duplicate-application-id" {
    "application"
  } else if code == "unknown-application-device" ||
    code == "duplicate-object-set-binding" ||
    code == "missing-object-set-asset" ||
    code == "ambiguous-object-set-asset" ||
    code == "object-set-asset-kind-mismatch" ||
    code == "unresolved-object-contract-registry" ||
    code == "ambiguous-object-contract-registry" ||
    code == "invalid-object-contract-registry" ||
    code == "missing-object-requirement-device" ||
    code == "ambiguous-object-requirement-device" ||
    code == "missing-object-requirement-capability" ||
    code == "object-bounded-timing-on-unbounded-link" ||
    code == "object-physical-clock-without-physical-sync" ||
    code == "hard-deadline-on-unbounded-link" ||
    code == "physical-clock-without-physical-sync" ||
    code == "missing-application-task-binding" ||
    code == "unknown-task-binding" ||
    code.has_suffix("-asset") ||
    code.has_suffix("-binding") {
    "application"
  } else {
    "project"
  }
}

///|
fn is_protocol_session_target_issue_code(code : String) -> Bool {
  code == "duplicate-protocol-session-binding" ||
  code == "missing-protocol-session-asset" ||
  code == "ambiguous-protocol-session-asset" ||
  code == "protocol-session-asset-kind-mismatch" ||
  code == "unresolved-protocol-contract" ||
  code == "ambiguous-protocol-contract" ||
  code == "invalid-protocol-contract"
}

///|
fn is_protocol_role_target_issue_code(code : String) -> Bool {
  code == "orphan-protocol-role-binding" ||
  code == "unknown-protocol-role-binding" ||
  code == "missing-protocol-role-binding" ||
  code == "duplicate-protocol-role-binding" ||
  code == "missing-protocol-role-device" ||
  code == "ambiguous-protocol-role-device" ||
  code == "missing-protocol-role-capability"
}

///|
fn is_protocol_edge_target_issue_code(code : String) -> Bool {
  code == "protocol-edge-sender-unresolved" ||
  code == "protocol-edge-receiver-unresolved" ||
  code == "missing-protocol-message-object" ||
  code == "ambiguous-protocol-message-object" ||
  code == "protocol-message-authority-mismatch" ||
  code == "protocol-bounded-message-on-unbounded-sender" ||
  code == "protocol-bounded-message-on-unbounded-receiver" ||
  code == "protocol-physical-message-without-sender-sync" ||
  code == "protocol-physical-message-without-receiver-sync"
}

///|
fn arrays_are_sorted(resource : WorkbenchProjectValidationResource) -> Bool {
  sorted_by(resource.declarations, declaration_key) &&
  sorted_by(resource.bindings, binding_key) &&
  sorted_by(resource.issues, issue_key)
}

///|
fn[T] sorted_by(values : ArrayView[T], key : (T) -> String) -> Bool {
  for index = 1; index < values.length(); index = index + 1 {
    if key(values[index - 1]).compare(key(values[index])) > 0 {
      return false
    }
  }
  true
}

///|
fn declaration_seed_key(seed : DeclarationSeed) -> String {
  seed.kind + "|" + seed.id + "|" + seed.label
}

///|
fn declaration_key(declaration : WorkbenchProjectDeclaration) -> String {
  declaration.kind + "|" + declaration.id + "|" + declaration.label
}

///|
fn binding_seed_key(binding : BindingSeed) -> String {
  binding.kind +
  "|" +
  binding.source_kind +
  "|" +
  binding.source_id +
  "|" +
  binding.target_kind +
  "|" +
  binding.target_id
}

///|
fn binding_key(binding : WorkbenchProjectBinding) -> String {
  binding.kind +
  "|" +
  binding.source_kind +
  "|" +
  binding.source_id +
  "|" +
  binding.target_kind +
  "|" +
  binding.target_id
}

///|
fn issue_key(issue : WorkbenchProjectValidationIssue) -> String {
  issue.origin +
  "|" +
  issue.code +
  "|" +
  issue.target_kind +
  "|" +
  issue.target_id +
  "|" +
  issue.message
}

///|
fn binding_target_id(binding : WorkbenchProjectBinding) -> String {
  display_id(binding.source_id) +
  "->" +
  binding.target_kind +
  ":" +
  display_id(binding.target_id)
}

///|
fn display_id(id : String) -> String {
  if id.length() == 0 {
    "<empty>"
  } else {
    id
  }
}
