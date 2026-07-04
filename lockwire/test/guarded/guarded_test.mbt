///|
test "native guarded run policy accepts no-live dry-run summary" {
  let report = native_guarded_run_policy_report_from_json(dry_run_json())
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, native_guarded_run_policy_schema())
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
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "native guarded run policy rejects dry-run with live execution flag" {
  let report = native_guarded_run_policy_report_from_json(
    dry_run_json().replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 2)
}

///|
test "native guarded run policy rejects dry-run with live authorization" {
  let report = native_guarded_run_policy_report_from_json(
    dry_run_json().replace(
      old="\"allow_live_execution\":false",
      new="\"allow_live_execution\":true",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
}

///|
test "native guarded run policy rejects default refused summary" {
  let report = native_guarded_run_policy_report_from_json(refused_json())
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
  assert_eq(report.refusal_reason_count, 1)
}

///|
test "native guarded run policy rejects failed summary by default" {
  let report = native_guarded_run_policy_report_from_json(failed_json())
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
  assert_eq(report.live_policy_failure_count, 0)
}

///|
test "native guarded run policy can allow failed summary with validation error" {
  let requirement : NativeGuardedRunPolicyRequirement = {
    allow_refused: false,
    allow_failed: true,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_bundle: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
    require_executed_live_commands: false,
  }
  let report = native_guarded_run_policy_report_from_json(
    failed_json(),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.status, "failed")
  assert_eq(report.mode, "dry-run")
}

///|
test "native guarded run policy rejects failed summary without validation error" {
  let requirement : NativeGuardedRunPolicyRequirement = {
    allow_refused: false,
    allow_failed: true,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_bundle: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
    require_executed_live_commands: false,
  }
  let report = native_guarded_run_policy_report_from_json(
    failed_json().replace(
      old="\"validation_errors\":[\"bundle checker failed with exit code 1\"]",
      new="\"validation_errors\":[]",
    ),
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 1)
}

///|
test "native guarded run policy can allow refused summary" {
  let requirement : NativeGuardedRunPolicyRequirement = {
    allow_refused: true,
    allow_failed: false,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_bundle: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: true,
    require_executed_live_commands: false,
  }
  let report = native_guarded_run_policy_report_from_json(
    refused_json(),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.status, "refused")
  assert_eq(report.mode, "refused")
}

///|
test "native guarded run policy rejects refused summary without live authorization" {
  let requirement : NativeGuardedRunPolicyRequirement = {
    allow_refused: true,
    allow_failed: false,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_bundle: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: true,
    require_executed_live_commands: false,
  }
  let report = native_guarded_run_policy_report_from_json(
    refused_json().replace(
      old="\"allow_live_execution\":true",
      new="\"allow_live_execution\":false",
    ),
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
}

///|
test "native guarded run policy rejects ready requirement for unready bundle" {
  let report = native_guarded_run_policy_report_from_json(
    dry_run_json(),
    requirement=native_guarded_run_ready_requirement(),
  )
  assert_true(!report.passes())
  assert_eq(report.ready_policy_failure_count, 3)
}

///|
test "native guarded run policy accepts live execution summary when required" {
  let report = native_guarded_run_policy_report_from_json(
    live_execution_json(),
    requirement=native_guarded_run_live_requirement(),
  )
  assert_true(report.passes())
  assert_eq(report.status, "passed")
  assert_eq(report.mode, "live-execution")
  assert_true(report.executes_live_io)
  assert_true(report.live_execution_permitted)
  assert_eq(report.command_shape_failure_count, 0)
}

///|
test "native guarded run policy rejects live execution with mismatched confirm interface" {
  let report = native_guarded_run_policy_report_from_json(
    live_execution_json().replace(
      old="\"confirm_interface_name\":\"npf0\"",
      new="\"confirm_interface_name\":\"other0\"",
    ),
    requirement=native_guarded_run_live_requirement(),
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 1)
}

///|
test "native guarded run policy rejects live execution with placeholder selected interface" {
  let report = native_guarded_run_policy_report_from_json(
    live_execution_json()
    .replace(
      old="\"confirm_interface_name\":\"npf0\"",
      new="\"confirm_interface_name\":\"<NPF_INTERFACE_NAME>\"",
    )
    .replace(
      old="\"selected_interface\":\"npf0\"",
      new="\"selected_interface\":\"<NPF_INTERFACE_NAME>\"",
    ),
    requirement=native_guarded_run_live_requirement(),
  )
  assert_true(!report.passes())
  assert_eq(report.live_policy_failure_count, 1)
}

///|
test "native guarded run policy rejects missing executed live command" {
  let report = native_guarded_run_policy_report_from_json(
    live_execution_json().replace(
      old="\"name\":\"native live preflight\",\"may_open_nic_when_run\":true,\"executed\":true",
      new="\"name\":\"native live preflight\",\"may_open_nic_when_run\":true,\"executed\":false",
    ),
    requirement=native_guarded_run_live_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native guarded run policy rejects missing pcap gate" {
  let requirement : NativeGuardedRunPolicyRequirement = {
    allow_refused: false,
    allow_failed: false,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_bundle: false,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: false,
    require_executed_live_commands: false,
  }
  let report = native_guarded_run_policy_report_from_json(
    dry_run_json(),
    requirement~,
  )
  assert_true(!report.passes())
  assert_true(report.pcap_policy_failure_count > 0)
}

///|
test "native guarded run file fact policy accepts dry-run facts" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_guarded_run_file_fact_policy_schema())
  assert_eq(report.guarded_schema, native_guarded_run_policy_schema())
  assert_eq(report.status, "passed")
  assert_eq(report.mode, "dry-run")
  assert_eq(report.command_count, 2)
  assert_eq(report.expected_command_stream_fact_count, 2)
  assert_eq(report.command_stream_fact_count, 2)
  assert_eq(report.bundle_summary_file_fact_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.bundle_summary_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.opens_live_nic)
  assert_true(!report.live_io_evidence)
}

///|
test "native guarded run file fact policy accepts live execution facts" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    live_execution_json(),
    guarded_file_facts(ready=true, live=true, pcap=true, tshark=true),
  )
  assert_eq(report.status, "passed")
  assert_eq(report.mode, "live-execution")
  assert_eq(report.expected_command_stream_fact_count, 6)
  assert_eq(report.command_stream_fact_count, 6)
  assert_eq(report.bundle_summary_file_fact_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.bundle_summary_fact_mismatch_count, 0)
  assert_true(report.passes())
}

