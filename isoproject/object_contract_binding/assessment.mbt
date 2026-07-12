///|
/// Static Object Contract requirement binding for engineering projects.
///
/// Registries are resolved only through an explicit package/symbol catalog.
/// This package never reads source files, executes symbols, connects providers,
/// observes links, or promotes declarations to live evidence.

///|
priv struct ObjectContractAssetCatalogEntry {
  package_id : String
  symbol : String
  registry : @contract.ContractRegistry
}

///|
pub struct ObjectContractAssetCatalog {
  priv entries : Array[ObjectContractAssetCatalogEntry]
}

///|
pub fn ObjectContractAssetCatalog::new() -> ObjectContractAssetCatalog {
  { entries: [] }
}

///|
pub fn ObjectContractAssetCatalog::with_registry(
  self : ObjectContractAssetCatalog,
  package_id~ : String,
  symbol~ : String,
  registry~ : @contract.ContractRegistry,
) -> ObjectContractAssetCatalog {
  let entries = self.entries.map(entry => {
    ..entry,
    registry: entry.registry.copy(),
  })
  entries.push({ package_id, symbol, registry: registry.copy() })
  { entries, }
}

///|
pub fn ObjectContractAssetCatalog::registry_for(
  self : ObjectContractAssetCatalog,
  package_id~ : String,
  symbol~ : String,
) -> @contract.ContractRegistry? {
  match self.resolve(package_id, symbol) {
    RegistryResolved(registry) => Some(registry)
    RegistryMissing | RegistryAmbiguous => None
  }
}

///|
pub fn default_object_contract_asset_catalog() -> ObjectContractAssetCatalog {
  ObjectContractAssetCatalog::new().with_registry(
    package_id="mokomoking2501/isocontract",
    symbol="axis_authority_contracts",
    registry=@contract.axis_authority_contracts(),
  )
}

