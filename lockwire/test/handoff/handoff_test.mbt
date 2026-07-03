///|
test "native handoff policy accepts ready no-live handoff" {
  let report = native_handoff_policy_report_from_json(ready_handoff_json())
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, native_handoff_policy_schema())
  assert_eq(report.status, "ready")
  assert_eq(report.adapter, "npcap")
  assert_eq(report.command_count, 2)
  assert_eq(report.artifact_count, 4)
  assert_true(!report.executes_live_io)
  assert_eq(report.no_live_policy_failure_count, 0)
  assert_eq(report.command_shape_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_commands_text_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "native handoff policy rejects failed status by default" {
  let report = native_handoff_policy_report_from_json(failed_handoff_json())
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
}

///|
test "native handoff policy can allow failed status" {
  let requirement : NativeHandoffPolicyRequirement = {
    allow_failed: true,
    require_ready: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
  let report = native_handoff_policy_report_from_json(
    failed_handoff_json(),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.command_count, 0)
}

///|
test "native handoff policy rejects unready handoff when ready is required" {
  let report = native_handoff_policy_report_from_json(
    failed_handoff_json(),
    requirement=native_handoff_ready_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.ready_policy_failure_count > 0)
}

///|
test "native handoff policy rejects live execution in generator summary" {
  let report = native_handoff_policy_report_from_json(
    ready_handoff_json().replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "native handoff policy rejects command live io flag" {
  let report = native_handoff_policy_report_from_json(
    ready_handoff_json().replace(
      old="\"may_open_nic_when_run\":true,\"executes_now\":false,\"executes_live_io\":false",
      new="\"may_open_nic_when_run\":true,\"executes_now\":false,\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "native handoff policy rejects missing allow live execution command flag" {
  let report = native_handoff_policy_report_from_json(
    ready_handoff_json().replace(old=",\"-AllowLiveExecution\"", new=""),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native handoff policy rejects dangerous command args" {
  let report = native_handoff_policy_report_from_json(
    ready_handoff_json().replace(
      old="\"-AllowLiveExecution\"",
      new="\"-EncodedCommand\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native handoff policy rejects missing pcap gate" {
  let requirement : NativeHandoffPolicyRequirement = {
    allow_failed: false,
    require_ready: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: false,
  }
  let report = native_handoff_policy_report_from_json(
    ready_handoff_json(),
    requirement~,
  )
  assert_true(!report.passes())
  assert_true(report.pcap_policy_failure_count > 0)
}

///|
test "native handoff policy accepts ready handoff with pcap and tshark gates" {
  let requirement : NativeHandoffPolicyRequirement = {
    allow_failed: false,
    require_ready: true,
    require_no_live_execution: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: true,
  }
  let report = native_handoff_policy_report_from_json(
    ready_handoff_with_pcap_and_tshark_json(),
    requirement~,
  )
  assert_true(report.passes())
  assert_true(report.policy_requires_pcap_artifact_checks)
  assert_true(report.policy_requires_pcap_tshark_checks)
}

///|
test "native handoff stdout marker policy accepts session check pass marker" {
  let report = native_handoff_stdout_marker_policy_report([
    stdout_record("session_check_stdout", "session_check=PASS\n"),
  ])
  assert_true(report.passes())
  assert_eq(report.schema, native_handoff_stdout_marker_policy_schema())
  assert_eq(report.record_count, 1)
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 0)
  assert_true(!report.replaces_stdout_file_read)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "native handoff stdout marker policy rejects missing session check pass marker" {
  let report = native_handoff_stdout_marker_policy_report([
    stdout_record("session_check_stdout", "session_check=FAIL\n"),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 1)
}

///|
test "native handoff stdout marker policy rejects missing session check stdout record" {
  let report = native_handoff_stdout_marker_policy_report([
    stdout_record(
      "handoff_commands_text", "powershell scripts\\run-native-live-evidence-bundle.ps1\n",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 1)
  assert_eq(report.marker_failure_count, 0)
}

///|
fn ready_handoff_json() -> String {
  handoff_json(status="ready", ready=true, pcap=false, tshark=false)
}

///|
fn failed_handoff_json() -> String {
  handoff_json(status="failed", ready=false, pcap=false, tshark=false)
}

///|
fn ready_handoff_with_pcap_and_tshark_json() -> String {
  handoff_json(status="ready", ready=true, pcap=true, tshark=true)
}

///|
fn handoff_json(
  status~ : String,
  ready~ : Bool,
  pcap~ : Bool,
  tshark~ : Bool,
) -> String {
  let command_records = if ready {
    live_command_json(pcap~, tshark~) +
    "," +
    guarded_checker_command_json(pcap~, tshark~)
  } else {
    ""
  }
  "{" +
  "\"schema\":\"lockwire.native-live-evidence-handoff.v1\"," +
  "\"status\":\"\{status}\"," +
  "\"error\":\"\{if ready { "" } else { "session checker failed" }}\"," +
  "\"executes_live_io\":false," +
  "\"adapter\":\"npcap\"," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/handoff\"," +
  "\"summary_path\":\"_build/handoff/live-evidence-handoff-plan.json\"," +
  "\"commands_text_path\":\"_build/handoff/live-evidence-handoff.commands.txt\"," +
  source_session_json(ready) +
  "," +
  bundle_json(ready) +
  "," +
  live_execution_json(ready) +
  "," +
  "\"policy\":{" +
  "\"require_pcap_artifact_checks\":\{bool_json(pcap)}," +
  "\"require_pcap_tshark_checks\":\{bool_json(tshark)}" +
  "}," +
  "\"session_check\":" +
  session_check_json(ready~, pcap~, tshark~) +
  "," +
  "\"commands\":[" +
  command_records +
  "]," +
  "\"artifacts\":[" +
  artifact_json("source_session_summary") +
  "," +
  artifact_json("session_check_stdout") +
  "," +
  artifact_json("session_check_stderr") +
  "," +
  artifact_json("handoff_commands_text") +
  "]" +
  "}"
}

///|
fn source_session_json(ready : Bool) -> String {
  "\"source_session\":{" +
  "\"summary_path\":\"_build/session/native-live-evidence-session-summary.json\"," +
  "\"summary_sha256\":\"sha\"," +
  "\"adapter\":\"npcap\"," +
  "\"status\":\"\{if ready { "ready" } else { "needs-interface" }}\"," +
  "\"pipeline_status\":\"\{if ready { "passed" } else { "failed" }}\"," +
  "\"selected_interface\":\"\{if ready { "npf0" } else { "" }}\"," +
  "\"selected_interface_known\":\{bool_json(ready)}," +
  "\"ready_to_execute_live_plan\":\{bool_json(ready)}," +
  "\"executes_live_io\":false" +
  "}"
}

///|
fn bundle_json(ready : Bool) -> String {
  "\"bundle\":{" +
  "\"summary_path\":\"_build/bundle/bundle-summary.json\"," +
  "\"summary_sha256\":\"sha\"," +
  "\"adapter\":\"npcap\"," +
  "\"status\":\"\{if ready { "ready" } else { "needs-interface" }}\"" +
  "}"
}

///|
fn live_execution_json(ready : Bool) -> String {
  "\"live_execution\":{" +
  "\"out_dir\":\"_build/live\"," +
  "\"guarded_run_summary_path\":\"_build/live/guarded-live-run-summary.json\"," +
  "\"requires_manual_execution\":true," +
  "\"adapter\":\"npcap\"," +
  "\"selected_interface\":\"\{if ready { "npf0" } else { "" }}\"" +
  "}"
}

///|
fn session_check_json(ready~ : Bool, pcap~ : Bool, tshark~ : Bool) -> String {
  command_json(
    name="native live evidence session checker",
    may_open=false,
    executes_now=false,
    executes_live=false,
    args=[
        "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-native-live-evidence-session.ps1",
        "-SessionSummaryPath", "_build/session/native-live-evidence-session-summary.json",
        "-RootDir", "C:/repo", "-RequireNoLiveExecution", "-RequireReady",
      ] +
      pcap_arg(pcap) +
      tshark_arg(tshark),
    command_line="",
    exit_code=if ready { 0 } else { 1 },
  )
}

///|
fn live_command_json(pcap~ : Bool, tshark~ : Bool) -> String {
  command_json(
    name="native guarded live execution",
    may_open=true,
    executes_now=false,
    executes_live=false,
    args=[
        "-ExecutionPolicy", "Bypass", "-File", "scripts\\run-native-live-evidence-bundle.ps1",
        "-BundleSummaryPath", "_build/bundle/bundle-summary.json", "-OutDir", "_build/live",
        "-RequireReady", "-AllowLiveExecution", "-ConfirmInterfaceName", "npf0",
      ] +
      pcap_arg(pcap) +
      tshark_arg(tshark),
    command_line="powershell scripts\\run-native-live-evidence-bundle.ps1",
    exit_code=0,
  )
}

///|
fn guarded_checker_command_json(pcap~ : Bool, tshark~ : Bool) -> String {
  command_json(
    name="native live execution guarded summary checker",
    may_open=false,
    executes_now=false,
    executes_live=false,
    args=[
        "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-native-live-evidence-guarded-run.ps1",
        "-GuardedRunSummaryPath", "_build/live/guarded-live-run-summary.json", "-RootDir",
        "C:/repo", "-RequireLiveExecution", "-RequireReadyBundle", "-RequireExecutedLiveCommands",
      ] +
      pcap_arg(pcap) +
      tshark_arg(tshark),
    command_line="powershell scripts\\check-native-live-evidence-guarded-run.ps1",
    exit_code=0,
  )
}

///|
fn command_json(
  name~ : String,
  may_open~ : Bool,
  executes_now~ : Bool,
  executes_live~ : Bool,
  args~ : Array[String],
  command_line~ : String,
  exit_code~ : Int,
) -> String {
  "{\"name\":\"\{name}\"," +
  "\"may_open_nic_when_run\":\{bool_json(may_open)}," +
  "\"executes_now\":\{bool_json(executes_now)}," +
  "\"executes_live_io\":\{bool_json(executes_live)}," +
  "\"exit_code\":\{exit_code}," +
  "\"args\":[\{args_json(args)}]," +
  "\"command_line\":\"\{command_line.replace(old="\\", new="\\\\")}\"," +
  "\"stdout_path\":\"_build/handoff/stdout.txt\"," +
  "\"stdout_bytes\":1," +
  "\"stdout_sha256\":\"sha\"," +
  "\"stderr_path\":\"_build/handoff/stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha\"}"
}

///|
fn artifact_json(label : String) -> String {
  "{\"label\":\"\{label}\",\"path\":\"_build/handoff/\{label}\",\"present\":true,\"bytes\":1,\"sha256\":\"sha\"}"
}

///|
fn stdout_record(label : String, stdout : String) -> NativeHandoffStdoutRecord {
  { label, stdout }
}

///|
fn pcap_arg(enabled : Bool) -> Array[String] {
  if enabled {
    ["-RequirePcapArtifactChecks"]
  } else {
    []
  }
}

///|
fn tshark_arg(enabled : Bool) -> Array[String] {
  if enabled {
    ["-RequirePcapTSharkChecks"]
  } else {
    []
  }
}

///|
fn args_json(args : ArrayView[String]) -> String {
  let mut text = ""
  let mut first = true
  for arg in args {
    if first {
      first = false
    } else {
      text = text + ","
    }
    text = text + "\"\{arg.replace(old="\\", new="\\\\")}\""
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
