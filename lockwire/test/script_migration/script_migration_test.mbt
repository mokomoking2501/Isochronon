///|
test "D77 script migration ledger accepts thin wrapper boundary" {
  let report = d77_script_migration_report(d77_script_migration_descriptors())
  assert_true(report.passes())
  assert_eq(report.descriptor_count, 44)
  assert_eq(report.required_script_count, 44)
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
test "D77 script surface transition accepts current wrappers with retirement backlog" {
  let report = d77_script_surface_transition_report(
    d77_required_script_paths(),
    d77_script_migration_descriptors(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, d77_script_surface_transition_schema())
  assert_eq(report.supplied_script_count, 44)
  assert_eq(report.descriptor_count, 44)
  assert_eq(report.final_target_runner_count, 3)
  assert_eq(report.retained_top_level_runner_count, 3)
  assert_eq(report.transitional_wrapper_count, 41)
  assert_eq(report.retirement_backlog_count, 41)
  assert_eq(report.unexpected_script_count, 0)
  assert_eq(report.duplicate_script_fact_count, 0)
  assert_eq(report.missing_script_fact_count, 0)
  assert_eq(report.missing_descriptor_for_script_count, 0)
  assert_eq(report.missing_top_level_runner_count, 0)
  assert_eq(report.transitional_owner_failure_count, 0)
  assert_eq(report.transitional_oracle_failure_count, 0)
  assert_eq(report.live_evidence_claim_count, 0)
  assert_false(report.final_collapse_complete)
}

///|
test "D77 script surface transition rejects unknown script fact" {
  let paths = d77_required_script_paths()
  paths.push("scripts/check-hidden-oracle.ps1")
  let report = d77_script_surface_transition_report(
    paths,
    d77_script_migration_descriptors(),
  )
  assert_false(report.passes())
  assert_eq(report.unexpected_script_count, 1)
  assert_eq(report.missing_descriptor_for_script_count, 0)
}

///|
test "D77 script surface transition rejects missing script fact" {
  let paths = script_paths_without(
    "scripts/check-bottom-layer-live-evidence-request.ps1",
  )
  let report = d77_script_surface_transition_report(
    paths,
    d77_script_migration_descriptors(),
  )
  assert_false(report.passes())
  assert_eq(report.supplied_script_count, 43)
  assert_eq(report.missing_script_fact_count, 1)
}

///|
test "D77 script surface transition rejects duplicate script fact" {
  let paths = d77_required_script_paths()
  paths.push("scripts/run-native.ps1")
  let report = d77_script_surface_transition_report(
    paths,
    d77_script_migration_descriptors(),
  )
  assert_false(report.passes())
  assert_eq(report.duplicate_script_fact_count, 2)
  assert_eq(report.missing_script_fact_count, 1)
}

///|
test "D77 script surface transition rejects missing transitional owner" {
  let descriptors = d77_script_migration_descriptors()
  descriptors[5] = {
    ..descriptors[5],
    moonbit_owner_package: "",
    moonbit_oracle_count: 0,
  }
  let report = d77_script_surface_transition_report(
    d77_required_script_paths(),
    descriptors,
  )
  assert_false(report.passes())
  assert_eq(report.transitional_owner_failure_count, 1)
}

///|
test "D77 script surface transition rejects transitional correctness oracle" {
  let descriptors = d77_script_migration_descriptors()
  descriptors[5] = {
    ..descriptors[5],
    residuals: [ReadFile, CorrectnessOracle],
  }
  let report = d77_script_surface_transition_report(
    d77_required_script_paths(),
    descriptors,
  )
  assert_false(report.passes())
  assert_eq(report.transitional_oracle_failure_count, 1)
}

///|
test "D77 script surface transition rejects top-level runner role drift" {
  let descriptors = d77_script_migration_descriptors()
  descriptors[1] = { ..descriptors[1], role: Checker }
  let report = d77_script_surface_transition_report(
    d77_required_script_paths(),
    descriptors,
  )
  assert_false(report.passes())
  assert_eq(report.retained_top_level_runner_count, 2)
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
  assert_eq(report.descriptor_count, 43)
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
fn script_paths_without(path : String) -> Array[String] {
  let paths = Array::new()
  for script in d77_required_script_paths() {
    if script != path {
      paths.push(script)
    }
  }
  paths
}

///|
test "thin runner summary policy accepts native no-live readiness summary" {
  let report = thin_runner_summary_policy_report_from_json(thin_runner_json())
  assert_true(report.passes())
  assert_eq(report.schema, thin_runner_summary_policy_schema())
  assert_eq(report.runner, "run-native")
  assert_eq(report.profile, "readiness")
  assert_eq(report.status, "passed")
  assert_eq(report.command_count, 6)
  assert_eq(report.artifact_count, 6)
  assert_eq(report.present_artifact_count, 6)
  assert_eq(report.live_command_count, 0)
  assert_eq(report.live_device_command_count, 0)
  assert_eq(report.provider_cli_coverage_command_count, 1)
  assert_eq(report.provider_cli_coverage_artifact_count, 1)
  assert_eq(report.provider_cli_coverage_failure_count, 0)
  assert_eq(report.provider_harness_run_plan_command_count, 2)
  assert_eq(report.provider_harness_exec_command_count, 2)
  assert_eq(report.provider_harness_run_plan_artifact_count, 2)
  assert_eq(report.provider_harness_exec_artifact_count, 2)
  assert_eq(report.provider_harness_failure_count, 0)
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
  assert_eq(linux.provider_cli_coverage_command_count, 0)
  assert_eq(linux.provider_cli_coverage_artifact_count, 0)
  assert_eq(linux.provider_harness_run_plan_command_count, 0)
  assert_eq(linux.provider_harness_exec_command_count, 0)
  assert_eq(linux.provider_harness_run_plan_artifact_count, 0)
  assert_eq(linux.provider_harness_exec_artifact_count, 0)
  assert_eq(linux.provider_harness_failure_count, 0)
  assert_eq(stm32.provider_cli_coverage_command_count, 0)
  assert_eq(stm32.provider_cli_coverage_artifact_count, 0)
  assert_eq(stm32.provider_harness_run_plan_command_count, 0)
  assert_eq(stm32.provider_harness_exec_command_count, 0)
  assert_eq(stm32.provider_harness_run_plan_artifact_count, 0)
  assert_eq(stm32.provider_harness_exec_artifact_count, 0)
  assert_eq(stm32.provider_harness_failure_count, 0)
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
  assert_eq(report.present_artifact_count, 5)
  assert_eq(report.artifact_shape_failure_count, 1)
}

///|
test "thin runner summary policy rejects native summary without provider CLI coverage" {
  let report = thin_runner_summary_policy_report_from_json(
    thin_runner_json(provider_coverage=false),
  )
  assert_true(!report.passes())
  assert_eq(report.provider_cli_coverage_command_count, 0)
  assert_eq(report.provider_cli_coverage_artifact_count, 0)
  assert_eq(report.provider_cli_coverage_failure_count, 2)
}

///|
test "thin runner summary policy rejects native summary without provider harness handoff summaries" {
  let report = thin_runner_summary_policy_report_from_json(
    thin_runner_json(provider_harness=false),
  )
  assert_true(!report.passes())
  assert_eq(report.provider_harness_run_plan_command_count, 0)
  assert_eq(report.provider_harness_exec_command_count, 0)
  assert_eq(report.provider_harness_run_plan_artifact_count, 0)
  assert_eq(report.provider_harness_exec_artifact_count, 0)
  assert_eq(report.provider_harness_failure_count, 4)
}

///|
test "thin runner summary policy rejects duplicate provider harness handoff hiding missing provider" {
  let report = thin_runner_summary_policy_report_from_json(
    thin_runner_json(provider_harness_duplicate=true),
  )
  assert_true(!report.passes())
  assert_eq(report.provider_harness_run_plan_command_count, 2)
  assert_eq(report.provider_harness_exec_command_count, 2)
  assert_eq(report.provider_harness_run_plan_artifact_count, 2)
  assert_eq(report.provider_harness_exec_artifact_count, 2)
  assert_eq(report.provider_harness_failure_count, 2)
}

///|
test "thin runner summary stdout policy accepts native runner stdout" {
  let report = thin_runner_summary_stdout_policy_report_from_json(
    thin_runner_json(),
    thin_runner_stdout_lines(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, thin_runner_summary_stdout_policy_schema())
  assert_eq(report.summary_schema, thin_runner_summary_policy_schema())
  assert_eq(report.runner, "run-native")
  assert_eq(report.status, "passed")
  assert_eq(report.expected_line_count, 3)
  assert_eq(report.stdout_line_count, 3)
  assert_eq(report.missing_runner_line_count, 0)
  assert_eq(report.missing_status_line_count, 0)
  assert_eq(report.summary_path_line_mismatch_count, 0)
  assert_true(!report.replaces_stdout_file_reading)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "thin runner summary stdout policy accepts linux and stm32 stdout" {
  let linux = thin_runner_summary_stdout_policy_report_from_json(
    thin_runner_json(runner="run-linux", profile="target-handoff"),
    thin_runner_stdout_lines(runner="run-linux"),
  )
  let stm32 = thin_runner_summary_stdout_policy_report_from_json(
    thin_runner_json(runner="run-stm32", profile="threadx-board-handoff"),
    thin_runner_stdout_lines(runner="run-stm32"),
  )
  assert_true(linux.passes())
  assert_true(stm32.passes())
}

///|
test "thin runner summary stdout policy rejects runner line drift" {
  let report = thin_runner_summary_stdout_policy_report_from_json(
    thin_runner_json(),
    thin_runner_stdout_lines(runner="run-linux"),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_runner_line_count, 1)
}

///|
test "thin runner summary stdout policy rejects missing status line" {
  let report = thin_runner_summary_stdout_policy_report_from_json(
    thin_runner_json(),
    thin_runner_stdout_lines(include_status=false),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_status_line_count, 1)
}

///|
test "thin runner summary stdout policy rejects summary filename drift" {
  let report = thin_runner_summary_stdout_policy_report_from_json(
    thin_runner_json(),
    thin_runner_stdout_lines(summary_file="run-linux-summary.json"),
  )
  assert_true(!report.passes())
  assert_eq(report.summary_path_line_mismatch_count, 1)
}

///|
test "thin runner summary stdout policy rejects summary out dir drift" {
  let report = thin_runner_summary_stdout_policy_report_from_json(
    thin_runner_json(),
    thin_runner_stdout_lines(out_dir="_build/stale-runner"),
  )
  assert_true(!report.passes())
  assert_eq(report.summary_path_line_mismatch_count, 1)
}

///|
test "thin runner summary file fact policy accepts native runner facts" {
  let report = thin_runner_summary_file_fact_policy_report_from_json(
    thin_runner_json(),
    thin_runner_summary_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, thin_runner_summary_file_fact_policy_schema())
  assert_eq(report.summary_schema, thin_runner_summary_policy_schema())
  assert_eq(report.runner, "run-native")
  assert_eq(report.profile, "readiness")
  assert_eq(report.status, "passed")
  assert_eq(report.command_count, 6)
  assert_eq(report.expected_command_stream_fact_count, 12)
  assert_eq(report.command_stream_fact_count, 12)
  assert_eq(report.artifact_count, 6)
  assert_eq(report.artifact_fact_count, 6)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "thin runner summary file fact policy accepts linux and stm32 facts" {
  let linux = thin_runner_summary_file_fact_policy_report_from_json(
    thin_runner_json(
      runner="run-linux",
      profile="target-handoff",
      command_name="linux raw target handoff plan",
      artifact_label="linux raw target handoff plan",
      artifact_path="_build/linux-raw/link-readiness-handoff-target-plan.json",
    ),
    thin_runner_summary_file_facts(
      command_name="linux raw target handoff plan",
      artifact_label="linux raw target handoff plan",
      artifact_path="_build/linux-raw/link-readiness-handoff-target-plan.json",
    ),
  )
  let stm32 = thin_runner_summary_file_fact_policy_report_from_json(
    thin_runner_json(
      runner="run-stm32",
      profile="threadx-board-handoff",
      command_name="stm32 threadx board evidence handoff plan",
      artifact_label="stm32 threadx handoff plan",
      artifact_path="_build/threadx-board-evidence-handoff-plan.json",
      second_artifact=true,
    ),
    thin_runner_summary_file_facts(
      command_name="stm32 threadx board evidence handoff plan",
      artifact_label="stm32 threadx handoff plan",
      artifact_path="_build/threadx-board-evidence-handoff-plan.json",
      second_artifact=true,
    ),
  )
  assert_true(linux.passes())
  assert_true(stm32.passes())
  assert_eq(stm32.artifact_count, 2)
  assert_eq(stm32.artifact_fact_count, 2)
}

///|
test "thin runner summary file fact policy rejects stdout hash drift" {
  let report = thin_runner_summary_file_fact_policy_report_from_json(
    thin_runner_json(),
    thin_runner_summary_file_facts(stdout_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "thin runner summary file fact policy rejects stderr missing fact" {
  let report = thin_runner_summary_file_fact_policy_report_from_json(
    thin_runner_json(),
    thin_runner_summary_file_facts(stderr_present=false),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "thin runner summary file fact policy rejects missing stream fact" {
  let report = thin_runner_summary_file_fact_policy_report_from_json(
    thin_runner_json(),
    thin_runner_summary_file_facts(include_stderr_fact=false),
  )
  assert_true(!report.passes())
  assert_eq(report.command_stream_fact_count, 11)
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "thin runner summary file fact policy rejects artifact fact drift" {
  let report = thin_runner_summary_file_fact_policy_report_from_json(
    thin_runner_json(),
    thin_runner_summary_file_facts(
      artifact_path="_build/stale-readiness-summary.json",
      artifact_sha256="stale-sha",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "thin runner summary file fact policy rejects missing artifact fact" {
  let report = thin_runner_summary_file_fact_policy_report_from_json(
    thin_runner_json(),
    thin_runner_summary_file_facts(include_artifact_fact=false),
  )
  assert_true(!report.passes())
  assert_eq(report.artifact_fact_count, 5)
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "thin runner summary suite policy accepts three top-level runners" {
  let report = thin_runner_summary_suite_policy_report(
    thin_runner_summary_suite_evidence(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, thin_runner_summary_suite_policy_schema())
  assert_eq(report.evidence_count, 3)
  assert_eq(report.required_runner_count, 3)
  assert_eq(report.missing_runner_count, 0)
  assert_eq(report.duplicate_runner_count, 0)
  assert_eq(report.unexpected_runner_count, 0)
  assert_eq(report.summary_policy_failure_count, 0)
  assert_eq(report.stdout_policy_failure_count, 0)
  assert_eq(report.file_fact_policy_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_stdout_file_reading)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "thin runner summary suite policy rejects missing runner" {
  let report = thin_runner_summary_suite_policy_report([
    thin_runner_summary_evidence(),
    thin_runner_summary_evidence(
      runner="run-linux",
      profile="target-handoff",
      command_name="linux raw target handoff plan",
      artifact_label="linux raw target handoff plan",
      artifact_path="_build/linux-raw/link-readiness-handoff-target-plan.json",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.evidence_count, 2)
  assert_eq(report.missing_runner_count, 1)
}

///|
test "thin runner summary suite policy rejects duplicate runner" {
  let report = thin_runner_summary_suite_policy_report([
    thin_runner_summary_evidence(),
    thin_runner_summary_evidence(),
    thin_runner_summary_evidence(
      runner="run-linux",
      profile="target-handoff",
      command_name="linux raw target handoff plan",
      artifact_label="linux raw target handoff plan",
      artifact_path="_build/linux-raw/link-readiness-handoff-target-plan.json",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.duplicate_runner_count, 2)
  assert_eq(report.missing_runner_count, 1)
}

///|
test "thin runner summary suite policy rejects unexpected runner" {
  let report = thin_runner_summary_suite_policy_report([
    thin_runner_summary_evidence(),
    thin_runner_summary_evidence(
      runner="run-linux",
      profile="target-handoff",
      command_name="linux raw target handoff plan",
      artifact_label="linux raw target handoff plan",
      artifact_path="_build/linux-raw/link-readiness-handoff-target-plan.json",
    ),
    thin_runner_summary_evidence(
      runner="run-profinet",
      profile="target-handoff",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.unexpected_runner_count, 1)
  assert_eq(report.summary_policy_failure_count, 1)
}

///|
test "thin runner summary suite policy rejects summary policy failure" {
  let native = thin_runner_summary_evidence()
  let report = thin_runner_summary_suite_policy_report([
    { ..native, summary_json: thin_runner_json(adds_oracle=true) },
    thin_runner_summary_evidence(
      runner="run-linux",
      profile="target-handoff",
      command_name="linux raw target handoff plan",
      artifact_label="linux raw target handoff plan",
      artifact_path="_build/linux-raw/link-readiness-handoff-target-plan.json",
    ),
    thin_runner_summary_evidence(
      runner="run-stm32",
      profile="threadx-board-handoff",
      command_name="stm32 threadx board evidence handoff plan",
      artifact_label="stm32 threadx handoff plan",
      artifact_path="_build/threadx-board-evidence-handoff-plan.json",
      second_artifact=true,
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.summary_policy_failure_count, 1)
  assert_eq(report.stdout_policy_failure_count, 0)
  assert_eq(report.file_fact_policy_failure_count, 0)
}

///|
test "thin runner summary suite policy rejects stdout policy failure" {
  let native = thin_runner_summary_evidence()
  let report = thin_runner_summary_suite_policy_report([
    { ..native, stdout_lines: thin_runner_stdout_lines(include_status=false) },
    thin_runner_summary_evidence(
      runner="run-linux",
      profile="target-handoff",
      command_name="linux raw target handoff plan",
      artifact_label="linux raw target handoff plan",
      artifact_path="_build/linux-raw/link-readiness-handoff-target-plan.json",
    ),
    thin_runner_summary_evidence(
      runner="run-stm32",
      profile="threadx-board-handoff",
      command_name="stm32 threadx board evidence handoff plan",
      artifact_label="stm32 threadx handoff plan",
      artifact_path="_build/threadx-board-evidence-handoff-plan.json",
      second_artifact=true,
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.summary_policy_failure_count, 0)
  assert_eq(report.stdout_policy_failure_count, 1)
  assert_eq(report.file_fact_policy_failure_count, 0)
}

///|
test "thin runner summary suite policy rejects file fact policy failure" {
  let native = thin_runner_summary_evidence()
  let report = thin_runner_summary_suite_policy_report([
    {
      ..native,
      file_facts: thin_runner_summary_file_facts(
        artifact_path="_build/stale-readiness-summary.json",
        artifact_sha256="stale-sha",
      ),
    },
    thin_runner_summary_evidence(
      runner="run-linux",
      profile="target-handoff",
      command_name="linux raw target handoff plan",
      artifact_label="linux raw target handoff plan",
      artifact_path="_build/linux-raw/link-readiness-handoff-target-plan.json",
    ),
    thin_runner_summary_evidence(
      runner="run-stm32",
      profile="threadx-board-handoff",
      command_name="stm32 threadx board evidence handoff plan",
      artifact_label="stm32 threadx handoff plan",
      artifact_path="_build/threadx-board-evidence-handoff-plan.json",
      second_artifact=true,
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.summary_policy_failure_count, 0)
  assert_eq(report.stdout_policy_failure_count, 0)
  assert_eq(report.file_fact_policy_failure_count, 1)
}

///|
fn thin_runner_summary_suite_evidence() -> Array[ThinRunnerSummaryEvidence] {
  [
    thin_runner_summary_evidence(),
    thin_runner_summary_evidence(
      runner="run-linux",
      profile="target-handoff",
      command_name="linux raw target handoff plan",
      artifact_label="linux raw target handoff plan",
      artifact_path="_build/linux-raw/link-readiness-handoff-target-plan.json",
    ),
    thin_runner_summary_evidence(
      runner="run-stm32",
      profile="threadx-board-handoff",
      command_name="stm32 threadx board evidence handoff plan",
      artifact_label="stm32 threadx handoff plan",
      artifact_path="_build/threadx-board-evidence-handoff-plan.json",
      second_artifact=true,
    ),
  ]
}

///|
fn thin_runner_summary_evidence(
  runner? : String = "run-native",
  profile? : String = "readiness",
  command_name? : String = "native readiness gate",
  artifact_label? : String = "native readiness summary",
  artifact_path? : String = "_build/readiness-summary.json",
  second_artifact? : Bool = false,
) -> ThinRunnerSummaryEvidence {
  {
    summary_json: thin_runner_json(
      runner~,
      profile~,
      command_name~,
      artifact_label~,
      artifact_path~,
      second_artifact~,
    ),
    stdout_lines: thin_runner_stdout_lines(runner~),
    file_facts: thin_runner_summary_file_facts(
      command_name~,
      artifact_label~,
      artifact_path~,
      second_artifact~,
    ),
  }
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
  command_name? : String = "native readiness gate",
  artifact_label? : String = "native readiness summary",
  artifact_path? : String = "_build/readiness-summary.json",
  out_dir? : String = "_build/thin-runner",
  second_artifact? : Bool = false,
  error? : String = "",
  provider_coverage? : Bool = true,
  provider_harness? : Bool = true,
  provider_harness_duplicate? : Bool = false,
) -> String {
  "{" +
  "\"schema\":\"lockwire.thin-runner.v1\"," +
  "\"runner\":\"\{runner}\"," +
  "\"profile\":\"\{profile}\"," +
  "\"script_boundary\":\"\{script_boundary}\"," +
  "\"adds_correctness_oracle\":\{json_bool(adds_oracle)}," +
  "\"live_evidence_claim\":\{json_bool(live_claim)}," +
  "\"workspace_root\":\"C:/repo/Isochronon\"," +
  "\"out_dir\":\"\{out_dir}\"," +
  "\"status\":\"\{status}\"," +
  "\"error\":\"\{error}\"," +
  "\"commands\":[\{thin_runner_commands_json(runner, provider_coverage, provider_harness, provider_harness_duplicate, command_name, command_live, device_live)}]," +
  "\"artifacts\":[\{thin_runner_artifacts_json(runner, provider_coverage, provider_harness, provider_harness_duplicate, artifact_present, artifact_label, artifact_path, second_artifact)}]" +
  "}"
}

///|
fn thin_runner_stdout_lines(
  runner? : String = "run-native",
  status? : String = "passed",
  out_dir? : String = "_build/thin-runner",
  summary_file? : String = "",
  include_status? : Bool = true,
) -> Array[String] {
  let filename = if summary_file == "" {
    match runner {
      "run-native" => "run-native-summary.json"
      "run-linux" => "run-linux-summary.json"
      "run-stm32" => "run-stm32-summary.json"
      _ => "unknown-summary.json"
    }
  } else {
    summary_file
  }
  let runner_line = "thin_runner=\{runner}"
  let status_line = "status=\{status}"
  let summary_line = "summary_path=\{out_dir}/\{filename}"
  if include_status {
    [runner_line, status_line, summary_line]
  } else {
    [runner_line, summary_line]
  }
}

///|
fn thin_runner_command_json(
  command_name? : String = "native readiness gate",
  command_live? : Bool = false,
  device_live? : Bool = false,
) -> String {
  "{" +
  "\"name\":\"\{command_name}\"," +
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
fn thin_runner_provider_cli_coverage_command_json() -> String {
  "{" +
  "\"name\":\"provider CLI coverage matrix\"," +
  "\"exit_code\":0," +
  "\"may_open_nic_when_run\":false," +
  "\"may_open_device_when_run\":false," +
  "\"args\":[\"-NoProfile\",\"-Command\",\"moon run fieldbus_core/cmd/main harness-coverage\"]," +
  "\"stdout_path\":\"_build/provider-cli-coverage.stdout.txt\"," +
  "\"stdout_bytes\":4096," +
  "\"stdout_sha256\":\"sha-provider-coverage-stdout\"," +
  "\"stderr_path\":\"_build/provider-cli-coverage.stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha-provider-coverage-stderr\"" +
  "}"
}

///|
fn thin_runner_commands_json(
  runner : String,
  provider_coverage : Bool,
  provider_harness : Bool,
  provider_harness_duplicate : Bool,
  command_name : String,
  command_live : Bool,
  device_live : Bool,
) -> String {
  let primary = thin_runner_command_json(
    command_name~,
    command_live~,
    device_live~,
  )
  if runner == "run-native" {
    let prefix = thin_runner_native_prefix_commands_json(
      provider_coverage, provider_harness, provider_harness_duplicate,
    )
    if prefix == "" {
      primary
    } else {
      prefix + "," + primary
    }
  } else {
    primary
  }
}

///|
fn thin_runner_native_prefix_commands_json(
  provider_coverage : Bool,
  provider_harness : Bool,
  provider_harness_duplicate : Bool,
) -> String {
  let items = Array::new()
  if provider_coverage {
    items.push(thin_runner_provider_cli_coverage_command_json())
  }
  if provider_harness {
    for
      item in thin_runner_provider_harness_command_jsons(
        provider_harness_duplicate,
      ) {
      items.push(item)
    }
  }
  items.join(",")
}

///|
fn thin_runner_provider_harness_command_jsons(
  duplicate_run_plan_provider : Bool,
) -> Array[String] {
  if duplicate_run_plan_provider {
    [
      thin_runner_provider_harness_command_json("run-plan", "moonecat", "scan"),
      thin_runner_provider_harness_command_json("exec", "moonecat", "scan"),
      thin_runner_provider_harness_command_json("run-plan", "moonecat", "scan"),
      thin_runner_provider_harness_command_json("exec", "profinet", "scan"),
    ]
  } else {
    [
      thin_runner_provider_harness_command_json("run-plan", "moonecat", "scan"),
      thin_runner_provider_harness_command_json("exec", "moonecat", "scan"),
      thin_runner_provider_harness_command_json("run-plan", "profinet", "scan"),
      thin_runner_provider_harness_command_json("exec", "profinet", "scan"),
    ]
  }
}

///|
fn thin_runner_provider_harness_command_json(
  mode : String,
  provider : String,
  handoff : String,
) -> String {
  let stdout_path = "_build/\{provider}-\{handoff}-\{mode}.stdout.txt"
  let stderr_path = "_build/\{provider}-\{handoff}-\{mode}.stderr.txt"
  "{" +
  "\"name\":\"provider harness \{mode} \{provider} \{handoff}\"," +
  "\"exit_code\":0," +
  "\"may_open_nic_when_run\":false," +
  "\"may_open_device_when_run\":false," +
  "\"args\":[\"-ExecutionPolicy\",\"Bypass\"]," +
  "\"stdout_path\":\"\{stdout_path}\"," +
  "\"stdout_bytes\":2048," +
  "\"stdout_sha256\":\"sha-\{provider}-\{handoff}-\{mode}-stdout\"," +
  "\"stderr_path\":\"\{stderr_path}\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha-\{provider}-\{handoff}-\{mode}-stderr\"" +
  "}"
}

///|
fn thin_runner_artifact_json(
  artifact_present? : Bool = true,
  label? : String = "native readiness summary",
  path? : String = "_build/readiness-summary.json",
  sha256? : String = "sha",
) -> String {
  "{" +
  "\"label\":\"\{label}\"," +
  "\"path\":\"\{path}\"," +
  "\"present\":\{json_bool(artifact_present)}," +
  "\"bytes\":64," +
  "\"sha256\":\"\{sha256}\"" +
  "}"
}

///|
fn thin_runner_provider_cli_coverage_artifact_json() -> String {
  thin_runner_artifact_json(
    artifact_present=true,
    label="provider CLI coverage report",
    path="_build/provider-cli-coverage.stdout.txt",
    sha256="sha-provider-coverage-stdout",
  )
}

///|
fn thin_runner_artifacts_json(
  runner : String,
  provider_coverage : Bool,
  provider_harness : Bool,
  provider_harness_duplicate : Bool,
  artifact_present : Bool,
  artifact_label : String,
  artifact_path : String,
  second_artifact : Bool,
) -> String {
  let primary = thin_runner_artifact_json(
      artifact_present~,
      label=artifact_label,
      path=artifact_path,
    ) +
    thin_runner_second_artifact_json(second_artifact, artifact_present)
  if runner == "run-native" {
    let prefix = thin_runner_native_prefix_artifacts_json(
      provider_coverage, provider_harness, provider_harness_duplicate,
    )
    if prefix == "" {
      primary
    } else {
      prefix + "," + primary
    }
  } else {
    primary
  }
}

///|
fn thin_runner_native_prefix_artifacts_json(
  provider_coverage : Bool,
  provider_harness : Bool,
  provider_harness_duplicate : Bool,
) -> String {
  let items = Array::new()
  if provider_coverage {
    items.push(thin_runner_provider_cli_coverage_artifact_json())
  }
  if provider_harness {
    for
      item in thin_runner_provider_harness_artifact_jsons(
        provider_harness_duplicate,
      ) {
      items.push(item)
    }
  }
  items.join(",")
}

///|
fn thin_runner_provider_harness_artifact_jsons(
  duplicate_run_plan_provider : Bool,
) -> Array[String] {
  if duplicate_run_plan_provider {
    [
      thin_runner_provider_harness_artifact_json("run-plan", "moonecat", "scan"),
      thin_runner_provider_harness_artifact_json("exec", "moonecat", "scan"),
      thin_runner_provider_harness_artifact_json("run-plan", "moonecat", "scan"),
      thin_runner_provider_harness_artifact_json("exec", "profinet", "scan"),
    ]
  } else {
    [
      thin_runner_provider_harness_artifact_json("run-plan", "moonecat", "scan"),
      thin_runner_provider_harness_artifact_json("exec", "moonecat", "scan"),
      thin_runner_provider_harness_artifact_json("run-plan", "profinet", "scan"),
      thin_runner_provider_harness_artifact_json("exec", "profinet", "scan"),
    ]
  }
}

///|
fn thin_runner_provider_harness_artifact_json(
  mode : String,
  provider : String,
  handoff : String,
) -> String {
  thin_runner_artifact_json(
    artifact_present=true,
    label="provider harness \{mode} \{provider} \{handoff} summary",
    path="_build/\{provider}-\{handoff}-\{mode}-summary.json",
    sha256="sha-\{provider}-\{handoff}-\{mode}-summary",
  )
}

///|
fn thin_runner_second_artifact_json(
  second_artifact : Bool,
  artifact_present : Bool,
) -> String {
  if second_artifact {
    "," +
    thin_runner_artifact_json(
      artifact_present~,
      label="stm32 threadx board evidence summary",
      path="_build/board.evidence-summary.json",
    )
  } else {
    ""
  }
}

///|
fn thin_runner_summary_file_facts(
  command_name? : String = "native readiness gate",
  stdout_path? : String = "_build/stdout.txt",
  stdout_bytes? : Int = 12,
  stdout_sha256? : String = "sha",
  stdout_present? : Bool = true,
  stderr_path? : String = "_build/stderr.txt",
  stderr_bytes? : Int = 0,
  stderr_sha256? : String = "sha",
  stderr_present? : Bool = true,
  include_stderr_fact? : Bool = true,
  artifact_label? : String = "native readiness summary",
  artifact_path? : String = "_build/readiness-summary.json",
  artifact_bytes? : Int = 64,
  artifact_sha256? : String = "sha",
  include_artifact_fact? : Bool = true,
  second_artifact? : Bool = false,
  provider_harness? : Bool = true,
) -> ThinRunnerSummaryFileFacts {
  let include_provider_coverage = command_name.contains("native")
  let include_provider_harness = command_name.contains("native") &&
    provider_harness
  {
    command_stream_facts: thin_runner_all_command_stream_facts(
      include_provider_coverage, include_provider_harness, command_name, stdout_path,
      stdout_bytes, stdout_sha256, stdout_present, stderr_path, stderr_bytes, stderr_sha256,
      stderr_present, include_stderr_fact,
    ),
    artifact_facts: thin_runner_all_artifact_facts(
      include_provider_coverage, include_provider_harness, artifact_label, artifact_path,
      artifact_bytes, artifact_sha256, include_artifact_fact, second_artifact,
    ),
  }
}

///|
fn thin_runner_all_command_stream_facts(
  include_provider_coverage : Bool,
  include_provider_harness : Bool,
  command_name : String,
  stdout_path : String,
  stdout_bytes : Int,
  stdout_sha256 : String,
  stdout_present : Bool,
  stderr_path : String,
  stderr_bytes : Int,
  stderr_sha256 : String,
  stderr_present : Bool,
  include_stderr_fact : Bool,
) -> Array[ThinRunnerSummaryCommandStreamFact] {
  let facts = Array::new()
  if include_provider_coverage {
    facts.push(
      thin_runner_command_stream_fact(
        "provider CLI coverage matrix", "stdout", "_build/provider-cli-coverage.stdout.txt",
        true, 4096, "sha-provider-coverage-stdout",
      ),
    )
    facts.push(
      thin_runner_command_stream_fact(
        "provider CLI coverage matrix", "stderr", "_build/provider-cli-coverage.stderr.txt",
        true, 0, "sha-provider-coverage-stderr",
      ),
    )
  }
  if include_provider_harness {
    for fact in thin_runner_provider_harness_command_stream_facts() {
      facts.push(fact)
    }
  }
  for
    fact in thin_runner_command_stream_facts(
      command_name, stdout_path, stdout_bytes, stdout_sha256, stdout_present, stderr_path,
      stderr_bytes, stderr_sha256, stderr_present, include_stderr_fact,
    ) {
    facts.push(fact)
  }
  facts
}

///|
fn thin_runner_provider_harness_command_stream_facts() -> Array[
  ThinRunnerSummaryCommandStreamFact,
] {
  let facts = Array::new()
  for mode in ["run-plan", "exec"] {
    for provider in ["moonecat", "profinet"] {
      for
        fact in thin_runner_command_stream_facts(
          "provider harness \{mode} \{provider} scan",
          "_build/\{provider}-scan-\{mode}.stdout.txt",
          2048,
          "sha-\{provider}-scan-\{mode}-stdout",
          true,
          "_build/\{provider}-scan-\{mode}.stderr.txt",
          0,
          "sha-\{provider}-scan-\{mode}-stderr",
          true,
          true,
        ) {
        facts.push(fact)
      }
    }
  }
  facts
}

///|
fn thin_runner_command_stream_facts(
  command_name : String,
  stdout_path : String,
  stdout_bytes : Int,
  stdout_sha256 : String,
  stdout_present : Bool,
  stderr_path : String,
  stderr_bytes : Int,
  stderr_sha256 : String,
  stderr_present : Bool,
  include_stderr_fact : Bool,
) -> Array[ThinRunnerSummaryCommandStreamFact] {
  let stdout = thin_runner_command_stream_fact(
    command_name, "stdout", stdout_path, stdout_present, stdout_bytes, stdout_sha256,
  )
  let stderr = thin_runner_command_stream_fact(
    command_name, "stderr", stderr_path, stderr_present, stderr_bytes, stderr_sha256,
  )
  if include_stderr_fact {
    [stdout, stderr]
  } else {
    [stdout]
  }
}

///|
fn thin_runner_command_stream_fact(
  command_name : String,
  stream : String,
  path : String,
  present : Bool,
  bytes : Int,
  sha256 : String,
) -> ThinRunnerSummaryCommandStreamFact {
  { command_name, stream, path, present, bytes, sha256 }
}

///|
fn thin_runner_all_artifact_facts(
  include_provider_coverage : Bool,
  include_provider_harness : Bool,
  artifact_label : String,
  artifact_path : String,
  artifact_bytes : Int,
  artifact_sha256 : String,
  include_artifact_fact : Bool,
  second_artifact : Bool,
) -> Array[ThinRunnerSummaryFileFact] {
  let facts = Array::new()
  if include_provider_coverage {
    facts.push(
      thin_runner_artifact_fact(
        "provider CLI coverage report", "_build/provider-cli-coverage.stdout.txt",
        64, "sha-provider-coverage-stdout",
      ),
    )
  }
  if include_provider_harness {
    for fact in thin_runner_provider_harness_artifact_facts() {
      facts.push(fact)
    }
  }
  for
    fact in thin_runner_artifact_facts(
      artifact_label, artifact_path, artifact_bytes, artifact_sha256, include_artifact_fact,
      second_artifact,
    ) {
    facts.push(fact)
  }
  facts
}

///|
fn thin_runner_provider_harness_artifact_facts() -> Array[
  ThinRunnerSummaryFileFact,
] {
  [
    thin_runner_provider_harness_artifact_fact("run-plan", "moonecat", "scan"),
    thin_runner_provider_harness_artifact_fact("exec", "moonecat", "scan"),
    thin_runner_provider_harness_artifact_fact("run-plan", "profinet", "scan"),
    thin_runner_provider_harness_artifact_fact("exec", "profinet", "scan"),
  ]
}

///|
fn thin_runner_provider_harness_artifact_fact(
  mode : String,
  provider : String,
  handoff : String,
) -> ThinRunnerSummaryFileFact {
  thin_runner_artifact_fact(
    "provider harness \{mode} \{provider} \{handoff} summary",
    "_build/\{provider}-\{handoff}-\{mode}-summary.json",
    64,
    "sha-\{provider}-\{handoff}-\{mode}-summary",
  )
}

///|
fn thin_runner_artifact_facts(
  artifact_label : String,
  artifact_path : String,
  artifact_bytes : Int,
  artifact_sha256 : String,
  include_artifact_fact : Bool,
  second_artifact : Bool,
) -> Array[ThinRunnerSummaryFileFact] {
  if !include_artifact_fact {
    []
  } else if second_artifact {
    [
      thin_runner_artifact_fact(
        artifact_label, artifact_path, artifact_bytes, artifact_sha256,
      ),
      thin_runner_artifact_fact(
        "stm32 threadx board evidence summary", "_build/board.evidence-summary.json",
        artifact_bytes, artifact_sha256,
      ),
    ]
  } else {
    [
      thin_runner_artifact_fact(
        artifact_label, artifact_path, artifact_bytes, artifact_sha256,
      ),
    ]
  }
}

///|
fn thin_runner_artifact_fact(
  label : String,
  path : String,
  bytes : Int,
  sha256 : String,
) -> ThinRunnerSummaryFileFact {
  { label, path, present: true, bytes, sha256 }
}

///|
fn json_bool(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
