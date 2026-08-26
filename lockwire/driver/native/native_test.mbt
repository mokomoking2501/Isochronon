///|
test "native link session catalog covers npcap raw socket and udp" {
  let report = native_link_session_catalog_report()
  assert_true(report.passes())
  assert_eq(native_link_session_catalog().length(), 3)
  for descriptor in native_link_session_catalog() {
    assert_true(descriptor.passes())
    assert_true(descriptor.supports_open)
    assert_true(descriptor.supports_send)
    assert_true(descriptor.supports_receive)
    assert_true(descriptor.supports_close)
    assert_true(descriptor.supports_frame_pool_route)
    assert_true(descriptor.fallback_mirror_available)
  }
}

///|
test "native link session catalog records manual live gates" {
  let catalog = native_link_session_catalog()
  let npcap = catalog[0]
  let raw = catalog[1]
  let udp = catalog[2]
  assert_true(npcap.kind == NativeSessionNpcap)
  assert_true(npcap.manual_interface_required)
  assert_true(!npcap.default_live_open_allowed)
  assert_true(npcap.supports_filter)
  assert_true(raw.kind == NativeSessionRawSocket)
  assert_true(raw.manual_interface_required)
  assert_true(!raw.default_live_open_allowed)
  assert_true(!raw.supports_filter)
  assert_true(udp.kind == NativeSessionUdp)
  assert_true(!udp.manual_interface_required)
  assert_true(udp.default_live_open_allowed)
  assert_true(udp.local_loopback_supported)
}

///|
test "npcap link session refuses live open by default" {
  let mut config = native_link_session_config(NativeSessionNpcap)
  config = { ..config, interface_name: "\\Device\\NPF_{manual}" }
  let result : Result[NativeNpcapLinkSession, Error] = Result::Ok(
    NativeNpcapLinkSession::open(config),
  ) catch {
    err => Result::Err(err)
  }
  guard result
    is Err(NativeLinkError::SystemError("npcap_link_session_open", -90, _)) else {
    fail("expected npcap link session manual live open gate")
  }
}

///|
test "raw socket link session refuses live open by default" {
  let mut config = native_link_session_config(NativeSessionRawSocket)
  config = { ..config, interface_name: "eth0" }
  let result : Result[NativeRawSocketLinkSession, Error] = Result::Ok(
    NativeRawSocketLinkSession::open(config),
  ) catch {
    err => Result::Err(err)
  }
  guard result
    is Err(NativeLinkError::SystemError("raw_socket_link_session_open", -90, _)) else {
    fail("expected raw socket link session manual live open gate")
  }
}

///|
fn npcap_binding_fixture(
  allow_live_open? : Bool = false,
) -> (NativeLinkSessionConfig, NativeNpcapBindingFacts) {
  let mut config = native_link_session_config(NativeSessionNpcap)
  config = {
    ..config,
    interface_name: "\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
    allow_live_open,
  }
  let facts : NativeNpcapBindingFacts = {
    npf_interface_name: config.interface_name,
    interface_guid: "{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
    interface_luid: "123456",
    interface_index: 9,
    current_mac: "c8:ff:bf:03:53:af",
    permanent_mac: "c8:ff:bf:03:53:af",
    interface_type: 6,
    physical_medium: 14,
    media_connect_state: 1,
    link_up: true,
    transmit_speed_bps: 100_000_000L,
    receive_speed_bps: 100_000_000L,
    wpcap_path: "C:\\Windows\\System32\\Npcap\\wpcap.dll",
    wpcap_sha256: "cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
    packet_path: "C:\\Windows\\System32\\Npcap\\Packet.dll",
    packet_sha256: "6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
  }
  (config, facts)
}

///|
test "resolved Npcap loader identity is exact and canonical" {
  let identity = NativeNpcapLoaderIdentity::new(
    wpcap_path="C:\\Windows\\System32\\Npcap\\wpcap.dll",
    wpcap_sha256="cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
    packet_path="C:\\Windows\\System32\\Npcap\\Packet.dll",
    packet_sha256="6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
  )
  assert_eq(identity.wpcap_path(), "C:\\Windows\\System32\\Npcap\\wpcap.dll")
  assert_eq(
    identity.packet_sha256(),
    "6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
  )
  try
    NativeNpcapLoaderIdentity::new(
      wpcap_path="wpcap.dll",
      wpcap_sha256="cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
      packet_path="C:\\Windows\\System32\\Npcap\\Packet.dll",
      packet_sha256="6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected relative loader path error")
  } noraise {
    _ => fail("expected relative loader path rejection")
  }
  try
    NativeNpcapLoaderIdentity::new(
      wpcap_path="C:\\Windows\\System32\\Npcap\\renamed.dll",
      wpcap_sha256="cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
      packet_path="C:\\Windows\\System32\\Npcap\\Packet.dll",
      packet_sha256="6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected loader basename error")
  } noraise {
    _ => fail("expected fixed loader basename rejection")
  }
  try
    NativeNpcapLoaderIdentity::new(
      wpcap_path="C:\\Windows\\System32\\Npcap\\wpcap.dll",
      wpcap_sha256="CC843F391BDA19188E900F66AAA409E3A1A89F50070D0DA58D81C571E1CB3678",
      packet_path="C:\\Windows\\System32\\Npcap\\Packet.dll",
      packet_sha256="6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected uppercase loader digest error")
  } noraise {
    _ => fail("expected uppercase loader digest rejection")
  }
  try
    NativeNpcapLoaderIdentity::new(
      wpcap_path="C:\\Windows\\System32\\Npcap\\wpcap.dll",
      wpcap_sha256="cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
      packet_path="C:\\Windows\\System32\\Packet.dll",
      packet_sha256="6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected split loader directory error")
  } noraise {
    _ => fail("expected same-directory loader rejection")
  }
}

///|
test "Npcap observation keeps offline facts separate from live binding facts" {
  let (config, _) = npcap_binding_fixture()
  let loader = NativeNpcapLoaderIdentity::new(
    wpcap_path="C:\\Windows\\System32\\Npcap\\wpcap.dll",
    wpcap_sha256="cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
    packet_path="C:\\Windows\\System32\\Npcap\\Packet.dll",
    packet_sha256="6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
  )
  let offline = NativeNpcapInterfaceObservation::new(
    npf_interface_name=config.interface_name,
    interface_guid="{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
    interface_luid="123456",
    interface_index=10,
    current_mac="c8:ff:bf:03:53:af",
    permanent_mac="c8:ff:bf:03:53:af",
    interface_type=6,
    physical_medium=14,
    media_connect_state=2,
    link_up=false,
    transmit_speed_bps=0L,
    receive_speed_bps=0L,
    loader,
  )
  assert_eq(offline.interface_index(), 10)
  assert_eq(offline.media_connect_state(), 2)
  assert_true(!offline.is_link_ready())
  try offline.binding_facts(config) catch {
    @runtime.InvalidIdentity("Npcap interface is not link ready") => ()
    error => fail("unexpected offline observation error: \{Repr(error)}")
  } noraise {
    _ => fail("offline observation became live binding facts")
  }
  let ready = NativeNpcapInterfaceObservation::new(
    npf_interface_name=config.interface_name,
    interface_guid=offline.interface_guid(),
    interface_luid=offline.interface_luid(),
    interface_index=offline.interface_index(),
    current_mac=offline.current_mac(),
    permanent_mac=offline.permanent_mac(),
    interface_type=offline.interface_type(),
    physical_medium=offline.physical_medium(),
    media_connect_state=1,
    link_up=true,
    transmit_speed_bps=100_000_000L,
    receive_speed_bps=100_000_000L,
    loader,
  )
  assert_true(ready.is_link_ready())
  assert_eq(ready.binding_facts(config).interface_index, 10)
}

///|
test "resolved Npcap binding is canonical defensive and registration exact" {
  let (config, facts) = npcap_binding_fixture()
  let first = resolve_native_backend_binding(config, npcap=Some(facts))
  let second = resolve_native_backend_binding(config, npcap=Some(facts))
  assert_eq(first.digest().to_hex(), second.digest().to_hex())
  assert_eq(first.backend_id().value(), "native.npcap")
  assert_eq(first.interface_version(), 2)
  assert_eq(first.schema_id(), "lockwire.native-link-session.v2")
  let registration = native_backend_registration(NativeSessionNpcap)
  let catalog = @runtime.BackendCatalog::new([registration])
  let configuration = @runtime.RunConfiguration::new(
    session_id="npcap-no-live-binding",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=true,
    backend_binding=Some(first),
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  assert_eq(session.state(), @runtime.SessionPrepared)
  assert_eq(session.capabilities().copy_capability(), @runtime.Copied)
  assert_eq(session.capabilities().minimum_wire_octets(), 60)
}

///|
test "resolved Npcap binding rejects ambiguous or weakened identity" {
  let (config, facts) = npcap_binding_fixture()
  try resolve_native_backend_binding(config) catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected missing-facts error")
  } noraise {
    _ => fail("expected missing Npcap facts rejection")
  }
  try
    resolve_native_backend_binding(
      config,
      npcap=Some({ ..facts, permanent_mac: "00:11:22:33:44:55" }),
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected MAC mismatch error")
  } noraise {
    _ => fail("expected current/permanent MAC rejection")
  }
  try
    resolve_native_backend_binding(
      config,
      npcap=Some({ ..facts, wpcap_sha256: facts.wpcap_sha256.to_upper() }),
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected digest error")
  } noraise {
    _ => fail("expected non-canonical DLL digest rejection")
  }
  try
    resolve_native_backend_binding(
      config,
      npcap=Some({
        ..facts,
        interface_guid: "{82A62AE6-53AD-431E-8283-4E7F3F2CE4BZ}",
      }),
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected GUID error")
  } noraise {
    _ => fail("expected malformed GUID rejection")
  }
  try
    resolve_native_backend_binding(
      config,
      npcap=Some({ ..facts, interface_luid: "18446744073709551616" }),
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected LUID error")
  } noraise {
    _ => fail("expected overflowing LUID rejection")
  }
  try
    resolve_native_backend_binding(
      config,
      npcap=Some({ ..facts, wpcap_path: "C:\\Windows\\Npcap:alias\\wpcap.dll" }),
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected DLL path error")
  } noraise {
    _ => fail("expected ambiguous DLL path rejection")
  }
  try
    resolve_native_backend_binding(
      config,
      npcap=Some({ ..facts, physical_medium: -1 }),
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected physical-medium error")
  } noraise {
    _ => fail("expected negative physical-medium rejection")
  }
  try
    resolve_native_backend_binding(
      config,
      npcap=Some({ ..facts, media_connect_state: 2 }),
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected media-connect-state error")
  } noraise {
    _ => fail("expected disconnected media rejection")
  }
  try
    resolve_native_backend_binding(
      { ..config, bind_ip: b"bad" },
      npcap=Some(facts),
    )
  catch {
    @runtime.InvalidCapabilities(_) => ()
    _ => fail("unexpected bounded-config error")
  } noraise {
    _ => fail("expected malformed native config rejection")
  }
  let raw = native_link_session_config(NativeSessionRawSocket)
  try resolve_native_backend_binding(raw, npcap=Some(facts)) catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected cross-backend facts error")
  } noraise {
    _ => fail("expected cross-backend Npcap facts rejection")
  }
}

///|
test "legacy bare Npcap adapter open is fail closed without loader activity" {
  let result : Result[NativeNpcapLiveAdapter, Error] = Result::Ok(
    NativeNpcapLiveAdapter::open(
      "\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
    ),
  ) catch {
    error => Result::Err(error)
  }
  guard result is Err(NativeLinkError::SystemError("npcap_open_live", -97, _)) else {
    fail("expected resolved binding requirement")
  }
}

///|
test "native link stub report keeps live adapters locked" {
  let report = native_link_stub_report()
  assert_true(report.passes_local_smoke_boundary())
  assert_true(report.lockwire_owns_c_stubs)
  assert_true(report.local_pcap_writer_smoke_safe)
  assert_true(report.live_nic_smoke_locked)
  assert_eq(report.frame_pool_available, report.native_backend_present)
  assert_eq(
    report.udp_socket_adapter_implemented,
    report.native_backend_present,
  )
  assert_true(!report.npcap_runtime_adapter_implemented)
  let raw = native_raw_socket_adapter_report()
  assert_true(raw.passes_surface_boundary())
  assert_eq(
    report.raw_socket_adapter_implemented,
    raw.raw_socket_adapter_surface_implemented,
  )
  let live = native_npcap_live_adapter_report()
  assert_true(live.passes_surface_boundary())
  assert_true(!live.live_capture_evidence)
  assert_true(live.manual_interface_required)
}

