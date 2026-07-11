///|
test "run plan fixture covers four offline runtime profiles" {
  let plan = iso_project_run_plan_fixture(seed=901)
  assert_eq(plan.project_id, "iso.demo.axis.plan")
  assert_eq(plan.profile_count(), 4)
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
    applications: base.applications.rev(),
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
