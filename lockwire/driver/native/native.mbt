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
    udp_socket_adapter_implemented: false,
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
  !self.udp_socket_adapter_implemented &&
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