///|
test "npcap ethernet smoke frame builder keeps default frame shape" {
  let frame = native_npcap_make_ethernet_smoke_frame()
  assert_eq(frame.length(), 60)
  assert_eq(frame[0].to_int(), 0xff)
  assert_eq(frame[5].to_int(), 0xff)
  assert_eq(frame[6].to_int(), 0x02)
  assert_eq(frame[7].to_int(), 0x4c)
  assert_eq(frame[8].to_int(), 0x57)
  assert_eq(frame[12].to_int(), 0x88)
  assert_eq(frame[13].to_int(), 0xb5)
  assert_eq(frame[14].to_int(), 0x4c)
  assert_eq(frame[15].to_int(), 0x4f)
}

///|
test "npcap ethernet smoke frame builder accepts custom template" {
  let frame = native_npcap_make_ethernet_smoke_frame(
    ethertype=0x8892,
    dst_mac=[0x01, 0x0e, 0xcf, 0x00, 0x00, 0x00],
    src_mac=[0x02, 0x4c, 0x57, 0x00, 0x00, 0x02],
    payload=[0xde, 0xad, 0xbe, 0xef],
  )
  assert_eq(frame.length(), 60)
  assert_eq(frame[0].to_int(), 0x01)
  assert_eq(frame[1].to_int(), 0x0e)
  assert_eq(frame[2].to_int(), 0xcf)
  assert_eq(frame[6].to_int(), 0x02)
  assert_eq(frame[11].to_int(), 0x02)
  assert_eq(frame[12].to_int(), 0x88)
  assert_eq(frame[13].to_int(), 0x92)
  assert_eq(frame[14].to_int(), 0xde)
  assert_eq(frame[17].to_int(), 0xef)
  assert_eq(frame[18].to_int(), 0x00)
}

///|
test "generic ethernet smoke frame builder backs raw socket templates" {
  let frame = native_make_ethernet_smoke_frame(
    ethertype=0x88b5,
    dst_mac=[0x01, 0x0e, 0xcf, 0x00, 0x00, 0x00],
    src_mac=[0x02, 0x4c, 0x57, 0x00, 0x00, 0x03],
    payload=[0xca, 0xfe],
  )
  assert_eq(frame.length(), 60)
  assert_eq(frame[0].to_int(), 0x01)
  assert_eq(frame[11].to_int(), 0x03)
  assert_eq(frame[12].to_int(), 0x88)
  assert_eq(frame[13].to_int(), 0xb5)
  assert_eq(frame[14].to_int(), 0xca)
  assert_eq(frame[15].to_int(), 0xfe)
}

///|
test "raw socket interface parser keeps linux names copyable" {
  let interfaces = native_raw_socket_parse_interfaces_text(
    "eth0\tindex=2\nenp3s0\tindex=3\n",
  )
  assert_eq(interfaces.length(), 2)
  assert_eq(interfaces[0].name, "eth0")
  assert_eq(interfaces[0].description, "index=2")
  assert_eq(interfaces[1].name, "enp3s0")
}

///|
test "raw socket surface report stays manual and target gated" {
  let report = native_raw_socket_adapter_report()
  assert_true(report.passes_surface_boundary())
  assert_true(report.manual_interface_required)
  assert_true(!report.live_capture_evidence)
  assert_eq(
    report.open_abi_present,
    report.raw_socket_adapter_surface_implemented,
  )
  assert_eq(
    report.send_packet_abi_present,
    report.raw_socket_adapter_surface_implemented,
  )
  assert_eq(
    report.capture_one_abi_present,
    report.raw_socket_adapter_surface_implemented,
  )
}

///|
test "raw socket interface list report stays no-live" {
  let report = native_raw_socket_interface_list_report()
  assert_true(report.passes_no_live_boundary())
  assert_true(!report.live_capture_evidence)
  assert_eq(report.interface_count, report.interfaces.length())
  assert_eq(report.evidence_label, "native.raw-socket.interface-list")
}

///|
test "raw socket manual smoke skips without interface name" {
  let report = native_raw_socket_manual_smoke("", allow_send=true)
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_interface_required)
  assert_true(report.manual_send_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_true(!report.live_send_evidence)
  assert_true(!report.live_capture_evidence)
  assert_eq(report.evidence_label, "native.raw-socket.manual-smoke")
}

///|
test "raw socket manual smoke requires an allow flag" {
  let report = native_raw_socket_manual_smoke("eth0")
  assert_true(report.passes_manual_boundary())
  assert_true(!report.manual_send_allowed)
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_true(!report.live_roundtrip_evidence)
}

///|
test "raw socket manual smoke records custom frame without opening" {
  let custom = native_make_ethernet_smoke_frame(ethertype=0x8892, payload=[
    0xde, 0xad, 0xbe, 0xef,
  ])
  let default_report = native_raw_socket_manual_smoke("eth0")
  let report = native_raw_socket_manual_smoke("eth0", frame=custom)
  assert_true(report.passes_manual_boundary())
  assert_true(!report.attempted_open)
  assert_eq(report.frame_len, custom.length())
  assert_true(report.frame_digest != default_report.frame_digest)
}

///|
test "raw socket roundtrip pcap artifact skips without interface name" {
  let report = native_raw_socket_roundtrip_pcap_artifact(
    "",
    "_build/raw-roundtrip.pcap",
    allow_send=true,
    allow_capture=true,
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_interface_required)
  assert_true(report.output_path_required)
  assert_true(report.manual_send_allowed)
  assert_true(report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.live_roundtrip_pcap_evidence)
  assert_eq(report.evidence_label, "native.raw-socket.roundtrip-pcap-artifact")
}

///|
test "raw socket roundtrip pcap artifact requires output path" {
  let report = native_raw_socket_roundtrip_pcap_artifact(
    "eth0",
    "",
    allow_send=true,
    allow_capture=true,
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_send_allowed)
  assert_true(report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.live_roundtrip_pcap_evidence)
}

///|
test "raw socket roundtrip pcap artifact requires both allow flags" {
  let report = native_raw_socket_roundtrip_pcap_artifact(
    "eth0",
    "_build/raw-roundtrip.pcap",
    allow_send=true,
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_send_allowed)
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.live_roundtrip_pcap_evidence)
}

///|
test "raw socket roundtrip pcap artifact records custom frame without opening" {
  let custom = native_make_ethernet_smoke_frame(ethertype=0x8892, payload=[
    0xde, 0xad, 0xbe, 0xef,
  ])
  let report = native_raw_socket_roundtrip_pcap_artifact(
    "eth0",
    "_build/raw-roundtrip.pcap",
    allow_send=true,
    frame=custom,
  )
  assert_true(report.passes_manual_boundary())
  assert_true(!report.attempted_open)
  assert_eq(report.frame_len, custom.length())
  assert_true(report.frame_digest > 0)
}

///|
test "npcap roundtrip report skips send when filter configuration fails" {
  let report = NativeNpcapSendCaptureRoundtripReport::{
    native_backend_present: true,
    npcap_live_adapter_surface_implemented: true,
    npcap_runtime_available: true,
    interface_name: "\\Device\\NPF_{A}",
    manual_interface_required: true,
    manual_send_allowed: true,
    manual_capture_allowed: true,
    attempted_open: true,
    opened: true,
    send_attempted: false,
    sent_len: 0,
    frame_len: 60,
    frame_digest: 1,
    capture_attempted: false,
    capture_attempts: 1,
    filter_expression: "bad filter",
    filter_attempted: true,
    filter_configured: false,
    captured_frame_bytes: 0,
    captured_frame_digest: 0,
    captured_matches_sent_frame: false,
    closed: true,
    live_send_evidence: false,
    live_capture_evidence: false,
    live_roundtrip_evidence: false,
    snaplen: 65_535,
    open_timeout_ms: 50,
    capture_timeout_ms: 50,
    last_error_code: -81,
    last_error_message: "bad filter",
    evidence_label: "native.npcap.send-capture-roundtrip",
  }
  assert_true(report.passes_manual_boundary())
  assert_true(!report.send_attempted)
  assert_true(report.filter_attempted)
  assert_true(!report.filter_configured)
}

///|
test "npcap manual live smoke skips without interface name" {
  let report = native_npcap_manual_live_smoke(
    "",
    filter_expression="ether proto 0x88b5",
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_interface_required)
  assert_true(!report.attempted_open)
  assert_true(!report.opened)
  assert_eq(report.filter_expression, "ether proto 0x88b5")
  assert_true(!report.filter_attempted)
  assert_true(!report.filter_configured)
  assert_true(!report.capture_attempted)
  assert_true(!report.closed)
  assert_true(!report.live_capture_evidence)
  assert_eq(report.evidence_label, "native.npcap.manual-live-smoke")
}

///|
test "npcap manual send smoke skips without interface name" {
  let report = native_npcap_manual_send_smoke("")
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_interface_required)
  assert_true(!report.manual_send_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.opened)
  assert_true(!report.send_attempted)
  assert_eq(report.sent_len, 0)
  assert_true(report.frame_len >= 60)
  assert_true(report.frame_digest > 0)
  assert_true(!report.closed)
  assert_true(!report.live_send_evidence)
  assert_eq(report.evidence_label, "native.npcap.manual-send-smoke")
}

///|
test "npcap manual send smoke requires explicit allow flag" {
  let report = native_npcap_manual_send_smoke("\\Device\\NPF_{A}")
  assert_true(report.passes_manual_boundary())
  assert_eq(report.interface_name, "\\Device\\NPF_{A}")
  assert_true(!report.manual_send_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.live_send_evidence)
}

///|
test "npcap manual send smoke records custom frame without allow flag" {
  let custom = native_npcap_make_ethernet_smoke_frame(ethertype=0x8892, payload=[
    0xde, 0xad, 0xbe, 0xef,
  ])
  let default_report = native_npcap_manual_send_smoke("\\Device\\NPF_{A}")
  let report = native_npcap_manual_send_smoke("\\Device\\NPF_{A}", frame=custom)
  assert_true(report.passes_manual_boundary())
  assert_true(!report.manual_send_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_eq(report.frame_len, custom.length())
  assert_true(report.frame_digest != default_report.frame_digest)
}

///|
test "npcap send capture roundtrip skips without interface name" {
  let report = native_npcap_send_capture_roundtrip(
    "",
    allow_send=true,
    allow_capture=true,
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_interface_required)
  assert_true(report.manual_send_allowed)
  assert_true(report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_true(!report.captured_matches_sent_frame)
  assert_true(!report.live_roundtrip_evidence)
  assert_eq(report.evidence_label, "native.npcap.send-capture-roundtrip")
}

///|
test "npcap send capture roundtrip requires send allow flag" {
  let report = native_npcap_send_capture_roundtrip(
    "\\Device\\NPF_{A}",
    allow_capture=true,
  )
  assert_true(report.passes_manual_boundary())
  assert_true(!report.manual_send_allowed)
  assert_true(report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_true(!report.live_roundtrip_evidence)
}

///|
test "npcap send capture roundtrip requires capture allow flag" {
  let custom = native_npcap_make_ethernet_smoke_frame(ethertype=0x8892, payload=[
    0xde, 0xad, 0xbe, 0xef,
  ])
  let report = native_npcap_send_capture_roundtrip(
    "\\Device\\NPF_{A}",
    allow_send=true,
    filter_expression="ether proto 0x88b5",
    frame=custom,
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_send_allowed)
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.filter_attempted)
  assert_true(!report.filter_configured)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_eq(report.frame_len, custom.length())
  assert_true(!report.live_roundtrip_evidence)
}

///|
test "npcap roundtrip pcap artifact skips without interface name" {
  let report = native_npcap_roundtrip_pcap_artifact(
    "",
    "_build/roundtrip.pcap",
    allow_send=true,
    allow_capture=true,
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_interface_required)
  assert_true(report.output_path_required)
  assert_true(report.manual_send_allowed)
  assert_true(report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.live_roundtrip_pcap_evidence)
  assert_eq(report.evidence_label, "native.npcap.roundtrip-pcap-artifact")
}

///|
test "npcap roundtrip pcap artifact requires output path" {
  let report = native_npcap_roundtrip_pcap_artifact(
    "\\Device\\NPF_{A}",
    "",
    allow_send=true,
    allow_capture=true,
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_send_allowed)
  assert_true(report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.live_roundtrip_pcap_evidence)
}

///|
test "npcap roundtrip pcap artifact requires both allow flags" {
  let report = native_npcap_roundtrip_pcap_artifact(
    "\\Device\\NPF_{A}",
    "_build/roundtrip.pcap",
    allow_send=true,
    filter_expression="ether proto 0x88b5",
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_send_allowed)
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.filter_attempted)
  assert_true(!report.filter_configured)
  assert_true(!report.send_attempted)
  assert_true(!report.capture_attempted)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.live_roundtrip_pcap_evidence)
}

