///|
test "project tree resource preserves typed hierarchy and bindings" {
  let resource = workbench_project_tree_resource(@project.iso_project_fixture())
  assert_eq(resource.schema, "isoproject.workbench.project-tree.v1")
  assert_eq(resource.project_id, "iso.demo.axis")
  assert_eq(resource.root_id, "cell-0")
  assert_eq(resource.node_count, 2)
  assert_eq(resource.application_count, 1)
  assert_true(!resource.live_observed)
  guard resource.nodes[1]
    is {
      id: "axis-1",
      parent_id: Some("cell-0"),
      application_ids: ["axis-control"],
      task_ids: ["fast-cycle"],
      source_status: "configured",
      ..,
    } else {
    fail("expected axis node bindings")
  }
}

///|
test "task resource separates configuration from runtime observation" {
  let resource = workbench_task_resource(@project.iso_project_fixture())
  assert_eq(resource.schema, "isoproject.workbench.tasks.v1")
  assert_eq(resource.lint_status, "pass")
  assert_eq(resource.task_count, 1)
  assert_eq(resource.configured_count, 1)
  assert_eq(resource.not_observed_count, 1)
  assert_eq(resource.running_count, 0)
  assert_eq(resource.failed_count, 0)
  assert_true(!resource.live_observed)
  guard resource.tasks[0]
    is {
      id: "fast-cycle",
      runtime_profile_id: "sim-wasm",
      runtime_kind: "sim-wasm",
      lockwire_backend: "wasm-sim",
      period_ns: Some("1000000"),
      deadline_ns: Some("1000000"),
      device_ids: ["axis-1"],
      configuration_status: "configured",
      runtime_status: "not-observed",
      live_io_required: false,
      ..,
    } else {
    fail("expected configured task without runtime observation")
  }
}

///|
test "task resource exposes invalid profile binding without inventing runtime" {
  let fixture = @project.iso_project_fixture()
  let project = {
    ..fixture,
    tasks: [
      @project.TaskConfig::make(
        id="bad-task",
        runtime_profile_id="missing-profile",
        period_ns=2_000_000L,
      ),
    ],
  }
  let resource = workbench_task_resource(project)
  assert_eq(resource.lint_status, "fail")
  assert_eq(resource.configured_count, 0)
  assert_eq(resource.invalid_count, 1)
  assert_eq(resource.tasks[0].configuration_status, "invalid-profile")
  assert_eq(resource.tasks[0].runtime_status, "not-observed")
  assert_true(!resource.live_observed)
}

///|
test "workbench resource JSON keeps stable schema and no-live markers" {
  let project_json = workbench_project_tree_resource(
    @project.iso_project_fixture(),
  ).to_json_text()
  let task_json = workbench_task_resource(@project.iso_project_fixture()).to_json_text()
  guard @json.parse(project_json[:])
    is {
      "schema": "isoproject.workbench.project-tree.v1",
      "live_observed": false,
      "node_count": 2,
      ..
    } else {
    fail("expected project tree JSON schema")
  }
  guard @json.parse(task_json[:])
    is {
      "schema": "isoproject.workbench.tasks.v1",
      "live_observed": false,
      "running_count": 0,
      "not_observed_count": 1,
      ..
    } else {
    fail("expected task JSON schema")
  }
}
