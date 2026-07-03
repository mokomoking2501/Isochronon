///|
/// MoonECAT minimal-master harness descriptor.
///
/// This package owns the provider delivery metadata. Lockwire only consumes the
/// neutral descriptor shape and validates referenced driver ids.

///|
pub fn package_id() -> String {
  "fieldbus_core/moonecat_master_harness"
}

///|
pub fn moonecat_minimal_master_harness() -> @driver.LinkMasterHarnessDescriptor {
  {
    id: "moonecat.minimal_ethercat_master",
    provider_id: "moonecat",
    stack_id: "ethercat.master.runtime",
    stack_family: "ethercat",
    descriptor_path: "fieldbus_core/moonecat_master_harness/harness.mbt",
    protocol_stack_path: "MoonECAT/runtime",
    master_control_path: "MoonECAT/runtime/run.mbt",
    driver_ids: [
      "moonecat.windows_npcap.raw_frame", "moonecat.linux_raw_socket.raw_frame",
      "moonecat.native.zero_copy_frame_pool",
    ],
    supports_scan: true,
    supports_cyclic_io: true,
    supports_recording: true,
    minimal_master_candidate: true,
    live_validation_locked: true,
    provider_owned_delivery: true,
    lockwire_owns_protocol_semantics: false,
  }
}

///|
pub(all) struct MoonEcatLockwireSessionBinding {
  id : String
  hal_trait : String
  moonecat_native_symbol : String
  moonecat_reference_path : String
  lockwire_session_id : String
  lockwire_session_kind : String
  lockwire_driver_id : String
  lockwire_api_symbol : String
  provider_wrapper_symbol : String
  supports_scan : Bool
  supports_cyclic_io : Bool
  supports_recording : Bool
  provider_wrapper_required : Bool
  live_open_default_allowed : Bool
  license_boundary : String
} derive(Eq, Debug)

///|
pub(all) struct MoonEcatLockwireSessionBindingReport {
  binding_count : Int
  nic_binding_count : Int
  zero_copy_binding_count : Int
  clock_binding_count : Int
  session_backed_binding_count : Int
  provider_wrapper_required_count : Int
  live_default_open_allowed_count : Int
  driver_reference_failure_count : Int
  session_reference_failure_count : Int
  direct_moonecat_import_count : Int
  native_session_catalog_passes : Bool
  license_boundary_documented : Bool
  live_evidence_present : Bool
} derive(Eq, Debug)

///|
pub(all) struct MoonEcatLiveCommandHandoff {
  command : String
  cli_surface : String
  runtime_entry : String
  capability : String
  required_binding_id : String
  provider_harness_entry : String
  manual_evidence_slot : String
  live_open_default_allowed : Bool
  lockwire_dependency_in_moonecat : Bool
  protocol_runtime_import_free : Bool
} derive(Eq, Debug)

///|
pub(all) struct MoonEcatLiveCommandOwnershipReport {
  handoff_count : Int
  list_interface_count : Int
  scan_capability_count : Int
  cyclic_capability_count : Int
  recording_capability_count : Int
  evidence_slot_count : Int
  live_default_open_allowed_count : Int
  lockwire_dependency_in_moonecat_count : Int
  protocol_runtime_import_free_count : Int
  provider_harness_entry_documented : Bool
  live_evidence_present : Bool
} derive(Eq, Debug)

