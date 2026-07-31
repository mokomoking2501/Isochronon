///|
test "bottom-layer live evidence chain policy accepts complete intake fixture" {
  let report = bottom_layer_live_evidence_chain_policy_report(complete_chain())
  assert_true(report.passes())
  assert_eq(report.schema, bottom_layer_live_evidence_chain_policy_schema())
  assert_eq(report.required_stage_count, 5)
  assert_eq(report.passed_stage_count, 5)
  assert_eq(report.failed_stage_count, 0)
  assert_eq(report.complete_status_failure_count, 0)
  assert_eq(report.evidence_link_failure_count, 0)
  assert_eq(report.target_coverage_failure_count, 0)
  assert_eq(report.command_flow_failure_count, 0)
  assert_eq(report.artifact_intake_failure_count, 0)
  assert_eq(report.provider_composition_failure_count, 0)
  assert_eq(report.pcap_tshark_gate_failure_count, 0)
  assert_eq(report.execution_boundary_failure_count, 0)
  assert_eq(report.operator_delegation_failure_count, 0)
  assert_eq(report.live_verified_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_cross_file_digest)
  assert_true(!report.replaces_stdout_pass_tokens)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer live evidence chain policy rejects failed stage report" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    completion: { ..chain.completion, parse_error_count: 1 },
  })
  assert_true(!report.passes())
  assert_eq(report.passed_stage_count, 4)
  assert_eq(report.failed_stage_count, 1)
}

///|
test "bottom-layer live evidence chain policy rejects status alignment drift" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    closeout: {
      ..chain.closeout,
      transcript_status: "pending-operator-evidence",
    },
  })
  assert_true(!report.passes())
  assert_true(report.complete_status_failure_count > 0)
}

///|
test "bottom-layer live evidence chain policy rejects missing evidence link" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    request: { ..chain.request, verification_kit_present: false },
  })
  assert_true(!report.passes())
  assert_eq(report.evidence_link_failure_count, 1)
}

///|
test "bottom-layer live evidence chain policy rejects target coverage gap" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    completion: {
      ..chain.completion,
      passed_target_count: 2,
      missing_target_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_true(report.target_coverage_failure_count > 0)
}

///|
test "bottom-layer live evidence chain policy rejects command flow drift" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    transcript: { ..chain.transcript, executed_slot_count: 9 },
  })
  assert_true(!report.passes())
  assert_eq(report.command_flow_failure_count, 1)
}

///|
test "bottom-layer live evidence chain policy rejects artifact intake drift" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    transcript: { ..chain.transcript, produced_artifact_count: 2 },
  })
  assert_true(!report.passes())
  assert_eq(report.artifact_intake_failure_count, 1)
}

///|
test "bottom-layer live evidence chain policy rejects provider composition drift" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    verification_kit: {
      ..chain.verification_kit,
      provider_manifest_provider_count: 1,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.provider_composition_failure_count, 1)
}

///|
test "bottom-layer live evidence chain policy rejects missing pcap tshark gate" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    completion: {
      ..chain.completion,
      policy_requires_pcap_tshark_checks: false,
    },
  })
  assert_true(!report.passes())
  assert_eq(report.pcap_tshark_gate_failure_count, 1)
}

///|
test "bottom-layer live evidence chain policy rejects current live execution" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    request: { ..chain.request, executes_live_io: true },
  })
  assert_true(!report.passes())
  assert_eq(report.execution_boundary_failure_count, 1)
}

///|
test "bottom-layer live evidence chain policy rejects missing operator delegation" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    closeout: { ..chain.closeout, live_execution_delegated_to_operator: false },
  })
  assert_true(!report.passes())
  assert_eq(report.operator_delegation_failure_count, 1)
}

///|
test "bottom-layer live evidence chain policy rejects unverified live evidence" {
  let chain = complete_chain()
  let report = bottom_layer_live_evidence_chain_policy_report({
    ..chain,
    completion: { ..chain.completion, live_evidence_verified: false },
  })
  assert_true(!report.passes())
  assert_eq(report.live_verified_failure_count, 1)
}

///|
fn complete_chain() -> BottomLayerLiveEvidenceChain {
  {
    verification_kit: passing_verification_kit_report(),
    request: passing_request_report(),
    transcript: passing_transcript_report(),
    completion: passing_completion_report(),
    closeout: passing_closeout_report(),
  }
}

