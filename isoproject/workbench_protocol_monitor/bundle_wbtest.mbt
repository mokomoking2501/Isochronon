///|
fn e17_bundle_has_issue(
  assessment : WorkbenchProtocolAdapterManifestBundleAssessment,
  code : String,
) -> Bool {
  assessment.issues.any(issue => issue.code == code)
}

///|
fn e17_shadow_mapping() -> WorkbenchProtocolMappingDefinition {
  let source = cia402_axis_authority_mapping_definition()
  {
    ..source,
    id: "axis-shadow-cia402-axis-authority-e17",
    application_id: "axis-shadow-control-e17",
    asset_id: "cia402-shadow-session-e17",
    trace_source_id: "cia402-shadow-runner-e17",
    source_session_namespace: "cia402-shadow-e17",
    rules: source.rules.map(rule => { ..rule, id: "e17-" + rule.id }),
  }
}

///|
fn e17_project_with_shadow_binding(
  provider_slot_id : String,
  manifest_id : String,
  manifest_digest : String,
) -> @project.IsoProject {
  let base = @project.iso_project_fixture()
  let application = base.applications[0]
  let protocol_asset = base.libraries.assets.filter(asset => {
      asset.id == "cia402-enable-fault-reset"
    })[0]
  let shadow_asset = {
    ..protocol_asset,
    id: "cia402-shadow-session-e17",
    provider_slot: Some(provider_slot_id),
  }
  let shadow_application = {
    ..application,
    id: "axis-shadow-control-e17",
    label: "Axis shadow control E17",
    protocol_session_assets: [shadow_asset.id],
    protocol_role_bindings: application.protocol_role_bindings.map(binding => {
      ..binding,
      protocol_asset_id: shadow_asset.id,
    }),
  }
  {
    ..base,
    applications: base.applications + [shadow_application],
    libraries: {
      ..base.libraries,
      assets: base.libraries.assets + [shadow_asset],
      protocol_adapter_bindings: base.libraries.protocol_adapter_bindings +
      [
        @project.ProtocolAdapterBinding::make(
          id="axis-shadow-e17-runtime-adapter",
          application_id=shadow_application.id,
          protocol_asset_id=shadow_asset.id,
          provider_slot_id~,
          manifest_id~,
          trace_source_id="cia402-shadow-runner-e17",
          manifest_digest~,
        ),
      ],
    },
  }
}

///|
test "E17 default composition selects one provider-owned manifest asset" {
  let provider_asset = @scenario.cia402_protocol_runtime_adapter_manifest_asset()
  inspect(provider_asset.manifest_digest, content="1916893670832332974:4829")
  let resolution = resolve_workbench_protocol_adapter_manifest_bundle(
    @project.iso_project_fixture(),
    project_revision=7,
    catalog=default_workbench_protocol_adapter_manifest_bundle_catalog(),
  )
  let assessment = resolution.assessment()
  assert_true(assessment.passes_no_live_boundary())
  assert_eq(assessment.status, "valid")
  assert_eq(assessment.workbench_composition_generation, 1)
  assert_eq(assessment.asset_count, 1)
  assert_eq(assessment.selected_asset_count, 1)
  assert_eq(assessment.selection_count, 1)
  assert_eq(
    assessment.selections[0].manifest_source_symbol,
    "cia402_protocol_runtime_adapter_manifest_asset",
  )
  assert_false(assessment.filesystem_read_performed)
  assert_false(assessment.dynamic_provider_load_performed)
  assert_false(assessment.provider_runtime_verified)
}

