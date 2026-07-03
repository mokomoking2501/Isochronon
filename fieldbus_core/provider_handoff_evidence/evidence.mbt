///|
/// Provider handoff evidence policy extracted from the PowerShell manifest
/// checker into MoonBit tests.
///
/// This package validates the provider-owned handoff seam. It does not read
/// files, execute shell commands, open NICs, or replace live artifact hashes.

///|
pub fn package_id() -> String {
  "fieldbus_core/provider_handoff_evidence"
}

///|
pub fn provider_handoff_evidence_schema() -> String {
  "fieldbus_core.provider-handoff-evidence-policy.v1"
}

///|
pub(all) struct ProviderHandoffEvidenceReport {
  schema : String
  status : String
  provider_harness_boundary : String
  protocol_stack_dependency : String
  provider_count : Int
  handoff_count : Int
  evidence_slot_count : Int
  live_default_open_allowed_count : Int
  lockwire_dependency_count : Int
  live_evidence_present_count : Int
  provider_boundary_failure_count : Int
  blank_capability_count : Int
  blank_binding_count : Int
  blank_evidence_slot_count : Int
  canonical_line_count : Int
  policy_digest : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct MultitargetBottomLayerEvidenceReport {
  schema : String
  status : String
  target_count : Int
  windows_target_count : Int
  linux_target_count : Int
  stm32_threadx_target_count : Int
  host_no_live_plan_ready_count : Int
  embedded_blocked_target_count : Int
  live_locked_count : Int
  live_evidence_present_count : Int
  driver_reference_failure_count : Int
  hal_reference_failure_count : Int
  os_reference_failure_count : Int
  reactor_reference_failure_count : Int
  threadx_requirement_count : Int
  threadx_blocked_requirement_count : Int
  threadx_live_evidence_present_count : Int
  threadx_missing_hook_reference_count : Int
  expected_shell_command_log_count : Int
  canonical_line_count : Int
  policy_digest : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn provider_handoff_evidence_report() -> ProviderHandoffEvidenceReport {
  let moonecat_report = @moonecat.moonecat_live_command_ownership_report()
  let profinet_report = @profinet.profinet_lockwire_io_binding_report()
  let moonecat_handoffs = @moonecat.moonecat_live_command_handoffs()
  let profinet_dcp = @profinet.profinet_dcp_live_command_handoffs()
  let profinet_helper = @profinet.profinet_helper_live_command_handoffs()
  let profinet_rt_pcap = @profinet.profinet_rt_pcap_live_command_handoffs()
  let profinet_root = @profinet.profinet_root_facade_native_handoffs()
  let canonical = provider_handoff_evidence_lines()
  let handoff_count = moonecat_handoffs.length() +
    profinet_dcp.length() +
    profinet_helper.length() +
    profinet_rt_pcap.length() +
    profinet_root.length()
  {
    schema: provider_handoff_evidence_schema(),
    status: "handoff-manifest-ready",
    provider_harness_boundary: "fieldbus_core/*_harness",
    protocol_stack_dependency: "none",
    provider_count: 2,
    handoff_count,
    evidence_slot_count: count_moonecat_handoffs_where(moonecat_handoffs, fn(
      handoff,
    ) {
      handoff.manual_evidence_slot != ""
    }) +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      handoff.manual_evidence_slot != ""
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      handoff.manual_evidence_slot != ""
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      handoff.manual_evidence_slot != ""
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      handoff.manual_evidence_slot != ""
    }),
    live_default_open_allowed_count: moonecat_report.live_default_open_allowed_count +
    profinet_report.live_default_open_allowed_count +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      handoff.live_open_default_allowed
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      handoff.live_open_default_allowed
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      handoff.live_open_default_allowed
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      handoff.live_open_default_allowed
    }),
    lockwire_dependency_count: moonecat_report.lockwire_dependency_in_moonecat_count +
    profinet_report.direct_profinet_import_count +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      handoff.lockwire_dependency_in_profinet
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      handoff.lockwire_dependency_in_profinet
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      handoff.lockwire_dependency_in_profinet
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      handoff.lockwire_dependency_in_profinet
    }),
    live_evidence_present_count: bool_count(
      moonecat_report.live_evidence_present,
    ) +
    bool_count(profinet_report.live_evidence_present),
    provider_boundary_failure_count: count_moonecat_handoffs_where(
      moonecat_handoffs,
      fn(handoff) {
        !handoff.provider_harness_entry.has_prefix("fieldbus_core/")
      },
    ) +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      !handoff.provider_harness_entry.has_prefix("fieldbus_core/")
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      !handoff.provider_harness_entry.has_prefix("fieldbus_core/")
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      !handoff.provider_harness_entry.has_prefix("fieldbus_core/")
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      !handoff.provider_harness_entry.has_prefix("fieldbus_core/")
    }),
    blank_capability_count: count_moonecat_handoffs_where(moonecat_handoffs, fn(
      handoff,
    ) {
      handoff.capability == ""
    }) +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      handoff.capability == ""
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      handoff.capability == ""
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      handoff.capability == ""
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      handoff.capability == ""
    }),
    blank_binding_count: count_moonecat_handoffs_where(moonecat_handoffs, fn(
      handoff,
    ) {
      handoff.required_binding_id == ""
    }) +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      handoff.required_binding_id == ""
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      handoff.required_binding_id == ""
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      handoff.required_binding_id == ""
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      handoff.required_binding_id == ""
    }),
    blank_evidence_slot_count: handoff_count -
    (
      count_moonecat_handoffs_where(moonecat_handoffs, fn(handoff) {
        handoff.manual_evidence_slot != ""
      }) +
      count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
        handoff.manual_evidence_slot != ""
      }) +
      count_profinet_handoffs_where(profinet_helper, fn(handoff) {
        handoff.manual_evidence_slot != ""
      }) +
      count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
        handoff.manual_evidence_slot != ""
      }) +
      count_profinet_handoffs_where(profinet_root, fn(handoff) {
        handoff.manual_evidence_slot != ""
      })
    ),
    canonical_line_count: canonical.length(),
    policy_digest: stable_lines_digest(canonical),
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn multitarget_bottom_layer_evidence_report(
  seed? : Int = 757,
) -> MultitargetBottomLayerEvidenceReport {
  let readiness = @driver.link_readiness_matrix_report(seed~)
  let targets = @driver.link_readiness_targets()
  let threadx = @hal.threadx_evidence_plan_report()
  let canonical = multitarget_bottom_layer_evidence_lines(seed~)
  {
    schema: "lockwire.multitarget-link-evidence-policy.v1",
    status: "handoff-suite-ready",
    target_count: readiness.target_count,
    windows_target_count: readiness.windows_target_count,
    linux_target_count: readiness.linux_target_count,
    stm32_threadx_target_count: readiness.stm32_threadx_target_count,
    host_no_live_plan_ready_count: count_readiness_targets_where(targets, fn(
      target,
    ) {
      !target.is_embedded() && target.no_live_plan_ready
    }),
    embedded_blocked_target_count: count_readiness_targets_where(targets, fn(
      target,
    ) {
      target.is_embedded() &&
      target.requires_threadx &&
      target.requires_bsp &&
      target.requires_hardware &&
      target.live_validation_locked &&
      !target.no_live_plan_ready &&
      !target.live_evidence_present
    }),
    live_locked_count: readiness.live_locked_count,
    live_evidence_present_count: bool_count(readiness.live_evidence_present),
    driver_reference_failure_count: readiness.driver_reference_failure_count,
    hal_reference_failure_count: readiness.hal_reference_failure_count,
    os_reference_failure_count: readiness.os_reference_failure_count,
    reactor_reference_failure_count: readiness.reactor_reference_failure_count,
    threadx_requirement_count: threadx.requirement_count,
    threadx_blocked_requirement_count: threadx.blocked_count,
    threadx_live_evidence_present_count: threadx.live_evidence_present_count,
    threadx_missing_hook_reference_count: threadx.missing_hook_reference_count,
    expected_shell_command_log_count: 8,
    canonical_line_count: canonical.length(),
    policy_digest: stable_lines_digest(canonical),
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn ProviderHandoffEvidenceReport::passes(
  self : ProviderHandoffEvidenceReport,
) -> Bool {
  self.schema == provider_handoff_evidence_schema() &&
  self.status == "handoff-manifest-ready" &&
  self.provider_harness_boundary == "fieldbus_core/*_harness" &&
  self.protocol_stack_dependency == "none" &&
  self.provider_count == 2 &&
  self.handoff_count == 42 &&
  self.evidence_slot_count == self.handoff_count &&
  self.live_default_open_allowed_count == 0 &&
  self.lockwire_dependency_count == 0 &&
  self.live_evidence_present_count == 0 &&
  self.provider_boundary_failure_count == 0 &&
  self.blank_capability_count == 0 &&
  self.blank_binding_count == 0 &&
  self.blank_evidence_slot_count == 0 &&
  self.canonical_line_count == self.provider_count + self.handoff_count &&
  self.policy_digest > 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn MultitargetBottomLayerEvidenceReport::passes(
  self : MultitargetBottomLayerEvidenceReport,
) -> Bool {
  self.schema == "lockwire.multitarget-link-evidence-policy.v1" &&
  self.status == "handoff-suite-ready" &&
  self.target_count == 3 &&
  self.windows_target_count == 1 &&
  self.linux_target_count == 1 &&
  self.stm32_threadx_target_count == 1 &&
  self.host_no_live_plan_ready_count == 2 &&
  self.embedded_blocked_target_count == 1 &&
  self.live_locked_count == self.target_count &&
  self.live_evidence_present_count == 0 &&
  self.driver_reference_failure_count == 0 &&
  self.hal_reference_failure_count == 0 &&
  self.os_reference_failure_count == 0 &&
  self.reactor_reference_failure_count == 0 &&
  self.threadx_requirement_count == 10 &&
  self.threadx_blocked_requirement_count == self.threadx_requirement_count &&
  self.threadx_live_evidence_present_count == 0 &&
  self.threadx_missing_hook_reference_count == 0 &&
  self.expected_shell_command_log_count == 8 &&
  self.canonical_line_count == self.target_count + 1 &&
  self.policy_digest > 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn provider_handoff_evidence_lines() -> Array[String] {
  let lines : Array[String] = []
  append_moonecat_lines(lines)
  append_profinet_lines(lines)
  lines
}

///|
pub fn multitarget_bottom_layer_evidence_lines(
  seed? : Int = 757,
) -> Array[String] {
  let lines : Array[String] = []
  let readiness = @driver.link_readiness_matrix_report(seed~)
  for target in @driver.link_readiness_targets() {
    lines.push(
      "target=\{target.kind.label()} id=\{target.id} host_os=\{target.host_os} raw=\{bool_text(target.supports_raw_frame)} udp=\{bool_text(target.supports_udp)} pcap=\{bool_text(target.supports_pcap_artifact)} frame_pool=\{bool_text(target.supports_frame_pool)} live_locked=\{bool_text(target.live_validation_locked)} no_live_plan_ready=\{bool_text(target.no_live_plan_ready)} live_evidence_present=\{bool_text(target.live_evidence_present)}",
    )
  }
  let threadx = @hal.threadx_evidence_plan_report()
  lines.push(
    "threadx requirements=\{threadx.requirement_count} blocked=\{threadx.blocked_count} live_evidence_present=\{threadx.live_evidence_present_count} missing_hook_reference=\{threadx.missing_hook_reference_count} readiness_digest=\{readiness.digest.state_digest}",
  )
  lines
}

///|
pub fn stable_lines_digest(lines : ArrayView[String]) -> Int {
  let mut digest = 17
  let modulus = 2_147_483_647
  for line in lines {
    let bytes = @utf8.encode(line)
    for byte in bytes {
      digest = (digest * 31 + byte.to_int()) % modulus
    }
    digest = (digest * 31 + 10) % modulus
  }
  digest
}

///|
fn count_readiness_targets_where(
  targets : ArrayView[@driver.LinkReadinessTarget],
  predicate : (@driver.LinkReadinessTarget) -> Bool,
) -> Int {
  let mut count = 0
  for target in targets {
    if predicate(target) {
      count += 1
    }
  }
  count
}

///|
fn append_moonecat_lines(lines : Array[String]) -> Unit {
  let report = @moonecat.moonecat_live_command_ownership_report()
  lines.push(
    "provider=moonecat handoffs=\{report.handoff_count} live_default_open_allowed_count=\{report.live_default_open_allowed_count} lockwire_dependency_count=\{report.lockwire_dependency_in_moonecat_count} live_evidence_present=\{bool_text(report.live_evidence_present)}",
  )
  for handoff in @moonecat.moonecat_live_command_handoffs() {
    lines.push(
      "handoff provider=moonecat command=\{handoff.command} capability=\{handoff.capability} binding=\{handoff.required_binding_id} evidence=\{handoff.manual_evidence_slot} entry=\{handoff.provider_harness_entry}",
    )
  }
}

///|
fn append_profinet_lines(lines : Array[String]) -> Unit {
  let report = @profinet.profinet_lockwire_io_binding_report()
  lines.push(
    "provider=profinet bindings=\{report.binding_count} legacy_deletion_candidates=\{report.legacy_package_deletion_candidate_count} live_default_open_allowed_count=\{report.live_default_open_allowed_count} lockwire_dependency_count=\{report.direct_profinet_import_count} live_evidence_present=\{bool_text(report.live_evidence_present)}",
  )
  append_profinet_group_lines(
    lines,
    "dcp",
    @profinet.profinet_dcp_live_command_handoffs(),
  )
  append_profinet_group_lines(
    lines,
    "helper",
    @profinet.profinet_helper_live_command_handoffs(),
  )
  append_profinet_group_lines(
    lines,
    "rt-pcap",
    @profinet.profinet_rt_pcap_live_command_handoffs(),
  )
  append_profinet_group_lines(
    lines,
    "root-facade",
    @profinet.profinet_root_facade_native_handoffs(),
  )
}

///|
fn append_profinet_group_lines(
  lines : Array[String],
  group : String,
  handoffs : ArrayView[@profinet.ProfinetLiveCommandHandoff],
) -> Unit {
  for handoff in handoffs {
    lines.push(
      "handoff provider=profinet group=\{group} command=\{handoff.command} capability=\{handoff.capability} binding=\{handoff.required_binding_id} evidence=\{handoff.manual_evidence_slot} entry=\{handoff.provider_harness_entry}",
    )
  }
}

///|
fn count_moonecat_handoffs_where(
  handoffs : ArrayView[@moonecat.MoonEcatLiveCommandHandoff],
  predicate : (@moonecat.MoonEcatLiveCommandHandoff) -> Bool,
) -> Int {
  let mut count = 0
  for handoff in handoffs {
    if predicate(handoff) {
      count += 1
    }
  }
  count
}

///|
fn count_profinet_handoffs_where(
  handoffs : ArrayView[@profinet.ProfinetLiveCommandHandoff],
  predicate : (@profinet.ProfinetLiveCommandHandoff) -> Bool,
) -> Int {
  let mut count = 0
  for handoff in handoffs {
    if predicate(handoff) {
      count += 1
    }
  }
  count
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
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
