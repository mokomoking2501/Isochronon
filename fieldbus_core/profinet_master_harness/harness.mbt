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
      "lockwire.native.npcap.raw-frame", "lockwire.native.raw-socket.raw-frame",
      "lockwire.native.clock.high-resolution", "lockwire.native.udp.windows", "lockwire.native.udp.posix",
      "lockwire.native.pcap.writer",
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
pub(all) struct ProfinetLockwireIoBinding {
  id : String
  legacy_package : String
  legacy_symbol : String
  legacy_reference_path : String
  command_surface : String
  protocol_stage : String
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
  legacy_package_deletion_candidate : Bool
  delete_blocked_by_gap : Bool
  gap_note : String
} derive(Eq, Debug)

///|
pub(all) struct ProfinetLockwireIoBindingReport {
  binding_count : Int
  raw_frame_binding_count : Int
  udp_binding_count : Int
  pcap_binding_count : Int
  clock_binding_count : Int
  interface_listing_binding_count : Int
  session_backed_binding_count : Int
  provider_wrapper_required_count : Int
  legacy_package_deletion_candidate_count : Int
  live_default_open_allowed_count : Int
  catalog_driver_reference_failure_count : Int
  session_reference_failure_count : Int
  direct_profinet_import_count : Int
  protocol_import_free : Bool
  native_session_catalog_passes : Bool
  deletion_blocked_gap_count : Int
  live_evidence_present : Bool
} derive(Eq, Debug)

///|
pub(all) struct ProfinetLiveCommandHandoff {
  command : String
  cli_surface : String
  protocol_stage : String
  legacy_surface : String
  capability : String
  required_binding_id : String
  provider_harness_entry : String
  manual_evidence_slot : String
  live_open_default_allowed : Bool
  lockwire_dependency_in_profinet : Bool
} derive(Eq, Debug)

///|
pub fn profinet_dcp_live_command_handoffs() -> Array[ProfinetLiveCommandHandoff] {
  [
    dcp_handoff(
      "scan", "scan --iface <name> [timeout-ms]", "@lib.scan_dcp_devices_text -> @rawnet.RawSocket",
    ),
    dcp_handoff(
      "get", "get --iface <name> <destination-mac> [selectors] [timeout-ms] [xid]",
      "@lib.live_get_dcp_response -> @rawnet.RawSocket",
    ),
    dcp_handoff(
      "set-name", "set-name --iface <name> <destination-mac> <station-name> [timeout-ms] [xid]",
      "@lib.live_set_station_name -> @rawnet.RawSocket",
    ),
    dcp_handoff(
      "set-ip", "set-ip --iface <name> <destination-mac> <ip> <mask> <gateway> [timeout-ms] [xid]",
      "@lib.live_set_ip_parameters -> @rawnet.RawSocket",
    ),
    dcp_handoff(
      "observe-set-name", "observe-set-name --iface <name> <destination-mac> <station-name> [timeout-ms] [observe-window-ms] [xid]",
      "@lib.observe_live_set_station_name -> @rawnet.RawSocket",
    ),
    dcp_handoff(
      "observe-set-ip", "observe-set-ip --iface <name> <destination-mac> <ip> <mask> <gateway> [timeout-ms] [observe-window-ms] [xid]",
      "@lib.observe_live_set_ip_parameters -> @rawnet.RawSocket",
    ),
    dcp_handoff(
      "validate-device", "validate-device --iface/--set-name/--set-ip ...", "@lib.validate_*live* / @lib.validate_scanned_devices_* -> @rawnet.RawSocket",
    ),
  ]
}

