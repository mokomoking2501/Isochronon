///|
test "provider harness exec summary accepts no-live command template" {
  let report = provider_harness_exec_summary_policy_report_from_json(
    provider_exec_summary_json(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, provider_harness_exec_summary_schema())
  assert_eq(
    report.handoff_schema,
    provider_harness_live_execution_handoff_schema(),
  )
  assert_eq(report.status, "passed")
  assert_eq(report.handoff_status, "dry-run-command-ready")
  assert_eq(report.provider, "moonecat")
  assert_eq(report.handoff_command, "scan")
  assert_true(!report.live_execution_authorized)
  assert_true(!report.executes_live_io_now)
  assert_true(!report.may_open_device_when_run)
  assert_true(report.requires_external_runner)
  assert_eq(report.provider_arg_count, report.request_provider_arg_count)
  assert_true(!report.provider_command_execution_requested)
  assert_true(!report.provider_command_executed)
  assert_eq(report.artifact_count, 2)
  assert_eq(report.present_artifact_count, 2)
}

///|
test "provider harness exec summary accepts authorized handoff without executing provider" {
  let report = provider_harness_exec_summary_policy_report_from_json(
    provider_exec_summary_json(
      provider="profinet",
      request_handoff="rpc-b4",
      handoff="rpc-b4",
      status="live-command-ready",
      cli_package="profinet_master/cmd/main",
      interface_flag="--iface",
      backend_arg="",
      provider_args=["192.168.0.10"],
      provider_args_required=true,
      live_authorized=true,
      may_open=true,
      command_text="moon run profinet_master/cmd/main -- rpc-b4 --iface '\\Device\\NPF_{TEST}' 192.168.0.10",
    ),
  )
  assert_true(report.passes())
  assert_eq(report.handoff_status, "live-command-ready")
  assert_true(report.live_execution_authorized)
  assert_true(report.may_open_device_when_run)
  assert_true(!report.executes_live_io_now)
  assert_true(!report.provider_command_execution_requested)
  assert_true(!report.provider_command_executed)
}

///|
test "provider harness exec summary rejects blocked command template" {
  let report = provider_harness_exec_summary_policy_report_from_json(
    provider_exec_summary_json(
      status="blocked-missing-provider-args",
      provider_args_required=true,
      policy_failure_count=2,
    ),
  )
  assert_true(!report.passes())
  assert_true(report.schema_error_count > 0)
  assert_true(report.boundary_policy_failure_count > 0)
  assert_eq(report.handoff_status, "blocked-missing-provider-args")
}

///|
test "provider harness exec summary rejects script-owned provider execution" {
  let report = provider_harness_exec_summary_policy_report_from_json(
    provider_exec_summary_json(provider_execution_requested=true),
  )
  assert_true(!report.passes())
  assert_true(report.execution_policy_failure_count > 0)
  assert_true(report.provider_command_execution_requested)
}

///|
test "provider harness exec summary rejects provider execution result" {
  let report = provider_harness_exec_summary_policy_report_from_json(
    provider_exec_summary_json(provider_executed=true, provider_exit_code=0),
  )
  assert_true(!report.passes())
  assert_true(report.execution_policy_failure_count > 0)
  assert_true(report.provider_command_executed)
  assert_eq(report.provider_command_exit_code, 0)
}

///|
test "provider harness exec summary rejects live evidence claim" {
  let report = provider_harness_exec_summary_policy_report_from_json(
    provider_exec_summary_json(summary_live_claim=true),
  )
  assert_true(!report.passes())
  assert_true(report.boundary_policy_failure_count > 0)
  assert_true(report.summary_live_evidence_claim)
}

///|
test "provider harness exec summary rejects request handoff drift" {
  let report = provider_harness_exec_summary_policy_report_from_json(
    provider_exec_summary_json(request_handoff="validate", handoff="scan"),
  )
  assert_true(!report.passes())
  assert_eq(report.request_handoff_mismatch_count, 1)
}

///|
test "provider harness exec summary file fact policy accepts runner facts" {
  let report = provider_harness_exec_summary_file_fact_policy_report_from_json(
    provider_exec_summary_json(),
    provider_exec_summary_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    provider_harness_exec_summary_file_fact_policy_schema(),
  )
  assert_eq(report.summary_schema, provider_harness_exec_summary_schema())
  assert_eq(report.status, "passed")
  assert_eq(report.handoff_status, "dry-run-command-ready")
  assert_eq(report.command_exit_code, 0)
  assert_eq(report.artifact_count, 2)
  assert_eq(report.expected_command_stream_fact_count, 2)
  assert_eq(report.command_stream_fact_count, 2)
  assert_eq(report.artifact_fact_count, 2)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.stdout_line_mismatch_count, 0)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
}

