///|
test "native preflight manifest policy accepts no-live dry-run manifest" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_preflight_manifest_schema())
  assert_eq(report.target, "native")
  assert_eq(report.command_count, 6)
  assert_eq(report.command_array_count, 6)
  assert_eq(report.executed_command_count, 6)
  assert_eq(report.actual_executed_command_count, 6)
  assert_eq(report.passed_command_count, 6)
  assert_eq(report.actual_passed_command_count, 6)
  assert_eq(report.failed_command_count, 0)
  assert_eq(report.may_open_nic_command_count, 0)
  assert_eq(report.required_command_failure_count, 0)
  assert_eq(report.command_shape_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "native preflight manifest policy rejects live attempt under no-live requirement" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json().replace(
      old="\"live_attempt_permitted\":false",
      new="\"live_attempt_permitted\":true",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.no_live_policy_failure_count, 1)
}

///|
test "native preflight manifest policy rejects command count mismatch" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json().replace(
      old="\"command_count\":6",
      new="\"command_count\":5",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.command_count, 5)
  assert_eq(report.command_array_count, 6)
  assert_true(report.command_count_failure_count > 0)
}

///|
test "native preflight manifest policy rejects npcap dry-run allow flag" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json().replace(
      old="\"--timeout-ms\",\"100\",\"--ethertype\"",
      new="\"--timeout-ms\",\"100\",\"--allow-send\",\"--ethertype\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.command_shape_failure_count, 1)
}

///|
test "native preflight manifest policy can require live attempt explicitly" {
  let requirement : NativePreflightPolicyRequirement = {
    require_no_live_attempt: false,
    require_live_attempt: true,
    allow_failed_commands: false,
    require_udp_loopback_smoke: false,
    require_npcap_no_live_dry_runs: false,
    require_raw_socket_no_live_dry_runs: false,
  }
  let report = native_preflight_manifest_policy_report_from_json(
    live_native_preflight_manifest_json(),
    requirement~,
  )
  assert_eq(report.parse_error_count, 0)
  assert_eq(report.contradictory_requirement_count, 0)
  assert_eq(report.no_live_policy_failure_count, 0)
  assert_eq(report.live_policy_failure_count, 0)
  assert_eq(report.command_count_failure_count, 0)
  assert_eq(report.command_state_failure_count, 0)
  assert_eq(report.required_command_failure_count, 0)
  assert_eq(report.command_shape_failure_count, 0)
  assert_true(report.passes())
  assert_true(report.live_attempt_permitted)
  assert_eq(report.may_open_nic_command_count, 1)
}

///|
fn valid_native_preflight_manifest_json() -> String {
  "{" +
  "\"schema\":\"lockwire.native-live-preflight.v1\"," +
  "\"run_status\":\"passed\"," +
  "\"target\":\"native\"," +
  "\"udp_loopback_smoke_included\":true," +
  "\"live_attempt_permitted\":false," +
  "\"command_count\":6," +
  "\"executed_command_count\":6," +
  "\"passed_command_count\":6," +
  "\"failed_command_count\":0," +
  "\"may_open_nic_command_count\":0," +
  "\"commands\":[" +
  command_json(
    1,
    "udp loopback smoke",
    "udp-loopback-smoke",
    "udp-loopback-smoke",
    [],
  ) +
  "," +
  command_json(
    2,
    "npcap interface discovery",
    "npcap-list-ifaces",
    "npcap-list-ifaces",
    [],
  ) +
  "," +
  command_json(
    3,
    "npcap send dry-run without interface or allow flag",
    "npcap-send-smoke",
    "npcap-send-smoke",
    ["--timeout-ms", "100", "--ethertype", "0x88b5"],
  ) +
  "," +
  command_json(
    4,
    "npcap roundtrip dry-run without interface or allow flags",
    "npcap-roundtrip-smoke",
    "npcap-roundtrip-smoke",
    ["--timeout-ms", "100", "--attempts", "3"],
  ) +
  "," +
  command_json(
    5,
    "npcap capture artifact dry-run without interface or allow flag",
    "npcap-capture-pcap",
    "npcap-capture-pcap",
    ["--out", "capture.pcap", "--timeout-ms", "100"],
  ) +
  "," +
  command_json(
    6,
    "raw socket dry-run without interface or allow flags",
    "raw-socket-smoke",
    "raw-socket-smoke",
    ["--timeout-ms", "100", "--attempts", "3"],
  ) +
  "]" +
  "}"
}

///|
fn live_native_preflight_manifest_json() -> String {
  "{" +
  "\"schema\":\"lockwire.native-live-preflight.v1\"," +
  "\"run_status\":\"passed\"," +
  "\"target\":\"native\"," +
  "\"udp_loopback_smoke_included\":true," +
  "\"live_attempt_permitted\":true," +
  "\"command_count\":1," +
  "\"executed_command_count\":1," +
  "\"passed_command_count\":1," +
  "\"failed_command_count\":0," +
  "\"may_open_nic_command_count\":1," +
  "\"commands\":[" +
  live_command_json(
    1,
    "npcap send smoke",
    "npcap-send-smoke",
    "npcap-send-smoke",
    ["--iface", "manual-iface", "--allow-send"],
  ) +
  "]" +
  "}"
}

///|
fn command_json(
  index : Int,
  name : String,
  command : String,
  first_arg : String,
  rest : Array[String],
) -> String {
  command_json_with_may_open(index, name, command, first_arg, rest, false)
}

///|
fn live_command_json(
  index : Int,
  name : String,
  command : String,
  first_arg : String,
  rest : Array[String],
) -> String {
  command_json_with_may_open(index, name, command, first_arg, rest, true)
}

///|
fn command_json_with_may_open(
  index : Int,
  name : String,
  command : String,
  first_arg : String,
  rest : Array[String],
  may_open : Bool,
) -> String {
  "{\"index\":\{index}," +
  "\"name\":\"\{name}\"," +
  "\"may_open_nic\":\{bool_json(may_open)}," +
  "\"command\":\"moon run lockwire/cmd/main -- \{command}\"," +
  "\"args\":[\"\{first_arg}\"\{extra_args_json(rest)}]," +
  "\"executed\":true," +
  "\"exit_code\":0," +
  "\"status\":\"passed\"}"
}

///|
fn extra_args_json(args : ArrayView[String]) -> String {
  let mut text = ""
  for arg in args {
    text = text + ",\"\{arg}\""
  }
  text
}

///|
fn bool_json(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
