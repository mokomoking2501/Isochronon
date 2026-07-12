///|
test "default catalog binds fixture Object Contracts to strict capability" {
  let assessment = assess_object_contract_capabilities(
    @project.iso_project_fixture(),
  )
  assert_true(assessment.passes_static_boundary())
  assert_eq(assessment.status, "valid")
  assert_eq(assessment.object_set_binding_count, 1)
  assert_eq(assessment.resolved_registry_count, 1)
  assert_eq(assessment.requirement_count, 4)
  assert_eq(assessment.bounded_requirement_count, 4)
  assert_eq(assessment.physical_clock_requirement_count, 0)
  assert_eq(assessment.compatible_requirement_count, 4)
  assert_eq(assessment.issue_count, 0)
}

///|
test "bounded and physical Object Contract requirements reject weak paths" {
  let base = @project.iso_project_fixture()
  let weak_device = {
    ..base.device_tree.devices[1],
    capabilities: Some(
      @project.LinkCapabilityVector::make(
        single_initiator=false,
        bounded_delay=false,
        total_order_delivery=false,
        partition_possible=true,
        clock_sync=@project.Causal,
      ),
    ),
  }
  let existing = @contract.axis_authority_contracts().objects[0]
  let physical_registry : @contract.ContractRegistry = {
    objects: [
      {
        ..existing,
        timing: @contract.TimingContract::make(
          max_age_ns=1_000L,
          clock_requirement=@contract.PhysicalClock,
        ),
      },
    ],
  }
  let catalog = ObjectContractAssetCatalog::new().with_registry(
    package_id="mokomoking2501/isocontract",
    symbol="axis_authority_contracts",
    registry=physical_registry,
  )
  let project = {
    ..base,
    device_tree: @project.DeviceTree::make(root_id=base.device_tree.root_id, devices=[
      base.device_tree.devices[0],
      weak_device,
    ]),
  }
  let assessment = assess_object_contract_capabilities(project, catalog~)
  assert_true(assessment.passes_static_boundary())
  assert_eq(assessment.status, "invalid")
  assert_eq(assessment.requirement_count, 1)
  assert_eq(assessment.incompatible_requirement_count, 1)
  assert_true(has_issue(assessment, "object-bounded-timing-on-unbounded-link"))
  assert_true(
    has_issue(assessment, "object-physical-clock-without-physical-sync"),
  )
}

///|
test "catalog and project asset resolution failures are explicit" {
  let base = @project.iso_project_fixture()
  let missing_catalog = assess_object_contract_capabilities(
    base,
    catalog=ObjectContractAssetCatalog::new(),
  )
  assert_true(missing_catalog.passes_static_boundary())
  assert_true(has_issue(missing_catalog, "unresolved-object-contract-registry"))
  let duplicated_catalog = default_object_contract_asset_catalog().with_registry(
    package_id="mokomoking2501/isocontract",
    symbol="axis_authority_contracts",
    registry=@contract.axis_authority_contracts(),
  )
  let ambiguous = assess_object_contract_capabilities(
    base,
    catalog=duplicated_catalog,
  )
  assert_true(ambiguous.passes_static_boundary())
  assert_true(has_issue(ambiguous, "ambiguous-object-contract-registry"))
  let duplicate_asset = {
    ..base,
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets + [base.libraries.assets[1]],
      provider_slots=base.libraries.provider_slots,
    ),
  }
  let ambiguous_asset = assess_object_contract_capabilities(duplicate_asset)
  assert_true(ambiguous_asset.passes_static_boundary())
  assert_true(has_issue(ambiguous_asset, "ambiguous-object-set-asset"))
  let missing_asset = {
    ..base,
    applications: [
      { ..base.applications[0], object_set_assets: ["missing-contracts"] },
    ],
  }
  let missing = assess_object_contract_capabilities(missing_asset)
  assert_true(missing.passes_static_boundary())
  assert_true(has_issue(missing, "missing-object-set-asset"))
  let wrong_kind_assets = base.libraries.assets.copy()
  wrong_kind_assets[1] = {
    ..wrong_kind_assets[1],
    kind: @project.ProtocolContract,
  }
  let wrong_kind = assess_object_contract_capabilities({
    ..base,
    libraries: @project.LibraryRegistry::make(
      assets=wrong_kind_assets,
      provider_slots=base.libraries.provider_slots,
    ),
  })
  assert_true(wrong_kind.passes_static_boundary())
  assert_true(has_issue(wrong_kind, "object-set-asset-kind-mismatch"))
  let object = @contract.axis_authority_contracts().objects[0]
  let invalid_catalog = ObjectContractAssetCatalog::new().with_registry(
    package_id="mokomoking2501/isocontract",
    symbol="axis_authority_contracts",
    registry={ objects: [object, object] },
  )
  let invalid = assess_object_contract_capabilities(
    base,
    catalog=invalid_catalog,
  )
  assert_true(invalid.passes_static_boundary())
  assert_true(has_issue(invalid, "invalid-object-contract-registry"))
}

