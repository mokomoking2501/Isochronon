///|
/// Top-level D77 acceptance policy for the bottom-layer evidence surface.
///
/// Lower packages own detailed checks for script migration, runner summaries,
/// and live-evidence intake reports. This package only composes those reports
/// into the outer gate that proves the bottom-layer validation surface is wired
/// together without moving shell execution, file reads, SHA256, TShark, or real
/// live I/O into MoonBit tests.

///|
pub fn bottom_layer_acceptance_policy_schema() -> String {
  "isochronon.bottom-layer-acceptance.v1"
}

///|
pub(all) struct BottomLayerAcceptanceSuite {
  script_migration : @script.ScriptMigrationReport
  top_level_runners : @script.ThinRunnerSummarySuitePolicyReport
  live_evidence_chain : @chain.BottomLayerLiveEvidenceChainPolicyReport
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerAcceptancePolicyReport {
  schema : String
  required_gate_count : Int
  passed_gate_count : Int
  failed_gate_count : Int
  script_migration_failure_count : Int
  top_level_runner_failure_count : Int
  live_evidence_chain_failure_count : Int
  missing_runner_or_script_count : Int
  script_thinness_failure_count : Int
  evidence_chain_integrity_failure_count : Int
  evidence_chain_command_flow_failure_count : Int
  evidence_chain_artifact_intake_failure_count : Int
  evidence_chain_provider_composition_failure_count : Int
  evidence_chain_pcap_tshark_failure_count : Int
  execution_boundary_failure_count : Int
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
pub fn bottom_layer_acceptance_policy_report(
  suite : BottomLayerAcceptanceSuite,
) -> BottomLayerAcceptancePolicyReport {
  let passed_gate_count = count_passed_acceptance_gates(suite)
  let required_gate_count = required_acceptance_gate_count()
  {
    schema: bottom_layer_acceptance_policy_schema(),
    required_gate_count,
    passed_gate_count,
    failed_gate_count: required_gate_count - passed_gate_count,
    script_migration_failure_count: bool_count(!suite.script_migration.passes()),
    top_level_runner_failure_count: bool_count(
      !suite.top_level_runners.passes(),
    ),
    live_evidence_chain_failure_count: bool_count(
      !suite.live_evidence_chain.passes(),
    ),
    missing_runner_or_script_count: count_missing_runner_or_script_failures(
      suite,
    ),
    script_thinness_failure_count: count_script_thinness_failures(suite),
    evidence_chain_integrity_failure_count: count_evidence_chain_integrity_failures(
      suite,
    ),
    evidence_chain_command_flow_failure_count: suite.live_evidence_chain.command_flow_failure_count,
    evidence_chain_artifact_intake_failure_count: suite.live_evidence_chain.artifact_intake_failure_count,
    evidence_chain_provider_composition_failure_count: suite.live_evidence_chain.provider_composition_failure_count,
    evidence_chain_pcap_tshark_failure_count: suite.live_evidence_chain.pcap_tshark_gate_failure_count,
    execution_boundary_failure_count: count_execution_boundary_failures(suite),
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
pub fn BottomLayerAcceptancePolicyReport::passes(
  self : BottomLayerAcceptancePolicyReport,
) -> Bool {
  self.schema == bottom_layer_acceptance_policy_schema() &&
  self.required_gate_count == 3 &&
  self.passed_gate_count == self.required_gate_count &&
  self.failed_gate_count == 0 &&
  self.script_migration_failure_count == 0 &&
  self.top_level_runner_failure_count == 0 &&
  self.live_evidence_chain_failure_count == 0 &&
  self.missing_runner_or_script_count == 0 &&
  self.script_thinness_failure_count == 0 &&
  self.evidence_chain_integrity_failure_count == 0 &&
  self.evidence_chain_command_flow_failure_count == 0 &&
  self.evidence_chain_artifact_intake_failure_count == 0 &&
  self.evidence_chain_provider_composition_failure_count == 0 &&
  self.evidence_chain_pcap_tshark_failure_count == 0 &&
  self.execution_boundary_failure_count == 0 &&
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
fn required_acceptance_gate_count() -> Int {
  3
}

///|
fn count_passed_acceptance_gates(suite : BottomLayerAcceptanceSuite) -> Int {
  bool_count(suite.script_migration.passes()) +
  bool_count(suite.top_level_runners.passes()) +
  bool_count(suite.live_evidence_chain.passes())
}

///|
fn count_missing_runner_or_script_failures(
  suite : BottomLayerAcceptanceSuite,
) -> Int {
  suite.script_migration.missing_required_script_count +
  suite.script_migration.missing_top_level_runner_count +
  suite.top_level_runners.missing_runner_count +
  suite.top_level_runners.duplicate_runner_count +
  suite.top_level_runners.unexpected_runner_count
}

///|
fn count_script_thinness_failures(suite : BottomLayerAcceptanceSuite) -> Int {
  suite.script_migration.missing_moonbit_owner_count +
  suite.script_migration.forbidden_script_oracle_count +
  suite.script_migration.empty_residual_count +
  suite.script_migration.accepted_assurance_claim_emission_count
}

///|
fn count_evidence_chain_integrity_failures(
  suite : BottomLayerAcceptanceSuite,
) -> Int {
  suite.top_level_runners.summary_policy_failure_count +
  suite.top_level_runners.stdout_policy_failure_count +
  suite.top_level_runners.file_fact_policy_failure_count +
  suite.live_evidence_chain.failed_stage_count +
  suite.live_evidence_chain.complete_status_failure_count +
  suite.live_evidence_chain.evidence_link_failure_count +
  suite.live_evidence_chain.target_coverage_failure_count +
  suite.live_evidence_chain.command_flow_failure_count +
  suite.live_evidence_chain.artifact_intake_failure_count +
  suite.live_evidence_chain.provider_composition_failure_count +
  suite.live_evidence_chain.pcap_tshark_gate_failure_count +
  suite.live_evidence_chain.operator_delegation_failure_count +
  suite.live_evidence_chain.live_verified_failure_count
}

///|
fn count_execution_boundary_failures(suite : BottomLayerAcceptanceSuite) -> Int {
  bool_count(suite.script_migration.replaces_script_execution) +
  bool_count(suite.script_migration.replaces_file_reading) +
  bool_count(suite.script_migration.replaces_file_sha256) +
  bool_count(suite.script_migration.replaces_external_tooling) +
  bool_count(suite.script_migration.live_io_evidence) +
  bool_count(suite.top_level_runners.replaces_shell_execution) +
  bool_count(suite.top_level_runners.replaces_stdout_file_reading) +
  bool_count(suite.top_level_runners.replaces_file_reading) +
  bool_count(suite.top_level_runners.replaces_file_sha256) +
  bool_count(suite.top_level_runners.live_io_evidence) +
  suite.live_evidence_chain.execution_boundary_failure_count +
  bool_count(suite.live_evidence_chain.replaces_shell_execution) +
  bool_count(suite.live_evidence_chain.replaces_file_reading) +
  bool_count(suite.live_evidence_chain.replaces_file_sha256) +
  bool_count(suite.live_evidence_chain.replaces_cross_file_digest) +
  bool_count(suite.live_evidence_chain.replaces_stdout_pass_tokens) +
  bool_count(suite.live_evidence_chain.replaces_tshark_oracle) +
  bool_count(suite.live_evidence_chain.live_io_evidence)
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}