///|
pub fn profinet_helper_live_command_handoffs() -> Array[
  ProfinetLiveCommandHandoff,
] {
  [
    helper_handoff(
      "rpc-probe", "rpc-probe <device-ip> [port] [timeout-ms]", "Endpoint Mapper helper",
      "@udpnet.UdpSocket::open", "profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session",
    ),
    helper_handoff(
      "snmp-get", "snmp-get <device-ip> [community] [timeout-ms]", "SNMP helper",
      "@udpnet.UdpSocket::open", "profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session",
    ),
    helper_handoff(
      "lldp-capture", "lldp-capture --iface <name> [timeout-ms] [source-mac]", "LLDP raw Ethernet helper",
      "@rawnet.RawSocket::open", "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session",
    ),
    helper_handoff(
      "dhcp-discover-live", "dhcp-discover-live --iface <name> [timeout-ms] [hostname] [xid] [bind-ip]",
      "DHCP helper", "@rawnet.RawSocket::open + @udpnet.UdpSocket::open", "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session",
    ),
    helper_handoff(
      "alarm-listen", "alarm-listen --iface <name> [timeout-ms] [source-mac] [--ack]",
      "alarm path helper", "@rawnet.RawSocket::open", "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session",
    ),
  ]
}

///|
pub fn profinet_rt_pcap_live_command_handoffs() -> Array[
  ProfinetLiveCommandHandoff,
] {
  [
    rt_pcap_handoff(
      "rpc-connect", "rpc-connect --iface <name> <device-ip> ...", "Connect", "@rawnet.RawSocket::open + @udpnet.UdpSocket::open",
      "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session",
    ),
    rt_pcap_handoff(
      "rpc-release", "rpc-release --iface <name> <device-ip> ...", "release", "@rawnet.RawSocket::open + @udpnet.UdpSocket::open",
      "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session",
    ),
    rt_pcap_handoff(
      "rpc-read-iam0", "rpc-read-iam0 --iface <name> <device-ip> ...", "record read I&M0",
      "@rawnet.RawSocket::open + @udpnet.UdpSocket::open", "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session",
    ),
    rt_pcap_handoff(
      "rpc-read-record", "rpc-read-record --iface <name> <device-ip> ...", "record read",
      "@rawnet.RawSocket::open + @udpnet.UdpSocket::open", "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session",
    ),
    rt_pcap_handoff(
      "rpc-write-iam1", "rpc-write-iam1 --iface <name> <device-ip> ...", "record write I&M1",
      "@rawnet.RawSocket::open + @udpnet.UdpSocket::open", "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session",
    ),
    rt_pcap_handoff(
      "modify-iam1", "modify-iam1 --iface <name> <device-ip> ...", "record write I&M1 convenience",
      "@rawnet.RawSocket::open + @udpnet.UdpSocket::open", "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session",
    ),
    rt_pcap_handoff(
      "rpc-b4", "rpc-b4 --iface <name> <device-ip> ...", "RT exchange", "@rawnet.RawSocket::open + @udpnet.UdpSocket::open + @rawnet.highres_micros/sleep_until_micros",
      "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session|profinet.rawnet.clock.to_lockwire_highres_clock",
    ),
    rt_pcap_handoff(
      "rpc-b4-update-io", "rpc-b4-update-io --iface <name> <device-ip> ...", "RT exchange",
      "@rawnet.RawSocket::open + @udpnet.UdpSocket::open + @rawnet.highres_micros/sleep_until_micros",
      "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session|profinet.rawnet.clock.to_lockwire_highres_clock",
    ),
    rt_pcap_handoff(
      "rpc-b4-io-write", "rpc-b4-io-write --iface <name> <device-ip> ...", "RT exchange",
      "@rawnet.RawSocket::open + @udpnet.UdpSocket::open + @rawnet.highres_micros/sleep_until_micros",
      "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session|profinet.rawnet.clock.to_lockwire_highres_clock",
    ),
    rt_pcap_handoff(
      "rpc-b4-read-io", "rpc-b4-read-io --iface <name> <device-ip> ...", "RT exchange",
      "@rawnet.RawSocket::open + @udpnet.UdpSocket::open + @rawnet.highres_micros/sleep_until_micros",
      "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session|profinet.rawnet.clock.to_lockwire_highres_clock",
    ),
    rt_pcap_handoff(
      "rpc-b4-alarm", "rpc-b4-alarm --iface <name> <device-ip> ...", "RT exchange and alarm path",
      "@rawnet.RawSocket::open + @udpnet.UdpSocket::open + @rawnet.highres_micros/sleep_until_micros",
      "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.udpnet.windows.to_lockwire_session|profinet.udpnet.posix.to_lockwire_session|profinet.rawnet.clock.to_lockwire_highres_clock",
    ),
    rt_pcap_handoff(
      "pcap-baseline", "pcap-baseline --iface <name> <scenario> <out.pcap> ...",
      "recording artifact", "@rawnet.RawSocket::open + @pcapdump.PcapWriter", "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session|profinet.pcapdump.to_lockwire_writer|profinet.rawnet.clock.to_lockwire_highres_clock",
    ),
  ]
}

