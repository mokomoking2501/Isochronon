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
