///|
test "root package metadata" {
  assert_eq(@lockwire.project_name, "Lockwire")
  assert_eq(@lockwire.framework_name, "Isochronon")
  assert_eq(@lockwire.package_ids().length(), 14)
}

///|
test "driver layer exported through facade" {
  let report = @lockwire.native_link_driver_merge_report(seed=704)
  assert_true(report.passes())
  assert_true(@lockwire.native_link_driver_catalog().length() >= 8)
}

///|
test "native driver stub report exported through facade" {
  let report = @lockwire.native_link_stub_report()
  assert_true(report.lockwire_owns_c_stubs)
  assert_eq(
    report.udp_socket_adapter_implemented,
    report.native_backend_present,
  )
  let probe = @lockwire.native_npcap_runtime_probe()
  assert_true(probe.passes_no_live_boundary())
  assert_true(!probe.live_capture_evidence)
  let live = @lockwire.native_npcap_live_adapter_report()
  assert_true(live.passes_surface_boundary())
  assert_true(!live.live_capture_evidence)
  assert_eq(
    live.set_filter_abi_present,
    live.npcap_live_adapter_surface_implemented,
  )
  let interfaces = @lockwire.native_npcap_parse_interfaces_text(
    "\\Device\\NPF_{A}\tIntel Ethernet\n",
  )
  assert_eq(interfaces.length(), 1)
  assert_eq(interfaces[0].name, "\\Device\\NPF_{A}")
  let interface_report = @lockwire.native_npcap_interface_list_report()
  assert_true(interface_report.passes_no_live_boundary())
  assert_true(!interface_report.live_capture_evidence)
  assert_eq(
    interface_report.interface_count,
    interface_report.interfaces.length(),
  )
  let manual = @lockwire.native_npcap_manual_live_smoke(
    "",
    filter_expression="ether proto 0x88b5",
  )
  assert_true(manual.passes_manual_boundary())
  assert_true(!manual.attempted_open)
  assert_true(!manual.filter_attempted)
  assert_true(!manual.live_capture_evidence)
  let send = @lockwire.native_npcap_manual_send_smoke("\\Device\\NPF_{A}")
  assert_true(send.passes_manual_boundary())
  assert_true(!send.manual_send_allowed)
  assert_true(!send.attempted_open)
  assert_true(!send.live_send_evidence)
  let custom_frame = @lockwire.native_npcap_make_ethernet_smoke_frame(
    ethertype=0x8892,
    payload=[0xde, 0xad, 0xbe, 0xef],
  )
  assert_eq(custom_frame.length(), 60)
  assert_eq(custom_frame[12].to_int(), 0x88)
  assert_eq(custom_frame[13].to_int(), 0x92)
  let raw_frame = @lockwire.native_make_ethernet_smoke_frame(ethertype=0x88b5, payload=[
    0xca, 0xfe,
  ])
  assert_eq(raw_frame.length(), 60)
  assert_eq(raw_frame[12].to_int(), 0x88)
  assert_eq(raw_frame[13].to_int(), 0xb5)
  let raw_surface = @lockwire.native_raw_socket_adapter_report()
  assert_true(raw_surface.passes_surface_boundary())
  assert_true(!raw_surface.live_capture_evidence)
  let raw_interfaces = @lockwire.native_raw_socket_parse_interfaces_text(
    "eth0\tindex=2\n",
  )
  assert_eq(raw_interfaces.length(), 1)
  assert_eq(raw_interfaces[0].name, "eth0")
  let raw_interface_report = @lockwire.native_raw_socket_interface_list_report()
  assert_true(raw_interface_report.passes_no_live_boundary())
  assert_true(!raw_interface_report.live_capture_evidence)
  let raw_manual = @lockwire.native_raw_socket_manual_smoke(
    "eth0",
    frame=raw_frame,
  )
  assert_true(raw_manual.passes_manual_boundary())
  assert_true(!raw_manual.manual_send_allowed)
  assert_true(!raw_manual.attempted_open)
  assert_true(!raw_manual.live_roundtrip_evidence)
  let raw_roundtrip_pcap = @lockwire.native_raw_socket_roundtrip_pcap_artifact(
    "eth0",
    "_build/raw-roundtrip.pcap",
    allow_send=true,
    frame=raw_frame,
  )
  assert_true(raw_roundtrip_pcap.passes_manual_boundary())
  assert_true(raw_roundtrip_pcap.manual_send_allowed)
  assert_true(!raw_roundtrip_pcap.manual_capture_allowed)
  assert_true(!raw_roundtrip_pcap.attempted_open)
  assert_true(!raw_roundtrip_pcap.pcap_write_attempted)
  assert_eq(raw_roundtrip_pcap.frame_len, raw_frame.length())
  assert_true(!raw_roundtrip_pcap.live_roundtrip_pcap_evidence)
  let roundtrip = @lockwire.native_npcap_send_capture_roundtrip(
    "\\Device\\NPF_{A}",
    allow_send=true,
    filter_expression="ether proto 0x88b5",
    frame=custom_frame,
  )
  assert_true(roundtrip.passes_manual_boundary())
  assert_true(roundtrip.manual_send_allowed)
  assert_true(!roundtrip.manual_capture_allowed)
  assert_true(!roundtrip.attempted_open)
  assert_true(!roundtrip.filter_attempted)
  assert_true(!roundtrip.send_attempted)
  assert_true(!roundtrip.capture_attempted)
  assert_eq(roundtrip.frame_len, custom_frame.length())
  assert_true(!roundtrip.live_roundtrip_evidence)
  let roundtrip_pcap = @lockwire.native_npcap_roundtrip_pcap_artifact(
    "\\Device\\NPF_{A}",
    "_build/roundtrip.pcap",
    allow_send=true,
    filter_expression="ether proto 0x88b5",
    frame=custom_frame,
  )
  assert_true(roundtrip_pcap.passes_manual_boundary())
  assert_true(roundtrip_pcap.manual_send_allowed)
  assert_true(!roundtrip_pcap.manual_capture_allowed)
  assert_true(!roundtrip_pcap.attempted_open)
  assert_true(!roundtrip_pcap.filter_attempted)
  assert_true(!roundtrip_pcap.pcap_write_attempted)
  assert_eq(roundtrip_pcap.frame_len, custom_frame.length())
  assert_true(!roundtrip_pcap.live_roundtrip_pcap_evidence)
  let capture = @lockwire.native_npcap_capture_pcap_artifact(
    "\\Device\\NPF_{A}",
    "_build/manual-capture.pcap",
    filter_expression="ether proto 0x88b5",
  )
  assert_true(capture.passes_manual_boundary())
  assert_true(!capture.manual_capture_allowed)
  assert_true(!capture.attempted_open)
  assert_true(!capture.filter_attempted)
  assert_true(!capture.pcap_write_attempted)
  assert_true(!capture.pcap_artifact_evidence)
  assert_true(!capture.live_capture_evidence)
  let capture_pool = @lockwire.native_npcap_capture_frame_pool(
    "\\Device\\NPF_{A}",
    filter_expression="ether proto 0x88b5",
  )
  assert_true(capture_pool.passes_manual_boundary())
  assert_true(!capture_pool.manual_capture_allowed)
  assert_true(!capture_pool.attempted_open)
  assert_true(!capture_pool.filter_attempted)
  assert_true(!capture_pool.frame_pool_attempted)
  assert_true(!capture_pool.frame_pool_capture_evidence)
  assert_true(!capture_pool.live_frame_pool_evidence)
  let frame_pool = @lockwire.native_frame_pool_smoke()
  assert_true(frame_pool.passes_no_live_boundary())
  assert_true(!frame_pool.zero_copy_live_evidence)
  let session_report = @lockwire.native_link_session_catalog_report()
  assert_true(session_report.passes())
  assert_eq(@lockwire.native_link_session_catalog().length(), 3)
  let npcap_config = @lockwire.native_link_session_config(
    @native.NativeSessionNpcap,
  )
  assert_true(!npcap_config.allow_live_open)
  assert_eq(npcap_config.interface_name, "")
}

