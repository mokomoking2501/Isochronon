///|
test "library registry fixture is a valid declaration snapshot" {
  let resource = workbench_library_registry_resource(
    @project.iso_project_fixture(),
    7,
  )
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "valid")
  assert_true(resource.declaration_valid)
  assert_eq(resource.project_revision, 7)
  assert_eq(resource.package_count, 4)
  assert_eq(resource.asset_count, 5)
  assert_eq(resource.provider_slot_count, 3)
  assert_eq(resource.protocol_adapter_binding_count, 1)
  assert_eq(resource.valid_protocol_adapter_binding_count, 1)
  assert_eq(resource.invalid_protocol_adapter_binding_count, 0)
  assert_eq(resource.protocol_adapter_bindings[0].status, "valid")
  assert_eq(resource.application_usage_count, 4)
  assert_eq(resource.unused_asset_count, 0)
  assert_eq(resource.unused_provider_slot_count, 0)
  assert_eq(resource.issue_count, 0)
  assert_false(resource.workspace_package_verified)
  assert_false(resource.symbol_link_verified)
  assert_false(resource.provider_runtime_verified)
}

///|
test "library registry exposes the resolved bounded manifest bundle without text" {
  let project = @project.iso_project_fixture()
  let bundle = @protocol_monitor.resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    project_revision=3,
    catalog=@protocol_monitor.default_workbench_protocol_adapter_manifest_bundle_catalog(),
  ).assessment()
  let resource = workbench_library_registry_resource(
    project,
    3,
    manifest_bundle=Some(bundle),
  )
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.manifest_bundle_status, "valid")
  assert_eq(resource.workbench_composition_generation, 1)
  assert_eq(resource.manifest_bundle_asset_count, 1)
  assert_eq(resource.selected_manifest_bundle_asset_count, 1)
  assert_eq(resource.manifest_bundle_selection_count, 1)
  assert_eq(
    resource.manifest_bundle_assets[0].source_symbol,
    "cia402_protocol_runtime_adapter_manifest_asset",
  )
  let text = resource.to_json_text()
  assert_false(text.contains("\"text\":"))
  assert_false(text.contains("protocol-runtime-adapter-manifest.v2\\\""))
}

///|
test "library registry exposes invalid protocol adapter declarations" {
  let base = @project.iso_project_fixture()
  let missing = workbench_library_registry_resource(
    { ..base, libraries: { ..base.libraries, protocol_adapter_bindings: [] } },
    1,
  )
  assert_eq(missing.status, "invalid")
  assert_eq(missing.protocol_adapter_binding_count, 0)
  assert_true(has_issue(missing, "missing-protocol-adapter-binding"))
  assert_true(missing.passes_no_live_boundary())
  let binding = base.libraries.protocol_adapter_bindings[0]
  let incomplete = workbench_library_registry_resource(
    {
      ..base,
      libraries: {
        ..base.libraries,
        protocol_adapter_bindings: [{ ..binding, trace_source_id: "" }],
      },
    },
    1,
  )
  assert_eq(incomplete.invalid_protocol_adapter_binding_count, 1)
  assert_eq(incomplete.protocol_adapter_bindings[0].status, "invalid")
  assert_true(has_issue(incomplete, "empty-protocol-adapter-binding-field"))
  assert_true(incomplete.passes_no_live_boundary())
}

///|
test "library registry keeps declaration warnings without claiming runtime" {
  let base = @project.iso_project_fixture()
  let project = {
    ..base,
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets +
        [
          @project.ProjectAssetRef::make(
            id="unused-profile",
            kind=@project.FieldbusProfile,
            package_id="mokomoking2501/fieldbus_core",
            symbol="unused_profile",
            source_path="fieldbus_core/unused.mbt",
          ),
        ],
      provider_slots=base.libraries.provider_slots +
        [
          @project.ProviderSlot::make(
            id="unused-live-provider",
            provider_id="unused-live",
          ),
        ],
      protocol_adapter_bindings=base.libraries.protocol_adapter_bindings,
    ),
  }
  let resource = workbench_library_registry_resource(project, 2)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "warning")
  assert_true(resource.declaration_valid)
  assert_eq(resource.error_count, 0)
  assert_eq(resource.warning_count, 2)
  assert_eq(resource.unused_asset_count, 1)
  assert_eq(resource.unused_provider_slot_count, 1)
  assert_true(has_issue(resource, "unused-asset"))
  assert_true(has_issue(resource, "unused-provider-slot"))
  assert_false(resource.provider_runtime_verified)
}