///|
test "E17 one selected asset is decoded once and consumed by two bindings" {
  let source = cia402_protocol_runtime_adapter_manifest()
  let manifest = {
    ..source,
    manifest_id: "cia402-two-session-runtime-adapter-e17",
    manifest_digest: "",
    mappings: source.mappings + [e17_shadow_mapping()],
  }.with_computed_digest()
  let base = e17_project_with_shadow_binding(
    "cia402-scenario-provider",
    manifest.manifest_id,
    manifest.manifest_digest,
  )
  let project = {
    ..base,
    libraries: {
      ..base.libraries,
      protocol_adapter_bindings: base.libraries.protocol_adapter_bindings.map(binding => {
        ..binding,
        manifest_id: manifest.manifest_id,
        manifest_digest: manifest.manifest_digest,
      }),
    },
  }
  let asset = @manifest_asset.ProtocolAdapterManifestAsset::make(
    asset_id="cia402-two-session-asset-e17",
    provider_id=manifest.provider_id,
    manifest_id=manifest.manifest_id,
    manifest_digest=manifest.manifest_digest,
    text=manifest.to_json_text(),
    source_package_id=manifest.provider_id,
    source_symbol="cia402_two_session_asset_e17",
  )
  let assessment = resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new().with_asset(
      asset,
    ),
  ).assessment()
  assert_true(assessment.passes_no_live_boundary())
  assert_eq(assessment.status, "valid")
  assert_eq(assessment.selection_count, 2)
  assert_eq(assessment.selected_asset_count, 1)
  assert_eq(assessment.registry.manifest_count, 1)
  assert_eq(assessment.registry.valid_binding_count, 2)
  assert_eq(assessment.assets[0].selected_binding_ids.length(), 2)
}

///|
test "E17 two sessions select two independent provider-owned assets" {
  let second = {
    schema: "isoproject.protocol-runtime-adapter-manifest.v2",
    version: 2,
    manifest_id: "cia402-shadow-provider-manifest-e17",
    provider_id: "mokomoking2501/fieldbus_core/cia402_shadow_provider_e17",
    manifest_digest: "",
    mappings: [
      {
        ..e17_shadow_mapping(),
        rules: e17_shadow_mapping().rules.map(rule => {
          ..rule,
          source_label: "e17.provider2." + rule.source_label,
        }),
      },
    ],
  }.with_computed_digest()
  let base = e17_project_with_shadow_binding(
    "cia402-shadow-provider-e17",
    second.manifest_id,
    second.manifest_digest,
  )
  let project = {
    ..base,
    libraries: {
      ..base.libraries,
      provider_slots: base.libraries.provider_slots +
      [
        @project.ProviderSlot::make(
          id="cia402-shadow-provider-e17",
          provider_id=second.provider_id,
        ),
      ],
    },
  }
  let second_asset = @manifest_asset.ProtocolAdapterManifestAsset::make(
    asset_id="cia402-shadow-provider-asset-e17",
    provider_id=second.provider_id,
    manifest_id=second.manifest_id,
    manifest_digest=second.manifest_digest,
    text=second.to_json_text(),
    source_package_id=second.provider_id,
    source_symbol="cia402_shadow_provider_manifest_asset_e17",
  )
  let assessment = resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    catalog=default_workbench_protocol_adapter_manifest_bundle_catalog().with_asset(
      second_asset,
    ),
  ).assessment()
  assert_true(assessment.passes_no_live_boundary())
  assert_eq(assessment.status, "valid")
  assert_eq(assessment.selection_count, 2)
  assert_eq(assessment.selected_asset_count, 2)
  assert_eq(assessment.registry.provider_count, 2)
}

///|
test "E17 unselected malformed asset does not affect selected registry resolution" {
  let base = default_workbench_protocol_adapter_manifest_bundle_catalog()
  let base_assessment = resolve_workbench_protocol_adapter_manifest_bundle(
    @project.iso_project_fixture(),
    catalog=base,
  ).assessment()
  let extra = @manifest_asset.ProtocolAdapterManifestAsset::make(
    asset_id="unused-valid-descriptor",
    provider_id="mokomoking2501/fieldbus_core/unused_provider",
    manifest_id="unused-manifest",
    manifest_digest="unused-declared-digest",
    text="{not-json",
    source_package_id="mokomoking2501/fieldbus_core/unused_provider",
    source_symbol="unused_manifest_asset",
  )
  let expanded = resolve_workbench_protocol_adapter_manifest_bundle(
    @project.iso_project_fixture(),
    catalog=base.with_asset(extra),
  ).assessment()
  assert_true(expanded.passes_no_live_boundary())
  assert_eq(expanded.status, "valid")
  assert_eq(expanded.asset_count, 2)
  assert_eq(expanded.selected_asset_count, 1)
  assert_eq(expanded.registry_digest, base_assessment.registry_digest)
  assert_eq(expanded.resolution_digest, base_assessment.resolution_digest)
  assert_true(expanded.catalog_digest != base_assessment.catalog_digest)
  assert_false(
    expanded.assets.filter(asset => asset.asset_id == "unused-valid-descriptor")[0].text_decoded,
  )
}

