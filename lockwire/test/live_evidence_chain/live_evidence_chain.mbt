///|
/// Suite-level policy for bottom-layer live evidence intake.
///
/// The stage packages still own their own JSON, stdout-marker, digest-fact, and
/// file-fact contracts. This package only checks that a complete operator
/// intake chain is assembled from passing stage reports with matching statuses
/// and target coverage.

///|
pub fn bottom_layer_live_evidence_chain_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-chain.v1"
}

///|
pub(all) struct BottomLayerLiveEvidenceChain {
  verification_kit : @kit.BottomLayerVerificationKitPolicyReport
  request : @request.BottomLayerLiveRequestPolicyReport
  transcript : @transcript.BottomLayerLiveTranscriptPolicyReport
  completion : @completion.BottomLayerLiveCompletionPolicyReport
  closeout : @closeout.BottomLayerLiveIntakeCloseoutPolicyReport
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveEvidenceChainPolicyReport {
  schema : String
  required_stage_count : Int
  passed_stage_count : Int
  failed_stage_count : Int
  complete_status_failure_count : Int
  evidence_link_failure_count : Int
  target_coverage_failure_count : Int
  command_flow_failure_count : Int
  artifact_intake_failure_count : Int
  provider_composition_failure_count : Int
  pcap_tshark_gate_failure_count : Int
  execution_boundary_failure_count : Int
  operator_delegation_failure_count : Int
  live_verified_failure_count : Int
  replaces_shell_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_cross_file_digest : Bool
  replaces_stdout_pass_tokens : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn bottom_layer_live_evidence_chain_policy_report(
  chain : BottomLayerLiveEvidenceChain,
) -> BottomLayerLiveEvidenceChainPolicyReport {
  let passed_stage_count = count_passed_chain_stages(chain)
  let required_stage_count = required_chain_stage_count()
  {
    schema: bottom_layer_live_evidence_chain_policy_schema(),
    required_stage_count,
    passed_stage_count,
    failed_stage_count: required_stage_count - passed_stage_count,
    complete_status_failure_count: count_complete_status_failures(chain),
    evidence_link_failure_count: count_evidence_link_failures(chain),
    target_coverage_failure_count: count_target_coverage_failures(chain),
    command_flow_failure_count: count_command_flow_failures(chain),
    artifact_intake_failure_count: count_artifact_intake_failures(chain),
    provider_composition_failure_count: count_provider_composition_failures(
      chain,
    ),
    pcap_tshark_gate_failure_count: count_pcap_tshark_gate_failures(chain),
    execution_boundary_failure_count: count_execution_boundary_failures(chain),
    operator_delegation_failure_count: count_operator_delegation_failures(chain),
    live_verified_failure_count: count_live_verified_failures(chain),
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_stdout_pass_tokens: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn BottomLayerLiveEvidenceChainPolicyReport::passes(
  self : BottomLayerLiveEvidenceChainPolicyReport,
) -> Bool {
  self.schema == bottom_layer_live_evidence_chain_policy_schema() &&
  self.required_stage_count == 5 &&
  self.passed_stage_count == self.required_stage_count &&
  self.failed_stage_count == 0 &&
  self.complete_status_failure_count == 0 &&
  self.evidence_link_failure_count == 0 &&
  self.target_coverage_failure_count == 0 &&
  self.command_flow_failure_count == 0 &&
  self.artifact_intake_failure_count == 0 &&
  self.provider_composition_failure_count == 0 &&
  self.pcap_tshark_gate_failure_count == 0 &&
  self.execution_boundary_failure_count == 0 &&
  self.operator_delegation_failure_count == 0 &&
  self.live_verified_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_cross_file_digest &&
  !self.replaces_stdout_pass_tokens &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
fn required_chain_stage_count() -> Int {
  5
}

///|
fn count_passed_chain_stages(chain : BottomLayerLiveEvidenceChain) -> Int {
  bool_count(chain.verification_kit.passes()) +
  bool_count(chain.request.passes()) +
  bool_count(chain.transcript.passes()) +
  bool_count(chain.completion.passes()) +
  bool_count(chain.closeout.passes())
}

///|
fn count_complete_status_failures(chain : BottomLayerLiveEvidenceChain) -> Int {
  bool_count(chain.verification_kit.status != "verification-kit-ready") +
  bool_count(chain.request.status != "request-ready") +
  bool_count(chain.transcript.status != "complete-transcript") +
  bool_count(chain.completion.completion_status != "complete") +
  bool_count(chain.closeout.closeout_status != "complete") +
  bool_count(chain.closeout.transcript_status != chain.transcript.status) +
  bool_count(
    chain.closeout.completion_status != chain.completion.completion_status,
  ) +
  bool_count(
    chain.completion.verification_kit_status != chain.verification_kit.status,
  )
}

///|
fn count_evidence_link_failures(chain : BottomLayerLiveEvidenceChain) -> Int {
  bool_count(!chain.request.verification_kit_present) +
  bool_count(!chain.transcript.request_present) +
  bool_count(!chain.completion.verification_kit_present) +
  bool_count(!chain.closeout.transcript_present) +
  bool_count(!chain.closeout.completion_present)
}

///|
fn count_target_coverage_failures(chain : BottomLayerLiveEvidenceChain) -> Int {
  bool_count(chain.verification_kit.multitarget_suite_target_count != 3) +
  bool_count(chain.request.target_count != 3) +
  bool_count(chain.request.windows_command_count == 0) +
  bool_count(chain.request.linux_command_count == 0) +
  bool_count(chain.request.stm32_threadx_command_count == 0) +
  bool_count(chain.transcript.command_slot_count != 10) +
  bool_count(chain.completion.target_count != 3) +
  bool_count(chain.completion.passed_target_count != 3) +
  bool_count(chain.completion.missing_target_count != 0) +
  bool_count(chain.completion.failed_target_count != 0) +
  bool_count(chain.completion.not_checked_target_count != 0)
}

///|
fn count_command_flow_failures(chain : BottomLayerLiveEvidenceChain) -> Int {
  bool_count(chain.verification_kit.command_count != 4) +
  bool_count(chain.request.command_count != 10) +
  bool_count(chain.request.live_command_count != 3) +
  bool_count(chain.transcript.command_slot_count != chain.request.command_count) +
  bool_count(
    chain.transcript.executed_slot_count != chain.request.command_count,
  ) +
  bool_count(
    chain.transcript.live_expected_slot_count !=
    chain.request.live_command_count,
  ) +
  bool_count(chain.completion.command_count != 4) +
  bool_count(chain.closeout.command_count != 2)
}

///|
fn count_artifact_intake_failures(chain : BottomLayerLiveEvidenceChain) -> Int {
  bool_count(chain.verification_kit.artifact_count != 3) +
  bool_count(chain.request.artifact_count != 2) +
  bool_count(chain.transcript.artifact_count != chain.request.artifact_count) +
  bool_count(chain.transcript.expected_artifact_count != 3) +
  bool_count(chain.transcript.produced_artifact_count != 3) +
  bool_count(chain.completion.artifact_count != 5) +
  bool_count(chain.closeout.artifact_count != 3)
}

///|
fn count_provider_composition_failures(
  chain : BottomLayerLiveEvidenceChain,
) -> Int {
  bool_count(chain.verification_kit.provider_manifest_provider_count < 2) +
  bool_count(chain.verification_kit.provider_manifest_capability_count < 1) +
  bool_count(
    chain.verification_kit.provider_manifest_evidence_slot_count !=
    chain.verification_kit.provider_manifest_capability_count,
  ) +
  bool_count(chain.verification_kit.blocked_live_evidence_count != 5) +
  bool_count(chain.verification_kit.provider_live_cli_migration_count != 2)
}

///|
fn count_pcap_tshark_gate_failures(chain : BottomLayerLiveEvidenceChain) -> Int {
  bool_count(!chain.completion.policy_requires_pcap_artifact_checks) +
  bool_count(!chain.completion.policy_requires_pcap_tshark_checks) +
  bool_count(chain.completion.pcap_policy_failure_count != 0)
}

///|
fn count_execution_boundary_failures(
  chain : BottomLayerLiveEvidenceChain,
) -> Int {
  bool_count(chain.verification_kit.executes_live_io) +
  bool_count(chain.verification_kit.may_open_device_now) +
  bool_count(chain.request.executes_live_io) +
  bool_count(chain.request.may_open_device_now) +
  bool_count(chain.completion.executes_live_io) +
  bool_count(chain.completion.may_open_device_now) +
  bool_count(chain.closeout.executes_live_io) +
  bool_count(chain.closeout.may_open_device_now)
}

///|
fn count_operator_delegation_failures(
  chain : BottomLayerLiveEvidenceChain,
) -> Int {
  bool_count(!chain.request.live_execution_delegated_to_operator) +
  bool_count(!chain.closeout.live_execution_delegated_to_operator)
}

///|
fn count_live_verified_failures(chain : BottomLayerLiveEvidenceChain) -> Int {
  bool_count(!chain.completion.live_evidence_required) +
  bool_count(!chain.completion.live_evidence_verified) +
  bool_count(!chain.closeout.live_evidence_verified)
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}
