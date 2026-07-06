///|
test "bottom-layer operator acceptance accepts wired lockwire and provider gates" {
  let report = bottom_layer_operator_acceptance_policy_report(
    passing_operator_acceptance_suite(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, bottom_layer_operator_acceptance_policy_schema())
  assert_eq(report.required_gate_count, 2)
  assert_eq(report.passed_gate_count, 2)
  assert_eq(report.failed_gate_count, 0)
  assert_eq(report.bottom_layer_acceptance_failure_count, 0)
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
  assert_eq(report.execution_boundary_failure_count, 0)
  assert_eq(report.live_evidence_claim_count, 0)
}

///|
test "bottom-layer operator acceptance rejects bottom layer gate failure" {
  let suite = passing_operator_acceptance_suite()
  let report = bottom_layer_operator_acceptance_policy_report({
    ..suite,
    bottom_layer_acceptance: {
      ..suite.bottom_layer_acceptance,
      top_level_runner_failure_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.bottom_layer_acceptance_failure_count, 1)
  assert_eq(report.bottom_layer_runner_failure_count, 1)
  assert_eq(report.provider_operator_package_failure_count, 0)
}

///|
test "bottom-layer operator acceptance rolls up chain detail failures" {
  let suite = passing_operator_acceptance_suite()
  let report = bottom_layer_operator_acceptance_policy_report({
    ..suite,
    bottom_layer_acceptance: {
      ..suite.bottom_layer_acceptance,
      evidence_chain_integrity_failure_count: 4,
      evidence_chain_command_flow_failure_count: 1,
      evidence_chain_artifact_intake_failure_count: 1,
      evidence_chain_provider_composition_failure_count: 1,
      evidence_chain_pcap_tshark_failure_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.bottom_layer_acceptance_failure_count, 1)
  assert_eq(report.bottom_layer_chain_command_flow_failure_count, 1)
  assert_eq(report.bottom_layer_chain_artifact_intake_failure_count, 1)
  assert_eq(report.bottom_layer_chain_provider_composition_failure_count, 1)
  assert_eq(report.bottom_layer_chain_pcap_tshark_failure_count, 1)
}

///|
test "bottom-layer operator acceptance rejects provider package failure" {
  let suite = passing_operator_acceptance_suite()
  let report = bottom_layer_operator_acceptance_policy_report({
    ..suite,
    provider_operator_package: {
      ..suite.provider_operator_package,
      manifest_file_fact_passed: false,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.provider_operator_package_failure_count, 1)
  assert_eq(report.provider_catalog_failure_count, 1)
}

///|
test "bottom-layer operator acceptance preserves provider package rollup failures" {
  let suite = passing_operator_acceptance_suite()
  let report = bottom_layer_operator_acceptance_policy_report({
    ..suite,
    provider_operator_package: {
      ..suite.provider_operator_package,
      operator_package_failure_count: 5,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.failed_gate_count, 1)
  assert_eq(report.provider_operator_package_failure_count, 5)
  assert_eq(report.provider_catalog_failure_count, 0)
  assert_eq(report.provider_handoff_failure_count, 0)
  assert_eq(report.provider_cli_coverage_failure_count, 0)
  assert_eq(report.execution_boundary_failure_count, 0)
}

///|
test "bottom-layer operator acceptance rejects provider catalog coverage gap" {
  let suite = passing_operator_acceptance_suite()
  let report = bottom_layer_operator_acceptance_policy_report({
    ..suite,
    provider_operator_package: {
      ..suite.provider_operator_package,
      provider_manifest_coverage_count: 0,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.provider_operator_package_failure_count, 1)
  assert_eq(report.provider_catalog_failure_count, 1)
}

///|
test "bottom-layer operator acceptance rejects provider handoff coverage gap" {
  let suite = passing_operator_acceptance_suite()
  let report = bottom_layer_operator_acceptance_policy_report({
    ..suite,
    provider_operator_package: {
      ..suite.provider_operator_package,
      handoff_manifest_coverage_count: 0,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.provider_operator_package_failure_count, 1)
  assert_eq(report.provider_handoff_failure_count, 1)
}

///|
test "bottom-layer operator acceptance rejects provider cli coverage drift" {
  let suite = passing_operator_acceptance_suite()
  let report = bottom_layer_operator_acceptance_policy_report({
    ..suite,
    provider_operator_package: {
      ..suite.provider_operator_package,
      live_cli_ready_count: 67,
      live_cli_coverage_failure_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.provider_operator_package_failure_count, 1)
  assert_eq(report.provider_cli_coverage_failure_count, 2)
}

///|
test "bottom-layer operator acceptance rejects provider execution boundary drift" {
  let suite = passing_operator_acceptance_suite()
  let report = bottom_layer_operator_acceptance_policy_report({
    ..suite,
    provider_operator_package: {
      ..suite.provider_operator_package,
      runner_execution_boundary_passed: false,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.provider_operator_package_failure_count, 1)
  assert_eq(report.execution_boundary_failure_count, 1)
}

///|
test "bottom-layer operator acceptance rejects live evidence claim" {
  let suite = passing_operator_acceptance_suite()
  let report = bottom_layer_operator_acceptance_policy_report({
    ..suite,
    bottom_layer_acceptance: {
      ..suite.bottom_layer_acceptance,
      live_io_evidence: true,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.bottom_layer_acceptance_failure_count, 1)
  assert_eq(report.live_evidence_claim_count, 1)
}

///|
fn passing_operator_acceptance_suite() -> BottomLayerOperatorAcceptanceSuite {
  {
    bottom_layer_acceptance: passing_bottom_layer_acceptance_report(),
    provider_operator_package: passing_provider_operator_package_report(),
  }
}

///|
fn passing_bottom_layer_acceptance_report() -> @bottom.BottomLayerAcceptancePolicyReport {
  {
    schema: @bottom.bottom_layer_acceptance_policy_schema(),
    required_gate_count: 3,
    passed_gate_count: 3,
    failed_gate_count: 0,
    script_migration_failure_count: 0,
    top_level_runner_failure_count: 0,
    live_evidence_chain_failure_count: 0,
    missing_runner_or_script_count: 0,
    script_thinness_failure_count: 0,
    evidence_chain_integrity_failure_count: 0,
    evidence_chain_command_flow_failure_count: 0,
    evidence_chain_artifact_intake_failure_count: 0,
    evidence_chain_provider_composition_failure_count: 0,
    evidence_chain_pcap_tshark_failure_count: 0,
    execution_boundary_failure_count: 0,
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

///|
fn passing_provider_operator_package_report() -> @provider.ProviderHarnessOperatorPackagePolicyReport {
  {
    schema: @provider.provider_harness_operator_package_schema(),
    provider: "moonecat",
    handoff_command: "scan",
    target: "wasm-gc",
    manifest_provider_count: 2,
    manifest_handoff_count: 2,
    manifest_policy_passed: true,
    manifest_digest_fact_passed: true,
    manifest_file_fact_passed: true,
    runner_suite_passed: true,
    live_cli_coverage_passed: true,
    manifest_policy_failure_count: 0,
    manifest_digest_fact_failure_count: 0,
    manifest_file_fact_failure_count: 0,
    runner_suite_failure_count: 0,
    live_cli_coverage_provider_count: 2,
    live_cli_coverage_handoff_count: 42,
    live_cli_coverage_case_count: 84,
    live_cli_ready_count: 68,
    live_cli_blocked_provider_cli_unavailable_count: 16,
    live_cli_coverage_failure_count: 0,
    inventory_alignment_failure_count: 0,
    provider_manifest_coverage_count: 1,
    handoff_manifest_coverage_count: 1,
    manifest_no_live_boundary_passed: true,
    runner_execution_boundary_passed: true,
    operator_package_failure_count: 0,
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}