///|
pub fn moonecat_lockwire_session_bindings() -> Array[
  MoonEcatLockwireSessionBinding,
] {
  [
    {
      id: "moonecat.nic.windows_npcap.to_lockwire_session",
      hal_trait: "@hal.Nic",
      moonecat_native_symbol: "@native.NativeNic::open_with_config(WindowsNpcap)",
      moonecat_reference_path: "MoonECAT/hal/native/native_nic.mbt",
      lockwire_session_id: "native.link-session.npcap",
      lockwire_session_kind: "npcap",
      lockwire_driver_id: "moonecat.windows_npcap.raw_frame",
      lockwire_api_symbol: "@native.NativeNpcapLinkSession",
      provider_wrapper_symbol: "MoonEcatLockwireNicAdapter::open_windows_npcap",
      supports_scan: true,
      supports_cyclic_io: true,
      supports_recording: true,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      license_boundary: "provider-owned adapter; Lockwire consumes descriptor only",
    },
    {
      id: "moonecat.nic.linux_raw_socket.to_lockwire_session",
      hal_trait: "@hal.Nic",
      moonecat_native_symbol: "@native.NativeNic::open_with_config(LinuxRawSocket)",
      moonecat_reference_path: "MoonECAT/hal/native/native_nic.mbt",
      lockwire_session_id: "native.link-session.raw-socket",
      lockwire_session_kind: "raw-socket",
      lockwire_driver_id: "moonecat.linux_raw_socket.raw_frame",
      lockwire_api_symbol: "@native.NativeRawSocketLinkSession",
      provider_wrapper_symbol: "MoonEcatLockwireNicAdapter::open_linux_raw_socket",
      supports_scan: true,
      supports_cyclic_io: true,
      supports_recording: true,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      license_boundary: "provider-owned adapter; Lockwire consumes descriptor only",
    },
    {
      id: "moonecat.zero_copy.frame_pool.to_lockwire_frame_pool",
      hal_trait: "@hal.ZeroCopyNic",
      moonecat_native_symbol: "@native.NativeZeroCopyNic::open_with_config",
      moonecat_reference_path: "MoonECAT/hal/native/native_zero_copy_nic.mbt",
      lockwire_session_id: "native.link-session.frame-pool-route",
      lockwire_session_kind: "",
      lockwire_driver_id: "moonecat.native.zero_copy_frame_pool",
      lockwire_api_symbol: "@native.NativeFramePool::stage_link_session_frame",
      provider_wrapper_symbol: "MoonEcatLockwireZeroCopyNicAdapter::open",
      supports_scan: false,
      supports_cyclic_io: true,
      supports_recording: true,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      license_boundary: "provider-owned adapter; Lockwire frame pool stays native substrate",
    },
    {
      id: "moonecat.clock.highres.to_lockwire_clock",
      hal_trait: "@hal.Clock",
      moonecat_native_symbol: "MoonECAT native clock facade",
      moonecat_reference_path: "MoonECAT/hal/native",
      lockwire_session_id: "native.clock.highres",
      lockwire_session_kind: "",
      lockwire_driver_id: "",
      lockwire_api_symbol: "lockwire native highres clock ABI",
      provider_wrapper_symbol: "MoonEcatLockwireClockAdapter::new",
      supports_scan: true,
      supports_cyclic_io: true,
      supports_recording: true,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      license_boundary: "provider-owned adapter; clock wrapper is not protocol semantics",
    },
  ]
}

///|
pub fn moonecat_live_command_handoffs() -> Array[MoonEcatLiveCommandHandoff] {
  [
    moonecat_handoff(
      "list-if", "list-if --backend native[-windows-npcap|-linux-raw] [--json]",
      "cmd/main list-if native backend handoff", "interface-listing", "moonecat.nic.windows_npcap.to_lockwire_session|moonecat.nic.linux_raw_socket.to_lockwire_session",
      "manual-list-if-manifest",
    ),
    moonecat_handoff(
      "scan", "scan --backend native[-windows-npcap|-linux-raw] --if <interface> [--json]",
      "@runtime.scan", "ethercat-scan", "moonecat.nic.windows_npcap.to_lockwire_session|moonecat.nic.linux_raw_socket.to_lockwire_session",
      "manual-scan-report",
    ),
    moonecat_handoff(
      "validate", "validate --backend native --if <interface> [--eni-json <path>] [--json]",
      "@runtime.validate_configuration", "ethercat-scan-validate", "moonecat.nic.windows_npcap.to_lockwire_session|moonecat.nic.linux_raw_socket.to_lockwire_session",
      "manual-validate-report",
    ),
    moonecat_handoff(
      "run", "run --backend native --if <interface> [--cycles <n>|--until-fault] [--record <path>]",
      "@runtime.run", "ethercat-cyclic-io", "moonecat.nic.windows_npcap.to_lockwire_session|moonecat.nic.linux_raw_socket.to_lockwire_session|moonecat.clock.highres.to_lockwire_clock",
      "manual-run-summary-and-recording",
    ),
    moonecat_handoff(
      "run-zc", "run-zc --backend native --if <interface> [--pool-capacity <n>]",
      "cmd/main run-zc zero-copy runner", "ethercat-zero-copy-cyclic-io", "moonecat.zero_copy.frame_pool.to_lockwire_frame_pool|moonecat.nic.windows_npcap.to_lockwire_session|moonecat.nic.linux_raw_socket.to_lockwire_session",
      "manual-zero-copy-run-summary",
    ),
    moonecat_handoff(
      "read-sii", "read-sii --backend native --if <interface> --position <n> [--json]",
      "cmd/main read-sii runner", "ethercat-sii-read", "moonecat.nic.windows_npcap.to_lockwire_session|moonecat.nic.linux_raw_socket.to_lockwire_session",
      "manual-sii-read-report",
    ),
    moonecat_handoff(
      "state", "state --backend native --if <interface> --state <state> [--station <addr>] [--path]",
      "cmd/main state runner", "ethercat-state-transition", "moonecat.nic.windows_npcap.to_lockwire_session|moonecat.nic.linux_raw_socket.to_lockwire_session",
      "manual-state-transition-report",
    ),
    moonecat_handoff(
      "diagnosis", "diagnosis --backend native --if <interface> --station <addr> [--json]",
      "cmd/main diagnosis runner", "ethercat-diagnosis", "moonecat.nic.windows_npcap.to_lockwire_session|moonecat.nic.linux_raw_socket.to_lockwire_session",
      "manual-diagnosis-report",
    ),
    moonecat_handoff(
      "od", "od --backend native --if <interface> --station <addr> [--index <n>] [--json]",
      "cmd/main OD runner", "ethercat-object-dictionary", "moonecat.nic.windows_npcap.to_lockwire_session|moonecat.nic.linux_raw_socket.to_lockwire_session",
      "manual-od-report",
    ),
    moonecat_handoff(
      "startup-trace", "startup-trace --backend native --if <interface> --station <addr> [--esi-json <path>] [--json]",
      "cmd/main startup-trace runner", "ethercat-startup-trace", "moonecat.nic.windows_npcap.to_lockwire_session|moonecat.nic.linux_raw_socket.to_lockwire_session|moonecat.clock.highres.to_lockwire_clock",
      "manual-startup-trace-report",
    ),
  ]
}

