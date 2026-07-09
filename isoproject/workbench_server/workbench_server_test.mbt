///|
test "workbench server plan is no-live safe by default" {
  let plan = workbench_server_plan()
  assert_true(plan.passes_contract())
  assert_eq(plan.deployment_status, "no-live")
  assert_true(!plan.live_ready())
  assert_true(!plan.server_executes_live_io_now)
  assert_true(!plan.may_open_nic_when_route_invoked)
  assert_eq(plan.live_route_count, 4)
  assert_eq(plan.npcap_route_count, 4)
}

///|
test "workbench server live gate requires exact npcap interface confirmation" {
  let iface = "\\Device\\NPF_{ISOCHRONON_TEST}"
  let plan = workbench_server_plan(
    config=workbench_server_config(
      allow_live=true,
      interface_name=iface,
      confirm_interface_name=iface,
    ),
  )
  assert_true(plan.passes_contract())
  assert_true(plan.live_ready())
  assert_true(plan.live_gate_satisfied)
  assert_true(plan.exact_interface_confirmed)
  assert_true(plan.may_open_nic_when_route_invoked)
  assert_true(
    plan.routes.any(fn(route) {
      route.path == "/api/provider/profinet/scan" &&
      route.command_preview.contains("--allow-live") &&
      route.command_preview.contains(
        "--iface \"\\Device\\NPF_{ISOCHRONON_TEST}\"",
      ) &&
      route.may_open_nic_when_invoked
    }),
  )
}

///|
test "workbench server blocks mismatched confirmation" {
  let plan = workbench_server_plan(
    config=workbench_server_config(
      allow_live=true,
      interface_name="\\Device\\NPF_{ONE}",
      confirm_interface_name="\\Device\\NPF_{TWO}",
    ),
  )
  assert_true(plan.passes_contract())
  assert_eq(plan.deployment_status, "blocked-interface-confirmation")
  assert_true(!plan.live_gate_satisfied)
  assert_true(!plan.may_open_nic_when_route_invoked)
  assert_true(plan.blocker is Some(_))
  assert_true(plan.routes.all(fn(route) { !route.may_open_nic_when_invoked }))
}

///|
test "workbench server blocks allow live without interface" {
  let plan = workbench_server_plan(
    config=workbench_server_config(allow_live=true),
  )
  assert_true(plan.passes_contract())
  assert_eq(plan.deployment_status, "blocked-missing-interface")
  assert_true(!plan.live_gate_satisfied)
  assert_true(
    plan.routes.any(fn(route) {
      route.command_preview.contains("\"<NPF_INTERFACE_NAME>\"")
    }),
  )
}

///|
test "workbench server blocks non npcap interface shape" {
  let plan = workbench_server_plan(
    config=workbench_server_config(
      allow_live=true,
      interface_name="NPF_PLACEHOLDER",
      confirm_interface_name="NPF_PLACEHOLDER",
    ),
  )
  assert_true(plan.passes_contract())
  assert_eq(plan.deployment_status, "blocked-npcap-interface")
  assert_true(!plan.live_gate_satisfied)
  assert_true(!plan.may_open_nic_when_route_invoked)
}

///|
test "workbench server line output keeps live evidence claim false" {
  let lines = workbench_server_plan_lines(workbench_server_plan())
  assert_true(lines[0].contains("schema=isoproject.workbench-server-plan.v1"))
  assert_true(lines[2].contains("server_executes_live_io_now=false"))
  assert_true(lines[2].contains("live_evidence_claim=false"))
  assert_true(
    lines.any(fn(line) {
      line.contains("path=/api/diagnostics/capture") &&
      line.contains("produces_artifact=true")
    }),
  )
}
