///|
/// Provider harness runner suite policy.
///
/// This composes the run-plan runner and harness-exec runner evidence into a
/// single provider handoff chain. It still consumes only summary JSON text and
/// runner-supplied facts; file reads, SHA256 calculation, shell execution, and
/// provider command execution remain outside this framework policy.

///|
pub fn provider_harness_runner_suite_schema() -> String {
  "fieldbus_core.provider-harness-runner-suite.v1"
}

///|
pub(all) struct ProviderHarnessRunnerSuiteEvidence {
  run_plan_summary_text : String
  run_plan_file_facts : ProviderHarnessRunPlanSummaryFileFacts
  run_plan_stdout_lines : Array[String]
  exec_summary_text : String
  exec_file_facts : ProviderHarnessExecSummaryFileFacts
  exec_stdout_lines : Array[String]
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessRunnerSuitePolicyReport {
  schema : String
  provider : String
  handoff_command : String
  target : String
  exec_provider : String
  exec_handoff_command : String
  exec_target : String
  run_plan_status : String
  exec_handoff_status : String
  live_execution_authorized : Bool
  exec_live_execution_authorized : Bool
  run_plan_summary_passed : Bool
  run_plan_file_fact_passed : Bool
  run_plan_stdout_passed : Bool
  exec_summary_passed : Bool
  exec_file_fact_passed : Bool
  exec_stdout_passed : Bool
  provider_chain_mismatch_count : Int
  status_chain_failure_count : Int
  execution_boundary_failure_count : Int
  live_evidence_claim : Bool
  replaces_shell_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn provider_harness_runner_suite_policy_report(
  evidence : ProviderHarnessRunnerSuiteEvidence,
) -> ProviderHarnessRunnerSuitePolicyReport {
  let run_summary = provider_harness_run_plan_summary_policy_report_from_json(
    evidence.run_plan_summary_text,
  )
  let run_file = provider_harness_run_plan_summary_file_fact_policy_report_from_json(
    evidence.run_plan_summary_text,
    evidence.run_plan_file_facts,
  )
  let run_stdout = provider_harness_run_plan_summary_stdout_policy_report_from_json(
    evidence.run_plan_summary_text,
    evidence.run_plan_stdout_lines,
  )
  let exec_summary = provider_harness_exec_summary_policy_report_from_json(
    evidence.exec_summary_text,
  )
  let exec_file = provider_harness_exec_summary_file_fact_policy_report_from_json(
    evidence.exec_summary_text,
    evidence.exec_file_facts,
  )
  let exec_stdout = provider_harness_exec_summary_stdout_policy_report_from_json(
    evidence.exec_summary_text,
    evidence.exec_stdout_lines,
  )
  {
    schema: provider_harness_runner_suite_schema(),
    provider: run_summary.provider,
    handoff_command: run_summary.handoff_command,
    target: run_summary.target,
    exec_provider: exec_summary.provider,
    exec_handoff_command: exec_summary.handoff_command,
    exec_target: exec_summary.target,
    run_plan_status: run_summary.plan_status,
    exec_handoff_status: exec_summary.handoff_status,
    live_execution_authorized: run_summary.live_execution_authorized,
    exec_live_execution_authorized: exec_summary.live_execution_authorized,
    run_plan_summary_passed: run_summary.passes(),
    run_plan_file_fact_passed: run_file.passes(),
    run_plan_stdout_passed: run_stdout.passes(),
    exec_summary_passed: exec_summary.passes(),
    exec_file_fact_passed: exec_file.passes(),
    exec_stdout_passed: exec_stdout.passes(),
    provider_chain_mismatch_count: provider_runner_suite_chain_mismatches(
      run_summary, exec_summary,
    ),
    status_chain_failure_count: provider_runner_suite_status_failures(
      run_summary, exec_summary,
    ),
    execution_boundary_failure_count: provider_runner_suite_execution_boundary_failures(
      run_summary, exec_summary,
    ),
    live_evidence_claim: provider_runner_suite_live_evidence_claim(
      run_summary, exec_summary,
    ),
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn ProviderHarnessRunnerSuitePolicyReport::passes(
  self : ProviderHarnessRunnerSuitePolicyReport,
) -> Bool {
  self.schema == provider_harness_runner_suite_schema() &&
  self.run_plan_summary_passed &&
  self.run_plan_file_fact_passed &&
  self.run_plan_stdout_passed &&
  self.exec_summary_passed &&
  self.exec_file_fact_passed &&
  self.exec_stdout_passed &&
  self.provider_chain_mismatch_count == 0 &&
  self.status_chain_failure_count == 0 &&
  self.execution_boundary_failure_count == 0 &&
  !self.live_evidence_claim &&
  !self.replaces_shell_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
fn provider_runner_suite_chain_mismatches(
  run_summary : ProviderHarnessRunPlanSummaryPolicyReport,
  exec_summary : ProviderHarnessExecSummaryPolicyReport,
) -> Int {
  provider_runner_suite_bool_count(
    run_summary.provider == "" || run_summary.provider != exec_summary.provider,
  ) +
  provider_runner_suite_bool_count(
    run_summary.handoff_command == "" ||
    run_summary.handoff_command != exec_summary.handoff_command,
  ) +
  provider_runner_suite_bool_count(
    run_summary.target == "" || run_summary.target != exec_summary.target,
  ) +
  provider_runner_suite_bool_count(
    run_summary.live_execution_authorized !=
    exec_summary.live_execution_authorized,
  )
}

///|
fn provider_runner_suite_status_failures(
  run_summary : ProviderHarnessRunPlanSummaryPolicyReport,
  exec_summary : ProviderHarnessExecSummaryPolicyReport,
) -> Int {
  if run_summary.plan_status == "dry-run-plan-ready" {
    provider_runner_suite_bool_count(
      exec_summary.handoff_status != "dry-run-command-ready",
    )
  } else if run_summary.plan_status == "live-run-authorized" {
    provider_runner_suite_bool_count(
      exec_summary.handoff_status != "live-command-ready",
    )
  } else {
    1
  }
}

///|
fn provider_runner_suite_execution_boundary_failures(
  run_summary : ProviderHarnessRunPlanSummaryPolicyReport,
  exec_summary : ProviderHarnessExecSummaryPolicyReport,
) -> Int {
  provider_runner_suite_bool_count(run_summary.executes_live_io_now) +
  provider_runner_suite_bool_count(exec_summary.executes_live_io_now) +
  provider_runner_suite_bool_count(
    exec_summary.provider_command_execution_requested,
  ) +
  provider_runner_suite_bool_count(exec_summary.provider_command_executed)
}

///|
fn provider_runner_suite_live_evidence_claim(
  run_summary : ProviderHarnessRunPlanSummaryPolicyReport,
  exec_summary : ProviderHarnessExecSummaryPolicyReport,
) -> Bool {
  run_summary.summary_live_evidence_claim ||
  run_summary.plan_live_evidence_claim ||
  exec_summary.summary_live_evidence_claim ||
  exec_summary.handoff_live_evidence_claim
}

///|
fn provider_runner_suite_bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}