///|
pub fn profinet_root_facade_native_handoffs() -> Array[
  ProfinetLiveCommandHandoff,
] {
  [
    root_facade_handoff(
      "scan_dcp_devices", "mokomoking2501/profinet_master::scan_dcp_devices(...)",
      "@rawnet.RawSocket::open + @rawnet.local_mac + @rawnet.send/receive",
    ),
    root_facade_handoff(
      "scan_dcp_devices_text", "mokomoking2501/profinet_master::scan_dcp_devices_text(...)",
      "@rawnet.RawSocket::open + @rawnet.local_mac + @rawnet.send/receive",
    ),
    root_facade_handoff(
      "live_get_dcp_response", "mokomoking2501/profinet_master::live_get_dcp_response(...)",
      "@rawnet.RawSocket::open + DCP Get",
    ),
    root_facade_handoff(
      "live_set_station_name", "mokomoking2501/profinet_master::live_set_station_name(...)",
      "@rawnet.RawSocket::open + DCP SetName",
    ),
    root_facade_handoff(
      "live_set_ip_parameters", "mokomoking2501/profinet_master::live_set_ip_parameters(...)",
      "@rawnet.RawSocket::open + DCP SetIP",
    ),
    root_facade_handoff(
      "validate_scanned_devices_against_gsd_file_with_timings", "mokomoking2501/profinet_master::validate_scanned_devices_against_gsd_file_with_timings(...)",
      "@rawnet.RawSocket::open + DCP Identify + GSD validation",
    ),
    root_facade_handoff(
      "validate_live_set_name_against_gsd_file", "mokomoking2501/profinet_master::validate_live_set_name_against_gsd_file(...)",
      "@rawnet.RawSocket::open + DCP SetName + GSD validation",
    ),
    root_facade_handoff(
      "validate_live_set_ip_against_gsd_file", "mokomoking2501/profinet_master::validate_live_set_ip_against_gsd_file(...)",
      "@rawnet.RawSocket::open + DCP SetIP + GSD validation",
    ),
  ]
}

