///|
test "profinet live scan report captures no-live contract on wasm fallback" {
  let report = live_scan_dcp_report(
    @native.NpcapKind,
    "eth0",
    false,
    timeout_ms=10,
    xid=7,
  )
  assert_true(report.passes())
  assert_eq(report.backend, "npcap")
  assert_eq(report.interface_name, "eth0")
  assert_true(!report.live_opened)
  assert_eq(report.device_count, 0)
  assert_true(!report.timed_out)
  let lines = profinet_live_scan_report_lines(report)
  assert_eq(lines[0], "schema=profinet.live-scan.v1")
  assert_true(lines.contains("backend=npcap"))
  assert_true(lines.contains("interface=eth0"))
  assert_true(lines.contains("live_opened=false"))
}

///|
test "profinet live scan report for linux raw socket backend" {
  let report = live_scan_dcp_report(
    @native.RawSocketKind,
    "eth1",
    false,
    timeout_ms=10,
  )
  assert_eq(report.backend, "raw-socket")
  assert_eq(report.interface_name, "eth1")
  assert_true(!report.live_opened)
  assert_eq(report.device_count, 0)
}

///|
test "profinet live scan report with allow-live still no-live on wasm fallback" {
  let report = live_scan_dcp_report(
    @native.NpcapKind,
    "\\Device\\NPF_{test}",
    true,
    timeout_ms=10,
  )
  assert_true(report.passes())
  assert_true(!report.live_opened)
  assert_eq(report.device_count, 0)
  assert_true(report.error_code != 0)
}

///|
test "profinet live scan report lines are stable and schema-versioned" {
  let report = live_scan_dcp_report(
    @native.RawSocketKind,
    "wlan0",
    false,
    timeout_ms=5,
  )
  let lines = profinet_live_scan_report_lines(report)
  assert_eq(lines.length(), 9)
  assert_true(lines.contains("backend=raw-socket"))
  assert_true(lines.contains("interface=wlan0"))
  assert_true(lines.contains("local_mac_length=0"))
  assert_true(lines.contains("device_count=0"))
  assert_true(lines.contains("timed_out=false"))
}

///|
test "profinet clock adapter exposes lockwire clock surface" {
  let clock = ProfinetLockwireClockAdapter::new()
  let micros = clock.now_micros()
  assert_true(micros >= 0L)
  let millis = clock.now_millis()
  assert_true(millis >= 0L)
  let sleep_rc = clock.sleep_until(0L)
  assert_true(sleep_rc <= 0)
  ignore(clock.win_rt_supported())
  let rt_rc = clock.set_win_rt_affinity((0).reinterpret_as_uint(), 0)
  assert_true(rt_rc <= 0)
}

///|
test "profinet live transport kind labels" {
  assert_eq(@live.live_transport_kind_label(@native.NpcapKind), "npcap")
  assert_eq(
    @live.live_transport_kind_label(@native.RawSocketKind),
    "raw-socket",
  )
}
