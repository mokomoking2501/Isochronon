///|
test "run plan fixture covers four offline runtime profiles" {
  let plan = iso_project_run_plan_fixture(seed=901)
  assert_eq(plan.project_id, "iso.demo.axis.plan")
  assert_eq(plan.profile_count(), 4)
  assert_eq(plan.device_capabilities.length(), 2)
  assert_true(plan.device_capabilities.all(capability => capability.declared))
  assert_eq(plan.object_contract_assessment.requirement_count, 4)
  assert_eq(plan.object_contract_assessment.issue_count, 0)
  assert_eq(plan.protocol_session_assessment.declared_role_count, 2)
  assert_eq(plan.protocol_session_assessment.message_edge_count, 4)
  assert_eq(plan.protocol_session_assessment.projection_count, 2)
  assert_eq(plan.protocol_session_assessment.projected_step_count, 8)
  assert_eq(plan.protocol_session_assessment.monitor_ready_step_count, 8)
  assert_eq(plan.protocol_session_assessment.issue_count, 0)
  assert_true(plan.passes_offline_boundary())
  assert_eq(plan.live_profile_count, 0)
  assert_eq(plan.bottom_layer_operator_artifact_count, 4)
  assert_true(plan.profile_for("sim-native") is Some(_))
  assert_true(plan.profile_for("sim-wasm") is Some(_))
  assert_true(plan.profile_for("replay") is Some(_))
  assert_true(plan.profile_for("fault-campaign") is Some(_))
}

///|
test "sim wasm plan carries timeline event stream and viewer artifacts" {
  let plan = iso_project_run_plan_fixture(seed=901)
  guard plan.profile_for("sim-wasm") is Some(wasm_profile) else {
    fail("expected sim-wasm profile")
  }
  assert_true(wasm_profile.has_artifact(WasmTimelineEventStream))
  assert_true(wasm_profile.has_artifact(WasmTimelineViewer))
  assert_true(wasm_profile.has_artifact(BottomLayerOperatorAcceptanceReport))
  assert_true(wasm_profile.provider_slots == ["moonecat-provider"])
  assert_true(wasm_profile.task_ids == ["fast-cycle-wasm"])
  assert_eq(plan.wasm_timeline_artifact_count, 2)
  let text = plan.to_text()
  assert_true(text.contains("lockwire.wasm.timeline-event-stream.v1"))
  assert_true(text.contains("lockwire.wasm.timeline-viewer.v1"))
  assert_true(text.contains("consumer=lockwire/wasm"))
}

///|
test "run plan digest and text report are deterministic" {
  let first = iso_project_run_plan_fixture(seed=901)
  let second = iso_project_run_plan_fixture(seed=901)
  let different_seed = iso_project_run_plan_fixture(seed=902)
  assert_true(first.digest == second.digest)
  assert_true(first.to_text() == second.to_text())
  assert_true(first.digest != different_seed.digest)
  assert_true(first.to_text().contains("schema=isoproject.run-test-plan.v1"))
  assert_true(first.to_text().contains("no_live_io=true"))
  assert_true(first.to_text().contains("device_capability_count=2"))
  assert_true(first.to_text().contains("e2_strength=strong-delta"))
  assert_true(first.to_text().contains("object_contract_requirement_count=4"))
  assert_true(first.to_text().contains("object_requirement=12:axis-control|"))
  assert_true(first.to_text().contains("protocol_session_edge_count=4"))
  assert_true(first.to_text().contains("protocol_projection_count=2"))
  assert_true(first.to_text().contains("protocol_projected_step_count=8"))
  assert_true(first.to_text().contains("protocol_edge=12:axis-control|"))
  assert_true(first.to_text().contains("protocol_projection=12:axis-control|"))
  assert_true(first.to_text().contains("protocol_local_step=12:axis-control|"))
  assert_true(
    first.to_text().contains("bottom_layer_operator_artifact_count=4"),
  )
  assert_true(first.to_text().contains("bottom-layer-operator-acceptance"))
}

///|
test "run plan is independent of semantic declaration order" {
  let base = iso_project_four_profile_fixture()
  let reordered = {
    ..base,
    runtime_profiles: base.runtime_profiles.rev(),
    tasks: base.tasks.rev(),
    applications: base.applications
    .rev()
    .map(application => {
      ..application,
      protocol_role_bindings: application.protocol_role_bindings.rev(),
    }),
    device_tree: @project.DeviceTree::make(
      root_id=base.device_tree.root_id,
      devices=base.device_tree.devices.rev(),
    ),
  }
  let first = iso_project_run_test_plan(base, seed=904)
  let second = iso_project_run_test_plan(reordered, seed=904)
  assert_eq(first.to_text(), second.to_text())
  assert_true(first.digest == second.digest)
}