///|
test "native stub module catalog exported through facade" {
  let report = @lockwire.native_stub_module_report()
  assert_true(report.passes())
  assert_eq(report.module_count, 31)
  assert_eq(@lockwire.native_stub_declared_c_files().length(), 49)
  assert_eq(@lockwire.native_stub_catalog_c_files().length(), 49)
  assert_eq(@lockwire.native_stub_declared_native_ffi_files().length(), 8)
  assert_eq(@lockwire.native_stub_catalog_native_ffi_files().length(), 8)
  assert_eq(@lockwire.native_stub_declared_fallback_ffi_files().length(), 8)
  assert_eq(@lockwire.native_stub_catalog_fallback_ffi_files().length(), 8)
  for entry in @lockwire.native_stub_module_catalog() {
    assert_true(entry.respects_declared_boundary())
  }
}

///|
test "os hal capability gates exported through facade" {
  let os_report = @lockwire.os_capability_report()
  assert_true(os_report.passes())
  assert_eq(os_report.wasm_violation_count, 0)
  let hal_report = @lockwire.hal_capability_report()
  assert_true(hal_report.passes())
  assert_eq(hal_report.wasm_violation_count, 0)
  let threadx_report = @lockwire.threadx_hal_skeleton_report()
  assert_true(threadx_report.passes())
  assert_false(threadx_report.board_evidence_present)
  assert_false(threadx_report.threadx_build_evidence_present)
  let descriptor = @lockwire.threadx_hal_skeleton_descriptor()
  assert_true(descriptor.has_hook_kind(@hal.ThreadxHookFramePool))
  assert_true(descriptor.excludes_package("lockwire/wasm"))
}

///|
test "reactor backend profile gates exported through facade" {
  let report = @lockwire.reactor_backend_report()
  assert_true(report.passes())
  assert_eq(report.catalog_count, 4)
  assert_eq(report.sim_wasm_count, 1)
  assert_eq(report.wasm_violation_count, 0)
  let catalog = @lockwire.reactor_backend_catalog()
  let sim_wasm = @lockwire.capability_profiles()[1]
  assert_eq(sim_wasm.label(), "sim-wasm")
  assert_eq(catalog.length(), 4)
  assert_true(catalog[0].deterministic)
  assert_true(catalog[0].supports_profile(sim_wasm))
  assert_false(catalog[1].supports_profile(sim_wasm))
  assert_true(catalog[1].is_real_only())
}

///|
test "mvp stages exported through facade" {
  let stages = @lockwire.mvp_stages()
  assert_eq(stages.length(), 8)
  assert_eq(@lockwire.mvp_stage_label(stages[0]), "M0 Skeleton")
}

///|
test "benchmark report exported through facade" {
  let report = @lockwire.p2p_benchmark_report(seed=42, backend=@core.SimNative)
  assert_true(report.passes_offline_boundary())
  assert_true(report.metric_value("events/run") == Some(2L))
  assert_true(report.metric_status("events/s") == Some(@trace.Unsupported))
  assert_true(@lockwire.p2p_native_wasm_benchmark_match(seed=42))
}