///|
test "library registry reports invalid paths packages providers and usages" {
  let base = @project.iso_project_fixture()
  let project = {
    ..base,
    applications: [
      @project.Application::make(
        id="bad-app",
        label="Bad app",
        device_id="axis-1",
        task_ids=["fast-cycle"],
        object_set_assets=["wrong-kind"],
        protocol_session_assets=["missing-asset"],
        library_assets=["duplicate", "duplicate"],
      ),
    ],
    libraries: @project.LibraryRegistry::make(
      assets=[
        @project.ProjectAssetRef::make(
          id="duplicate",
          kind=@project.FieldbusProfile,
          package_id="",
          symbol="",
          source_path="../outside.mbt",
          provider_slot="missing-provider",
        ),
        @project.ProjectAssetRef::make(
          id="duplicate",
          kind=@project.LockwireBackend,
          package_id="mokomoking2501/lockwire",
          symbol="BackendProfile",
          source_path="C:\\outside.mbt",
        ),
        @project.ProjectAssetRef::make(
          id="wrong-kind",
          kind=@project.ProtocolContract,
          package_id="mokomoking2501/concord",
          symbol="wrong_kind",
          source_path="concord/wrong.mbt",
          provider_slot="slot",
        ),
        @project.ProjectAssetRef::make(
          id="mismatch",
          kind=@project.ProviderHarness,
          package_id="mokomoking2501/concord",
          symbol="mismatch",
          source_path="concord/mismatch.mbt",
          provider_slot="unique-slot",
        ),
      ],
      provider_slots=[
        @project.ProviderSlot::make(id="slot", provider_id="same-provider"),
        @project.ProviderSlot::make(id="slot", provider_id="same-provider"),
        @project.ProviderSlot::make(id="unique-slot", provider_id=""),
      ],
    ),
  }
  let resource = workbench_library_registry_resource(project, 3)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "invalid")
  assert_false(resource.declaration_valid)
  for
    code in [
      "duplicate-asset-id", "invalid-asset-package-id", "invalid-asset-symbol", "invalid-asset-source-path",
      "missing-asset-provider-slot", "duplicate-provider-slot-id", "duplicate-provider-id",
      "invalid-provider-id", "application-asset-kind-mismatch", "missing-application-asset",
      "ambiguous-application-asset", "duplicate-application-asset-binding",
    ] {
    assert_true(has_issue(resource, code))
  }
  assert_true(resource.invalid_asset_count > 0)
  assert_true(resource.invalid_provider_slot_count > 0)
  assert_true(resource.invalid_application_usage_count > 0)
  assert_true(resource.assets.any(asset => asset.package_id == ""))
  assert_true(resource.provider_slots.any(slot => slot.provider_id == ""))
}

///|
test "package status includes application usage errors" {
  let base = @project.iso_project_fixture()
  let project = {
    ..base,
    applications: [
      @project.Application::make(
        id="wrong-kind-app",
        label="Wrong kind",
        device_id="axis-1",
        task_ids=["fast-cycle"],
        object_set_assets=["cia402-enable-fault-reset"],
      ),
    ],
  }
  let resource = workbench_library_registry_resource(project, 5)
  assert_true(resource.passes_no_live_boundary())
  assert_true(
    resource.packages.any(item => {
      item.package_id == "mokomoking2501/concord" &&
      item.status == "invalid" &&
      item.issue_count > 0
    }),
  )
}

///|
test "duplicate provider id marks every conflicting slot" {
  let base = @project.iso_project_fixture()
  let project = {
    ..base,
    libraries: @project.LibraryRegistry::make(assets=base.libraries.assets, provider_slots=[
      @project.ProviderSlot::make(
        id="first-slot",
        provider_id="shared-provider",
      ),
      @project.ProviderSlot::make(
        id="second-slot",
        provider_id="shared-provider",
      ),
    ]),
  }
  let resource = workbench_library_registry_resource(project, 4)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.invalid_provider_slot_count, 2)
  assert_true(resource.provider_slots.all(slot => slot.status == "invalid"))
  assert_eq(
    resource.issues
    .filter(issue => issue.code == "duplicate-provider-id")
    .length(),
    2,
  )
}

///|
test "library registry output is independent of declaration order" {
  let base = @project.iso_project_fixture()
  let reversed = {
    ..base,
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets.rev(),
      provider_slots=base.libraries.provider_slots.rev(),
      protocol_adapter_bindings=base.libraries.protocol_adapter_bindings.rev(),
    ),
    applications: base.applications.rev(),
    device_tree: @project.DeviceTree::make(
      root_id=base.device_tree.root_id,
      devices=base.device_tree.devices.rev(),
    ),
  }
  assert_eq(
    workbench_library_registry_resource(base, 1).to_json_text(),
    workbench_library_registry_resource(reversed, 1).to_json_text(),
  )
}

///|
test "library registry JSON round trips through the feature-owned type" {
  let resource = workbench_library_registry_resource(
    @project.iso_project_fixture(),
    1,
  )
  let decoded : WorkbenchLibraryRegistryResource = @json.from_json(
    @json.parse(resource.to_json_text()[:]),
  )
  assert_true(decoded == resource)
  assert_true(decoded.passes_no_live_boundary())
}

///|
test "library registry boundary rejects inconsistent typed state" {
  let resource = workbench_library_registry_resource(
    @project.iso_project_fixture(),
    1,
  )
  assert_false({ ..resource, asset_count: 4 }.passes_no_live_boundary())
  let first_asset = resource.assets[0]
  let changed_assets = resource.assets.copy()
  changed_assets[0] = { ..first_asset, status: "warning" }
  assert_false({ ..resource, assets: changed_assets }.passes_no_live_boundary())
  let changed_packages = resource.packages.copy()
  changed_packages[0] = { ..changed_packages[0], asset_count: 99 }
  assert_false(
    { ..resource, packages: changed_packages }.passes_no_live_boundary(),
  )
}

///|
fn has_issue(
  resource : WorkbenchLibraryRegistryResource,
  code : String,
) -> Bool {
  resource.issues.any(issue => issue.code == code)
}
