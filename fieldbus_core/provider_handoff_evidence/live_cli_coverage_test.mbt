///|
test "provider live cli coverage accepts windows and linux command matrix" {
  let report = provider_live_cli_coverage_report(
    provider_live_cli_coverage_cases(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, provider_live_cli_coverage_schema())
  assert_eq(report.case_count, 84)
  assert_eq(report.expected_case_count, 84)
  assert_eq(report.provider_count, 2)
  assert_eq(report.target_count, 2)
  assert_eq(report.handoff_count, 42)
  assert_eq(report.windows_case_count, 42)
  assert_eq(report.linux_case_count, 42)
  assert_eq(report.moonecat_case_count, 20)
  assert_eq(report.profinet_case_count, 64)
  assert_eq(report.ethercat_case_count, 20)
  assert_eq(report.profinet_dcp_case_count, 14)
  assert_eq(report.profinet_helper_case_count, 10)
  assert_eq(report.profinet_rt_pcap_case_count, 24)
  assert_eq(report.profinet_root_facade_case_count, 16)
  assert_eq(report.dry_run_ready_count, 68)
  assert_eq(report.live_command_ready_count, 68)
  assert_eq(report.windows_live_ready_count, 34)
  assert_eq(report.linux_live_ready_count, 34)
  assert_eq(report.moonecat_live_ready_count, 20)
  assert_eq(report.profinet_live_ready_count, 48)
  assert_eq(report.blocked_provider_cli_unavailable_count, 16)
  assert_eq(report.blocked_missing_provider_args_count, 0)
  assert_eq(report.unexpected_policy_failure_count, 0)
  assert_eq(report.expected_block_failure_count, 0)
  assert_eq(report.target_pair_failure_count, 0)
  assert_eq(report.may_open_device_when_run_count, 68)
  assert_eq(report.executes_live_io_now_count, 0)
  assert_eq(report.external_runner_failure_count, 0)
  assert_eq(report.protocol_stack_dependency_failure_count, 0)
  assert_eq(report.provider_harness_boundary_failure_count, 0)
  assert_eq(report.live_evidence_claim_count, 0)
}

///|
test "provider live cli coverage rejects missing linux target pair" {
  let report = provider_live_cli_coverage_report(
    provider_live_cli_cases_without("moonecat", "scan", "linux-raw"),
  )
  assert_false(report.passes())
  assert_eq(report.case_count, 83)
  assert_eq(report.linux_case_count, 41)
  assert_true(report.target_pair_failure_count > 0)
}

///|
test "provider live cli coverage rejects missing provider args" {
  let cases = provider_live_cli_cases_with_args(
    "profinet",
    "rpc-b4",
    "windows-npcap",
    [],
  )
  let report = provider_live_cli_coverage_report(cases)
  assert_false(report.passes())
  assert_eq(report.blocked_missing_provider_args_count, 1)
  assert_eq(report.live_command_ready_count, 67)
  assert_eq(report.unexpected_policy_failure_count, 1)
}

///|
test "provider live cli coverage rejects root facade marked ready" {
  let cases = provider_live_cli_cases_with_expected_cli(
    "profinet", "scan_dcp_devices", "windows-npcap", true,
  )
  let report = provider_live_cli_coverage_report(cases)
  assert_false(report.passes())
  assert_eq(report.blocked_provider_cli_unavailable_count, 16)
  assert_eq(report.expected_block_failure_count, 0)
  assert_eq(report.unexpected_policy_failure_count, 1)
}

///|
test "provider live cli coverage rejects unknown provider case" {
  let cases = provider_live_cli_coverage_cases()
  cases.push({
    provider: "unknown",
    command: "scan",
    family: "unknown",
    target: "windows-npcap",
    provider_args: [],
    expected_cli_available: true,
  })
  let report = provider_live_cli_coverage_report(cases)
  assert_false(report.passes())
  assert_eq(report.case_count, 85)
  assert_eq(report.unexpected_policy_failure_count, 1)
}

///|
test "provider live cli coverage keeps root facade blocked" {
  let cases = provider_live_cli_coverage_cases()
  let report = provider_live_cli_coverage_report(cases)
  assert_eq(report.profinet_root_facade_case_count, 16)
  assert_eq(report.blocked_provider_cli_unavailable_count, 16)
  assert_eq(report.profinet_live_ready_count, 48)
}

///|
test "provider live cli coverage exposes both protocol families" {
  let report = provider_live_cli_coverage_report(
    provider_live_cli_coverage_cases(),
  )
  assert_eq(report.ethercat_case_count, report.moonecat_case_count)
  assert_eq(
    report.profinet_dcp_case_count +
    report.profinet_helper_case_count +
    report.profinet_rt_pcap_case_count +
    report.profinet_root_facade_case_count,
    report.profinet_case_count,
  )
}

///|
fn provider_live_cli_cases_without(
  provider : String,
  command : String,
  target : String,
) -> Array[ProviderLiveCliCoverageCase] {
  let cases : Array[ProviderLiveCliCoverageCase] = []
  for case_ in provider_live_cli_coverage_cases() {
    if !(case_.provider == provider &&
      case_.command == command &&
      case_.target == target) {
      cases.push(case_)
    }
  }
  cases
}

///|
fn provider_live_cli_cases_with_args(
  provider : String,
  command : String,
  target : String,
  provider_args : Array[String],
) -> Array[ProviderLiveCliCoverageCase] {
  let cases : Array[ProviderLiveCliCoverageCase] = []
  for case_ in provider_live_cli_coverage_cases() {
    if case_.provider == provider &&
      case_.command == command &&
      case_.target == target {
      cases.push({ ..case_, provider_args, })
    } else {
      cases.push(case_)
    }
  }
  cases
}

///|
fn provider_live_cli_cases_with_expected_cli(
  provider : String,
  command : String,
  target : String,
  expected_cli_available : Bool,
) -> Array[ProviderLiveCliCoverageCase] {
  let cases : Array[ProviderLiveCliCoverageCase] = []
  for case_ in provider_live_cli_coverage_cases() {
    if case_.provider == provider &&
      case_.command == command &&
      case_.target == target {
      cases.push({ ..case_, expected_cli_available, })
    } else {
      cases.push(case_)
    }
  }
  cases
}