///|
test "native guarded run file fact policy rejects bundle hash drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(bundle_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_file_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects command stream drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(command_stdout_bytes=2),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects bundle summary drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(bundle_status="ready"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects bundle schema drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(bundle_schema="stale.schema.v1"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects bundle pipeline drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(bundle_pipeline_status="failed"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects bundle readiness drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(bundle_ready_to_execute_live_plan=Some(true)),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects bundle selected interface drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(bundle_selected_interface="npf0"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects bundle adapter drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(bundle_adapter="raw-socket"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects bundle selected-known drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(bundle_selected_interface_known=Some(true)),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects bundle pcap policy drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(bundle_policy_requires_pcap_artifact_checks=Some(true)),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects bundle tshark policy drift" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(bundle_policy_requires_pcap_tshark_checks=Some(true)),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_summary_fact_mismatch_count > 0)
}

///|
test "native guarded run file fact policy rejects unexecuted command streams" {
  let report = native_guarded_run_file_fact_policy_report_from_json(
    dry_run_json(),
    guarded_file_facts(live=true),
  )
  assert_true(!report.passes())
  assert_eq(report.expected_command_stream_fact_count, 2)
  assert_eq(report.command_stream_fact_count, 6)
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
fn dry_run_json() -> String {
  guarded_json(
    status="passed",
    mode="dry-run",
    allow_live=false,
    live=false,
    ready=false,
    pcap=false,
    tshark=false,
    refused=false,
  )
}

///|
fn refused_json() -> String {
  guarded_json(
    status="refused",
    mode="refused",
    allow_live=true,
    live=false,
    ready=true,
    pcap=true,
    tshark=true,
    refused=true,
  )
}

///|
fn live_execution_json() -> String {
  guarded_json(
    status="passed",
    mode="live-execution",
    allow_live=true,
    live=true,
    ready=true,
    pcap=true,
    tshark=true,
    refused=false,
  )
}

///|
fn failed_json() -> String {
  guarded_json(
    status="failed",
    mode="dry-run",
    allow_live=false,
    live=false,
    ready=false,
    pcap=false,
    tshark=false,
    refused=false,
    failed=true,
  )
}

///|
fn guarded_json(
  status~ : String,
  mode~ : String,
  allow_live~ : Bool,
  live~ : Bool,
  ready~ : Bool,
  pcap~ : Bool,
  tshark~ : Bool,
  refused~ : Bool,
  failed? : Bool = false,
) -> String {
  let validation_errors = if failed {
    "[\"bundle checker failed with exit code 1\"]"
  } else {
    "[]"
  }
  "{" +
  "\"schema\":\"lockwire.native-live-evidence-guarded-run.v1\"," +
  "\"status\":\"\{status}\"," +
  "\"mode\":\"\{mode}\"," +
  "\"executes_live_io\":\{bool_json(live)}," +
  "\"live_execution_permitted\":\{bool_json(live)}," +
  "\"allow_live_execution\":\{bool_json(allow_live)}," +
  "\"confirm_interface_name\":\"\{if ready { "npf0" } else { "" }}\"," +
  "\"root_dir\":\"C:/repo\"," +
  "\"out_dir\":\"_build/guarded\"," +
  "\"summary_path\":\"_build/guarded/guarded-live-run-summary.json\"," +
  "\"bundle_summary_path\":\"_build/bundle/bundle-summary.json\"," +
  "\"bundle_summary_sha256\":\"sha\"," +
  "\"bundle_status\":\"\{if ready { "ready" } else { "needs-interface" }}\"," +
  "\"bundle_pipeline_status\":\"passed\"," +
  "\"bundle_ready_to_execute_live_plan\":\{bool_json(ready)}," +
  "\"adapter\":\"npcap\"," +
  "\"selected_interface\":\"\{if ready { "npf0" } else { "npf-placeholder" }}\"," +
  "\"selected_interface_known\":\{bool_json(ready)}," +
  "\"plan_path\":\"_build/bundle/live/live-evidence-plan.json\"," +
  "\"plan_status\":\"\{if ready { "ready" } else { "needs-interface" }}\"," +
  "\"live_manifest_path\":\"_build/live/preflight-manifest.json\"," +
  "\"planned_command_count\":2," +
  "\"policy\":{" +
  "\"require_ready\":\{bool_json(ready)}," +
  "\"allow_unlisted_interface\":false," +
  "\"require_pcap_artifact_checks\":\{bool_json(pcap)}," +
  "\"require_pcap_tshark_checks\":\{bool_json(tshark)}" +
  "}," +
  "\"bundle_check\":" +
  bundle_check_json(ready~, pcap~, tshark~) +
  "," +
  "\"commands\":[" +
  command_json(
    "native live preflight",
    true,
    live,
    pcap_live_args(pcap) + tshark_live_args(tshark),
  ) +
  "," +
  command_json(
    "native live manifest checker",
    false,
    live,
    pcap_require_args(pcap) + tshark_require_args(tshark),
  ) +
  "]," +
  "\"refusal_reasons\":\{if refused { "[\"missing confirm\"]" } else { "[]" }}," +
  "\"validation_errors\":\{validation_errors}" +
  "}"
}

