///|
test "operator handoff report policy accepts runner supplied facts" {
  let evidence = passing_operator_handoff_report_evidence()
  assert_true(
    evidence.facts.stdout_lines ==
    operator_handoff_report_required_stdout_lines(evidence),
  )
  let report = operator_handoff_report_policy_report(evidence)
  assert_true(report.passes())
  assert_eq(report.schema, operator_handoff_report_policy_schema())
  assert_eq(report.project_id, "iso.demo.axis.plan")
  assert_eq(report.plan_id, "iso.demo.axis.plan.run-test-plan")
  assert_eq(report.plan_operator_artifact_count, 4)
  assert_eq(report.commissioning_operator_slot_count, 1)
  assert_true(report.operator_acceptance_passed)
  assert_true(report.commissioning_operator_acceptance_passed)
  assert_eq(report.operator_acceptance_failure_count, 0)
  assert_eq(report.bottom_layer_script_migration_failure_count, 0)
  assert_eq(report.bottom_layer_runner_failure_count, 0)
  assert_eq(report.bottom_layer_live_chain_failure_count, 0)
  assert_eq(report.bottom_layer_chain_command_flow_failure_count, 0)
  assert_eq(report.bottom_layer_chain_artifact_intake_failure_count, 0)
  assert_eq(report.bottom_layer_chain_provider_composition_failure_count, 0)
  assert_eq(report.bottom_layer_chain_pcap_tshark_failure_count, 0)
  assert_eq(report.provider_operator_package_failure_count, 0)
  assert_eq(report.provider_catalog_failure_count, 0)
  assert_eq(report.provider_handoff_failure_count, 0)
  assert_eq(report.provider_cli_coverage_failure_count, 0)
  assert_true(report.plan_artifact_declared)
  assert_true(report.artifact_fact_passed)
  assert_true(report.stdout_fact_passed)
  assert_eq(report.execution_boundary_failure_count, 0)
  assert_eq(report.live_evidence_claim_count, 0)
}

///|
test "operator handoff report policy rejects missing plan artifact" {
  let evidence = passing_operator_handoff_report_evidence()
  let report = operator_handoff_report_policy_report({
    ..evidence,
    run_plan: { ..evidence.run_plan, bottom_layer_operator_artifact_count: 0 },
  })
  assert_false(report.passes())
  assert_eq(report.plan_operator_artifact_count, 0)
  assert_false(report.plan_artifact_declared)
  assert_false(report.stdout_fact_passed)
}

///|
test "operator handoff report policy rejects commissioning without attached gate" {
  let evidence = passing_operator_handoff_report_evidence()
  let report = operator_handoff_report_policy_report({
    ..evidence,
    commissioning_report: @commissioning.iso_project_commissioning_report(
      evidence.run_plan,
    ),
  })
  assert_false(report.passes())
  assert_true(report.commissioning_operator_slot_count > 1)
  assert_false(report.commissioning_operator_acceptance_passed)
}

///|
test "operator handoff report policy rejects artifact fact drift" {
  let evidence = passing_operator_handoff_report_evidence()
  let report = operator_handoff_report_policy_report({
    ..evidence,
    facts: {
      ..evidence.facts,
      artifact_fact: { ..evidence.facts.artifact_fact, sha256: "" },
    },
  })
  assert_false(report.passes())
  assert_false(report.artifact_fact_passed)
}

///|
test "operator handoff report policy rejects stdout fact drift" {
  let evidence = passing_operator_handoff_report_evidence()
  let report = operator_handoff_report_policy_report({
    ..evidence,
    facts: {
      ..evidence.facts,
      stdout_lines: evidence.facts.stdout_lines[:5].to_owned(),
    },
  })
  assert_false(report.passes())
  assert_false(report.stdout_fact_passed)
}

///|
test "operator handoff report policy rejects extra stdout fact line" {
  let evidence = passing_operator_handoff_report_evidence()
  let lines = evidence.facts.stdout_lines
  lines.push("operator_acceptance_passed=false")
  let report = operator_handoff_report_policy_report({
    ..evidence,
    facts: { ..evidence.facts, stdout_lines: lines },
  })
  assert_false(report.passes())
  assert_false(report.stdout_fact_passed)
}

///|
test "operator handoff report policy rejects execution boundary drift" {
  let evidence = passing_operator_handoff_report_evidence()
  let report = operator_handoff_report_policy_report({
    ..evidence,
    operator_acceptance: {
      ..evidence.operator_acceptance,
      replaces_file_reading: true,
    },
  })
  assert_false(report.passes())
  assert_eq(report.execution_boundary_failure_count, 1)
}

///|
test "operator handoff report policy preserves operator acceptance detail failures" {
  let evidence = passing_operator_handoff_report_evidence()
  let report = operator_handoff_report_policy_report({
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
  assert_false(report.stdout_fact_passed)
  assert_eq(report.operator_acceptance_failure_count, 6)
  assert_eq(report.bottom_layer_chain_command_flow_failure_count, 1)
  assert_eq(report.bottom_layer_chain_artifact_intake_failure_count, 1)
  assert_eq(report.bottom_layer_chain_provider_composition_failure_count, 1)
  assert_eq(report.bottom_layer_chain_pcap_tshark_failure_count, 1)
}

///|
test "operator handoff report policy rejects live evidence claim" {
  let evidence = passing_operator_handoff_report_evidence()
  let report = operator_handoff_report_policy_report({
    ..evidence,
    commissioning_report: {
      ..evidence.commissioning_report,
      pcap_tshark_evidence: true,
    },
  })
  assert_false(report.passes())
  assert_eq(report.execution_boundary_failure_count, 1)
  assert_eq(report.live_evidence_claim_count, 1)
}

///|
fn passing_operator_handoff_report_evidence() -> OperatorHandoffReportEvidence {
  let plan = @plan.iso_project_run_plan_fixture()
  let acceptance = passing_bottom_layer_operator_acceptance_report()
  let report = @commissioning.iso_project_commissioning_report(plan)
  let commissioning = report.with_bottom_layer_operator_acceptance(acceptance)
  let evidence : OperatorHandoffReportEvidence = {
    run_plan: plan,
    commissioning_report: commissioning,
    operator_acceptance: acceptance,
    facts: passing_operator_handoff_report_facts(),
  }
  {
    ..evidence,
    facts: {
      ..evidence.facts,
      stdout_lines: operator_handoff_report_required_stdout_lines(evidence),
    },
  }
}

///|
fn passing_operator_handoff_report_facts() -> OperatorHandoffReportFacts {
  {
    artifact_fact: {
      label: "bottom-layer operator acceptance report",
      route: "bottom-layer.operator-acceptance",
      schema: @operator.bottom_layer_operator_acceptance_policy_schema(),
      present: true,
      bytes: 256,
      sha256: "sha-operator-handoff",
    },
    stdout_lines: [],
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
