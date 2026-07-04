///|
test "provider live execution handoff keeps moonecat dry run as command template" {
  let plan = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "moonecat", "scan", "windows-npcap", "", false, "", "_build/provider-harness-live",
    ),
  )
  let report = provider_harness_live_execution_handoff_report(plan, [])
  assert_true(report.passes())
  assert_eq(report.schema, provider_harness_live_execution_handoff_schema())
  assert_eq(report.status, "dry-run-command-ready")
  assert_eq(report.provider_cli_package, "MoonECAT/cmd/main")
  assert_eq(report.provider_interface_flag, "--if")
  assert_eq(report.provider_backend_arg, "native-windows-npcap")
  assert_eq(report.interface_name, "<INTERFACE_NAME>")
  assert_true(report.argv.any(fn(arg) { arg == "MoonECAT/cmd/main" }))
  assert_true(report.argv.any(fn(arg) { arg == "--backend" }))
  assert_true(report.argv.any(fn(arg) { arg == "native-windows-npcap" }))
  assert_true(report.argv.any(fn(arg) { arg == "<INTERFACE_NAME>" }))
  assert_true(!report.live_execution_authorized)
  assert_true(!report.may_open_device_when_run)
  assert_true(!report.executes_live_io_now)
  assert_true(report.requires_external_runner)
}

///|
test "provider live execution handoff authorizes exact moonecat command" {
  let plan = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "moonecat", "scan", "linux-raw", "eth0", true, "eth0", "_build/provider-harness-live",
    ),
  )
  let report = provider_harness_live_execution_handoff_report(plan, [])
  assert_true(report.passes())
  assert_eq(report.status, "live-command-ready")
  assert_eq(report.provider_backend_arg, "native-linux-raw")
  assert_true(report.live_execution_authorized)
  assert_true(report.may_open_device_when_run)
  assert_true(!report.executes_live_io_now)
  assert_true(report.command_text.contains("moon run MoonECAT/cmd/main"))
  assert_true(report.command_text.contains("--if eth0"))
}

///|
test "provider live execution handoff rejects profinet command without provider args" {
  let plan = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "profinet", "rpc-b4", "windows-npcap", "\\Device\\NPF_{TEST}", true, "\\Device\\NPF_{TEST}",
      "_build/provider-harness-live",
    ),
  )
  let report = provider_harness_live_execution_handoff_report(plan, [])
  assert_true(!report.passes())
  assert_eq(report.status, "blocked-missing-provider-args")
  assert_true(report.provider_args_required)
  assert_eq(report.provider_arg_count, 0)
  assert_true(report.policy_failure_count > 0)
  assert_true(!report.may_open_device_when_run)
}

///|
test "provider live execution handoff accepts profinet command with provider args" {
  let plan = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "profinet", "rpc-b4", "windows-npcap", "\\Device\\NPF_{TEST}", true, "\\Device\\NPF_{TEST}",
      "_build/provider-harness-live",
    ),
  )
  let report = provider_harness_live_execution_handoff_report(plan, [
    "192.168.0.10", "--period-us", "1000",
  ])
  assert_true(report.passes())
  assert_eq(report.status, "live-command-ready")
  assert_eq(report.provider_cli_package, "profinet_master/cmd/main")
  assert_eq(report.provider_interface_flag, "--iface")
  assert_eq(report.provider_backend_arg, "")
  assert_eq(report.provider_arg_count, 3)
  assert_true(report.command_text.contains("moon run profinet_master/cmd/main"))
  assert_true(report.command_text.contains("--iface '\\Device\\NPF_{TEST}'"))
  assert_true(report.command_text.contains("192.168.0.10 --period-us 1000"))
  assert_true(report.may_open_device_when_run)
  assert_true(!report.executes_live_io_now)
}

///|
test "provider live execution handoff omits interface flag for profinet udp helper" {
  let plan = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "profinet", "rpc-probe", "windows-npcap", "\\Device\\NPF_{TEST}", true, "\\Device\\NPF_{TEST}",
      "_build/provider-harness-live",
    ),
  )
  let report = provider_harness_live_execution_handoff_report(plan, [
    "192.168.0.10",
  ])
  assert_true(report.passes())
  assert_eq(report.status, "live-command-ready")
  assert_true(!report.provider_interface_required)
  assert_eq(report.provider_interface_flag, "")
  assert_eq(report.interface_name, "")
  assert_true(report.command_text.contains("moon run profinet_master/cmd/main"))
  assert_true(report.command_text.contains("rpc-probe 192.168.0.10"))
  assert_true(!report.command_text.contains("--iface"))
}

///|
test "provider live execution handoff blocks profinet root facade without cli entry" {
  let plan = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "profinet", "scan_dcp_devices", "windows-npcap", "\\Device\\NPF_{TEST}", true,
      "\\Device\\NPF_{TEST}", "_build/provider-harness-live",
    ),
  )
  let report = provider_harness_live_execution_handoff_report(plan, [])
  assert_true(!report.passes())
  assert_eq(report.status, "blocked-provider-cli-unavailable")
  assert_true(!report.provider_interface_required)
  assert_eq(report.policy_failure_count, 2)
  assert_true(!report.may_open_device_when_run)
}

///|
test "provider live execution handoff rejects blocked run plan" {
  let plan = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "profinet", "rpc-b4", "windows-npcap", "\\Device\\NPF_{TEST}", true, "", "_build/provider-harness-live",
    ),
  )
  let report = provider_harness_live_execution_handoff_report(plan, [
    "192.168.0.10",
  ])
  assert_true(!report.passes())
  assert_eq(report.status, "blocked-plan")
  assert_true(report.policy_failure_count > 0)
  assert_true(!report.may_open_device_when_run)
}

///|
test "provider live execution handoff lines expose execution boundary" {
  let plan = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "moonecat", "scan", "windows-npcap", "\\Device\\NPF_{TEST}", true, "\\Device\\NPF_{TEST}",
      "_build/provider-harness-live",
    ),
  )
  let report = provider_harness_live_execution_handoff_report(plan, [])
  let lines = provider_harness_live_execution_handoff_lines(report)
  assert_eq(lines.length(), 6)
  assert_true(lines[0].contains("status=live-command-ready"))
  assert_true(lines[1].contains("executable=moon"))
  assert_true(lines[2].contains("provider_args_required=false"))
  assert_true(lines[3].contains("executes_live_io_now=false"))
  assert_true(lines[3].contains("requires_external_runner=true"))
  assert_true(lines[4].contains("protocol_stack_dependency=none"))
  assert_true(lines[4].contains("live_evidence_claim=false"))
}