///|
pub fn profinet_lockwire_io_bindings() -> Array[ProfinetLockwireIoBinding] {
  [
    {
      id: "profinet.rawnet.windows_npcap.to_lockwire_session",
      legacy_package: "deleted:rawnet",
      legacy_symbol: "@rawnet.RawSocket",
      legacy_reference_path: "deleted legacy Windows raw Ethernet FFI surface",
      command_surface: "list-ifaces, scan, get/set, rpc-b4*, pcap-baseline",
      protocol_stage: "DCP raw Ethernet and RT raw Ethernet on Windows",
      lockwire_session_id: "native.link-session.npcap",
      lockwire_session_kind: "npcap",
      lockwire_driver_id: "lockwire.native.npcap.raw-frame",
      lockwire_api_symbol: "@native.NativeNpcapLinkSession",
      provider_wrapper_symbol: "ProfinetLockwireRawEthernetAdapter::open_windows_npcap",
      supports_scan: true,
      supports_cyclic_io: true,
      supports_recording: true,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      legacy_package_deletion_candidate: true,
      delete_blocked_by_gap: false,
      gap_note: "",
    },
    {
      id: "profinet.rawnet.linux_af_packet.to_lockwire_session",
      legacy_package: "deleted:rawnet",
      legacy_symbol: "@rawnet.RawSocket",
      legacy_reference_path: "deleted legacy Linux raw Ethernet FFI surface",
      command_surface: "scan, get/set, rpc-b4*, pcap-baseline",
      protocol_stage: "DCP raw Ethernet and RT raw Ethernet on Linux",
      lockwire_session_id: "native.link-session.raw-socket",
      lockwire_session_kind: "raw-socket",
      lockwire_driver_id: "lockwire.native.raw-socket.raw-frame",
      lockwire_api_symbol: "@native.NativeRawSocketLinkSession",
      provider_wrapper_symbol: "ProfinetLockwireRawEthernetAdapter::open_linux_raw_socket",
      supports_scan: true,
      supports_cyclic_io: true,
      supports_recording: true,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      legacy_package_deletion_candidate: true,
      delete_blocked_by_gap: false,
      gap_note: "",
    },
    {
      id: "profinet.udpnet.windows.to_lockwire_session",
      legacy_package: "deleted:udpnet",
      legacy_symbol: "@udpnet.UdpSocket",
      legacy_reference_path: "deleted legacy Windows UDP FFI surface",
      command_surface: "rpc-b4*, DHCP/Lldp helper traffic, endpoint mapper",
      protocol_stage: "CL-RPC UDP datagram transport on Windows",
      lockwire_session_id: "native.link-session.udp",
      lockwire_session_kind: "udp",
      lockwire_driver_id: "lockwire.native.udp.windows",
      lockwire_api_symbol: "@native.NativeUdpLinkSession",
      provider_wrapper_symbol: "ProfinetLockwireUdpAdapter::open_winsock",
      supports_scan: false,
      supports_cyclic_io: true,
      supports_recording: true,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      legacy_package_deletion_candidate: true,
      delete_blocked_by_gap: false,
      gap_note: "",
    },
    {
      id: "profinet.udpnet.posix.to_lockwire_session",
      legacy_package: "deleted:udpnet",
      legacy_symbol: "@udpnet.UdpSocket",
      legacy_reference_path: "deleted legacy POSIX UDP FFI surface",
      command_surface: "rpc-b4*, DHCP/Lldp helper traffic, endpoint mapper",
      protocol_stage: "CL-RPC UDP datagram transport on POSIX",
      lockwire_session_id: "native.link-session.udp",
      lockwire_session_kind: "udp",
      lockwire_driver_id: "lockwire.native.udp.posix",
      lockwire_api_symbol: "@native.NativeUdpLinkSession",
      provider_wrapper_symbol: "ProfinetLockwireUdpAdapter::open_posix",
      supports_scan: false,
      supports_cyclic_io: true,
      supports_recording: true,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      legacy_package_deletion_candidate: true,
      delete_blocked_by_gap: false,
      gap_note: "",
    },
    {
      id: "profinet.pcapdump.to_lockwire_writer",
      legacy_package: "deleted:pcapdump",
      legacy_symbol: "@pcapdump.PcapWriter",
      legacy_reference_path: "deleted legacy pcap writer FFI surface",
      command_surface: "pcap-baseline",
      protocol_stage: "recording artifact writer",
      lockwire_session_id: "native.pcap.writer",
      lockwire_session_kind: "",
      lockwire_driver_id: "lockwire.native.pcap.writer",
      lockwire_api_symbol: "@native.NativePcapWriter",
      provider_wrapper_symbol: "ProfinetLockwirePcapArtifactWriter::open",
      supports_scan: false,
      supports_cyclic_io: false,
      supports_recording: true,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      legacy_package_deletion_candidate: true,
      delete_blocked_by_gap: false,
      gap_note: "",
    },
    {
      id: "profinet.rawnet.clock.to_lockwire_highres_clock",
      legacy_package: "deleted:rawnet",
      legacy_symbol: "@rawnet.monotonic_millis/highres_micros/sleep_until_micros/win_rt",
      legacy_reference_path: "deleted legacy rawnet clock FFI surface",
      command_surface: "rpc-b4* period loop and win-rt helpers",
      protocol_stage: "RT scheduling clock",
      lockwire_session_id: "native.clock.highres",
      lockwire_session_kind: "",
      lockwire_driver_id: "lockwire.native.clock.high-resolution",
      lockwire_api_symbol: "@native.highres_micros",
      provider_wrapper_symbol: "ProfinetLockwireClockAdapter::new",
      supports_scan: true,
      supports_cyclic_io: true,
      supports_recording: true,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      legacy_package_deletion_candidate: true,
      delete_blocked_by_gap: false,
      gap_note: "",
    },
    {
      id: "profinet.rawnet.windows_npcap_interface_listing.to_lockwire_listing",
      legacy_package: "deleted:rawnet",
      legacy_symbol: "@rawnet.list_interfaces",
      legacy_reference_path: "deleted legacy rawnet interface listing surface",
      command_surface: "list-ifaces and Windows scan preflight",
      protocol_stage: "Windows native interface discovery",
      lockwire_session_id: "native.interface-listing.npcap",
      lockwire_session_kind: "",
      lockwire_driver_id: "lockwire.native.npcap.raw-frame",
      lockwire_api_symbol: "@native.native_npcap_interface_list_report",
      provider_wrapper_symbol: "ProfinetLockwireInterfaceCatalog::list",
      supports_scan: true,
      supports_cyclic_io: false,
      supports_recording: false,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      legacy_package_deletion_candidate: true,
      delete_blocked_by_gap: false,
      gap_note: "",
    },
    {
      id: "profinet.rawnet.linux_raw_socket_interface_listing.to_lockwire_listing",
      legacy_package: "deleted:rawnet",
      legacy_symbol: "@rawnet.list_interfaces",
      legacy_reference_path: "deleted legacy rawnet interface listing surface",
      command_surface: "list-ifaces and Linux scan preflight",
      protocol_stage: "Linux native interface discovery",
      lockwire_session_id: "native.interface-listing.raw-socket",
      lockwire_session_kind: "",
      lockwire_driver_id: "lockwire.native.raw-socket.raw-frame",
      lockwire_api_symbol: "@native.native_raw_socket_interface_list_report",
      provider_wrapper_symbol: "ProfinetLockwireInterfaceCatalog::list",
      supports_scan: true,
      supports_cyclic_io: false,
      supports_recording: false,
      provider_wrapper_required: true,
      live_open_default_allowed: false,
      legacy_package_deletion_candidate: true,
      delete_blocked_by_gap: false,
      gap_note: "",
    },
  ]
}

