///|
/// Lockwire-owned native link-driver stubs.

///|
pub fn package_id() -> String {
  "lockwire/driver/native"
}

///|
pub(all) suberror NativeLinkError {
  SystemError(String, Int, String)
} derive(Eq, Debug)

///|
pub(all) struct NativePcapWriter {
  fd : Int
} derive(Eq, Debug)

///|
pub(all) struct NativeUdpSocket {
  fd : Int
} derive(Eq, Debug)

///|
pub(all) struct NativeUdpLoopbackSmokeReport {
  native_backend_present : Bool
  udp_socket_adapter_implemented : Bool
  loopback_smoke_passed : Bool
  timeout_is_benign : Bool
  live_nic_evidence : Bool
  bind_port : Int
  sent_len : Int
  received_len : Int
  payload_digest : Int
  evidence_label : String
} derive(Eq, Debug)

///|
pub(all) struct NativeLinkStubReport {
  stub_version : Int
  native_backend_present : Bool
  lockwire_owns_c_stubs : Bool
  highres_clock_available : Bool
  pcap_writer_available : Bool
  local_pcap_writer_smoke_safe : Bool
  raw_socket_adapter_implemented : Bool
  udp_socket_adapter_implemented : Bool
  npcap_runtime_adapter_implemented : Bool
  live_nic_smoke_locked : Bool
} derive(Eq, Debug)

///|
pub fn native_stub_version() -> Int {
  ffi_stub_version()
}

///|
pub fn native_last_error_code() -> Int {
  ffi_last_error_code()
}

///|
pub fn native_last_error_message() -> String {
  @utf8.decode_lossy(ffi_last_error_message())
}

///|
pub fn highres_micros() -> Int64 {
  ffi_highres_micros()
}

///|
pub fn NativePcapWriter::open(
  path : StringView,
  snaplen? : Int = 65535,
  linktype? : Int = 1,
) -> NativePcapWriter raise NativeLinkError {
  let fd = ffi_pcap_open(@ascii.encode(path), snaplen, linktype)
  if fd < 0 {
    raise native_link_error("pcap_open")
  }
  { fd, }
}

///|
pub fn NativePcapWriter::write_packet(
  self : NativePcapWriter,
  frame : Bytes,
) -> Int raise NativeLinkError {
  let written = ffi_pcap_write_packet(self.fd, frame)
  if written < 0 {
    raise native_link_error("pcap_write_packet")
  }
  written
}

///|
pub fn NativePcapWriter::write_packet_at(
  self : NativePcapWriter,
  frame : Bytes,
  sec : Int,
  usec : Int,
) -> Int raise NativeLinkError {
  let written = ffi_pcap_write_packet_at(self.fd, frame, sec, usec)
  if written < 0 {
    raise native_link_error("pcap_write_packet_at")
  }
  written
}

///|
pub fn NativePcapWriter::close(
  self : NativePcapWriter,
) -> Unit raise NativeLinkError {
  if ffi_pcap_close(self.fd) < 0 {
    raise native_link_error("pcap_close")
  }
}

///|
pub fn NativeUdpSocket::open(
  bind_ip : Bytes,
  bind_port? : Int = 0,
) -> NativeUdpSocket raise NativeLinkError {
  let fd = ffi_udp_open(bind_ip, bind_port)
  if fd < 0 {
    raise native_link_error("udp_open")
  }
  { fd, }
}

///|
pub fn NativeUdpSocket::open_loopback(
  bind_port? : Int = 0,
) -> NativeUdpSocket raise NativeLinkError {
  NativeUdpSocket::open(native_loopback_ipv4(), bind_port~)
}

///|
pub fn NativeUdpSocket::bound_port(
  self : NativeUdpSocket,
) -> Int raise NativeLinkError {
  let port = ffi_udp_bound_port(self.fd)
  if port < 0 {
    raise native_link_error("udp_bound_port")
  }
  port
}

