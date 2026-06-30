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
