///|
test "native link stub report keeps live adapters locked" {
  let report = native_link_stub_report()
  assert_true(report.passes_local_smoke_boundary())
  assert_true(report.lockwire_owns_c_stubs)
  assert_true(report.local_pcap_writer_smoke_safe)
  assert_true(report.live_nic_smoke_locked)
  assert_true(!report.raw_socket_adapter_implemented)
  assert_eq(report.frame_pool_available, report.native_backend_present)
  assert_eq(
    report.udp_socket_adapter_implemented,
    report.native_backend_present,
  )
  assert_true(!report.npcap_runtime_adapter_implemented)
}