///|
pub fn moonecat_live_command_ownership_report() -> MoonEcatLiveCommandOwnershipReport {
  let handoffs = moonecat_live_command_handoffs()
  {
    handoff_count: handoffs.length(),
    list_interface_count: count_handoffs_where(handoffs, fn(handoff) {
      handoff.capability == "interface-listing"
    }),
    scan_capability_count: count_handoffs_where(handoffs, fn(handoff) {
      handoff.capability.contains("scan")
    }),
    cyclic_capability_count: count_handoffs_where(handoffs, fn(handoff) {
      handoff.capability.contains("cyclic")
    }),
    recording_capability_count: count_handoffs_where(handoffs, fn(handoff) {
      handoff.capability.contains("recording") ||
      handoff.manual_evidence_slot.contains("recording")
    }),
    evidence_slot_count: count_handoffs_where(handoffs, fn(handoff) {
      handoff.manual_evidence_slot != ""
    }),
    live_default_open_allowed_count: count_handoffs_where(handoffs, fn(
      handoff,
    ) {
      handoff.live_open_default_allowed
    }),
    lockwire_dependency_in_moonecat_count: count_handoffs_where(handoffs, fn(
      handoff,
    ) {
      handoff.lockwire_dependency_in_moonecat
    }),
    protocol_runtime_import_free_count: count_handoffs_where(handoffs, fn(
      handoff,
    ) {
      handoff.protocol_runtime_import_free
    }),
    provider_harness_entry_documented: handoffs.all(fn(handoff) {
      handoff.provider_harness_entry ==
      "fieldbus_core/moonecat_master_harness/moonecat_live_command_handoffs"
    }),
    live_evidence_present: false,
  }
}

///|
pub fn MoonEcatLiveCommandOwnershipReport::passes(
  self : MoonEcatLiveCommandOwnershipReport,
) -> Bool {
  self.handoff_count == 10 &&
  self.list_interface_count == 1 &&
  self.scan_capability_count >= 2 &&
  self.cyclic_capability_count == 2 &&
  self.recording_capability_count >= 1 &&
  self.evidence_slot_count == self.handoff_count &&
  self.live_default_open_allowed_count == 0 &&
  self.lockwire_dependency_in_moonecat_count == 0 &&
  self.protocol_runtime_import_free_count == self.handoff_count &&
  self.provider_harness_entry_documented &&
  !self.live_evidence_present
}

