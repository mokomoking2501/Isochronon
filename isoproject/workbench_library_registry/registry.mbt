///|
/// Declaration-only inspection of an IsoProject library registry.
///
/// This package checks project-owned identifiers, paths and bindings. It does
/// not inspect moon.work/moon.mod, load providers or verify exported symbols.

///|
pub(all) struct WorkbenchLibraryRegistryIssue {
  severity : String
  code : String
  target_kind : String
  target_id : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchLibraryUsageResource {
  application_id : String
  binding_kind : String
  asset_id : String
  matching_asset_count : Int
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchLibraryAssetResource {
  id : String
  kind : String
  package_id : String
  symbol : String
  source_path : String
  provider_slot : String?
  application_ids : Array[String]
  provider_device_ids : Array[String]
  usage_count : Int
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProviderSlotResource {
  id : String
  provider_id : String
  device_ids : Array[String]
  asset_ids : Array[String]
  adapter_binding_ids : Array[String]
  usage_count : Int
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolAdapterBindingDeclarationResource {
  id : String
  application_id : String
  protocol_asset_id : String
  provider_slot_id : String
  manifest_id : String
  trace_source_id : String
  manifest_digest : String
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchLibraryPackageResource {
  package_id : String
  asset_count : Int
  application_usage_count : Int
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchLibraryRegistryResource {
  schema : String
  status : String
  source : String
  project_id : String
  project_revision : Int
  declaration_checked : Bool
  declaration_valid : Bool
  package_count : Int
  asset_count : Int
  valid_asset_count : Int
  invalid_asset_count : Int
  warning_asset_count : Int
  provider_slot_count : Int
  valid_provider_slot_count : Int
  invalid_provider_slot_count : Int
  warning_provider_slot_count : Int
  protocol_adapter_binding_count : Int
  valid_protocol_adapter_binding_count : Int
  invalid_protocol_adapter_binding_count : Int
  application_usage_count : Int
  valid_application_usage_count : Int
  invalid_application_usage_count : Int
  unused_asset_count : Int
  unused_provider_slot_count : Int
  manifest_bundle_status : String
  workbench_composition_generation : Int
  manifest_bundle_catalog_digest : String
  manifest_bundle_resolution_digest : String
  manifest_bundle_asset_count : Int
  selected_manifest_bundle_asset_count : Int
  manifest_bundle_selection_count : Int
  manifest_bundle_total_issue_count : Int
  issue_count : Int
  error_count : Int
  warning_count : Int
  workspace_package_verified : Bool
  symbol_link_verified : Bool
  provider_runtime_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  packages : Array[WorkbenchLibraryPackageResource]
  assets : Array[WorkbenchLibraryAssetResource]
  provider_slots : Array[WorkbenchProviderSlotResource]
  protocol_adapter_bindings : Array[
    WorkbenchProtocolAdapterBindingDeclarationResource,
  ]
  manifest_bundle_assets : Array[
    @protocol_monitor.WorkbenchProtocolAdapterManifestBundleAssetResource,
  ]
  manifest_bundle_selections : Array[
    @protocol_monitor.WorkbenchProtocolAdapterManifestBundleSelectionResource,
  ]
  manifest_bundle_issues : Array[
    @protocol_monitor.WorkbenchProtocolAdapterManifestBundleIssue,
  ]
  application_usages : Array[WorkbenchLibraryUsageResource]
  issues : Array[WorkbenchLibraryRegistryIssue]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchLibraryRegistryResource::to_json_text(
  self : WorkbenchLibraryRegistryResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchLibraryRegistryResource::passes_no_live_boundary(
  self : WorkbenchLibraryRegistryResource,
) -> Bool {
  self.schema == @shared.ProjectLibraries.response_schema() &&
  self.source == "isoproject.library-registry-declaration" &&
  self.project_id.length() > 0 &&
  self.project_revision > 0 &&
  self.declaration_checked &&
  self.declaration_valid == (self.error_count == 0) &&
  self.status == registry_status(self.error_count, self.warning_count) &&
  self.package_count == self.packages.length() &&
  self.asset_count == self.assets.length() &&
  self.asset_count ==
  self.valid_asset_count + self.invalid_asset_count + self.warning_asset_count &&
  self.provider_slot_count == self.provider_slots.length() &&
  self.provider_slot_count ==
  self.valid_provider_slot_count +
  self.invalid_provider_slot_count +
  self.warning_provider_slot_count &&
  self.protocol_adapter_binding_count == self.protocol_adapter_bindings.length() &&
  self.protocol_adapter_binding_count ==
  self.valid_protocol_adapter_binding_count +
  self.invalid_protocol_adapter_binding_count &&
  self.application_usage_count == self.application_usages.length() &&
  self.application_usage_count ==
  self.valid_application_usage_count + self.invalid_application_usage_count &&
  self.unused_asset_count ==
  self.assets.filter(asset => asset.usage_count == 0).length() &&
  self.unused_provider_slot_count ==
  self.provider_slots.filter(slot => slot.usage_count == 0).length() &&
  (if self.manifest_bundle_status == "unavailable" {
    self.workbench_composition_generation == 0 &&
    self.manifest_bundle_catalog_digest.is_empty() &&
    self.manifest_bundle_resolution_digest.is_empty() &&
    self.manifest_bundle_asset_count == 0 &&
    self.selected_manifest_bundle_asset_count == 0 &&
    self.manifest_bundle_selection_count == 0 &&
    self.manifest_bundle_total_issue_count == 0 &&
    self.manifest_bundle_assets.is_empty() &&
    self.manifest_bundle_selections.is_empty() &&
    self.manifest_bundle_issues.is_empty()
  } else {
    (
      self.manifest_bundle_status == "valid" ||
      self.manifest_bundle_status == "invalid"
    ) &&
    self.workbench_composition_generation > 0 &&
    self.manifest_bundle_catalog_digest.length() > 0 &&
    self.manifest_bundle_resolution_digest.length() > 0 &&
    self.manifest_bundle_asset_count == self.manifest_bundle_assets.length() &&
    self.selected_manifest_bundle_asset_count ==
    self.manifest_bundle_assets.filter(asset => asset.selected).length() &&
    self.manifest_bundle_selection_count ==
    self.manifest_bundle_selections.length() &&
    self.manifest_bundle_total_issue_count >=
    self.manifest_bundle_issues.length()
  }) &&
  self.issue_count == self.issues.length() &&
  self.error_count ==
  self.issues.filter(issue => issue.severity == "error").length() &&
  self.warning_count ==
  self.issues.filter(issue => issue.severity == "warning").length() &&
  self.issues.all(issue => {
    (issue.severity == "error" || issue.severity == "warning") &&
    issue.code.length() > 0 &&
    issue.target_kind.length() > 0 &&
    issue.target_id.length() > 0 &&
    issue.message.length() > 0
  }) &&
  self.assets.all(asset => {
    asset.usage_count ==
    asset.application_ids.length() + asset.provider_device_ids.length() &&
    asset.issue_count == target_issue_count(self.issues, "asset", asset.id) &&
    asset.status == target_status(self.issues, "asset", asset.id)
  }) &&
  self.provider_slots.all(slot => {
    slot.usage_count ==
    slot.device_ids.length() +
    slot.asset_ids.length() +
    slot.adapter_binding_ids.length() &&
    slot.issue_count ==
    target_issue_count(self.issues, "provider-slot", slot.id) &&
    slot.status == target_status(self.issues, "provider-slot", slot.id)
  }) &&
  self.protocol_adapter_bindings.all(binding => {
    let expected_status = if target_has_error(
        self.issues,
        "protocol-adapter-binding",
        binding.id,
      ) {
      "invalid"
    } else {
      "valid"
    }
    binding.id.length() > 0 &&
    binding.application_id.length() > 0 &&
    binding.protocol_asset_id.length() > 0 &&
    binding.provider_slot_id.length() > 0 &&
    binding.manifest_id.length() > 0 &&
    binding.trace_source_id.length() > 0 &&
    binding.manifest_digest.length() > 0 &&
    binding.issue_count ==
    target_issue_count(self.issues, "protocol-adapter-binding", binding.id) &&
    binding.status == expected_status
  }) &&
  self.application_usages.all(usage => {
    let expected_status = if target_has_error(
        self.issues,
        "application-usage",
        usage_resource_target_id(usage),
      ) {
      "invalid"
    } else {
      "valid"
    }
    usage.matching_asset_count >= 0 &&
    usage.issue_count ==
    target_issue_count(
      self.issues,
      "application-usage",
      usage_resource_target_id(usage),
    ) &&
    usage.status == expected_status
  }) &&
  self.packages.all(item => package_resource_matches(self, item)) &&
  package_ids_are_unique(self.packages) &&
  issues_are_unique(self.issues) &&
  arrays_are_sorted(self) &&
  !self.workspace_package_verified &&
  !self.symbol_link_verified &&
  !self.provider_runtime_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
pub fn workbench_library_registry_resource(
  project : @project.IsoProject,
  project_revision : Int,
  manifest_bundle? : @protocol_monitor.WorkbenchProtocolAdapterManifestBundleAssessment? = None,
) -> WorkbenchLibraryRegistryResource {
  let declarations = sorted_declarations(project)
  let usages = application_usages(project, declarations.assets)
  let issues : Array[WorkbenchLibraryRegistryIssue] = []
  append_registry_issues(project, declarations, usages, issues)
  issues.sort_by((left, right) => issue_key(left).compare(issue_key(right)))
  let assets = declarations.assets.map(asset => {
    let application_ids = usage_applications(usages, asset.id)
    let provider_device_ids = asset_provider_device_ids(project, asset)
    let issue_count = target_issue_count(issues, "asset", asset.id)
    let status = target_status(issues, "asset", asset.id)
    {
      id: asset.id,
      kind: asset.kind.label(),
      package_id: asset.package_id,
      symbol: asset.symbol,
      source_path: asset.source_path,
      provider_slot: asset.provider_slot,
      application_ids,
      provider_device_ids,
      usage_count: application_ids.length() + provider_device_ids.length(),
      status,
      issue_count,
    }
  })
  let provider_slots = declarations.provider_slots.map(slot => {
    let device_ids = provider_device_ids(project, slot.id)
    let asset_ids = provider_asset_ids(declarations.assets, slot.id)
    let adapter_binding_ids = provider_adapter_binding_ids(
      declarations.protocol_adapter_bindings,
      slot.id,
    )
    let issue_count = target_issue_count(issues, "provider-slot", slot.id)
    let status = target_status(issues, "provider-slot", slot.id)
    {
      id: slot.id,
      provider_id: slot.provider_id,
      device_ids,
      asset_ids,
      adapter_binding_ids,
      usage_count: device_ids.length() +
      asset_ids.length() +
      adapter_binding_ids.length(),
      status,
      issue_count,
    }
  })
  let protocol_adapter_bindings = declarations.protocol_adapter_bindings.map(binding => {
    let id = if binding.id.is_empty() {
      "<empty-protocol-adapter-binding>"
    } else {
      binding.id
    }
    let issue_count = target_issue_count(issues, "protocol-adapter-binding", id)
    {
      id,
      application_id: display_declaration_value(
        binding.application_id,
        "empty-application",
      ),
      protocol_asset_id: display_declaration_value(
        binding.protocol_asset_id,
        "empty-protocol-asset",
      ),
      provider_slot_id: display_declaration_value(
        binding.provider_slot_id,
        "empty-provider-slot",
      ),
      manifest_id: display_declaration_value(
        binding.manifest_id,
        "empty-manifest",
      ),
      trace_source_id: display_declaration_value(
        binding.trace_source_id,
        "empty-source-adapter",
      ),
      manifest_digest: display_declaration_value(
        binding.manifest_digest,
        "empty-manifest-digest",
      ),
      status: if target_has_error(issues, "protocol-adapter-binding", id) {
        "invalid"
      } else {
        "valid"
      },
      issue_count,
    }
  })
  protocol_adapter_bindings.sort_by((left, right) => {
    protocol_adapter_binding_resource_key(left).compare(
      protocol_adapter_binding_resource_key(right),
    )
  })
  let usage_resources = usages.map(usage => {
    let target_id = usage_target_id(usage)
    let issue_count = target_issue_count(issues, "application-usage", target_id)
    {
      application_id: usage.application_id,
      binding_kind: usage.binding_kind,
      asset_id: usage.asset_id,
      matching_asset_count: usage.matching_asset_count,
      status: if target_has_error(issues, "application-usage", target_id) {
        "invalid"
      } else {
        "valid"
      },
      issue_count,
    }
  })
  let package_ids = declared_package_ids(declarations.assets)
  let packages = package_ids.map(package_id => {
    package_resource(package_id, assets, usage_resources)
  })
  let error_count = issues.filter(issue => issue.severity == "error").length()
  let warning_count = issues
    .filter(issue => issue.severity == "warning")
    .length()
  let manifest_bundle_status = match manifest_bundle {
    Some(value) => value.status
    None => "unavailable"
  }
  let workbench_composition_generation = match manifest_bundle {
    Some(value) => value.workbench_composition_generation
    None => 0
  }
  let manifest_bundle_catalog_digest = match manifest_bundle {
    Some(value) => value.catalog_digest
    None => ""
  }
  let manifest_bundle_resolution_digest = match manifest_bundle {
    Some(value) => value.resolution_digest
    None => ""
  }
  let manifest_bundle_assets = match manifest_bundle {
    Some(value) => value.assets.map(asset => asset.copy())
    None => []
  }
  let manifest_bundle_selections = match manifest_bundle {
    Some(value) => value.selections.copy()
    None => []
  }
  let manifest_bundle_issues = match manifest_bundle {
    Some(value) => value.issues.copy()
    None => []
  }
  let manifest_bundle_total_issue_count = match manifest_bundle {
    Some(value) => value.total_issue_count
    None => 0
  }
  {
    schema: @shared.ProjectLibraries.response_schema(),
    status: registry_status(error_count, warning_count),
    source: "isoproject.library-registry-declaration",
    project_id: project.id,
    project_revision,
    declaration_checked: true,
    declaration_valid: error_count == 0,
    package_count: packages.length(),
    asset_count: assets.length(),
    valid_asset_count: assets.filter(asset => asset.status == "valid").length(),
    invalid_asset_count: assets
    .filter(asset => asset.status == "invalid")
    .length(),
    warning_asset_count: assets
    .filter(asset => asset.status == "warning")
    .length(),
    provider_slot_count: provider_slots.length(),
    valid_provider_slot_count: provider_slots
    .filter(slot => slot.status == "valid")
    .length(),
    invalid_provider_slot_count: provider_slots
    .filter(slot => slot.status == "invalid")
    .length(),
    warning_provider_slot_count: provider_slots
    .filter(slot => slot.status == "warning")
    .length(),
    protocol_adapter_binding_count: protocol_adapter_bindings.length(),
    valid_protocol_adapter_binding_count: protocol_adapter_bindings
    .filter(binding => binding.status == "valid")
    .length(),
    invalid_protocol_adapter_binding_count: protocol_adapter_bindings
    .filter(binding => binding.status == "invalid")
    .length(),
    application_usage_count: usage_resources.length(),
    valid_application_usage_count: usage_resources
    .filter(usage => usage.status == "valid")
    .length(),
    invalid_application_usage_count: usage_resources
    .filter(usage => usage.status == "invalid")
    .length(),
    unused_asset_count: assets.filter(asset => asset.usage_count == 0).length(),
    unused_provider_slot_count: provider_slots
    .filter(slot => slot.usage_count == 0)
    .length(),
    manifest_bundle_status,
    workbench_composition_generation,
    manifest_bundle_catalog_digest,
    manifest_bundle_resolution_digest,
    manifest_bundle_asset_count: manifest_bundle_assets.length(),
    selected_manifest_bundle_asset_count: manifest_bundle_assets
    .filter(asset => asset.selected)
    .length(),
    manifest_bundle_selection_count: manifest_bundle_selections.length(),
    manifest_bundle_total_issue_count,
    issue_count: issues.length(),
    error_count,
    warning_count,
    workspace_package_verified: false,
    symbol_link_verified: false,
    provider_runtime_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    packages,
    assets,
    provider_slots,
    protocol_adapter_bindings,
    manifest_bundle_assets,
    manifest_bundle_selections,
    manifest_bundle_issues,
    application_usages: usage_resources,
    issues,
  }
}

///|
pub fn workbench_library_registry_fixture_resource(
  project_revision : Int,
) -> WorkbenchLibraryRegistryResource {
  workbench_library_registry_resource(
    @project.iso_project_fixture(),
    project_revision,
  )
}

///|
priv struct SortedDeclarations {
  assets : Array[@project.ProjectAssetRef]
  provider_slots : Array[@project.ProviderSlot]
  protocol_adapter_bindings : Array[@project.ProtocolAdapterBinding]
}

///|
priv struct UsageDeclaration {
  application_id : String
  binding_kind : String
  asset_id : String
  matching_asset_count : Int
}

///|
fn sorted_declarations(project : @project.IsoProject) -> SortedDeclarations {
  let assets = project.libraries.assets.copy()
  assets.sort_by((left, right) => asset_key(left).compare(asset_key(right)))
  let provider_slots = project.libraries.provider_slots.copy()
  provider_slots.sort_by((left, right) => {
    provider_key(left).compare(provider_key(right))
  })
  let protocol_adapter_bindings = project.libraries.protocol_adapter_bindings.copy()
  protocol_adapter_bindings.sort_by((left, right) => {
    protocol_adapter_binding_key(left).compare(
      protocol_adapter_binding_key(right),
    )
  })
  { assets, provider_slots, protocol_adapter_bindings }
}

///|
fn application_usages(
  project : @project.IsoProject,
  assets : ArrayView[@project.ProjectAssetRef],
) -> Array[UsageDeclaration] {
  let usages : Array[UsageDeclaration] = []
  let applications = project.applications.copy()
  applications.sort_by((left, right) => left.id.compare(right.id))
  for app in applications {
    append_application_usages(
      usages,
      app.id,
      "object-contract",
      app.object_set_assets,
      assets,
    )
    append_application_usages(
      usages,
      app.id,
      "protocol-contract",
      app.protocol_session_assets,
      assets,
    )
    append_application_usages(
      usages,
      app.id,
      "library",
      app.library_assets,
      assets,
    )
  }
  usages.sort_by((left, right) => usage_key(left).compare(usage_key(right)))
  usages
}

///|
fn append_application_usages(
  usages : Array[UsageDeclaration],
  application_id : String,
  binding_kind : String,
  asset_ids : ArrayView[String],
  assets : ArrayView[@project.ProjectAssetRef],
) -> Unit {
  for asset_id in asset_ids {
    usages.push({
      application_id,
      binding_kind,
      asset_id,
      matching_asset_count: assets
      .filter(asset => asset.id == asset_id)
      .length(),
    })
  }
}

///|
fn append_registry_issues(
  project : @project.IsoProject,
  declarations : SortedDeclarations,
  usages : ArrayView[UsageDeclaration],
  issues : Array[WorkbenchLibraryRegistryIssue],
) -> Unit {
  if declarations.assets.is_empty() {
    push_issue(
      issues,
      severity="error",
      code="missing-library-assets",
      target_kind="registry",
      target_id=project.id,
      message="library registry must declare at least one asset",
    )
  }
  append_duplicate_asset_issues(declarations.assets, issues)
  append_duplicate_provider_issues(declarations.provider_slots, issues)
  for issue in project.protocol_adapter_binding_declaration_issues() {
    push_issue(
      issues,
      severity="error",
      code=issue.code,
      target_kind="protocol-adapter-binding",
      target_id=if issue.target.is_empty() {
        "<empty-protocol-adapter-binding>"
      } else {
        issue.target
      },
      message=issue.message,
    )
  }
  for asset in declarations.assets {
    append_asset_issues(
      project,
      declarations.provider_slots,
      usages,
      asset,
      issues,
    )
  }
  for slot in declarations.provider_slots {
    append_provider_issues(
      project,
      declarations.assets,
      declarations.protocol_adapter_bindings,
      slot,
      issues,
    )
  }
  for index in 0..<usages.length() {
    append_usage_issues(declarations.assets, usages, index, issues)
  }
}

///|
fn append_duplicate_asset_issues(
  assets : ArrayView[@project.ProjectAssetRef],
  issues : Array[WorkbenchLibraryRegistryIssue],
) -> Unit {
  for index in 0..<assets.length() {
    let asset = assets[index]
    if assets[:index].any(previous => previous.id == asset.id) {
      continue
    }
    let count = assets.filter(candidate => candidate.id == asset.id).length()
    if count > 1 {
      push_issue(
        issues,
        severity="error",
        code="duplicate-asset-id",
        target_kind="asset",
        target_id=asset.id,
        message="asset id is declared " + count.to_string() + " times",
      )
    }
  }
}

///|
fn append_duplicate_provider_issues(
  slots : ArrayView[@project.ProviderSlot],
  issues : Array[WorkbenchLibraryRegistryIssue],
) -> Unit {
  for index in 0..<slots.length() {
    let slot = slots[index]
    if !slots[:index].any(previous => previous.id == slot.id) {
      let count = slots.filter(candidate => candidate.id == slot.id).length()
      if count > 1 {
        push_issue(
          issues,
          severity="error",
          code="duplicate-provider-slot-id",
          target_kind="provider-slot",
          target_id=slot.id,
          message="provider slot id is declared " + count.to_string() + " times",
        )
      }
    }
    let provider_count = slots
      .filter(candidate => candidate.provider_id == slot.provider_id)
      .length()
    let provider_issue_already_targets_slot = slots[:index].any(previous => {
      previous.provider_id == slot.provider_id && previous.id == slot.id
    })
    if provider_count > 1 && !provider_issue_already_targets_slot {
      push_issue(
        issues,
        severity="error",
        code="duplicate-provider-id",
        target_kind="provider-slot",
        target_id=slot.id,
        message="provider id is assigned to multiple slots",
      )
    }
  }
}

///|
fn append_asset_issues(
  project : @project.IsoProject,
  slots : ArrayView[@project.ProviderSlot],
  usages : ArrayView[UsageDeclaration],
  asset : @project.ProjectAssetRef,
  issues : Array[WorkbenchLibraryRegistryIssue],
) -> Unit {
  if !valid_identifier(asset.id) {
    asset_error(issues, asset.id, "invalid-asset-id", "asset id is not valid")
  }
  if !valid_package_id(asset.package_id) {
    asset_error(
      issues,
      asset.id,
      "invalid-asset-package-id",
      "asset package id must be owner/name",
    )
  }
  if !valid_symbol(asset.symbol) {
    asset_error(
      issues,
      asset.id,
      "invalid-asset-symbol",
      "asset symbol is not valid",
    )
  }
  if !canonical_relative_path(asset.source_path) {
    asset_error(
      issues,
      asset.id,
      "invalid-asset-source-path",
      "asset source path must be canonical and relative",
    )
  }
  match asset.provider_slot {
    Some(provider_slot) => {
      let matches = slots.filter(slot => slot.id == provider_slot)
      if matches.is_empty() {
        asset_error(
          issues,
          asset.id,
          "missing-asset-provider-slot",
          "asset references an undeclared provider slot",
        )
      } else if matches.length() > 1 {
        asset_error(
          issues,
          asset.id,
          "ambiguous-asset-provider-slot",
          "asset provider slot id is declared more than once",
        )
      }
    }
    None => ()
  }
  let application_ids = usage_applications(usages, asset.id)
  let provider_devices = asset_provider_device_ids(project, asset)
  if application_ids.is_empty() && provider_devices.is_empty() {
    push_issue(
      issues,
      severity="warning",
      code="unused-asset",
      target_kind="asset",
      target_id=asset.id,
      message="asset is not used by an application or provider-bound device",
    )
  }
}

///|
fn append_provider_issues(
  project : @project.IsoProject,
  assets : ArrayView[@project.ProjectAssetRef],
  adapter_bindings : ArrayView[@project.ProtocolAdapterBinding],
  slot : @project.ProviderSlot,
  issues : Array[WorkbenchLibraryRegistryIssue],
) -> Unit {
  if !valid_identifier(slot.id) {
    provider_error(
      issues,
      slot.id,
      "invalid-provider-slot-id",
      "provider slot id is not valid",
    )
  }
  if !valid_provider_id(slot.provider_id) {
    provider_error(
      issues,
      slot.id,
      "invalid-provider-id",
      "provider id is not valid",
    )
  }
  let device_ids = provider_device_ids(project, slot.id)
  let asset_ids = provider_asset_ids(assets, slot.id)
  let adapter_binding_ids = provider_adapter_binding_ids(
    adapter_bindings,
    slot.id,
  )
  if device_ids.is_empty() &&
    asset_ids.is_empty() &&
    adapter_binding_ids.is_empty() {
    push_issue(
      issues,
      severity="warning",
      code="unused-provider-slot",
      target_kind="provider-slot",
      target_id=slot.id,
      message="provider slot is not used by a device, asset or protocol adapter binding",
    )
  }
}

///|
fn append_usage_issues(
  assets : ArrayView[@project.ProjectAssetRef],
  usages : ArrayView[UsageDeclaration],
  index : Int,
  issues : Array[WorkbenchLibraryRegistryIssue],
) -> Unit {
  let usage = usages[index]
  let target_id = usage_target_id(usage)
  if usage.matching_asset_count == 0 {
    usage_error(
      issues, target_id, "missing-application-asset", "application binding references an undeclared asset",
    )
  } else if usage.matching_asset_count > 1 {
    usage_error(
      issues, target_id, "ambiguous-application-asset", "application binding matches duplicate asset declarations",
    )
  } else {
    guard asset_by_id(assets, usage.asset_id) is Some(asset) else { return }
    if !usage_kind_matches_asset(usage.binding_kind, asset.kind) {
      usage_error(
        issues, target_id, "application-asset-kind-mismatch", "application binding kind does not match the asset kind",
      )
    }
  }
  if usages[:index].any(previous => {
      previous.application_id == usage.application_id &&
      previous.binding_kind == usage.binding_kind &&
      previous.asset_id == usage.asset_id
    }) {
    usage_error(
      issues, target_id, "duplicate-application-asset-binding", "application repeats the same asset binding",
    )
  }
}

///|
fn package_resource(
  package_id : String,
  assets : ArrayView[WorkbenchLibraryAssetResource],
  usages : ArrayView[WorkbenchLibraryUsageResource],
) -> WorkbenchLibraryPackageResource {
  let package_assets = assets.filter(asset => asset.package_id == package_id)
  let package_usages = usages.filter(usage => {
    package_assets.any(asset => asset.id == usage.asset_id)
  })
  let invalid = package_assets.any(asset => asset.status == "invalid") ||
    package_usages.any(usage => usage.status == "invalid")
  let warning = package_assets.any(asset => asset.status == "warning")
  {
    package_id,
    asset_count: package_assets.length(),
    application_usage_count: package_usages.length(),
    status: if invalid {
      "invalid"
    } else if warning {
      "warning"
    } else {
      "valid"
    },
    issue_count: package_assets.fold(init=0, fn(count, asset) {
      count + asset.issue_count
    }) +
    package_usages.fold(init=0, fn(count, usage) { count + usage.issue_count }),
  }
}

///|
fn package_resource_matches(
  resource : WorkbenchLibraryRegistryResource,
  item : WorkbenchLibraryPackageResource,
) -> Bool {
  let expected = package_resource(
    item.package_id,
    resource.assets,
    resource.application_usages,
  )
  item == expected
}

///|
fn declared_package_ids(
  assets : ArrayView[@project.ProjectAssetRef],
) -> Array[String] {
  let package_ids : Array[String] = []
  for asset in assets {
    if !package_ids.contains(asset.package_id) {
      package_ids.push(asset.package_id)
    }
  }
  package_ids.sort_by((left, right) => left.compare(right))
  package_ids
}

///|
fn usage_applications(
  usages : ArrayView[UsageDeclaration],
  asset_id : String,
) -> Array[String] {
  let application_ids : Array[String] = []
  for usage in usages {
    if usage.asset_id == asset_id &&
      !application_ids.contains(usage.application_id) {
      application_ids.push(usage.application_id)
    }
  }
  application_ids.sort_by((left, right) => left.compare(right))
  application_ids
}

///|
fn provider_device_ids(
  project : @project.IsoProject,
  provider_slot : String,
) -> Array[String] {
  let device_ids = project.device_tree.devices
    .filter(device => device.provider_slot == provider_slot)
    .map(device => device.id)
  device_ids.sort_by((left, right) => left.compare(right))
  device_ids
}

///|
fn provider_asset_ids(
  assets : ArrayView[@project.ProjectAssetRef],
  provider_slot : String,
) -> Array[String] {
  let asset_ids = assets
    .filter(asset => {
      match asset.provider_slot {
        Some(value) => value == provider_slot
        None => false
      }
    })
    .map(asset => asset.id)
  asset_ids.sort_by((left, right) => left.compare(right))
  asset_ids
}

///|
fn provider_adapter_binding_ids(
  bindings : ArrayView[@project.ProtocolAdapterBinding],
  provider_slot : String,
) -> Array[String] {
  let ids = bindings
    .filter(binding => binding.provider_slot_id == provider_slot)
    .map(binding => binding.id)
  ids.sort_by((left, right) => left.compare(right))
  ids
}

///|
fn asset_provider_device_ids(
  project : @project.IsoProject,
  asset : @project.ProjectAssetRef,
) -> Array[String] {
  match asset.provider_slot {
    Some(provider_slot) => provider_device_ids(project, provider_slot)
    None => []
  }
}

///|
fn target_issue_count(
  issues : ArrayView[WorkbenchLibraryRegistryIssue],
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
fn target_has_error(
  issues : ArrayView[WorkbenchLibraryRegistryIssue],
  target_kind : String,
  target_id : String,
) -> Bool {
  issues.any(issue => {
    issue.target_kind == target_kind &&
    issue.target_id == target_id &&
    issue.severity == "error"
  })
}

///|
fn target_status(
  issues : ArrayView[WorkbenchLibraryRegistryIssue],
  target_kind : String,
  target_id : String,
) -> String {
  if target_has_error(issues, target_kind, target_id) {
    "invalid"
  } else if issues.any(issue => {
      issue.target_kind == target_kind && issue.target_id == target_id
    }) {
    "warning"
  } else {
    "valid"
  }
}

///|
fn registry_status(error_count : Int, warning_count : Int) -> String {
  if error_count > 0 {
    "invalid"
  } else if warning_count > 0 {
    "warning"
  } else {
    "valid"
  }
}

///|
fn usage_kind_matches_asset(
  binding_kind : String,
  asset_kind : @project.ProjectAssetKind,
) -> Bool {
  match binding_kind {
    "object-contract" => asset_kind is @project.ObjectContractSet
    "protocol-contract" => asset_kind is @project.ProtocolContract
    "library" =>
      asset_kind is @project.FieldbusProfile ||
      asset_kind is @project.ProviderHarness ||
      asset_kind is @project.LockwireBackend
    _ => false
  }
}

///|
fn valid_identifier(value : String) -> Bool {
  if value.length() == 0 || value.length() > 128 {
    return false
  }
  for byte in @utf8.encode(value) {
    let alpha = (byte >= b'a' && byte <= b'z') || (byte >= b'A' && byte <= b'Z')
    let digit = byte >= b'0' && byte <= b'9'
    if !alpha && !digit && byte != b'-' && byte != b'_' && byte != b'.' {
      return false
    }
  }
  true
}

///|
fn valid_symbol(value : String) -> Bool {
  value.length() > 0 &&
  value.length() <= 256 &&
  !value.contains("\n") &&
  !value.contains("\r") &&
  value.trim().to_owned() == value
}

///|
fn valid_package_id(value : String) -> Bool {
  let parts = value.split("/").to_array()
  parts.length() == 2 &&
  valid_identifier(parts[0].to_owned()) &&
  valid_identifier(parts[1].to_owned())
}

///|
fn valid_provider_id(value : String) -> Bool {
  if !value.contains("/") {
    return valid_identifier(value)
  }
  let parts = value.split("/").to_array()
  parts.length() >= 2 &&
  parts.length() <= 4 &&
  parts.all(part => valid_identifier(part.to_owned()))
}

///|
fn canonical_relative_path(value : String) -> Bool {
  if value.length() == 0 ||
    value.length() > 512 ||
    value.has_prefix("/") ||
    value.has_suffix("/") ||
    value.contains("\\") ||
    value.contains(":") {
    return false
  }
  let parts = value.split("/").to_array()
  !parts.is_empty() &&
  parts.all(part => {
    let value = part.to_owned()
    value.length() > 0 && value != "." && value != ".."
  })
}

///|
fn arrays_are_sorted(resource : WorkbenchLibraryRegistryResource) -> Bool {
  sorted_by(resource.packages, item => item.package_id) &&
  sorted_by(resource.assets, asset => asset_key_resource(asset)) &&
  sorted_by(resource.provider_slots, slot => provider_key_resource(slot)) &&
  sorted_by(resource.protocol_adapter_bindings, binding => {
    protocol_adapter_binding_resource_key(binding)
  }) &&
  sorted_by(resource.application_usages, usage => usage_key_resource(usage)) &&
  sorted_by(resource.issues, issue => issue_key(issue))
}

///|
fn package_ids_are_unique(
  packages : ArrayView[WorkbenchLibraryPackageResource],
) -> Bool {
  for index in 1..<packages.length() {
    if packages[index - 1].package_id == packages[index].package_id {
      return false
    }
  }
  true
}

///|
fn issues_are_unique(issues : ArrayView[WorkbenchLibraryRegistryIssue]) -> Bool {
  for index in 1..<issues.length() {
    if issues[index - 1] == issues[index] {
      return false
    }
  }
  true
}

///|
fn[T] sorted_by(values : ArrayView[T], key : (T) -> String) -> Bool {
  for index in 1..<values.length() {
    if key(values[index - 1]).compare(key(values[index])) > 0 {
      return false
    }
  }
  true
}

///|
fn asset_by_id(
  assets : ArrayView[@project.ProjectAssetRef],
  asset_id : String,
) -> @project.ProjectAssetRef? {
  for asset in assets {
    if asset.id == asset_id {
      return Some(asset)
    }
  }
  None
}

///|
fn asset_key(asset : @project.ProjectAssetRef) -> String {
  asset.id +
  "\u{1f}" +
  asset.package_id +
  "\u{1f}" +
  asset.symbol +
  "\u{1f}" +
  asset.source_path
}

///|
fn asset_key_resource(asset : WorkbenchLibraryAssetResource) -> String {
  asset.id +
  "\u{1f}" +
  asset.package_id +
  "\u{1f}" +
  asset.symbol +
  "\u{1f}" +
  asset.source_path
}

///|
fn provider_key(slot : @project.ProviderSlot) -> String {
  slot.id + "\u{1f}" + slot.provider_id
}

///|
fn provider_key_resource(slot : WorkbenchProviderSlotResource) -> String {
  slot.id + "\u{1f}" + slot.provider_id
}

///|
fn protocol_adapter_binding_key(
  binding : @project.ProtocolAdapterBinding,
) -> String {
  binding.application_id +
  "\u{1f}" +
  binding.protocol_asset_id +
  "\u{1f}" +
  binding.id
}

///|
fn protocol_adapter_binding_resource_key(
  binding : WorkbenchProtocolAdapterBindingDeclarationResource,
) -> String {
  binding.application_id +
  "\u{1f}" +
  binding.protocol_asset_id +
  "\u{1f}" +
  binding.id
}

///|
fn usage_key(usage : UsageDeclaration) -> String {
  usage.application_id +
  "\u{1f}" +
  usage.binding_kind +
  "\u{1f}" +
  usage.asset_id
}

///|
fn usage_key_resource(usage : WorkbenchLibraryUsageResource) -> String {
  usage.application_id +
  "\u{1f}" +
  usage.binding_kind +
  "\u{1f}" +
  usage.asset_id
}

///|
fn usage_target_id(usage : UsageDeclaration) -> String {
  usage.application_id + " / " + usage.binding_kind + " / " + usage.asset_id
}

///|
fn usage_resource_target_id(usage : WorkbenchLibraryUsageResource) -> String {
  usage.application_id + " / " + usage.binding_kind + " / " + usage.asset_id
}

///|
fn issue_key(issue : WorkbenchLibraryRegistryIssue) -> String {
  issue.severity +
  "\u{1f}" +
  issue.code +
  "\u{1f}" +
  issue.target_kind +
  "\u{1f}" +
  issue.target_id
}

///|
fn display_declaration_value(value : String, placeholder : String) -> String {
  if value.is_empty() {
    "<" + placeholder + ">"
  } else {
    value
  }
}

///|
fn asset_error(
  issues : Array[WorkbenchLibraryRegistryIssue],
  asset_id : String,
  code : String,
  message : String,
) -> Unit {
  push_issue(
    issues,
    severity="error",
    code~,
    target_kind="asset",
    target_id=asset_id,
    message~,
  )
}

///|
fn provider_error(
  issues : Array[WorkbenchLibraryRegistryIssue],
  provider_slot : String,
  code : String,
  message : String,
) -> Unit {
  push_issue(
    issues,
    severity="error",
    code~,
    target_kind="provider-slot",
    target_id=provider_slot,
    message~,
  )
}

///|
fn usage_error(
  issues : Array[WorkbenchLibraryRegistryIssue],
  target_id : String,
  code : String,
  message : String,
) -> Unit {
  push_issue(
    issues,
    severity="error",
    code~,
    target_kind="application-usage",
    target_id~,
    message~,
  )
}

///|
fn push_issue(
  issues : Array[WorkbenchLibraryRegistryIssue],
  severity~ : String,
  code~ : String,
  target_kind~ : String,
  target_id~ : String,
  message~ : String,
) -> Unit {
  let issue = { severity, code, target_kind, target_id, message }
  if !issues.contains(issue) {
    issues.push(issue)
  }
}
