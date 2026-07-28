///|
test "profinet master harness descriptor is provider owned" {
  let descriptor = profinet_minimal_master_harness()
  assert_eq(descriptor.provider_id, "profinet_master")
  assert_eq(descriptor.stack_family, "profinet")
  assert_true(descriptor.provider_owned_delivery)
  assert_true(!descriptor.lockwire_owns_protocol_semantics)
  assert_true(descriptor.passes_against(@driver.native_link_driver_catalog()))
  assert_true(descriptor.uses_driver("lockwire.native.udp.windows"))
}

///|
test "profinet master harness descriptor can be consumed by lockwire" {
  let descriptor = profinet_minimal_master_harness()
  let report = @driver.validate_master_harness_descriptors(
    [descriptor],
    seed=712,
  )
  assert_true(report.passes())
  assert_eq(report.descriptor_count, 1)
  let trace = @driver.provider_master_harness_trace_fixture(
    [descriptor],
    seed=712,
  )
  assert_eq(trace.len(), 1)
  assert_eq(
    trace.events[0].label,
    "driver.master.provider.profinet_master.profinet.master.controller.profinet_master.minimal_controller",
  )
}

///|
test "profinet lockwire io bindings cover legacy ffi packages" {
  let report = profinet_lockwire_io_binding_report()
  assert_true(report.passes())
  assert_eq(report.raw_frame_binding_count, 2)
  assert_eq(report.udp_binding_count, 2)
  assert_eq(report.pcap_binding_count, 1)
  assert_eq(report.clock_binding_count, 1)
  assert_eq(report.interface_listing_binding_count, 2)
  assert_eq(report.direct_profinet_import_count, 0)
  assert_true(report.protocol_import_free)
  assert_true(!report.live_evidence_present)
}

///|
test "profinet lockwire io bindings reference native sessions" {
  let bindings = profinet_lockwire_io_bindings()
  assert_eq(bindings.length(), 8)
  assert_true(
    bindings.any(fn(binding) {
      binding.legacy_symbol == "@rawnet.RawSocket" &&
      binding.lockwire_session_id == "native.link-session.npcap" &&
      binding.lockwire_api_symbol == "@native.NativeNpcapLinkSession"
    }),
  )
  assert_true(
    bindings.any(fn(binding) {
      binding.legacy_symbol == "@rawnet.RawSocket" &&
      binding.lockwire_session_id == "native.link-session.raw-socket" &&
      binding.lockwire_api_symbol == "@native.NativeRawSocketLinkSession"
    }),
  )
  assert_true(
    bindings.any(fn(binding) {
      binding.legacy_symbol == "@udpnet.UdpSocket" &&
      binding.lockwire_session_id == "native.link-session.udp" &&
      binding.lockwire_api_symbol == "@native.NativeUdpLinkSession"
    }),
  )
  assert_true(
    bindings.any(fn(binding) {
      binding.legacy_symbol == "@pcapdump.PcapWriter" &&
      binding.lockwire_api_symbol == "@native.NativePcapWriter"
    }),
  )
  assert_true(
    bindings.any(fn(binding) {
      binding.id ==
      "profinet.rawnet.windows_npcap_interface_listing.to_lockwire_listing" &&
      binding.lockwire_driver_id == "lockwire.native.npcap.raw-frame" &&
      binding.lockwire_api_symbol ==
      "@native.native_npcap_interface_list_report"
    }),
  )
  assert_true(
    bindings.any(fn(binding) {
      binding.id ==
      "profinet.rawnet.linux_raw_socket_interface_listing.to_lockwire_listing" &&
      binding.lockwire_driver_id == "lockwire.native.raw-socket.raw-frame" &&
      binding.lockwire_api_symbol ==
      "@native.native_raw_socket_interface_list_report"
    }),
  )
}

///|
test "profinet rawnet deletion gaps cleared by lockwire live capability" {
  let bindings = profinet_lockwire_io_bindings()
  let gap_count = bindings
    .filter(fn(binding) { binding.delete_blocked_by_gap })
    .length()
  assert_eq(gap_count, 0)
  assert_true(bindings.all(fn(binding) { binding.gap_note == "" }))
  assert_true(
    bindings.any(fn(binding) {
      binding.id == "profinet.rawnet.clock.to_lockwire_highres_clock" &&
      binding.lockwire_session_id == "native.clock.highres"
    }),
  )
  assert_true(
    bindings.all(fn(binding) {
      binding.live_open_default_allowed == false &&
      binding.provider_wrapper_required
    }),
  )
}