///|
pub fn moonecat_lockwire_session_binding_report() -> MoonEcatLockwireSessionBindingReport {
  let bindings = moonecat_lockwire_session_bindings()
  {
    binding_count: bindings.length(),
    nic_binding_count: count_bindings_where(bindings, fn(binding) {
      binding.hal_trait == "@hal.Nic"
    }),
    zero_copy_binding_count: count_bindings_where(bindings, fn(binding) {
      binding.hal_trait == "@hal.ZeroCopyNic"
    }),
    clock_binding_count: count_bindings_where(bindings, fn(binding) {
      binding.hal_trait == "@hal.Clock"
    }),
    session_backed_binding_count: count_bindings_where(bindings, fn(binding) {
      binding.lockwire_session_kind != ""
    }),
    provider_wrapper_required_count: count_bindings_where(bindings, fn(
      binding,
    ) {
      binding.provider_wrapper_required
    }),
    live_default_open_allowed_count: count_bindings_where(bindings, fn(
      binding,
    ) {
      binding.live_open_default_allowed
    }),
    driver_reference_failure_count: count_driver_reference_failures(bindings),
    session_reference_failure_count: count_session_reference_failures(bindings),
    direct_moonecat_import_count: 0,
    native_session_catalog_passes: count_session_reference_failures(bindings) ==
    0,
    license_boundary_documented: bindings.all(fn(binding) {
      binding.license_boundary != ""
    }),
    live_evidence_present: false,
  }
}

///|
pub fn MoonEcatLockwireSessionBindingReport::passes(
  self : MoonEcatLockwireSessionBindingReport,
) -> Bool {
  self.binding_count == 4 &&
  self.nic_binding_count == 2 &&
  self.zero_copy_binding_count == 1 &&
  self.clock_binding_count == 1 &&
  self.session_backed_binding_count == 2 &&
  self.provider_wrapper_required_count == self.binding_count &&
  self.live_default_open_allowed_count == 0 &&
  self.driver_reference_failure_count == 0 &&
  self.session_reference_failure_count == 0 &&
  self.direct_moonecat_import_count == 0 &&
  self.native_session_catalog_passes &&
  self.license_boundary_documented &&
  !self.live_evidence_present
}

///|
fn moonecat_handoff(
  command : String,
  cli_surface : String,
  runtime_entry : String,
  capability : String,
  required_binding_id : String,
  manual_evidence_slot : String,
) -> MoonEcatLiveCommandHandoff {
  {
    command,
    cli_surface,
    runtime_entry,
    capability,
    required_binding_id,
    provider_harness_entry: "fieldbus_core/moonecat_master_harness/moonecat_live_command_handoffs",
    manual_evidence_slot,
    live_open_default_allowed: false,
    lockwire_dependency_in_moonecat: false,
    protocol_runtime_import_free: true,
  }
}

///|
fn count_bindings_where(
  bindings : ArrayView[MoonEcatLockwireSessionBinding],
  predicate : (MoonEcatLockwireSessionBinding) -> Bool,
) -> Int {
  let mut count = 0
  for binding in bindings {
    if predicate(binding) {
      count += 1
    }
  }
  count
}

///|
fn count_handoffs_where(
  handoffs : ArrayView[MoonEcatLiveCommandHandoff],
  predicate : (MoonEcatLiveCommandHandoff) -> Bool,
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
fn count_driver_reference_failures(
  bindings : ArrayView[MoonEcatLockwireSessionBinding],
) -> Int {
  let catalog = @driver.native_link_driver_catalog()
  let mut count = 0
  for binding in bindings {
    if binding.lockwire_driver_id != "" &&
      !catalog.any(fn(spec) { spec.id == binding.lockwire_driver_id }) {
      count += 1
    }
  }
  count
}

///|
fn count_session_reference_failures(
  bindings : ArrayView[MoonEcatLockwireSessionBinding],
) -> Int {
  let mut count = 0
  for binding in bindings {
    if binding.lockwire_session_kind != "" &&
      !lockwire_session_kind_matches(
        binding.lockwire_session_id,
        binding.lockwire_session_kind,
      ) {
      count += 1
    }
  }
  count
}

///|
fn lockwire_session_kind_matches(id : String, kind : String) -> Bool {
  (id == "native.link-session.npcap" && kind == "npcap") ||
  (id == "native.link-session.raw-socket" && kind == "raw-socket") ||
  (id == "native.link-session.udp" && kind == "udp")
}
