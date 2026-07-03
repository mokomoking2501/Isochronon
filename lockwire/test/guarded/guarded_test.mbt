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
test "native guarded run policy rejects default refused summary" {
  let report = native_guarded_run_policy_report_from_json(refused_json())
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
  assert_eq(report.refusal_reason_count, 1)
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
fn guarded_json(
  status~ : String,
  mode~ : String,
  allow_live~ : Bool,
  live~ : Bool,
  ready~ : Bool,
  pcap~ : Bool,
  tshark~ : Bool,
  refused~ : Bool,
) -> String {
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
  "\"validation_errors\":[]" +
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
