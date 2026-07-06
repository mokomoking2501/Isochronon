///|
/// Project-level operator handoff report policy.
///
/// This package verifies runner-supplied facts for the bottom-layer operator
/// acceptance artifact declared by `isoproject/plan` and attached by
/// `isoproject/commissioning`. It does not read files, compute SHA256, execute
/// scripts, run provider commands, open NICs, or invoke TShark.

///|
pub fn operator_handoff_report_policy_schema() -> String {
  "isoproject.operator-handoff-report-policy.v1"
}

///|
pub(all) struct OperatorHandoffArtifactFact {
  label : String
  route : String
  schema : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct OperatorHandoffReportFacts {
  artifact_fact : OperatorHandoffArtifactFact
  stdout_lines : Array[String]
} derive(Eq, Debug)

///|
pub(all) struct OperatorHandoffReportEvidence {
  run_plan : @plan.RunTestPlan
  commissioning_report : @commissioning.CommissioningReport
  operator_acceptance : @operator.BottomLayerOperatorAcceptancePolicyReport
  facts : OperatorHandoffReportFacts
} derive(Eq, Debug)

///|
pub(all) struct OperatorHandoffReportPolicyReport {
  schema : String
  project_id : String
  plan_id : String
  plan_operator_artifact_count : Int
  commissioning_operator_slot_count : Int
  operator_acceptance_passed : Bool
  commissioning_operator_acceptance_passed : Bool
  operator_acceptance_failure_count : Int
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
  plan_artifact_declared : Bool
  artifact_fact_passed : Bool
  stdout_fact_passed : Bool
  execution_boundary_failure_count : Int
  live_evidence_claim_count : Int
  replaces_script_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_external_tooling : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn operator_handoff_report_policy_report(
  evidence : OperatorHandoffReportEvidence,
) -> OperatorHandoffReportPolicyReport {
  let artifact_count = evidence.run_plan.bottom_layer_operator_artifact_count
  let commissioning_passed = evidence.commissioning_report.passes_operator_handoff_acceptance()
  {
    schema: operator_handoff_report_policy_schema(),
    project_id: evidence.run_plan.project_id,
    plan_id: evidence.run_plan.plan_id,
    plan_operator_artifact_count: artifact_count,
    commissioning_operator_slot_count: count_operator_acceptance_slots(
      evidence.commissioning_report,
    ),
    operator_acceptance_passed: evidence.operator_acceptance.passes(),
    commissioning_operator_acceptance_passed: commissioning_passed,
    operator_acceptance_failure_count: operator_acceptance_failure_count(
      evidence.operator_acceptance,
    ),
    bottom_layer_script_migration_failure_count: evidence.operator_acceptance.bottom_layer_script_migration_failure_count,
    bottom_layer_runner_failure_count: evidence.operator_acceptance.bottom_layer_runner_failure_count,
    bottom_layer_live_chain_failure_count: evidence.operator_acceptance.bottom_layer_live_chain_failure_count,
    bottom_layer_chain_command_flow_failure_count: evidence.operator_acceptance.bottom_layer_chain_command_flow_failure_count,
    bottom_layer_chain_artifact_intake_failure_count: evidence.operator_acceptance.bottom_layer_chain_artifact_intake_failure_count,
    bottom_layer_chain_provider_composition_failure_count: evidence.operator_acceptance.bottom_layer_chain_provider_composition_failure_count,
    bottom_layer_chain_pcap_tshark_failure_count: evidence.operator_acceptance.bottom_layer_chain_pcap_tshark_failure_count,
    provider_operator_package_failure_count: evidence.operator_acceptance.provider_operator_package_failure_count,
    provider_catalog_failure_count: evidence.operator_acceptance.provider_catalog_failure_count,
    provider_handoff_failure_count: evidence.operator_acceptance.provider_handoff_failure_count,
    provider_cli_coverage_failure_count: evidence.operator_acceptance.provider_cli_coverage_failure_count,
    plan_artifact_declared: artifact_count > 0,
    artifact_fact_passed: operator_handoff_artifact_fact_passes(
      evidence.facts.artifact_fact,
    ),
    stdout_fact_passed: operator_handoff_stdout_fact_passes(evidence),
    execution_boundary_failure_count: operator_handoff_execution_boundary_failures(
      evidence,
    ),
    live_evidence_claim_count: operator_handoff_live_evidence_claims(evidence),
    replaces_script_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_external_tooling: false,
    live_io_evidence: false,
  }
}

///|
pub fn OperatorHandoffReportPolicyReport::passes(
  self : OperatorHandoffReportPolicyReport,
) -> Bool {
  self.schema == operator_handoff_report_policy_schema() &&
  self.project_id != "" &&
  self.plan_id != "" &&
  self.plan_operator_artifact_count > 0 &&
  self.commissioning_operator_slot_count == 1 &&
  self.operator_acceptance_passed &&
  self.commissioning_operator_acceptance_passed &&
  self.operator_acceptance_failure_count == 0 &&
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
  self.plan_artifact_declared &&
  self.artifact_fact_passed &&
  self.stdout_fact_passed &&
  self.execution_boundary_failure_count == 0 &&
  self.live_evidence_claim_count == 0 &&
  !self.replaces_script_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_external_tooling &&
  !self.live_io_evidence
}

///|
fn operator_handoff_artifact_fact_passes(
  fact : OperatorHandoffArtifactFact,
) -> Bool {
  fact.label == "bottom-layer operator acceptance report" &&
  fact.route == "bottom-layer.operator-acceptance" &&
  fact.schema == @operator.bottom_layer_operator_acceptance_policy_schema() &&
  fact.present &&
  fact.bytes > 0 &&
  fact.sha256 != ""
}

///|
pub fn operator_handoff_report_required_stdout_lines(
  evidence : OperatorHandoffReportEvidence,
) -> Array[String] {
  [
    "operator_handoff_report=PASS",
    "project_id=\{evidence.run_plan.project_id}",
    "plan_id=\{evidence.run_plan.plan_id}",
    "operator_acceptance_schema=\{evidence.operator_acceptance.schema}",
    "operator_acceptance_passed=\{bool_text(evidence.operator_acceptance.passes())}",
    "operator_acceptance_failure_count=\{operator_acceptance_failure_count(evidence.operator_acceptance)}",
    "bottom_layer_chain_command_flow_failure_count=\{evidence.operator_acceptance.bottom_layer_chain_command_flow_failure_count}",
    "bottom_layer_chain_artifact_intake_failure_count=\{evidence.operator_acceptance.bottom_layer_chain_artifact_intake_failure_count}",
    "bottom_layer_chain_provider_composition_failure_count=\{evidence.operator_acceptance.bottom_layer_chain_provider_composition_failure_count}",
    "bottom_layer_chain_pcap_tshark_failure_count=\{evidence.operator_acceptance.bottom_layer_chain_pcap_tshark_failure_count}",
    "bottom_layer_operator_artifact_count=\{evidence.run_plan.bottom_layer_operator_artifact_count}",
    "live_io_evidence=false",
  ]
}

///|
fn operator_handoff_stdout_fact_passes(
  evidence : OperatorHandoffReportEvidence,
) -> Bool {
  stdout_lines_match_required_set(
    evidence.facts.stdout_lines,
    operator_handoff_report_required_stdout_lines(evidence),
  ) &&
  evidence.operator_acceptance.passes()
}

///|
fn operator_handoff_execution_boundary_failures(
  evidence : OperatorHandoffReportEvidence,
) -> Int {
  bool_count(!evidence.run_plan.passes_offline_boundary()) +
  bool_count(evidence.operator_acceptance.replaces_script_execution) +
  bool_count(evidence.operator_acceptance.replaces_file_reading) +
  bool_count(evidence.operator_acceptance.replaces_file_sha256) +
  bool_count(evidence.operator_acceptance.replaces_external_tooling) +
  bool_count(evidence.operator_acceptance.replaces_cross_file_digest) +
  bool_count(evidence.operator_acceptance.replaces_stdout_pass_tokens) +
  bool_count(evidence.operator_acceptance.replaces_tshark_oracle) +
  bool_count(evidence.commissioning_report.live_execution_attempted) +
  bool_count(evidence.commissioning_report.pcap_tshark_evidence) +
  bool_count(evidence.commissioning_report.device_interop_evidence) +
  bool_count(evidence.commissioning_report.certification_evidence)
}

///|
fn operator_handoff_live_evidence_claims(
  evidence : OperatorHandoffReportEvidence,
) -> Int {
  bool_count(evidence.operator_acceptance.live_io_evidence) +
  bool_count(evidence.commissioning_report.live_execution_attempted) +
  bool_count(evidence.commissioning_report.pcap_tshark_evidence) +
  bool_count(evidence.commissioning_report.device_interop_evidence) +
  bool_count(evidence.commissioning_report.certification_evidence)
}

///|
fn operator_acceptance_failure_count(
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
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
fn count_operator_acceptance_slots(
  report : @commissioning.CommissioningReport,
) -> Int {
  let mut count = 0
  for slot in report.evidence_slots {
    if slot.kind == @commissioning.BottomLayerOperatorAcceptanceEvidence {
      count += 1
    }
  }
  count
}

///|
fn contains_line(lines : ArrayView[String], line : String) -> Bool {
  lines.any(fn(item) { item == line })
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
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}
