///|
const PROTOCOL_ADAPTER_MANIFEST_BUNDLE_ASSET_CAPACITY : Int = 64

///|
const PROTOCOL_ADAPTER_MANIFEST_ASSET_BYTE_CAPACITY : Int = 65_536

///|
const PROTOCOL_ADAPTER_MANIFEST_BUNDLE_BYTE_CAPACITY : Int = 1_048_576

///|
const PROTOCOL_ADAPTER_MANIFEST_BUNDLE_ISSUE_CAPACITY : Int = 128

///|
pub fn WorkbenchProtocolAdapterManifestBundleCatalog::new(
  workbench_composition_generation? : Int = 1,
) -> WorkbenchProtocolAdapterManifestBundleCatalog {
  { workbench_composition_generation, assets: [] }
}

///|
pub fn WorkbenchProtocolAdapterManifestBundleCatalog::with_asset(
  self : WorkbenchProtocolAdapterManifestBundleCatalog,
  asset : @manifest_asset.ProtocolAdapterManifestAsset,
) -> WorkbenchProtocolAdapterManifestBundleCatalog {
  let assets = self.assets.map(item => item.copy())
  assets.push(asset.copy())
  {
    workbench_composition_generation: self.workbench_composition_generation,
    assets,
  }
}

///|
pub fn WorkbenchProtocolAdapterManifestBundleCatalog::assets(
  self : WorkbenchProtocolAdapterManifestBundleCatalog,
) -> Array[@manifest_asset.ProtocolAdapterManifestAsset] {
  self.assets.map(asset => asset.copy())
}

///|
pub fn WorkbenchProtocolAdapterManifestBundleCatalog::generation(
  self : WorkbenchProtocolAdapterManifestBundleCatalog,
) -> Int {
  self.workbench_composition_generation
}

///|
pub fn workbench_protocol_adapter_manifest_bundle_asset_capacity() -> Int {
  PROTOCOL_ADAPTER_MANIFEST_BUNDLE_ASSET_CAPACITY
}

///|
pub fn workbench_protocol_adapter_manifest_asset_byte_capacity() -> Int {
  PROTOCOL_ADAPTER_MANIFEST_ASSET_BYTE_CAPACITY
}

///|
pub fn workbench_protocol_adapter_manifest_bundle_byte_capacity() -> Int {
  PROTOCOL_ADAPTER_MANIFEST_BUNDLE_BYTE_CAPACITY
}

///|
pub fn workbench_protocol_adapter_manifest_bundle_issue_capacity() -> Int {
  PROTOCOL_ADAPTER_MANIFEST_BUNDLE_ISSUE_CAPACITY
}

///|
pub fn default_workbench_protocol_adapter_manifest_bundle_catalog(
  workbench_composition_generation? : Int = 1,
) -> WorkbenchProtocolAdapterManifestBundleCatalog {
  WorkbenchProtocolAdapterManifestBundleCatalog::new(
    workbench_composition_generation~,
  ).with_asset(@scenario.cia402_protocol_runtime_adapter_manifest_asset())
}

