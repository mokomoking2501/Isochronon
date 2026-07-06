///|
test "operator evidence package accepts aligned project handoff chain" {
  let evidence = passing_operator_evidence_package_evidence()
  assert_true(
    evidence.facts.stdout_lines ==
    operator_evidence_package_required_stdout_lines(evidence),
  )
  let report = operator_evidence_package_policy_report(evidence)
  assert_true(report.passes())
  assert_eq(report.schema, operator_evidence_package_policy_schema())
  assert_eq(report.project_id, "iso.demo.axis.plan")
  assert_eq(report.plan_id, "iso.demo.axis.plan.run-test-plan")
  assert_eq(report.package_artifact_count, 3)
  assert_true(report.run_plan_passed)
  assert_true(report.commissioning_passed)
  assert_true(report.operator_acceptance_passed)
  assert_true(report.operator_handoff_report_passed)
  assert_true(report.package_artifact_facts_passed)
  assert_true(report.stdout_fact_passed)
  assert_eq(report.run_plan_failure_count, 0)
  assert_eq(report.commissioning_failure_count, 0)
  assert_eq(report.operator_acceptance_failure_count, 0)
  assert_eq(report.operator_handoff_report_failure_count, 0)
  assert_eq(report.package_artifact_fact_failure_count, 0)
  assert_eq(report.stdout_fact_failure_count, 0)
  assert_eq(report.chain_alignment_failure_count, 0)
  assert_eq(report.execution_boundary_failure_count, 0)
  assert_eq(report.live_evidence_claim_count, 0)
  assert_eq(report.operator_evidence_package_failure_count, 0)
}

///|
test "operator evidence package rejects run plan boundary drift" {
  let evidence = passing_operator_evidence_package_evidence()
  let report = operator_evidence_package_policy_report({
    ..evidence,
    run_plan: { ..evidence.run_plan, no_live_io: false },
  })
  assert_false(report.passes())
  assert_false(report.run_plan_passed)
  assert_eq(report.execution_boundary_failure_count, 1)
}

///|
test "operator evidence package rejects commissioning gate drift" {
  let evidence = passing_operator_evidence_package_evidence()
  let report = operator_evidence_package_policy_report({
    ..evidence,
    commissioning_report: @commissioning.iso_project_commissioning_report(
      evidence.run_plan,
    ),
  })
  assert_false(report.passes())
  assert_false(report.commissioning_passed)
  assert_eq(report.chain_alignment_failure_count, 1)
}

///|
test "operator evidence package rejects operator acceptance drift" {
  let evidence = passing_operator_evidence_package_evidence()
  let report = operator_evidence_package_policy_report({
    ..evidence,
    operator_acceptance: {
      ..evidence.operator_acceptance,
      failed_gate_count: 1,
    },
  })
  assert_false(report.passes())
  assert_false(report.operator_acceptance_passed)
  assert_eq(report.chain_alignment_failure_count, 1)
  assert_eq(report.operator_acceptance_failure_count, 1)
  assert_true(report.operator_evidence_package_failure_count > 0)
}

///|
test "operator evidence package preserves detailed operator acceptance failures" {
  let evidence = passing_operator_evidence_package_evidence()
  let report = operator_evidence_package_policy_report({
    ..evidence,
    operator_acceptance: {
      ..evidence.operator_acceptance,
      passed_gate_count: 1,
      failed_gate_count: 1,
      provider_operator_package_failure_count: 5,
    },
  })
  assert_false(report.passes())
  assert_false(report.operator_acceptance_passed)
  assert_eq(report.operator_acceptance_failure_count, 6)
  assert_true(report.operator_evidence_package_failure_count >= 6)
}