///|
test "catalog owns defensive registry copies" {
  let source = @contract.axis_authority_contracts()
  let catalog = ObjectContractAssetCatalog::new().with_registry(
    package_id="mokomoking2501/isocontract",
    symbol="axis_authority_contracts",
    registry=source,
  )
  source.objects.clear()
  let first = assess_object_contract_capabilities(
    @project.iso_project_fixture(),
    catalog~,
  )
  assert_true(first.passes_static_boundary())
  assert_eq(first.requirement_count, 4)
  let requirements = first.requirements.copy()
  requirements.clear()
  let second = assess_object_contract_capabilities(
    @project.iso_project_fixture(),
    catalog~,
  )
  assert_eq(second.requirement_count, 4)
  guard catalog.registry_for(
      package_id="mokomoking2501/isocontract",
      symbol="axis_authority_contracts",
    )
    is Some(resolved) else {
    abort("catalog registry missing")
  }
  resolved.objects.clear()
  guard catalog.registry_for(
      package_id="mokomoking2501/isocontract",
      symbol="axis_authority_contracts",
    )
    is Some(resolved_again) else {
    abort("catalog registry missing after mutation")
  }
  assert_eq(resolved_again.objects.length(), 4)
}

///|
test "assessment is canonical and rejects derived or live flips" {
  let base = @project.iso_project_fixture()
  let reversed = {
    ..base,
    applications: base.applications.rev(),
    device_tree: @project.DeviceTree::make(
      root_id=base.device_tree.root_id,
      devices=base.device_tree.devices.rev(),
    ),
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets.rev(),
      provider_slots=base.libraries.provider_slots.rev(),
    ),
  }
  let first = assess_object_contract_capabilities(base)
  let second = assess_object_contract_capabilities(reversed)
  assert_eq(first.to_json_text(), second.to_json_text())
  let requirements = first.requirements.copy()
  requirements[0] = { ..requirements[0], requires_bounded_delay: false }
  assert_false({ ..first, requirements, }.passes_static_boundary())
  assert_false({ ..first, capability_verified: true }.passes_static_boundary())
}

///|
test "length-prefixed keys prevent composite identifier collisions" {
  let base = @project.iso_project_fixture()
  let first_device = { ..base.device_tree.devices[1], id: "c" }
  let second_device = { ..base.device_tree.devices[1], id: "b|c" }
  let first_application = { ..base.applications[0], id: "a|b", device_id: "c" }
  let second_application = { ..base.applications[0], id: "a", device_id: "b|c" }
  let project = {
    ..base,
    device_tree: @project.DeviceTree::make(root_id="c", devices=[
      first_device, second_device,
    ]),
    applications: [first_application, second_application],
  }
  let reversed = {
    ..project,
    device_tree: @project.DeviceTree::make(root_id="c", devices=[
      second_device, first_device,
    ]),
    applications: [second_application, first_application],
  }
  let first = assess_object_contract_capabilities(project)
  let second = assess_object_contract_capabilities(reversed)
  assert_true(first.passes_static_boundary())
  assert_eq(first.requirement_count, 8)
  assert_eq(first.to_json_text(), second.to_json_text())
}

///|
fn has_issue(
  assessment : ObjectContractCapabilityAssessment,
  code : String,
) -> Bool {
  assessment.issues.any(issue => issue.code == code)
}
