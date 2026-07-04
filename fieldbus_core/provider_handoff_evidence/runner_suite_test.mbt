///|
test "provider harness runner suite accepts no-live chain" {
  let report = provider_harness_runner_suite_policy_report(
    provider_runner_suite_evidence(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, provider_harness_runner_suite_schema())
  assert_eq(report.provider, "moonecat")
  assert_eq(report.exec_provider, "moonecat")
  assert_eq(report.handoff_command, "scan")
  assert_eq(report.exec_handoff_command, "scan")
  assert_eq(report.run_plan_status, "dry-run-plan-ready")
  assert_eq(report.exec_handoff_status, "dry-run-command-ready")
  assert_true(!report.live_execution_authorized)
  assert_true(!report.exec_live_execution_authorized)
  assert_eq(report.provider_chain_mismatch_count, 0)
  assert_eq(report.status_chain_failure_count, 0)
}

///|
test "provider harness runner suite accepts authorized profinet chain" {
  let report = provider_harness_runner_suite_policy_report(
    provider_runner_suite_evidence(
      provider="profinet",
      handoff="rpc-b4",
      plan_status="live-run-authorized",
      exec_status="live-command-ready",
      allow_live=true,
      live_authorized=true,
      may_open=true,
      exact_required=true,
      exact_matched=true,
      cli_package="profinet_master/cmd/main",
      interface_flag="--iface",
      backend_arg="",
      provider_args=["192.168.0.10"],
      provider_args_required=true,
      command_text="moon run profinet_master/cmd/main -- rpc-b4 --iface '\\Device\\NPF_{TEST}' 192.168.0.10",
    ),
  )
  assert_true(report.run_plan_summary_passed)
  assert_true(report.run_plan_file_fact_passed)
  assert_true(report.run_plan_stdout_passed)
  assert_true(report.exec_summary_passed)
  assert_true(report.exec_file_fact_passed)
  assert_true(report.exec_stdout_passed)
  assert_eq(report.provider, "profinet")
  assert_eq(report.exec_provider, "profinet")
  assert_eq(report.handoff_command, "rpc-b4")
  assert_eq(report.exec_handoff_command, "rpc-b4")
  assert_eq(report.target, "windows-npcap")
  assert_eq(report.exec_target, "windows-npcap")
  assert_eq(report.run_plan_status, "live-run-authorized")
  assert_eq(report.exec_handoff_status, "live-command-ready")
  assert_true(report.live_execution_authorized)
  assert_true(report.exec_live_execution_authorized)
  assert_eq(report.provider_chain_mismatch_count, 0)
  assert_eq(report.status_chain_failure_count, 0)
  assert_eq(report.execution_boundary_failure_count, 0)
  assert_true(report.passes())
}

///|
test "provider harness runner suite rejects provider chain mismatch" {
  let report = provider_harness_runner_suite_policy_report(
    provider_runner_suite_evidence(
      exec_provider="profinet",
      exec_handoff="scan",
      cli_package="profinet_master/cmd/main",
      command_text="moon run profinet_master/cmd/main -- scan --iface '<INTERFACE_NAME>'",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.run_plan_summary_passed)
  assert_true(report.exec_summary_passed)
  assert_true(report.provider_chain_mismatch_count > 0)
}

///|
test "provider harness runner suite rejects status chain mismatch" {
  let report = provider_harness_runner_suite_policy_report(
    provider_runner_suite_evidence(
      plan_status="live-run-authorized",
      allow_live=true,
      live_authorized=true,
      may_open=true,
      exact_required=true,
      exact_matched=true,
    ),
  )
  assert_true(!report.passes())
  assert_true(report.run_plan_summary_passed)
  assert_true(report.exec_summary_passed)
  assert_true(report.status_chain_failure_count > 0)
  assert_true(report.provider_chain_mismatch_count > 0)
}

///|
test "provider harness runner suite rejects run-plan file fact failure" {
  let report = provider_harness_runner_suite_policy_report(
    provider_runner_suite_evidence(run_plan_stdout_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.run_plan_summary_passed)
  assert_true(!report.run_plan_file_fact_passed)
  assert_true(report.exec_summary_passed)
}

///|
test "provider harness runner suite rejects exec runner provider execution" {
  let report = provider_harness_runner_suite_policy_report(
    provider_runner_suite_evidence(
      provider_executed=true,
      provider_exit_code=0,
      exec_script_provider_executed=true,
    ),
  )
  assert_true(!report.passes())
  assert_true(!report.exec_summary_passed)
  assert_true(!report.exec_stdout_passed)
  assert_true(report.execution_boundary_failure_count > 0)
}

///|
fn provider_runner_suite_evidence(
  provider? : String = "moonecat",
  exec_provider? : String = "",
  handoff? : String = "scan",
  exec_handoff? : String = "",
  target? : String = "windows-npcap",
  plan_status? : String = "dry-run-plan-ready",
  exec_status? : String = "dry-run-command-ready",
  allow_live? : Bool = false,
  live_authorized? : Bool = false,
  may_open? : Bool = false,
  exact_required? : Bool = false,
  exact_matched? : Bool = false,
  cli_package? : String = "MoonECAT/cmd/main",
  interface_flag? : String = "--if",
  interface_required? : Bool = true,
  backend_arg? : String = "native-windows-npcap",
  provider_args? : Array[String] = [],
  provider_args_required? : Bool = false,
  command_text? : String = "moon run MoonECAT/cmd/main -- scan --backend native-windows-npcap --if '<INTERFACE_NAME>'",
  run_plan_stdout_sha256? : String = "sha",
  provider_executed? : Bool = false,
  provider_exit_code? : Int = -1,
  exec_script_provider_executed? : Bool = false,
) -> ProviderHarnessRunnerSuiteEvidence {
  let actual_exec_provider = if exec_provider == "" {
    provider
  } else {
    exec_provider
  }
  let actual_exec_handoff = if exec_handoff == "" {
    handoff
  } else {
    exec_handoff
  }
  {
    run_plan_summary_text: provider_run_plan_summary_json(
      provider~,
      request_handoff=handoff,
      handoff~,
      target~,
      plan_status~,
      allow_live~,
      plan_live_authorized=live_authorized,
      plan_may_open=may_open,
      exact_required~,
      exact_matched~,
    ),
    run_plan_file_facts: provider_run_plan_summary_file_facts(
      provider~,
      handoff~,
      target~,
      plan_status~,
      allow_live~,
      plan_live_authorized=live_authorized,
      plan_may_open=may_open,
      exact_required~,
      exact_matched~,
      stdout_sha256=run_plan_stdout_sha256,
    ),
    run_plan_stdout_lines: provider_run_plan_script_stdout_lines(
      plan_status~,
      live_authorized~,
    ),
    exec_summary_text: provider_exec_summary_json(
      provider=actual_exec_provider,
      request_handoff=actual_exec_handoff,
      handoff=actual_exec_handoff,
      target~,
      status=exec_status,
      cli_package~,
      interface_flag~,
      interface_required~,
      backend_arg~,
      provider_args~,
      provider_args_required~,
      live_authorized=live_authorized && exec_status == "live-command-ready",
      may_open=may_open && exec_status == "live-command-ready",
      command_text~,
      provider_executed~,
      provider_exit_code~,
    ),
    exec_file_facts: provider_exec_summary_file_facts(
      provider=actual_exec_provider,
      handoff=actual_exec_handoff,
      target~,
      status=exec_status,
      cli_package~,
      interface_flag~,
      interface_required~,
      backend_arg~,
      provider_args~,
      provider_args_required~,
      live_authorized=live_authorized && exec_status == "live-command-ready",
      may_open=may_open && exec_status == "live-command-ready",
      command_text~,
    ),
    exec_stdout_lines: provider_exec_script_stdout_lines(
      handoff_status=exec_status,
      provider_command_executed=exec_script_provider_executed,
    ),
  }
}
