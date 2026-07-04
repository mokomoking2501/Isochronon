///|
/// Provider live CLI coverage policy.
///
/// This expands the single-command handoff policy into a full provider command
/// matrix for the Windows/Npcap and Linux/raw targets. It still only builds
/// argv templates and policy reports; shell execution, provider process
/// spawning, NIC access, artifact reads, and live evidence stay outside.

///|
pub fn provider_live_cli_coverage_schema() -> String {
  "fieldbus_core.provider-live-cli-coverage.v1"
}

///|
pub(all) struct ProviderLiveCliCoverageCase {
  provider : String
  command : String
  family : String
  target : String
  provider_args : Array[String]
  expected_cli_available : Bool
} derive(Eq, Debug)

///|
pub(all) struct ProviderLiveCliCoverageReport {
  schema : String
  case_count : Int
  expected_case_count : Int
  provider_count : Int
  target_count : Int
  handoff_count : Int
  windows_case_count : Int
  linux_case_count : Int
  moonecat_case_count : Int
  profinet_case_count : Int
  ethercat_case_count : Int
  profinet_dcp_case_count : Int
  profinet_helper_case_count : Int
  profinet_rt_pcap_case_count : Int
  profinet_root_facade_case_count : Int
  dry_run_ready_count : Int
  live_command_ready_count : Int
  windows_live_ready_count : Int
  linux_live_ready_count : Int
  moonecat_live_ready_count : Int
  profinet_live_ready_count : Int
  blocked_provider_cli_unavailable_count : Int
  blocked_missing_provider_args_count : Int
  unexpected_policy_failure_count : Int
  expected_block_failure_count : Int
  target_pair_failure_count : Int
  may_open_device_when_run_count : Int
  executes_live_io_now_count : Int
  external_runner_failure_count : Int
  protocol_stack_dependency_failure_count : Int
  provider_harness_boundary_failure_count : Int
  live_evidence_claim_count : Int
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn provider_live_cli_coverage_cases() -> Array[ProviderLiveCliCoverageCase] {
  let cases : Array[ProviderLiveCliCoverageCase] = []
  provider_live_cli_append_moonecat_cases(cases)
  provider_live_cli_append_profinet_cases(cases)
  cases
}

///|
pub fn provider_live_cli_coverage_report(
  cases : Array[ProviderLiveCliCoverageCase],
) -> ProviderLiveCliCoverageReport {
  {
    schema: provider_live_cli_coverage_schema(),
    case_count: cases.length(),
    expected_case_count: provider_live_cli_expected_case_count(),
    provider_count: provider_live_cli_provider_count(cases),
    target_count: provider_live_cli_target_count(cases),
    handoff_count: provider_live_cli_unique_handoff_count(cases),
    windows_case_count: provider_live_cli_count_cases(cases, fn(case_) {
      case_.target == "windows-npcap"
    }),
    linux_case_count: provider_live_cli_count_cases(cases, fn(case_) {
      case_.target == "linux-raw"
    }),
    moonecat_case_count: provider_live_cli_count_cases(cases, fn(case_) {
      case_.provider == "moonecat"
    }),
    profinet_case_count: provider_live_cli_count_cases(cases, fn(case_) {
      case_.provider == "profinet"
    }),
    ethercat_case_count: provider_live_cli_count_cases(cases, fn(case_) {
      case_.family == "ethercat"
    }),
    profinet_dcp_case_count: provider_live_cli_count_cases(cases, fn(case_) {
      case_.family == "profinet-dcp"
    }),
    profinet_helper_case_count: provider_live_cli_count_cases(cases, fn(case_) {
      case_.family == "profinet-helper"
    }),
    profinet_rt_pcap_case_count: provider_live_cli_count_cases(cases, fn(
      case_,
    ) {
      case_.family == "profinet-rt-pcap"
    }),
    profinet_root_facade_case_count: provider_live_cli_count_cases(cases, fn(
      case_,
    ) {
      case_.family == "profinet-root-facade"
    }),
    dry_run_ready_count: provider_live_cli_count_dry_ready(cases),
    live_command_ready_count: provider_live_cli_count_live_ready(cases),
    windows_live_ready_count: provider_live_cli_count_live_ready_where(cases, fn(
      case_,
    ) {
      case_.target == "windows-npcap"
    }),
    linux_live_ready_count: provider_live_cli_count_live_ready_where(cases, fn(
      case_,
    ) {
      case_.target == "linux-raw"
    }),
    moonecat_live_ready_count: provider_live_cli_count_live_ready_where(cases, fn(
      case_,
    ) {
      case_.provider == "moonecat"
    }),
    profinet_live_ready_count: provider_live_cli_count_live_ready_where(cases, fn(
      case_,
    ) {
      case_.provider == "profinet"
    }),
    blocked_provider_cli_unavailable_count: provider_live_cli_count_blocked_cli(
      cases,
    ),
    blocked_missing_provider_args_count: provider_live_cli_count_missing_args(
      cases,
    ),
    unexpected_policy_failure_count: provider_live_cli_count_unexpected_policy_failures(
      cases,
    ),
    expected_block_failure_count: provider_live_cli_count_expected_block_failures(
      cases,
    ),
    target_pair_failure_count: provider_live_cli_target_pair_failures(cases),
    may_open_device_when_run_count: provider_live_cli_count_may_open(cases),
    executes_live_io_now_count: provider_live_cli_count_executes_now(cases),
    external_runner_failure_count: provider_live_cli_count_external_runner_failures(
      cases,
    ),
    protocol_stack_dependency_failure_count: provider_live_cli_count_protocol_dependency_failures(
      cases,
    ),
    provider_harness_boundary_failure_count: provider_live_cli_count_boundary_failures(
      cases,
    ),
    live_evidence_claim_count: provider_live_cli_count_live_claims(cases),
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn ProviderLiveCliCoverageReport::passes(
  self : ProviderLiveCliCoverageReport,
) -> Bool {
  self.schema == provider_live_cli_coverage_schema() &&
  self.case_count == self.expected_case_count &&
  self.expected_case_count == 84 &&
  self.provider_count == 2 &&
  self.target_count == 2 &&
  self.handoff_count == provider_handoff_evidence_report().handoff_count &&
  self.handoff_count == 42 &&
  self.windows_case_count == 42 &&
  self.linux_case_count == 42 &&
  self.moonecat_case_count == 20 &&
  self.profinet_case_count == 64 &&
  self.ethercat_case_count == 20 &&
  self.profinet_dcp_case_count == 14 &&
  self.profinet_helper_case_count == 10 &&
  self.profinet_rt_pcap_case_count == 24 &&
  self.profinet_root_facade_case_count == 16 &&
  self.dry_run_ready_count == 68 &&
  self.live_command_ready_count == 68 &&
  self.windows_live_ready_count == 34 &&
  self.linux_live_ready_count == 34 &&
  self.moonecat_live_ready_count == 20 &&
  self.profinet_live_ready_count == 48 &&
  self.blocked_provider_cli_unavailable_count == 16 &&
  self.blocked_missing_provider_args_count == 0 &&
  self.unexpected_policy_failure_count == 0 &&
  self.expected_block_failure_count == 0 &&
  self.target_pair_failure_count == 0 &&
  self.may_open_device_when_run_count == self.live_command_ready_count &&
  self.executes_live_io_now_count == 0 &&
  self.external_runner_failure_count == 0 &&
  self.protocol_stack_dependency_failure_count == 0 &&
  self.provider_harness_boundary_failure_count == 0 &&
  self.live_evidence_claim_count == 0 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
fn provider_live_cli_expected_case_count() -> Int {
  provider_handoff_evidence_report().handoff_count * 2
}

///|
fn provider_live_cli_append_moonecat_cases(
  cases : Array[ProviderLiveCliCoverageCase],
) -> Unit {
  for handoff in @moonecat.moonecat_live_command_handoffs() {
    provider_live_cli_append_target_cases(
      cases,
      "moonecat",
      handoff.command,
      "ethercat",
      true,
      provider_live_cli_sample_args("moonecat", handoff.command),
    )
  }
}

///|
fn provider_live_cli_append_profinet_cases(
  cases : Array[ProviderLiveCliCoverageCase],
) -> Unit {
  for handoff in @profinet.profinet_dcp_live_command_handoffs() {
    provider_live_cli_append_target_cases(
      cases,
      "profinet",
      handoff.command,
      "profinet-dcp",
      true,
      provider_live_cli_sample_args("profinet", handoff.command),
    )
  }
  for handoff in @profinet.profinet_helper_live_command_handoffs() {
    provider_live_cli_append_target_cases(
      cases,
      "profinet",
      handoff.command,
      "profinet-helper",
      true,
      provider_live_cli_sample_args("profinet", handoff.command),
    )
  }
  for handoff in @profinet.profinet_rt_pcap_live_command_handoffs() {
    provider_live_cli_append_target_cases(
      cases,
      "profinet",
      handoff.command,
      "profinet-rt-pcap",
      true,
      provider_live_cli_sample_args("profinet", handoff.command),
    )
  }
  for handoff in @profinet.profinet_root_facade_native_handoffs() {
    provider_live_cli_append_target_cases(
      cases,
      "profinet",
      handoff.command,
      "profinet-root-facade",
      false,
      [],
    )
  }
}

///|
fn provider_live_cli_append_target_cases(
  cases : Array[ProviderLiveCliCoverageCase],
  provider : String,
  command : String,
  family : String,
  expected_cli_available : Bool,
  provider_args : Array[String],
) -> Unit {
  cases.push({
    provider,
    command,
    family,
    target: "windows-npcap",
    provider_args,
    expected_cli_available,
  })
  cases.push({
    provider,
    command,
    family,
    target: "linux-raw",
    provider_args,
    expected_cli_available,
  })
}

///|
fn provider_live_cli_count_dry_ready(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    provider_live_cli_dry_report(case_).status == "dry-run-command-ready"
  })
}

///|
fn provider_live_cli_count_live_ready(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_live_ready_where(cases, fn(_) { true })
}

///|
fn provider_live_cli_count_live_ready_where(
  cases : ArrayView[ProviderLiveCliCoverageCase],
  predicate : (ProviderLiveCliCoverageCase) -> Bool,
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    predicate(case_) &&
    provider_live_cli_live_report(case_).status == "live-command-ready"
  })
}