///|
test "provider harness exec summary file fact policy accepts profinet udp helper stdout" {
  let json = provider_exec_summary_json(
    provider="profinet",
    request_handoff="rpc-probe",
    handoff="rpc-probe",
    status="live-command-ready",
    cli_package="profinet_master/cmd/main",
    interface_flag="",
    interface_required=false,
    backend_arg="",
    provider_args=["192.168.0.10"],
    provider_args_required=true,
    live_authorized=true,
    may_open=true,
    command_text="moon run profinet_master/cmd/main -- rpc-probe 192.168.0.10",
  )
  let report = provider_harness_exec_summary_file_fact_policy_report_from_json(
    json,
    provider_exec_summary_file_facts(
      provider="profinet",
      handoff="rpc-probe",
      status="live-command-ready",
      cli_package="profinet_master/cmd/main",
      interface_flag="",
      interface_required=false,
      backend_arg="",
      provider_args=["192.168.0.10"],
      provider_args_required=true,
      live_authorized=true,
      may_open=true,
      command_text="moon run profinet_master/cmd/main -- rpc-probe 192.168.0.10",
    ),
  )
  assert_true(report.passes())
  assert_eq(report.stdout_line_mismatch_count, 0)
}

///|
test "provider harness exec summary file fact policy rejects stdout hash drift" {
  let report = provider_harness_exec_summary_file_fact_policy_report_from_json(
    provider_exec_summary_json(),
    provider_exec_summary_file_facts(stdout_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "provider harness exec summary file fact policy rejects missing stdout line" {
  let report = provider_harness_exec_summary_file_fact_policy_report_from_json(
    provider_exec_summary_json(),
    provider_exec_summary_file_facts(include_all_stdout_lines=false),
  )
  assert_true(!report.passes())
  assert_true(report.stdout_line_mismatch_count > 0)
}

///|
test "provider harness exec summary file fact policy rejects artifact drift" {
  let report = provider_harness_exec_summary_file_fact_policy_report_from_json(
    provider_exec_summary_json(),
    provider_exec_summary_file_facts(artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "provider harness exec summary stdout policy accepts no-live runner lines" {
  let report = provider_harness_exec_summary_stdout_policy_report_from_json(
    provider_exec_summary_json(),
    provider_exec_script_stdout_lines(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, provider_harness_exec_summary_stdout_policy_schema())
  assert_eq(report.summary_schema, provider_harness_exec_summary_schema())
  assert_eq(report.status, "passed")
  assert_eq(report.handoff_status, "dry-run-command-ready")
  assert_eq(report.expected_line_count, 5)
  assert_eq(report.stdout_line_count, 5)
  assert_true(!report.provider_command_executed)
  assert_eq(report.unexpected_stdout_line_count, 0)
}

///|
test "provider harness exec summary stdout policy accepts authorized runner lines" {
  let json = provider_exec_summary_json(
    provider="profinet",
    request_handoff="rpc-b4",
    handoff="rpc-b4",
    status="live-command-ready",
    cli_package="profinet_master/cmd/main",
    interface_flag="--iface",
    backend_arg="",
    provider_args=["192.168.0.10"],
    provider_args_required=true,
    live_authorized=true,
    may_open=true,
    command_text="moon run profinet_master/cmd/main -- rpc-b4 --iface '\\Device\\NPF_{TEST}' 192.168.0.10",
  )
  let report = provider_harness_exec_summary_stdout_policy_report_from_json(
    json,
    provider_exec_script_stdout_lines(handoff_status="live-command-ready"),
  )
  assert_true(report.passes())
  assert_eq(report.handoff_status, "live-command-ready")
  assert_eq(report.summary_path_line_mismatch_count, 0)
}

///|
test "provider harness exec summary stdout policy rejects status drift" {
  let report = provider_harness_exec_summary_stdout_policy_report_from_json(
    provider_exec_summary_json(),
    provider_exec_script_stdout_lines(status="failed"),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_status_line_count, 1)
}

///|
test "provider harness exec summary stdout policy rejects extra stale line" {
  let lines = provider_exec_script_stdout_lines()
  lines.push("status=failed")
  let report = provider_harness_exec_summary_stdout_policy_report_from_json(
    provider_exec_summary_json(),
    lines,
  )
  assert_true(!report.passes())
  assert_eq(report.stdout_line_count, 6)
  assert_eq(report.unexpected_stdout_line_count, 1)
}

///|
test "provider harness exec summary stdout policy rejects summary path drift" {
  let report = provider_harness_exec_summary_stdout_policy_report_from_json(
    provider_exec_summary_json(),
    provider_exec_script_stdout_lines(out_dir="_build/stale-provider-exec"),
  )
  assert_true(!report.passes())
  assert_eq(report.summary_path_line_mismatch_count, 1)
}

///|
test "provider harness exec summary stdout policy rejects provider command execution drift" {
  let report = provider_harness_exec_summary_stdout_policy_report_from_json(
    provider_exec_summary_json(provider_executed=true, provider_exit_code=0),
    provider_exec_script_stdout_lines(provider_command_executed=true),
  )
  assert_true(!report.passes())
  assert_true(report.provider_command_executed)
  assert_eq(report.provider_command_line_mismatch_count, 0)
}

///|
test "provider harness exec summary stdout policy rejects missing provider command line" {
  let report = provider_harness_exec_summary_stdout_policy_report_from_json(
    provider_exec_summary_json(),
    provider_exec_script_stdout_lines()[:4].to_owned(),
  )
  assert_true(!report.passes())
  assert_eq(report.provider_command_line_mismatch_count, 1)
}

///|
fn provider_exec_summary_json(
  provider? : String = "moonecat",
  request_handoff? : String = "scan",
  handoff? : String = "scan",
  target? : String = "windows-npcap",
  status? : String = "dry-run-command-ready",
  cli_package? : String = "MoonECAT/cmd/main",
  interface_flag? : String = "--if",
  interface_required? : Bool = true,
  backend_arg? : String = "native-windows-npcap",
  provider_args? : Array[String] = [],
  provider_args_required? : Bool = false,
  live_authorized? : Bool = false,
  may_open? : Bool = false,
  policy_failure_count? : Int = 0,
  command_text? : String = "moon run MoonECAT/cmd/main -- scan --backend native-windows-npcap --if '<INTERFACE_NAME>'",
  summary_live_claim? : Bool = false,
  provider_execution_requested? : Bool = false,
  provider_executed? : Bool = false,
  provider_exit_code? : Int = -1,
  out_dir? : String = "_build/provider-exec",
) -> String {
  "{" +
  "\"schema\":\"fieldbus_core.provider-harness-exec-summary.v1\"," +
  "\"status\":\"passed\"," +
  "\"script_boundary\":\"execute-and-collect\"," +
  "\"adds_correctness_oracle\":false," +
  "\"live_evidence_claim\":\{exec_summary_test_bool(summary_live_claim)}," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\{exec_summary_test_json_string(out_dir)}," +
  "\"request\":{" +
  "\"provider\":\"\{provider}\"," +
  "\"handoff_command\":\"\{request_handoff}\"," +
  "\"target\":\"\{target}\"," +
  "\"moon_target\":\"wasm-gc\"," +
  "\"interface_name\":\"\\\\Device\\\\NPF_{TEST}\"," +
  "\"allow_live_execution\":\{exec_summary_test_bool(live_authorized)}," +
  "\"confirm_interface_name\":\"\\\\Device\\\\NPF_{TEST}\"," +
  "\"provider_args\":\{exec_summary_test_string_array(provider_args)}}," +
  "\"command\":{" +
  "\"name\":\"fieldbus provider harness exec\"," +
  "\"executable\":\"moon\"," +
  "\"args\":[\"run\",\"fieldbus_core/cmd/main\"]," +
  "\"exit_code\":0," +
  "\"may_open_device_now\":false," +
  "\"stdout_path\":\"_build/exec.stdout.txt\"," +
  "\"stdout_bytes\":12," +
  "\"stdout_sha256\":\"sha\"," +
  "\"stderr_path\":\"_build/exec.stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha\"}," +
  "\"handoff\":\{provider_exec_handoff_json(provider, handoff, target, status, cli_package, interface_flag, interface_required, backend_arg, provider_args, provider_args_required, live_authorized, may_open, policy_failure_count, command_text)}," +
  "\"provider_command\":{" +
  "\"execution_requested\":\{exec_summary_test_bool(provider_execution_requested)}," +
  "\"executed\":\{exec_summary_test_bool(provider_executed)}," +
  "\"exit_code\":\{provider_exit_code}," +
  "\"may_open_device_when_run\":\{exec_summary_test_bool(may_open)}," +
  "\"command_text\":\{exec_summary_test_json_string(command_text)}}," +
  "\"artifacts\":[" +
  provider_exec_artifact_json("exec-stdout") +
  "," +
  provider_exec_artifact_json("exec-stderr") +
  "]," +
  "\"error\":\"\"" +
  "}"
}

///|
fn provider_exec_script_stdout_lines(
  status? : String = "passed",
  handoff_status? : String = "dry-run-command-ready",
  out_dir? : String = "_build/provider-exec",
  provider_command_executed? : Bool = false,
) -> Array[String] {
  [
    "provider_harness_exec=PASS",
    "status=\{status}",
    "summary_path=\{out_dir}/provider-harness-exec-summary.json",
    "handoff_status=\{handoff_status}",
    "provider_command_executed=\{exec_summary_test_bool(provider_command_executed)}",
  ]
}

///|
fn provider_exec_handoff_json(
  provider : String,
  handoff : String,
  target : String,
  status : String,
  cli_package : String,
  interface_flag : String,
  interface_required : Bool,
  backend_arg : String,
  provider_args : ArrayView[String],
  provider_args_required : Bool,
  live_authorized : Bool,
  may_open : Bool,
  policy_failure_count : Int,
  command_text : String,
) -> String {
  "{" +
  "\"schema\":\"fieldbus_core.provider-harness-live-execution-handoff.v1\"," +
  "\"status\":\"\{status}\"," +
  "\"provider\":\"\{provider}\"," +
  "\"handoff_command\":\"\{handoff}\"," +
  "\"target\":\"\{target}\"," +
  "\"provider_cli_package\":\"\{cli_package}\"," +
  "\"provider_interface_flag\":\"\{interface_flag}\"," +
  "\"provider_interface_required\":\{exec_summary_test_bool(interface_required)}," +
  "\"provider_backend_arg\":\"\{backend_arg}\"," +
  "\"provider_args_required\":\{exec_summary_test_bool(provider_args_required)}," +
  "\"provider_arg_count\":\{provider_args.length()}," +
  "\"executable\":\"moon\"," +
  "\"argv_count\":8," +
  "\"command_text\":\{exec_summary_test_json_string(command_text)}," +
  "\"live_execution_authorized\":\{exec_summary_test_bool(live_authorized)}," +
  "\"executes_live_io_now\":false," +
  "\"may_open_device_when_run\":\{exec_summary_test_bool(may_open)}," +
  "\"requires_external_runner\":true," +
  "\"protocol_stack_dependency\":\"none\"," +
  "\"provider_harness_boundary_ok\":true," +
  "\"live_evidence_claim\":false," +
  "\"policy_failure_count\":\{policy_failure_count}," +
  "\"manual_evidence_slot\":\"manual-scan-report\"," +
  "\"artifact_dir\":\"_build/provider-exec\"" +
  "}"
}

///|
fn provider_exec_artifact_json(label : String) -> String {
  "{" +
  "\"label\":\"\{label}\"," +
  "\"path\":\"_build/\{label}.txt\"," +
  "\"present\":true," +
  "\"bytes\":12," +
  "\"sha256\":\"sha\"" +
  "}"
}

///|
fn provider_exec_summary_file_facts(
  provider? : String = "moonecat",
  handoff? : String = "scan",
  target? : String = "windows-npcap",
  status? : String = "dry-run-command-ready",
  cli_package? : String = "MoonECAT/cmd/main",
  interface_flag? : String = "--if",
  interface_required? : Bool = true,
  backend_arg? : String = "native-windows-npcap",
  provider_args? : Array[String] = [],
  provider_args_required? : Bool = false,
  live_authorized? : Bool = false,
  may_open? : Bool = false,
  policy_failure_count? : Int = 0,
  command_text? : String = "moon run MoonECAT/cmd/main -- scan --backend native-windows-npcap --if '<INTERFACE_NAME>'",
  stdout_sha256? : String = "sha",
  stdout_bytes? : Int = 12,
  stderr_present? : Bool = true,
  include_all_stdout_lines? : Bool = true,
  artifact_sha256? : String = "sha",
) -> ProviderHarnessExecSummaryFileFacts {
  {
    stdout_fact: {
      stream: "stdout",
      path: "_build/exec.stdout.txt",
      present: true,
      bytes: stdout_bytes,
      sha256: stdout_sha256,
      lines: provider_exec_stdout_lines(
        provider, handoff, target, status, cli_package, interface_flag, interface_required,
        backend_arg, provider_args, provider_args_required, live_authorized, may_open,
        policy_failure_count, command_text, include_all_stdout_lines,
      ),
    },
    stderr_fact: {
      stream: "stderr",
      path: "_build/exec.stderr.txt",
      present: stderr_present,
      bytes: 0,
      sha256: "sha",
      lines: [],
    },
    artifact_facts: [
      provider_exec_summary_artifact_fact("exec-stdout", artifact_sha256),
      provider_exec_summary_artifact_fact("exec-stderr", artifact_sha256),
    ],
  }
}

///|
fn provider_exec_summary_artifact_fact(
  label : String,
  sha256 : String,
) -> ProviderHarnessExecSummaryFileFact {
  { label, path: "_build/\{label}.txt", present: true, bytes: 12, sha256 }
}

///|
fn provider_exec_stdout_lines(
  provider : String,
  handoff : String,
  target : String,
  status : String,
  cli_package : String,
  interface_flag : String,
  interface_required : Bool,
  backend_arg : String,
  provider_args : ArrayView[String],
  provider_args_required : Bool,
  live_authorized : Bool,
  may_open : Bool,
  policy_failure_count : Int,
  command_text : String,
  include_all_stdout_lines : Bool,
) -> Array[String] {
  let lines = [
    "schema=fieldbus_core.provider-harness-live-execution-handoff.v1 status=\{status} provider=\{provider} handoff=\{handoff} target=\{target}",
    "command executable=moon argv_count=8 text=\{command_text}",
    "provider package=\{cli_package} interface_flag=\{interface_flag} interface_required=\{exec_summary_test_bool(interface_required)} backend_arg=\{backend_arg} provider_args_required=\{exec_summary_test_bool(provider_args_required)} provider_arg_count=\{provider_args.length()}",
    "execution live_authorized=\{exec_summary_test_bool(live_authorized)} executes_live_io_now=false may_open_device_when_run=\{exec_summary_test_bool(may_open)} requires_external_runner=true",
    "boundary protocol_stack_dependency=none provider_harness_boundary_ok=true live_evidence_claim=false policy_failure_count=\{policy_failure_count}",
    "artifacts manual_evidence_slot=manual-scan-report artifact_dir=_build/provider-exec",
  ]
  if include_all_stdout_lines {
    lines
  } else {
    lines[:5].to_owned()
  }
}

///|
fn exec_summary_test_string_array(values : ArrayView[String]) -> String {
  let encoded : Array[String] = []
  for value in values {
    encoded.push(exec_summary_test_json_string(value))
  }
  "[" + encoded.join(",") + "]"
}

///|
fn exec_summary_test_json_string(value : String) -> String {
  let buf = StringBuilder::new()
  buf.write_char('"')
  for c in value {
    match c {
      '\\' => buf.write_string("\\\\")
      '"' => buf.write_string("\\\"")
      '\r' => buf.write_string("\\r")
      '\n' => buf.write_string("\\n")
      _ => buf.write_char(c)
    }
  }
  buf.write_char('"')
  buf.to_string()
}

///|
fn exec_summary_test_bool(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
