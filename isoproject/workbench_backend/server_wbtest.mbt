///|
test "plan endpoint preserves no-live boundary" {
  let body = workbench_backend_plan_text(workbench_backend_config())
  assert_true(body.contains("schema=isoproject.workbench-backend.plan-api.v1"))
  assert_true(body.contains("schema=isoproject.workbench-server-plan.v1"))
  assert_true(body.contains("server_executes_live_io_now=false"))
  assert_true(body.contains("live_evidence_claim=false"))
}

///|
test "readonly project and task resources preserve not observed boundary" {
  let project = workbench_backend_project_tree_json()
  let tasks = workbench_backend_tasks_json()
  assert_true(project.contains("isoproject.workbench.project-tree.v1"))
  assert_true(project.contains("\"project_id\":\"iso.demo.axis\""))
  assert_true(project.contains("\"live_observed\":false"))
  assert_true(tasks.contains("isoproject.workbench.tasks.v1"))
  assert_true(tasks.contains("\"runtime_status\":\"not-observed\""))
  assert_true(tasks.contains("\"running_count\":0"))
  assert_true(tasks.contains("\"live_observed\":false"))
}

///|
test "browser shell loads real resource endpoints" {
  assert_true(workbench_index_html.contains("IsoProject Workbench"))
  assert_true(workbench_index_html.contains("id=\"project-tree\""))
  assert_true(workbench_index_html.contains("id=\"task-body\""))
  assert_true(workbench_index_html.contains("src=\"/workbench.js\""))
  assert_true(workbench_frontend_js.contains("/api/project/tree"))
  assert_true(workbench_frontend_js.contains("/api/tasks"))
  assert_true(workbench_frontend_js.contains("runtime_status"))
  assert_true(workbench_index_html.contains("not observed"))
}

///|
test "interfaces endpoint is planned handoff not live enumeration" {
  let body = workbench_backend_interfaces_text(workbench_backend_config())
  assert_true(
    body.contains("schema=isoproject.workbench-backend.interfaces.v1"),
  )
  assert_true(body.contains("status=planned"))
  assert_true(body.contains("server_opens_nic_now=false"))
  assert_true(body.contains("npcap-list-ifaces"))
}

///|
test "live route endpoint refuses even when plan is live ready" {
  let iface = "\\Device\\NPF_{ISOCHRONON_TEST}"
  let body = workbench_backend_live_route_refusal_text(
    workbench_backend_config(
      allow_live=true,
      interface_name=iface,
      confirm_interface_name=iface,
    ),
  )
  assert_true(body.contains("status=refused"))
  assert_true(body.contains("http_status=403"))
  assert_true(body.contains("deployment_status=live-ready"))
  assert_true(body.contains("server_route_may_open_nic_now=false"))
}

///|
test "backend config parses same live flags as CLI plan" {
  let config = parse_backend_config([
    "workbench_backend", "--host", "127.0.0.1", "--port", "8787", "--adapter", "npcap",
    "--iface", "\\Device\\NPF_{ISOCHRONON_TEST}", "--confirm-interface", "\\Device\\NPF_{ISOCHRONON_TEST}",
    "--artifact-dir", "_build/e5b", "--allow-live",
  ])
  assert_eq(config.workbench_config.port, 8787)
  assert_eq(config.workbench_config.adapter, "npcap")
  assert_true(config.workbench_config.allow_live)
  assert_eq(config.workbench_config.artifact_dir, "_build/e5b")
}