///|
pub(all) struct ObjectContractCapabilityIssue {
  severity : String
  code : String
  target_kind : String
  target_id : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ObjectContractAssetBindingAssessment {
  application_id : String
  device_id : String
  asset_id : String
  package_id : String
  symbol : String
  status : String
  object_count : Int
  requirement_count : Int
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ObjectContractCapabilityRequirement {
  application_id : String
  device_id : String
  asset_id : String
  package_id : String
  symbol : String
  object_id : String
  object_kind : String
  period_ns : String
  max_age_ns : String
  deadline_ns : String
  valid_for_ns : String
  clock_requirement : String
  requires_bounded_delay : Bool
  requires_physical_clock : Bool
  device_capability_declared : Bool
  device_bounded_delay : Bool
  device_clock_sync : String
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ObjectContractCapabilityAssessment {
  project_id : String
  status : String
  declaration_checked : Bool
  object_set_binding_count : Int
  resolved_registry_count : Int
  unresolved_registry_count : Int
  requirement_count : Int
  bounded_requirement_count : Int
  physical_clock_requirement_count : Int
  compatible_requirement_count : Int
  incompatible_requirement_count : Int
  unresolved_requirement_count : Int
  issue_count : Int
  registry_source_verified : Bool
  provider_runtime_verified : Bool
  capability_observed : Bool
  capability_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  bindings : Array[ObjectContractAssetBindingAssessment]
  requirements : Array[ObjectContractCapabilityRequirement]
  issues : Array[ObjectContractCapabilityIssue]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn ObjectContractCapabilityAssessment::to_json_text(
  self : ObjectContractCapabilityAssessment,
) -> String {
  self.to_json().stringify()
}

///|
pub fn ObjectContractCapabilityIssue::canonical_line(
  self : ObjectContractCapabilityIssue,
) -> String {
  issue_key(self)
}

///|
pub fn ObjectContractCapabilityRequirement::canonical_line(
  self : ObjectContractCapabilityRequirement,
) -> String {
  requirement_key(self)
}

///|
pub fn ObjectContractCapabilityAssessment::passes_static_boundary(
  self : ObjectContractCapabilityAssessment,
) -> Bool {
  let expected_status = if self.issue_count == 0 { "valid" } else { "invalid" }
  self.project_id.length() > 0 &&
  self.declaration_checked &&
  self.status == expected_status &&
  self.object_set_binding_count == self.bindings.length() &&
  self.resolved_registry_count ==
  self.bindings.filter(binding => binding.status == "resolved").length() &&
  self.unresolved_registry_count ==
  self.object_set_binding_count - self.resolved_registry_count &&
  self.requirement_count == self.requirements.length() &&
  self.bounded_requirement_count ==
  self.requirements
  .filter(requirement => requirement.requires_bounded_delay)
  .length() &&
  self.physical_clock_requirement_count ==
  self.requirements
  .filter(requirement => requirement.requires_physical_clock)
  .length() &&
  self.compatible_requirement_count ==
  self.requirements
  .filter(requirement => requirement.status == "compatible")
  .length() &&
  self.incompatible_requirement_count ==
  self.requirements
  .filter(requirement => requirement.status == "incompatible")
  .length() &&
  self.unresolved_requirement_count ==
  self.requirements
  .filter(requirement => requirement.status == "unresolved")
  .length() &&
  self.requirement_count ==
  self.compatible_requirement_count +
  self.incompatible_requirement_count +
  self.unresolved_requirement_count &&
  self.issue_count == self.issues.length() &&
  self.bindings.all(binding => binding_valid(self, binding)) &&
  self.requirements.all(requirement => requirement_valid(self, requirement)) &&
  self.issues.all(issue => issue_valid(issue)) &&
  arrays_are_sorted(self) &&
  !self.registry_source_verified &&
  !self.provider_runtime_verified &&
  !self.capability_observed &&
  !self.capability_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
pub fn assess_object_contract_capabilities(
  project : @project.IsoProject,
  catalog? : ObjectContractAssetCatalog = default_object_contract_asset_catalog(),
) -> ObjectContractCapabilityAssessment {
  let issues : Array[ObjectContractCapabilityIssue] = []
  let bindings : Array[ObjectContractAssetBindingAssessment] = []
  let requirements : Array[ObjectContractCapabilityRequirement] = []
  let applications = project.applications.copy()
  applications.sort_by((left, right) => {
    application_key(left).compare(application_key(right))
  })
  for application in applications {
    let asset_ids = application.object_set_assets.copy()
    asset_ids.sort_by((left, right) => left.compare(right))
    for asset_id in unique_strings(asset_ids) {
      let binding_target = binding_target_id(application, asset_id)
      if count_string(asset_ids, asset_id) > 1 {
        push_issue(
          issues,
          code="duplicate-object-set-binding",
          target_kind="object-set-binding",
          target_id=binding_target,
          message="application references the same ObjectContractSet asset more than once",
        )
        bindings.push(unresolved_binding(application, asset_id))
        continue
      }
      match resolve_project_asset(project, asset_id) {
        ProjectAssetMissing => {
          push_issue(
            issues,
            code="missing-object-set-asset",
            target_kind="object-set-binding",
            target_id=binding_target,
            message="application ObjectContractSet asset is not declared by the project",
          )
          bindings.push(unresolved_binding(application, asset_id))
        }
        ProjectAssetAmbiguous => {
          push_issue(
            issues,
            code="ambiguous-object-set-asset",
            target_kind="object-set-binding",
            target_id=binding_target,
            message="application ObjectContractSet asset id resolves to multiple project assets",
          )
          bindings.push(unresolved_binding(application, asset_id))
        }
        ProjectAssetFound(asset) => {
          if asset.kind != @project.ObjectContractSet {
            push_issue(
              issues,
              code="object-set-asset-kind-mismatch",
              target_kind="object-set-binding",
              target_id=binding_target,
              message="application object_set_assets entry must reference ObjectContractSet",
            )
            bindings.push(unresolved_binding_with_asset(application, asset))
            continue
          }
          match catalog.resolve(asset.package_id, asset.symbol) {
            RegistryMissing => {
              push_issue(
                issues,
                code="unresolved-object-contract-registry",
                target_kind="object-set-binding",
                target_id=binding_target,
                message="no explicit Object Contract catalog entry matches package and symbol",
              )
              bindings.push(unresolved_binding_with_asset(application, asset))
            }
            RegistryAmbiguous => {
              push_issue(
                issues,
                code="ambiguous-object-contract-registry",
                target_kind="object-set-binding",
                target_id=binding_target,
                message="multiple Object Contract catalog entries match package and symbol",
              )
              bindings.push(unresolved_binding_with_asset(application, asset))
            }
            RegistryResolved(registry) => {
              let registry_lint = registry.lint()
              if registry.objects.is_empty() || !registry_lint.passes() {
                push_issue(
                  issues,
                  code="invalid-object-contract-registry",
                  target_kind="object-set-binding",
                  target_id=binding_target,
                  message="resolved Object Contract registry must be non-empty and lint-clean",
                )
                bindings.push(unresolved_binding_with_asset(application, asset))
                continue
              }
              let objects = registry.objects.copy()
              objects.sort_by((left, right) => {
                object_key(left).compare(object_key(right))
              })
              for object in objects {
                requirements.push(
                  build_requirement(project, application, asset, object, issues),
                )
              }
              bindings.push({
                application_id: application.id,
                device_id: application.device_id,
                asset_id: asset.id,
                package_id: asset.package_id,
                symbol: asset.symbol,
                status: "resolved",
                object_count: objects.length(),
                requirement_count: objects.length(),
                issue_count: 0,
              })
            }
          }
        }
      }
    }
  }
  issues.sort_by((left, right) => issue_key(left).compare(issue_key(right)))
  let bindings = bindings.map(binding => {
    let target = binding_target_from_values(
      binding.application_id,
      binding.device_id,
      binding.asset_id,
    )
    let count = target_issue_count(issues, "object-set-binding", target)
    { ..binding, status: binding_status(issues, target), issue_count: count }
  })
  bindings.sort_by((left, right) => {
    binding_key(left).compare(binding_key(right))
  })
  let requirements = requirements.map(requirement => {
    let target = requirement_target_id(requirement)
    let count = target_issue_count(issues, "object-requirement", target)
    {
      ..requirement,
      status: requirement_status(issues, target),
      issue_count: count,
    }
  })
  requirements.sort_by((left, right) => {
    requirement_key(left).compare(requirement_key(right))
  })
  let status = if issues.is_empty() { "valid" } else { "invalid" }
  {
    project_id: project.id,
    status,
    declaration_checked: true,
    object_set_binding_count: bindings.length(),
    resolved_registry_count: bindings
    .filter(binding => binding.status == "resolved")
    .length(),
    unresolved_registry_count: bindings
    .filter(binding => binding.status != "resolved")
    .length(),
    requirement_count: requirements.length(),
    bounded_requirement_count: requirements
    .filter(requirement => requirement.requires_bounded_delay)
    .length(),
    physical_clock_requirement_count: requirements
    .filter(requirement => requirement.requires_physical_clock)
    .length(),
    compatible_requirement_count: requirements
    .filter(requirement => requirement.status == "compatible")
    .length(),
    incompatible_requirement_count: requirements
    .filter(requirement => requirement.status == "incompatible")
    .length(),
    unresolved_requirement_count: requirements
    .filter(requirement => requirement.status == "unresolved")
    .length(),
    issue_count: issues.length(),
    registry_source_verified: false,
    provider_runtime_verified: false,
    capability_observed: false,
    capability_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    bindings,
    requirements,
    issues,
  }
}

///|
fn build_requirement(
  project : @project.IsoProject,
  application : @project.Application,
  asset : @project.ProjectAssetRef,
  object : @contract.ObjectContract,
  issues : Array[ObjectContractCapabilityIssue],
) -> ObjectContractCapabilityRequirement {
  let requires_bounded_delay = positive(object.timing.max_age_ns) ||
    positive(object.timing.deadline_ns)
  let requires_physical_clock = object.timing.clock_requirement ==
    @contract.PhysicalClock
  let target = requirement_target_from_values(
    application.id,
    application.device_id,
    asset.id,
    object.id,
  )
  let mut capability_declared = false
  let mut bounded_delay = false
  let mut clock_sync = "missing"
  match resolve_device(project, application.device_id) {
    DeviceMissing =>
      push_issue(
        issues,
        code="missing-object-requirement-device",
        target_kind="object-requirement",
        target_id=target,
        message="Object Contract requirement device is not declared by the project",
      )
    DeviceAmbiguous =>
      push_issue(
        issues,
        code="ambiguous-object-requirement-device",
        target_kind="object-requirement",
        target_id=target,
        message="Object Contract requirement device id resolves to multiple devices",
      )
    DeviceFound(device) =>
      match device.capabilities {
        None =>
          push_issue(
            issues,
            code="missing-object-requirement-capability",
            target_kind="object-requirement",
            target_id=target,
            message="Object Contract requirement device has no capability vector",
          )
        Some(capability) => {
          capability_declared = true
          bounded_delay = capability.bounded_delay
          clock_sync = capability.clock_sync.label()
          if requires_bounded_delay && !capability.bounded_delay {
            push_issue(
              issues,
              code="object-bounded-timing-on-unbounded-link",
              target_kind="object-requirement",
              target_id=target,
              message="positive max_age_ns or deadline_ns requires bounded delay",
            )
          }
          if requires_physical_clock && !capability.absolute_time_allowed() {
            push_issue(
              issues,
              code="object-physical-clock-without-physical-sync",
              target_kind="object-requirement",
              target_id=target,
              message="physical Object Contract clock requires physical link clock sync",
            )
          }
        }
      }
  }
  {
    application_id: application.id,
    device_id: application.device_id,
    asset_id: asset.id,
    package_id: asset.package_id,
    symbol: asset.symbol,
    object_id: object.id,
    object_kind: object.kind.label(),
    period_ns: optional_int64_text(object.timing.period_ns),
    max_age_ns: optional_int64_text(object.timing.max_age_ns),
    deadline_ns: optional_int64_text(object.timing.deadline_ns),
    valid_for_ns: optional_int64_text(object.timing.valid_for_ns),
    clock_requirement: object.timing.clock_requirement.label(),
    requires_bounded_delay,
    requires_physical_clock,
    device_capability_declared: capability_declared,
    device_bounded_delay: bounded_delay,
    device_clock_sync: clock_sync,
    status: "pending",
    issue_count: 0,
  }
}

///|
priv enum RegistryResolution {
  RegistryMissing
  RegistryAmbiguous
  RegistryResolved(@contract.ContractRegistry)
}

///|
fn ObjectContractAssetCatalog::resolve(
  self : ObjectContractAssetCatalog,
  package_id : String,
  symbol : String,
) -> RegistryResolution {
  let matches = self.entries.filter(entry => {
    entry.package_id == package_id && entry.symbol == symbol
  })
  if matches.length() == 0 {
    RegistryMissing
  } else if matches.length() > 1 {
    RegistryAmbiguous
  } else {
    RegistryResolved(matches[0].registry.copy())
  }
}

///|
priv enum ProjectAssetResolution {
  ProjectAssetMissing
  ProjectAssetAmbiguous
  ProjectAssetFound(@project.ProjectAssetRef)
}

///|
fn resolve_project_asset(
  project : @project.IsoProject,
  asset_id : String,
) -> ProjectAssetResolution {
  let matches = project.libraries.assets.filter(asset => asset.id == asset_id)
  if matches.length() == 0 {
    ProjectAssetMissing
  } else if matches.length() > 1 {
    ProjectAssetAmbiguous
  } else {
    ProjectAssetFound(matches[0])
  }
}

///|
priv enum DeviceResolution {
  DeviceMissing
  DeviceAmbiguous
  DeviceFound(@project.DeviceNode)
}

///|
fn resolve_device(
  project : @project.IsoProject,
  device_id : String,
) -> DeviceResolution {
  let matches = project.device_tree.devices.filter(device => {
    device.id == device_id
  })
  if matches.length() == 0 {
    DeviceMissing
  } else if matches.length() > 1 {
    DeviceAmbiguous
  } else {
    DeviceFound(matches[0])
  }
}

///|
fn unresolved_binding(
  application : @project.Application,
  asset_id : String,
) -> ObjectContractAssetBindingAssessment {
  {
    application_id: application.id,
    device_id: application.device_id,
    asset_id,
    package_id: "",
    symbol: "",
    status: "pending",
    object_count: 0,
    requirement_count: 0,
    issue_count: 0,
  }
}

///|
fn unresolved_binding_with_asset(
  application : @project.Application,
  asset : @project.ProjectAssetRef,
) -> ObjectContractAssetBindingAssessment {
  {
    application_id: application.id,
    device_id: application.device_id,
    asset_id: asset.id,
    package_id: asset.package_id,
    symbol: asset.symbol,
    status: "pending",
    object_count: 0,
    requirement_count: 0,
    issue_count: 0,
  }
}

///|
fn binding_valid(
  assessment : ObjectContractCapabilityAssessment,
  binding : ObjectContractAssetBindingAssessment,
) -> Bool {
  let target = binding_target_from_values(
    binding.application_id,
    binding.device_id,
    binding.asset_id,
  )
  let linked_requirements = assessment.requirements.filter(requirement => {
    requirement.application_id == binding.application_id &&
    requirement.device_id == binding.device_id &&
    requirement.asset_id == binding.asset_id &&
    requirement.package_id == binding.package_id &&
    requirement.symbol == binding.symbol
  })
  binding.issue_count ==
  target_issue_count(assessment.issues, "object-set-binding", target) &&
  binding.status == binding_status(assessment.issues, target) &&
  binding.object_count >= 0 &&
  binding.requirement_count == linked_requirements.length() &&
  binding.object_count == binding.requirement_count &&
  (if binding.status == "resolved" {
    binding.package_id.length() > 0 &&
    binding.symbol.length() > 0 &&
    binding.object_count > 0 &&
    binding.issue_count == 0
  } else {
    binding.object_count == 0 &&
    binding.requirement_count == 0 &&
    binding.issue_count > 0
  })
}

///|
fn requirement_valid(
  assessment : ObjectContractCapabilityAssessment,
  requirement : ObjectContractCapabilityRequirement,
) -> Bool {
  let target = requirement_target_id(requirement)
  let issue_count = target_issue_count(
    assessment.issues,
    "object-requirement",
    target,
  )
  requirement.issue_count == issue_count &&
  requirement.status == requirement_status(assessment.issues, target) &&
  valid_optional_positive_int64(requirement.period_ns) &&
  valid_optional_positive_int64(requirement.max_age_ns) &&
  valid_optional_positive_int64(requirement.deadline_ns) &&
  valid_optional_positive_int64(requirement.valid_for_ns) &&
  requirement.requires_bounded_delay ==
  (
    positive_decimal(requirement.max_age_ns) ||
    positive_decimal(requirement.deadline_ns)
  ) &&
  requirement.requires_physical_clock ==
  (requirement.clock_requirement == "physical") &&
  (
    requirement.clock_requirement == "any" ||
    requirement.clock_requirement == "physical"
  ) &&
  (if requirement.device_capability_declared {
    requirement.device_clock_sync == "none" ||
    requirement.device_clock_sync == "causal" ||
    requirement.device_clock_sync == "windowed" ||
    requirement.device_clock_sync == "physical"
  } else {
    !requirement.device_bounded_delay &&
    requirement.device_clock_sync == "missing"
  })
}

///|
fn issue_valid(issue : ObjectContractCapabilityIssue) -> Bool {
  issue.severity == "error" &&
  valid_issue_code(issue.code) &&
  (
    issue.target_kind == "object-set-binding" ||
    issue.target_kind == "object-requirement"
  ) &&
  issue.target_id.length() > 0 &&
  issue.message.length() > 0
}

///|
fn valid_issue_code(code : String) -> Bool {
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
  code == "object-physical-clock-without-physical-sync"
}

///|
fn binding_status(
  issues : ArrayView[ObjectContractCapabilityIssue],
  target : String,
) -> String {
  for issue in issues {
    if issue.target_kind == "object-set-binding" && issue.target_id == target {
      return issue.code
    }
  }
  "resolved"
}

///|
fn requirement_status(
  issues : ArrayView[ObjectContractCapabilityIssue],
  target : String,
) -> String {
  let linked = issues.filter(issue => {
    issue.target_kind == "object-requirement" && issue.target_id == target
  })
  if linked.is_empty() {
    "compatible"
  } else if linked.any(issue => {
      issue.code == "object-bounded-timing-on-unbounded-link" ||
      issue.code == "object-physical-clock-without-physical-sync"
    }) {
    "incompatible"
  } else {
    "unresolved"
  }
}

///|
fn target_issue_count(
  issues : ArrayView[ObjectContractCapabilityIssue],
  target_kind : String,
  target_id : String,
) -> Int {
  issues
  .filter(issue => {
    issue.target_kind == target_kind && issue.target_id == target_id
  })
  .length()
}

///|
fn push_issue(
  issues : Array[ObjectContractCapabilityIssue],
  code~ : String,
  target_kind~ : String,
  target_id~ : String,
  message~ : String,
) -> Unit {
  issues.push({ severity: "error", code, target_kind, target_id, message })
}

///|
fn arrays_are_sorted(assessment : ObjectContractCapabilityAssessment) -> Bool {
  sorted_by(assessment.bindings, binding_key) &&
  sorted_by(assessment.requirements, requirement_key) &&
  sorted_by(assessment.issues, issue_key)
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
fn application_key(application : @project.Application) -> String {
  key_part(application.id) +
  key_part(application.device_id) +
  key_part(sorted_strings_key(application.object_set_assets)) +
  key_part(sorted_strings_key(application.task_ids))
}

///|
fn object_key(object : @contract.ObjectContract) -> String {
  key_part(object.id) +
  key_part(object.kind.label()) +
  key_part(object.schema.label()) +
  key_part(optional_int64_text(object.timing.period_ns)) +
  key_part(optional_int64_text(object.timing.max_age_ns)) +
  key_part(optional_int64_text(object.timing.deadline_ns)) +
  key_part(optional_int64_text(object.timing.valid_for_ns)) +
  key_part(object.timing.clock_requirement.label())
}

///|
fn binding_key(binding : ObjectContractAssetBindingAssessment) -> String {
  key_part(binding.application_id) +
  key_part(binding.device_id) +
  key_part(binding.asset_id) +
  key_part(binding.package_id) +
  key_part(binding.symbol) +
  key_part(binding.status) +
  key_part(binding.object_count.to_string()) +
  key_part(binding.requirement_count.to_string())
}

///|
fn requirement_key(requirement : ObjectContractCapabilityRequirement) -> String {
  key_part(requirement.application_id) +
  key_part(requirement.device_id) +
  key_part(requirement.asset_id) +
  key_part(requirement.package_id) +
  key_part(requirement.symbol) +
  key_part(requirement.object_id) +
  key_part(requirement.object_kind) +
  key_part(requirement.period_ns) +
  key_part(requirement.max_age_ns) +
  key_part(requirement.deadline_ns) +
  key_part(requirement.valid_for_ns) +
  key_part(requirement.clock_requirement) +
  key_part(bool_text(requirement.requires_bounded_delay)) +
  key_part(bool_text(requirement.requires_physical_clock)) +
  key_part(bool_text(requirement.device_capability_declared)) +
  key_part(bool_text(requirement.device_bounded_delay)) +
  key_part(requirement.device_clock_sync) +
  key_part(requirement.status)
}

///|
fn issue_key(issue : ObjectContractCapabilityIssue) -> String {
  key_part(issue.code) +
  key_part(issue.target_kind) +
  key_part(issue.target_id) +
  key_part(issue.message)
}

///|
fn binding_target_id(
  application : @project.Application,
  asset_id : String,
) -> String {
  binding_target_from_values(application.id, application.device_id, asset_id)
}

///|
fn binding_target_from_values(
  application_id : String,
  device_id : String,
  asset_id : String,
) -> String {
  key_part(display_id(application_id)) +
  key_part(display_id(device_id)) +
  key_part(display_id(asset_id))
}

///|
fn requirement_target_id(
  requirement : ObjectContractCapabilityRequirement,
) -> String {
  requirement_target_from_values(
    requirement.application_id,
    requirement.device_id,
    requirement.asset_id,
    requirement.object_id,
  )
}

///|
fn requirement_target_from_values(
  application_id : String,
  device_id : String,
  asset_id : String,
  object_id : String,
) -> String {
  binding_target_from_values(application_id, device_id, asset_id) +
  key_part(display_id(object_id))
}

///|
fn key_part(value : String) -> String {
  value.length().to_string() + ":" + value + "|"
}

///|
fn optional_int64_text(value : Int64?) -> String {
  match value {
    Some(number) => number.to_string()
    None => ""
  }
}

///|
fn positive(value : Int64?) -> Bool {
  match value {
    Some(number) => number > 0L
    None => false
  }
}

///|
fn valid_optional_positive_int64(text : String) -> Bool {
  text.length() == 0 || positive_decimal(text)
}

///|
fn positive_decimal(text : String) -> Bool {
  guard decimal_int64(text) is Some(value) else { return false }
  value > 0L
}

///|
fn decimal_int64(text : String) -> Int64? {
  if text.length() == 0 || text.length() > 19 {
    return None
  }
  for byte in @utf8.encode(text) {
    if byte < b'0' || byte > b'9' {
      return None
    }
  }
  Some(@string.parse_int64(text[:])) catch {
    _ => None
  }
}

///|
fn unique_strings(values : ArrayView[String]) -> Array[String] {
  let out : Array[String] = []
  for value in values {
    if out.is_empty() || out[out.length() - 1] != value {
      out.push(value)
    }
  }
  out
}

///|
fn count_string(values : ArrayView[String], expected : String) -> Int {
  values.filter(value => value == expected).length()
}

///|
fn sorted_strings_key(values : ArrayView[String]) -> String {
  let sorted : Array[String] = []
  for value in values {
    sorted.push(value)
  }
  sorted.sort_by((left, right) => left.compare(right))
  let mut out = ""
  for value in sorted {
    out = out + value.length().to_string() + ":" + value + "|"
  }
  out
}

///|
fn display_id(value : String) -> String {
  if value.length() == 0 {
    "<empty>"
  } else {
    value
  }
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
