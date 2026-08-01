///|
test "bottom-layer acceptance policy accepts wired D77 evidence surface" {
  let report = bottom_layer_acceptance_policy_report(passing_acceptance_suite())
  assert_true(report.passes())
  assert_eq(report.schema, bottom_layer_acceptance_policy_schema())
  assert_eq(report.required_gate_count, 3)
  assert_eq(report.passed_gate_count, 3)
  assert_eq(report.failed_gate_count, 0)
  assert_eq(report.script_migration_failure_count, 0)
  assert_eq(report.top_level_runner_failure_count, 0)
  assert_eq(report.live_evidence_chain_failure_count, 0)
  assert_eq(report.missing_runner_or_script_count, 0)
  assert_eq(report.script_thinness_failure_count, 0)
  assert_eq(report.evidence_chain_integrity_failure_count, 0)
  assert_eq(report.evidence_chain_command_flow_failure_count, 0)
  assert_eq(report.evidence_chain_artifact_intake_failure_count, 0)
  assert_eq(report.evidence_chain_provider_composition_failure_count, 0)
  assert_eq(report.evidence_chain_pcap_tshark_failure_count, 0)
  assert_eq(report.execution_boundary_failure_count, 0)
  assert_true(!report.replaces_script_execution)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_external_tooling)
  assert_true(!report.replaces_cross_file_digest)
  assert_true(!report.replaces_stdout_pass_tokens)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer acceptance policy rejects script ledger failure" {
  let suite = passing_acceptance_suite()
  let report = bottom_layer_acceptance_policy_report({
    ..suite,
    script_migration: {
      ..suite.script_migration,
      forbidden_script_oracle_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.script_migration_failure_count, 1)
  assert_eq(report.script_thinness_failure_count, 1)
}

///|
test "bottom-layer acceptance policy rejects missing top-level runner" {
  let suite = passing_acceptance_suite()
  let report = bottom_layer_acceptance_policy_report({
    ..suite,
    top_level_runners: {
      ..suite.top_level_runners,
      evidence_count: 2,
      missing_runner_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.top_level_runner_failure_count, 1)
  assert_eq(report.missing_runner_or_script_count, 1)
}

///|
test "bottom-layer acceptance policy rejects runner policy failure" {
  let suite = passing_acceptance_suite()
  let report = bottom_layer_acceptance_policy_report({
    ..suite,
    top_level_runners: {
      ..suite.top_level_runners,
      stdout_policy_failure_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.top_level_runner_failure_count, 1)
  assert_eq(report.evidence_chain_integrity_failure_count, 1)
}

///|
test "bottom-layer acceptance policy rejects live evidence chain failure" {
  let suite = passing_acceptance_suite()
  let report = bottom_layer_acceptance_policy_report({
    ..suite,
    live_evidence_chain: {
      ..suite.live_evidence_chain,
      passed_stage_count: 4,
      failed_stage_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.live_evidence_chain_failure_count, 1)
  assert_eq(report.evidence_chain_integrity_failure_count, 1)
}

///|
test "bottom-layer acceptance policy rolls up chain command flow failure" {
  let suite = passing_acceptance_suite()
  let report = bottom_layer_acceptance_policy_report({
    ..suite,
    live_evidence_chain: {
      ..suite.live_evidence_chain,
      command_flow_failure_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.evidence_chain_integrity_failure_count, 1)
  assert_eq(report.evidence_chain_command_flow_failure_count, 1)
}

///|
test "bottom-layer acceptance policy rolls up chain artifact and provider failures" {
  let suite = passing_acceptance_suite()
  let report = bottom_layer_acceptance_policy_report({
    ..suite,
    live_evidence_chain: {
      ..suite.live_evidence_chain,
      artifact_intake_failure_count: 1,
      provider_composition_failure_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.evidence_chain_integrity_failure_count, 2)
  assert_eq(report.evidence_chain_artifact_intake_failure_count, 1)
  assert_eq(report.evidence_chain_provider_composition_failure_count, 1)
}

///|
test "bottom-layer acceptance policy rolls up pcap tshark gate failure" {
  let suite = passing_acceptance_suite()
  let report = bottom_layer_acceptance_policy_report({
    ..suite,
    live_evidence_chain: {
      ..suite.live_evidence_chain,
      pcap_tshark_gate_failure_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.evidence_chain_integrity_failure_count, 1)
  assert_eq(report.evidence_chain_pcap_tshark_failure_count, 1)
}

///|
test "bottom-layer acceptance policy rejects execution boundary drift" {
  let suite = passing_acceptance_suite()
  let report = bottom_layer_acceptance_policy_report({
    ..suite,
    live_evidence_chain: {
      ..suite.live_evidence_chain,
      execution_boundary_failure_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.execution_boundary_failure_count, 1)
}

///|
test "bottom-layer acceptance policy rejects live evidence claim" {
  let suite = passing_acceptance_suite()
  let report = bottom_layer_acceptance_policy_report({
    ..suite,
    script_migration: {
      ..suite.script_migration,
      accepted_assurance_claim_emission_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.script_thinness_failure_count, 1)
}

///|
fn passing_acceptance_suite() -> BottomLayerAcceptanceSuite {
  {
    script_migration: @script.d77_script_migration_report(
      @script.d77_script_migration_descriptors(),
    ),
    top_level_runners: passing_runner_suite_report(),
    live_evidence_chain: passing_live_evidence_chain_report(),
  }
}

///|
fn passing_runner_suite_report() -> @script.ThinRunnerSummarySuitePolicyReport {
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
fn passing_live_evidence_chain_report() -> @chain.BottomLayerLiveEvidenceChainPolicyReport {
  {
    schema: @chain.bottom_layer_live_evidence_chain_policy_schema(),
    required_stage_count: 5,
    passed_stage_count: 5,
    failed_stage_count: 0,
    complete_status_failure_count: 0,
    evidence_link_failure_count: 0,
    target_coverage_failure_count: 0,
    command_flow_failure_count: 0,
    artifact_intake_failure_count: 0,
    provider_composition_failure_count: 0,
    pcap_tshark_gate_failure_count: 0,
    execution_boundary_failure_count: 0,
    operator_delegation_failure_count: 0,
    live_verified_failure_count: 0,
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_stdout_pass_tokens: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}
