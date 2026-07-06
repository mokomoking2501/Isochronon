///|
/// Cross-module bottom-layer operator acceptance policy.
///
/// Lockwire owns the protocol-neutral run/test substrate gate. Fieldbus core
/// owns provider harness handoff packages. IsoProject composes both reports as
/// the engineering-project level acceptance surface without making Lockwire
/// depend on provider packages.

///|
pub fn bottom_layer_operator_acceptance_policy_schema() -> String {
  "isoproject.bottom-layer-operator-acceptance.v1"
}

///|
pub(all) struct BottomLayerOperatorAcceptanceSuite {
  bottom_layer_acceptance : @bottom.BottomLayerAcceptancePolicyReport
  provider_operator_package : @provider.ProviderHarnessOperatorPackagePolicyReport
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerOperatorAcceptancePolicyReport {
  schema : String
  required_gate_count : Int
  passed_gate_count : Int
  failed_gate_count : Int
  bottom_layer_acceptance_failure_count : Int
  bottom_layer_script_migration_failure_count : Int
  bottom_layer_runner_failure_count : Int
  bottom_layer_live_chain_failure_count : Int
  bottom_layer_chain_command_flow_failure_count : Int
  bottom_layer_chain_artifact_intake_failure_count : Int
  bottom_layer_chain_provider_composition_failure_count : Int
  bottom_layer_chain_pcap_tshark_failure_count : Int
  provider_operator_package_failure_count : Int
  provider_catalog_failure_count : Int
  provider_handoff_failure_count : Int
  provider_cli_coverage_failure_count : Int
  execution_boundary_failure_count : Int
  live_evidence_claim_count : Int
  replaces_script_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_external_tooling : Bool
  replaces_cross_file_digest : Bool
  replaces_stdout_pass_tokens : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn bottom_layer_operator_acceptance_policy_report(
  suite : BottomLayerOperatorAcceptanceSuite,
) -> BottomLayerOperatorAcceptancePolicyReport {
  let passed_gate_count = count_passed_operator_acceptance_gates(suite)
  let required_gate_count = 2
  {
    schema: bottom_layer_operator_acceptance_policy_schema(),
    required_gate_count,
    passed_gate_count,
    failed_gate_count: required_gate_count - passed_gate_count,
    bottom_layer_acceptance_failure_count: bool_count(
      !suite.bottom_layer_acceptance.passes(),
    ),
    bottom_layer_script_migration_failure_count: suite.bottom_layer_acceptance.script_migration_failure_count,
    bottom_layer_runner_failure_count: suite.bottom_layer_acceptance.top_level_runner_failure_count,
    bottom_layer_live_chain_failure_count: suite.bottom_layer_acceptance.live_evidence_chain_failure_count,
    bottom_layer_chain_command_flow_failure_count: suite.bottom_layer_acceptance.evidence_chain_command_flow_failure_count,
    bottom_layer_chain_artifact_intake_failure_count: suite.bottom_layer_acceptance.evidence_chain_artifact_intake_failure_count,
    bottom_layer_chain_provider_composition_failure_count: suite.bottom_layer_acceptance.evidence_chain_provider_composition_failure_count,
    bottom_layer_chain_pcap_tshark_failure_count: suite.bottom_layer_acceptance.evidence_chain_pcap_tshark_failure_count,
    provider_operator_package_failure_count: provider_operator_package_failure_count(
      suite.provider_operator_package,
    ),
    provider_catalog_failure_count: count_provider_catalog_failures(suite),
    provider_handoff_failure_count: count_provider_handoff_failures(suite),
    provider_cli_coverage_failure_count: count_provider_cli_coverage_failures(
      suite,
    ),
    execution_boundary_failure_count: count_execution_boundary_failures(suite),
    live_evidence_claim_count: count_live_evidence_claims(suite),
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
pub fn BottomLayerOperatorAcceptancePolicyReport::passes(
  self : BottomLayerOperatorAcceptancePolicyReport,
) -> Bool {
  self.schema == bottom_layer_operator_acceptance_policy_schema() &&
  self.required_gate_count == 2 &&
  self.passed_gate_count == self.required_gate_count &&
  self.failed_gate_count == 0 &&
  self.bottom_layer_acceptance_failure_count == 0 &&
  self.bottom_layer_script_migration_failure_count == 0 &&
  self.bottom_layer_runner_failure_count == 0 &&
  self.bottom_layer_live_chain_failure_count == 0 &&
  self.bottom_layer_chain_command_flow_failure_count == 0 &&
  self.bottom_layer_chain_artifact_intake_failure_count == 0 &&
  self.bottom_layer_chain_provider_composition_failure_count == 0 &&
  self.bottom_layer_chain_pcap_tshark_failure_count == 0 &&
  self.provider_operator_package_failure_count == 0 &&
  self.provider_catalog_failure_count == 0 &&
  self.provider_handoff_failure_count == 0 &&
  self.provider_cli_coverage_failure_count == 0 &&
  self.execution_boundary_failure_count == 0 &&
  self.live_evidence_claim_count == 0 &&
  !self.replaces_script_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_external_tooling &&
  !self.replaces_cross_file_digest &&
  !self.replaces_stdout_pass_tokens &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
fn count_passed_operator_acceptance_gates(
  suite : BottomLayerOperatorAcceptanceSuite,
) -> Int {
  bool_count(suite.bottom_layer_acceptance.passes()) +
  bool_count(suite.provider_operator_package.passes())
}

///|
fn provider_operator_package_failure_count(
  report : @provider.ProviderHarnessOperatorPackagePolicyReport,
) -> Int {
  if report.operator_package_failure_count > 0 {
    report.operator_package_failure_count
  } else {
    bool_count(!report.passes())
  }
}

///|
fn count_provider_catalog_failures(
  suite : BottomLayerOperatorAcceptanceSuite,
) -> Int {
  bool_count(!suite.provider_operator_package.manifest_policy_passed) +
  bool_count(!suite.provider_operator_package.manifest_digest_fact_passed) +
  bool_count(!suite.provider_operator_package.manifest_file_fact_passed) +
  bool_count(suite.provider_operator_package.manifest_provider_count < 1) +
  bool_count(
    suite.provider_operator_package.provider_manifest_coverage_count < 1,
  )
}

///|
fn count_provider_handoff_failures(
  suite : BottomLayerOperatorAcceptanceSuite,
) -> Int {
  bool_count(!suite.provider_operator_package.runner_suite_passed) +
  bool_count(suite.provider_operator_package.manifest_handoff_count < 1) +
  bool_count(
    suite.provider_operator_package.handoff_manifest_coverage_count < 1,
  )
}

///|
fn count_provider_cli_coverage_failures(
  suite : BottomLayerOperatorAcceptanceSuite,
) -> Int {
  bool_count(!suite.provider_operator_package.live_cli_coverage_passed) +
  bool_count(suite.provider_operator_package.live_cli_coverage_case_count != 84) +
  bool_count(suite.provider_operator_package.live_cli_ready_count != 68) +
  bool_count(
    suite.provider_operator_package.live_cli_blocked_provider_cli_unavailable_count !=
    16,
  ) +
  suite.provider_operator_package.live_cli_coverage_failure_count +
  suite.provider_operator_package.inventory_alignment_failure_count
}

///|
fn count_execution_boundary_failures(
  suite : BottomLayerOperatorAcceptanceSuite,
) -> Int {
  bool_count(suite.bottom_layer_acceptance.replaces_script_execution) +
  bool_count(suite.bottom_layer_acceptance.replaces_file_reading) +
  bool_count(suite.bottom_layer_acceptance.replaces_file_sha256) +
  bool_count(suite.bottom_layer_acceptance.replaces_external_tooling) +
  bool_count(suite.bottom_layer_acceptance.replaces_cross_file_digest) +
  bool_count(suite.bottom_layer_acceptance.replaces_stdout_pass_tokens) +
  bool_count(suite.bottom_layer_acceptance.replaces_tshark_oracle) +
  bool_count(!suite.provider_operator_package.manifest_no_live_boundary_passed) +
  bool_count(!suite.provider_operator_package.runner_execution_boundary_passed) +
  bool_count(suite.provider_operator_package.replaces_shell_execution) +
  bool_count(suite.provider_operator_package.replaces_file_reading) +
  bool_count(suite.provider_operator_package.replaces_file_sha256)
}

///|
fn count_live_evidence_claims(
  suite : BottomLayerOperatorAcceptanceSuite,
) -> Int {
  bool_count(suite.bottom_layer_acceptance.live_io_evidence) +
  bool_count(suite.provider_operator_package.live_io_evidence)
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}
