///|
test "native handoff run policy accepts no-live dry-run summary" {
  let report = native_handoff_run_policy_report_from_json(dry_run_json())
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, native_handoff_run_policy_schema())
  assert_eq(report.status, "passed")
  assert_eq(report.mode, "dry-run")
  assert_eq(report.command_count, 2)
  assert_eq(report.planned_command_count, 2)
  assert_true(!report.executes_live_io)
  assert_true(!report.live_execution_permitted)
  assert_eq(report.live_policy_failure_count, 0)
  assert_eq(report.command_shape_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "native handoff run policy rejects dry-run with live execution flag" {
  let report = native_handoff_run_policy_report_from_json(
    dry_run_json().replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.live_policy_failure_count > 0)
}

///|
test "native handoff run policy rejects dry-run with live authorization" {
  let report = native_handoff_run_policy_report_from_json(
    dry_run_json().replace(
      old="\"allow_live_execution\":false",
      new="\"allow_live_execution\":true",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 1)
}

///|
test "native handoff run policy rejects confirm name without live authorization" {
  let report = native_handoff_run_policy_report_from_json(
    dry_run_json().replace(
      old="\"confirm_interface_name\":\"\"",
      new="\"confirm_interface_name\":\"npf0\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 1)
}

///|
test "native handoff run policy rejects dry-run with refusal reasons" {
  let report = native_handoff_run_policy_report_from_json(
    dry_run_json().replace(
      old="\"refusal_reasons\":[]",
      new="\"refusal_reasons\":[\"unexpected refusal\"]",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 1)
}

///|
test "native handoff run policy rejects dry-run with validation errors" {
  let report = native_handoff_run_policy_report_from_json(
    dry_run_json().replace(
      old="\"validation_errors\":[]",
      new="\"validation_errors\":[\"unexpected validation error\"]",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 1)
}

///|
test "native handoff run policy rejects default refused summary" {
  let report = native_handoff_run_policy_report_from_json(refused_json())
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
  assert_eq(report.refusal_reason_count, 1)
}

///|
test "native handoff run policy can allow refused summary" {
  let requirement : NativeHandoffRunPolicyRequirement = {
    allow_refused: true,
    allow_failed: false,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_handoff: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: true,
    require_executed_live_commands: false,
  }
  let report = native_handoff_run_policy_report_from_json(
    refused_json(),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.status, "refused")
  assert_eq(report.mode, "refused")
}

///|
test "native handoff run policy rejects checker failure by default" {
  let report = native_handoff_run_policy_report_from_json(failed_json())
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
  assert_true(report.handoff_check_shape_failure_count > 0)
}

///|
test "native handoff run policy rejects missing handoff checker execution record" {
  let report = native_handoff_run_policy_report_from_json(
    dry_run_json().replace(
      old="\"name\":\"native live evidence handoff checker\",\"may_open_nic_when_run\":false,\"executed\":true",
      new="\"name\":\"native live evidence handoff checker\",\"may_open_nic_when_run\":false,\"executed\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.handoff_check_shape_failure_count > 0)
}

///|
test "native handoff run policy can allow failed summary" {
  let requirement : NativeHandoffRunPolicyRequirement = {
    allow_refused: false,
    allow_failed: true,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_handoff: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
    require_executed_live_commands: false,
  }
  let report = native_handoff_run_policy_report_from_json(
    failed_json(),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.status, "failed")
  assert_eq(report.mode, "failed")
}

///|
test "native handoff run policy rejects failed summary without validation errors" {
  let requirement : NativeHandoffRunPolicyRequirement = {
    allow_refused: false,
    allow_failed: true,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_handoff: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
    require_executed_live_commands: false,
  }
  let report = native_handoff_run_policy_report_from_json(
    failed_json().replace(
      old="\"validation_errors\":[\"handoff checker failed with exit code 1\"]",
      new="\"validation_errors\":[]",
    ),
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 1)
}

///|
test "native handoff run policy accepts live execution summary when required" {
  let report = native_handoff_run_policy_report_from_json(
    live_execution_json(),
    requirement=native_handoff_run_live_requirement(),
  )
  assert_eq(report.parse_error_count, 0)
  assert_eq(report.schema_error_count, 0)
  assert_eq(report.status_policy_failure_count, 0)
  assert_eq(report.live_policy_failure_count, 0)
  assert_eq(report.ready_policy_failure_count, 0)
  assert_eq(report.handoff_check_shape_failure_count, 0)
  assert_eq(report.command_shape_failure_count, 0)
  assert_eq(report.pcap_policy_failure_count, 0)
  assert_true(report.passes())
  assert_eq(report.status, "passed")
  assert_eq(report.mode, "live-execution")
  assert_true(report.executes_live_io)
  assert_true(report.live_execution_permitted)
  assert_true(report.selected_interface_concrete)
  assert_eq(report.command_shape_failure_count, 0)
}

///|
test "native handoff run policy rejects live execution without authorization" {
  let report = native_handoff_run_policy_report_from_json(
    live_execution_json().replace(
      old="\"allow_live_execution\":true",
      new="\"allow_live_execution\":false",
    ),
    requirement=native_handoff_run_live_requirement(),
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 2)
}

///|
test "native handoff run policy rejects live execution with mismatched confirm interface" {
  let report = native_handoff_run_policy_report_from_json(
    live_execution_json().replace(
      old="\"confirm_interface_name\":\"npf0\"",
      new="\"confirm_interface_name\":\"other0\"",
    ),
    requirement=native_handoff_run_live_requirement(),
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 1)
}

///|
test "native handoff run policy rejects live execution with placeholder selected interface" {
  let report = native_handoff_run_policy_report_from_json(
    live_execution_json()
    .replace(
      old="\"confirm_interface_name\":\"npf0\"",
      new="\"confirm_interface_name\":\"<NPF_INTERFACE_NAME>\"",
    )
    .replace(
      old="\"selected_interface\":\"npf0\"",
      new="\"selected_interface\":\"<NPF_INTERFACE_NAME>\"",
    ),
    requirement=native_handoff_run_live_requirement(),
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 1)
  assert_eq(report.ready_policy_failure_count, 1)
}

///|
test "native handoff run policy rejects missing executed live command" {
  let report = native_handoff_run_policy_report_from_json(
    live_execution_json().replace(
      old="\"name\":\"native guarded live execution\",\"may_open_nic_when_run\":true,\"executed\":true",
      new="\"name\":\"native guarded live execution\",\"may_open_nic_when_run\":true,\"executed\":false",
    ),
    requirement=native_handoff_run_live_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native handoff run policy rejects missing pcap gate" {
  let requirement : NativeHandoffRunPolicyRequirement = {
    allow_refused: false,
    allow_failed: false,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_handoff: false,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: false,
    require_executed_live_commands: false,
  }
  let report = native_handoff_run_policy_report_from_json(
    dry_run_json(),
    requirement~,
  )
  assert_true(!report.passes())
  assert_true(report.pcap_policy_failure_count > 0)
}

///|
test "native handoff run policy rejects malformed json" {
  let report = native_handoff_run_policy_report_from_json("{")
  assert_true(!report.passes())
  assert_eq(report.parse_error_count, 1)
}

///|
test "native handoff run file fact policy accepts dry-run facts" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_handoff_run_file_fact_policy_schema())
  assert_eq(report.runner_schema, native_handoff_run_policy_schema())
  assert_eq(report.status, "passed")
  assert_eq(report.mode, "dry-run")
  assert_eq(report.command_count, 2)
  assert_eq(report.planned_command_count, 2)
  assert_eq(report.expected_command_stream_fact_count, 2)
  assert_eq(report.command_stream_fact_count, 2)
  assert_eq(report.handoff_plan_file_fact_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.source_handoff_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.opens_live_nic)
  assert_true(!report.live_io_evidence)
}

///|
test "native handoff run file fact policy accepts live execution facts" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    live_execution_json(),
    handoff_run_file_facts(live=true, pcap=true, tshark=true),
  )
  assert_true(report.passes())
  assert_eq(report.mode, "live-execution")
  assert_eq(report.expected_command_stream_fact_count, 6)
  assert_eq(report.command_stream_fact_count, 6)
}

///|
test "native handoff run file fact policy rejects handoff plan hash drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(handoff_plan_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.handoff_plan_file_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects handoff checker stream drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(handoff_check_stdout_bytes=2),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects live command stream drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    live_execution_json(),
    handoff_run_file_facts(
      live=true,
      pcap=true,
      tshark=true,
      live_command_stdout_bytes=2,
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects dry-run live command stream facts" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(extra_live_stream_facts=true),
  )
  assert_true(!report.passes())
  assert_eq(report.expected_command_stream_fact_count, 2)
  assert_true(report.command_stream_fact_count > 2)
}

///|
test "native handoff run file fact policy rejects source handoff fact drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(source_handoff_status="needs-interface"),
  )
  assert_true(!report.passes())
  assert_true(report.source_handoff_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects source handoff schema drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(source_handoff_schema="stale.schema.v1"),
  )
  assert_true(!report.passes())
  assert_true(report.source_handoff_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects source handoff live-io drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(source_handoff_executes_live_io=true),
  )
  assert_true(!report.passes())
  assert_true(report.source_handoff_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects source handoff adapter drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(source_handoff_adapter="raw-socket"),
  )
  assert_true(!report.passes())
  assert_true(report.source_handoff_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects source session status drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(source_handoff_source_session_status="failed"),
  )
  assert_true(!report.passes())
  assert_true(report.source_handoff_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects source bundle status drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(source_handoff_bundle_status="needs-interface"),
  )
  assert_true(!report.passes())
  assert_true(report.source_handoff_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects source selected interface drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(source_handoff_selected_interface="npf-stale"),
  )
  assert_true(!report.passes())
  assert_true(report.source_handoff_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects source command count drift" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(source_handoff_command_count=3),
  )
  assert_true(!report.passes())
  assert_true(report.source_handoff_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects source pcap policy weakening" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(pcap=true),
  )
  assert_true(!report.passes())
  assert_true(report.source_handoff_fact_mismatch_count > 0)
}

///|
test "native handoff run file fact policy rejects source tshark policy weakening" {
  let report = native_handoff_run_file_fact_policy_report_from_json(
    dry_run_json(),
    handoff_run_file_facts(tshark=true),
  )
  assert_true(!report.passes())
  assert_true(report.source_handoff_fact_mismatch_count > 0)
}

///|
fn dry_run_json() -> String {
  handoff_run_json(
    status="passed",
    mode="dry-run",
    allow_live=false,
    live=false,
    handoff_check_exit_code=0,
    pcap=false,
    tshark=false,
    refused=false,
    failed=false,
  )
}

///|
fn refused_json() -> String {
  handoff_run_json(
    status="refused",
    mode="refused",
    allow_live=true,
    live=false,
    handoff_check_exit_code=0,
    pcap=true,
    tshark=true,
    refused=true,
    failed=false,
  )
}

///|
fn failed_json() -> String {
  handoff_run_json(
    status="failed",
    mode="failed",
    allow_live=false,
    live=false,
    handoff_check_exit_code=1,
    pcap=false,
    tshark=false,
    refused=false,
    failed=true,
  )
}

///|
fn live_execution_json() -> String {
  handoff_run_json(
    status="passed",
    mode="live-execution",
    allow_live=true,
    live=true,
    handoff_check_exit_code=0,
    pcap=true,
    tshark=true,
    refused=false,
    failed=false,
  )
}

///|
fn handoff_run_json(
  status~ : String,
  mode~ : String,
  allow_live~ : Bool,
  live~ : Bool,
  handoff_check_exit_code~ : Int,
  pcap~ : Bool,
  tshark~ : Bool,
  refused~ : Bool,
  failed~ : Bool,
) -> String {
  "{" +
  "\"schema\":\"lockwire.native-live-evidence-handoff-run.v1\"," +
  "\"generated_at_utc\":\"2026-07-03T00:00:00Z\"," +
  "\"status\":\"\{status}\"," +
  "\"mode\":\"\{mode}\"," +
  "\"executes_live_io\":\{bool_json(live)}," +
  "\"live_execution_permitted\":\{bool_json(live)}," +
  "\"allow_live_execution\":\{bool_json(allow_live)}," +
  "\"confirm_interface_name\":\"\{if live { "npf0" } else if refused { "wrong0" } else { "" }}\"," +
  "\"root_dir\":\"C:/repo\"," +
  "\"out_dir\":\"_build/handoff-run\"," +
  "\"summary_path\":\"_build/handoff-run/handoff-run-summary.json\"," +
  "\"handoff_plan_path\":\"_build/handoff/live-evidence-handoff-plan.json\"," +
  "\"handoff_plan_sha256\":\"sha\"," +
  "\"handoff_status\":\"ready\"," +
  "\"adapter\":\"npcap\"," +
  "\"source_session_status\":\"ready\"," +
  "\"bundle_status\":\"ready\"," +
  "\"selected_interface\":\"npf0\"," +
  "\"planned_command_count\":2," +
  "\"policy\":{" +
  "\"require_pcap_artifact_checks\":\{bool_json(pcap)}," +
  "\"require_pcap_tshark_checks\":\{bool_json(tshark)}" +
  "}," +
  "\"handoff_check\":" +
  handoff_check_json(exit_code=handoff_check_exit_code, pcap~, tshark~) +
  "," +
  "\"commands\":[" +
  handoff_runner_command_json(executed=live, pcap~, tshark~) +
  "," +
  guarded_checker_command_json(executed=live, pcap~, tshark~) +
  "]," +
  "\"refusal_reasons\":\{if refused { "[\"-ConfirmInterfaceName must match handoff selected interface\"]" } else { "[]" }}," +
  "\"validation_errors\":\{if failed { "[\"handoff checker failed with exit code 1\"]" } else { "[]" }}" +
  "}"
}