///|
test "npcap capture pcap artifact skips without interface name" {
  let report = native_npcap_capture_pcap_artifact(
    "",
    "_build/manual-capture.pcap",
    filter_expression="ether proto 0x88b5",
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_interface_required)
  assert_true(report.output_path_required)
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_eq(report.filter_expression, "ether proto 0x88b5")
  assert_true(!report.filter_attempted)
  assert_true(!report.filter_configured)
  assert_true(!report.capture_attempted)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.pcap_artifact_evidence)
  assert_true(!report.live_capture_evidence)
  assert_eq(report.evidence_label, "native.npcap.capture-pcap-artifact")
}

///|
test "npcap capture pcap artifact requires output path" {
  let report = native_npcap_capture_pcap_artifact(
    "\\Device\\NPF_{A}",
    "",
    allow_capture=true,
    filter_expression="ether proto 0x88b5",
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.filter_attempted)
  assert_true(!report.filter_configured)
  assert_true(!report.capture_attempted)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.pcap_artifact_evidence)
}

///|
test "npcap capture pcap artifact requires explicit allow flag" {
  let report = native_npcap_capture_pcap_artifact(
    "\\Device\\NPF_{A}",
    "_build/manual-capture.pcap",
    filter_expression="ether proto 0x88b5",
  )
  assert_true(report.passes_manual_boundary())
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.filter_attempted)
  assert_true(!report.filter_configured)
  assert_true(!report.capture_attempted)
  assert_true(!report.pcap_write_attempted)
  assert_true(!report.live_capture_evidence)
}

///|
test "npcap capture frame pool skips without interface name" {
  let report = native_npcap_capture_frame_pool(
    "",
    filter_expression="ether proto 0x88b5",
  )
  assert_true(report.passes_manual_boundary())
  assert_true(report.manual_interface_required)
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_eq(report.filter_expression, "ether proto 0x88b5")
  assert_true(!report.filter_attempted)
  assert_true(!report.filter_configured)
  assert_true(!report.capture_attempted)
  assert_true(!report.frame_pool_attempted)
  assert_true(!report.frame_pool_capture_evidence)
  assert_true(!report.live_frame_pool_evidence)
  assert_eq(report.evidence_label, "native.npcap.capture-frame-pool")
}

///|
test "npcap capture frame pool requires explicit allow flag" {
  let report = native_npcap_capture_frame_pool(
    "\\Device\\NPF_{A}",
    filter_expression="ether proto 0x88b5",
  )
  assert_true(report.passes_manual_boundary())
  assert_true(!report.manual_capture_allowed)
  assert_true(!report.attempted_open)
  assert_true(!report.filter_attempted)
  assert_true(!report.filter_configured)
  assert_true(!report.capture_attempted)
  assert_true(!report.frame_pool_attempted)
  assert_true(!report.frame_pool_created)
  assert_eq(report.frame_pool_written_len, 0)
  assert_eq(report.frame_pool_read_len, 0)
  assert_true(!report.frame_pool_capture_evidence)
  assert_true(!report.live_frame_pool_evidence)
}

///|
test "npcap interface text parser keeps pcap names copyable" {
  let interfaces = native_npcap_parse_interfaces_text(
    "\\Device\\NPF_{A}\tIntel Ethernet\r\n\\Device\\NPF_{B}\tUSB NIC\n",
  )
  assert_eq(interfaces.length(), 2)
  assert_eq(interfaces[0].name, "\\Device\\NPF_{A}")
  assert_eq(interfaces[0].description, "Intel Ethernet")
  assert_eq(interfaces[1].name, "\\Device\\NPF_{B}")
  assert_eq(interfaces[1].description, "USB NIC")
}

///|
test "npcap interface list report stays no-live" {
  let report = native_npcap_interface_list_report()
  assert_true(report.passes_no_live_boundary())
  assert_true(!report.live_capture_evidence)
  assert_eq(report.interface_count, report.interfaces.length())
  assert_eq(report.evidence_label, "native.npcap.interface-list")
}

///|
test "native stub module catalog mirrors declared C files" {
  let report = native_stub_module_report()
  assert_true(report.passes())
  assert_eq(report.module_count, 31)
  assert_eq(report.catalog_c_file_count, 49)
  assert_eq(report.moon_pkg_native_stub_file_count, 49)
  assert_eq(report.catalog_native_ffi_file_count, 8)
  assert_eq(report.moon_pkg_native_ffi_file_count, 8)
  assert_eq(report.catalog_fallback_ffi_file_count, 8)
  assert_eq(report.moon_pkg_fallback_ffi_file_count, 8)
  assert_eq(report.missing_from_catalog_count, 0)
  assert_eq(report.extra_in_catalog_count, 0)
  assert_eq(report.missing_native_ffi_from_catalog_count, 0)
  assert_eq(report.extra_native_ffi_in_catalog_count, 0)
  assert_eq(report.missing_fallback_ffi_from_catalog_count, 0)
  assert_eq(report.extra_fallback_ffi_in_catalog_count, 0)
  assert_eq(report.fallback_gap_count, 0)
  assert_eq(report.raw_adapter_count, 9)
  assert_eq(report.live_adapter_count, 9)
  assert_eq(report.runtime_probe_only_count, 2)
  assert_true(contains_catalog_file("stub_common_status.c"))
  assert_true(contains_catalog_file("stub_common_handle.c"))
  assert_true(contains_catalog_file("stub_common_bytes.c"))
  assert_true(contains_catalog_file("stub_pcap_common.c"))
  assert_true(contains_catalog_file("stub_pcap_writer.c"))
  assert_true(contains_catalog_file("stub_npcap_windows_loader.c"))
  assert_true(contains_catalog_file("stub_npcap_windows_listing.c"))
  assert_true(contains_catalog_file("stub_npcap_windows_common.c"))
  assert_true(contains_catalog_file("stub_npcap_windows_live.c"))
  assert_true(contains_catalog_file("stub_npcap_windows_live_send.c"))
  assert_true(contains_catalog_file("stub_npcap_windows_live_filter.c"))
  assert_true(contains_catalog_file("stub_npcap_windows_live_capture.c"))
  assert_true(contains_catalog_file("stub_npcap_unsupported.c"))
  assert_true(contains_catalog_file("stub_raw_socket_linux_common.c"))
  assert_true(contains_catalog_file("stub_raw_socket_linux_adapter.c"))
  assert_true(contains_catalog_file("stub_raw_socket_linux_send.c"))
  assert_true(contains_catalog_file("stub_raw_socket_linux_capture.c"))
  assert_true(contains_catalog_file("stub_raw_socket_linux_list.c"))
  assert_true(contains_catalog_file("stub_raw_socket_unsupported.c"))
  assert_true(contains_catalog_file("stub_frame_pool_common.c"))
  assert_true(contains_catalog_file("stub_frame_pool_lifecycle.c"))
  assert_true(contains_catalog_file("stub_frame_pool_state.c"))
  assert_true(contains_catalog_file("stub_frame_pool_io.c"))
  assert_true(contains_catalog_file("stub_udp_windows_common.c"))
  assert_true(contains_catalog_file("stub_udp_windows_adapter.c"))
  assert_true(contains_catalog_file("stub_udp_windows_send.c"))
  assert_true(contains_catalog_file("stub_udp_windows_recv.c"))
  assert_true(contains_catalog_file("stub_udp_posix_common.c"))
  assert_true(contains_catalog_file("stub_udp_posix_adapter.c"))
  assert_true(contains_catalog_file("stub_udp_posix_send.c"))
  assert_true(contains_catalog_file("stub_udp_posix_recv.c"))
  assert_true(contains_catalog_file("stub_udp_unsupported.c"))
  assert_true(contains_native_ffi_file("ffi_common_native.mbt"))
  assert_true(contains_native_ffi_file("ffi_pcap_native.mbt"))
  assert_true(contains_native_ffi_file("ffi_npcap_native.mbt"))
  assert_true(contains_native_ffi_file("ffi_raw_socket_native.mbt"))
  assert_true(contains_native_ffi_file("ffi_frame_pool_native.mbt"))
  assert_true(contains_fallback_ffi_file("ffi_common_fallback.mbt"))
  assert_true(contains_fallback_ffi_file("ffi_pcap_fallback.mbt"))
  assert_true(contains_fallback_ffi_file("ffi_npcap_fallback.mbt"))
  assert_true(contains_fallback_ffi_file("ffi_raw_socket_fallback.mbt"))
  assert_true(contains_fallback_ffi_file("ffi_frame_pool_fallback.mbt"))
}

///|
test "native stub module catalog declares surface-only live work" {
  for entry in native_stub_module_catalog() {
    assert_true(entry.respects_declared_boundary())
    assert_true(entry.moonbit_fallback_available)
  }
  let loader = find_module("native.stub.npcap_windows_loader")
  assert_true(contains_file(loader.native_ffi_files, "ffi_npcap_native.mbt"))
  assert_true(
    contains_file(loader.fallback_ffi_files, "ffi_npcap_fallback.mbt"),
  )
  assert_true(loader.live_boundary == StubRuntimeProbeOnly)
  assert_true(loader.target_gate == StubTargetWindowsOnly)
  assert_true(
    loader.fallback_behavior == StubFallbackMoonBitAndNativeUnsupported,
  )
  let pcap = find_module("native.stub.pcap_writer")
  assert_true(pcap.live_boundary == StubLocalArtifactOnly)
  assert_true(pcap.target_gate == StubTargetNativeAll)
  assert_true(!pcap.raw_adapter_implemented)
  assert_true(!pcap.live_adapter_implemented)
  assert_true(contains_file(pcap.c_files, "stub_pcap_common.c"))
  assert_true(contains_file(pcap.c_files, "stub_pcap_writer.c"))
  assert_true(contains_file(pcap.support_files, "stub_common.h"))
  assert_true(contains_file(pcap.support_files, "stub_pcap.h"))
  let root_common = find_module("native.stub.common")
  assert_true(root_common.live_boundary == StubNoLiveIo)
  assert_true(root_common.target_gate == StubTargetNativeAll)
  assert_true(!root_common.raw_adapter_implemented)
  assert_true(!root_common.live_adapter_implemented)
  assert_true(contains_file(root_common.c_files, "stub_common_status.c"))
  assert_true(contains_file(root_common.c_files, "stub_common_handle.c"))
  assert_true(contains_file(root_common.c_files, "stub_common_bytes.c"))
  assert_true(contains_file(root_common.support_files, "stub_common.h"))
  let frame_pool = find_module("native.stub.frame_pool")
  assert_true(frame_pool.live_boundary == StubLocalBufferOnly)
  assert_true(frame_pool.target_gate == StubTargetNativeAll)
  assert_true(!frame_pool.raw_adapter_implemented)
  assert_true(!frame_pool.live_adapter_implemented)
  assert_true(contains_file(frame_pool.c_files, "stub_frame_pool_common.c"))
  assert_true(contains_file(frame_pool.c_files, "stub_frame_pool_lifecycle.c"))
  assert_true(contains_file(frame_pool.c_files, "stub_frame_pool_state.c"))
  assert_true(contains_file(frame_pool.c_files, "stub_frame_pool_io.c"))
  assert_true(contains_file(frame_pool.support_files, "stub_frame_pool.h"))
  let common = find_module("native.stub.npcap_windows_common")
  assert_true(common.live_boundary == StubNoLiveIo)
  assert_true(common.target_gate == StubTargetWindowsOnly)
  assert_true(!common.raw_adapter_implemented)
  assert_true(!common.live_adapter_implemented)
  assert_true(contains_file(common.native_ffi_files, "ffi_npcap_native.mbt"))
  assert_true(contains_file(common.c_files, "stub_npcap_windows_common.c"))
  let live = find_module("native.stub.npcap_windows_live")
  assert_true(live.live_boundary == StubLiveAdapterSurfaceOnly)
  assert_true(live.target_gate == StubTargetWindowsOnly)
  assert_true(live.raw_adapter_implemented)
  assert_true(live.live_adapter_implemented)
  assert_true(contains_file(live.native_ffi_files, "ffi_npcap_native.mbt"))
  assert_true(contains_file(live.c_files, "stub_npcap_windows_live.c"))
  let live_send = find_module("native.stub.npcap_windows_live_send")
  assert_true(live_send.live_boundary == StubLiveAdapterSurfaceOnly)
  assert_true(
    contains_file(live_send.c_files, "stub_npcap_windows_live_send.c"),
  )
  let live_filter = find_module("native.stub.npcap_windows_live_filter")
  assert_true(live_filter.live_boundary == StubLiveAdapterSurfaceOnly)
  assert_true(
    contains_file(live_filter.c_files, "stub_npcap_windows_live_filter.c"),
  )
  let live_capture = find_module("native.stub.npcap_windows_live_capture")
  assert_true(live_capture.live_boundary == StubLiveAdapterSurfaceOnly)
  assert_true(
    contains_file(live_capture.c_files, "stub_npcap_windows_live_capture.c"),
  )
  let unsupported = find_module("native.stub.npcap_unsupported")
  assert_true(unsupported.live_boundary == StubUnsupportedOnly)
  assert_true(unsupported.target_gate == StubTargetNonWindowsUnsupported)
  assert_true(
    unsupported.fallback_behavior == StubFallbackNativeUnsupportedSymbols,
  )
  let raw = find_module("native.stub.raw_socket_linux")
  assert_true(raw.live_boundary == StubLiveAdapterSurfaceOnly)
  assert_true(raw.target_gate == StubTargetLinuxOnly)
  assert_true(raw.raw_adapter_implemented)
  assert_true(raw.live_adapter_implemented)
  assert_true(contains_file(raw.c_files, "stub_raw_socket_linux_adapter.c"))
  assert_true(contains_file(raw.native_ffi_files, "ffi_raw_socket_native.mbt"))
  assert_true(
    contains_file(raw.fallback_ffi_files, "ffi_raw_socket_fallback.mbt"),
  )
  let udp_windows_adapter = find_module("native.stub.udp_windows_adapter")
  assert_true(udp_windows_adapter.live_boundary == StubLocalLoopbackOnly)
  assert_true(udp_windows_adapter.target_gate == StubTargetWindowsOnly)
  assert_true(
    contains_file(udp_windows_adapter.native_ffi_files, "ffi_udp_native.mbt"),
  )
  let udp_posix_adapter = find_module("native.stub.udp_posix_adapter")
  assert_true(udp_posix_adapter.live_boundary == StubLocalLoopbackOnly)
  assert_true(udp_posix_adapter.target_gate == StubTargetPosixLike)
  assert_true(
    contains_file(udp_posix_adapter.fallback_ffi_files, "ffi_udp_fallback.mbt"),
  )
  let udp_unsupported = find_module("native.stub.udp_unsupported")
  assert_true(udp_unsupported.live_boundary == StubUnsupportedOnly)
  assert_true(udp_unsupported.target_gate == StubTargetNonWindowsUnsupported)
  assert_true(
    udp_unsupported.fallback_behavior == StubFallbackNativeUnsupportedSymbols,
  )
}

