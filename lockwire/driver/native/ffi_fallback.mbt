///|
fn ffi_stub_version() -> Int {
  0
}

///|
fn ffi_last_error_code() -> Int {
  -1
}

///|
fn ffi_last_error_message() -> Bytes {
  b"native ffi is unavailable on this backend"
}

///|
fn ffi_highres_micros() -> Int64 {
  0L
}

///|
fn ffi_pcap_open(path : Bytes, snaplen : Int, linktype : Int) -> Int {
  ignore(path)
  ignore(snaplen)
  ignore(linktype)
  -1
}

///|
fn ffi_pcap_write_packet(fd : Int, frame : Bytes) -> Int {
  ignore(fd)
  ignore(frame)
  -1
}

///|
fn ffi_pcap_write_packet_at(
  fd : Int,
  frame : Bytes,
  sec : Int,
  usec : Int,
) -> Int {
  ignore(fd)
  ignore(frame)
  ignore(sec)
  ignore(usec)
  -1
}

///|
fn ffi_pcap_close(fd : Int) -> Int {
  ignore(fd)
  -1
}

///|
fn ffi_npcap_probe_implemented() -> Int {
  0
}

///|
fn ffi_npcap_runtime_available() -> Int {
  0
}

///|
fn ffi_npcap_list_interfaces_text() -> Bytes {
  b""
}

///|
fn ffi_udp_open(bind_ip : Bytes, bind_port : Int) -> Int {
  ignore(bind_ip)
  ignore(bind_port)
  -1
}

///|
fn ffi_udp_bound_port(fd : Int) -> Int {
  ignore(fd)
  -1
}

///|
fn ffi_udp_send_to(fd : Int, ip : Bytes, port : Int, data : Bytes) -> Int {
  ignore(fd)
  ignore(ip)
  ignore(port)
  ignore(data)
  -1
}

///|
fn ffi_udp_receive(fd : Int, timeout_ms : Int) -> Bytes {
  ignore(fd)
  ignore(timeout_ms)
  b""
}

///|
fn ffi_udp_close(fd : Int) -> Int {
  ignore(fd)
  -1
}
