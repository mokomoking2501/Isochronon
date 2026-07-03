///|
test "native readiness gate policy accepts npcap summary" {
  let report = native_readiness_gate_policy_report_from_json(
    readiness_summary_json(adapter="npcap"),
  )
  assert_eq(
    native_readiness_gate_policy_schema(),
    "lockwire.native-readiness-gate.v1",
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_readiness_gate_policy_schema())
  assert_eq(report.status, "passed")
  assert_eq(report.target, "native")
  assert_eq(report.adapter, "npcap")
  assert_eq(report.policy_count, 5)
  assert_eq(report.expected_policy_count, 5)
  assert_eq(report.missing_policy_count, 0)
  assert_eq(report.unexpected_policy_count, 0)
  assert_eq(report.runner_exit_code, 0)
  assert_eq(report.checker_exit_code, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "native readiness gate policy accepts raw socket summary" {
  let report = native_readiness_gate_policy_report_from_json(
    readiness_summary_json(
      adapter="raw-socket",
      include_npcap=false,
      include_raw=true,
    ),
  )
  assert_true(report.passes())
  assert_eq(report.policy_count, 5)
  assert_eq(report.expected_policy_count, 5)
}

///|
test "native readiness gate policy accepts combined adapter summary" {
  let report = native_readiness_gate_policy_report_from_json(
    readiness_summary_json(adapter="both", include_npcap=true, include_raw=true),
  )
  assert_true(report.passes())
  assert_eq(report.policy_count, 7)
  assert_eq(report.expected_policy_count, 7)
}

///|
test "native readiness gate policy accepts auto adapter summary" {
  let report = native_readiness_gate_policy_report_from_json(
    readiness_summary_json(adapter="auto", include_npcap=true, include_raw=true),
  )
  assert_true(report.passes())
  assert_eq(report.policy_count, 7)
  assert_eq(report.expected_policy_count, 7)
}

///|
test "native readiness gate policy rejects missing adapter policy" {
  let report = native_readiness_gate_policy_report_from_json(
    readiness_summary_json(adapter="both", include_raw=false),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_policy_count, 2)
}

///|
test "native readiness gate policy rejects extra adapter policy" {
  let report = native_readiness_gate_policy_report_from_json(
    readiness_summary_json(adapter="npcap", include_raw=true),
  )
  assert_true(!report.passes())
  assert_eq(report.unexpected_policy_count, 2)
}

///|
test "native readiness gate policy rejects command failure" {
  let report = native_readiness_gate_policy_report_from_json(
    readiness_summary_json(adapter="npcap", checker_exit_code=1),
  )
  assert_true(!report.passes())
  assert_eq(report.checker_exit_code, 1)
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native readiness gate policy rejects status drift" {
  let report = native_readiness_gate_policy_report_from_json(
    readiness_summary_json(adapter="npcap", status="failed"),
  )
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
}

///|
test "native readiness gate policy rejects malformed json" {
  let report = native_readiness_gate_policy_report_from_json("{")
  assert_true(!report.passes())
  assert_eq(report.parse_error_count, 1)
}

///|
fn readiness_summary_json(
  adapter~ : String,
  status? : String = "passed",
  include_npcap? : Bool = true,
  include_raw? : Bool = false,
  runner_exit_code? : Int = 0,
  checker_exit_code? : Int = 0,
) -> String {
  let raw_policy = if include_raw {
    ",\"RequireRawSocketInterfaceDiscovery\",\"RequireRawSocketNoLiveDryRuns\""
  } else {
    ""
  }
  let npcap_policy = if include_npcap {
    ",\"RequireNpcapInterfaceDiscovery\",\"RequireNpcapNoLiveDryRuns\""
  } else {
    ""
  }
  let runner = readiness_command_json(
    "native no-live preflight runner", runner_exit_code,
  )
  let checker = readiness_command_json(
    "native preflight manifest checker", checker_exit_code,
  )
  "{\"schema\":\"lockwire.native-readiness-gate.v1\",\"generated_at_utc\":\"2026-07-03T00:00:00Z\",\"status\":\"\{status}\",\"error\":\"\",\"target\":\"native\",\"adapter\":\"\{adapter}\",\"out_dir\":\"_build\\\\lockwire-native-readiness\",\"manifest_path\":\"_build\\\\lockwire-native-readiness\\\\preflight-manifest.json\",\"summary_path\":\"_build\\\\lockwire-native-readiness\\\\readiness-summary.json\",\"policies\":[\"RequireNoLiveAttempt\",\"RequireEnvironmentSnapshot\",\"RequireUdpLoopbackSmoke\"\{npcap_policy}\{raw_policy}],\"min_npcap_interface_count\":1,\"min_raw_socket_interface_count\":0,\"runner\":\{runner},\"checker\":\{checker}}"
}

///|
fn readiness_command_json(name : String, exit_code : Int) -> String {
  "{\"name\":\"\{name}\",\"exit_code\":\{exit_code},\"stdout_path\":\"_build\\\\stdout.txt\",\"stdout_bytes\":128,\"stdout_sha256\":\"0123456789abcdef\",\"stderr_path\":\"_build\\\\stderr.txt\",\"stderr_bytes\":0,\"stderr_sha256\":\"e3b0c44298fc1c149afbf4c8996fb924\"}"
}