///|
test "operator evidence package preserves bottom-layer chain detail failures" {
  let evidence = passing_operator_evidence_package_evidence()
  let report = operator_evidence_package_policy_report({
    ..evidence,
    operator_acceptance: {
      ..evidence.operator_acceptance,
      failed_gate_count: 1,
      bottom_layer_acceptance_failure_count: 1,
      bottom_layer_chain_command_flow_failure_count: 1,
      bottom_layer_chain_artifact_intake_failure_count: 1,
      bottom_layer_chain_provider_composition_failure_count: 1,
      bottom_layer_chain_pcap_tshark_failure_count: 1,
    },
  })
  assert_false(report.passes())
  assert_false(report.operator_acceptance_passed)
  assert_eq(report.operator_acceptance_failure_count, 6)
  assert_true(report.operator_evidence_package_failure_count >= 6)
}

///|
test "operator evidence package rejects handoff report drift" {
  let evidence = passing_operator_evidence_package_evidence()
  let report = operator_evidence_package_policy_report({
    ..evidence,
    operator_handoff_report: {
      ..evidence.operator_handoff_report,
      stdout_fact_passed: false,
    },
  })
  assert_false(report.passes())
  assert_false(report.operator_handoff_report_passed)
  assert_true(report.operator_handoff_report_failure_count > 0)
  assert_true(report.operator_evidence_package_failure_count > 0)
}

///|
test "operator evidence package preserves handoff report detail failures" {
  let evidence = passing_operator_evidence_package_evidence()
  let report = operator_evidence_package_policy_report({
    ..evidence,
    operator_handoff_report: {
      ..evidence.operator_handoff_report,
      operator_acceptance_passed: false,
      operator_acceptance_failure_count: 6,
      bottom_layer_chain_command_flow_failure_count: 1,
      bottom_layer_chain_artifact_intake_failure_count: 1,
      bottom_layer_chain_provider_composition_failure_count: 1,
      bottom_layer_chain_pcap_tshark_failure_count: 1,
    },
  })
  assert_false(report.passes())
  assert_false(report.operator_handoff_report_passed)
  assert_true(report.operator_handoff_report_failure_count >= 10)
  assert_true(report.operator_evidence_package_failure_count >= 10)
}

///|
test "operator evidence package rejects artifact fact drift" {
  let evidence = passing_operator_evidence_package_evidence()
  let report = operator_evidence_package_policy_report({
    ..evidence,
    facts: {
      ..evidence.facts,
      commissioning_artifact: {
        ..evidence.facts.commissioning_artifact,
        sha256: "",
      },
    },
  })
  assert_false(report.passes())
  assert_false(report.package_artifact_facts_passed)
  assert_eq(report.package_artifact_fact_failure_count, 1)
  assert_true(report.operator_evidence_package_failure_count > 0)
}

///|
test "operator evidence package rejects stdout fact drift" {
  let evidence = passing_operator_evidence_package_evidence()
  let report = operator_evidence_package_policy_report({
    ..evidence,
    facts: { ..evidence.facts, stdout_lines: [] },
  })
  assert_false(report.passes())
  assert_false(report.stdout_fact_passed)
  assert_eq(report.stdout_fact_failure_count, 1)
  assert_true(report.operator_evidence_package_failure_count > 0)
}

///|
test "operator evidence package rejects extra stdout fact line" {
  let evidence = passing_operator_evidence_package_evidence()
  let lines = evidence.facts.stdout_lines
  lines.push("operator_evidence_package_failure_count=7")
  let report = operator_evidence_package_policy_report({
    ..evidence,
    facts: { ..evidence.facts, stdout_lines: lines },
  })
  assert_false(report.passes())
  assert_false(report.stdout_fact_passed)
  assert_eq(report.stdout_fact_failure_count, 1)
}

///|
test "operator evidence package required stdout exposes detail failures" {
  let evidence = passing_operator_evidence_package_evidence()
  let failed_evidence = {
    ..evidence,
    operator_handoff_report: {
      ..evidence.operator_handoff_report,
      operator_acceptance_passed: false,
      operator_acceptance_failure_count: 6,
      bottom_layer_chain_command_flow_failure_count: 1,
      bottom_layer_chain_artifact_intake_failure_count: 1,
      bottom_layer_chain_provider_composition_failure_count: 1,
      bottom_layer_chain_pcap_tshark_failure_count: 1,
    },
  }
  let lines = operator_evidence_package_required_stdout_lines(failed_evidence)
  assert_true(
    lines.any(fn(line) { line == "operator_handoff_report_passed=false" }),
  )
  assert_true(
    lines.any(fn(line) { line == "operator_handoff_report_failure_count=11" }),
  )
  assert_true(
    lines.any(fn(line) { line == "operator_evidence_package_failure_count=12" }),
  )
  let report = operator_evidence_package_policy_report(failed_evidence)
  assert_false(report.passes())
  assert_false(report.stdout_fact_passed)
}