///|
test "plan from E1 fixture stays offline and includes wasm artifact" {
  let plan = iso_project_run_test_plan(@project.iso_project_fixture(), seed=77)
  assert_eq(plan.profile_count(), 2)
  assert_true(plan.passes_offline_boundary())
  assert_eq(plan.wasm_timeline_artifact_count, 2)
  guard plan.profile_for("sim-native") is Some(native_profile) else {
    fail("expected sim-native profile")
  }
  assert_true(native_profile.provider_slots.is_empty())
  assert_true(native_profile.task_ids.is_empty())
  guard plan.profile_for("sim-wasm") is Some(wasm_profile) else {
    fail("expected sim-wasm profile")
  }
  assert_true(wasm_profile.task_ids == ["fast-cycle"])
  assert_true(wasm_profile.provider_slots == ["moonecat-provider"])
  assert_true(wasm_profile.has_artifact(BottomLayerOperatorAcceptanceReport))
}

///|
test "run plan digest changes with declared capability components" {
  let base = @project.iso_project_fixture()
  let changed_device = {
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
  let changed = {
    ..base,
    device_tree: @project.DeviceTree::make(root_id=base.device_tree.root_id, devices=[
      base.device_tree.devices[0],
      changed_device,
    ]),
  }
  let strict_plan = iso_project_run_test_plan(base, seed=905)
  let changed_plan = iso_project_run_test_plan(changed, seed=905)
  assert_true(strict_plan.digest != changed_plan.digest)
  assert_true(strict_plan.to_text() != changed_plan.to_text())
  assert_true(changed_plan.to_text().contains("e2_strength=logical-quantile"))
  assert_true(changed_plan.to_text().contains("partition_faults_required=true"))
}

///|
test "run plan digest records unresolved Object Contract catalog requirements" {
  let base = @project.iso_project_fixture()
  let assets = base.libraries.assets.copy()
  assets[1] = { ..assets[1], symbol: "unknown_contract_registry" }
  let changed = {
    ..base,
    libraries: @project.LibraryRegistry::make(
      assets~,
      provider_slots=base.libraries.provider_slots,
    ),
  }
  let valid = iso_project_run_test_plan(base, seed=906)
  let unresolved = iso_project_run_test_plan(changed, seed=906)
  assert_true(valid.digest != unresolved.digest)
  assert_true(valid.to_text() != unresolved.to_text())
  assert_eq(unresolved.object_contract_assessment.status, "invalid")
  assert_true(
    unresolved.to_text().contains("unresolved-object-contract-registry"),
  )
  assert_true(unresolved.passes_offline_boundary())
}

///|
test "run plan digest records protocol role device bindings" {
  let base = @project.iso_project_fixture()
  let application = base.applications[0]
  let changed = {
    ..base,
    applications: [
      {
        ..application,
        protocol_role_bindings: application.protocol_role_bindings.map(binding => {
          ..binding,
          device_id: if binding.device_id == "cell-0" {
            "axis-1"
          } else {
            "cell-0"
          },
        }),
      },
    ],
  }
  let first = iso_project_run_test_plan(base, seed=907)
  let second = iso_project_run_test_plan(changed, seed=907)
  assert_true(first.digest != second.digest)
  assert_true(first.to_text() != second.to_text())
  assert_eq(second.protocol_session_assessment.status, "valid")
  assert_true(second.passes_offline_boundary())
}

///|
test "real profile can be planned without live execution" {
  let project = @project.IsoProject::make(
    id="iso.demo.real.boundary",
    name="Real boundary project",
    device_tree=@project.DeviceTree::make(root_id="cell", devices=[
      @project.DeviceNode::make(
        id="cell",
        label="Cell",
        family="workcell",
        provider_slot="moonecat-provider",
        runtime_target="real-linux",
        capabilities=@project.LinkCapabilityVector::make(
          single_initiator=true,
          bounded_delay=true,
          total_order_delivery=true,
          partition_possible=false,
          clock_sync=@project.Physical,
        ),
      ),
    ]),
    applications=[
      @project.Application::make(
        id="app",
        label="App",
        device_id="cell",
        task_ids=["real-task"],
        object_set_assets=["axis-object-contracts"],
        protocol_session_assets=["cia402-enable-fault-reset"],
        library_assets=["lockwire-runtime-substrate"],
      ),
    ],
    tasks=[
      @project.TaskConfig::make(
        id="real-task",
        runtime_profile_id="real-linux",
        period_ns=1_000_000L,
        priority=5,
        deadline_ns=1_000_000L,
        clock_domain="real",
      ),
    ],
    libraries=@project.iso_project_library_registry_fixture(),
    runtime_profiles=[
      @project.RuntimeProfile::make(
        id="real-linux",
        kind=RealLinux,
        lockwire_backend="linux-native",
        trace_route="trace.real-linux",
        evidence_policy="live-evidence-required",
        live_io_required=true,
      ),
    ],
  )
  let plan = iso_project_run_test_plan(project, seed=903)
  assert_eq(plan.live_profile_count, 1)
  assert_true(plan.passes_offline_boundary())
  guard plan.profile_for("real-linux") is Some(real_profile) else {
    fail("expected real-linux profile")
  }
  assert_true(real_profile.live_io_required)
  assert_false(real_profile.may_execute_live_io)
  assert_false(real_profile.has_artifact(WasmTimelineEventStream))
  assert_true(real_profile.has_artifact(BottomLayerOperatorAcceptanceReport))
}