///|
test "native stub capability ledger covers every declared C file" {
  let report = native_stub_capability_ledger_report()
  assert_true(report.passes())
  assert_eq(report.entry_count, native_stub_declared_c_files().length())
  assert_eq(report.entry_count, native_stub_catalog_c_files().length())
  assert_eq(report.helper_only_count, 8)
  assert_eq(report.fallback_mirror_count, 9)
  for file in native_stub_declared_c_files() {
    assert_true(contains_ledger_file(file))
  }
  for entry in native_stub_capability_ledger() {
    assert_true(contains_catalog_file(entry.c_file))
    assert_true(contains_module_id(entry.module_id))
    assert_true(contains_native_ffi_file(entry.native_ffi_file))
    assert_true(contains_fallback_ffi_file(entry.fallback_ffi_file))
    if entry.helper_only {
      assert_eq(entry.public_symbols.length(), 0)
      assert_eq(entry.ffi_wrappers.length(), 0)
      assert_true(!entry.fallback_mirror_exports)
    } else {
      assert_true(entry.public_symbols.length() > 0)
      assert_eq(entry.public_symbols.length(), entry.ffi_wrappers.length())
    }
  }
}

///|
test "native stub capability ledger classifies async-style families" {
  let required = [
    "common-status", "common-handle", "common-bytes", "common", "loader", "listing",
    "adapter", "session", "send", "receive", "capture", "filter", "pcap-common",
    "pcap", "fallback", "clock-windows", "clock-posix", "clock-unsupported", "frame-pool-common",
    "frame-pool-lifecycle", "frame-pool-state", "frame-pool-io",
  ]
  for family in required {
    assert_true(contains_capability_family(family))
  }
  for entry in native_stub_capability_ledger() {
    if entry.capability_family == "fallback" {
      assert_true(entry.fallback_mirror_exports)
      assert_true(entry.target_gate == StubTargetNonWindowsUnsupported)
      assert_true(entry.live_boundary == StubUnsupportedOnly)
      assert_eq(entry.phase, "phase3-fallback")
    }
    if entry.capability_family == "common-status" {
      assert_eq(entry.c_file, "stub_common_status.c")
      assert_true(!entry.helper_only)
      assert_eq(entry.public_symbols.length(), 3)
      assert_true(entry.live_boundary == StubNoLiveIo)
    }
    if entry.capability_family == "common-handle" {
      assert_eq(entry.c_file, "stub_common_handle.c")
      assert_true(entry.helper_only)
      assert_eq(entry.public_symbols.length(), 0)
      assert_true(entry.live_boundary == StubNoLiveIo)
    }
    if entry.capability_family == "common-bytes" {
      assert_eq(entry.c_file, "stub_common_bytes.c")
      assert_true(entry.helper_only)
      assert_eq(entry.public_symbols.length(), 0)
      assert_true(entry.live_boundary == StubNoLiveIo)
    }
    if entry.capability_family == "common" {
      assert_true(entry.helper_only)
      assert_eq(entry.public_symbols.length(), 0)
    }
    if entry.capability_family == "clock-windows" {
      assert_eq(entry.c_file, "stub_clock_windows.c")
      assert_true(entry.target_gate == StubTargetWindowsOnly)
      assert_true(entry.live_boundary == StubNoLiveIo)
      assert_true(!entry.fallback_mirror_exports)
    }
    if entry.capability_family == "clock-posix" {
      assert_eq(entry.c_file, "stub_clock_posix.c")
      assert_true(entry.target_gate == StubTargetPosixLike)
      assert_true(entry.live_boundary == StubNoLiveIo)
      assert_true(!entry.fallback_mirror_exports)
    }
    if entry.capability_family == "clock-unsupported" {
      assert_eq(entry.c_file, "stub_clock_unsupported.c")
      assert_true(entry.live_boundary == StubUnsupportedOnly)
      assert_true(entry.fallback_mirror_exports)
    }
    if entry.capability_family == "pcap-common" {
      assert_eq(entry.c_file, "stub_pcap_common.c")
      assert_true(entry.helper_only)
      assert_eq(entry.public_symbols.length(), 0)
      assert_true(entry.live_boundary == StubLocalArtifactOnly)
    }
    if entry.capability_family == "pcap" {
      assert_eq(entry.c_file, "stub_pcap_writer.c")
      assert_true(entry.live_boundary == StubLocalArtifactOnly)
      assert_true(!entry.fallback_mirror_exports)
    }
    if entry.capability_family == "frame-pool-common" {
      assert_eq(entry.c_file, "stub_frame_pool_common.c")
      assert_true(entry.helper_only)
      assert_eq(entry.public_symbols.length(), 0)
      assert_true(entry.live_boundary == StubLocalBufferOnly)
    }
    if entry.capability_family == "frame-pool-lifecycle" {
      assert_eq(entry.c_file, "stub_frame_pool_lifecycle.c")
      assert_true(!entry.helper_only)
      assert_true(entry.live_boundary == StubLocalBufferOnly)
    }
    if entry.capability_family == "frame-pool-state" {
      assert_eq(entry.c_file, "stub_frame_pool_state.c")
      assert_true(!entry.helper_only)
      assert_true(entry.live_boundary == StubLocalBufferOnly)
    }
    if entry.capability_family == "frame-pool-io" {
      assert_eq(entry.c_file, "stub_frame_pool_io.c")
      assert_true(!entry.helper_only)
      assert_true(entry.live_boundary == StubLocalBufferOnly)
    }
  }
}

///|
test "native stub capability ledger subsumes split responsibility matrices" {
  for responsibility in common_split_responsibilities() {
    let entry = find_ledger_entry(responsibility.file)
    assert_eq(entry.phase, responsibility.phase)
    assert_eq(entry.helper_only, responsibility.helper_only)
    assert_eq(
      entry.fallback_mirror_exports,
      responsibility.fallback_mirror_exports,
    )
    assert_true(
      same_symbol_set(entry.public_symbols, responsibility.expected_symbols),
    )
  }
  for responsibility in clock_split_responsibilities() {
    let entry = find_ledger_entry(responsibility.file)
    assert_eq(entry.phase, responsibility.phase)
    assert_eq(entry.helper_only, responsibility.helper_only)
    assert_eq(
      entry.fallback_mirror_exports,
      responsibility.fallback_mirror_exports,
    )
    assert_true(
      same_symbol_set(entry.public_symbols, responsibility.expected_symbols),
    )
  }
  for responsibility in npcap_split_responsibilities() {
    let entry = find_ledger_entry(responsibility.file)
    assert_eq(entry.phase, responsibility.phase)
    assert_eq(entry.helper_only, responsibility.helper_only)
    assert_eq(
      entry.fallback_mirror_exports,
      responsibility.fallback_mirror_exports,
    )
    assert_true(
      same_symbol_set(entry.public_symbols, responsibility.expected_symbols),
    )
  }
  for responsibility in pcap_split_responsibilities() {
    let entry = find_ledger_entry(responsibility.file)
    assert_eq(entry.helper_only, responsibility.helper_only)
    assert_eq(
      entry.fallback_mirror_exports,
      responsibility.fallback_mirror_exports,
    )
    assert_true(
      same_symbol_set(entry.public_symbols, responsibility.expected_symbols),
    )
  }
  for responsibility in frame_pool_split_responsibilities() {
    let entry = find_ledger_entry(responsibility.file)
    assert_eq(entry.helper_only, responsibility.helper_only)
    assert_eq(
      entry.fallback_mirror_exports,
      responsibility.fallback_mirror_exports,
    )
    assert_true(
      same_symbol_set(entry.public_symbols, responsibility.expected_symbols),
    )
  }
  for responsibility in raw_socket_split_responsibilities() {
    let entry = find_ledger_entry(responsibility.file)
    assert_eq(entry.helper_only, responsibility.helper_only)
    assert_eq(
      entry.fallback_mirror_exports,
      responsibility.fallback_mirror_exports,
    )
    assert_true(
      same_symbol_set(entry.public_symbols, responsibility.expected_symbols),
    )
  }
  for responsibility in udp_split_responsibilities() {
    let entry = find_ledger_entry(responsibility.file)
    assert_eq(entry.helper_only, responsibility.helper_only)
    assert_eq(
      entry.fallback_mirror_exports,
      responsibility.fallback_mirror_exports,
    )
    assert_true(
      same_symbol_set(entry.public_symbols, responsibility.expected_symbols),
    )
  }
}

///|
test "common split keeps root helpers private and status ABI explicit" {
  let common = find_module("native.stub.common")
  let roster = common_symbol_roster()
  let header_helpers = common_header_helper_declarations()
  let handle_helpers = common_handle_helper_symbols()
  let byte_helpers = common_byte_order_helper_symbols()
  assert_eq(roster.length(), 3)
  assert_true(contains_file(common.c_files, "stub_common_status.c"))
  assert_true(contains_file(common.c_files, "stub_common_handle.c"))
  assert_true(contains_file(common.c_files, "stub_common_bytes.c"))
  assert_true(contains_file(common.support_files, "stub_common.h"))
  for symbol in header_helpers {
    assert_true(!contains_symbol(roster, symbol))
  }
  let mut helper_only_count = 0
  let mut status_owner_count = 0
  let mut handle_owner_count = 0
  let mut byte_owner_count = 0
  let mut public_owner_count = 0
  for responsibility in common_split_responsibilities() {
    assert_eq(responsibility.phase, "phase0-common")
    assert_true(!responsibility.fallback_mirror_exports)
    if responsibility.helper_only {
      assert_eq(responsibility.expected_symbols.length(), 0)
      assert_true(!responsibility.status_exports)
      helper_only_count += 1
    } else {
      assert_true(responsibility.status_exports)
      assert_true(responsibility.expected_symbols.length() > 0)
      status_owner_count += 1
      for symbol in responsibility.expected_symbols {
        assert_true(contains_symbol(roster, symbol))
      }
      public_owner_count += responsibility.expected_symbols.length()
    }
    if responsibility.handle_helper {
      assert_eq(responsibility.file, "stub_common_handle.c")
      handle_owner_count += 1
      for symbol in handle_helpers {
        assert_true(contains_symbol(header_helpers, symbol))
        assert_true(!contains_symbol(roster, symbol))
      }
    }
    if responsibility.byte_order_helper {
      assert_eq(responsibility.file, "stub_common_bytes.c")
      byte_owner_count += 1
      for symbol in byte_helpers {
        assert_true(contains_symbol(header_helpers, symbol))
        assert_true(!contains_symbol(roster, symbol))
      }
    }
  }
  assert_eq(helper_only_count, 2)
  assert_eq(status_owner_count, 1)
  assert_eq(handle_owner_count, 1)
  assert_eq(byte_owner_count, 1)
  assert_eq(public_owner_count, roster.length())
}