///|
test "operator evidence package rejects live evidence claim" {
  let evidence = passing_operator_evidence_package_evidence()
  let report = operator_evidence_package_policy_report({
    ..evidence,
    commissioning_report: {
      ..evidence.commissioning_report,
      pcap_tshark_evidence: true,
    },
  })
  assert_false(report.passes())
  assert_eq(report.live_evidence_claim_count, 1)
}

///|
test "operator runner intake accepts current three-runner package" {
  let evidence = passing_operator_runner_intake_evidence()
  assert_true(
    evidence.facts.runner_stdout_lines ==
    operator_runner_intake_required_stdout_lines(evidence),
  )
  let report = operator_runner_intake_policy_report(evidence)
  assert_true(report.passes())
  assert_eq(report.schema, operator_runner_intake_policy_schema())
  assert_eq(report.required_runner_count, 3)
  assert_eq(report.runner_artifact_count, 3)
  assert_eq(report.retirement_backlog_count, 41)
  assert_false(report.final_collapse_complete)
  assert_true(report.script_surface_passed)
  assert_true(report.runner_suite_passed)
  assert_true(report.operator_package_passed)
  assert_eq(report.runner_evidence_count, 3)
  assert_eq(report.missing_runner_count, 0)
  assert_eq(report.duplicate_runner_count, 0)
  assert_eq(report.unexpected_runner_count, 0)
  assert_eq(report.runner_summary_policy_failure_count, 0)
  assert_eq(report.runner_stdout_policy_failure_count, 0)
  assert_eq(report.runner_file_fact_policy_failure_count, 0)
  assert_eq(report.runner_suite_failure_count, 0)
  assert_true(report.runner_artifact_facts_passed)
  assert_true(report.stdout_fact_passed)
  assert_true(report.provider_cli_coverage_artifact_passed)
  assert_true(report.provider_cli_coverage_stdout_passed)
  assert_eq(report.provider_harness_artifact_count, 4)
  assert_true(report.provider_harness_artifact_passed)
  assert_eq(report.provider_cli_coverage_failure_count, 0)
  assert_eq(report.provider_harness_failure_count, 0)
  assert_eq(report.operator_package_failure_count, 0)
  assert_eq(report.transition_alignment_failure_count, 0)
  assert_eq(report.execution_boundary_failure_count, 0)
  assert_eq(report.live_evidence_claim_count, 0)
}

///|
test "operator runner intake rejects script surface drift" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    script_surface: {
      ..evidence.script_surface,
      retained_top_level_runner_count: 2,
    },
  })
  assert_false(report.passes())
  assert_false(report.script_surface_passed)
  assert_eq(report.transition_alignment_failure_count, 1)
}

///|
test "operator runner intake rejects runner suite drift" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    runner_suite: {
      ..evidence.runner_suite,
      evidence_count: 2,
      missing_runner_count: 1,
    },
  })
  assert_false(report.passes())
  assert_false(report.runner_suite_passed)
  assert_eq(report.runner_evidence_count, 2)
  assert_eq(report.missing_runner_count, 1)
  assert_eq(report.runner_suite_failure_count, 1)
  assert_false(report.stdout_fact_passed)
  assert_eq(report.transition_alignment_failure_count, 1)
}

///|
test "operator runner intake preserves runner stdout policy failure" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    runner_suite: { ..evidence.runner_suite, stdout_policy_failure_count: 2 },
  })
  assert_false(report.passes())
  assert_false(report.runner_suite_passed)
  assert_eq(report.runner_stdout_policy_failure_count, 2)
  assert_eq(report.runner_suite_failure_count, 2)
  assert_false(report.stdout_fact_passed)
}