///|
test "E17 selection is independent of bundle declaration order and arrays are defensive" {
  let first = @scenario.cia402_protocol_runtime_adapter_manifest_asset()
  let unused = @manifest_asset.ProtocolAdapterManifestAsset::make(
    asset_id="unused-order-fixture",
    provider_id="mokomoking2501/fieldbus_core/order_fixture",
    manifest_id="order-fixture-manifest",
    manifest_digest="order-fixture-digest",
    text="not-decoded-when-unselected",
    source_package_id="mokomoking2501/fieldbus_core/order_fixture",
    source_symbol="order_fixture_manifest_asset",
  )
  let left = WorkbenchProtocolAdapterManifestBundleCatalog::new(
      workbench_composition_generation=9,
    )
    .with_asset(first)
    .with_asset(unused)
  let right = WorkbenchProtocolAdapterManifestBundleCatalog::new(
      workbench_composition_generation=9,
    )
    .with_asset(unused)
    .with_asset(first)
  let leaked = left.assets()
  leaked[0] = { ..leaked[0], asset_id: "mutated-copy" }
  let left_assessment = resolve_workbench_protocol_adapter_manifest_bundle(
    @project.iso_project_fixture(),
    catalog=left,
  ).assessment()
  let right_assessment = resolve_workbench_protocol_adapter_manifest_bundle(
    @project.iso_project_fixture(),
    catalog=right,
  ).assessment()
  assert_eq(left_assessment.catalog_digest, right_assessment.catalog_digest)
  assert_eq(
    left_assessment.resolution_digest,
    right_assessment.resolution_digest,
  )
  assert_eq(left_assessment.workbench_composition_generation, 9)
  assert_false(
    left_assessment.assets.any(asset => asset.asset_id == "mutated-copy"),
  )
  let copied = left_assessment.copy()
  copied.assets[0].selected_binding_ids.push("mutated-binding")
  assert_false(
    left_assessment.assets[0].selected_binding_ids.contains("mutated-binding"),
  )
}

///|
test "E17 rejects missing duplicate and selected content mismatches" {
  let project = @project.iso_project_fixture()
  let missing = resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new(),
  ).assessment()
  assert_eq(missing.status, "invalid")
  assert_true(e17_bundle_has_issue(missing, "missing-bundle-asset"))
  let source = @scenario.cia402_protocol_runtime_adapter_manifest_asset()
  let duplicate = resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new()
      .with_asset(source)
      .with_asset({ ..source, asset_id: "duplicate-identity" }),
  ).assessment()
  assert_eq(duplicate.status, "invalid")
  assert_true(
    e17_bundle_has_issue(
      duplicate, "duplicate-bundle-provider-manifest-identity",
    ),
  )
  assert_true(e17_bundle_has_issue(duplicate, "ambiguous-bundle-asset"))
  let duplicate_source = resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new()
      .with_asset(source)
      .with_asset({
        ..source,
        asset_id: "duplicate-source",
        provider_id: "mokomoking2501/fieldbus_core/other_provider",
        manifest_id: "other-manifest",
      }),
  ).assessment()
  assert_eq(duplicate_source.status, "invalid")
  assert_true(
    e17_bundle_has_issue(duplicate_source, "duplicate-bundle-source-identity"),
  )
  let mismatched = resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new().with_asset({
      ..source,
      manifest_digest: "stale-declared-digest",
    }),
  ).assessment()
  assert_eq(mismatched.status, "invalid")
  assert_true(
    e17_bundle_has_issue(mismatched, "bundle-asset-manifest-digest-mismatch"),
  )
  let decoded = cia402_protocol_runtime_adapter_manifest()
  let wrong_provider_text = {
    ..decoded,
    provider_id: "mokomoking2501/fieldbus_core/wrong_decoded_provider",
    manifest_digest: "",
  }.with_computed_digest()
  let identity_mismatch = resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new().with_asset({
      ..source,
      text: wrong_provider_text.to_json_text(),
      manifest_digest: wrong_provider_text.manifest_digest,
    }),
  ).assessment()
  assert_true(
    e17_bundle_has_issue(identity_mismatch, "bundle-asset-provider-mismatch"),
  )
}

