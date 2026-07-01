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

///|
fn ffi_frame_pool_create(capacity : Int, frame_size : Int) -> Int {
  ignore(capacity)
  ignore(frame_size)
  -1
}

///|
fn ffi_frame_pool_destroy(pool_id : Int) -> Int {
  ignore(pool_id)
  -1
}

///|
fn ffi_frame_pool_acquire(pool_id : Int) -> Int {
  ignore(pool_id)
  -1
}

///|
fn ffi_frame_pool_acquire_rx(pool_id : Int) -> Int {
  ignore(pool_id)
  -1
}

///|
fn ffi_frame_pool_release(pool_id : Int, slot : Int) -> Int {
  ignore(pool_id)
  ignore(slot)
  -1
}

///|
fn ffi_frame_pool_mark_filled(pool_id : Int, slot : Int, length : Int) -> Int {
  ignore(pool_id)
  ignore(slot)
  ignore(length)
  -1
}

///|
fn ffi_frame_pool_mark_sending(pool_id : Int, slot : Int) -> Int {
  ignore(pool_id)
  ignore(slot)
  -1
}

///|
fn ffi_frame_pool_mark_sent(pool_id : Int, slot : Int) -> Int {
  ignore(pool_id)
  ignore(slot)
  -1
}

///|
fn ffi_frame_pool_mark_received(pool_id : Int, slot : Int, length : Int) -> Int {
  ignore(pool_id)
  ignore(slot)
  ignore(length)
  -1
}

///|
fn ffi_frame_pool_free_count(pool_id : Int) -> Int {
  ignore(pool_id)
  -1
}

///|
fn ffi_frame_pool_slot_state(pool_id : Int, slot : Int) -> Int {
  ignore(pool_id)
  ignore(slot)
  -1
}

///|
fn ffi_frame_pool_slot_length(pool_id : Int, slot : Int) -> Int {
  ignore(pool_id)
  ignore(slot)
  -1
}

///|
fn ffi_frame_pool_write(
  pool_id : Int,
  slot : Int,
  offset : Int,
  src : FixedArray[Byte],
  count : Int,
) -> Int {
  ignore(pool_id)
  ignore(slot)
  ignore(offset)
  ignore(src)
  ignore(count)
  -1
}

///|
fn ffi_frame_pool_read_into(
  pool_id : Int,
  slot : Int,
  offset : Int,
  dst : FixedArray[Byte],
  count : Int,
) -> Int {
  ignore(pool_id)
  ignore(slot)
  ignore(offset)
  ignore(dst)
  ignore(count)
  -1
}

///|
fn ffi_frame_pool_copy(
  pool_id : Int,
  src_slot : Int,
  dst_slot : Int,
  count : Int,
) -> Int {
  ignore(pool_id)
  ignore(src_slot)
  ignore(dst_slot)
  ignore(count)
  -1
}
