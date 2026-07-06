///|
test "provider harness run-plan summary accepts no-live dry run" {
  let report = provider_harness_run_plan_summary_policy_report_from_json(
    provider_run_plan_summary_json(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, provider_harness_run_plan_summary_schema())
  assert_eq(report.plan_schema, provider_harness_live_run_plan_schema())
  assert_eq(report.status, "passed")
  assert_eq(report.plan_status, "dry-run-plan-ready")
  assert_eq(report.provider, "moonecat")
  assert_eq(report.handoff_command, "scan")
  assert_true(!report.live_execution_requested)
  assert_true(!report.live_execution_authorized)
  assert_true(!report.executes_live_io_now)
  assert_true(!report.plan_may_open_device_when_run)
  assert_true(!report.command_may_open_device_when_run)
  assert_eq(report.request_plan_mismatch_count, 0)
  assert_eq(report.artifact_count, 2)
  assert_eq(report.present_artifact_count, 2)
}

///|
test "provider harness run-plan summary accepts authorized plan without executing live io" {
  let report = provider_harness_run_plan_summary_policy_report_from_json(
    provider_run_plan_summary_json(
      provider="profinet",
      request_handoff="rpc-b4",
      handoff="rpc-b4",
      plan_status="live-run-authorized",
      allow_live=true,
      plan_live_authorized=true,
      plan_may_open=true,
      exact_required=true,
      exact_matched=true,
    ),
  )
  assert_true(report.passes())
  assert_eq(report.plan_status, "live-run-authorized")
  assert_true(report.live_execution_requested)
  assert_true(report.live_execution_authorized)
  assert_true(report.plan_may_open_device_when_run)
  assert_true(!report.command_may_open_device_when_run)
  assert_true(!report.executes_live_io_now)
  assert_true(report.exact_confirmation_required)
  assert_true(report.exact_confirmation_matched)
}

///|
test "provider harness run-plan summary rejects script command that may open device" {
  let report = provider_harness_run_plan_summary_policy_report_from_json(
    provider_run_plan_summary_json(command_may_open=true),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
  assert_true(report.authorization_policy_failure_count > 0)
}

///|
test "provider harness run-plan summary rejects live evidence claim" {
  let report = provider_harness_run_plan_summary_policy_report_from_json(
    provider_run_plan_summary_json(summary_live_claim=true),
  )
  assert_true(!report.passes())
  assert_true(report.boundary_policy_failure_count > 0)
  assert_true(report.summary_live_evidence_claim)
}

///|
test "provider harness run-plan summary rejects request and plan drift" {
  let report = provider_harness_run_plan_summary_policy_report_from_json(
    provider_run_plan_summary_json(request_handoff="scan", handoff="rpc-b4"),
  )
  assert_true(!report.passes())
  assert_eq(report.request_plan_mismatch_count, 1)
}

///|
test "provider harness run-plan summary rejects blocked plan status as non handoff" {
  let report = provider_harness_run_plan_summary_policy_report_from_json(
    provider_run_plan_summary_json(plan_status="blocked-live-confirmation"),
  )
  assert_true(!report.passes())
  assert_true(report.schema_error_count > 0)
  assert_true(report.authorization_policy_failure_count > 0)
}

///|
test "provider harness run-plan summary file fact policy accepts no-live runner facts" {
  let report = provider_harness_run_plan_summary_file_fact_policy_report_from_json(
    provider_run_plan_summary_json(),
    provider_run_plan_summary_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    provider_harness_run_plan_summary_file_fact_policy_schema(),
  )
  assert_eq(report.summary_schema, provider_harness_run_plan_summary_schema())
  assert_eq(report.status, "passed")
  assert_eq(report.plan_status, "dry-run-plan-ready")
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
test "provider harness run-plan summary file fact policy accepts authorized runner facts" {
  let report = provider_harness_run_plan_summary_file_fact_policy_report_from_json(
    provider_run_plan_summary_json(
      provider="profinet",
      request_handoff="rpc-b4",
      handoff="rpc-b4",
      plan_status="live-run-authorized",
      allow_live=true,
      plan_live_authorized=true,
      plan_may_open=true,
      exact_required=true,
      exact_matched=true,
    ),
    provider_run_plan_summary_file_facts(
      provider="profinet",
      handoff="rpc-b4",
      plan_status="live-run-authorized",
      allow_live=true,
      plan_live_authorized=true,
      plan_may_open=true,
      exact_required=true,
      exact_matched=true,
    ),
  )
  assert_true(report.passes())
  assert_eq(report.plan_status, "live-run-authorized")
  assert_eq(report.stdout_line_mismatch_count, 0)
}

///|
test "provider harness run-plan summary file fact policy rejects stdout hash drift" {
  let report = provider_harness_run_plan_summary_file_fact_policy_report_from_json(
    provider_run_plan_summary_json(),
    provider_run_plan_summary_file_facts(stdout_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "provider harness run-plan summary file fact policy rejects missing stdout line" {
  let report = provider_harness_run_plan_summary_file_fact_policy_report_from_json(
    provider_run_plan_summary_json(),
    provider_run_plan_summary_file_facts(include_all_stdout_lines=false),
  )
  assert_true(!report.passes())
  assert_true(report.stdout_line_mismatch_count > 0)
}

///|
test "provider harness run-plan summary file fact policy rejects stderr fact drift" {
  let report = provider_harness_run_plan_summary_file_fact_policy_report_from_json(
    provider_run_plan_summary_json(),
    provider_run_plan_summary_file_facts(stderr_present=false),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "provider harness run-plan summary file fact policy rejects artifact fact drift" {
  let report = provider_harness_run_plan_summary_file_fact_policy_report_from_json(
    provider_run_plan_summary_json(),
    provider_run_plan_summary_file_facts(
      artifact_sha256="stale-sha",
      artifact_path="_build/stale.txt",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "provider harness run-plan summary stdout policy accepts no-live runner lines" {
  let report = provider_harness_run_plan_summary_stdout_policy_report_from_json(
    provider_run_plan_summary_json(),
    provider_run_plan_script_stdout_lines(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    provider_harness_run_plan_summary_stdout_policy_schema(),
  )
  assert_eq(report.summary_schema, provider_harness_run_plan_summary_schema())
  assert_eq(report.status, "passed")
  assert_eq(report.plan_status, "dry-run-plan-ready")
  assert_eq(report.expected_line_count, 5)
  assert_eq(report.stdout_line_count, 5)
  assert_true(!report.live_execution_authorized)
  assert_eq(report.unexpected_stdout_line_count, 0)
}

///|
test "provider harness run-plan summary stdout policy accepts authorized runner lines" {
  let json = provider_run_plan_summary_json(
    provider="profinet",
    request_handoff="rpc-b4",
    handoff="rpc-b4",
    plan_status="live-run-authorized",
    allow_live=true,
    plan_live_authorized=true,
    plan_may_open=true,
    exact_required=true,
    exact_matched=true,
  )
  let report = provider_harness_run_plan_summary_stdout_policy_report_from_json(
    json,
    provider_run_plan_script_stdout_lines(
      plan_status="live-run-authorized",
      live_authorized=true,
    ),
  )
  assert_true(report.passes())
  assert_eq(report.plan_status, "live-run-authorized")
  assert_true(report.live_execution_authorized)
  assert_eq(report.summary_path_line_mismatch_count, 0)
}

///|
test "provider harness run-plan summary stdout policy rejects status drift" {
  let report = provider_harness_run_plan_summary_stdout_policy_report_from_json(
    provider_run_plan_summary_json(),
    provider_run_plan_script_stdout_lines(status="failed"),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_status_line_count, 1)
}

///|
test "provider harness run-plan summary stdout policy rejects extra stale line" {
  let lines = provider_run_plan_script_stdout_lines()
  lines.push("status=failed")
  let report = provider_harness_run_plan_summary_stdout_policy_report_from_json(
    provider_run_plan_summary_json(),
    lines,
  )
  assert_true(!report.passes())
  assert_eq(report.stdout_line_count, 6)
  assert_eq(report.unexpected_stdout_line_count, 1)
}

///|
test "provider harness run-plan summary stdout policy rejects summary path drift" {
  let report = provider_harness_run_plan_summary_stdout_policy_report_from_json(
    provider_run_plan_summary_json(),
    provider_run_plan_script_stdout_lines(out_dir="_build/stale-provider-run"),
  )
  assert_true(!report.passes())
  assert_eq(report.summary_path_line_mismatch_count, 1)
}

///|
test "provider harness run-plan summary stdout policy rejects live authorization line drift" {
  let json = provider_run_plan_summary_json(
    provider="profinet",
    request_handoff="rpc-b4",
    handoff="rpc-b4",
    plan_status="live-run-authorized",
    allow_live=true,
    plan_live_authorized=true,
    plan_may_open=true,
    exact_required=true,
    exact_matched=true,
  )
  let report = provider_harness_run_plan_summary_stdout_policy_report_from_json(
    json,
    provider_run_plan_script_stdout_lines(plan_status="live-run-authorized"),
  )
  assert_true(!report.passes())
  assert_eq(report.live_authorized_line_mismatch_count, 1)
}

///|
test "provider harness run-plan summary stdout policy rejects dry-run live authorization claim" {
  let report = provider_harness_run_plan_summary_stdout_policy_report_from_json(
    provider_run_plan_summary_json(plan_live_authorized=true),
    provider_run_plan_script_stdout_lines(live_authorized=true),
  )
  assert_true(!report.passes())
  assert_eq(report.live_authorized_line_mismatch_count, 0)
  assert_eq(report.authorization_policy_failure_count, 1)
}

///|
fn provider_run_plan_summary_json(
  provider? : String = "moonecat",
  request_handoff? : String = "scan",
  handoff? : String = "scan",
  target? : String = "windows-npcap",
  plan_status? : String = "dry-run-plan-ready",
  allow_live? : Bool = false,
  plan_live_authorized? : Bool = false,
  plan_may_open? : Bool = false,
  command_may_open? : Bool = false,
  exact_required? : Bool = false,
  exact_matched? : Bool = false,
  summary_live_claim? : Bool = false,
) -> String {
  "{" +
  "\"schema\":\"fieldbus_core.provider-harness-run-plan-summary.v1\"," +
  "\"status\":\"passed\"," +
  "\"script_boundary\":\"execute-and-collect\"," +
  "\"adds_correctness_oracle\":false," +
  "\"live_evidence_claim\":\{run_summary_json_bool(summary_live_claim)}," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/provider-run\"," +
  "\"request\":{" +
  "\"provider\":\"\{provider}\"," +
  "\"handoff_command\":\"\{request_handoff}\"," +
  "\"target\":\"\{target}\"," +
  "\"moon_target\":\"wasm-gc\"," +
  "\"interface_name\":\"\\\\Device\\\\NPF_{TEST}\"," +
  "\"allow_live_execution\":\{run_summary_json_bool(allow_live)}," +
  "\"confirm_interface_name\":\"\\\\Device\\\\NPF_{TEST}\"}," +
  "\"command\":{" +
  "\"name\":\"fieldbus provider harness run plan\"," +
  "\"executable\":\"moon\"," +
  "\"args\":[\"run\",\"fieldbus_core/cmd/main\"]," +
  "\"exit_code\":0," +
  "\"may_open_device_when_run\":\{run_summary_json_bool(command_may_open)}," +
  "\"stdout_path\":\"_build/stdout.txt\"," +
  "\"stdout_bytes\":12," +
  "\"stdout_sha256\":\"sha\"," +
  "\"stderr_path\":\"_build/stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha\"}," +
  "\"plan\":{" +
  "\"schema\":\"fieldbus_core.provider-harness-live-run-plan.v1\"," +
  "\"status\":\"\{plan_status}\"," +
  "\"provider\":\"\{provider}\"," +
  "\"handoff_command\":\"\{handoff}\"," +
  "\"target\":\"\{target}\"," +
  "\"live_execution_requested\":\{run_summary_json_bool(allow_live)}," +
  "\"live_execution_authorized\":\{run_summary_json_bool(plan_live_authorized)}," +
  "\"executes_live_io_now\":false," +
  "\"may_open_device_when_run\":\{run_summary_json_bool(plan_may_open)}," +
  "\"exact_confirmation_required\":\{run_summary_json_bool(exact_required)}," +
  "\"exact_confirmation_matched\":\{run_summary_json_bool(exact_matched)}," +
  "\"protocol_stack_dependency\":\"none\"," +
  "\"provider_harness_boundary_ok\":true," +
  "\"lockwire_dependency_count\":0," +
  "\"live_evidence_claim\":false," +
  "\"manual_evidence_slot\":\"manual-scan-report\"," +
  "\"artifact_dir\":\"_build/provider-run\"," +
  "\"command_count\":2," +
  "\"artifact_slot_count\":1}," +
  "\"artifacts\":[" +
  provider_run_plan_artifact_json("run-plan-stdout") +
  "," +
  provider_run_plan_artifact_json("run-plan-stderr") +
  "]," +
  "\"error\":\"\"" +
  "}"
}

///|
fn provider_run_plan_script_stdout_lines(
  status? : String = "passed",
  plan_status? : String = "dry-run-plan-ready",
  out_dir? : String = "_build/provider-run",
  live_authorized? : Bool = false,
) -> Array[String] {
  [
    "provider_harness_run_plan=PASS",
    "status=\{status}",
    "summary_path=\{out_dir}/provider-harness-run-plan-summary.json",
    "plan_status=\{plan_status}",
    "live_authorized=\{run_summary_powershell_bool(live_authorized)}",
  ]
}

///|
fn provider_run_plan_artifact_json(label : String) -> String {
  "{" +
  "\"label\":\"\{label}\"," +
  "\"path\":\"_build/\{label}.txt\"," +
  "\"present\":true," +
  "\"bytes\":12," +
  "\"sha256\":\"sha\"" +
  "}"
}

///|
fn provider_run_plan_summary_file_facts(
  provider? : String = "moonecat",
  handoff? : String = "scan",
  target? : String = "windows-npcap",
  plan_status? : String = "dry-run-plan-ready",
  allow_live? : Bool = false,
  plan_live_authorized? : Bool = false,
  plan_may_open? : Bool = false,
  exact_required? : Bool = false,
  exact_matched? : Bool = false,
  stdout_sha256? : String = "sha",
  stdout_bytes? : Int = 12,
  stderr_present? : Bool = true,
  include_all_stdout_lines? : Bool = true,
  artifact_sha256? : String = "sha",
  artifact_path? : String = "_build/run-plan-stdout.txt",
) -> ProviderHarnessRunPlanSummaryFileFacts {
  {
    stdout_fact: {
      stream: "stdout",
      path: "_build/stdout.txt",
      present: true,
      bytes: stdout_bytes,
      sha256: stdout_sha256,
      lines: provider_run_plan_stdout_lines(
        provider, handoff, target, plan_status, allow_live, plan_live_authorized,
        plan_may_open, exact_required, exact_matched, include_all_stdout_lines,
      ),
    },
    stderr_fact: {
      stream: "stderr",
      path: "_build/stderr.txt",
      present: stderr_present,
      bytes: 0,
      sha256: "sha",
      lines: [],
    },
    artifact_facts: [
      provider_run_plan_summary_artifact_fact(
        "run-plan-stdout", artifact_path, artifact_sha256,
      ),
      provider_run_plan_summary_artifact_fact(
        "run-plan-stderr", "_build/run-plan-stderr.txt", artifact_sha256,
      ),
    ],
  }
}

///|
fn provider_run_plan_summary_artifact_fact(
  label : String,
  path : String,
  sha256 : String,
) -> ProviderHarnessRunPlanSummaryFileFact {
  { label, path, present: true, bytes: 12, sha256 }
}

///|
fn provider_run_plan_stdout_lines(
  provider : String,
  handoff : String,
  target : String,
  plan_status : String,
  allow_live : Bool,
  plan_live_authorized : Bool,
  plan_may_open : Bool,
  exact_required : Bool,
  exact_matched : Bool,
  include_all_stdout_lines : Bool,
) -> Array[String] {
  let lines = [
    "schema=fieldbus_core.provider-harness-live-run-plan.v1 status=\{plan_status} provider=\{provider} handoff=\{handoff} target=\{target}",
    "entry=fieldbus_core/provider_harness capability=test binding=test",
    "execution live_requested=\{run_summary_json_bool(allow_live)} live_authorized=\{run_summary_json_bool(plan_live_authorized)} executes_live_io_now=false may_open_device_when_run=\{run_summary_json_bool(plan_may_open)} exact_confirmation_required=\{run_summary_json_bool(exact_required)} exact_confirmation_matched=\{run_summary_json_bool(exact_matched)}",
    "boundary protocol_stack_dependency=none provider_harness_boundary_ok=true lockwire_dependency_count=0 live_evidence_claim=false",
    "artifacts manual_evidence_slot=manual-scan-report artifact_dir=_build/provider-run command_count=2 artifact_slot_count=1",
  ]
  if include_all_stdout_lines {
    lines
  } else {
    lines[:4].to_owned()
  }
}

///|
fn run_summary_json_bool(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
fn run_summary_powershell_bool(value : Bool) -> String {
  if value {
    "True"
  } else {
    "False"
  }
}
