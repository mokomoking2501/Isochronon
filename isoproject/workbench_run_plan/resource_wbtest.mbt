///|
test "E1 fixture plan is deterministic warning-only declaration evidence" {
  let resource = workbench_run_plan_fixture_resource(7)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "warning")
  assert_true(resource.declaration_valid)
  assert_eq(resource.project_revision, 7)
  assert_eq(resource.seed, 901)
  assert_eq(resource.profile_count, 2)
  assert_eq(resource.task_binding_count, 1)
  assert_eq(resource.application_binding_count, 1)
  assert_eq(resource.provider_binding_count, 1)
  assert_eq(resource.object_contract_status, "valid")
  assert_eq(resource.object_contract_binding_count, 1)
  assert_eq(resource.object_contract_requirement_count, 4)
  assert_eq(resource.compatible_object_contract_requirement_count, 4)
  assert_eq(resource.object_contract_issue_count, 0)
  assert_true(resource.object_contract_assessment.passes_static_boundary())
  assert_eq(resource.protocol_session_status, "valid")
  assert_eq(resource.protocol_session_binding_count, 1)
  assert_eq(resource.protocol_session_role_count, 2)
  assert_eq(resource.protocol_session_edge_count, 4)
  assert_eq(resource.protocol_projection_count, 2)
  assert_eq(resource.ready_protocol_projection_count, 2)
  assert_eq(resource.protocol_projected_step_count, 8)
  assert_eq(resource.protocol_projection_ready_step_count, 8)
  assert_eq(resource.compatible_protocol_edge_count, 4)
  assert_eq(resource.protocol_session_issue_count, 0)
  assert_true(resource.protocol_session_assessment.passes_static_boundary())
  assert_eq(resource.artifact_count, 9)
  assert_eq(resource.offline_artifact_count, 9)
  assert_eq(resource.wasm_timeline_artifact_count, 2)
  assert_eq(resource.bottom_layer_operator_artifact_count, 1)
  assert_true(has_issue(resource, "unused-runtime-profile"))
  assert_false(resource.runtime_executed)
  assert_false(resource.provider_connected)
  assert_false(resource.artifact_files_verified)
}

///|
test "run plan inspection rejects incompatible Object Contract requirements" {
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
  let resource = workbench_run_plan_resource(project, 8)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "invalid")
  assert_false(resource.declaration_valid)
  assert_eq(resource.object_contract_status, "invalid")
  assert_eq(resource.object_contract_requirement_count, 4)
  assert_eq(resource.incompatible_object_contract_requirement_count, 4)
  assert_eq(resource.object_contract_issue_count, 4)
  assert_true(has_issue(resource, "object-bounded-timing-on-unbounded-link"))
}

///|
test "run plan inspection rejects incompatible protocol role paths" {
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
  let resource = workbench_run_plan_resource(project, 9)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "invalid")
  assert_false(resource.declaration_valid)
  assert_eq(resource.protocol_session_status, "invalid")
  assert_eq(resource.protocol_session_edge_count, 4)
  assert_eq(resource.incompatible_protocol_edge_count, 4)
  assert_true(
    has_issue(resource, "protocol-bounded-message-on-unbounded-sender"),
  )
}

///|
test "four profile fixture exposes all E3 bindings and artifacts" {
  let project = @plan.iso_project_four_profile_fixture()
  let resource = workbench_run_plan_resource(project, 2)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "valid")
  assert_eq(resource.profile_count, 4)
  assert_eq(resource.task_binding_count, 4)
  assert_eq(resource.application_binding_count, 4)
  assert_eq(resource.provider_binding_count, 4)
  assert_eq(resource.artifact_count, 18)
  assert_eq(resource.bottom_layer_operator_artifact_count, 4)
  assert_eq(resource.issue_count, 0)
}

