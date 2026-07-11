///|
test "protocol session fixture is revision-bound and compatible" {
  let resource = workbench_protocol_session_fixture_resource(7)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "valid")
  assert_eq(resource.project_revision, 7)
  assert_eq(resource.assessment.session_binding_count, 1)
  assert_eq(resource.assessment.declared_role_count, 2)
  assert_eq(resource.assessment.message_edge_count, 4)
  assert_eq(resource.assessment.compatible_edge_count, 4)
  assert_eq(resource.assessment.projection_count, 2)
  assert_eq(resource.assessment.ready_projection_count, 2)
  assert_eq(resource.assessment.projected_step_count, 8)
  assert_eq(resource.assessment.monitor_ready_step_count, 8)
  assert_true(resource.assessment.projection_generated)
  assert_false(resource.assessment.monitor_executed)
  assert_false(resource.assessment.trace_source_verified)
  assert_eq(resource.assessment.issue_count, 0)
}

///|
test "protocol session resource exposes weak role path incompatibility" {
  let base = @project.iso_project_fixture()
  let weak = {
    ..base.device_tree.devices[0],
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
      weak,
      base.device_tree.devices[1],
    ]),
    tasks: [{ ..base.tasks[0], deadline_ns: None }],
  }
  let resource = workbench_protocol_session_resource(project, 2)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "invalid")
  assert_eq(resource.assessment.incompatible_edge_count, 4)
}

///|
test "protocol session resource is independent of declaration order" {
  let base = @project.iso_project_fixture()
  let app = base.applications[0]
  let reversed = {
    ..base,
    applications: [
      { ..app, protocol_role_bindings: app.protocol_role_bindings.rev() },
    ],
    device_tree: @project.DeviceTree::make(
      root_id=base.device_tree.root_id,
      devices=base.device_tree.devices.rev(),
    ),
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets.rev(),
      provider_slots=base.libraries.provider_slots.rev(),
    ),
  }
  assert_eq(
    workbench_protocol_session_resource(base, 1).to_json_text(),
    workbench_protocol_session_resource(reversed, 1).to_json_text(),
  )
}

///|
test "protocol session JSON round trips and rejects derived or live flips" {
  let resource = workbench_protocol_session_fixture_resource(1)
  let decoded : WorkbenchProtocolSessionResource = @json.from_json(
    @json.parse(resource.to_json_text()[:]),
  )
  assert_true(decoded == resource)
  assert_true(decoded.passes_no_live_boundary())
  let assessment = { ..resource.assessment, message_edge_count: 99 }
  assert_false({ ..resource, assessment, }.passes_no_live_boundary())
  assert_false(
    { ..resource, source_files_verified: true }.passes_no_live_boundary(),
  )
  assert_false(
    {
      ..resource,
      assessment: { ..resource.assessment, protocol_executed: true },
    }.passes_no_live_boundary(),
  )
  assert_false(
    {
      ..resource,
      assessment: { ..resource.assessment, monitor_executed: true },
    }.passes_no_live_boundary(),
  )
}