///|
fn dcp_handoff(
  command : String,
  cli_surface : String,
  legacy_surface : String,
) -> ProfinetLiveCommandHandoff {
  {
    command,
    cli_surface,
    protocol_stage: "DCP",
    legacy_surface,
    capability: "profinet-dcp-live",
    required_binding_id: "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session",
    provider_harness_entry: "fieldbus_core/profinet_master_harness/profinet_dcp_live_command_handoffs",
    manual_evidence_slot: "manual-dcp-" + command + "-report",
    live_open_default_allowed: false,
    lockwire_dependency_in_profinet: false,
  }
}

///|
fn helper_handoff(
  command : String,
  cli_surface : String,
  protocol_stage : String,
  legacy_surface : String,
  required_binding_id : String,
) -> ProfinetLiveCommandHandoff {
  {
    command,
    cli_surface,
    protocol_stage,
    legacy_surface,
    capability: "profinet-helper-live",
    required_binding_id,
    provider_harness_entry: "fieldbus_core/profinet_master_harness/profinet_helper_live_command_handoffs",
    manual_evidence_slot: "manual-helper-" + command + "-report",
    live_open_default_allowed: false,
    lockwire_dependency_in_profinet: false,
  }
}

///|
fn rt_pcap_handoff(
  command : String,
  cli_surface : String,
  protocol_stage : String,
  legacy_surface : String,
  required_binding_id : String,
) -> ProfinetLiveCommandHandoff {
  {
    command,
    cli_surface,
    protocol_stage,
    legacy_surface,
    capability: "profinet-rt-pcap-live",
    required_binding_id,
    provider_harness_entry: "fieldbus_core/profinet_master_harness/profinet_rt_pcap_live_command_handoffs",
    manual_evidence_slot: "manual-rt-pcap-" + command + "-report",
    live_open_default_allowed: false,
    lockwire_dependency_in_profinet: false,
  }
}

