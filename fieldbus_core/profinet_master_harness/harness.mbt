///|
/// PROFINET minimal-controller harness descriptor.
///
/// This package owns the provider delivery metadata. Lockwire only consumes the
/// neutral descriptor shape and validates referenced driver ids.

///|
pub fn package_id() -> String {
  "fieldbus_core/profinet_master_harness"
}

///|
pub fn profinet_minimal_master_harness() -> @driver.LinkMasterHarnessDescriptor {
  {
    id: "profinet_master.minimal_controller",
    provider_id: "profinet_master",
    stack_id: "profinet.master.controller",
    stack_family: "profinet",
    descriptor_path: "fieldbus_core/profinet_master_harness/harness.mbt",
    protocol_stack_path: "profinet_master",
    master_control_path: "profinet_master/cmd/main/rpc_connect.mbt",
    driver_ids: [
      "profinet.rawnet.raw_ethernet", "profinet.rawnet.highres_clock", "profinet.udpnet.winsock_udp",
      "profinet.udpnet.bsd_udp", "profinet.pcapdump.capture_writer",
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