///|
fn handoff_check_json(exit_code~ : Int, pcap~ : Bool, tshark~ : Bool) -> String {
  executed_command_json(
    "native live evidence handoff checker",
    false,
    true,
    exit_code,
    [
      "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-native-live-evidence-handoff-plan.ps1",
      "-HandoffPlanPath", "_build/handoff/live-evidence-handoff-plan.json", "-RootDir",
      "C:/repo", "-RequireNoLiveExecution", "-RequireReady",
    ] +
    pcap_arg(pcap) +
    tshark_arg(tshark),
  )
}

///|
fn handoff_runner_command_json(
  executed~ : Bool,
  pcap~ : Bool,
  tshark~ : Bool,
) -> String {
  executed_command_json(
    "native guarded live execution",
    true,
    executed,
    if executed {
      0
    } else {
      -1
    },
    [
      "-ExecutionPolicy", "Bypass", "-File", "scripts\\run-native-live-evidence-bundle.ps1",
      "-BundleSummaryPath", "_build/bundle/bundle-summary.json", "-OutDir", "_build/live",
      "-RequireReady", "-AllowLiveExecution", "-ConfirmInterfaceName", "npf0",
    ] +
    pcap_arg(pcap) +
    tshark_arg(tshark),
  )
}

///|
fn guarded_checker_command_json(
  executed~ : Bool,
  pcap~ : Bool,
  tshark~ : Bool,
) -> String {
  executed_command_json(
    "native live execution guarded summary checker",
    false,
    executed,
    if executed {
      0
    } else {
      -1
    },
    [
      "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-native-live-evidence-guarded-run.ps1",
      "-GuardedRunSummaryPath", "_build/live/guarded-live-run-summary.json", "-RootDir",
      "C:/repo", "-RequireLiveExecution", "-RequireReadyBundle", "-RequireExecutedLiveCommands",
    ] +
    pcap_arg(pcap) +
    tshark_arg(tshark),
  )
}

