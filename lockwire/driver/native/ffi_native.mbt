///|
extern "c" fn stub_version_ffi() -> Int = "lockwire_native_stub_version"

///|
extern "c" fn last_error_code_ffi() -> Int = "lockwire_native_last_error_code"

///|
extern "c" fn last_error_message_ffi() -> Bytes = "lockwire_native_last_error_message"

///|
extern "c" fn highres_micros_ffi() -> Int64 = "lockwire_native_highres_micros"

///|
#borrow(path)
extern "c" fn pcap_open_ffi(path : Bytes, snaplen : Int, linktype : Int) -> Int = "lockwire_native_pcap_open"

///|
#borrow(frame)
extern "c" fn pcap_write_packet_ffi(fd : Int, frame : Bytes) -> Int = "lockwire_native_pcap_write_packet"

///|
#borrow(frame)
extern "c" fn pcap_write_packet_at_ffi(
  fd : Int,
  frame : Bytes,
  sec : Int,
  usec : Int,
) -> Int = "lockwire_native_pcap_write_packet_at"

///|
extern "c" fn pcap_close_ffi(fd : Int) -> Int = "lockwire_native_pcap_close"

///|
extern "c" fn npcap_probe_implemented_ffi() -> Int = "lockwire_native_npcap_probe_implemented"

///|
extern "c" fn npcap_runtime_available_ffi() -> Int = "lockwire_native_npcap_runtime_available"

///|
extern "c" fn npcap_list_interfaces_text_ffi() -> Bytes = "lockwire_native_npcap_list_interfaces_text"

///|
#borrow(bind_ip)
extern "c" fn udp_open_ffi(bind_ip : Bytes, bind_port : Int) -> Int = "lockwire_native_udp_open"

///|
extern "c" fn udp_bound_port_ffi(fd : Int) -> Int = "lockwire_native_udp_bound_port"

///|
#borrow(ip, data)
extern "c" fn udp_send_to_ffi(
  fd : Int,
  ip : Bytes,
  port : Int,
  data : Bytes,
) -> Int = "lockwire_native_udp_sendto"

///|
extern "c" fn udp_receive_ffi(fd : Int, timeout_ms : Int) -> Bytes = "lockwire_native_udp_receive"

///|
extern "c" fn udp_close_ffi(fd : Int) -> Int = "lockwire_native_udp_close"

///|
extern "c" fn frame_pool_create_ffi(capacity : Int, frame_size : Int) -> Int = "lockwire_native_frame_pool_create"

///|
extern "c" fn frame_pool_destroy_ffi(pool_id : Int) -> Int = "lockwire_native_frame_pool_destroy"

///|
extern "c" fn frame_pool_acquire_ffi(pool_id : Int) -> Int = "lockwire_native_frame_pool_acquire"

///|
extern "c" fn frame_pool_acquire_rx_ffi(pool_id : Int) -> Int = "lockwire_native_frame_pool_acquire_rx"

///|
extern "c" fn frame_pool_release_ffi(pool_id : Int, slot : Int) -> Int = "lockwire_native_frame_pool_release"

///|
extern "c" fn frame_pool_mark_filled_ffi(
  pool_id : Int,
  slot : Int,
  length : Int,
) -> Int = "lockwire_native_frame_pool_mark_filled"

///|
extern "c" fn frame_pool_mark_sending_ffi(pool_id : Int, slot : Int) -> Int = "lockwire_native_frame_pool_mark_sending"

///|
extern "c" fn frame_pool_mark_sent_ffi(pool_id : Int, slot : Int) -> Int = "lockwire_native_frame_pool_mark_sent"

///|
extern "c" fn frame_pool_mark_received_ffi(
  pool_id : Int,
  slot : Int,
  length : Int,
) -> Int = "lockwire_native_frame_pool_mark_received"

///|
extern "c" fn frame_pool_free_count_ffi(pool_id : Int) -> Int = "lockwire_native_frame_pool_free_count"

///|
extern "c" fn frame_pool_slot_state_ffi(pool_id : Int, slot : Int) -> Int = "lockwire_native_frame_pool_slot_state"

///|
extern "c" fn frame_pool_slot_length_ffi(pool_id : Int, slot : Int) -> Int = "lockwire_native_frame_pool_slot_length"

///|
#borrow(src)
extern "c" fn frame_pool_write_ffi(
  pool_id : Int,
  slot : Int,
  offset : Int,
  src : FixedArray[Byte],
  count : Int,
) -> Int = "lockwire_native_frame_pool_write"

///|
#borrow(dst)
extern "c" fn frame_pool_read_into_ffi(
  pool_id : Int,
  slot : Int,
  offset : Int,
  dst : FixedArray[Byte],
  count : Int,
) -> Int = "lockwire_native_frame_pool_read_into"

///|
extern "c" fn frame_pool_copy_ffi(
  pool_id : Int,
  src_slot : Int,
  dst_slot : Int,
  count : Int,
) -> Int = "lockwire_native_frame_pool_copy"