///|
test "clock split keeps platform owners mutually exclusive" {
  let clock = find_module("native.stub.clock")
  let responsibilities = clock_split_responsibilities()
  let mut windows_owner_count = 0
  let mut posix_owner_count = 0
  let mut fallback_mirror_count = 0
  assert_eq(clock.c_files.length(), responsibilities.length())
  assert_true(contains_file(clock.c_files, "stub_clock_windows.c"))
  assert_true(contains_file(clock.c_files, "stub_clock_posix.c"))
  assert_true(contains_file(clock.c_files, "stub_clock_unsupported.c"))
  for responsibility in responsibilities {
    assert_true(contains_file(clock.c_files, responsibility.file))
    assert_true(!responsibility.helper_only)
    assert_true(
      same_symbol_set(responsibility.expected_symbols, [
        "lockwire_native_highres_micros",
      ]),
    )
    if responsibility.windows_exports {
      assert_true(!responsibility.posix_exports)
      assert_true(!responsibility.fallback_mirror_exports)
      windows_owner_count += responsibility.expected_symbols.length()
    }
    if responsibility.posix_exports {
      assert_true(!responsibility.windows_exports)
      assert_true(!responsibility.fallback_mirror_exports)
      posix_owner_count += responsibility.expected_symbols.length()
    }
    if responsibility.fallback_mirror_exports {
      assert_true(!responsibility.windows_exports)
      assert_true(!responsibility.posix_exports)
      fallback_mirror_count += 1
    }
  }
  assert_eq(windows_owner_count, 1)
  assert_eq(posix_owner_count, 1)
  assert_eq(fallback_mirror_count, 1)
}

///|
test "FramePool split keeps helper common private and ABI owners explicit" {
  let frame_pool = find_module("native.stub.frame_pool")
  let roster = frame_pool_symbol_roster()
  let header_helpers = frame_pool_header_helper_declarations()
  let common_helpers = frame_pool_common_helper_symbols()
  assert_eq(roster.length(), 15)
  assert_true(contains_file(frame_pool.c_files, "stub_frame_pool_common.c"))
  assert_true(contains_file(frame_pool.c_files, "stub_frame_pool_lifecycle.c"))
  assert_true(contains_file(frame_pool.c_files, "stub_frame_pool_state.c"))
  assert_true(contains_file(frame_pool.c_files, "stub_frame_pool_io.c"))
  assert_true(contains_file(frame_pool.support_files, "stub_frame_pool.h"))
  for symbol in header_helpers {
    assert_true(!contains_symbol(roster, symbol))
  }
  for symbol in common_helpers {
    assert_true(contains_symbol(header_helpers, symbol))
    assert_true(!contains_symbol(roster, symbol))
  }
  let mut helper_only_count = 0
  let mut public_owner_count = 0
  let mut lifecycle_owner_count = 0
  let mut state_owner_count = 0
  let mut io_owner_count = 0
  for responsibility in frame_pool_split_responsibilities() {
    if responsibility.helper_only {
      assert_eq(responsibility.file, "stub_frame_pool_common.c")
      assert_eq(responsibility.expected_symbols.length(), 0)
      assert_true(!responsibility.lifecycle_exports)
      assert_true(!responsibility.state_exports)
      assert_true(!responsibility.io_exports)
      helper_only_count += 1
    } else {
      assert_true(!responsibility.fallback_mirror_exports)
      assert_true(responsibility.expected_symbols.length() > 0)
      let mut owner_flags = 0
      if responsibility.lifecycle_exports {
        assert_eq(responsibility.file, "stub_frame_pool_lifecycle.c")
        owner_flags += 1
        lifecycle_owner_count += 1
      }
      if responsibility.state_exports {
        assert_eq(responsibility.file, "stub_frame_pool_state.c")
        owner_flags += 1
        state_owner_count += 1
      }
      if responsibility.io_exports {
        assert_eq(responsibility.file, "stub_frame_pool_io.c")
        owner_flags += 1
        io_owner_count += 1
      }
      assert_eq(owner_flags, 1)
      for symbol in responsibility.expected_symbols {
        assert_true(contains_symbol(roster, symbol))
      }
      public_owner_count += responsibility.expected_symbols.length()
    }
  }
  assert_eq(helper_only_count, 1)
  assert_eq(lifecycle_owner_count, 1)
  assert_eq(state_owner_count, 1)
  assert_eq(io_owner_count, 1)
  assert_eq(public_owner_count, roster.length())
}

///|
test "pcap writer split keeps helper common private" {
  let pcap = find_module("native.stub.pcap_writer")
  let roster = pcap_symbol_roster()
  let header_helpers = pcap_header_helper_declarations()
  let common_helpers = pcap_common_helper_symbols()
  assert_eq(roster.length(), 4)
  assert_true(contains_file(pcap.c_files, "stub_pcap_common.c"))
  assert_true(contains_file(pcap.c_files, "stub_pcap_writer.c"))
  assert_true(contains_file(pcap.support_files, "stub_pcap.h"))
  for symbol in header_helpers {
    assert_true(!contains_symbol(roster, symbol))
  }
  for symbol in common_helpers {
    assert_true(contains_symbol(header_helpers, symbol))
  }
  let mut writer_export_count = 0
  let mut helper_only_count = 0
  for responsibility in pcap_split_responsibilities() {
    assert_true(contains_catalog_file(responsibility.file))
    for symbol in responsibility.expected_symbols {
      assert_true(contains_symbol(roster, symbol))
    }
    if responsibility.writer_exports {
      assert_true(!responsibility.helper_only)
      assert_true(!responsibility.fallback_mirror_exports)
      assert_eq(responsibility.file, "stub_pcap_writer.c")
      writer_export_count += responsibility.expected_symbols.length()
    }
    if responsibility.helper_only {
      assert_true(!responsibility.writer_exports)
      assert_true(!responsibility.fallback_mirror_exports)
      assert_eq(responsibility.file, "stub_pcap_common.c")
      assert_eq(responsibility.expected_symbols.length(), 0)
      helper_only_count += 1
    }
  }
  assert_eq(writer_export_count, roster.length())
  assert_eq(helper_only_count, 1)
  assert_eq(common_helpers.length(), 7)
}

///|
test "npcap unsupported fallback stays isolated in catalog" {
  let npcap = find_module("native.stub.npcap_unsupported")
  assert_true(contains_file(npcap.c_files, "stub_npcap_unsupported.c"))
  assert_eq(npcap.c_files.length(), 1)
  assert_true(contains_file(npcap.fallback_ffi_files, "ffi_npcap_fallback.mbt"))
  assert_true(contains_file(npcap.native_ffi_files, "ffi_npcap_native.mbt"))
  assert_eq(npcap.support_files.length(), 1)
  assert_true(contains_file(npcap.support_files, "stub_common.h"))
  assert_true(!contains_file(npcap.support_files, "stub_npcap_windows.h"))
  assert_true(npcap.fallback_behavior == StubFallbackNativeUnsupportedSymbols)
  assert_true(npcap.live_boundary == StubUnsupportedOnly)
  assert_true(npcap.target_gate == StubTargetNonWindowsUnsupported)
  assert_true(!npcap.raw_adapter_implemented)
  assert_true(!npcap.live_adapter_implemented)
}

///|
test "Npcap split responsibility matrix covers every C file" {
  let roster = npcap_symbol_roster()
  let responsibilities = npcap_split_responsibilities()
  let mut windows_export_count = 0
  let mut fallback_mirror_count = 0
  let mut helper_only_count = 0
  for responsibility in responsibilities {
    assert_true(contains_catalog_file(responsibility.file))
    for symbol in responsibility.expected_symbols {
      assert_true(contains_symbol(roster, symbol))
    }
    if responsibility.windows_implementation_exports {
      assert_true(!responsibility.fallback_mirror_exports)
      assert_true(!responsibility.helper_only)
      windows_export_count += responsibility.expected_symbols.length()
    }
    if responsibility.fallback_mirror_exports {
      assert_true(!responsibility.windows_implementation_exports)
      assert_true(!responsibility.helper_only)
      assert_eq(responsibility.expected_symbols.length(), roster.length())
      fallback_mirror_count += 1
    }
    if responsibility.helper_only {
      assert_true(!responsibility.windows_implementation_exports)
      assert_true(!responsibility.fallback_mirror_exports)
      assert_eq(responsibility.expected_symbols.length(), 0)
      helper_only_count += 1
    }
  }
  assert_eq(windows_export_count, roster.length())
  assert_eq(fallback_mirror_count, 1)
  assert_eq(helper_only_count, 1)
}

///|
test "Npcap FFI shim symbols map one-to-one to split C ownership" {
  let responsibilities = npcap_split_responsibilities()
  for binding in npcap_ffi_bindings() {
    assert_true(binding.file != "stub_npcap_unsupported.c")
    assert_eq(binding.shim_file, "ffi_npcap_native.mbt")
    let mut owner_count = 0
    for responsibility in responsibilities {
      if contains_symbol(responsibility.expected_symbols, binding.symbol) &&
        !responsibility.fallback_mirror_exports &&
        !responsibility.helper_only {
        owner_count += 1
        assert_eq(responsibility.file, binding.file)
        assert_eq(responsibility.phase, binding.phase)
      }
    }
    assert_eq(owner_count, 1)
  }
}

///|
test "Npcap native/fallback shim ownership matrices are explicit and disjoint" {
  let roster = npcap_symbol_roster()
  let responsibilities = npcap_split_responsibilities()
  let native_bindings = npcap_ffi_bindings()
  let fallback_bindings = npcap_fallback_ffi_bindings()
  let mut native_count = 0
  let mut fallback_count = 0
  for binding in native_bindings {
    assert_eq(binding.shim_file, "ffi_npcap_native.mbt")
    assert_true(contains_symbol(roster, binding.symbol))
    let mut owner_count = 0
    for responsibility in responsibilities {
      if contains_symbol(responsibility.expected_symbols, binding.symbol) &&
        responsibility.windows_implementation_exports &&
        !responsibility.helper_only &&
        !responsibility.fallback_mirror_exports {
        owner_count += 1
        assert_eq(responsibility.file, binding.file)
        assert_eq(responsibility.phase, binding.phase)
      }
    }
    assert_eq(owner_count, 1)
    native_count += 1
  }
  for binding in fallback_bindings {
    assert_eq(binding.shim_file, "ffi_npcap_fallback.mbt")
    assert_eq(binding.file, "stub_npcap_unsupported.c")
    assert_eq(binding.phase, "phase3-fallback")
    assert_true(contains_symbol(roster, binding.symbol))
    let mut owner_count = 0
    for responsibility in responsibilities {
      if contains_symbol(responsibility.expected_symbols, binding.symbol) &&
        responsibility.fallback_mirror_exports &&
        !responsibility.helper_only {
        owner_count += 1
        assert_eq(responsibility.phase, binding.phase)
      }
    }
    assert_eq(owner_count, 1)
    fallback_count += 1
  }
  assert_eq(native_count, roster.length())
  assert_eq(fallback_count, roster.length())
}

///|
test "Npcap split phase boundaries cover shim and fallback owners" {
  let responsibilities = npcap_split_responsibilities()
  let mut phase1_count = 0
  let mut phase2_count = 0
  let mut phase3_count = 0
  for responsibility in responsibilities {
    assert_npcap_file_phase(responsibility.file, responsibility.phase)
    if responsibility.phase == "phase1-platform" {
      assert_true(!responsibility.fallback_mirror_exports)
      phase1_count += 1
    } else if responsibility.phase == "phase2-execution" {
      assert_true(responsibility.windows_implementation_exports)
      assert_true(!responsibility.fallback_mirror_exports)
      assert_true(!responsibility.helper_only)
      phase2_count += 1
    } else if responsibility.phase == "phase3-fallback" {
      assert_true(!responsibility.windows_implementation_exports)
      assert_true(responsibility.fallback_mirror_exports)
      assert_true(!responsibility.helper_only)
      phase3_count += 1
    } else {
      abort("unexpected Npcap phase")
    }
  }
  assert_eq(phase1_count, 2)
  assert_eq(phase2_count, 5)
  assert_eq(phase3_count, 1)
  for binding in npcap_ffi_bindings() {
    let mut owner_count = 0
    for responsibility in responsibilities {
      if responsibility.file == binding.file &&
        contains_symbol(responsibility.expected_symbols, binding.symbol) {
        owner_count += 1
        assert_eq(responsibility.phase, binding.phase)
        assert_true(
          responsibility.phase == "phase1-platform" ||
          responsibility.phase == "phase2-execution",
        )
        assert_true(!responsibility.fallback_mirror_exports)
      }
    }
    assert_eq(owner_count, 1)
  }
  for binding in npcap_fallback_ffi_bindings() {
    let mut owner_count = 0
    for responsibility in responsibilities {
      if responsibility.file == binding.file &&
        contains_symbol(responsibility.expected_symbols, binding.symbol) {
        owner_count += 1
        assert_eq(responsibility.phase, "phase3-fallback")
        assert_eq(responsibility.phase, binding.phase)
        assert_true(responsibility.fallback_mirror_exports)
      }
    }
    assert_eq(owner_count, 1)
  }
}

