///|
test "native session policy accepts no-live needs-interface session" {
  let report = native_session_policy_report_from_json(valid_session_json())
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, native_session_policy_schema())
  assert_eq(report.status, "needs-interface")
  assert_eq(report.pipeline_status, "passed")
  assert_eq(report.adapter, "npcap")
  assert_eq(report.command_count, 4)
  assert_eq(report.artifact_count, 10)
  assert_eq(report.no_live_policy_failure_count, 0)
  assert_eq(report.command_shape_failure_count, 0)
  assert_eq(report.artifact_shape_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "native session policy rejects live execution flag in command args" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"-RequireNoLiveExecution\"",
      new="\"-AllowLiveExecution\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.no_live_policy_failure_count, 1)
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native session policy rejects unready session when ready is required" {
  let report = native_session_policy_report_from_json(
    valid_session_json(),
    requirement=native_session_ready_requirement(),
  )
  assert_true(!report.passes())
  assert_eq(report.ready_policy_failure_count, 1)
}

///|
test "native session policy can allow failed pipeline summary" {
  let requirement : NativeSessionPolicyRequirement = {
    allow_failed_pipeline: true,
    require_ready: false,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"pipeline_status\":\"passed\"",
      new="\"pipeline_status\":\"failed\"",
    ),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.pipeline_status, "failed")
  assert_eq(report.pipeline_policy_failure_count, 0)
}

///|
test "native session policy rejects missing required artifact label" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"label\":\"session_guarded_check_stderr\"",
      new="\"label\":\"duplicate_guarded_check_stderr\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "native session policy accepts ready session with pcap and tshark gates" {
  let requirement : NativeSessionPolicyRequirement = {
    allow_failed_pipeline: false,
    require_ready: true,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: true,
  }
  let report = native_session_policy_report_from_json(
    ready_session_json_with_pcap_and_tshark(),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.status, "ready")
  assert_true(report.selected_interface_known)
  assert_true(report.ready_to_execute_live_plan)
  assert_true(report.policy_requires_pcap_artifact_checks)
  assert_true(report.policy_requires_pcap_tshark_checks)
}

///|
test "native session policy rejects missing pcap checker command gate" {
  let requirement : NativeSessionPolicyRequirement = {
    allow_failed_pipeline: false,
    require_ready: false,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: false,
  }
  let report = native_session_policy_report_from_json(
    valid_session_json(),
    requirement~,
  )
  assert_true(!report.passes())
  assert_true(report.pcap_policy_failure_count > 0)
}