///|
pub fn resolve_workbench_protocol_adapter_manifest_bundle(
  project : @project.IsoProject,
  project_revision? : Int = 1,
  catalog~ : WorkbenchProtocolAdapterManifestBundleCatalog,
) -> WorkbenchProtocolAdapterManifestBundleResolution {
  let assets = catalog.assets()
  assets.sort_by((left, right) => {
    bundle_asset_key(left).compare(bundle_asset_key(right))
  })
  let all_issues : Array[WorkbenchProtocolAdapterManifestBundleIssue] = []
  append_bundle_catalog_issues(catalog.generation(), assets, all_issues)
  let catalog_decode_allowed = all_issues.is_empty()
  let bindings = project.libraries.protocol_adapter_bindings.copy()
  bindings.sort_by((left, right) => {
    bundle_binding_key(left).compare(bundle_binding_key(right))
  })
  let selections : Array[
    WorkbenchProtocolAdapterManifestBundleSelectionResource,
  ] = []
  for binding in bindings {
    let provider_id = bundle_binding_provider_id(project, binding)
    let matches = assets.filter(asset => {
      asset.provider_id == provider_id &&
      asset.manifest_id == binding.manifest_id
    })
    if provider_id.is_empty() {
      push_bundle_issue(
        all_issues,
        code="unresolved-binding-provider-slot",
        binding_id=bundle_display(binding.id, "<empty-binding>"),
        target_kind="provider-slot",
        target_id=bundle_display(
          binding.provider_slot_id,
          "<empty-provider-slot>",
        ),
        message="protocol adapter binding provider slot is missing or ambiguous",
      )
    } else if matches.is_empty() {
      push_bundle_issue(
        all_issues,
        code="missing-bundle-asset",
        binding_id=bundle_display(binding.id, "<empty-binding>"),
        target_kind="provider-manifest-identity",
        target_id=provider_id +
          ":" +
          bundle_display(binding.manifest_id, "<empty-manifest>"),
        message="composition bundle has no exact provider and manifest asset",
      )
    } else if matches.length() > 1 {
      push_bundle_issue(
        all_issues,
        code="ambiguous-bundle-asset",
        binding_id=bundle_display(binding.id, "<empty-binding>"),
        target_kind="provider-manifest-identity",
        target_id=provider_id +
          ":" +
          bundle_display(binding.manifest_id, "<empty-manifest>"),
        message="composition bundle has more than one exact provider and manifest asset",
      )
    } else {
      let asset = matches[0]
      selections.push({
        binding_id: bundle_display(binding.id, "<empty-binding>"),
        provider_slot_id: bundle_display(
          binding.provider_slot_id,
          "<empty-provider-slot>",
        ),
        provider_id,
        manifest_id: binding.manifest_id,
        asset_id: asset.asset_id,
        manifest_source_package_id: asset.source_package_id,
        manifest_source_symbol: asset.source_symbol,
      })
    }
  }
  selections.sort_by((left, right) => {
    bundle_selection_key(left).compare(bundle_selection_key(right))
  })
  let selected_assets : Array[@manifest_asset.ProtocolAdapterManifestAsset] = []
  for selection in selections {
    let matches = assets.filter(asset => asset.asset_id == selection.asset_id)
    guard matches.length() == 1 else { continue }
    let asset = matches[0]
    if !selected_assets.any(item => item.asset_id == asset.asset_id) {
      selected_assets.push(asset.copy())
    }
  }
  selected_assets.sort_by((left, right) => {
    bundle_asset_key(left).compare(bundle_asset_key(right))
  })
  let selected_texts = if catalog_decode_allowed {
    selected_assets.map(asset => asset.text)
  } else {
    []
  }
  let mut registry = WorkbenchProtocolAdapterManifestRegistry::new()
  for text in selected_texts {
    registry = registry.with_manifest_text(text)
  }
  let (parsed_selected, registry_issues) = parse_protocol_adapter_manifest_registry_texts(
    selected_texts,
  )
  if catalog_decode_allowed {
    for index, asset in selected_assets {
      let matches = parsed_selected.filter(item => item.source_index == index)
      if matches.length() == 1 {
        append_selected_asset_content_issues(
          asset,
          matches[0].manifest,
          matches[0].canonical_digest,
          all_issues,
        )
      } else {
        push_bundle_issue(
          all_issues,
          code="selected-bundle-asset-decode-failed",
          asset_id=bundle_display(asset.asset_id, "<empty-asset>"),
          target_kind="bundle-asset",
          target_id=bundle_display(asset.asset_id, "<empty-asset>"),
          message="selected embedded manifest text is not a supported manifest",
        )
      }
    }
  }
  let base_registry_assessment = compile_workbench_protocol_adapter_manifest_registry_from_parsed(
    project, project_revision, selected_texts, parsed_selected, registry_issues,
  )
  append_registry_bundle_issues(base_registry_assessment, all_issues)
  all_issues.sort_by((left, right) => {
    bundle_issue_key(left).compare(bundle_issue_key(right))
  })
  let catalog_digest = bundle_catalog_digest(assets)
  let resolution_digest = bundle_resolution_digest(
    selections,
    base_registry_assessment.registry_digest,
  )
  let registry_assessment = enrich_bundle_registry_assessment(
    base_registry_assessment,
    selections,
    catalog.generation(),
    catalog_digest,
    resolution_digest,
  )
  let retained_issues = all_issues
    .iter()
    .take(PROTOCOL_ADAPTER_MANIFEST_BUNDLE_ISSUE_CAPACITY)
    .collect()
  let asset_resources = assets.map(asset => {
    bundle_asset_resource(
      asset, selections, selected_assets, parsed_selected, all_issues,
    )
  })
  let status = if all_issues.is_empty() && registry_assessment.status == "valid" {
    "valid"
  } else {
    "invalid"
  }
  let assessment = {
    schema: "isoproject.workbench.protocol-adapter-manifest-bundle.v1",
    status,
    project_id: project.id,
    project_revision,
    workbench_composition_generation: catalog.generation(),
    catalog_digest,
    resolution_digest,
    registry_digest: registry_assessment.registry_digest,
    asset_count: asset_resources.length(),
    selected_asset_count: selected_assets.length(),
    selection_count: selections.length(),
    total_byte_count: asset_resources.fold(init=0, (sum, asset) => {
      sum + asset.byte_count
    }),
    total_issue_count: all_issues.length(),
    retained_issue_count: retained_issues.length(),
    dropped_issue_count: all_issues.length() - retained_issues.length(),
    filesystem_read_performed: false,
    dynamic_provider_load_performed: false,
    provider_runtime_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    assets: asset_resources,
    selections,
    issues: retained_issues,
    registry: registry_assessment,
  }
  { assessment, registry }
}