///|
test "Npcap shared header contract stays helper-only in catalog vocabulary" {
  let roster = npcap_symbol_roster()
  let header_helpers = npcap_header_helper_declarations()
  let common_helpers = npcap_common_helper_symbols()
  for symbol in header_helpers {
    assert_true(!contains_symbol(roster, symbol))
  }
  for symbol in common_helpers {
    assert_true(contains_symbol(header_helpers, symbol))
  }
  let mut common_count = 0
  for responsibility in npcap_split_responsibilities() {
    if responsibility.file == "stub_npcap_windows_common.c" {
      common_count += 1
      assert_eq(responsibility.phase, "phase1-platform")
      assert_true(responsibility.helper_only)
      assert_true(!responsibility.windows_implementation_exports)
      assert_true(!responsibility.fallback_mirror_exports)
      assert_eq(responsibility.expected_symbols.length(), 0)
    }
    if responsibility.helper_only {
      assert_eq(responsibility.file, "stub_npcap_windows_common.c")
    }
  }
  assert_eq(common_count, 1)
  assert_eq(common_helpers.length(), 4)
}

///|
test "UDP symbol roster is explicit and in sync with catalog expectations" {
  let roster = native_stub_udp_symbol_roster()
  assert_eq(roster.length(), 5)
  assert_true(contains_symbol(roster, "lockwire_native_udp_open"))
  assert_true(contains_symbol(roster, "lockwire_native_udp_bound_port"))
  assert_true(contains_symbol(roster, "lockwire_native_udp_sendto"))
  assert_true(contains_symbol(roster, "lockwire_native_udp_receive"))
  assert_true(contains_symbol(roster, "lockwire_native_udp_close"))
  for expectation in udp_windows_symbol_owner_expectations() {
    assert_true(contains_catalog_file(expectation.file))
    assert_true(contains_symbol(roster, expectation.symbol))
  }
  for expectation in udp_posix_symbol_owner_expectations() {
    assert_true(contains_catalog_file(expectation.file))
    assert_true(contains_symbol(roster, expectation.symbol))
  }
}

///|
test "UDP split responsibility matrix covers every C file" {
  let roster = native_stub_udp_symbol_roster()
  let responsibilities = udp_split_responsibilities()
  let mut windows_export_count = 0
  let mut posix_export_count = 0
  let mut fallback_mirror_count = 0
  let mut helper_only_count = 0
  for responsibility in responsibilities {
    assert_true(contains_catalog_file(responsibility.file))
    for symbol in responsibility.expected_symbols {
      assert_true(contains_symbol(roster, symbol))
    }
    if responsibility.windows_implementation_exports {
      assert_true(!responsibility.posix_implementation_exports)
      assert_true(!responsibility.fallback_mirror_exports)
      assert_true(!responsibility.helper_only)
      windows_export_count += responsibility.expected_symbols.length()
    }
    if responsibility.posix_implementation_exports {
      assert_true(!responsibility.windows_implementation_exports)
      assert_true(!responsibility.fallback_mirror_exports)
      assert_true(!responsibility.helper_only)
      posix_export_count += responsibility.expected_symbols.length()
    }
    if responsibility.fallback_mirror_exports {
      assert_true(!responsibility.windows_implementation_exports)
      assert_true(!responsibility.posix_implementation_exports)
      assert_true(!responsibility.helper_only)
      assert_eq(responsibility.expected_symbols.length(), roster.length())
      fallback_mirror_count += 1
    }
    if responsibility.helper_only {
      assert_true(!responsibility.windows_implementation_exports)
      assert_true(!responsibility.posix_implementation_exports)
      assert_true(!responsibility.fallback_mirror_exports)
      assert_eq(responsibility.expected_symbols.length(), 0)
      helper_only_count += 1
    }
  }
  assert_eq(windows_export_count, roster.length())
  assert_eq(posix_export_count, roster.length())
  assert_eq(fallback_mirror_count, 1)
  assert_eq(helper_only_count, 2)
}

///|
test "raw socket symbol roster is explicit and in sync with catalog expectations" {
  let roster = native_stub_raw_socket_symbol_roster()
  let raw = find_module("native.stub.raw_socket_linux")
  assert_eq(roster.length(), 6)
  assert_true(raw.raw_adapter_implemented)
  assert_true(raw.live_adapter_implemented)
  assert_true(contains_file(raw.c_files, "stub_raw_socket_linux_adapter.c"))
  assert_true(contains_file(raw.c_files, "stub_raw_socket_linux_list.c"))
  assert_true(contains_file(raw.c_files, "stub_raw_socket_linux_send.c"))
  assert_true(contains_file(raw.c_files, "stub_raw_socket_linux_capture.c"))
  assert_true(contains_file(raw.c_files, "stub_raw_socket_unsupported.c"))
  assert_true(contains_file(raw.c_files, "stub_raw_socket_linux_common.c"))
  assert_true(
    contains_symbol(roster, "lockwire_native_raw_socket_adapter_implemented"),
  )
  assert_true(
    contains_symbol(roster, "lockwire_native_raw_socket_list_interfaces_text"),
  )
  assert_true(contains_symbol(roster, "lockwire_native_raw_socket_open"))
  assert_true(contains_symbol(roster, "lockwire_native_raw_socket_send_packet"))
  assert_true(contains_symbol(roster, "lockwire_native_raw_socket_capture_one"))
  assert_true(contains_symbol(roster, "lockwire_native_raw_socket_close"))
}

///|
test "raw socket symbol ownership matrix is explicit and stable" {
  let raw = find_module("native.stub.raw_socket_linux")
  let roster = native_stub_raw_socket_symbol_roster()
  assert_eq(raw.support_files.length(), 1)
  assert_eq(raw.support_files[0], "stub_common.h")
  assert_true(raw.live_boundary == StubLiveAdapterSurfaceOnly)
  assert_true(raw.target_gate == StubTargetLinuxOnly)
  assert_true(raw.raw_adapter_implemented)
  assert_true(raw.live_adapter_implemented)
  assert_eq(roster.length(), raw_socket_symbol_owner_expectations().length())
  for expectation in raw_socket_symbol_owner_expectations() {
    assert_true(contains_file(raw.c_files, expectation.file))
    assert_true(contains_symbol(roster, expectation.symbol))
  }
}

///|
test "raw socket split keeps include boundary and fallback contract explicit" {
  let raw = find_module("native.stub.raw_socket_linux")
  let expected_c_files = [
    "stub_raw_socket_linux_common.c", "stub_raw_socket_linux_adapter.c", "stub_raw_socket_linux_send.c",
    "stub_raw_socket_linux_capture.c", "stub_raw_socket_linux_list.c", "stub_raw_socket_unsupported.c",
  ]
  let expected_support_files = ["stub_common.h"]
  assert_eq(raw.c_files.length(), expected_c_files.length())
  for expected in expected_c_files {
    assert_true(contains_file(raw.c_files, expected))
  }
  assert_eq(raw.support_files.length(), expected_support_files.length())
  for expected in expected_support_files {
    assert_true(contains_file(raw.support_files, expected))
  }
  assert_true(raw.live_boundary == StubLiveAdapterSurfaceOnly)
  assert_true(raw.target_gate == StubTargetLinuxOnly)
  assert_true(raw.raw_adapter_implemented)
  assert_true(raw.live_adapter_implemented)
  assert_true(raw.moonbit_fallback_available)
  assert_true(raw.fallback_behavior == StubFallbackMoonBitAndNativeUnsupported)
}

///|
test "raw socket unsupported fallback stays isolated in catalog" {
  let raw = find_module("native.stub.raw_socket_linux")
  assert_true(contains_file(raw.c_files, "stub_raw_socket_unsupported.c"))
  assert_true(contains_file(raw.native_ffi_files, "ffi_raw_socket_native.mbt"))
  assert_true(
    contains_file(raw.fallback_ffi_files, "ffi_raw_socket_fallback.mbt"),
  )
  assert_true(!contains_file(raw.support_files, "stub_raw_socket_linux.h"))
  assert_true(raw.moonbit_fallback_available)
  assert_true(raw.fallback_behavior == StubFallbackMoonBitAndNativeUnsupported)
  assert_true(raw.live_boundary == StubLiveAdapterSurfaceOnly)
}

///|
test "raw socket split responsibility matrix covers every C file" {
  let raw = find_module("native.stub.raw_socket_linux")
  let roster = native_stub_raw_socket_symbol_roster()
  let responsibilities = raw_socket_split_responsibilities()
  let mut linux_export_count = 0
  let mut fallback_mirror_count = 0
  let mut helper_only_count = 0
  assert_eq(raw.c_files.length(), responsibilities.length())
  for file in raw.c_files {
    assert_true(contains_responsibility_file(responsibilities, file))
  }
  for responsibility in responsibilities {
    assert_true(contains_file(raw.c_files, responsibility.file))
    for symbol in responsibility.expected_symbols {
      assert_true(contains_symbol(roster, symbol))
    }
    if responsibility.linux_implementation_exports {
      assert_true(!responsibility.fallback_mirror_exports)
      assert_true(!responsibility.helper_only)
      linux_export_count += responsibility.expected_symbols.length()
    }
    if responsibility.fallback_mirror_exports {
      assert_true(!responsibility.linux_implementation_exports)
      assert_true(!responsibility.helper_only)
      assert_eq(responsibility.expected_symbols.length(), roster.length())
      fallback_mirror_count += 1
    }
    if responsibility.helper_only {
      assert_true(!responsibility.linux_implementation_exports)
      assert_true(!responsibility.fallback_mirror_exports)
      assert_eq(responsibility.expected_symbols.length(), 0)
      helper_only_count += 1
    }
  }
  assert_eq(linux_export_count, roster.length())
  assert_eq(fallback_mirror_count, 1)
  assert_eq(helper_only_count, 1)
}

///|
struct RawSocketSymbolOwnerExpectation {
  symbol : String
  file : String
}

///|
struct NpcapFfiBinding {
  symbol : String
  file : String
  phase : String
  shim_file : String
}

///|
struct UdpSymbolOwnerExpectation {
  symbol : String
  file : String
}

///|
struct CommonSplitResponsibility {
  file : String
  phase : String
  status_exports : Bool
  handle_helper : Bool
  byte_order_helper : Bool
  fallback_mirror_exports : Bool
  helper_only : Bool
  expected_symbols : Array[String]
}

///|
struct ClockSplitResponsibility {
  file : String
  phase : String
  windows_exports : Bool
  posix_exports : Bool
  fallback_mirror_exports : Bool
  helper_only : Bool
  expected_symbols : Array[String]
}

///|
struct NpcapSplitResponsibility {
  file : String
  phase : String
  windows_implementation_exports : Bool
  fallback_mirror_exports : Bool
  helper_only : Bool
  expected_symbols : Array[String]
}

///|
struct PcapSplitResponsibility {
  file : String
  writer_exports : Bool
  fallback_mirror_exports : Bool
  helper_only : Bool
  expected_symbols : Array[String]
}

///|
struct FramePoolSplitResponsibility {
  file : String
  lifecycle_exports : Bool
  state_exports : Bool
  io_exports : Bool
  fallback_mirror_exports : Bool
  helper_only : Bool
  expected_symbols : Array[String]
}

///|
struct RawSocketSplitResponsibility {
  file : String
  linux_implementation_exports : Bool
  fallback_mirror_exports : Bool
  helper_only : Bool
  expected_symbols : Array[String]
}

///|
struct UdpSplitResponsibility {
  file : String
  windows_implementation_exports : Bool
  posix_implementation_exports : Bool
  fallback_mirror_exports : Bool
  helper_only : Bool
  expected_symbols : Array[String]
}

