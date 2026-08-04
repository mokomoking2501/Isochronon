///|
extern "c" fn npcap_probe_implemented_ffi() -> Int = "lockwire_native_npcap_probe_implemented"

///|
extern "c" fn npcap_runtime_available_ffi() -> Int = "lockwire_native_npcap_runtime_available"

///|
#borrow(wpcap_path, wpcap_sha256, packet_path, packet_sha256)
extern "c" fn npcap_configure_resolved_loader_ffi(
  wpcap_path : Bytes,
  wpcap_sha256 : Bytes,
  packet_path : Bytes,
  packet_sha256 : Bytes,
) -> Int = "lockwire_native_npcap_configure_resolved_loader"

///|
extern "c" fn npcap_list_interfaces_text_ffi() -> Bytes = "lockwire_native_npcap_list_interfaces_text"

///|
extern "c" fn npcap_live_adapter_implemented_ffi() -> Int = "lockwire_native_npcap_live_adapter_implemented"

///|
#borrow(name, wpcap_path, wpcap_sha256, packet_path, packet_sha256, interface_guid, interface_luid, current_mac, permanent_mac)
extern "c" fn npcap_open_live_ffi(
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
) -> Int = "lockwire_native_npcap_open_live"

///|
#borrow(frame)
extern "c" fn npcap_send_packet_ffi(fd : Int, frame : Bytes) -> Int = "lockwire_native_npcap_send_packet"

///|
#borrow(expression)
extern "c" fn npcap_set_filter_ffi(
  fd : Int,
  expression : Bytes,
  optimize : Int,
  netmask : Int,
) -> Int = "lockwire_native_npcap_set_filter"

///|
extern "c" fn npcap_capture_one_ffi(fd : Int, deadline_micros : Int64) -> Bytes = "lockwire_native_npcap_capture_one"

///|
extern "c" fn npcap_close_live_ffi(fd : Int) -> Int = "lockwire_native_npcap_close_live"

///|
fn ffi_npcap_probe_implemented() -> Int {
  npcap_probe_implemented_ffi()
}

///|
fn ffi_npcap_runtime_available() -> Int {
  npcap_runtime_available_ffi()
}

///|
fn ffi_npcap_configure_resolved_loader(
  wpcap_path : Bytes,
  wpcap_sha256 : Bytes,
  packet_path : Bytes,
  packet_sha256 : Bytes,
) -> Int {
  npcap_configure_resolved_loader_ffi(
    wpcap_path, wpcap_sha256, packet_path, packet_sha256,
  )
}

///|
fn ffi_npcap_list_interfaces_text() -> Bytes {
  npcap_list_interfaces_text_ffi()
}

///|
fn ffi_npcap_live_adapter_implemented() -> Int {
  npcap_live_adapter_implemented_ffi()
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
  npcap_open_live_ffi(
    name, snaplen, promiscuous, timeout_ms, buffer_octets, immediate_mode, timestamp_type,
    wpcap_path, wpcap_sha256, packet_path, packet_sha256, interface_guid, interface_luid,
    interface_index, current_mac, permanent_mac, physical_medium, media_connect_state,
    transmit_speed_bps, receive_speed_bps,
  )
}

///|
fn ffi_npcap_send_packet(fd : Int, frame : Bytes) -> Int {
  npcap_send_packet_ffi(fd, frame)
}

///|
fn ffi_npcap_set_filter(
  fd : Int,
  expression : Bytes,
  optimize : Int,
  netmask : Int,
) -> Int {
  npcap_set_filter_ffi(fd, expression, optimize, netmask)
}

///|
fn ffi_npcap_capture_one(fd : Int, deadline_micros : Int64) -> Bytes {
  npcap_capture_one_ffi(fd, deadline_micros)
}

///|
fn ffi_npcap_close_live(fd : Int) -> Int {
  npcap_close_live_ffi(fd)
}

///|
#borrow(name)
extern "c" fn npcap_local_mac_ffi(name : Bytes) -> Bytes = "lockwire_native_npcap_local_mac"

///|
extern "c" fn npcap_last_capture_micros_ffi(fd : Int) -> Int64 = "lockwire_native_npcap_last_capture_micros"

///|
extern "c" fn npcap_last_original_length_ffi(fd : Int) -> Int = "lockwire_native_npcap_last_original_length"

///|
extern "c" fn npcap_last_direction_ffi(fd : Int) -> Int = "lockwire_native_npcap_last_direction"

///|
extern "c" fn npcap_set_nonblock_ffi(fd : Int, enable : Int) -> Int = "lockwire_native_npcap_set_nonblock"

///|
#borrow(name, interface_guid, interface_luid, current_mac, permanent_mac)
extern "c" fn npcap_reobserve_binding_ffi(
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
) -> Int = "lockwire_native_npcap_reobserve_binding"

///|
#borrow(name)
extern "c" fn npcap_observe_binding_ffi(name : Bytes) -> Bytes = "lockwire_native_npcap_observe_binding"

///|
fn ffi_npcap_local_mac(name : Bytes) -> Bytes {
  npcap_local_mac_ffi(name)
}

///|
fn ffi_npcap_last_capture_micros(fd : Int) -> Int64 {
  npcap_last_capture_micros_ffi(fd)
}

///|
fn ffi_npcap_last_original_length(fd : Int) -> Int {
  npcap_last_original_length_ffi(fd)
}

///|
fn ffi_npcap_last_direction(fd : Int) -> Int {
  npcap_last_direction_ffi(fd)
}

///|
fn ffi_npcap_set_nonblock(fd : Int, enable : Int) -> Int {
  npcap_set_nonblock_ffi(fd, enable)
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
  npcap_reobserve_binding_ffi(
    name, interface_guid, interface_luid, interface_index, current_mac, permanent_mac,
    physical_medium, media_connect_state, transmit_speed_bps, receive_speed_bps,
  )
}

///|
fn ffi_npcap_observe_binding(name : Bytes) -> Bytes {
  npcap_observe_binding_ffi(name)
}