///|
fn enrich_bundle_registry_assessment(
  registry : WorkbenchProtocolAdapterManifestRegistryAssessment,
  selections : ArrayView[
    WorkbenchProtocolAdapterManifestBundleSelectionResource,
  ],
  workbench_composition_generation : Int,
  catalog_digest : String,
  resolution_digest : String,
) -> WorkbenchProtocolAdapterManifestRegistryAssessment {
  let plans = registry.catalog.plans.map(plan => {
    let matches = selections.filter(selection => {
      selection.binding_id == plan.project_binding_id
    })
    if matches.length() == 1 {
      let selection = matches[0]
      {
        ..plan,
        manifest_bundle_asset_id: selection.asset_id,
        manifest_source_package_id: selection.manifest_source_package_id,
        manifest_source_symbol: selection.manifest_source_symbol,
        workbench_composition_generation,
        manifest_bundle_catalog_digest: catalog_digest,
        manifest_bundle_resolution_digest: resolution_digest,
      }
    } else {
      plan.copy()
    }
  })
  let catalog = { ..registry.catalog, plans, }
  { ..registry, catalog, }
}

///|
fn append_bundle_catalog_issues(
  generation : Int,
  assets : ArrayView[@manifest_asset.ProtocolAdapterManifestAsset],
  issues : Array[WorkbenchProtocolAdapterManifestBundleIssue],
) -> Unit {
  if generation <= 0 {
    push_bundle_issue(
      issues,
      code="invalid-composition-generation",
      target_kind="composition",
      target_id=generation.to_string(),
      message="workbench composition generation must be positive",
    )
  }
  if assets.length() > PROTOCOL_ADAPTER_MANIFEST_BUNDLE_ASSET_CAPACITY {
    push_bundle_issue(
      issues,
      code="bundle-asset-capacity-exceeded",
      target_kind="bundle",
      target_id="protocol-adapter-manifests",
      message="composition bundle contains more than 64 manifest assets",
    )
  }
  let mut total_byte_count = 0
  for asset in assets {
    let byte_count = @utf8.encode(asset.text).length()
    total_byte_count += byte_count
    let asset_id = bundle_display(asset.asset_id, "<empty-asset>")
    if asset.asset_id.is_empty() ||
      asset.provider_id.is_empty() ||
      asset.manifest_id.is_empty() ||
      asset.manifest_digest.is_empty() ||
      asset.source_package_id.is_empty() ||
      asset.source_symbol.is_empty() {
      push_bundle_issue(
        issues,
        code="empty-bundle-asset-field",
        asset_id~,
        target_kind="bundle-asset",
        target_id=asset_id,
        message="bundle asset identity, digest and source fields must not be empty",
      )
    }
    if byte_count > PROTOCOL_ADAPTER_MANIFEST_ASSET_BYTE_CAPACITY {
      push_bundle_issue(
        issues,
        code="bundle-asset-byte-capacity-exceeded",
        asset_id~,
        target_kind="bundle-asset",
        target_id=asset_id,
        message="embedded manifest asset exceeds the 65536 byte limit",
      )
    }
    if assets.filter(other => other.asset_id == asset.asset_id).length() > 1 {
      push_bundle_issue(
        issues,
        code="duplicate-bundle-asset-id",
        asset_id~,
        target_kind="bundle-asset",
        target_id=asset_id,
        message="bundle asset id is duplicated",
      )
    }
    if assets
      .filter(other => {
        other.provider_id == asset.provider_id &&
        other.manifest_id == asset.manifest_id
      })
      .length() >
      1 {
      push_bundle_issue(
        issues,
        code="duplicate-bundle-provider-manifest-identity",
        asset_id~,
        target_kind="provider-manifest-identity",
        target_id=bundle_display(asset.provider_id, "<empty-provider>") +
          ":" +
          bundle_display(asset.manifest_id, "<empty-manifest>"),
        message="provider and manifest identity is registered more than once",
      )
    }
    if assets
      .filter(other => {
        other.source_package_id == asset.source_package_id &&
        other.source_symbol == asset.source_symbol
      })
      .length() >
      1 {
      push_bundle_issue(
        issues,
        code="duplicate-bundle-source-identity",
        asset_id~,
        target_kind="manifest-source",
        target_id=bundle_display(
            asset.source_package_id,
            "<empty-source-package>",
          ) +
          ":" +
          bundle_display(asset.source_symbol, "<empty-source-symbol>"),
        message="manifest source package and symbol is registered more than once",
      )
    }
  }
  if total_byte_count > PROTOCOL_ADAPTER_MANIFEST_BUNDLE_BYTE_CAPACITY {
    push_bundle_issue(
      issues,
      code="bundle-byte-capacity-exceeded",
      target_kind="bundle",
      target_id="protocol-adapter-manifests",
      message="embedded manifest bundle exceeds the 1048576 byte limit",
    )
  }
}