///|
fn ffi_stub_version() -> Int {
  stub_version_ffi()
}

///|
fn ffi_last_error_code() -> Int {
  last_error_code_ffi()
}

///|
fn ffi_last_error_message() -> Bytes {
  last_error_message_ffi()
}

///|
fn ffi_highres_micros() -> Int64 {
  highres_micros_ffi()
}

///|
fn ffi_pcap_open(path : Bytes, snaplen : Int, linktype : Int) -> Int {
  pcap_open_ffi(path, snaplen, linktype)
}

///|
fn ffi_pcap_write_packet(fd : Int, frame : Bytes) -> Int {
  pcap_write_packet_ffi(fd, frame)
}

///|
fn ffi_pcap_write_packet_at(
  fd : Int,
  frame : Bytes,
  sec : Int,
  usec : Int,
) -> Int {
  pcap_write_packet_at_ffi(fd, frame, sec, usec)
}

///|
fn ffi_pcap_close(fd : Int) -> Int {
  pcap_close_ffi(fd)
}

///|
fn ffi_npcap_probe_implemented() -> Int {
  npcap_probe_implemented_ffi()
}

///|
fn ffi_npcap_runtime_available() -> Int {
  npcap_runtime_available_ffi()
}

///|
fn ffi_npcap_list_interfaces_text() -> Bytes {
  npcap_list_interfaces_text_ffi()
}

///|
fn ffi_udp_open(bind_ip : Bytes, bind_port : Int) -> Int {
  udp_open_ffi(bind_ip, bind_port)
}

///|
fn ffi_udp_bound_port(fd : Int) -> Int {
  udp_bound_port_ffi(fd)
}

///|
fn ffi_udp_send_to(fd : Int, ip : Bytes, port : Int, data : Bytes) -> Int {
  udp_send_to_ffi(fd, ip, port, data)
}

///|
fn ffi_udp_receive(fd : Int, timeout_ms : Int) -> Bytes {
  udp_receive_ffi(fd, timeout_ms)
}

///|
fn ffi_udp_close(fd : Int) -> Int {
  udp_close_ffi(fd)
}

///|
fn ffi_frame_pool_create(capacity : Int, frame_size : Int) -> Int {
  frame_pool_create_ffi(capacity, frame_size)
}

///|
fn ffi_frame_pool_destroy(pool_id : Int) -> Int {
  frame_pool_destroy_ffi(pool_id)
}

///|
fn ffi_frame_pool_acquire(pool_id : Int) -> Int {
  frame_pool_acquire_ffi(pool_id)
}

///|
fn ffi_frame_pool_acquire_rx(pool_id : Int) -> Int {
  frame_pool_acquire_rx_ffi(pool_id)
}

///|
fn ffi_frame_pool_release(pool_id : Int, slot : Int) -> Int {
  frame_pool_release_ffi(pool_id, slot)
}

///|
fn ffi_frame_pool_mark_filled(pool_id : Int, slot : Int, length : Int) -> Int {
  frame_pool_mark_filled_ffi(pool_id, slot, length)
}

///|
fn ffi_frame_pool_mark_sending(pool_id : Int, slot : Int) -> Int {
  frame_pool_mark_sending_ffi(pool_id, slot)
}

///|
fn ffi_frame_pool_mark_sent(pool_id : Int, slot : Int) -> Int {
  frame_pool_mark_sent_ffi(pool_id, slot)
}

///|
fn ffi_frame_pool_mark_received(pool_id : Int, slot : Int, length : Int) -> Int {
  frame_pool_mark_received_ffi(pool_id, slot, length)
}

///|
fn ffi_frame_pool_free_count(pool_id : Int) -> Int {
  frame_pool_free_count_ffi(pool_id)
}

///|
fn ffi_frame_pool_slot_state(pool_id : Int, slot : Int) -> Int {
  frame_pool_slot_state_ffi(pool_id, slot)
}

///|
fn ffi_frame_pool_slot_length(pool_id : Int, slot : Int) -> Int {
  frame_pool_slot_length_ffi(pool_id, slot)
}

///|
fn ffi_frame_pool_write(
  pool_id : Int,
  slot : Int,
  offset : Int,
  src : FixedArray[Byte],
  count : Int,
) -> Int {
  frame_pool_write_ffi(pool_id, slot, offset, src, count)
}

///|
fn ffi_frame_pool_read_into(
  pool_id : Int,
  slot : Int,
  offset : Int,
  dst : FixedArray[Byte],
  count : Int,
) -> Int {
  frame_pool_read_into_ffi(pool_id, slot, offset, dst, count)
}

///|
fn ffi_frame_pool_copy(
  pool_id : Int,
  src_slot : Int,
  dst_slot : Int,
  count : Int,
) -> Int {
  frame_pool_copy_ffi(pool_id, src_slot, dst_slot, count)
}