///|
test "native session stdout marker policy accepts required pass markers" {
  let report = native_session_stdout_marker_policy_report([
    stdout_record("session_bundle_check_stdout", "bundle_check=PASS\n"),
    stdout_record("session_guarded_check_stdout", "guarded_run_check=PASS\n"),
  ])
  assert_true(report.passes())
  assert_eq(report.schema, native_session_stdout_marker_policy_schema())
  assert_eq(report.record_count, 2)
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 0)
  assert_true(!report.replaces_stdout_file_read)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "native session stdout marker policy rejects missing bundle pass marker" {
  let report = native_session_stdout_marker_policy_report([
    stdout_record("session_bundle_check_stdout", "bundle_check=FAIL\n"),
    stdout_record("session_guarded_check_stdout", "guarded_run_check=PASS\n"),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 1)
}

///|
test "native session stdout marker policy rejects missing guarded stdout record" {
  let report = native_session_stdout_marker_policy_report([
    stdout_record("session_bundle_check_stdout", "bundle_check=PASS\n"),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 1)
  assert_eq(report.marker_failure_count, 0)
}

///|
fn valid_session_json() -> String {
  session_json(status="needs-interface", ready=false, pcap=false, tshark=false)
}

///|
fn ready_session_json_with_pcap_and_tshark() -> String {
  session_json(status="ready", ready=true, pcap=true, tshark=true)
}

///|
fn session_json(
  status~ : String,
  ready~ : Bool,
  pcap~ : Bool,
  tshark~ : Bool,
) -> String {
  let selected_known = ready
  let ready_plan = ready
  "{" +
  "\"schema\":\"lockwire.native-live-evidence-session.v1\"," +
  "\"status\":\"\{status}\"," +
  "\"pipeline_status\":\"passed\"," +
  "\"executes_live_io\":false," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/session\"," +
  "\"summary_path\":\"_build/session/native-live-evidence-session-summary.json\"," +
  "\"adapter\":\"npcap\"," +
  "\"mode\":\"send-capture\"," +
  "\"selected_interface\":\"\{if ready { "npf0" } else { "" }}\"," +
  "\"selected_interface_known\":\{bool_json(selected_known)}," +
  "\"candidate_interface_count\":\{if ready { 1 } else { 1 }}," +
  "\"ready_to_execute_live_plan\":\{bool_json(ready_plan)}," +
  "\"require_ready\":false," +
  "\"allow_unlisted_interface\":false," +
  "\"policy\":{" +
  "\"require_pcap_artifact_checks\":\{bool_json(pcap)}," +
  "\"require_pcap_tshark_checks\":\{bool_json(tshark)}," +
  "\"min_npcap_interface_count\":1," +
  "\"min_raw_socket_interface_count\":0" +
  "}," +
  "\"bundle\":{" +
  "\"summary_path\":\"_build/session/bundle/bundle-summary.json\"," +
  "\"status\":\"\{status}\"," +
  "\"pipeline_status\":\"passed\"," +
  "\"executes_live_io\":false" +
  "}," +
  "\"guarded_run\":{" +
  "\"summary_path\":\"_build/session/guarded-run/guarded-live-run-summary.json\"," +
  "\"status\":\"dry-run\"," +
  "\"mode\":\"dry-run\"," +
  "\"executes_live_io\":false," +
  "\"planned_command_count\":2" +
  "}," +
  "\"commands\":[" +
  command_json(
    "native live evidence bundle",
    "scripts\\native-live-evidence-bundle.ps1",
    ["-Adapter", "npcap"] + ready_arg(ready),
  ) +
  "," +
  command_json(
    "native live evidence bundle checker",
    "scripts\\check-native-live-evidence-bundle.ps1",
    ready_arg(ready) + pcap_arg(pcap) + tshark_arg(tshark),
  ) +
  "," +
  command_json(
    "native guarded live evidence dry-run",
    "scripts\\run-native-live-evidence-bundle.ps1",
    ready_arg(ready) + pcap_arg(pcap) + tshark_arg(tshark),
  ) +
  "," +
  command_json(
    "native guarded live evidence checker",
    "scripts\\check-native-live-evidence-guarded-run.ps1",
    ["-RequireNoLiveExecution"] +
    ready_bundle_arg(ready) +
    pcap_arg(pcap) +
    tshark_arg(tshark),
  ) +
  "]," +
  "\"artifacts\":[" +
  artifact_json("bundle_summary") +
  "," +
  artifact_json("guarded_run_summary") +
  "," +
  artifact_json("session_bundle_stdout") +
  "," +
  artifact_json("session_bundle_stderr") +
  "," +
  artifact_json("session_bundle_check_stdout") +
  "," +
  artifact_json("session_bundle_check_stderr") +
  "," +
  artifact_json("session_guarded_run_stdout") +
  "," +
  artifact_json("session_guarded_run_stderr") +
  "," +
  artifact_json("session_guarded_check_stdout") +
  "," +
  artifact_json("session_guarded_check_stderr") +
  "]" +
  "}"
}

///|
fn command_json(name : String, file : String, extra : Array[String]) -> String {
  let escaped_file = file.replace(old="\\", new="\\\\")
  "{\"name\":\"\{name}\"," +
  "\"exit_code\":0," +
  "\"executes_live_io\":false," +
  "\"args\":[\"-ExecutionPolicy\",\"Bypass\",\"-File\",\"\{escaped_file}\"\{extra_args_json(extra)}]}"
}

///|
fn artifact_json(label : String) -> String {
  "{\"label\":\"\{label}\",\"path\":\"_build/session/\{label}\",\"present\":true}"
}

///|
fn stdout_record(label : String, stdout : String) -> NativeSessionStdoutRecord {
  { label, stdout }
}

///|
fn ready_arg(ready : Bool) -> Array[String] {
  if ready {
    ["-RequireReady"]
  } else {
    []
  }
}

///|
fn ready_bundle_arg(ready : Bool) -> Array[String] {
  if ready {
    ["-RequireReadyBundle"]
  } else {
    []
  }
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