///|
fn append_selected_asset_content_issues(
  asset : @manifest_asset.ProtocolAdapterManifestAsset,
  manifest : WorkbenchProtocolAdapterManifest,
  canonical_digest : String,
  issues : Array[WorkbenchProtocolAdapterManifestBundleIssue],
) -> Unit {
  let asset_id = bundle_display(asset.asset_id, "<empty-asset>")
  if manifest.provider_id != asset.provider_id {
    push_bundle_issue(
      issues,
      code="bundle-asset-provider-mismatch",
      asset_id~,
      target_kind="provider",
      target_id=bundle_display(asset.provider_id, "<empty-provider>"),
      message="selected asset provider differs from decoded manifest provider",
    )
  }
  if manifest.manifest_id != asset.manifest_id {
    push_bundle_issue(
      issues,
      code="bundle-asset-manifest-identity-mismatch",
      asset_id~,
      target_kind="manifest",
      target_id=bundle_display(asset.manifest_id, "<empty-manifest>"),
      message="selected asset manifest id differs from decoded manifest id",
    )
  }
  if manifest.manifest_digest != canonical_digest ||
    asset.manifest_digest != canonical_digest {
    push_bundle_issue(
      issues,
      code="bundle-asset-manifest-digest-mismatch",
      asset_id~,
      target_kind="manifest-digest",
      target_id=bundle_display(asset.manifest_digest, "<empty-digest>"),
      message="selected asset declared or decoded digest differs from canonical content",
    )
  }
}