///|
test "operator runner intake preserves runner file fact policy failure" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    runner_suite: { ..evidence.runner_suite, file_fact_policy_failure_count: 3 },
  })
  assert_false(report.passes())
  assert_false(report.runner_suite_passed)
  assert_eq(report.runner_file_fact_policy_failure_count, 3)
  assert_eq(report.runner_suite_failure_count, 3)
  assert_false(report.stdout_fact_passed)
}

///|
test "operator runner intake rejects operator package drift" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    operator_package: { ..evidence.operator_package, stdout_fact_passed: false },
  })
  assert_false(report.passes())
  assert_false(report.operator_package_passed)
  assert_eq(report.operator_package_failure_count, 1)
  assert_false(report.stdout_fact_passed)
}

///|
test "operator runner intake preserves detailed operator package failures" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    operator_package: {
      ..evidence.operator_package,
      operator_evidence_package_failure_count: 7,
    },
  })
  assert_false(report.passes())
  assert_false(report.operator_package_passed)
  assert_eq(report.operator_package_failure_count, 7)
  assert_false(report.stdout_fact_passed)
}

///|
test "operator runner intake rejects runner artifact fact drift" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    facts: {
      ..evidence.facts,
      run_linux_summary: { ..evidence.facts.run_linux_summary, sha256: "" },
    },
  })
  assert_false(report.passes())
  assert_false(report.runner_artifact_facts_passed)
}

///|
test "operator runner intake rejects stdout fact drift" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    facts: { ..evidence.facts, runner_stdout_lines: [] },
  })
  assert_false(report.passes())
  assert_false(report.stdout_fact_passed)
}

///|
test "operator runner intake rejects extra runner stdout fact line" {
  let evidence = passing_operator_runner_intake_evidence()
  let lines = evidence.facts.runner_stdout_lines
  lines.push("operator_package_failure_count=7")
  let report = operator_runner_intake_policy_report({
    ..evidence,
    facts: { ..evidence.facts, runner_stdout_lines: lines },
  })
  assert_false(report.passes())
  assert_false(report.stdout_fact_passed)
}

///|
test "operator runner intake required stdout exposes detail failures" {
  let evidence = passing_operator_runner_intake_evidence()
  let failed_evidence = {
    ..evidence,
    runner_suite: {
      ..evidence.runner_suite,
      missing_runner_count: 1,
      file_fact_policy_failure_count: 3,
    },
    operator_package: {
      ..evidence.operator_package,
      operator_evidence_package_failure_count: 7,
    },
    facts: {
      ..evidence.facts,
      provider_cli_coverage_artifact: {
        ..evidence.facts.provider_cli_coverage_artifact,
        sha256: "",
      },
    },
  }
  let lines = operator_runner_intake_required_stdout_lines(failed_evidence)
  assert_true(lines.any(fn(line) { line == "runner_suite_passed=false" }))
  assert_true(lines.any(fn(line) { line == "runner_suite_failure_count=4" }))
  assert_true(lines.any(fn(line) { line == "operator_package_passed=false" }))
  assert_true(
    lines.any(fn(line) { line == "provider_cli_coverage_failure_count=1" }),
  )
  assert_true(
    lines.any(fn(line) { line == "operator_package_failure_count=7" }),
  )
  let report = operator_runner_intake_policy_report(failed_evidence)
  assert_false(report.passes())
  assert_false(report.stdout_fact_passed)
}

///|
test "operator runner intake rejects provider CLI coverage artifact drift" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    facts: {
      ..evidence.facts,
      provider_cli_coverage_artifact: {
        ..evidence.facts.provider_cli_coverage_artifact,
        route: "fieldbus.provider-cli-coverage.partial",
      },
    },
  })
  assert_false(report.passes())
  assert_false(report.provider_cli_coverage_artifact_passed)
  assert_eq(report.provider_cli_coverage_failure_count, 1)
}

