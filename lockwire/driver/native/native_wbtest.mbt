///|
test "native pcap writer smoke does not require live nic" {
  let report = native_link_stub_report()
  assert_true(report.native_backend_present)
  assert_true(report.highres_clock_available)
  assert_true(report.pcap_writer_available)
  let start = highres_micros()
  let writer = NativePcapWriter::open("_build/lockwire-native-link-smoke.pcap")
  let frame : Bytes = [
    0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x02, 0x00, 0x00, 0x00, 0x00, 0x01, 0x88,
    0x92, 0x4c, 0x57,
  ]
  assert_eq(writer.write_packet_at(frame, 1, 250), frame.length())
  assert_eq(writer.write_packet(frame), frame.length())
  writer.close()
  assert_true(highres_micros() >= start)
}

///|
test "native udp loopback smoke does not require live nic" {
  let report = native_link_stub_report()
  assert_true(report.native_backend_present)
  assert_true(report.udp_socket_adapter_implemented)
  let smoke = native_udp_loopback_smoke()
  assert_true(smoke.passes())
  assert_eq(smoke.sent_len, 6)
  assert_eq(smoke.received_len, 6)
  assert_true(!smoke.live_nic_evidence)
}

///|
test "native udp receive timeout is benign" {
  let socket = NativeUdpSocket::open_loopback()
  let got = socket.receive(20)
  assert_true(got.is_empty())
  socket.close()
  assert_eq(native_last_error_code(), 1)
}

///|
test "native npcap runtime probe does not require live capture" {
  let probe = native_npcap_runtime_probe()
  assert_true(probe.native_backend_present)
  assert_true(probe.passes_no_live_boundary())
  assert_true(!probe.live_capture_evidence)
  if probe.npcap_runtime_available {
    assert_true(probe.npcap_probe_implemented)
    assert_true(probe.interface_listing_supported)
  }
}