///|
fn append_registry_bundle_issues(
  registry : WorkbenchProtocolAdapterManifestRegistryAssessment,
  issues : Array[WorkbenchProtocolAdapterManifestBundleIssue],
) -> Unit {
  for issue in registry.issues {
    push_bundle_issue(
      issues,
      code="registry-" + issue.code,
      target_kind=issue.target_kind,
      target_id=issue.target_id,
      message=issue.message,
    )
  }
  for issue in registry.binding_issues {
    push_bundle_issue(
      issues,
      code="registry-" + issue.code,
      binding_id=issue.binding_id,
      target_kind=issue.target_kind,
      target_id=issue.target_id,
      message=issue.message,
    )
  }
}

///|
fn bundle_asset_resource(
  asset : @manifest_asset.ProtocolAdapterManifestAsset,
  selections : ArrayView[
    WorkbenchProtocolAdapterManifestBundleSelectionResource,
  ],
  selected_assets : ArrayView[@manifest_asset.ProtocolAdapterManifestAsset],
  parsed_selected : ArrayView[ParsedProtocolAdapterManifest],
  issues : ArrayView[WorkbenchProtocolAdapterManifestBundleIssue],
) -> WorkbenchProtocolAdapterManifestBundleAssetResource {
  let selected_binding_ids = selections
    .filter(selection => selection.asset_id == asset.asset_id)
    .map(selection => selection.binding_id)
  selected_binding_ids.sort_by((left, right) => left.compare(right))
  let mut canonical_manifest_digest = ""
  let mut text_decoded = false
  for index, selected_asset in selected_assets {
    if selected_asset.asset_id == asset.asset_id {
      let matches = parsed_selected.filter(item => item.source_index == index)
      if matches.length() == 1 {
        canonical_manifest_digest = matches[0].canonical_digest
        text_decoded = true
      }
    }
  }
  let asset_issue_count = issues
    .filter(issue => {
      issue.asset_id == bundle_display(asset.asset_id, "<empty-asset>")
    })
    .length()
  {
    asset_id: bundle_display(asset.asset_id, "<empty-asset>"),
    provider_id: bundle_display(asset.provider_id, "<empty-provider>"),
    manifest_id: bundle_display(asset.manifest_id, "<empty-manifest>"),
    source_package_id: bundle_display(
      asset.source_package_id,
      "<empty-source-package>",
    ),
    source_symbol: bundle_display(asset.source_symbol, "<empty-source-symbol>"),
    byte_count: @utf8.encode(asset.text).length(),
    raw_content_digest: bundle_text_digest(asset.text, 5_511),
    declared_manifest_digest: asset.manifest_digest,
    canonical_manifest_digest,
    selected_binding_ids,
    selected: !selected_binding_ids.is_empty(),
    status: if asset_issue_count == 0 {
      "valid"
    } else {
      "invalid"
    },
    issue_count: asset_issue_count,
    text_decoded,
  }
}

///|
fn bundle_binding_provider_id(
  project : @project.IsoProject,
  binding : @project.ProtocolAdapterBinding,
) -> String {
  let slots = project.libraries.provider_slots.filter(slot => {
    slot.id == binding.provider_slot_id
  })
  if slots.length() == 1 {
    slots[0].provider_id
  } else {
    ""
  }
}

///|
fn bundle_catalog_digest(
  assets : ArrayView[@manifest_asset.ProtocolAdapterManifestAsset],
) -> String {
  let builder = StringBuilder::new()
  for asset in assets {
    bundle_write_part(builder, asset.asset_id)
    bundle_write_part(builder, asset.provider_id)
    bundle_write_part(builder, asset.manifest_id)
    bundle_write_part(builder, asset.manifest_digest)
    bundle_write_part(builder, asset.source_package_id)
    bundle_write_part(builder, asset.source_symbol)
    bundle_write_part(builder, bundle_text_digest(asset.text, 5_511))
  }
  bundle_text_digest(builder.to_string(), 5_512)
}

