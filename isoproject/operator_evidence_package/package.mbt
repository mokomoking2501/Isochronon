///|
/// Project-level operator evidence package policy.
///
/// This package is the engineering handoff surface above the run plan,
/// commissioning report, bottom-layer operator acceptance report, and operator
/// handoff report. It verifies runner-supplied package artifact/stdout facts
/// without reading files, hashing bytes, executing scripts, starting provider
/// commands, opening NICs, or invoking TShark.

///|
pub fn operator_evidence_package_policy_schema() -> String {
  "isoproject.operator-evidence-package.v1"
}

///|
pub fn operator_runner_intake_policy_schema() -> String {
  "isoproject.operator-runner-intake.v1"
}

///|
pub(all) struct OperatorEvidencePackageArtifactFact {
  label : String
  route : String
  schema : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct OperatorEvidencePackageFacts {
  run_plan_artifact : OperatorEvidencePackageArtifactFact
  commissioning_artifact : OperatorEvidencePackageArtifactFact
  operator_handoff_artifact : OperatorEvidencePackageArtifactFact
  stdout_lines : Array[String]
} derive(Eq, Debug)

///|
pub(all) struct OperatorEvidencePackageEvidence {
  run_plan : @plan.RunTestPlan
  commissioning_report : @commissioning.CommissioningReport
  operator_acceptance : @operator.BottomLayerOperatorAcceptancePolicyReport
  operator_handoff_report : @handoff.OperatorHandoffReportPolicyReport
  facts : OperatorEvidencePackageFacts
} derive(Eq, Debug)

///|
pub(all) struct OperatorEvidencePackagePolicyReport {
  schema : String
  project_id : String
  plan_id : String
  package_artifact_count : Int
  run_plan_passed : Bool
  commissioning_passed : Bool
  operator_acceptance_passed : Bool
  operator_handoff_report_passed : Bool
  package_artifact_facts_passed : Bool
  stdout_fact_passed : Bool
  run_plan_failure_count : Int
  commissioning_failure_count : Int
  operator_acceptance_failure_count : Int
  operator_handoff_report_failure_count : Int
  package_artifact_fact_failure_count : Int
  stdout_fact_failure_count : Int
  chain_alignment_failure_count : Int
  execution_boundary_failure_count : Int
  live_evidence_claim_count : Int
  operator_evidence_package_failure_count : Int
  replaces_script_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_external_tooling : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct OperatorRunnerIntakeFacts {
  run_native_summary : OperatorEvidencePackageArtifactFact
  run_linux_summary : OperatorEvidencePackageArtifactFact
  run_stm32_summary : OperatorEvidencePackageArtifactFact
  provider_cli_coverage_artifact : OperatorEvidencePackageArtifactFact
  provider_harness_artifacts : Array[OperatorEvidencePackageArtifactFact]
  runner_stdout_lines : Array[String]
  provider_cli_coverage_stdout_lines : Array[String]
} derive(Eq, Debug)

///|
pub(all) struct OperatorRunnerIntakeEvidence {
  script_surface : @script.ScriptSurfaceTransitionReport
  runner_suite : @script.ThinRunnerSummarySuitePolicyReport
  operator_package : OperatorEvidencePackagePolicyReport
  facts : OperatorRunnerIntakeFacts
} derive(Eq, Debug)

///|
pub(all) struct OperatorRunnerIntakePolicyReport {
  schema : String
  required_runner_count : Int
  runner_artifact_count : Int
  retirement_backlog_count : Int
  final_collapse_complete : Bool
  script_surface_passed : Bool
  runner_suite_passed : Bool
  operator_package_passed : Bool
  runner_evidence_count : Int
  missing_runner_count : Int
  duplicate_runner_count : Int
  unexpected_runner_count : Int
  runner_summary_policy_failure_count : Int
  runner_stdout_policy_failure_count : Int
  runner_file_fact_policy_failure_count : Int
  runner_suite_failure_count : Int
  runner_artifact_facts_passed : Bool
  stdout_fact_passed : Bool
  provider_cli_coverage_artifact_passed : Bool
  provider_cli_coverage_stdout_passed : Bool
  provider_harness_artifact_count : Int
  provider_harness_artifact_passed : Bool
  provider_cli_coverage_failure_count : Int
  provider_harness_failure_count : Int
  operator_package_failure_count : Int
  transition_alignment_failure_count : Int
  execution_boundary_failure_count : Int
  live_evidence_claim_count : Int
  replaces_script_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_external_tooling : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn operator_evidence_package_policy_report(
  evidence : OperatorEvidencePackageEvidence,
) -> OperatorEvidencePackagePolicyReport {
  let run_plan_passed = evidence.run_plan.passes_offline_boundary() &&
    evidence.run_plan.bottom_layer_operator_artifact_count > 0
  let commissioning_passed = evidence.commissioning_report.passes_operator_handoff_acceptance()
  let commissioning_failure_count = count_commissioning_failures(
    evidence.commissioning_report,
  )
  let operator_acceptance_failure_count = count_operator_acceptance_failures(
    evidence.operator_acceptance,
  )
  let operator_handoff_report_failure_count = count_operator_handoff_report_failures(
    evidence.operator_handoff_report,
  )
  let package_artifact_fact_failure_count = count_package_artifact_fact_failures(
    evidence.facts,
  )
  let stdout_fact_failure_count = bool_count(
    !package_stdout_fact_passes(evidence),
  )
  let chain_alignment_failure_count = chain_alignment_failures(evidence)
  let execution_boundary_failure_count = execution_boundary_failures(evidence)
  let live_evidence_claim_count = live_evidence_claims(evidence)
  let semantic_failure_count = count_operator_evidence_package_semantic_failures(
    evidence,
  )
  {
    schema: operator_evidence_package_policy_schema(),
    project_id: evidence.run_plan.project_id,
    plan_id: evidence.run_plan.plan_id,
    package_artifact_count: 3,
    run_plan_passed,
    commissioning_passed,
    operator_acceptance_passed: evidence.operator_acceptance.passes(),
    operator_handoff_report_passed: evidence.operator_handoff_report.passes(),
    package_artifact_facts_passed: package_artifact_facts_pass(evidence.facts),
    stdout_fact_passed: package_stdout_fact_passes(evidence),
    run_plan_failure_count: bool_count(!run_plan_passed),
    commissioning_failure_count,
    operator_acceptance_failure_count,
    operator_handoff_report_failure_count,
    package_artifact_fact_failure_count,
    stdout_fact_failure_count,
    chain_alignment_failure_count,
    execution_boundary_failure_count,
    live_evidence_claim_count,
    operator_evidence_package_failure_count: semantic_failure_count +
    stdout_fact_failure_count,
    replaces_script_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_external_tooling: false,
    live_io_evidence: false,
  }
}

///|
pub fn operator_runner_intake_policy_report(
  evidence : OperatorRunnerIntakeEvidence,
) -> OperatorRunnerIntakePolicyReport {
  {
    schema: operator_runner_intake_policy_schema(),
    required_runner_count: evidence.runner_suite.required_runner_count,
    runner_artifact_count: 3,
    retirement_backlog_count: evidence.script_surface.retirement_backlog_count,
    final_collapse_complete: evidence.script_surface.final_collapse_complete,
    script_surface_passed: evidence.script_surface.passes(),
    runner_suite_passed: evidence.runner_suite.passes(),
    operator_package_passed: evidence.operator_package.passes(),
    runner_evidence_count: evidence.runner_suite.evidence_count,
    missing_runner_count: evidence.runner_suite.missing_runner_count,
    duplicate_runner_count: evidence.runner_suite.duplicate_runner_count,
    unexpected_runner_count: evidence.runner_suite.unexpected_runner_count,
    runner_summary_policy_failure_count: evidence.runner_suite.summary_policy_failure_count,
    runner_stdout_policy_failure_count: evidence.runner_suite.stdout_policy_failure_count,
    runner_file_fact_policy_failure_count: evidence.runner_suite.file_fact_policy_failure_count,
    runner_suite_failure_count: count_runner_suite_failures(
      evidence.runner_suite,
    ),
    runner_artifact_facts_passed: runner_intake_artifact_facts_pass(
      evidence.facts,
    ),
    stdout_fact_passed: runner_intake_stdout_fact_passes(evidence),
    provider_cli_coverage_artifact_passed: provider_cli_coverage_artifact_fact_passes(
      evidence.facts,
    ),
    provider_cli_coverage_stdout_passed: provider_cli_coverage_stdout_fact_passes(
      evidence.facts,
    ),
    provider_harness_artifact_count: evidence.facts.provider_harness_artifacts.length(),
    provider_harness_artifact_passed: provider_harness_artifact_facts_pass(
      evidence.facts,
    ),
    provider_cli_coverage_failure_count: provider_cli_coverage_failure_count(
      evidence.facts,
    ),
    provider_harness_failure_count: provider_harness_failure_count(
      evidence.facts,
    ),
    operator_package_failure_count: count_operator_package_failures(
      evidence.operator_package,
    ),
    transition_alignment_failure_count: runner_intake_transition_alignment_failures(
      evidence,
    ),
    execution_boundary_failure_count: runner_intake_execution_boundary_failures(
      evidence,
    ),
    live_evidence_claim_count: runner_intake_live_evidence_claims(evidence),
    replaces_script_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_external_tooling: false,
    live_io_evidence: false,
  }
}

///|
pub fn operator_evidence_package_required_stdout_lines(
  evidence : OperatorEvidencePackageEvidence,
) -> Array[String] {
  [
    "operator_evidence_package=PASS",
    "project_id=\{evidence.run_plan.project_id}",
    "plan_id=\{evidence.run_plan.plan_id}",
    "package_artifact_count=3",
    "run_plan_passed=\{bool_text(run_plan_passes(evidence.run_plan))}",
    "run_plan_failure_count=\{bool_count(!run_plan_passes(evidence.run_plan))}",
    "commissioning_passed=\{bool_text(evidence.commissioning_report.passes_operator_handoff_acceptance())}",
    "commissioning_failure_count=\{count_commissioning_failures(evidence.commissioning_report)}",
    "operator_acceptance_passed=\{bool_text(evidence.operator_acceptance.passes())}",
    "operator_acceptance_failure_count=\{count_operator_acceptance_failures(evidence.operator_acceptance)}",
    "operator_handoff_report_passed=\{bool_text(evidence.operator_handoff_report.passes())}",
    "operator_handoff_report_failure_count=\{count_operator_handoff_report_failures(evidence.operator_handoff_report)}",
    "operator_evidence_package_failure_count=\{count_operator_evidence_package_semantic_failures(evidence)}",
    "live_io_evidence=false",
  ]
}

///|
pub fn operator_runner_intake_required_stdout_lines(
  evidence : OperatorRunnerIntakeEvidence,
) -> Array[String] {
  [
    "operator_runner_intake=PASS",
    "required_runner_count=\{evidence.runner_suite.required_runner_count}",
    "runner_artifact_count=3",
    "provider_harness_artifact_count=4",
    "retirement_backlog_count=\{evidence.script_surface.retirement_backlog_count}",
    "final_collapse_complete=\{bool_text(evidence.script_surface.final_collapse_complete)}",
    "script_surface_passed=\{bool_text(evidence.script_surface.passes())}",
    "runner_suite_passed=\{bool_text(evidence.runner_suite.passes())}",
    "runner_suite_failure_count=\{count_runner_suite_failures(evidence.runner_suite)}",
    "operator_package_passed=\{bool_text(evidence.operator_package.passes())}",
    "provider_cli_coverage_failure_count=\{provider_cli_coverage_failure_count(evidence.facts)}",
    "provider_harness_failure_count=\{provider_harness_failure_count(evidence.facts)}",
    "operator_package_failure_count=\{count_operator_package_failures(evidence.operator_package)}",
    "live_io_evidence=false",
  ]
}

///|
pub fn OperatorEvidencePackagePolicyReport::passes(
  self : OperatorEvidencePackagePolicyReport,
) -> Bool {
  self.schema == operator_evidence_package_policy_schema() &&
  self.project_id != "" &&
  self.plan_id != "" &&
  self.package_artifact_count == 3 &&
  self.run_plan_passed &&
  self.commissioning_passed &&
  self.operator_acceptance_passed &&
  self.operator_handoff_report_passed &&
  self.package_artifact_facts_passed &&
  self.stdout_fact_passed &&
  self.run_plan_failure_count == 0 &&
  self.commissioning_failure_count == 0 &&
  self.operator_acceptance_failure_count == 0 &&
  self.operator_handoff_report_failure_count == 0 &&
  self.package_artifact_fact_failure_count == 0 &&
  self.stdout_fact_failure_count == 0 &&
  self.chain_alignment_failure_count == 0 &&
  self.execution_boundary_failure_count == 0 &&
  self.live_evidence_claim_count == 0 &&
  self.operator_evidence_package_failure_count == 0 &&
  !self.replaces_script_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_external_tooling &&
  !self.live_io_evidence
}

///|
pub fn OperatorRunnerIntakePolicyReport::passes(
  self : OperatorRunnerIntakePolicyReport,
) -> Bool {
  self.schema == operator_runner_intake_policy_schema() &&
  self.required_runner_count == 3 &&
  self.runner_artifact_count == 3 &&
  self.script_surface_passed &&
  self.runner_suite_passed &&
  self.operator_package_passed &&
  self.runner_evidence_count == self.required_runner_count &&
  self.missing_runner_count == 0 &&
  self.duplicate_runner_count == 0 &&
  self.unexpected_runner_count == 0 &&
  self.runner_summary_policy_failure_count == 0 &&
  self.runner_stdout_policy_failure_count == 0 &&
  self.runner_file_fact_policy_failure_count == 0 &&
  self.runner_suite_failure_count == 0 &&
  self.runner_artifact_facts_passed &&
  self.stdout_fact_passed &&
  self.provider_cli_coverage_artifact_passed &&
  self.provider_cli_coverage_stdout_passed &&
  self.provider_harness_artifact_count == 4 &&
  self.provider_harness_artifact_passed &&
  self.provider_cli_coverage_failure_count == 0 &&
  self.provider_harness_failure_count == 0 &&
  self.operator_package_failure_count == 0 &&
  self.transition_alignment_failure_count == 0 &&
  self.execution_boundary_failure_count == 0 &&
  self.live_evidence_claim_count == 0 &&
  !self.replaces_script_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_external_tooling &&
  !self.live_io_evidence
}

///|
fn package_artifact_facts_pass(facts : OperatorEvidencePackageFacts) -> Bool {
  artifact_fact_passes(
    facts.run_plan_artifact,
    label="run test plan",
    route="plan.run-test",
    schema="isoproject.run-test-plan.v1",
  ) &&
  artifact_fact_passes(
    facts.commissioning_artifact,
    label="commissioning report",
    route="report.commissioning",
    schema="isoproject.commissioning-report.v1",
  ) &&
  artifact_fact_passes(
    facts.operator_handoff_artifact,
    label="operator handoff report",
    route="report.operator-handoff",
    schema=@handoff.operator_handoff_report_policy_schema(),
  )
}

///|
fn runner_intake_artifact_facts_pass(facts : OperatorRunnerIntakeFacts) -> Bool {
  artifact_fact_passes(
    facts.run_native_summary,
    label="run-native summary",
    route="runner.run-native",
    schema=@script.thin_runner_summary_policy_schema(),
  ) &&
  artifact_fact_passes(
    facts.run_linux_summary,
    label="run-linux summary",
    route="runner.run-linux",
    schema=@script.thin_runner_summary_policy_schema(),
  ) &&
  artifact_fact_passes(
    facts.run_stm32_summary,
    label="run-stm32 summary",
    route="runner.run-stm32",
    schema=@script.thin_runner_summary_policy_schema(),
  )
}

///|
fn count_package_artifact_fact_failures(
  facts : OperatorEvidencePackageFacts,
) -> Int {
  bool_count(
    !artifact_fact_passes(
      facts.run_plan_artifact,
      label="run test plan",
      route="plan.run-test",
      schema="isoproject.run-test-plan.v1",
    ),
  ) +
  bool_count(
    !artifact_fact_passes(
      facts.commissioning_artifact,
      label="commissioning report",
      route="report.commissioning",
      schema="isoproject.commissioning-report.v1",
    ),
  ) +
  bool_count(
    !artifact_fact_passes(
      facts.operator_handoff_artifact,
      label="operator handoff report",
      route="report.operator-handoff",
      schema=@handoff.operator_handoff_report_policy_schema(),
    ),
  )
}

///|
fn count_commissioning_failures(
  report : @commissioning.CommissioningReport,
) -> Int {
  if report.passes_operator_handoff_acceptance() {
    0
  } else {
    let count = bool_count(!report.passes_offline_acceptance()) +
      bool_count(!report.bottom_layer_operator_acceptance_present) +
      bool_count(!report.bottom_layer_operator_acceptance_passed) +
      report.bottom_layer_operator_acceptance_failure_count
    if count > 0 {
      count
    } else {
      1
    }
  }
}

///|
fn count_operator_acceptance_failures(
  report : @operator.BottomLayerOperatorAcceptancePolicyReport,
) -> Int {
  if report.passes() {
    0
  } else {
    let count = report.failed_gate_count +
      report.bottom_layer_acceptance_failure_count +
      report.bottom_layer_script_migration_failure_count +
      report.bottom_layer_runner_failure_count +
      report.bottom_layer_live_chain_failure_count +
      report.bottom_layer_chain_command_flow_failure_count +
      report.bottom_layer_chain_artifact_intake_failure_count +
      report.bottom_layer_chain_provider_composition_failure_count +
      report.bottom_layer_chain_pcap_tshark_failure_count +
      report.provider_operator_package_failure_count +
      report.provider_catalog_failure_count +
      report.provider_handoff_failure_count +
      report.provider_cli_coverage_failure_count +
      report.execution_boundary_failure_count +
      report.live_evidence_claim_count
    if count > 0 {
      count
    } else {
      1
    }
  }
}

///|
fn count_operator_handoff_report_failures(
  report : @handoff.OperatorHandoffReportPolicyReport,
) -> Int {
  if report.passes() {
    0
  } else {
    let count = bool_count(report.plan_operator_artifact_count < 1) +
      bool_count(report.commissioning_operator_slot_count != 1) +
      bool_count(!report.operator_acceptance_passed) +
      bool_count(!report.commissioning_operator_acceptance_passed) +
      report.operator_acceptance_failure_count +
      report.bottom_layer_script_migration_failure_count +
      report.bottom_layer_runner_failure_count +
      report.bottom_layer_live_chain_failure_count +
      report.bottom_layer_chain_command_flow_failure_count +
      report.bottom_layer_chain_artifact_intake_failure_count +
      report.bottom_layer_chain_provider_composition_failure_count +
      report.bottom_layer_chain_pcap_tshark_failure_count +
      report.provider_operator_package_failure_count +
      report.provider_catalog_failure_count +
      report.provider_handoff_failure_count +
      report.provider_cli_coverage_failure_count +
      bool_count(!report.plan_artifact_declared) +
      bool_count(!report.artifact_fact_passed) +
      bool_count(!report.stdout_fact_passed) +
      report.execution_boundary_failure_count +
      report.live_evidence_claim_count
    if count > 0 {
      count
    } else {
      1
    }
  }
}

///|
fn count_operator_evidence_package_semantic_failures(
  evidence : OperatorEvidencePackageEvidence,
) -> Int {
  bool_count(!run_plan_passes(evidence.run_plan)) +
  count_commissioning_failures(evidence.commissioning_report) +
  count_operator_acceptance_failures(evidence.operator_acceptance) +
  count_operator_handoff_report_failures(evidence.operator_handoff_report) +
  count_package_artifact_fact_failures(evidence.facts) +
  chain_alignment_failures(evidence) +
  execution_boundary_failures(evidence) +
  live_evidence_claims(evidence)
}

///|
fn count_operator_package_failures(
  report : OperatorEvidencePackagePolicyReport,
) -> Int {
  if report.operator_evidence_package_failure_count > 0 {
    report.operator_evidence_package_failure_count
  } else {
    bool_count(!report.passes())
  }
}

///|
fn run_plan_passes(plan : @plan.RunTestPlan) -> Bool {
  plan.passes_offline_boundary() &&
  plan.bottom_layer_operator_artifact_count > 0
}

///|
fn count_runner_suite_failures(
  report : @script.ThinRunnerSummarySuitePolicyReport,
) -> Int {
  report.missing_runner_count +
  report.duplicate_runner_count +
  report.unexpected_runner_count +
  report.summary_policy_failure_count +
  report.stdout_policy_failure_count +
  report.file_fact_policy_failure_count +
  bool_count(report.replaces_shell_execution) +
  bool_count(report.replaces_stdout_file_reading) +
  bool_count(report.replaces_file_reading) +
  bool_count(report.replaces_file_sha256) +
  bool_count(report.live_io_evidence)
}

///|
fn provider_cli_coverage_artifact_fact_passes(
  facts : OperatorRunnerIntakeFacts,
) -> Bool {
  artifact_fact_passes(
    facts.provider_cli_coverage_artifact,
    label="provider CLI coverage report",
    route="fieldbus.provider-cli-coverage",
    schema=provider_cli_coverage_schema(),
  )
}

///|
fn provider_harness_artifact_facts_pass(
  facts : OperatorRunnerIntakeFacts,
) -> Bool {
  provider_harness_failure_count(facts) == 0
}

///|
fn provider_harness_failure_count(facts : OperatorRunnerIntakeFacts) -> Int {
  bool_count(facts.provider_harness_artifacts.length() != 4) +
  provider_harness_artifact_fact_failure(
    facts.provider_harness_artifacts,
    "run-plan",
    "moonecat",
  ) +
  provider_harness_artifact_fact_failure(
    facts.provider_harness_artifacts,
    "exec",
    "moonecat",
  ) +
  provider_harness_artifact_fact_failure(
    facts.provider_harness_artifacts,
    "run-plan",
    "profinet",
  ) +
  provider_harness_artifact_fact_failure(
    facts.provider_harness_artifacts,
    "exec",
    "profinet",
  )
}

///|
fn provider_harness_artifact_fact_failure(
  artifacts : ArrayView[OperatorEvidencePackageArtifactFact],
  mode : String,
  provider : String,
) -> Int {
  if count_provider_harness_artifact_fact(artifacts, mode, provider) == 1 {
    0
  } else {
    1
  }
}

///|
fn count_provider_harness_artifact_fact(
  artifacts : ArrayView[OperatorEvidencePackageArtifactFact],
  mode : String,
  provider : String,
) -> Int {
  let mut count = 0
  for artifact in artifacts {
    if artifact_fact_passes(
        artifact,
        label="provider harness \{mode} \{provider} scan summary",
        route="fieldbus.provider-harness.\{mode}.\{provider}.scan",
        schema=provider_harness_summary_schema(mode),
      ) {
      count += 1
    }
  }
  count
}

///|
fn artifact_fact_passes(
  fact : OperatorEvidencePackageArtifactFact,
  label~ : String,
  route~ : String,
  schema~ : String,
) -> Bool {
  fact.label == label &&
  fact.route == route &&
  fact.schema == schema &&
  fact.present &&
  fact.bytes > 0 &&
  fact.sha256 != ""
}

///|
fn runner_intake_stdout_fact_passes(
  evidence : OperatorRunnerIntakeEvidence,
) -> Bool {
  stdout_lines_match_required_set(
    evidence.facts.runner_stdout_lines,
    operator_runner_intake_required_stdout_lines(evidence),
  )
}

///|
fn provider_cli_coverage_stdout_fact_passes(
  facts : OperatorRunnerIntakeFacts,
) -> Bool {
  stdout_lines_match_required_set(
    facts.provider_cli_coverage_stdout_lines,
    provider_cli_coverage_required_stdout_lines(),
  )
}

///|
fn provider_cli_coverage_failure_count(
  facts : OperatorRunnerIntakeFacts,
) -> Int {
  bool_count(!provider_cli_coverage_artifact_fact_passes(facts)) +
  bool_count(!provider_cli_coverage_stdout_fact_passes(facts))
}

///|
fn provider_cli_coverage_required_stdout_lines() -> Array[String] {
  [
    "provider_cli_coverage=PASS",
    "provider_cli_coverage_schema=\{provider_cli_coverage_schema()}",
    "provider_cli_coverage_case_count=84",
    "provider_cli_coverage_expected_case_count=84",
    "provider_cli_coverage_provider_count=2",
    "provider_cli_coverage_target_count=2",
    "provider_cli_coverage_handoff_count=42",
    "provider_cli_coverage_ready_count=68",
    "provider_cli_coverage_blocked_root_facade_count=16",
    "provider_cli_coverage_executes_live_io_now=0",
    "provider_cli_coverage_live_io_evidence=false",
  ]
}

///|
fn package_stdout_fact_passes(
  evidence : OperatorEvidencePackageEvidence,
) -> Bool {
  stdout_lines_match_required_set(
    evidence.facts.stdout_lines,
    operator_evidence_package_required_stdout_lines(evidence),
  )
}

///|
fn runner_intake_transition_alignment_failures(
  evidence : OperatorRunnerIntakeEvidence,
) -> Int {
  bool_count(
    evidence.script_surface.final_target_runner_count !=
    evidence.runner_suite.required_runner_count,
  ) +
  bool_count(
    evidence.script_surface.retained_top_level_runner_count !=
    evidence.runner_suite.required_runner_count,
  ) +
  bool_count(evidence.script_surface.missing_top_level_runner_count != 0) +
  bool_count(
    evidence.runner_suite.evidence_count !=
    evidence.runner_suite.required_runner_count,
  ) +
  bool_count(evidence.script_surface.final_target_runner_count != 3)
}

///|
fn chain_alignment_failures(evidence : OperatorEvidencePackageEvidence) -> Int {
  bool_count(
    evidence.run_plan.project_id != evidence.commissioning_report.project_id,
  ) +
  bool_count(
    evidence.run_plan.project_id != evidence.operator_handoff_report.project_id,
  ) +
  bool_count(evidence.run_plan.plan_id != evidence.commissioning_report.plan_id) +
  bool_count(
    evidence.run_plan.plan_id != evidence.operator_handoff_report.plan_id,
  ) +
  bool_count(
    evidence.run_plan.bottom_layer_operator_artifact_count !=
    evidence.operator_handoff_report.plan_operator_artifact_count,
  ) +
  bool_count(
    evidence.commissioning_report.bottom_layer_operator_acceptance_passed !=
    evidence.operator_handoff_report.commissioning_operator_acceptance_passed,
  ) +
  bool_count(
    evidence.operator_acceptance.passes() !=
    evidence.operator_handoff_report.operator_acceptance_passed,
  )
}

///|
fn runner_intake_execution_boundary_failures(
  evidence : OperatorRunnerIntakeEvidence,
) -> Int {
  bool_count(evidence.script_surface.replaces_script_execution) +
  bool_count(evidence.script_surface.replaces_file_reading) +
  bool_count(evidence.script_surface.replaces_file_sha256) +
  bool_count(evidence.script_surface.replaces_external_tooling) +
  bool_count(evidence.runner_suite.replaces_shell_execution) +
  bool_count(evidence.runner_suite.replaces_stdout_file_reading) +
  bool_count(evidence.runner_suite.replaces_file_reading) +
  bool_count(evidence.runner_suite.replaces_file_sha256) +
  bool_count(evidence.operator_package.replaces_script_execution) +
  bool_count(evidence.operator_package.replaces_file_reading) +
  bool_count(evidence.operator_package.replaces_file_sha256) +
  bool_count(evidence.operator_package.replaces_external_tooling) +
  evidence.operator_package.execution_boundary_failure_count
}

///|
fn execution_boundary_failures(
  evidence : OperatorEvidencePackageEvidence,
) -> Int {
  bool_count(!evidence.run_plan.passes_offline_boundary()) +
  bool_count(!evidence.commissioning_report.no_live_io) +
  bool_count(evidence.commissioning_report.live_execution_attempted) +
  bool_count(evidence.operator_acceptance.replaces_script_execution) +
  bool_count(evidence.operator_acceptance.replaces_file_reading) +
  bool_count(evidence.operator_acceptance.replaces_file_sha256) +
  bool_count(evidence.operator_acceptance.replaces_external_tooling) +
  bool_count(evidence.operator_acceptance.replaces_cross_file_digest) +
  bool_count(evidence.operator_acceptance.replaces_stdout_pass_tokens) +
  bool_count(evidence.operator_acceptance.replaces_tshark_oracle) +
  bool_count(evidence.operator_handoff_report.replaces_script_execution) +
  bool_count(evidence.operator_handoff_report.replaces_file_reading) +
  bool_count(evidence.operator_handoff_report.replaces_file_sha256) +
  bool_count(evidence.operator_handoff_report.replaces_external_tooling)
}

///|
fn runner_intake_live_evidence_claims(
  evidence : OperatorRunnerIntakeEvidence,
) -> Int {
  bool_count(evidence.script_surface.live_io_evidence) +
  evidence.script_surface.live_evidence_claim_count +
  bool_count(evidence.runner_suite.live_io_evidence) +
  bool_count(evidence.operator_package.live_io_evidence) +
  evidence.operator_package.live_evidence_claim_count
}

///|
fn live_evidence_claims(evidence : OperatorEvidencePackageEvidence) -> Int {
  bool_count(evidence.commissioning_report.live_execution_attempted) +
  bool_count(evidence.commissioning_report.pcap_tshark_evidence) +
  bool_count(evidence.commissioning_report.device_interop_evidence) +
  bool_count(evidence.commissioning_report.certification_evidence) +
  bool_count(evidence.operator_acceptance.live_io_evidence) +
  bool_count(evidence.operator_handoff_report.live_io_evidence)
}

///|
fn stdout_lines_match_required_set(
  lines : ArrayView[String],
  required : ArrayView[String],
) -> Bool {
  if lines.length() != required.length() {
    return false
  }
  required.all(fn(line) { contains_line(lines, line) })
}

///|
fn contains_line(lines : ArrayView[String], line : String) -> Bool {
  lines.any(fn(item) { item == line })
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
fn provider_cli_coverage_schema() -> String {
  "fieldbus_core.provider-live-cli-coverage.v1"
}

///|
fn provider_harness_summary_schema(mode : String) -> String {
  match mode {
    "run-plan" => "fieldbus_core.provider-harness-run-plan-summary.v1"
    "exec" => "fieldbus_core.provider-harness-exec-summary.v1"
    _ => ""
  }
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}