///|
fn common_symbol_roster() -> Array[String] {
  [
    "lockwire_native_stub_version", "lockwire_native_last_error_code", "lockwire_native_last_error_message",
  ]
}

///|
fn common_header_helper_declarations() -> Array[String] {
  [
    "lockwire_native_set_error", "lockwire_native_handle_alloc", "lockwire_native_handle_is_valid",
    "lockwire_native_u16_to_network", "lockwire_native_u16_from_network",
  ]
}

///|
fn common_handle_helper_symbols() -> Array[String] {
  ["lockwire_native_handle_alloc", "lockwire_native_handle_is_valid"]
}

///|
fn common_byte_order_helper_symbols() -> Array[String] {
  ["lockwire_native_u16_to_network", "lockwire_native_u16_from_network"]
}

///|
fn npcap_symbol_roster() -> Array[String] {
  [
    "lockwire_native_npcap_probe_implemented", "lockwire_native_npcap_runtime_available",
    "lockwire_native_npcap_configure_resolved_loader", "lockwire_native_npcap_list_interfaces_text",
    "lockwire_native_npcap_live_adapter_implemented", "lockwire_native_npcap_open_live",
    "lockwire_native_npcap_send_packet", "lockwire_native_npcap_set_filter", "lockwire_native_npcap_capture_one",
    "lockwire_native_npcap_close_live",
  ]
}

///|
fn npcap_header_helper_declarations() -> Array[String] {
  [
    "lockwire_native_npcap_ensure", "lockwire_native_npcap_findalldevs", "lockwire_native_npcap_freealldevs",
    "lockwire_native_npcap_live_ensure", "lockwire_native_npcap_open_live_handle",
    "lockwire_native_npcap_close_handle", "lockwire_native_npcap_sendpacket_handle",
    "lockwire_native_npcap_next_ex_handle", "lockwire_native_npcap_geterr_handle",
    "lockwire_native_npcap_compile_filter_handle", "lockwire_native_npcap_setfilter_handle",
    "lockwire_native_npcap_freecode_handle", "lockwire_native_npcap_live_handle_get",
    "lockwire_native_npcap_live_handle_alloc", "lockwire_native_npcap_live_handle_release",
    "lockwire_native_npcap_copy_moonbit_bytes_to_c_string",
  ]
}

///|
fn npcap_common_helper_symbols() -> Array[String] {
  [
    "lockwire_native_npcap_live_handle_get", "lockwire_native_npcap_live_handle_alloc",
    "lockwire_native_npcap_live_handle_release", "lockwire_native_npcap_copy_moonbit_bytes_to_c_string",
  ]
}

///|
fn pcap_symbol_roster() -> Array[String] {
  [
    "lockwire_native_pcap_open", "lockwire_native_pcap_write_packet", "lockwire_native_pcap_write_packet_at",
    "lockwire_native_pcap_close",
  ]
}

///|
fn pcap_header_helper_declarations() -> Array[String] {
  [
    "lockwire_native_pcap_handle_get", "lockwire_native_pcap_handle_alloc", "lockwire_native_pcap_handle_release",
    "lockwire_native_pcap_ensure_parent_dir", "lockwire_native_pcap_timestamp", "lockwire_native_pcap_write_u16_le",
    "lockwire_native_pcap_write_u32_le",
  ]
}

///|
fn pcap_common_helper_symbols() -> Array[String] {
  [
    "lockwire_native_pcap_handle_get", "lockwire_native_pcap_handle_alloc", "lockwire_native_pcap_handle_release",
    "lockwire_native_pcap_ensure_parent_dir", "lockwire_native_pcap_timestamp", "lockwire_native_pcap_write_u16_le",
    "lockwire_native_pcap_write_u32_le",
  ]
}

///|
fn frame_pool_symbol_roster() -> Array[String] {
  [
    "lockwire_native_frame_pool_create", "lockwire_native_frame_pool_destroy", "lockwire_native_frame_pool_acquire",
    "lockwire_native_frame_pool_acquire_rx", "lockwire_native_frame_pool_release",
    "lockwire_native_frame_pool_mark_filled", "lockwire_native_frame_pool_mark_sending",
    "lockwire_native_frame_pool_mark_sent", "lockwire_native_frame_pool_mark_received",
    "lockwire_native_frame_pool_free_count", "lockwire_native_frame_pool_slot_state",
    "lockwire_native_frame_pool_slot_length", "lockwire_native_frame_pool_write",
    "lockwire_native_frame_pool_read_into", "lockwire_native_frame_pool_copy",
  ]
}

///|
fn frame_pool_header_helper_declarations() -> Array[String] {
  [
    "lockwire_native_frame_pool_handle_alloc", "lockwire_native_frame_pool_handle_release",
    "lockwire_native_frame_pool_get", "lockwire_native_frame_pool_slot_is_valid",
    "lockwire_native_frame_pool_slot_ptr", "lockwire_native_frame_pool_bounds_ok",
  ]
}

///|
fn frame_pool_common_helper_symbols() -> Array[String] {
  [
    "lockwire_native_frame_pool_handle_alloc", "lockwire_native_frame_pool_handle_release",
    "lockwire_native_frame_pool_get", "lockwire_native_frame_pool_slot_is_valid",
    "lockwire_native_frame_pool_slot_ptr", "lockwire_native_frame_pool_bounds_ok",
  ]
}

///|
fn npcap_ffi_bindings() -> Array[NpcapFfiBinding] {
  [
    {
      symbol: "lockwire_native_npcap_probe_implemented",
      file: "stub_npcap_windows_loader.c",
      phase: "phase1-platform",
      shim_file: "ffi_npcap_native.mbt",
    },
    {
      symbol: "lockwire_native_npcap_runtime_available",
      file: "stub_npcap_windows_loader.c",
      phase: "phase1-platform",
      shim_file: "ffi_npcap_native.mbt",
    },
    {
      symbol: "lockwire_native_npcap_configure_resolved_loader",
      file: "stub_npcap_windows_loader.c",
      phase: "phase1-platform",
      shim_file: "ffi_npcap_native.mbt",
    },
    {
      symbol: "lockwire_native_npcap_list_interfaces_text",
      file: "stub_npcap_windows_listing.c",
      phase: "phase2-execution",
      shim_file: "ffi_npcap_native.mbt",
    },
    {
      symbol: "lockwire_native_npcap_live_adapter_implemented",
      file: "stub_npcap_windows_live.c",
      phase: "phase2-execution",
      shim_file: "ffi_npcap_native.mbt",
    },
    {
      symbol: "lockwire_native_npcap_open_live",
      file: "stub_npcap_windows_live.c",
      phase: "phase2-execution",
      shim_file: "ffi_npcap_native.mbt",
    },
    {
      symbol: "lockwire_native_npcap_send_packet",
      file: "stub_npcap_windows_live_send.c",
      phase: "phase2-execution",
      shim_file: "ffi_npcap_native.mbt",
    },
    {
      symbol: "lockwire_native_npcap_set_filter",
      file: "stub_npcap_windows_live_filter.c",
      phase: "phase2-execution",
      shim_file: "ffi_npcap_native.mbt",
    },
    {
      symbol: "lockwire_native_npcap_capture_one",
      file: "stub_npcap_windows_live_capture.c",
      phase: "phase2-execution",
      shim_file: "ffi_npcap_native.mbt",
    },
    {
      symbol: "lockwire_native_npcap_close_live",
      file: "stub_npcap_windows_live.c",
      phase: "phase2-execution",
      shim_file: "ffi_npcap_native.mbt",
    },
  ]
}

///|
fn npcap_fallback_ffi_bindings() -> Array[NpcapFfiBinding] {
  [
    {
      symbol: "lockwire_native_npcap_probe_implemented",
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      shim_file: "ffi_npcap_fallback.mbt",
    },
    {
      symbol: "lockwire_native_npcap_runtime_available",
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      shim_file: "ffi_npcap_fallback.mbt",
    },
    {
      symbol: "lockwire_native_npcap_configure_resolved_loader",
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      shim_file: "ffi_npcap_fallback.mbt",
    },
    {
      symbol: "lockwire_native_npcap_list_interfaces_text",
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      shim_file: "ffi_npcap_fallback.mbt",
    },
    {
      symbol: "lockwire_native_npcap_live_adapter_implemented",
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      shim_file: "ffi_npcap_fallback.mbt",
    },
    {
      symbol: "lockwire_native_npcap_open_live",
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      shim_file: "ffi_npcap_fallback.mbt",
    },
    {
      symbol: "lockwire_native_npcap_send_packet",
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      shim_file: "ffi_npcap_fallback.mbt",
    },
    {
      symbol: "lockwire_native_npcap_set_filter",
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      shim_file: "ffi_npcap_fallback.mbt",
    },
    {
      symbol: "lockwire_native_npcap_capture_one",
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      shim_file: "ffi_npcap_fallback.mbt",
    },
    {
      symbol: "lockwire_native_npcap_close_live",
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      shim_file: "ffi_npcap_fallback.mbt",
    },
  ]
}

///|
fn common_split_responsibilities() -> Array[CommonSplitResponsibility] {
  [
    {
      file: "stub_common_status.c",
      phase: "phase0-common",
      status_exports: true,
      handle_helper: false,
      byte_order_helper: false,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_stub_version", "lockwire_native_last_error_code", "lockwire_native_last_error_message",
      ],
    },
    {
      file: "stub_common_handle.c",
      phase: "phase0-common",
      status_exports: false,
      handle_helper: true,
      byte_order_helper: false,
      fallback_mirror_exports: false,
      helper_only: true,
      expected_symbols: [],
    },
    {
      file: "stub_common_bytes.c",
      phase: "phase0-common",
      status_exports: false,
      handle_helper: false,
      byte_order_helper: true,
      fallback_mirror_exports: false,
      helper_only: true,
      expected_symbols: [],
    },
  ]
}

///|
fn clock_split_responsibilities() -> Array[ClockSplitResponsibility] {
  [
    {
      file: "stub_clock_windows.c",
      phase: "phase1-platform",
      windows_exports: true,
      posix_exports: false,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_highres_micros"],
    },
    {
      file: "stub_clock_posix.c",
      phase: "phase1-platform",
      windows_exports: false,
      posix_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_highres_micros"],
    },
    {
      file: "stub_clock_unsupported.c",
      phase: "phase1-platform",
      windows_exports: false,
      posix_exports: false,
      fallback_mirror_exports: true,
      helper_only: false,
      expected_symbols: ["lockwire_native_highres_micros"],
    },
  ]
}

///|
fn npcap_split_responsibilities() -> Array[NpcapSplitResponsibility] {
  [
    {
      file: "stub_npcap_windows_loader.c",
      phase: "phase1-platform",
      windows_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_npcap_probe_implemented", "lockwire_native_npcap_runtime_available",
        "lockwire_native_npcap_configure_resolved_loader",
      ],
    },
    {
      file: "stub_npcap_windows_listing.c",
      phase: "phase2-execution",
      windows_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_npcap_list_interfaces_text"],
    },
    {
      file: "stub_npcap_windows_common.c",
      phase: "phase1-platform",
      windows_implementation_exports: false,
      fallback_mirror_exports: false,
      helper_only: true,
      expected_symbols: [],
    },
    {
      file: "stub_npcap_windows_live.c",
      phase: "phase2-execution",
      windows_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_npcap_live_adapter_implemented", "lockwire_native_npcap_open_live",
        "lockwire_native_npcap_close_live",
      ],
    },
    {
      file: "stub_npcap_windows_live_send.c",
      phase: "phase2-execution",
      windows_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_npcap_send_packet"],
    },
    {
      file: "stub_npcap_windows_live_filter.c",
      phase: "phase2-execution",
      windows_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_npcap_set_filter"],
    },
    {
      file: "stub_npcap_windows_live_capture.c",
      phase: "phase2-execution",
      windows_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_npcap_capture_one"],
    },
    {
      file: "stub_npcap_unsupported.c",
      phase: "phase3-fallback",
      windows_implementation_exports: false,
      fallback_mirror_exports: true,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_npcap_probe_implemented", "lockwire_native_npcap_runtime_available",
        "lockwire_native_npcap_configure_resolved_loader", "lockwire_native_npcap_list_interfaces_text",
        "lockwire_native_npcap_live_adapter_implemented", "lockwire_native_npcap_open_live",
        "lockwire_native_npcap_send_packet", "lockwire_native_npcap_set_filter",
        "lockwire_native_npcap_capture_one", "lockwire_native_npcap_close_live",
      ],
    },
  ]
}