///|
fn provider_live_cli_count_blocked_cli(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    provider_live_cli_dry_report(case_).status ==
    "blocked-provider-cli-unavailable" &&
    provider_live_cli_live_report(case_).status ==
    "blocked-provider-cli-unavailable"
  })
}

///|
fn provider_live_cli_count_missing_args(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    provider_live_cli_live_report(case_).status ==
    "blocked-missing-provider-args"
  })
}

///|
fn provider_live_cli_count_unexpected_policy_failures(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    case_.expected_cli_available &&
    (
      provider_live_cli_dry_report(case_).policy_failure_count != 0 ||
      provider_live_cli_live_report(case_).policy_failure_count != 0
    )
  })
}

///|
fn provider_live_cli_count_expected_block_failures(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    !case_.expected_cli_available &&
    (
      provider_live_cli_dry_report(case_).status !=
      "blocked-provider-cli-unavailable" ||
      provider_live_cli_live_report(case_).status !=
      "blocked-provider-cli-unavailable" ||
      provider_live_cli_live_report(case_).may_open_device_when_run
    )
  })
}

///|
fn provider_live_cli_count_may_open(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    provider_live_cli_live_report(case_).may_open_device_when_run
  })
}

///|
fn provider_live_cli_count_executes_now(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    provider_live_cli_dry_report(case_).executes_live_io_now ||
    provider_live_cli_live_report(case_).executes_live_io_now
  })
}

