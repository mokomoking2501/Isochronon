///|
test "D77 script migration ledger accepts thin wrapper boundary" {
  let report = d77_script_migration_report(d77_script_migration_descriptors())
  assert_true(report.passes())
  assert_eq(report.descriptor_count, 42)
  assert_eq(report.required_script_count, 42)
  assert_eq(report.top_level_runner_count, 3)
  assert_eq(report.missing_required_script_count, 0)
  assert_eq(report.missing_top_level_runner_count, 0)
  assert_eq(report.duplicate_script_count, 0)
  assert_eq(report.missing_moonbit_owner_count, 0)
  assert_eq(report.forbidden_script_oracle_count, 0)
  assert_eq(report.empty_residual_count, 0)
  assert_eq(report.live_evidence_claim_count, 0)
  assert_true(report.external_residual_count > 0)
  assert_true(!report.replaces_script_execution)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_external_tooling)
  assert_true(!report.live_io_evidence)
}

///|
test "D77 script migration ledger rejects missing required script" {
  let descriptors = Array::new()
  for descriptor in d77_script_migration_descriptors() {
    if descriptor.script_path !=
      "scripts/check-bottom-layer-live-evidence-intake-closeout.ps1" {
      descriptors.push(descriptor)
    }
  }
  let report = d77_script_migration_report(descriptors)
  assert_true(!report.passes())
  assert_eq(report.descriptor_count, 41)
  assert_eq(report.missing_required_script_count, 1)
}

///|
test "D77 script migration ledger requires three top-level runner scripts" {
  let descriptors = Array::new()
  for descriptor in d77_script_migration_descriptors() {
    if descriptor.script_path != "scripts/run-linux.ps1" {
      descriptors.push(descriptor)
    }
  }
  let report = d77_script_migration_report(descriptors)
  assert_true(!report.passes())
  assert_eq(report.top_level_runner_count, 2)
  assert_eq(report.missing_top_level_runner_count, 1)
}

///|
test "D77 script migration ledger rejects duplicate script ownership" {
  let descriptors = d77_script_migration_descriptors()
  descriptors.push(descriptors[0])
  let report = d77_script_migration_report(descriptors)
  assert_true(!report.passes())
  assert_eq(report.duplicate_script_count, 2)
}

///|
test "D77 script migration ledger rejects missing MoonBit oracle owner" {
  let descriptors = d77_script_migration_descriptors()
  descriptors[0] = {
    script_path: "scripts/check-provider-harness-handoff-manifest.ps1",
    role: Checker,
    moonbit_owner_package: "",
    moonbit_oracle_count: 0,
    residuals: [ReadFile, ComputeSha256],
    claims_live_evidence: false,
  }
  let report = d77_script_migration_report(descriptors)
  assert_true(!report.passes())
  assert_eq(report.missing_moonbit_owner_count, 1)
}

///|
test "D77 script migration ledger rejects correctness left in script" {
  let descriptors = d77_script_migration_descriptors()
  descriptors[0] = {
    script_path: "scripts/check-provider-harness-handoff-manifest.ps1",
    role: Checker,
    moonbit_owner_package: "fieldbus_core/provider_handoff_evidence",
    moonbit_oracle_count: 3,
    residuals: [ReadFile, CorrectnessOracle],
    claims_live_evidence: false,
  }
  let report = d77_script_migration_report(descriptors)
  assert_true(!report.passes())
  assert_eq(report.forbidden_script_oracle_count, 1)
}

///|
test "D77 script migration ledger rejects live evidence claim" {
  let descriptors = d77_script_migration_descriptors()
  descriptors[0] = {
    script_path: "scripts/check-provider-harness-handoff-manifest.ps1",
    role: Checker,
    moonbit_owner_package: "fieldbus_core/provider_handoff_evidence",
    moonbit_oracle_count: 3,
    residuals: [ReadFile, ComputeSha256],
    claims_live_evidence: true,
  }
  let report = d77_script_migration_report(descriptors)
  assert_true(!report.passes())
  assert_eq(report.live_evidence_claim_count, 1)
}

///|
test "D77 script migration ledger rejects script without residual execution role" {
  let descriptors = d77_script_migration_descriptors()
  descriptors[0] = {
    script_path: "scripts/check-provider-harness-handoff-manifest.ps1",
    role: Checker,
    moonbit_owner_package: "fieldbus_core/provider_handoff_evidence",
    moonbit_oracle_count: 3,
    residuals: [],
    claims_live_evidence: false,
  }
  let report = d77_script_migration_report(descriptors)
  assert_true(!report.passes())
  assert_eq(report.empty_residual_count, 1)
}
