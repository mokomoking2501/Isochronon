///|
fn ffi_npcap_probe_implemented() -> Int {
  0
}

///|
fn ffi_npcap_runtime_available() -> Int {
  0
}

///|
fn ffi_npcap_configure_resolved_loader(
  wpcap_path : Bytes,
  wpcap_sha256 : Bytes,
  packet_path : Bytes,
  packet_sha256 : Bytes,
) -> Int {
  ignore(wpcap_path)
  ignore(wpcap_sha256)
  ignore(packet_path)
  ignore(packet_sha256)
  0
}

///|
fn ffi_npcap_list_interfaces_text() -> Bytes {
  b""
}

///|
fn ffi_npcap_live_adapter_implemented() -> Int {
  0
}

///|
fn ffi_npcap_open_live(
  name : Bytes,
  snaplen : Int,
  promiscuous : Int,
  timeout_ms : Int,
  buffer_octets : Int,
  immediate_mode : Int,
  timestamp_type : Int,
  wpcap_path : Bytes,
  wpcap_sha256 : Bytes,
  packet_path : Bytes,
  packet_sha256 : Bytes,
  interface_guid : Bytes,
  interface_luid : Bytes,
  interface_index : Int,
  current_mac : Bytes,
  permanent_mac : Bytes,
  physical_medium : Int,
  media_connect_state : Int,
  transmit_speed_bps : Int64,
  receive_speed_bps : Int64,
) -> Int {
  ignore(name)
  ignore(snaplen)
  ignore(promiscuous)
  ignore(timeout_ms)
  ignore(buffer_octets)
  ignore(immediate_mode)
  ignore(timestamp_type)
  ignore(wpcap_path)
  ignore(wpcap_sha256)
  ignore(packet_path)
  ignore(packet_sha256)
  ignore(interface_guid)
  ignore(interface_luid)
  ignore(interface_index)
  ignore(current_mac)
  ignore(permanent_mac)
  ignore(physical_medium)
  ignore(media_connect_state)
  ignore(transmit_speed_bps)
  ignore(receive_speed_bps)
  -1
}

///|
fn ffi_npcap_send_packet(fd : Int, frame : Bytes) -> Int {
  ignore(fd)
  ignore(frame)
  -1
}

///|
fn ffi_npcap_set_filter(
  fd : Int,
  expression : Bytes,
  optimize : Int,
  netmask : Int,
) -> Int {
  ignore(fd)
  ignore(expression)
  ignore(optimize)
  ignore(netmask)
  -1
}

///|
fn ffi_npcap_capture_one(fd : Int, deadline_micros : Int64) -> Bytes {
  ignore(fd)
  ignore(deadline_micros)
  b""
}

///|
fn ffi_npcap_close_live(fd : Int) -> Int {
  ignore(fd)
  -1
}

///|
fn ffi_npcap_local_mac(name : Bytes) -> Bytes {
  ignore(name)
  b""
}

///|
fn ffi_npcap_last_capture_micros(fd : Int) -> Int64 {
  ignore(fd)
  0L
}

///|
fn ffi_npcap_last_original_length(fd : Int) -> Int {
  ignore(fd)
  0
}

///|
fn ffi_npcap_last_direction(fd : Int) -> Int {
  ignore(fd)
  0
}

///|
fn ffi_npcap_set_nonblock(fd : Int, enable : Int) -> Int {
  ignore(fd)
  ignore(enable)
  -1
}

///|
fn ffi_npcap_reobserve_binding(
  name : Bytes,
  interface_guid : Bytes,
  interface_luid : Bytes,
  interface_index : Int,
  current_mac : Bytes,
  permanent_mac : Bytes,
  physical_medium : Int,
  media_connect_state : Int,
  transmit_speed_bps : Int64,
  receive_speed_bps : Int64,
) -> Int {
  let _ = (
    name, interface_guid, interface_luid, interface_index, current_mac, permanent_mac,
    physical_medium, media_connect_state, transmit_speed_bps, receive_speed_bps,
  )
  -3
}

///|
fn ffi_npcap_observe_binding(name : Bytes) -> Bytes {
  ignore(name)
  b""
}
