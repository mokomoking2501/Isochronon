///|
fn moonecat_workbench_action_request(
  surface : @workbench_api.EtherCatWorkbenchReadModel,
  action : @workbench_api.EtherCatActionKind,
) -> @workbench_api.EtherCatActionRequest {
  {
    schema: "isochronon.workbench.ethercat-action.v1",
    request_id: "workbench-action-1",
    action,
    expected_project_revision_digest: surface.project_revision_digest,
    expected_runnable_digest: surface.runnable_digest,
    expected_operation_digest: surface.run_control.operation_digest,
    target_identity: surface.target_identity,
    device_node_id: None,
    object_index: None,
    object_subindex: None,
    input_digest: None,
    permit_digest: None,
    grant_digest: None,
  }
}

///|
test "Workbench projects all EtherCAT sections from one final immutable plan" {
  let app = try! default_workbench_application()
  let surface = try! app.ethercat()
  assert_true(surface.passes_boundary())
  @debug.assert_eq(surface.provider_id, "moonecat")
  @debug.assert_eq(surface.run_control.operation_id, "moonecat.run-cyclic")
  @debug.assert_eq(surface.run_control.operation_revision, 4)
  @debug.assert_eq(
    surface.run_control.result_schema_id,
    "moonecat.run-cyclic-result.v4",
  )
  @debug.assert_eq(surface.run_control.selected_mode, "native")
  assert_false(surface.active_project_selected)
  @debug.assert_eq(surface.bus_topology.devices.length(), 1)
  @debug.assert_eq(
    surface.bus_topology.devices[0].configured_station_address,
    0x1001U,
  )
  @debug.assert_eq(surface.profile_mapping.application_input_octets, 21)
  @debug.assert_eq(surface.profile_mapping.application_output_octets, 25)
  @debug.assert_eq(surface.profile_mapping.devices[0].input_byte_offset, 25)
  @debug.assert_eq(surface.profile_mapping.devices[0].output_byte_offset, 0)
  @debug.assert_eq(surface.pdo.input_octets, 21)
  @debug.assert_eq(surface.pdo.output_octets, 25)
  @debug.assert_eq(surface.pdo.datagram_count, 2)
  @debug.assert_eq(surface.pdo.expected_wkc, 2)
  @debug.assert_eq(surface.sdo_od.coe_device_count, 1)
  @debug.assert_eq(surface.dc_timing.mode, "free-run")
  @debug.assert_eq(surface.actions.length(), 15)
  assert_true(surface.actions.all(action => !action.enabled))
  let mutable_projection = surface.actions
  mutable_projection.clear()
  @debug.assert_eq((try! app.ethercat()).actions.length(), 15)
}

///|
test "Workbench EtherCAT action gate rejects before every side effect" {
  let app = try! default_workbench_application()
  let surface = try! app.ethercat()
  let request = moonecat_workbench_action_request(
    surface,
    @workbench_api.EtherCatStartRun,
  )
  let response = try! app.submit_ethercat_action(request)
  assert_true(response.passes_boundary())
  @debug.assert_eq(response.disposition, @workbench_api.EtherCatActionBlocked)
  assert_false(response.executed)
  @debug.assert_eq(response.gates.length(), 10)
  assert_true(
    response.gates.any(gate => gate.gate == "project-revision" && gate.passed),
  )
  assert_true(
    response.gates.any(gate => {
      gate.gate == "action-registration" && !gate.passed
    }),
  )
  assert_true(
    response.gates.any(gate => gate.gate == "active-project" && !gate.passed),
  )
  assert_true(
    response.gates.any(gate => {
      gate.gate == "production-admission" && !gate.passed
    }),
  )
  assert_true(response.gates.any(gate => gate.gate == "permit" && !gate.passed))
  let forged_authority = {
    ..request,
    request_id: "workbench-action-forged-authority",
    permit_digest: Some("a".repeat(64)),
    grant_digest: Some("b".repeat(64)),
  }
  let forged_response = try! app.submit_ethercat_action(forged_authority)
  assert_true(
    forged_response.gates.any(gate => gate.gate == "permit" && !gate.passed),
  )
  assert_true(
    forged_response.gates.any(gate => gate.gate == "grant" && !gate.passed),
  )
  assert_false(forged_response.executed)
  let stale = {
    ..request,
    request_id: "workbench-action-stale",
    expected_project_revision_digest: "0".repeat(64),
  }
  let stale_response = try! app.submit_ethercat_action(stale)
  assert_true(
    stale_response.gates.any(gate => {
      gate.gate == "project-revision" && !gate.passed
    }),
  )
  assert_false(stale_response.executed)
}