///|
fn provider_live_cli_count_external_runner_failures(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    case_.expected_cli_available &&
    (
      !provider_live_cli_dry_report(case_).requires_external_runner ||
      !provider_live_cli_live_report(case_).requires_external_runner
    )
  })
}

///|
fn provider_live_cli_count_protocol_dependency_failures(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    provider_live_cli_dry_report(case_).protocol_stack_dependency != "none" ||
    provider_live_cli_live_report(case_).protocol_stack_dependency != "none"
  })
}

///|
fn provider_live_cli_count_boundary_failures(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    !provider_live_cli_dry_report(case_).provider_harness_boundary_ok ||
    !provider_live_cli_live_report(case_).provider_harness_boundary_ok
  })
}

///|
fn provider_live_cli_count_live_claims(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    provider_live_cli_dry_report(case_).live_evidence_claim ||
    provider_live_cli_live_report(case_).live_evidence_claim
  })
}

///|
fn provider_live_cli_target_pair_failures(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  let mut count = 0
  for case_ in cases {
    if provider_live_cli_count_command_target(
        cases,
        case_.provider,
        case_.command,
        "windows-npcap",
      ) !=
      1 {
      count += 1
    }
    if provider_live_cli_count_command_target(
        cases,
        case_.provider,
        case_.command,
        "linux-raw",
      ) !=
      1 {
      count += 1
    }
  }
  count
}

///|
fn provider_live_cli_provider_count(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_bool_count(
    provider_live_cli_count_provider(cases, "moonecat") > 0,
  ) +
  provider_live_cli_bool_count(
    provider_live_cli_count_provider(cases, "profinet") > 0,
  )
}

///|
fn provider_live_cli_target_count(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  provider_live_cli_bool_count(
    provider_live_cli_count_target(cases, "windows-npcap") > 0,
  ) +
  provider_live_cli_bool_count(
    provider_live_cli_count_target(cases, "linux-raw") > 0,
  )
}