///|
test "profinet dcp live command handoffs stay provider owned" {
  let handoffs = profinet_dcp_live_command_handoffs()
  assert_eq(handoffs.length(), 7)
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "scan" &&
      handoff.cli_surface.contains("scan --iface") &&
      handoff.legacy_surface.contains("@lib.scan_dcp_devices_text")
    }),
  )
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "validate-device" &&
      handoff.legacy_surface.contains("@lib.validate_")
    }),
  )
  assert_true(
    handoffs.all(fn(handoff) {
      handoff.protocol_stage == "DCP" &&
      handoff.required_binding_id.contains("profinet.rawnet.") &&
      handoff.capability == "profinet-dcp-live" &&
      handoff.manual_evidence_slot.contains("manual-dcp-") &&
      handoff.provider_harness_entry.contains(
        "profinet_dcp_live_command_handoffs",
      ) &&
      !handoff.live_open_default_allowed &&
      !handoff.lockwire_dependency_in_profinet
    }),
  )
}

///|
test "profinet helper live command handoffs stay provider owned" {
  let handoffs = profinet_helper_live_command_handoffs()
  assert_eq(handoffs.length(), 5)
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "snmp-get" &&
      handoff.legacy_surface.contains("@udpnet.UdpSocket")
    }),
  )
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "dhcp-discover-live" &&
      handoff.required_binding_id.contains("profinet.rawnet.") &&
      handoff.required_binding_id.contains("profinet.udpnet.")
    }),
  )
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "alarm-listen" &&
      handoff.protocol_stage == "alarm path helper"
    }),
  )
  assert_true(
    handoffs.all(fn(handoff) {
      handoff.provider_harness_entry.contains(
        "profinet_helper_live_command_handoffs",
      ) &&
      handoff.capability == "profinet-helper-live" &&
      handoff.manual_evidence_slot.contains("manual-helper-") &&
      !handoff.live_open_default_allowed &&
      !handoff.lockwire_dependency_in_profinet
    }),
  )
}

///|
test "profinet rt pcap live command handoffs stay provider owned" {
  let handoffs = profinet_rt_pcap_live_command_handoffs()
  assert_eq(handoffs.length(), 12)
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "rpc-b4" &&
      handoff.protocol_stage == "RT exchange" &&
      handoff.required_binding_id.contains(
        "profinet.rawnet.clock.to_lockwire_highres_clock",
      )
    }),
  )
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "pcap-baseline" &&
      handoff.protocol_stage == "recording artifact" &&
      handoff.required_binding_id.contains(
        "profinet.pcapdump.to_lockwire_writer",
      )
    }),
  )
  assert_true(
    handoffs.all(fn(handoff) {
      handoff.provider_harness_entry.contains(
        "profinet_rt_pcap_live_command_handoffs",
      ) &&
      handoff.capability == "profinet-rt-pcap-live" &&
      handoff.manual_evidence_slot.contains("manual-rt-pcap-") &&
      !handoff.live_open_default_allowed &&
      !handoff.lockwire_dependency_in_profinet
    }),
  )
}

///|
test "profinet root facade native handoffs stay provider owned" {
  let handoffs = profinet_root_facade_native_handoffs()
  assert_eq(handoffs.length(), 8)
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "scan_dcp_devices_text" &&
      handoff.cli_surface.contains("mokomoking2501/profinet_master") &&
      handoff.legacy_surface.contains("@rawnet.RawSocket")
    }),
  )
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command ==
      "validate_scanned_devices_against_gsd_file_with_timings" &&
      handoff.legacy_surface.contains("GSD validation")
    }),
  )
  assert_true(
    handoffs.all(fn(handoff) {
      handoff.protocol_stage == "DCP root facade" &&
      handoff.provider_harness_entry.contains(
        "profinet_root_facade_native_handoffs",
      ) &&
      handoff.required_binding_id.contains("profinet.rawnet.") &&
      handoff.capability == "profinet-root-facade-live" &&
      handoff.manual_evidence_slot.contains("manual-root-facade-") &&
      !handoff.live_open_default_allowed &&
      !handoff.lockwire_dependency_in_profinet
    }),
  )
}