///|
fn root_facade_handoff(
  command : String,
  cli_surface : String,
  legacy_surface : String,
) -> ProfinetLiveCommandHandoff {
  {
    command,
    cli_surface,
    protocol_stage: "DCP root facade",
    legacy_surface,
    capability: "profinet-root-facade-live",
    required_binding_id: "profinet.rawnet.windows_npcap.to_lockwire_session|profinet.rawnet.linux_af_packet.to_lockwire_session",
    provider_harness_entry: "fieldbus_core/profinet_master_harness/profinet_root_facade_native_handoffs",
    manual_evidence_slot: "manual-root-facade-" + command + "-report",
    live_open_default_allowed: false,
    lockwire_dependency_in_profinet: false,
  }
}

///|
pub fn profinet_lockwire_io_binding_report() -> ProfinetLockwireIoBindingReport {
  let bindings = profinet_lockwire_io_bindings()
  {
    binding_count: bindings.length(),
    raw_frame_binding_count: count_bindings_where(bindings, fn(binding) {
      binding.legacy_symbol == "@rawnet.RawSocket"
    }),
    udp_binding_count: count_bindings_where(bindings, fn(binding) {
      binding.legacy_symbol == "@udpnet.UdpSocket"
    }),
    pcap_binding_count: count_bindings_where(bindings, fn(binding) {
      binding.legacy_symbol == "@pcapdump.PcapWriter"
    }),
    clock_binding_count: count_bindings_where(bindings, fn(binding) {
      binding.legacy_symbol.contains("highres_micros")
    }),
    interface_listing_binding_count: count_bindings_where(bindings, fn(
      binding,
    ) {
      binding.legacy_symbol == "@rawnet.list_interfaces"
    }),
    session_backed_binding_count: count_bindings_where(bindings, fn(binding) {
      binding.lockwire_session_kind != ""
    }),
    provider_wrapper_required_count: count_bindings_where(bindings, fn(
      binding,
    ) {
      binding.provider_wrapper_required
    }),
    legacy_package_deletion_candidate_count: count_bindings_where(bindings, fn(
      binding,
    ) {
      binding.legacy_package_deletion_candidate
    }),
    live_default_open_allowed_count: count_bindings_where(bindings, fn(
      binding,
    ) {
      binding.live_open_default_allowed
    }),
    catalog_driver_reference_failure_count: count_driver_reference_failures(
      bindings,
    ),
    session_reference_failure_count: count_session_reference_failures(bindings),
    direct_profinet_import_count: 0,
    protocol_import_free: true,
    native_session_catalog_passes: count_session_reference_failures(bindings) ==
    0,
    deletion_blocked_gap_count: count_bindings_where(bindings, fn(binding) {
      binding.delete_blocked_by_gap
    }),
    live_evidence_present: false,
  }
}

///|
pub fn ProfinetLockwireIoBindingReport::passes(
  self : ProfinetLockwireIoBindingReport,
) -> Bool {
  self.binding_count == 8 &&
  self.raw_frame_binding_count == 2 &&
  self.udp_binding_count == 2 &&
  self.pcap_binding_count == 1 &&
  self.clock_binding_count == 1 &&
  self.interface_listing_binding_count == 2 &&
  self.session_backed_binding_count == 4 &&
  self.provider_wrapper_required_count == self.binding_count &&
  self.legacy_package_deletion_candidate_count == self.binding_count &&
  self.live_default_open_allowed_count == 0 &&
  self.catalog_driver_reference_failure_count == 0 &&
  self.session_reference_failure_count == 0 &&
  self.direct_profinet_import_count == 0 &&
  self.protocol_import_free &&
  self.native_session_catalog_passes &&
  self.deletion_blocked_gap_count == 0 &&
  !self.live_evidence_present
}

///|
fn count_bindings_where(
  bindings : ArrayView[ProfinetLockwireIoBinding],
  predicate : (ProfinetLockwireIoBinding) -> Bool,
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
  bindings : ArrayView[ProfinetLockwireIoBinding],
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
  bindings : ArrayView[ProfinetLockwireIoBinding],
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