///|
pub fn NativeUdpSocket::send_to(
  self : NativeUdpSocket,
  dst_ip : Bytes,
  port : Int,
  data : Bytes,
) -> Int raise NativeLinkError {
  let written = ffi_udp_send_to(self.fd, dst_ip, port, data)
  if written < 0 {
    raise native_link_error("udp_send_to")
  }
  written
}

///|
pub fn NativeUdpSocket::send_to_loopback(
  self : NativeUdpSocket,
  port : Int,
  data : Bytes,
) -> Int raise NativeLinkError {
  self.send_to(native_loopback_ipv4(), port, data)
}

///|
pub fn NativeUdpSocket::receive(
  self : NativeUdpSocket,
  timeout_ms : Int,
) -> Bytes raise NativeLinkError {
  let data = ffi_udp_receive(self.fd, timeout_ms)
  if data.is_empty() && native_last_error_code() < 0 {
    raise native_link_error("udp_receive")
  }
  data
}

///|
pub fn NativeUdpSocket::close(
  self : NativeUdpSocket,
) -> Unit raise NativeLinkError {
  if ffi_udp_close(self.fd) < 0 {
    raise native_link_error("udp_close")
  }
}

///|
pub fn native_udp_loopback_smoke(
  timeout_ms? : Int = 1_000,
) -> NativeUdpLoopbackSmokeReport raise NativeLinkError {
  let rx = NativeUdpSocket::open_loopback()
  let port = rx.bound_port()
  let tx = NativeUdpSocket::open_loopback()
  let payload : Bytes = [0xde, 0xad, 0xbe, 0xef, 0x4c, 0x57]
  let sent = tx.send_to_loopback(port, payload)
  let received = rx.receive(timeout_ms)
  let timeout = rx.receive(20)
  tx.close()
  rx.close()
  {
    native_backend_present: native_stub_version() > 0,
    udp_socket_adapter_implemented: true,
    loopback_smoke_passed: sent == payload.length() && received == payload,
    timeout_is_benign: timeout.is_empty(),
    live_nic_evidence: false,
    bind_port: port,
    sent_len: sent,
    received_len: received.length(),
    payload_digest: bytes_digest(payload),
    evidence_label: "native.udp.loopback.local-smoke",
  }
}

///|
pub fn NativeUdpLoopbackSmokeReport::passes(
  self : NativeUdpLoopbackSmokeReport,
) -> Bool {
  self.native_backend_present &&
  self.udp_socket_adapter_implemented &&
  self.loopback_smoke_passed &&
  self.timeout_is_benign &&
  !self.live_nic_evidence &&
  self.bind_port > 0 &&
  self.sent_len == self.received_len &&
  self.payload_digest > 0 &&
  self.evidence_label == "native.udp.loopback.local-smoke"
}

///|
pub fn native_link_stub_report() -> NativeLinkStubReport {
  let present = native_stub_version() > 0
  {
    stub_version: native_stub_version(),
    native_backend_present: present,
    lockwire_owns_c_stubs: true,
    highres_clock_available: present,
    pcap_writer_available: present,
    local_pcap_writer_smoke_safe: true,
    raw_socket_adapter_implemented: false,
    udp_socket_adapter_implemented: present,
    npcap_runtime_adapter_implemented: false,
    live_nic_smoke_locked: true,
  }
}

///|
pub fn NativeLinkStubReport::passes_local_smoke_boundary(
  self : NativeLinkStubReport,
) -> Bool {
  self.lockwire_owns_c_stubs &&
  self.local_pcap_writer_smoke_safe &&
  self.live_nic_smoke_locked &&
  !self.raw_socket_adapter_implemented &&
  !self.npcap_runtime_adapter_implemented
}

///|
fn native_link_error(op : String) -> NativeLinkError {
  NativeLinkError::SystemError(
    op,
    native_last_error_code(),
    native_last_error_message(),
  )
}

///|
fn native_loopback_ipv4() -> Bytes {
  [127, 0, 0, 1]
}

///|
fn bytes_digest(bytes : Bytes) -> Int {
  let mut digest = 17
  for byte in bytes {
    digest = digest * 31 + byte.to_int()
  }
  digest
}
