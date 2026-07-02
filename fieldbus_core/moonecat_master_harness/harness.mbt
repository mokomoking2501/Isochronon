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
  lockwire_session_kind : @native.NativeLinkSessionKind?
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
      lockwire_session_kind: Some(@native.NativeSessionNpcap),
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
      lockwire_session_kind: Some(@native.NativeSessionRawSocket),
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
      lockwire_session_kind: None,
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
      lockwire_session_kind: None,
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
      binding.lockwire_session_kind != None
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
    native_session_catalog_passes: @native.native_link_session_catalog_report().passes(),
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
  let catalog = @native.native_link_session_catalog()
  let mut count = 0
  for binding in bindings {
    match binding.lockwire_session_kind {
      Some(kind) =>
        if !catalog.any(fn(session) {
            session.id == binding.lockwire_session_id && session.kind == kind
          }) {
          count += 1
        }
      None => ()
    }
  }
  count
}
