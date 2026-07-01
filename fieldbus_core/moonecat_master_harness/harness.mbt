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
