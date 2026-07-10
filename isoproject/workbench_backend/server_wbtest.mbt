///|
test "plan endpoint preserves no-live boundary" {
  let body = workbench_backend_plan_text(workbench_backend_config())
  assert_true(body.contains("schema=isoproject.workbench-backend.plan-api.v1"))
  assert_true(body.contains("schema=isoproject.workbench-server-plan.v1"))
  assert_true(body.contains("server_executes_live_io_now=false"))
  assert_true(body.contains("live_evidence_claim=false"))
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