///|
fn assert_npcap_file_phase(file : String, phase : String) -> Unit raise {
  if phase == "phase1-platform" {
    assert_true(
      file == "stub_npcap_windows_loader.c" ||
      file == "stub_npcap_windows_common.c",
    )
  } else if phase == "phase2-execution" {
    assert_true(
      file == "stub_npcap_windows_listing.c" ||
      file == "stub_npcap_windows_live.c" ||
      file == "stub_npcap_windows_live_send.c" ||
      file == "stub_npcap_windows_live_filter.c" ||
      file == "stub_npcap_windows_live_capture.c",
    )
  } else if phase == "phase3-fallback" {
    assert_eq(file, "stub_npcap_unsupported.c")
  } else {
    abort("unexpected Npcap phase")
  }
}

///|
fn pcap_split_responsibilities() -> Array[PcapSplitResponsibility] {
  [
    {
      file: "stub_pcap_common.c",
      writer_exports: false,
      fallback_mirror_exports: false,
      helper_only: true,
      expected_symbols: [],
    },
    {
      file: "stub_pcap_writer.c",
      writer_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_pcap_open", "lockwire_native_pcap_write_packet", "lockwire_native_pcap_write_packet_at",
        "lockwire_native_pcap_close",
      ],
    },
  ]
}

///|
fn frame_pool_split_responsibilities() -> Array[FramePoolSplitResponsibility] {
  [
    {
      file: "stub_frame_pool_common.c",
      lifecycle_exports: false,
      state_exports: false,
      io_exports: false,
      fallback_mirror_exports: false,
      helper_only: true,
      expected_symbols: [],
    },
    {
      file: "stub_frame_pool_lifecycle.c",
      lifecycle_exports: true,
      state_exports: false,
      io_exports: false,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_frame_pool_create", "lockwire_native_frame_pool_destroy",
        "lockwire_native_frame_pool_acquire", "lockwire_native_frame_pool_acquire_rx",
        "lockwire_native_frame_pool_release",
      ],
    },
    {
      file: "stub_frame_pool_state.c",
      lifecycle_exports: false,
      state_exports: true,
      io_exports: false,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_frame_pool_mark_filled", "lockwire_native_frame_pool_mark_sending",
        "lockwire_native_frame_pool_mark_sent", "lockwire_native_frame_pool_mark_received",
        "lockwire_native_frame_pool_free_count", "lockwire_native_frame_pool_slot_state",
        "lockwire_native_frame_pool_slot_length",
      ],
    },
    {
      file: "stub_frame_pool_io.c",
      lifecycle_exports: false,
      state_exports: false,
      io_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_frame_pool_write", "lockwire_native_frame_pool_read_into",
        "lockwire_native_frame_pool_copy",
      ],
    },
  ]
}

///|
fn raw_socket_split_responsibilities() -> Array[RawSocketSplitResponsibility] {
  [
    {
      file: "stub_raw_socket_linux_common.c",
      linux_implementation_exports: false,
      fallback_mirror_exports: false,
      helper_only: true,
      expected_symbols: [],
    },
    {
      file: "stub_raw_socket_linux_adapter.c",
      linux_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_raw_socket_adapter_implemented", "lockwire_native_raw_socket_open",
        "lockwire_native_raw_socket_close",
      ],
    },
    {
      file: "stub_raw_socket_linux_list.c",
      linux_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_raw_socket_list_interfaces_text"],
    },
    {
      file: "stub_raw_socket_linux_send.c",
      linux_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_raw_socket_send_packet"],
    },
    {
      file: "stub_raw_socket_linux_capture.c",
      linux_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_raw_socket_capture_one"],
    },
    {
      file: "stub_raw_socket_unsupported.c",
      linux_implementation_exports: false,
      fallback_mirror_exports: true,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_raw_socket_adapter_implemented", "lockwire_native_raw_socket_list_interfaces_text",
        "lockwire_native_raw_socket_open", "lockwire_native_raw_socket_send_packet",
        "lockwire_native_raw_socket_capture_one", "lockwire_native_raw_socket_close",
      ],
    },
  ]
}

///|
fn udp_split_responsibilities() -> Array[UdpSplitResponsibility] {
  [
    {
      file: "stub_udp_windows_common.c",
      windows_implementation_exports: false,
      posix_implementation_exports: false,
      fallback_mirror_exports: false,
      helper_only: true,
      expected_symbols: [],
    },
    {
      file: "stub_udp_windows_adapter.c",
      windows_implementation_exports: true,
      posix_implementation_exports: false,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_udp_open", "lockwire_native_udp_bound_port", "lockwire_native_udp_close",
      ],
    },
    {
      file: "stub_udp_windows_send.c",
      windows_implementation_exports: true,
      posix_implementation_exports: false,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_udp_sendto"],
    },
    {
      file: "stub_udp_windows_recv.c",
      windows_implementation_exports: true,
      posix_implementation_exports: false,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_udp_receive"],
    },
    {
      file: "stub_udp_posix_common.c",
      windows_implementation_exports: false,
      posix_implementation_exports: false,
      fallback_mirror_exports: false,
      helper_only: true,
      expected_symbols: [],
    },
    {
      file: "stub_udp_posix_adapter.c",
      windows_implementation_exports: false,
      posix_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_udp_open", "lockwire_native_udp_bound_port", "lockwire_native_udp_close",
      ],
    },
    {
      file: "stub_udp_posix_send.c",
      windows_implementation_exports: false,
      posix_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_udp_sendto"],
    },
    {
      file: "stub_udp_posix_recv.c",
      windows_implementation_exports: false,
      posix_implementation_exports: true,
      fallback_mirror_exports: false,
      helper_only: false,
      expected_symbols: ["lockwire_native_udp_receive"],
    },
    {
      file: "stub_udp_unsupported.c",
      windows_implementation_exports: false,
      posix_implementation_exports: false,
      fallback_mirror_exports: true,
      helper_only: false,
      expected_symbols: [
        "lockwire_native_udp_open", "lockwire_native_udp_bound_port", "lockwire_native_udp_sendto",
        "lockwire_native_udp_receive", "lockwire_native_udp_close",
      ],
    },
  ]
}

///|
fn contains_responsibility_file(
  responsibilities : Array[RawSocketSplitResponsibility],
  file : String,
) -> Bool {
  for responsibility in responsibilities {
    if responsibility.file == file {
      return true
    }
  }
  false
}

///|
fn udp_windows_symbol_owner_expectations() -> Array[UdpSymbolOwnerExpectation] {
  [
    { symbol: "lockwire_native_udp_open", file: "stub_udp_windows_adapter.c" },
    {
      symbol: "lockwire_native_udp_bound_port",
      file: "stub_udp_windows_adapter.c",
    },
    { symbol: "lockwire_native_udp_sendto", file: "stub_udp_windows_send.c" },
    { symbol: "lockwire_native_udp_receive", file: "stub_udp_windows_recv.c" },
    { symbol: "lockwire_native_udp_close", file: "stub_udp_windows_adapter.c" },
  ]
}

///|
fn udp_posix_symbol_owner_expectations() -> Array[UdpSymbolOwnerExpectation] {
  [
    { symbol: "lockwire_native_udp_open", file: "stub_udp_posix_adapter.c" },
    {
      symbol: "lockwire_native_udp_bound_port",
      file: "stub_udp_posix_adapter.c",
    },
    { symbol: "lockwire_native_udp_sendto", file: "stub_udp_posix_send.c" },
    { symbol: "lockwire_native_udp_receive", file: "stub_udp_posix_recv.c" },
    { symbol: "lockwire_native_udp_close", file: "stub_udp_posix_adapter.c" },
  ]
}

///|
fn raw_socket_symbol_owner_expectations() -> Array[
  RawSocketSymbolOwnerExpectation,
] {
  [
    {
      symbol: "lockwire_native_raw_socket_adapter_implemented",
      file: "stub_raw_socket_linux_adapter.c",
    },
    {
      symbol: "lockwire_native_raw_socket_list_interfaces_text",
      file: "stub_raw_socket_linux_list.c",
    },
    {
      symbol: "lockwire_native_raw_socket_open",
      file: "stub_raw_socket_linux_adapter.c",
    },
    {
      symbol: "lockwire_native_raw_socket_send_packet",
      file: "stub_raw_socket_linux_send.c",
    },
    {
      symbol: "lockwire_native_raw_socket_capture_one",
      file: "stub_raw_socket_linux_capture.c",
    },
    {
      symbol: "lockwire_native_raw_socket_close",
      file: "stub_raw_socket_linux_adapter.c",
    },
  ]
}

///|
fn contains_catalog_file(file : String) -> Bool {
  for got in native_stub_catalog_c_files() {
    if got == file {
      return true
    }
  }
  false
}

///|
fn contains_native_ffi_file(file : String) -> Bool {
  for got in native_stub_catalog_native_ffi_files() {
    if got == file {
      return true
    }
  }
  false
}

///|
fn contains_fallback_ffi_file(file : String) -> Bool {
  for got in native_stub_catalog_fallback_ffi_files() {
    if got == file {
      return true
    }
  }
  false
}

///|
fn contains_ledger_file(file : String) -> Bool {
  for got in native_stub_capability_ledger_c_files() {
    if got == file {
      return true
    }
  }
  false
}

///|
fn contains_module_id(id : String) -> Bool {
  for entry in native_stub_module_catalog() {
    if entry.id == id {
      return true
    }
  }
  false
}

///|
fn contains_capability_family(family : String) -> Bool {
  for entry in native_stub_capability_ledger() {
    if entry.capability_family == family {
      return true
    }
  }
  false
}

///|
fn contains_file(files : Array[String], file : String) -> Bool {
  for got in files {
    if got == file {
      return true
    }
  }
  false
}

///|
fn contains_symbol(symbols : Array[String], symbol : String) -> Bool {
  for candidate in symbols {
    if candidate == symbol {
      return true
    }
  }
  false
}

///|
fn same_symbol_set(left : Array[String], right : Array[String]) -> Bool {
  if left.length() != right.length() {
    return false
  }
  for item in left {
    if !contains_symbol(right, item) {
      return false
    }
  }
  for item in right {
    if !contains_symbol(left, item) {
      return false
    }
  }
  true
}

///|
fn find_module(id : String) -> NativeStubModuleDescriptor raise {
  for entry in native_stub_module_catalog() {
    if entry.id == id {
      return entry
    }
  }
  fail("missing native stub module")
}

///|
fn find_ledger_entry(id : String) -> NativeStubCapabilityLedgerEntry raise {
  for entry in native_stub_capability_ledger() {
    if entry.c_file == id {
      return entry
    }
  }
  fail("missing native stub capability ledger entry")
}

///|
test "native live capability catalog covers protocol-neutral live contracts" {
  let report = native_live_capability_report()
  assert_true(report.passes())
  assert_eq(report.capability_count, 11)
  assert_eq(report.clock_capability_count, 2)
  assert_eq(report.rt_affinity_capability_count, 1)
  assert_eq(report.npcap_live_ext_capability_count, 5)
  assert_eq(report.raw_socket_live_ext_capability_count, 3)
  assert_eq(report.local_mac_capability_count, 2)
  assert_eq(report.last_capture_capability_count, 2)
  assert_eq(report.rx_metadata_capability_count, 2)
  assert_eq(report.nonblock_capability_count, 2)
  assert_true(report.all_fallbacks_return_not_implemented)
  assert_true(report.all_implemented_probes_present)
  assert_true(!report.live_evidence_present)
}

///|
test "native live capability catalog exposes protocol neutral requirements" {
  let catalog = native_live_capability_catalog()
  let has_requirement = fn(id : String) -> Bool {
    catalog.any(fn(entry) {
      entry.requirement_id == id && entry.fallback_returns_not_implemented
    })
  }
  assert_true(has_requirement("native.requirement.npcap.local-mac"))
  assert_true(has_requirement("native.requirement.raw-socket.local-mac"))
  assert_true(has_requirement("native.requirement.clock.monotonic-millis"))
}

///|
test "native live capability wrappers expose monotonic millis and sleep surface" {
  let millis = monotonic_millis()
  ignore(millis)
  let sleep_rc = sleep_until_micros(0L)
  ignore(sleep_rc)
  let rt_supported = win_rt_supported()
  ignore(rt_supported)
  let rt_rc = win_rt_set_affinity((0).reinterpret_as_uint(), 0)
  ignore(rt_rc)
  let npcap_mac = native_npcap_local_mac("")
  assert_true(npcap_mac.length() == 0)
  let npcap_ts = native_npcap_last_capture_micros()
  assert_true(npcap_ts == 0L)
  let raw_mac = native_raw_socket_local_mac("")
  assert_true(raw_mac.length() == 0)
  let raw_ts = native_raw_socket_last_capture_micros()
  assert_true(raw_ts == 0L)
}
