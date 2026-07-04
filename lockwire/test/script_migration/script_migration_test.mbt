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

///|
test "thin runner summary policy accepts native no-live readiness summary" {
  let report = thin_runner_summary_policy_report_from_json(thin_runner_json())
  assert_true(report.passes())
  assert_eq(report.schema, thin_runner_summary_policy_schema())
  assert_eq(report.runner, "run-native")
  assert_eq(report.profile, "readiness")
  assert_eq(report.status, "passed")
  assert_eq(report.command_count, 1)
  assert_eq(report.artifact_count, 1)
  assert_eq(report.present_artifact_count, 1)
  assert_eq(report.live_command_count, 0)
  assert_eq(report.live_device_command_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "thin runner summary policy accepts linux and stm32 runner profiles" {
  let linux = thin_runner_summary_policy_report_from_json(
    thin_runner_json(runner="run-linux", profile="target-handoff"),
  )
  let stm32 = thin_runner_summary_policy_report_from_json(
    thin_runner_json(
      runner="run-stm32",
      profile="threadx-board-handoff",
      device_live=true,
    ),
    requirement={
      ..thin_runner_summary_default_requirement(),
      require_no_live_command: false,
    },
  )
  assert_true(linux.passes())
  assert_true(stm32.passes())
  assert_eq(stm32.live_device_command_count, 1)
}

///|
test "thin runner summary policy rejects oracle and live evidence claims" {
  let oracle = thin_runner_summary_policy_report_from_json(
    thin_runner_json(adds_oracle=true),
  )
  let live_claim = thin_runner_summary_policy_report_from_json(
    thin_runner_json(live_claim=true),
  )
  assert_true(!oracle.passes())
  assert_eq(oracle.boundary_policy_failure_count, 1)
  assert_true(!live_claim.passes())
  assert_eq(live_claim.boundary_policy_failure_count, 1)
}

///|
test "thin runner summary policy rejects live command in no-live requirement" {
  let report = thin_runner_summary_policy_report_from_json(
    thin_runner_json(command_live=true),
  )
  assert_true(!report.passes())
  assert_eq(report.live_command_count, 1)
  assert_eq(report.command_shape_failure_count, 1)
}

///|
test "thin runner summary policy rejects runner profile drift" {
  let report = thin_runner_summary_policy_report_from_json(
    thin_runner_json(runner="run-linux", profile="readiness"),
  )
  assert_true(!report.passes())
  assert_eq(report.schema_error_count, 1)
}

///|
test "thin runner summary policy rejects failed summary when passed required" {
  let report = thin_runner_summary_policy_report_from_json(
    thin_runner_json(status="failed", error="operator evidence missing"),
  )
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
}

///|
test "thin runner summary policy rejects missing artifact presence" {
  let report = thin_runner_summary_policy_report_from_json(
    thin_runner_json(artifact_present=false),
  )
  assert_true(!report.passes())
  assert_eq(report.present_artifact_count, 0)
  assert_eq(report.artifact_shape_failure_count, 1)
}

///|
fn thin_runner_json(
  runner? : String = "run-native",
  profile? : String = "readiness",
  status? : String = "passed",
  script_boundary? : String = "execute-and-collect",
  adds_oracle? : Bool = false,
  live_claim? : Bool = false,
  command_live? : Bool = false,
  device_live? : Bool = false,
  artifact_present? : Bool = true,
  error? : String = "",
) -> String {
  "{" +
  "\"schema\":\"lockwire.thin-runner.v1\"," +
  "\"runner\":\"\{runner}\"," +
  "\"profile\":\"\{profile}\"," +
  "\"script_boundary\":\"\{script_boundary}\"," +
  "\"adds_correctness_oracle\":\{json_bool(adds_oracle)}," +
  "\"live_evidence_claim\":\{json_bool(live_claim)}," +
  "\"workspace_root\":\"C:/repo/Isochronon\"," +
  "\"out_dir\":\"_build/thin-runner\"," +
  "\"status\":\"\{status}\"," +
  "\"error\":\"\{error}\"," +
  "\"commands\":[\{thin_runner_command_json(command_live~, device_live~)}]," +
  "\"artifacts\":[\{thin_runner_artifact_json(artifact_present~)}]" +
  "}"
}

///|
fn thin_runner_command_json(
  command_live? : Bool = false,
  device_live? : Bool = false,
) -> String {
  "{" +
  "\"name\":\"native readiness gate\"," +
  "\"exit_code\":0," +
  "\"may_open_nic_when_run\":\{json_bool(command_live)}," +
  "\"may_open_device_when_run\":\{json_bool(device_live)}," +
  "\"args\":[\"-ExecutionPolicy\",\"Bypass\"]," +
  "\"stdout_path\":\"_build/stdout.txt\"," +
  "\"stdout_bytes\":12," +
  "\"stdout_sha256\":\"sha\"," +
  "\"stderr_path\":\"_build/stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha\"" +
  "}"
}

///|
fn thin_runner_artifact_json(artifact_present? : Bool = true) -> String {
  "{" +
  "\"label\":\"native readiness summary\"," +
  "\"path\":\"_build/readiness-summary.json\"," +
  "\"present\":\{json_bool(artifact_present)}," +
  "\"bytes\":64," +
  "\"sha256\":\"sha\"" +
  "}"
}

///|
fn json_bool(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