///|
fn bundle_check_json(ready~ : Bool, pcap~ : Bool, tshark~ : Bool) -> String {
  command_json(
    "native live evidence bundle checker",
    false,
    true,
    [
      "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-native-live-evidence-bundle.ps1",
      "-BundleSummaryPath", "_build/bundle/bundle-summary.json",
    ] +
    ready_arg(ready) +
    pcap_require_args(pcap) +
    tshark_require_args(tshark),
  )
}

///|
fn command_json(
  name : String,
  may_open : Bool,
  executed : Bool,
  args : Array[String],
) -> String {
  "{\"name\":\"\{name}\"," +
  "\"may_open_nic_when_run\":\{bool_json(may_open)}," +
  "\"executed\":\{bool_json(executed)}," +
  "\"exit_code\":0," +
  "\"args\":[\{args_json(args)}]," +
  "\"stdout_path\":\"\{if executed { "_build/guarded/stdout.txt" } else { "" }}\"," +
  "\"stdout_bytes\":\{if executed { 1 } else { 0 }}," +
  "\"stdout_sha256\":\"\{if executed { "sha" } else { "" }}\"," +
  "\"stderr_path\":\"\{if executed { "_build/guarded/stderr.txt" } else { "" }}\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"\{if executed { "sha" } else { "" }}\"}"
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
fn pcap_require_args(enabled : Bool) -> Array[String] {
  if enabled {
    ["-RequirePcapArtifactChecks"]
  } else {
    []
  }
}

///|
fn tshark_require_args(enabled : Bool) -> Array[String] {
  if enabled {
    ["-RequirePcapTSharkChecks"]
  } else {
    []
  }
}

///|
fn pcap_live_args(enabled : Bool) -> Array[String] {
  if enabled {
    ["-CheckPcapArtifacts"]
  } else {
    []
  }
}

///|
fn tshark_live_args(enabled : Bool) -> Array[String] {
  if enabled {
    ["-CheckPcapWithTShark"]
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
fn guarded_file_facts(
  bundle_sha256? : String = "sha",
  command_stdout_bytes? : Int = 1,
  command_stdout_sha256? : String = "sha",
  bundle_status? : String = "",
  bundle_schema? : String = "lockwire.native-live-evidence-bundle.v1",
  bundle_pipeline_status? : String = "passed",
  bundle_ready_to_execute_live_plan? : Bool? = None,
  bundle_selected_interface? : String = "",
  bundle_adapter? : String = "npcap",
  bundle_selected_interface_known? : Bool? = None,
  bundle_policy_requires_pcap_artifact_checks? : Bool? = None,
  bundle_policy_requires_pcap_tshark_checks? : Bool? = None,
  ready? : Bool = false,
  live? : Bool = false,
  pcap? : Bool = false,
  tshark? : Bool = false,
) -> NativeGuardedRunFileFacts {
  let actual_bundle_status = if bundle_status == "" {
    if ready {
      "ready"
    } else {
      "needs-interface"
    }
  } else {
    bundle_status
  }
  let actual_bundle_ready = match bundle_ready_to_execute_live_plan {
    Some(value) => value
    None => ready
  }
  let actual_bundle_selected_interface = if bundle_selected_interface == "" {
    if ready {
      "npf0"
    } else {
      "npf-placeholder"
    }
  } else {
    bundle_selected_interface
  }
  let actual_bundle_selected_known = match bundle_selected_interface_known {
    Some(value) => value
    None => ready
  }
  let actual_bundle_pcap = match bundle_policy_requires_pcap_artifact_checks {
    Some(value) => value
    None => pcap
  }
  let actual_bundle_tshark = match bundle_policy_requires_pcap_tshark_checks {
    Some(value) => value
    None => tshark
  }
  {
    bundle_summary_fact: {
      path: "_build/bundle/bundle-summary.json",
      present: true,
      bytes: 1,
      sha256: bundle_sha256,
    },
    command_stream_facts: guarded_command_stream_facts(
      live, command_stdout_bytes, command_stdout_sha256,
    ),
    bundle_schema,
    bundle_status: actual_bundle_status,
    bundle_pipeline_status,
    bundle_ready_to_execute_live_plan: actual_bundle_ready,
    bundle_selected_interface: actual_bundle_selected_interface,
    bundle_adapter,
    bundle_selected_interface_known: actual_bundle_selected_known,
    bundle_policy_requires_pcap_artifact_checks: actual_bundle_pcap,
    bundle_policy_requires_pcap_tshark_checks: actual_bundle_tshark,
  }
}

///|
fn guarded_command_stream_facts(
  include_live_commands : Bool,
  stdout_bytes : Int,
  stdout_sha256 : String,
) -> Array[NativeGuardedRunCommandStreamFact] {
  let facts : Array[NativeGuardedRunCommandStreamFact] = [
    guarded_command_stream_fact(
      "native live evidence bundle checker", "stdout", stdout_bytes, stdout_sha256,
    ),
    guarded_command_stream_fact(
      "native live evidence bundle checker", "stderr", 0, "sha",
    ),
  ]
  if include_live_commands {
    facts.push(
      guarded_command_stream_fact(
        "native live preflight", "stdout", stdout_bytes, stdout_sha256,
      ),
    )
    facts.push(
      guarded_command_stream_fact("native live preflight", "stderr", 0, "sha"),
    )
    facts.push(
      guarded_command_stream_fact(
        "native live manifest checker", "stdout", stdout_bytes, stdout_sha256,
      ),
    )
    facts.push(
      guarded_command_stream_fact(
        "native live manifest checker", "stderr", 0, "sha",
      ),
    )
  }
  facts
}

///|
fn guarded_command_stream_fact(
  command_name : String,
  stream : String,
  bytes : Int,
  sha256 : String,
) -> NativeGuardedRunCommandStreamFact {
  {
    command_name,
    stream,
    path: "_build/guarded/\{stream}.txt",
    present: true,
    bytes,
    sha256,
  }
}