///|
test "run plan inspection reports invalid and ambiguous profile declarations" {
  let base = @project.iso_project_fixture()
  let project = {
    ..base,
    runtime_profiles: [
      @project.RuntimeProfile::make(
        id="dup",
        kind=@project.SimWasm,
        lockwire_backend="",
        trace_route="trace.one",
        evidence_policy="offline",
      ),
      @project.RuntimeProfile::make(
        id="dup",
        kind=@project.SimNative,
        lockwire_backend="native-sim",
        trace_route="",
        evidence_policy="",
      ),
      @project.RuntimeProfile::make(
        id="offline-live",
        kind=@project.Replay,
        lockwire_backend="replay-sim",
        trace_route="trace.replay",
        evidence_policy="offline",
        live_io_required=true,
      ),
      @project.RuntimeProfile::make(
        id="real-unmarked",
        kind=@project.RealLinux,
        lockwire_backend="linux-native",
        trace_route="trace.real",
        evidence_policy="live-required",
      ),
      @project.RuntimeProfile::make(
        id="",
        kind=@project.RealEmbedded,
        lockwire_backend="embedded-native",
        trace_route="trace.embedded",
        evidence_policy="board-evidence-required",
        live_io_required=true,
      ),
    ],
    tasks: [
      { ..base.tasks[0], runtime_profile_id: "dup" },
      @project.TaskConfig::make(
        id="missing-task",
        runtime_profile_id="missing",
        period_ns=1_000_000L,
        priority=6,
        deadline_ns=1_000_000L,
        clock_domain="sim",
      ),
    ],
  }
  let resource = workbench_run_plan_resource(project, 3)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(resource.status, "invalid")
  assert_false(resource.declaration_valid)
  for
    code in [
      "duplicate-runtime-profile-id", "invalid-runtime-profile-id", "invalid-lockwire-backend",
      "invalid-trace-route", "invalid-evidence-policy", "ambiguous-task-runtime-profile",
      "unknown-task-runtime-profile", "unused-runtime-profile", "offline-profile-live-requirement",
      "real-profile-planned-only", "real-profile-live-requirement-missing", "live-io-required-planned-only",
    ] {
    assert_true(has_issue(resource, code))
  }
  assert_true(resource.profiles.all(profile => !profile.may_execute_live_io))
  assert_true(resource.artifacts.all(artifact => artifact.offline_only))
  assert_true(
    resource.profiles.any(profile => profile.runtime_profile_id == ""),
  )
}

///|
test "real profile remains a warning-only non-executed plan" {
  let base = @project.iso_project_fixture()
  let project = {
    ..base,
    tasks: [{ ..base.tasks[0], runtime_profile_id: "real-linux" }],
    runtime_profiles: [
      @project.RuntimeProfile::make(
        id="real-linux",
        kind=@project.RealLinux,
        lockwire_backend="linux-native",
        trace_route="trace.real-linux",
        evidence_policy="live-evidence-required",
        live_io_required=true,
      ),
    ],
  }
  let resource = workbench_run_plan_resource(project, 4)
  assert_true(resource.passes_no_live_boundary())
  assert_true(resource.declaration_valid)
  assert_eq(resource.status, "warning")
  assert_eq(resource.live_profile_count, 1)
  assert_true(has_issue(resource, "real-profile-planned-only"))
  assert_true(has_issue(resource, "live-io-required-planned-only"))
  assert_false(resource.profiles[0].may_execute_live_io)
  assert_false(resource.runtime_executed)
}

///|
test "run plan resource is independent of semantic declaration order" {
  let base = @plan.iso_project_four_profile_fixture()
  let reordered = {
    ..base,
    runtime_profiles: base.runtime_profiles.rev(),
    tasks: base.tasks.rev(),
    applications: base.applications.rev(),
    device_tree: @project.DeviceTree::make(
      root_id=base.device_tree.root_id,
      devices=base.device_tree.devices.rev(),
    ),
  }
  assert_eq(
    workbench_run_plan_resource(base, 1).to_json_text(),
    workbench_run_plan_resource(reordered, 1).to_json_text(),
  )
}

///|
test "run plan JSON round trips and rejects verification flips" {
  let resource = workbench_run_plan_fixture_resource(1)
  let decoded : WorkbenchRunPlanResource = @json.from_json(
    @json.parse(resource.to_json_text()[:]),
  )
  assert_true(decoded == resource)
  assert_true(decoded.passes_no_live_boundary())
  assert_false(
    { ..resource, object_contract_requirement_count: 99 }.passes_no_live_boundary(),
  )
  assert_false(
    { ..resource, protocol_session_edge_count: 99 }.passes_no_live_boundary(),
  )
  assert_false(
    { ..resource, protocol_projection_count: 99 }.passes_no_live_boundary(),
  )
  assert_false(
    {
      ..resource,
      object_contract_assessment: {
        ..resource.object_contract_assessment,
        capability_verified: true,
      },
    }.passes_no_live_boundary(),
  )
  assert_false(
    {
      ..resource,
      protocol_session_assessment: {
        ..resource.protocol_session_assessment,
        protocol_executed: true,
      },
    }.passes_no_live_boundary(),
  )
  assert_false({ ..resource, runtime_executed: true }.passes_no_live_boundary())
  let changed = resource.profiles.copy()
  changed[0] = { ..changed[0], may_execute_live_io: true }
  assert_false({ ..resource, profiles: changed }.passes_no_live_boundary())
  let changed_artifacts = resource.artifacts.copy()
  changed_artifacts[0] = { ..changed_artifacts[0], route: "" }
  assert_false(
    { ..resource, artifacts: changed_artifacts }.passes_no_live_boundary(),
  )
  let changed_backend = resource.profiles.copy()
  changed_backend[0] = { ..changed_backend[0], lockwire_backend: "" }
  assert_false(
    { ..resource, profiles: changed_backend }.passes_no_live_boundary(),
  )
}

///|
fn has_issue(resource : WorkbenchRunPlanResource, code : String) -> Bool {
  resource.issues.any(issue => issue.code == code)
}
