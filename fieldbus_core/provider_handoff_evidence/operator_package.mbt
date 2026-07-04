///|
/// Provider harness operator package policy.
///
/// This policy binds the provider handoff manifest to the selected runner
/// chain. It proves the operator package contains both the catalog/handoff
/// inventory and a matching run-plan -> harness-exec evidence chain. It still
/// does not read files, hash files, run PowerShell, or execute provider CLIs.

///|
pub fn provider_harness_operator_package_schema() -> String {
  "fieldbus_core.provider-harness-operator-package.v1"
}

///|
pub(all) struct ProviderHarnessOperatorPackageEvidence {
  manifest_text : String
  manifest_digest_facts : ProviderHandoffManifestDigestFacts
  manifest_file_facts : ProviderHandoffManifestFileFacts
  runner_suite_evidence : ProviderHarnessRunnerSuiteEvidence
  live_cli_coverage : ProviderLiveCliCoverageReport
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessOperatorPackagePolicyReport {
  schema : String
  provider : String
  handoff_command : String
  target : String
  manifest_provider_count : Int
  manifest_handoff_count : Int
  manifest_policy_passed : Bool
  manifest_digest_fact_passed : Bool
  manifest_file_fact_passed : Bool
  runner_suite_passed : Bool
  live_cli_coverage_passed : Bool
  manifest_policy_failure_count : Int
  manifest_digest_fact_failure_count : Int
  manifest_file_fact_failure_count : Int
  runner_suite_failure_count : Int
  live_cli_coverage_provider_count : Int
  live_cli_coverage_handoff_count : Int
  live_cli_coverage_case_count : Int
  live_cli_ready_count : Int
  live_cli_blocked_provider_cli_unavailable_count : Int
  live_cli_coverage_failure_count : Int
  inventory_alignment_failure_count : Int
  provider_manifest_coverage_count : Int
  handoff_manifest_coverage_count : Int
  manifest_no_live_boundary_passed : Bool
  runner_execution_boundary_passed : Bool
  operator_package_failure_count : Int
  replaces_shell_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn provider_harness_operator_package_policy_report(
  evidence : ProviderHarnessOperatorPackageEvidence,
) -> ProviderHarnessOperatorPackagePolicyReport {
  let manifest = provider_handoff_manifest_policy_report_from_json(
    evidence.manifest_text,
  )
  let manifest_digest = provider_handoff_manifest_digest_fact_policy_report_from_json(
    evidence.manifest_text,
    evidence.manifest_digest_facts,
  )
  let manifest_file = provider_handoff_manifest_file_fact_policy_report_from_json(
    evidence.manifest_text,
    evidence.manifest_file_facts,
  )
  let runner = provider_harness_runner_suite_policy_report(
    evidence.runner_suite_evidence,
  )
  let coverage = evidence.live_cli_coverage
  let live_cli_coverage_failure_count = operator_package_live_cli_coverage_failures(
    coverage,
  )
  let inventory_alignment_failure_count = operator_package_inventory_alignment_failures(
    manifest, coverage,
  )
  let provider_manifest_coverage_count = operator_package_provider_coverage_count(
    evidence.manifest_text,
    runner.provider,
  )
  let handoff_manifest_coverage_count = operator_package_handoff_coverage_count(
    evidence.manifest_text,
    runner.provider,
    runner.handoff_command,
  )
  let manifest_no_live_boundary_passed = !manifest.executes_live_io &&
    !manifest.may_open_device_now &&
    !manifest.live_io_evidence
  let runner_execution_boundary_passed = runner.execution_boundary_failure_count ==
    0 &&
    !runner.live_io_evidence
  let manifest_policy_failure_count = operator_package_manifest_policy_failure_count(
    manifest,
  )
  let manifest_digest_fact_failure_count = operator_package_manifest_digest_fact_failure_count(
    manifest_digest,
  )
  let manifest_file_fact_failure_count = operator_package_manifest_file_fact_failure_count(
    manifest_file,
  )
  let runner_suite_failure_count = operator_package_runner_suite_failure_count(
    runner,
  )
  {
    schema: provider_harness_operator_package_schema(),
    provider: runner.provider,
    handoff_command: runner.handoff_command,
    target: runner.target,
    manifest_provider_count: manifest.provider_count,
    manifest_handoff_count: manifest.handoff_count,
    manifest_policy_passed: manifest.passes(),
    manifest_digest_fact_passed: manifest_digest.passes(),
    manifest_file_fact_passed: manifest_file.passes(),
    runner_suite_passed: runner.passes(),
    live_cli_coverage_passed: coverage.passes(),
    manifest_policy_failure_count,
    manifest_digest_fact_failure_count,
    manifest_file_fact_failure_count,
    runner_suite_failure_count,
    live_cli_coverage_provider_count: coverage.provider_count,
    live_cli_coverage_handoff_count: coverage.handoff_count,
    live_cli_coverage_case_count: coverage.case_count,
    live_cli_ready_count: coverage.live_command_ready_count,
    live_cli_blocked_provider_cli_unavailable_count: coverage.blocked_provider_cli_unavailable_count,
    live_cli_coverage_failure_count,
    inventory_alignment_failure_count,
    provider_manifest_coverage_count,
    handoff_manifest_coverage_count,
    manifest_no_live_boundary_passed,
    runner_execution_boundary_passed,
    operator_package_failure_count: manifest_policy_failure_count +
    manifest_digest_fact_failure_count +
    manifest_file_fact_failure_count +
    runner_suite_failure_count +
    live_cli_coverage_failure_count +
    inventory_alignment_failure_count +
    bool_count(provider_manifest_coverage_count < 1) +
    bool_count(handoff_manifest_coverage_count < 1) +
    bool_count(!manifest_no_live_boundary_passed) +
    bool_count(!runner_execution_boundary_passed),
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn ProviderHarnessOperatorPackagePolicyReport::passes(
  self : ProviderHarnessOperatorPackagePolicyReport,
) -> Bool {
  self.schema == provider_harness_operator_package_schema() &&
  self.provider != "" &&
  self.handoff_command != "" &&
  self.manifest_policy_passed &&
  self.manifest_digest_fact_passed &&
  self.manifest_file_fact_passed &&
  self.runner_suite_passed &&
  self.live_cli_coverage_passed &&
  self.manifest_policy_failure_count == 0 &&
  self.manifest_digest_fact_failure_count == 0 &&
  self.manifest_file_fact_failure_count == 0 &&
  self.runner_suite_failure_count == 0 &&
  self.live_cli_coverage_provider_count == 2 &&
  self.live_cli_coverage_handoff_count == 42 &&
  self.live_cli_coverage_case_count == 84 &&
  self.live_cli_ready_count == 68 &&
  self.live_cli_blocked_provider_cli_unavailable_count == 16 &&
  self.live_cli_coverage_failure_count == 0 &&
  self.inventory_alignment_failure_count == 0 &&
  self.provider_manifest_coverage_count >= 1 &&
  self.handoff_manifest_coverage_count >= 1 &&
  self.manifest_no_live_boundary_passed &&
  self.runner_execution_boundary_passed &&
  self.operator_package_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
fn operator_package_manifest_policy_failure_count(
  manifest : ProviderHandoffManifestPolicyReport,
) -> Int {
  bool_count(!manifest.passes()) +
  bool_count(manifest.schema != provider_handoff_manifest_schema()) +
  bool_count(manifest.status != "handoff-manifest-ready") +
  bool_count(manifest.provider_count != manifest.provider_array_count) +
  bool_count(manifest.handoff_count != manifest.handoff_array_count) +
  bool_count(manifest.handoff_count != manifest.evidence_slot_count) +
  bool_count(manifest.provider_name_coverage_count != 2) +
  manifest.provider_policy_failure_count +
  manifest.handoff_policy_failure_count +
  manifest.parse_error_count
}

///|
fn operator_package_manifest_digest_fact_failure_count(
  digest : ProviderHandoffManifestDigestFactPolicyReport,
) -> Int {
  bool_count(!digest.passes()) +
  digest.digest_source_shape_failure_count +
  digest.digest_source_mismatch_count +
  digest.cross_file_fact_mismatch_count +
  digest.parse_error_count
}

///|
fn operator_package_manifest_file_fact_failure_count(
  facts : ProviderHandoffManifestFileFactPolicyReport,
) -> Int {
  bool_count(!facts.passes()) +
  bool_count(facts.commands_text_line_count != 1) +
  facts.commands_text_file_fact_mismatch_count +
  facts.commands_text_line_mismatch_count +
  facts.command_stream_fact_mismatch_count +
  facts.stdout_line_mismatch_count +
  facts.artifact_file_fact_mismatch_count +
  facts.parse_error_count
}

///|
fn operator_package_runner_suite_failure_count(
  runner : ProviderHarnessRunnerSuitePolicyReport,
) -> Int {
  bool_count(!runner.passes()) +
  bool_count(!runner.run_plan_summary_passed) +
  bool_count(!runner.run_plan_file_fact_passed) +
  bool_count(!runner.run_plan_stdout_passed) +
  bool_count(!runner.exec_summary_passed) +
  bool_count(!runner.exec_file_fact_passed) +
  bool_count(!runner.exec_stdout_passed) +
  runner.provider_chain_mismatch_count +
  runner.status_chain_failure_count +
  runner.execution_boundary_failure_count +
  bool_count(runner.live_evidence_claim)
}

///|
fn operator_package_inventory_alignment_failures(
  manifest : ProviderHandoffManifestPolicyReport,
  coverage : ProviderLiveCliCoverageReport,
) -> Int {
  bool_count(manifest.provider_count != coverage.provider_count) +
  bool_count(manifest.handoff_count != coverage.handoff_count)
}

///|
fn operator_package_live_cli_coverage_failures(
  coverage : ProviderLiveCliCoverageReport,
) -> Int {
  bool_count(!coverage.passes()) +
  bool_count(coverage.case_count != 84) +
  bool_count(coverage.live_command_ready_count != 68) +
  bool_count(coverage.blocked_provider_cli_unavailable_count != 16) +
  coverage.unexpected_policy_failure_count +
  coverage.expected_block_failure_count +
  coverage.target_pair_failure_count +
  coverage.external_runner_failure_count +
  coverage.protocol_stack_dependency_failure_count +
  coverage.provider_harness_boundary_failure_count +
  coverage.live_evidence_claim_count
}

///|
fn operator_package_provider_coverage_count(
  manifest_text : String,
  provider : String,
) -> Int {
  if provider == "" {
    return 0
  }
  let parsed = @json.parse(manifest_text[:]) catch { _ => return 0 }
  let providers = operator_package_json_array_or_empty(parsed, "providers")
  let mut count = 0
  for item in providers {
    if operator_package_json_string_or_empty(item, "provider") == provider {
      count += 1
    }
  }
  count
}

///|
fn operator_package_handoff_coverage_count(
  manifest_text : String,
  provider : String,
  handoff_command : String,
) -> Int {
  if provider == "" || handoff_command == "" {
    return 0
  }
  let parsed = @json.parse(manifest_text[:]) catch { _ => return 0 }
  let handoffs = operator_package_json_array_or_empty(parsed, "handoffs")
  let mut count = 0
  for item in handoffs {
    if operator_package_json_string_or_empty(item, "provider") == provider &&
      operator_package_json_string_or_empty(item, "command") == handoff_command {
      count += 1
    }
  }
  count
}

///|
fn operator_package_json_array_or_empty(
  json : Json,
  field : String,
) -> Array[Json] {
  match (field, json) {
    ("providers", { "providers": Array(value), .. }) => value
    ("handoffs", { "handoffs": Array(value), .. }) => value
    _ => []
  }
}

///|
fn operator_package_json_string_or_empty(json : Json, field : String) -> String {
  match (field, json) {
    ("provider", { "provider": value, .. }) =>
      @json.from_json(value) catch {
        _ => ""
      }
    ("command", { "command": value, .. }) =>
      @json.from_json(value) catch {
        _ => ""
      }
    _ => ""
  }
}