///|
fn passing_verification_kit_report() -> @kit.BottomLayerVerificationKitPolicyReport {
  {
    schema: @kit.bottom_layer_verification_kit_policy_schema(),
    status: "verification-kit-ready",
    provider_filter: "all",
    target: "bottom-layer",
    command_count: 4,
    artifact_count: 3,
    blocked_live_evidence_count: 5,
    provider_live_cli_migration_count: 2,
    executes_live_io: false,
    may_open_device_now: false,
    live_evidence_present: false,
    multitarget_suite_status: "handoff-suite-ready",
    multitarget_suite_target_count: 3,
    provider_manifest_status: "provider-composition-ready",
    provider_manifest_provider_count: 3,
    provider_manifest_capability_count: 3,
    provider_manifest_evidence_slot_count: 3,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    composition_boundary_failure_count: 0,
    multitarget_policy_failure_count: 0,
    provider_manifest_policy_failure_count: 0,
    command_shape_failure_count: 0,
    blocked_live_evidence_failure_count: 0,
    provider_live_cli_migration_failure_count: 0,
    artifact_shape_failure_count: 0,
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_stdout_pass_tokens: false,
    live_io_evidence: false,
  }
}

///|
fn passing_request_report() -> @request.BottomLayerLiveRequestPolicyReport {
  {
    schema: @request.bottom_layer_live_request_policy_schema(),
    status: "request-ready",
    target_count: 3,
    command_count: 10,
    artifact_count: 2,
    live_command_count: 3,
    executes_live_io: false,
    may_open_device_now: false,
    live_execution_delegated_to_operator: true,
    verification_kit_present: true,
    windows_command_count: 4,
    linux_command_count: 3,
    stm32_threadx_command_count: 3,
    completion_command_count: 1,
    schema_error_count: 0,
    no_live_policy_failure_count: 0,
    verification_kit_policy_failure_count: 0,
    target_policy_failure_count: 0,
    command_shape_failure_count: 0,
    completion_command_failure_count: 0,
    artifact_shape_failure_count: 0,
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_request_digest: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
fn passing_transcript_report() -> @transcript.BottomLayerLiveTranscriptPolicyReport {
  {
    schema: @transcript.bottom_layer_live_transcript_policy_schema(),
    status: "complete-transcript",
    command_slot_count: 10,
    artifact_count: 2,
    executed_slot_count: 10,
    live_expected_slot_count: 3,
    request_present: true,
    expected_artifact_count: 3,
    produced_artifact_count: 3,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    request_policy_failure_count: 0,
    slot_shape_failure_count: 0,
    pending_template_policy_failure_count: 0,
    complete_transcript_policy_failure_count: 0,
    artifact_shape_failure_count: 0,
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_request_digest: false,
    replaces_stdout_pass_tokens: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
fn passing_completion_report() -> @completion.BottomLayerLiveCompletionPolicyReport {
  {
    schema: @completion.bottom_layer_live_completion_policy_schema(),
    completion_status: "complete",
    target_count: 3,
    command_count: 4,
    artifact_count: 5,
    executes_live_io: false,
    may_open_device_now: false,
    live_evidence_required: true,
    live_evidence_verified: true,
    verification_kit_present: true,
    verification_kit_status: "verification-kit-ready",
    passed_target_count: 3,
    missing_target_count: 0,
    failed_target_count: 0,
    not_checked_target_count: 0,
    missing_or_blocked_count: 0,
    policy_requires_pcap_artifact_checks: true,
    policy_requires_pcap_tshark_checks: true,
    policy_requires_windows_npcap_live: true,
    policy_requires_linux_raw_live: true,
    policy_requires_stm32_threadx_board: true,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    policy_shape_failure_count: 0,
    verification_kit_policy_failure_count: 0,
    target_policy_failure_count: 0,
    command_shape_failure_count: 0,
    artifact_shape_failure_count: 0,
    pcap_policy_failure_count: 0,
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
fn passing_closeout_report() -> @closeout.BottomLayerLiveIntakeCloseoutPolicyReport {
  {
    schema: @closeout.bottom_layer_live_intake_closeout_policy_schema(),
    closeout_status: "complete",
    command_count: 2,
    artifact_count: 3,
    executes_live_io: false,
    may_open_device_now: false,
    live_execution_delegated_to_operator: true,
    live_evidence_verified: true,
    transcript_present: true,
    transcript_status: "complete-transcript",
    completion_present: true,
    completion_status: "complete",
    transcript_check_exit_code: 0,
    completion_check_exit_code: 0,
    completion_summary_path_matches_request: true,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    transcript_policy_failure_count: 0,
    completion_policy_failure_count: 0,
    alignment_policy_failure_count: 0,
    command_shape_failure_count: 0,
    artifact_shape_failure_count: 0,
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_stdout_pass_tokens: false,
    live_io_evidence: false,
  }
}
