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
test "native handoff policy rejects session checker confirm interface arg" {
  let report = native_handoff_policy_report_from_json(
    ready_handoff_json().replace(
      old="\"-RootDir\",\"C:/repo\",\"-RequireNoLiveExecution\",\"-RequireReady\"",
      new="\"-RootDir\",\"C:/repo\",\"-RequireNoLiveExecution\",\"-RequireReady\",\"-ConfirmInterfaceName\",\"npf0\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.session_check_shape_failure_count > 0)
  assert_eq(report.command_shape_failure_count, 0)
}

///|
test "native handoff policy rejects guarded checker confirm interface arg" {
  let report = native_handoff_policy_report_from_json(
    ready_handoff_json().replace(
      old="\"-RequireExecutedLiveCommands\"",
      new="\"-RequireExecutedLiveCommands\",\"-ConfirmInterfaceName\",\"npf0\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.session_check_shape_failure_count, 0)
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
test "native handoff file fact policy accepts ready handoff facts" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_handoff_file_fact_policy_schema())
  assert_eq(report.handoff_schema, native_handoff_policy_schema())
  assert_eq(report.status, "ready")
  assert_eq(report.adapter, "npcap")
  assert_eq(report.command_count, 2)
  assert_eq(report.artifact_count, 4)
  assert_eq(report.artifact_fact_count, 4)
  assert_eq(report.command_stream_fact_count, 2)
  assert_eq(report.commands_text_line_count, 2)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_eq(report.bundle_summary_file_fact_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.source_session_fact_mismatch_count, 0)
  assert_eq(report.bundle_summary_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_mismatch_count, 0)
  assert_eq(report.session_check_stdout_marker_failure_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_commands_text_file_read)
  assert_true(!report.opens_live_nic)
  assert_true(!report.live_io_evidence)
}

///|
test "native handoff file fact policy accepts failed handoff facts" {
  let requirement : NativeHandoffPolicyRequirement = {
    allow_failed: true,
    require_ready: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
  let policy_report = native_handoff_policy_report_from_json(
    failed_handoff_json(),
    requirement~,
  )
  assert_true(policy_report.passes())
  let report = native_handoff_file_fact_policy_report_from_json(
    failed_handoff_json(),
    handoff_file_facts(ready=false, session_check_stdout_contains_pass=false),
  )
  assert_true(report.passes())
  assert_eq(report.status, "failed")
  assert_eq(report.command_count, 0)
  assert_eq(report.commands_text_line_count, 0)
}

///|
test "native handoff file fact policy rejects artifact hash drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects session checker stream drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(command_stdout_bytes=2),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects source session fact drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(source_session_status="needs-interface"),
  )
  assert_true(!report.passes())
  assert_true(report.source_session_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects source session schema drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(source_session_schema="stale.schema.v1"),
  )
  assert_true(!report.passes())
  assert_true(report.source_session_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects source session pipeline drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(source_session_pipeline_status="failed"),
  )
  assert_true(!report.passes())
  assert_true(report.source_session_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects source session live-io drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(source_session_executes_live_io=true),
  )
  assert_true(!report.passes())
  assert_true(report.source_session_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects source session adapter drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(source_session_adapter="raw-socket"),
  )
  assert_true(!report.passes())
  assert_true(report.source_session_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects source selected interface drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(source_session_selected_interface="npf-stale"),
  )
  assert_true(!report.passes())
  assert_true(report.source_session_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects source selected-known drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(source_session_selected_interface_known=Some(false)),
  )
  assert_true(!report.passes())
  assert_true(report.source_session_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects source readiness drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(source_session_ready_to_execute_live_plan=Some(false)),
  )
  assert_true(!report.passes())
  assert_true(report.source_session_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects bundle fact drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(bundle_status="needs-interface"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects source bundle status drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(source_session_bundle_status="needs-interface"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects bundle schema drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(bundle_schema="stale.schema.v1"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects bundle adapter drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(bundle_adapter="raw-socket"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects bundle readiness drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(bundle_ready_to_execute_live_plan=Some(false)),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects bundle selected-known drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(bundle_selected_interface_known=Some(false)),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects bundle pcap policy drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(bundle_policy_requires_pcap_artifact_checks=true),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects bundle tshark policy drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(bundle_policy_requires_pcap_tshark_checks=true),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects commands text drift" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(commands_text_lines=["stale command", "other command"]),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "native handoff file fact policy rejects missing session pass marker" {
  let report = native_handoff_file_fact_policy_report_from_json(
    ready_handoff_json(),
    handoff_file_facts(session_check_stdout_contains_pass=false),
  )
  assert_true(!report.passes())
  assert_eq(report.session_check_stdout_marker_failure_count, 1)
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

///|
fn handoff_file_facts(
  ready? : Bool = true,
  artifact_sha256? : String = "sha",
  bundle_sha256? : String = "sha",
  command_stdout_bytes? : Int = 1,
  command_stdout_sha256? : String = "sha",
  source_session_schema? : String = "lockwire.native-live-evidence-session.v1",
  source_session_status? : String = "",
  source_session_pipeline_status? : String = "",
  source_session_executes_live_io? : Bool = false,
  source_session_adapter? : String = "npcap",
  source_session_selected_interface? : String = "__default__",
  source_session_selected_interface_known? : Bool? = None,
  source_session_ready_to_execute_live_plan? : Bool? = None,
  source_session_bundle_status? : String = "",
  bundle_schema? : String = "lockwire.native-live-evidence-bundle.v1",
  bundle_status? : String = "",
  bundle_adapter? : String = "npcap",
  bundle_ready_to_execute_live_plan? : Bool? = None,
  bundle_selected_interface_known? : Bool? = None,
  bundle_policy_requires_pcap_artifact_checks? : Bool = false,
  bundle_policy_requires_pcap_tshark_checks? : Bool = false,
  commands_text_lines? : Array[String] = [],
  session_check_stdout_contains_pass? : Bool = true,
) -> NativeHandoffFileFacts {
  let actual_source_status = if source_session_status == "" {
    if ready {
      "ready"
    } else {
      "needs-interface"
    }
  } else {
    source_session_status
  }
  let actual_source_pipeline_status = if source_session_pipeline_status == "" {
    if ready {
      "passed"
    } else {
      "failed"
    }
  } else {
    source_session_pipeline_status
  }
  let actual_source_selected_interface = if source_session_selected_interface ==
    "__default__" {
    if ready {
      "npf0"
    } else {
      ""
    }
  } else {
    source_session_selected_interface
  }
  let actual_source_selected_known = match
    source_session_selected_interface_known {
    Some(value) => value
    None => ready
  }
  let actual_source_ready = match source_session_ready_to_execute_live_plan {
    Some(value) => value
    None => ready
  }
  let actual_bundle_status = if bundle_status == "" {
    if ready {
      "ready"
    } else {
      "needs-interface"
    }
  } else {
    bundle_status
  }
  let actual_source_bundle_status = if source_session_bundle_status == "" {
    actual_bundle_status
  } else {
    source_session_bundle_status
  }
  let actual_bundle_ready = match bundle_ready_to_execute_live_plan {
    Some(value) => value
    None => ready
  }
  let actual_bundle_selected_known = match bundle_selected_interface_known {
    Some(value) => value
    None => ready
  }
  {
    artifact_facts: handoff_artifact_file_facts(artifact_sha256),
    bundle_summary_fact: {
      path: "_build/bundle/bundle-summary.json",
      present: true,
      bytes: 1,
      sha256: bundle_sha256,
    },
    command_stream_facts: [
      handoff_command_stream_fact(
        "native live evidence session checker", "stdout", command_stdout_bytes, command_stdout_sha256,
      ),
      handoff_command_stream_fact(
        "native live evidence session checker", "stderr", 0, "sha",
      ),
    ],
    commands_text_lines: if commands_text_lines.length() == 0 && ready {
      [
        "powershell scripts\\run-native-live-evidence-bundle.ps1", "powershell scripts\\check-native-live-evidence-guarded-run.ps1",
      ]
    } else {
      commands_text_lines
    },
    source_session_schema,
    source_session_status: actual_source_status,
    source_session_pipeline_status: actual_source_pipeline_status,
    source_session_executes_live_io,
    source_session_adapter,
    source_session_selected_interface: actual_source_selected_interface,
    source_session_selected_interface_known: actual_source_selected_known,
    source_session_ready_to_execute_live_plan: actual_source_ready,
    source_session_bundle_status: actual_source_bundle_status,
    bundle_schema,
    bundle_status: actual_bundle_status,
    bundle_adapter,
    bundle_ready_to_execute_live_plan: actual_bundle_ready,
    bundle_selected_interface_known: actual_bundle_selected_known,
    bundle_policy_requires_pcap_artifact_checks,
    bundle_policy_requires_pcap_tshark_checks,
    session_check_stdout_contains_pass,
  }
}

///|
fn handoff_artifact_file_facts(
  sha256 : String,
) -> Array[NativeHandoffArtifactFileFact] {
  [
    handoff_artifact_file_fact("source_session_summary", sha256),
    handoff_artifact_file_fact("session_check_stdout", sha256),
    handoff_artifact_file_fact("session_check_stderr", sha256),
    handoff_artifact_file_fact("handoff_commands_text", sha256),
  ]
}

///|
fn handoff_artifact_file_fact(
  label : String,
  sha256 : String,
) -> NativeHandoffArtifactFileFact {
  { label, path: "_build/handoff/\{label}", present: true, bytes: 1, sha256 }
}

///|
fn handoff_command_stream_fact(
  command_name : String,
  stream : String,
  bytes : Int,
  sha256 : String,
) -> NativeHandoffCommandStreamFact {
  {
    command_name,
    stream,
    path: "_build/handoff/\{stream}.txt",
    present: true,
    bytes,
    sha256,
  }
}