///|
fn bundle_resolution_digest(
  selections : ArrayView[
    WorkbenchProtocolAdapterManifestBundleSelectionResource,
  ],
  registry_digest : String,
) -> String {
  let builder = StringBuilder::new()
  for selection in selections {
    bundle_write_part(builder, selection.binding_id)
    bundle_write_part(builder, selection.provider_slot_id)
    bundle_write_part(builder, selection.provider_id)
    bundle_write_part(builder, selection.manifest_id)
    bundle_write_part(builder, selection.asset_id)
    bundle_write_part(builder, selection.manifest_source_package_id)
    bundle_write_part(builder, selection.manifest_source_symbol)
  }
  bundle_write_part(builder, registry_digest)
  bundle_text_digest(builder.to_string(), 5_513)
}

///|
fn bundle_text_digest(text : String, seed : Int) -> String {
  let bytes = @utf8.encode(text)
  let mut state = seed.to_int64() * 131L + bytes.length().to_int64()
  let mut component_count = 1
  for byte in bytes {
    state = state * 131L + byte.to_int().to_int64()
    component_count += 1
  }
  state.to_string() + ":" + component_count.to_string()
}

///|
fn bundle_write_part(builder : StringBuilder, value : String) -> Unit {
  builder.write_string(value.length().to_string())
  builder.write_char(':')
  builder.write_string(value)
  builder.write_char('|')
}

///|
fn bundle_asset_key(
  asset : @manifest_asset.ProtocolAdapterManifestAsset,
) -> String {
  bundle_key_part(asset.provider_id) +
  bundle_key_part(asset.manifest_id) +
  bundle_key_part(asset.asset_id) +
  bundle_key_part(asset.manifest_digest) +
  bundle_key_part(asset.source_package_id) +
  bundle_key_part(asset.source_symbol) +
  bundle_key_part(bundle_text_digest(asset.text, 5_511))
}

///|
fn bundle_binding_key(binding : @project.ProtocolAdapterBinding) -> String {
  bundle_key_part(binding.application_id) +
  bundle_key_part(binding.protocol_asset_id) +
  bundle_key_part(binding.id)
}

///|
fn bundle_selection_key(
  selection : WorkbenchProtocolAdapterManifestBundleSelectionResource,
) -> String {
  bundle_key_part(selection.binding_id) +
  bundle_key_part(selection.provider_id) +
  bundle_key_part(selection.manifest_id) +
  bundle_key_part(selection.asset_id)
}

///|
fn bundle_issue_key(
  issue : WorkbenchProtocolAdapterManifestBundleIssue,
) -> String {
  bundle_key_part(issue.asset_id) +
  bundle_key_part(issue.binding_id) +
  bundle_key_part(issue.target_kind) +
  bundle_key_part(issue.target_id) +
  bundle_key_part(issue.code) +
  bundle_key_part(issue.message)
}

///|
fn bundle_key_part(value : String) -> String {
  value.length().to_string() + ":" + value
}

///|
fn bundle_display(value : String, fallback : String) -> String {
  if value.is_empty() {
    fallback
  } else {
    value
  }
}

///|
fn push_bundle_issue(
  issues : Array[WorkbenchProtocolAdapterManifestBundleIssue],
  code~ : String,
  asset_id? : String = "",
  binding_id? : String = "",
  target_kind~ : String,
  target_id~ : String,
  message~ : String,
) -> Unit {
  let issue = {
    severity: "error",
    code,
    asset_id,
    binding_id,
    target_kind,
    target_id: bundle_display(target_id, "<empty-target>"),
    message,
  }
  if !issues.contains(issue) {
    issues.push(issue)
  }
}
