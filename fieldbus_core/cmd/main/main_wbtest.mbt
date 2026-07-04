///|
test "provider harness command lines include both providers by default" {
  let lines = provider_handoff_lines("all")
  assert_true(lines.any(fn(line) { line.contains("provider=moonecat") }))
  assert_true(lines.any(fn(line) { line.contains("provider=profinet") }))
  assert_true(lines.any(fn(line) { line.contains("command=list-if") }))
  assert_true(lines.any(fn(line) { line.contains("command=rpc-b4") }))
}

///|
test "provider harness command lines keep no-live boundary visible" {
  let moonecat = provider_handoff_lines("moonecat")
  assert_true(moonecat[0].contains("live_default_open_allowed_count=0"))
  assert_true(moonecat[0].contains("lockwire_dependency_count=0"))
  assert_true(moonecat[0].contains("live_evidence_present=false"))
  assert_true(
    moonecat.all(fn(line) { !line.contains("live_evidence_present=true") }),
  )
}

///|
test "unknown provider is rejected without fallback execution" {
  let lines = provider_handoff_lines("ethernet-ip")
  assert_eq(lines.length(), 1)
  assert_true(lines[0].contains("unknown-provider=ethernet-ip"))
}

///|
test "provider harness coverage exposes full windows linux command matrix" {
  let lines = provider_live_cli_coverage_lines()
  assert_eq(lines.length(), 88)
  assert_true(
    lines[0].contains("schema=fieldbus_core.provider-live-cli-coverage.v1"),
  )
  assert_true(lines[0].contains("status=pass"))
  assert_true(lines[0].contains("case_count=84"))
  assert_true(lines[0].contains("handoff_count=42"))
  assert_true(lines[1].contains("ethercat=20"))
  assert_true(lines[1].contains("profinet_root_facade=16"))
  assert_true(lines[2].contains("live_command_ready=68"))
  assert_true(lines[2].contains("blocked_provider_cli_unavailable=16"))
  assert_true(lines[3].contains("executes_live_io_now=0"))
  assert_true(lines[3].contains("live_evidence_claims=0"))
}

///|
test "provider harness coverage emits executable templates without running them" {
  let lines = provider_live_cli_coverage_lines()
  assert_true(
    lines.any(fn(line) {
      line.contains("case provider=moonecat command=scan") &&
      line.contains("target=windows-npcap") &&
      line.contains("live_status=live-command-ready") &&
      line.contains("moon run MoonECAT/cmd/main") &&
      line.contains("--backend native-windows-npcap") &&
      line.contains("--if '\\Device\\NPF_{ISOCHRONON_TEST}'") &&
      line.contains("executes_live_io_now=false")
    }),
  )
  assert_true(
    lines.any(fn(line) {
      line.contains("case provider=profinet command=rpc-b4") &&
      line.contains("target=linux-raw") &&
      line.contains("live_status=live-command-ready") &&
      line.contains("moon run profinet_master/cmd/main") &&
      line.contains("192.168.0.10") &&
      line.contains("may_open_device_when_run=true") &&
      line.contains("executes_live_io_now=false")
    }),
  )
}

///|
test "provider harness coverage keeps profinet root facade blocked" {
  let lines = provider_live_cli_coverage_lines()
  assert_true(
    lines.any(fn(line) {
      line.contains("case provider=profinet command=scan_dcp_devices") &&
      line.contains("target=windows-npcap") &&
      line.contains("expected_cli_available=false") &&
      line.contains("live_status=blocked-provider-cli-unavailable") &&
      line.contains("may_open_device_when_run=false")
    }),
  )
  assert_true(
    lines.all(fn(line) {
      !line.contains("executes_live_io_now=true") &&
      !line.contains("live_evidence_claim=true")
    }),
  )
}

///|
test "provider harness run plan command defaults to no live execution" {
  let lines = provider_harness_run_plan_lines(
    "moonecat", "scan", "windows-npcap", "", false, "", "_build/provider-harness-live",
  )
  assert_eq(lines.length(), 5)
  assert_true(lines[0].contains("status=dry-run-plan-ready"))
  assert_true(lines[2].contains("live_requested=false"))
  assert_true(lines[2].contains("executes_live_io_now=false"))
  assert_true(lines[2].contains("may_open_device_when_run=false"))
}

///|
test "provider harness run plan command exposes exact live authorization" {
  let lines = provider_harness_run_plan_lines(
    "profinet", "rpc-b4", "windows-npcap", "\\Device\\NPF_{TEST}", true, "\\Device\\NPF_{TEST}",
    "_build/provider-harness-live",
  )
  assert_eq(lines.length(), 5)
  assert_true(lines[0].contains("status=live-run-authorized"))
  assert_true(lines[2].contains("live_requested=true"))
  assert_true(lines[2].contains("live_authorized=true"))
  assert_true(lines[2].contains("executes_live_io_now=false"))
  assert_true(lines[2].contains("may_open_device_when_run=true"))
}

///|
test "provider harness run command emits moonecat argv template" {
  let lines = provider_harness_run_command_lines(
    "moonecat",
    "scan",
    "windows-npcap",
    "\\Device\\NPF_{TEST}",
    true,
    "\\Device\\NPF_{TEST}",
    "_build/provider-harness-live",
    [],
  )
  assert_eq(lines.length(), 6)
  assert_true(lines[0].contains("status=live-command-ready"))
  assert_true(lines[1].contains("moon run MoonECAT/cmd/main"))
  assert_true(lines[1].contains("--backend native-windows-npcap"))
  assert_true(lines[1].contains("--if '\\Device\\NPF_{TEST}'"))
  assert_true(lines[3].contains("executes_live_io_now=false"))
  assert_true(lines[3].contains("may_open_device_when_run=true"))
}

///|
test "provider harness run command requires profinet provider args when needed" {
  let blocked = provider_harness_run_command_lines(
    "profinet",
    "rpc-b4",
    "windows-npcap",
    "\\Device\\NPF_{TEST}",
    true,
    "\\Device\\NPF_{TEST}",
    "_build/provider-harness-live",
    [],
  )
  assert_true(blocked[0].contains("status=blocked-missing-provider-args"))
  assert_true(blocked[2].contains("provider_args_required=true"))
  let ready = provider_harness_run_command_lines(
    "profinet",
    "rpc-b4",
    "windows-npcap",
    "\\Device\\NPF_{TEST}",
    true,
    "\\Device\\NPF_{TEST}",
    "_build/provider-harness-live",
    ["192.168.0.10"],
  )
  assert_true(ready[0].contains("status=live-command-ready"))
  assert_true(ready[1].contains("moon run profinet_master/cmd/main"))
  assert_true(ready[1].contains("--iface '\\Device\\NPF_{TEST}'"))
  assert_true(ready[1].contains("192.168.0.10"))
}

///|
test "provider harness run command keeps profinet udp helper argv provider owned" {
  let lines = provider_harness_run_command_lines(
    "profinet",
    "rpc-probe",
    "windows-npcap",
    "\\Device\\NPF_{TEST}",
    true,
    "\\Device\\NPF_{TEST}",
    "_build/provider-harness-live",
    ["192.168.0.10"],
  )
  assert_true(lines[0].contains("status=live-command-ready"))
  assert_true(lines[1].contains("moon run profinet_master/cmd/main"))
  assert_true(lines[1].contains("rpc-probe 192.168.0.10"))
  assert_true(!lines[1].contains("--iface"))
  assert_true(lines[2].contains("interface_required=false"))
}