///|
test "operator runner intake rejects provider CLI coverage stdout drift" {
  let evidence = passing_operator_runner_intake_evidence()
  let lines : Array[String] = []
  for line in evidence.facts.provider_cli_coverage_stdout_lines {
    if line != "provider_cli_coverage_ready_count=68" {
      lines.push(line)
    }
  }
  let report = operator_runner_intake_policy_report({
    ..evidence,
    facts: { ..evidence.facts, provider_cli_coverage_stdout_lines: lines },
  })
  assert_false(report.passes())
  assert_false(report.provider_cli_coverage_stdout_passed)
  assert_eq(report.provider_cli_coverage_failure_count, 1)
}

///|
test "operator runner intake rejects provider harness artifact drift" {
  let evidence = passing_operator_runner_intake_evidence()
  let artifacts = evidence.facts.provider_harness_artifacts
  artifacts[1] = { ..artifacts[1], schema: "" }
  let report = operator_runner_intake_policy_report({
    ..evidence,
    facts: { ..evidence.facts, provider_harness_artifacts: artifacts },
  })
  assert_false(report.passes())
  assert_false(report.provider_harness_artifact_passed)
  assert_eq(report.provider_harness_failure_count, 1)
}

///|
test "operator runner intake rejects duplicate provider harness artifact" {
  let evidence = passing_operator_runner_intake_evidence()
  let artifacts = passing_provider_harness_artifacts()
  artifacts[2] = provider_harness_artifact_fact(
    "run-plan", "moonecat", 1200, "sha-run-plan-moonecat-duplicate",
  )
  let report = operator_runner_intake_policy_report({
    ..evidence,
    facts: { ..evidence.facts, provider_harness_artifacts: artifacts },
  })
  assert_false(report.passes())
  assert_false(report.provider_harness_artifact_passed)
  assert_eq(report.provider_harness_failure_count, 2)
}

///|
test "operator runner intake rejects extra provider CLI coverage stdout line" {
  let evidence = passing_operator_runner_intake_evidence()
  let lines = evidence.facts.provider_cli_coverage_stdout_lines
  lines.push("provider_cli_coverage_ready_count=67")
  let report = operator_runner_intake_policy_report({
    ..evidence,
    facts: { ..evidence.facts, provider_cli_coverage_stdout_lines: lines },
  })
  assert_false(report.passes())
  assert_false(report.provider_cli_coverage_stdout_passed)
  assert_eq(report.provider_cli_coverage_failure_count, 1)
}

///|
test "operator runner intake rejects execution boundary drift" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    runner_suite: { ..evidence.runner_suite, replaces_shell_execution: true },
  })
  assert_false(report.passes())
  assert_eq(report.execution_boundary_failure_count, 1)
}

///|
test "operator runner intake rejects live evidence claim" {
  let evidence = passing_operator_runner_intake_evidence()
  let report = operator_runner_intake_policy_report({
    ..evidence,
    operator_package: {
      ..evidence.operator_package,
      live_evidence_claim_count: 1,
    },
  })
  assert_false(report.passes())
  assert_eq(report.live_evidence_claim_count, 1)
}

///|
fn passing_operator_evidence_package_evidence() -> OperatorEvidencePackageEvidence {
  let plan = @plan.iso_project_run_plan_fixture()
  let acceptance = passing_bottom_layer_operator_acceptance_report()
  let report = @commissioning.iso_project_commissioning_report(plan)
  let commissioning = report.with_bottom_layer_operator_acceptance(acceptance)
  let handoff = passing_operator_handoff_report(plan, commissioning, acceptance)
  {
    run_plan: plan,
    commissioning_report: commissioning,
    operator_acceptance: acceptance,
    operator_handoff_report: handoff,
    facts: passing_operator_evidence_package_facts(plan),
  }
}

///|
fn passing_operator_runner_intake_evidence() -> OperatorRunnerIntakeEvidence {
  {
    script_surface: @script.d77_script_surface_transition_report(
      @script.d77_required_script_paths(),
      @script.d77_script_migration_descriptors(),
    ),
    runner_suite: passing_thin_runner_suite_report(),
    operator_package: operator_evidence_package_policy_report(
      passing_operator_evidence_package_evidence(),
    ),
    facts: passing_operator_runner_intake_facts(),
  }
}

