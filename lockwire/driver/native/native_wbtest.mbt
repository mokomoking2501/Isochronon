///|
test "native udp link session loopback smoke does not open live nic" {
  let smoke = native_udp_link_session_loopback_smoke()
  assert_true(smoke.passes())
  assert_eq(smoke.sent_len, 7)
  assert_eq(smoke.received_len, 7)
  assert_true(!smoke.live_nic_evidence)
}

///|
test "native link session frame pool smoke stages local frames" {
  let smoke = native_link_session_frame_pool_smoke()
  assert_true(smoke.passes())
  assert_eq(smoke.staged_len, 7)
  assert_eq(smoke.read_len, 7)
  assert_true(!smoke.zero_copy_live_evidence)
}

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
test "native frame pool smoke reuses slots without live nic" {
  let report = native_link_stub_report()
  assert_true(report.native_backend_present)
  assert_true(report.frame_pool_available)
  let smoke = native_frame_pool_smoke()
  assert_true(smoke.passes())
  assert_eq(smoke.capacity, 4)
  assert_eq(smoke.copied_len, 6)
  assert_eq(smoke.read_len, 6)
  assert_eq(smoke.free_count_after_release, smoke.capacity)
  assert_true(!smoke.zero_copy_live_evidence)
}

///|
test "native frame pool exposes local slot lifecycle" {
  let pool = NativeFramePool::create(capacity=2, frame_size=16)
  let payload : FixedArray[Byte] = [b'\x01', b'\x02']
  let acquired = pool.acquire()
  assert_true(pool.slot_state(acquired) == FrameSlotAcquired)
  let written = pool.write(acquired, 0, payload, payload.length())
  let filled = pool.mark_filled(written, written.length)
  assert_true(pool.slot_state(filled) == FrameSlotFilled)
  pool.mark_sending(filled)
  assert_true(pool.slot_state(filled) == FrameSlotSending)
  pool.mark_sent(filled)
  assert_true(pool.slot_state(filled) == FrameSlotSent)
  pool.release(filled)
  assert_eq(pool.free_count(), 2)
  pool.destroy()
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

///|
test "native npcap live adapter surface does not open a nic" {
  let report = native_npcap_live_adapter_report()
  assert_true(report.native_backend_present)
  assert_true(report.passes_surface_boundary())
  assert_true(report.npcap_live_adapter_surface_implemented)
  assert_true(report.open_live_abi_present)
  assert_true(report.send_packet_abi_present)
  assert_true(report.set_filter_abi_present)
  assert_true(report.capture_one_abi_present)
  assert_true(report.close_abi_present)
  assert_true(report.manual_interface_required)
  assert_true(!report.live_capture_evidence)
}

///|
test "native npcap manual live smoke requires explicit interface" {
  let report = native_npcap_manual_live_smoke("")
  assert_true(report.native_backend_present)
  assert_true(report.passes_manual_boundary())
  assert_true(report.npcap_live_adapter_surface_implemented)
  assert_true(report.manual_interface_required)
  assert_true(!report.attempted_open)
  assert_true(!report.live_capture_evidence)
}

///|
test "native npcap manual send smoke requires allow flag" {
  let report = native_npcap_manual_send_smoke("\\Device\\NPF_{manual}")
  assert_true(report.native_backend_present)
  assert_true(report.passes_manual_boundary())
  assert_true(report.npcap_live_adapter_surface_implemented)
  assert_true(report.manual_interface_required)
  assert_true(!report.manual_send_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.live_send_evidence)
}

///|
test "native npcap send capture roundtrip requires both allow flags" {
  let report = native_npcap_send_capture_roundtrip(
    "\\Device\\NPF_{manual}",
    allow_send=true,
  )
  assert_true(report.native_backend_present)
  assert_true(report.passes_manual_boundary())
  assert_true(report.npcap_live_adapter_surface_implemented)
  assert_true(report.manual_interface_required)
  assert_true(report.manual_send_allowed)
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_true(!report.live_send_evidence)
  assert_true(!report.live_capture_evidence)
  assert_true(!report.live_roundtrip_evidence)
}

///|
test "native npcap roundtrip pcap artifact requires both allow flags" {
  let report = native_npcap_roundtrip_pcap_artifact(
    "\\Device\\NPF_{manual}",
    "_build/roundtrip.pcap",
    allow_send=true,
  )
  assert_true(report.native_backend_present)
  assert_true(report.passes_manual_boundary())
  assert_true(report.npcap_live_adapter_surface_implemented)
  assert_true(report.manual_send_allowed)
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.pcap_artifact_evidence)
  assert_true(!report.live_roundtrip_evidence)
  assert_true(!report.live_roundtrip_pcap_evidence)
}

