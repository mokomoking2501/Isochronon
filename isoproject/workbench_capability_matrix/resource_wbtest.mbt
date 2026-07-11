///|
test "capability matrix fixture exposes declared strict paths" {
  let resource = workbench_capability_matrix_fixture_resource(7)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "valid")
  assert_eq(resource.project_revision, 7)
  assert_eq(resource.device_count, 2)
  assert_eq(resource.declared_capability_count, 2)
  assert_eq(resource.missing_capability_count, 0)
  assert_eq(resource.strong_e2_count, 2)
  assert_eq(resource.logical_quantile_count, 0)
  assert_eq(resource.bounded_delay_count, 2)
  assert_eq(resource.partition_possible_count, 0)
  assert_eq(resource.physical_sync_count, 2)
  assert_eq(resource.hard_deadline_binding_count, 1)
  assert_eq(resource.issue_count, 0)
  assert_false(resource.capability_observed)
  assert_false(resource.capability_verified)
}

///|
test "capability matrix keeps missing and incompatible paths inspectable" {
  let base = @project.iso_project_fixture()
  let missing_device = { ..base.device_tree.devices[0], capabilities: None }
  let unbounded_device = {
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
      missing_device, unbounded_device,
    ]),
    tasks: [{ ..base.tasks[0], clock_domain: "physical" }],
  }
  let resource = workbench_capability_matrix_resource(project, 2)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "invalid")
  assert_eq(resource.missing_capability_count, 1)
  assert_eq(resource.logical_quantile_count, 1)
  assert_eq(resource.partition_possible_count, 1)
  assert_eq(resource.incompatible_binding_count, 2)
  assert_true(has_issue(resource, "missing-capability-vector"))
  assert_true(has_issue(resource, "hard-deadline-on-unbounded-link"))
  assert_true(has_issue(resource, "physical-clock-without-physical-sync"))
}

///|
test "capability matrix is independent of declaration order" {
  let base = @project.iso_project_fixture()
  let reversed = {
    ..base,
    device_tree: @project.DeviceTree::make(
      root_id=base.device_tree.root_id,
      devices=base.device_tree.devices.rev(),
    ),
    applications: base.applications.rev(),
    tasks: base.tasks.rev(),
  }
  assert_eq(
    workbench_capability_matrix_resource(base, 1).to_json_text(),
    workbench_capability_matrix_resource(reversed, 1).to_json_text(),
  )
}

///|
test "capability matrix canonicalizes duplicate ids with different vectors" {
  let base = @project.iso_project_fixture()
  let duplicate = {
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
      duplicate,
      base.device_tree.devices[1],
      base.device_tree.devices[0],
    ]),
  }
  let reversed = {
    ..project,
    device_tree: @project.DeviceTree::make(
      root_id=project.device_tree.root_id,
      devices=project.device_tree.devices.rev(),
    ),
  }
  assert_eq(
    workbench_capability_matrix_resource(project, 1).to_json_text(),
    workbench_capability_matrix_resource(reversed, 1).to_json_text(),
  )
}

///|
test "capability matrix JSON round trips and rejects derived or live flips" {
  let resource = workbench_capability_matrix_fixture_resource(1)
  let decoded : WorkbenchCapabilityMatrixResource = @json.from_json(
    @json.parse(resource.to_json_text()[:]),
  )
  assert_true(decoded == resource)
  assert_true(decoded.passes_no_live_boundary())
  let devices = resource.devices.copy()
  devices[0] = { ..devices[0], e2_strength: "logical-quantile" }
  assert_false({ ..resource, devices, }.passes_no_live_boundary())
  assert_false(
    { ..resource, capability_verified: true }.passes_no_live_boundary(),
  )
  assert_false({ ..resource, issue_count: 1 }.passes_no_live_boundary())
}

///|
fn has_issue(
  resource : WorkbenchCapabilityMatrixResource,
  code : String,
) -> Bool {
  resource.issues.any(issue => issue.code == code)
}