///|
fn passing_thin_runner_suite_report() -> @script.ThinRunnerSummarySuitePolicyReport {
  {
    schema: @script.thin_runner_summary_suite_policy_schema(),
    evidence_count: 3,
    required_runner_count: 3,
    missing_runner_count: 0,
    duplicate_runner_count: 0,
    unexpected_runner_count: 0,
    summary_policy_failure_count: 0,
    stdout_policy_failure_count: 0,
    file_fact_policy_failure_count: 0,
    replaces_shell_execution: false,
    replaces_stdout_file_reading: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
fn passing_operator_runner_intake_facts() -> OperatorRunnerIntakeFacts {
  {
    run_native_summary: runner_summary_fact("run-native", 1024, "sha-native"),
    run_linux_summary: runner_summary_fact("run-linux", 768, "sha-linux"),
    run_stm32_summary: runner_summary_fact("run-stm32", 640, "sha-stm32"),
    provider_cli_coverage_artifact: {
      label: "provider CLI coverage report",
      route: "fieldbus.provider-cli-coverage",
      schema: "fieldbus_core.provider-live-cli-coverage.v1",
      present: true,
      bytes: 4096,
      sha256: "sha-provider-cli-coverage",
    },
    provider_harness_artifacts: passing_provider_harness_artifacts(),
    runner_stdout_lines: [
      "operator_runner_intake=PASS", "required_runner_count=3", "runner_artifact_count=3",
      "provider_harness_artifact_count=4", "retirement_backlog_count=41", "final_collapse_complete=false",
      "script_surface_passed=true", "runner_suite_passed=true", "runner_suite_failure_count=0",
      "operator_package_passed=true", "provider_cli_coverage_failure_count=0", "provider_harness_failure_count=0",
      "operator_package_failure_count=0", "live_io_evidence=false",
    ],
    provider_cli_coverage_stdout_lines: [
      "provider_cli_coverage=PASS", "provider_cli_coverage_schema=fieldbus_core.provider-live-cli-coverage.v1",
      "provider_cli_coverage_case_count=84", "provider_cli_coverage_expected_case_count=84",
      "provider_cli_coverage_provider_count=2", "provider_cli_coverage_target_count=2",
      "provider_cli_coverage_handoff_count=42", "provider_cli_coverage_ready_count=68",
      "provider_cli_coverage_blocked_root_facade_count=16", "provider_cli_coverage_executes_live_io_now=0",
      "provider_cli_coverage_live_io_evidence=false",
    ],
  }
}

///|
fn passing_provider_harness_artifacts() -> Array[
  OperatorEvidencePackageArtifactFact,
] {
  [
    provider_harness_artifact_fact(
      "run-plan", "moonecat", 1024, "sha-run-plan-moonecat",
    ),
    provider_harness_artifact_fact("exec", "moonecat", 768, "sha-exec-moonecat"),
    provider_harness_artifact_fact(
      "run-plan", "profinet", 1200, "sha-run-plan-profinet",
    ),
    provider_harness_artifact_fact("exec", "profinet", 896, "sha-exec-profinet"),
  ]
}

///|
fn provider_harness_artifact_fact(
  mode : String,
  provider : String,
  bytes : Int,
  sha256 : String,
) -> OperatorEvidencePackageArtifactFact {
  {
    label: "provider harness \{mode} \{provider} scan summary",
    route: "fieldbus.provider-harness.\{mode}.\{provider}.scan",
    schema: provider_harness_artifact_schema(mode),
    present: true,
    bytes,
    sha256,
  }
}

///|
fn provider_harness_artifact_schema(mode : String) -> String {
  match mode {
    "run-plan" => "fieldbus_core.provider-harness-run-plan-summary.v1"
    "exec" => "fieldbus_core.provider-harness-exec-summary.v1"
    _ => ""
  }
}

///|
fn runner_summary_fact(
  runner : String,
  bytes : Int,
  sha256 : String,
) -> OperatorEvidencePackageArtifactFact {
  {
    label: "\{runner} summary",
    route: "runner.\{runner}",
    schema: @script.thin_runner_summary_policy_schema(),
    present: true,
    bytes,
    sha256,
  }
}

///|
fn passing_operator_handoff_report(
  plan : @plan.RunTestPlan,
  commissioning : @commissioning.CommissioningReport,
  acceptance : @operator.BottomLayerOperatorAcceptancePolicyReport,
) -> @handoff.OperatorHandoffReportPolicyReport {
  let evidence : @handoff.OperatorHandoffReportEvidence = {
    run_plan: plan,
    commissioning_report: commissioning,
    operator_acceptance: acceptance,
    facts: {
      artifact_fact: {
        label: "bottom-layer operator acceptance report",
        route: "bottom-layer.operator-acceptance",
        schema: @operator.bottom_layer_operator_acceptance_policy_schema(),
        present: true,
        bytes: 256,
        sha256: "sha-operator-handoff",
      },
      stdout_lines: [],
    },
  }
  @handoff.operator_handoff_report_policy_report({
    ..evidence,
    facts: {
      ..evidence.facts,
      stdout_lines: @handoff.operator_handoff_report_required_stdout_lines(
        evidence,
      ),
    },
  })
}

///|
fn passing_operator_evidence_package_facts(
  plan : @plan.RunTestPlan,
) -> OperatorEvidencePackageFacts {
  {
    run_plan_artifact: {
      label: "run test plan",
      route: "plan.run-test",
      schema: "isoproject.run-test-plan.v1",
      present: true,
      bytes: 512,
      sha256: "sha-run-plan",
    },
    commissioning_artifact: {
      label: "commissioning report",
      route: "report.commissioning",
      schema: "isoproject.commissioning-report.v1",
      present: true,
      bytes: 768,
      sha256: "sha-commissioning",
    },
    operator_handoff_artifact: {
      label: "operator handoff report",
      route: "report.operator-handoff",
      schema: @handoff.operator_handoff_report_policy_schema(),
      present: true,
      bytes: 384,
      sha256: "sha-operator-handoff-report",
    },
    stdout_lines: [
      "operator_evidence_package=PASS",
      "project_id=\{plan.project_id}",
      "plan_id=\{plan.plan_id}",
      "package_artifact_count=3",
      "run_plan_passed=true",
      "run_plan_failure_count=0",
      "commissioning_passed=true",
      "commissioning_failure_count=0",
      "operator_acceptance_passed=true",
      "operator_acceptance_failure_count=0",
      "operator_handoff_report_passed=true",
      "operator_handoff_report_failure_count=0",
      "operator_evidence_package_failure_count=0",
      "live_io_evidence=false",
    ],
  }
}

///|
fn passing_bottom_layer_operator_acceptance_report() -> @operator.BottomLayerOperatorAcceptancePolicyReport {
  {
    schema: @operator.bottom_layer_operator_acceptance_policy_schema(),
    required_gate_count: 2,
    passed_gate_count: 2,
    failed_gate_count: 0,
    bottom_layer_acceptance_failure_count: 0,
    bottom_layer_script_migration_failure_count: 0,
    bottom_layer_runner_failure_count: 0,
    bottom_layer_live_chain_failure_count: 0,
    bottom_layer_chain_command_flow_failure_count: 0,
    bottom_layer_chain_artifact_intake_failure_count: 0,
    bottom_layer_chain_provider_composition_failure_count: 0,
    bottom_layer_chain_pcap_tshark_failure_count: 0,
    provider_operator_package_failure_count: 0,
    provider_catalog_failure_count: 0,
    provider_handoff_failure_count: 0,
    provider_cli_coverage_failure_count: 0,
    execution_boundary_failure_count: 0,
    live_evidence_claim_count: 0,
    replaces_script_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_external_tooling: false,
    replaces_cross_file_digest: false,
    replaces_stdout_pass_tokens: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}