///|
fn executed_command_json(
  name : String,
  may_open : Bool,
  executed : Bool,
  exit_code : Int,
  args : Array[String],
) -> String {
  "{\"name\":\"\{name}\"," +
  "\"may_open_nic_when_run\":\{bool_json(may_open)}," +
  "\"executed\":\{bool_json(executed)}," +
  "\"exit_code\":\{if executed { exit_code.to_string() } else { "null" }}," +
  "\"args\":[\{args_json(args)}]," +
  "\"command_line\":\"\{if executed { "" } else { "powershell \{name}" }}\"," +
  "\"stdout_path\":\"\{if executed { "_build/handoff-run/stdout.txt" } else { "" }}\"," +
  "\"stdout_bytes\":\{if executed { 1 } else { 0 }}," +
  "\"stdout_sha256\":\"\{if executed { "sha" } else { "" }}\"," +
  "\"stderr_path\":\"\{if executed { "_build/handoff-run/stderr.txt" } else { "" }}\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"\{if executed { "sha" } else { "" }}\"}"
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
fn handoff_run_file_facts(
  live? : Bool = false,
  pcap? : Bool = false,
  tshark? : Bool = false,
  handoff_plan_sha256? : String = "sha",
  handoff_check_stdout_bytes? : Int = 1,
  live_command_stdout_bytes? : Int = 1,
  source_handoff_schema? : String = "lockwire.native-live-evidence-handoff.v1",
  source_handoff_status? : String = "ready",
  source_handoff_executes_live_io? : Bool = false,
  source_handoff_adapter? : String = "npcap",
  source_handoff_source_session_status? : String = "ready",
  source_handoff_bundle_status? : String = "ready",
  source_handoff_selected_interface? : String = "npf0",
  source_handoff_command_count? : Int = 2,
  extra_live_stream_facts? : Bool = false,
) -> NativeHandoffRunFileFacts {
  let streams : Array[NativeHandoffRunCommandStreamFact] = [
    handoff_run_command_stream_fact(
      "native live evidence handoff checker", "stdout", handoff_check_stdout_bytes,
      "sha",
    ),
    handoff_run_command_stream_fact(
      "native live evidence handoff checker", "stderr", 0, "sha",
    ),
  ]
  if live || extra_live_stream_facts {
    streams.push(
      handoff_run_command_stream_fact(
        "native guarded live execution", "stdout", live_command_stdout_bytes, "sha",
      ),
    )
    streams.push(
      handoff_run_command_stream_fact(
        "native guarded live execution", "stderr", 0, "sha",
      ),
    )
    streams.push(
      handoff_run_command_stream_fact(
        "native live execution guarded summary checker", "stdout", live_command_stdout_bytes,
        "sha",
      ),
    )
    streams.push(
      handoff_run_command_stream_fact(
        "native live execution guarded summary checker", "stderr", 0, "sha",
      ),
    )
  }
  {
    handoff_plan_fact: {
      path: "_build/handoff/live-evidence-handoff-plan.json",
      present: true,
      bytes: 1,
      sha256: handoff_plan_sha256,
    },
    command_stream_facts: streams,
    source_handoff_schema,
    source_handoff_status,
    source_handoff_executes_live_io,
    source_handoff_adapter,
    source_handoff_source_session_status,
    source_handoff_bundle_status,
    source_handoff_selected_interface,
    source_handoff_command_count,
    source_handoff_policy_requires_pcap_artifact_checks: pcap,
    source_handoff_policy_requires_pcap_tshark_checks: tshark,
  }
}

///|
fn handoff_run_command_stream_fact(
  command_name : String,
  stream : String,
  bytes : Int,
  sha256 : String,
) -> NativeHandoffRunCommandStreamFact {
  {
    command_name,
    stream,
    path: "_build/handoff-run/\{stream}.txt",
    present: true,
    bytes,
    sha256,
  }
}