///|
test "E17 invalid catalog ordering includes declared manifest digest" {
  let source = @scenario.cia402_protocol_runtime_adapter_manifest_asset()
  let stale = { ..source, manifest_digest: "stale-declared-digest" }
  let left = resolve_workbench_protocol_adapter_manifest_bundle(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new()
      .with_asset(source)
      .with_asset(stale),
  ).assessment()
  let right = resolve_workbench_protocol_adapter_manifest_bundle(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new()
      .with_asset(stale)
      .with_asset(source),
  ).assessment()
  assert_eq(left.status, "invalid")
  assert_eq(right.status, "invalid")
  assert_eq(left.catalog_digest, right.catalog_digest)
  assert_eq(left.total_issue_count, right.total_issue_count)
  assert_eq(left.issues, right.issues)
  assert_eq(left.assets, right.assets)
}

///|
test "E17 enforces per-asset and aggregate UTF-8 byte bounds" {
  let source = @scenario.cia402_protocol_runtime_adapter_manifest_asset()
  let oversized = {
    ..source,
    text: "x".repeat(
      workbench_protocol_adapter_manifest_asset_byte_capacity() + 1,
    ),
  }
  let per_asset = resolve_workbench_protocol_adapter_manifest_bundle(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new().with_asset(
      oversized,
    ),
  ).assessment()
  assert_true(
    e17_bundle_has_issue(per_asset, "bundle-asset-byte-capacity-exceeded"),
  )
  assert_eq(per_asset.selection_count, 1)
  assert_eq(per_asset.registry.decoded_manifest_count, 0)
  assert_false(per_asset.assets[0].text_decoded)
  let mut aggregate = default_workbench_protocol_adapter_manifest_bundle_catalog()
  for index in 0..<17 {
    aggregate = aggregate.with_asset(
      @manifest_asset.ProtocolAdapterManifestAsset::make(
        asset_id="aggregate-" + index.to_string(),
        provider_id="mokomoking2501/fieldbus_core/aggregate_" +
          index.to_string(),
        manifest_id="aggregate-manifest-" + index.to_string(),
        manifest_digest="aggregate-digest-" + index.to_string(),
        text="x".repeat(
          workbench_protocol_adapter_manifest_asset_byte_capacity(),
        ),
        source_package_id="mokomoking2501/fieldbus_core/aggregate_" +
          index.to_string(),
        source_symbol="aggregate_manifest_" + index.to_string(),
      ),
    )
  }
  let aggregate_assessment = resolve_workbench_protocol_adapter_manifest_bundle(
    @project.iso_project_fixture(),
    catalog=aggregate,
  ).assessment()
  assert_true(
    e17_bundle_has_issue(aggregate_assessment, "bundle-byte-capacity-exceeded"),
  )
}

///|
test "E17 issue retention is bounded and reports dropped errors" {
  let source = @scenario.cia402_protocol_runtime_adapter_manifest_asset()
  let mut catalog = WorkbenchProtocolAdapterManifestBundleCatalog::new(
    workbench_composition_generation=1,
  )
  for index in 0..<70 {
    catalog = catalog.with_asset({
      ..source,
      asset_id: "duplicate-" + index.to_string(),
      source_package_id: "",
      source_symbol: "duplicate_" + index.to_string(),
    })
  }
  let assessment = resolve_workbench_protocol_adapter_manifest_bundle(
    @project.iso_project_fixture(),
    catalog~,
  ).assessment()
  assert_eq(assessment.status, "invalid")
  assert_eq(
    assessment.retained_issue_count,
    workbench_protocol_adapter_manifest_bundle_issue_capacity(),
  )
  assert_true(assessment.total_issue_count > assessment.retained_issue_count)
  assert_eq(
    assessment.dropped_issue_count,
    assessment.total_issue_count - assessment.retained_issue_count,
  )
  assert_true(assessment.passes_no_live_boundary())
}