///|
test "native npcap capture pcap artifact requires allow flag" {
  let report = native_npcap_capture_pcap_artifact(
    "\\Device\\NPF_{manual}", "_build/manual-capture.pcap",
  )
  assert_true(report.native_backend_present)
  assert_true(report.passes_manual_boundary())
  assert_true(report.npcap_live_adapter_surface_implemented)
  assert_true(report.manual_interface_required)
  assert_true(report.output_path_required)
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.capture_attempted)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.pcap_artifact_evidence)
  assert_true(!report.live_capture_evidence)
}

///|
test "native npcap capture frame pool requires allow flag" {
  let report = native_npcap_capture_frame_pool("\\Device\\NPF_{manual}")
  assert_true(report.native_backend_present)
  assert_true(report.passes_manual_boundary())
  assert_true(report.npcap_live_adapter_surface_implemented)
  assert_true(report.frame_pool_available)
  assert_true(report.manual_interface_required)
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.capture_attempted)
  assert_true(!report.frame_pool_attempted)
  assert_true(!report.frame_pool_capture_evidence)
  assert_true(!report.live_frame_pool_evidence)
}

///|
test "native captured frame pool helper writes and reads local slot" {
  let frame : Bytes = [0xde, 0xad, 0xbe, 0xef, 0x4c, 0x57]
  let result = captured_frame_to_pool(frame)
  assert_true(result.frame_pool_created)
  assert_true(result.frame_pool_slot >= 0)
  assert_eq(result.written_len, frame.length())
  assert_eq(result.read_len, frame.length())
  assert_eq(result.payload_digest, bytes_digest(frame))
  assert_true(result.released)
  assert_true(result.destroyed)
  assert_eq(result.free_count_after_release, 1)
  assert_true(result.evidence)
}

///|
test "native npcap interface list report does not open adapter" {
  let report = native_npcap_interface_list_report()
  assert_true(report.native_backend_present)
  assert_true(report.passes_no_live_boundary())
  assert_true(!report.live_capture_evidence)
  assert_eq(report.interface_count, report.interfaces.length())
}

///|
test "native raw socket surface is target gated and manual" {
  let report = native_raw_socket_adapter_report()
  assert_true(report.native_backend_present)
  assert_true(report.passes_surface_boundary())
  assert_true(report.manual_interface_required)
  assert_true(!report.live_capture_evidence)
  let manual = native_raw_socket_manual_smoke("eth0")
  assert_true(manual.passes_manual_boundary())
  assert_true(!manual.manual_send_allowed)
  assert_true(!manual.manual_capture_allowed)
  assert_true(!manual.attempted_open)
  assert_true(!manual.live_send_evidence)
  assert_true(!manual.live_capture_evidence)
}

///|
test "native raw socket invalid handle fails without opening nic" {
  let adapter = NativeRawSocketAdapter::{
    fd: -1,
    interface_name: "invalid",
    ethertype: 0x88b5,
  }
  let result : Result[Unit, Error] = Result::Ok(adapter.close()) catch {
    err => Result::Err(err)
  }
  guard result is Err(NativeLinkError::SystemError("raw_socket_close", _, _)) else {
    fail("expected invalid raw socket adapter handle error")
  }
}

///|
test "npcap live adapter invalid handle fails without opening nic" {
  let adapter = NativeNpcapLiveAdapter::{ fd: -1, interface_name: "invalid" }
  let result : Result[Unit, Error] = Result::Ok(adapter.close()) catch {
    err => Result::Err(err)
  }
  guard result is Err(NativeLinkError::SystemError("npcap_close_live", _, _)) else {
    fail("expected invalid npcap live adapter handle error")
  }
}

///|
test "npcap live adapter invalid handle rejects filter without opening nic" {
  let adapter = NativeNpcapLiveAdapter::{ fd: -1, interface_name: "invalid" }
  let result : Result[Unit, Error] = Result::Ok(
    adapter.set_filter("ether proto 0x88b5"),
  ) catch {
    err => Result::Err(err)
  }
  guard result is Err(NativeLinkError::SystemError("npcap_set_filter", _, _)) else {
    fail("expected invalid npcap filter handle error")
  }
}
