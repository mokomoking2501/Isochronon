///|
test "contract requirement fixture is revision-bound and compatible" {
  let resource = workbench_contract_requirement_fixture_resource(7)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "valid")
  assert_eq(resource.project_revision, 7)
  assert_eq(resource.assessment.object_set_binding_count, 1)
  assert_eq(resource.assessment.requirement_count, 4)
  assert_eq(resource.assessment.bounded_requirement_count, 4)
  assert_eq(resource.assessment.compatible_requirement_count, 4)
  assert_eq(resource.assessment.issue_count, 0)
  assert_false(resource.source_files_verified)
  assert_false(resource.provider_runtime_verified)
}

///|
test "contract requirement resource exposes weak path incompatibility" {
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
  let project = {
    ..base,
    device_tree: @project.DeviceTree::make(root_id=base.device_tree.root_id, devices=[
      base.device_tree.devices[0],
      weak_device,
    ]),
    tasks: [{ ..base.tasks[0], deadline_ns: None }],
  }
  let resource = workbench_contract_requirement_resource(project, 2)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "invalid")
  assert_eq(resource.assessment.incompatible_requirement_count, 4)
  assert_true(
    resource.assessment.issues.any(issue => {
      issue.code == "object-bounded-timing-on-unbounded-link"
    }),
  )
}

///|
test "contract requirement resource is independent of declaration order" {
  let base = @project.iso_project_fixture()
  let reversed = {
    ..base,
    device_tree: @project.DeviceTree::make(
      root_id=base.device_tree.root_id,
      devices=base.device_tree.devices.rev(),
    ),
    applications: base.applications.rev(),
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets.rev(),
      provider_slots=base.libraries.provider_slots.rev(),
    ),
  }
  assert_eq(
    workbench_contract_requirement_resource(base, 1).to_json_text(),
    workbench_contract_requirement_resource(reversed, 1).to_json_text(),
  )
}

///|
test "contract requirement JSON round trips and rejects derived or live flips" {
  let resource = workbench_contract_requirement_fixture_resource(1)
  let decoded : WorkbenchContractRequirementResource = @json.from_json(
    @json.parse(resource.to_json_text()[:]),
  )
  assert_true(decoded == resource)
  assert_true(decoded.passes_no_live_boundary())
  let assessment = { ..resource.assessment, requirement_count: 99 }
  assert_false({ ..resource, assessment, }.passes_no_live_boundary())
  assert_false(
    { ..resource, source_files_verified: true }.passes_no_live_boundary(),
  )
  assert_false(
    {
      ..resource,
      assessment: { ..resource.assessment, capability_verified: true },
    }.passes_no_live_boundary(),
  )
  assert_false(
    {
      ..resource,
      project_id: "",
      assessment: { ..resource.assessment, project_id: "" },
    }.passes_no_live_boundary(),
  )
}
