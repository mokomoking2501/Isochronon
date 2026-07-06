///|
test "moonecat live scan report captures no-live contract on wasm fallback" {
  let report = moonecat_live_scan_report(
    @native.NpcapKind,
    "eth0",
    false,
    timeout_ns=10_000_000L,
  )
  assert_true(report.passes())
  assert_eq(report.backend, "npcap")
  assert_eq(report.interface_name, "eth0")
  assert_true(!report.live_opened)
  assert_eq(report.device_count, 0)
  assert_true(!report.timed_out)
  let lines = moonecat_live_scan_report_lines(report)
  assert_eq(lines[0], "schema=moonecat.live-scan.v1")
  assert_true(lines.contains("backend=npcap"))
  assert_true(lines.contains("interface=eth0"))
  assert_true(lines.contains("live_opened=false"))
}

///|
test "moonecat live scan report for linux raw socket backend" {
  let report = moonecat_live_scan_report(
    @native.RawSocketKind,
    "eth1",
    false,
    timeout_ns=10_000_000L,
  )
  assert_eq(report.backend, "raw-socket")
  assert_eq(report.interface_name, "eth1")
  assert_true(!report.live_opened)
  assert_eq(report.device_count, 0)
}

///|
test "moonecat live scan report with allow-live still no-live on wasm fallback" {
  let report = moonecat_live_scan_report(
    @native.NpcapKind,
    "\\Device\\NPF_{test}",
    true,
    timeout_ns=10_000_000L,
  )
  assert_true(report.passes())
  assert_true(!report.live_opened)
  assert_eq(report.device_count, 0)
  assert_true(report.error_code != 0)
}

///|
test "moonecat live scan report lines are stable and schema-versioned" {
  let report = moonecat_live_scan_report(
    @native.RawSocketKind,
    "wlan0",
    false,
    timeout_ns=5_000_000L,
  )
  let lines = moonecat_live_scan_report_lines(report)
  assert_eq(lines.length(), 9)
  assert_true(lines.contains("backend=raw-socket"))
  assert_true(lines.contains("interface=wlan0"))
  assert_true(lines.contains("local_mac_length=0"))
  assert_true(lines.contains("device_count=0"))
  assert_true(lines.contains("timed_out=false"))
}

///|
test "moonecat live transport kind labels" {
  assert_eq(@live.live_transport_kind_label(@native.NpcapKind), "npcap")
  assert_eq(
    @live.live_transport_kind_label(@native.RawSocketKind),
    "raw-socket",
  )
}

///|
test "moonecat trait open requires explicit backend kind" {
  try {
    let _nic : LockwireNic = @hal.Nic::open_("eth0")
    fail("expected explicit backend kind requirement")
  } catch {
    @hal.EcError::ConfigMismatch(message) =>
      assert_true(message.contains("open_with_backend"))
    _ => fail("expected ConfigMismatch")
  }
}