///|
fn provider_live_cli_unique_handoff_count(
  cases : ArrayView[ProviderLiveCliCoverageCase],
) -> Int {
  let mut count = 0
  for case_ in cases {
    if provider_live_cli_count_provider_command_before(
        cases,
        case_.provider,
        case_.command,
        case_,
      ) ==
      0 {
      count += 1
    }
  }
  count
}

///|
fn provider_live_cli_count_provider_command_before(
  cases : ArrayView[ProviderLiveCliCoverageCase],
  provider : String,
  command : String,
  needle : ProviderLiveCliCoverageCase,
) -> Int {
  let mut count = 0
  for case_ in cases {
    if case_ == needle {
      return count
    }
    if case_.provider == provider && case_.command == command {
      count += 1
    }
  }
  count
}

///|
fn provider_live_cli_count_provider(
  cases : ArrayView[ProviderLiveCliCoverageCase],
  provider : String,
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) { case_.provider == provider })
}

///|
fn provider_live_cli_count_target(
  cases : ArrayView[ProviderLiveCliCoverageCase],
  target : String,
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) { case_.target == target })
}

///|
fn provider_live_cli_count_command_target(
  cases : ArrayView[ProviderLiveCliCoverageCase],
  provider : String,
  command : String,
  target : String,
) -> Int {
  provider_live_cli_count_cases(cases, fn(case_) {
    case_.provider == provider &&
    case_.command == command &&
    case_.target == target
  })
}

///|
fn provider_live_cli_count_cases(
  cases : ArrayView[ProviderLiveCliCoverageCase],
  predicate : (ProviderLiveCliCoverageCase) -> Bool,
) -> Int {
  let mut count = 0
  for case_ in cases {
    if predicate(case_) {
      count += 1
    }
  }
  count
}

///|
fn provider_live_cli_dry_report(
  case_ : ProviderLiveCliCoverageCase,
) -> ProviderHarnessLiveExecutionHandoffReport {
  provider_harness_live_execution_handoff_report(
    provider_harness_live_run_plan_report(
      provider_harness_live_run_request(
        case_.provider,
        case_.command,
        case_.target,
        "",
        false,
        "",
        "_build/provider-live-cli-coverage",
      ),
    ),
    [],
  )
}

///|
fn provider_live_cli_live_report(
  case_ : ProviderLiveCliCoverageCase,
) -> ProviderHarnessLiveExecutionHandoffReport {
  let iface = provider_live_cli_interface_for_target(case_.target)
  provider_harness_live_execution_handoff_report(
    provider_harness_live_run_plan_report(
      provider_harness_live_run_request(
        case_.provider,
        case_.command,
        case_.target,
        iface,
        true,
        iface,
        "_build/provider-live-cli-coverage",
      ),
    ),
    case_.provider_args,
  )
}

///|
fn provider_live_cli_interface_for_target(target : String) -> String {
  if target == "windows-npcap" {
    "\\Device\\NPF_{ISOCHRONON_TEST}"
  } else if target == "linux-raw" {
    "eth0"
  } else {
    "<INTERFACE_NAME>"
  }
}

///|
fn provider_live_cli_sample_args(
  provider : String,
  command : String,
) -> Array[String] {
  if provider == "moonecat" {
    match command {
      "read-sii" => ["--position", "0"]
      "state" => ["--state", "op"]
      "diagnosis" => ["--station", "1"]
      "od" => ["--station", "1"]
      "startup-trace" => ["--station", "1"]
      _ => []
    }
  } else if provider == "profinet" {
    match command {
      "scan" => []
      "lldp-capture" => []
      "alarm-listen" => []
      "get" => ["01:02:03:04:05:06"]
      "set-name" => ["01:02:03:04:05:06", "iso-device"]
      "set-ip" =>
        ["01:02:03:04:05:06", "192.168.0.20", "255.255.255.0", "192.168.0.1"]
      "observe-set-name" => ["01:02:03:04:05:06", "iso-device"]
      "observe-set-ip" =>
        ["01:02:03:04:05:06", "192.168.0.20", "255.255.255.0", "192.168.0.1"]
      "validate-device" => ["01:02:03:04:05:06", "--gsd", "device.gsdml"]
      "rpc-probe" => ["192.168.0.10"]
      "snmp-get" => ["192.168.0.10"]
      "dhcp-discover-live" => ["--hostname", "isochronon"]
      "pcap-baseline" =>
        ["baseline", "_build/provider-live-cli-coverage/live.pcap"]
      _ => ["192.168.0.10"]
    }
  } else {
    []
  }
}

///|
fn provider_live_cli_bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}
