///|
extern "c" fn npcap_probe_implemented_ffi() -> Int = "lockwire_native_npcap_probe_implemented"

///|
extern "c" fn npcap_runtime_available_ffi() -> Int = "lockwire_native_npcap_runtime_available"

///|
extern "c" fn npcap_list_interfaces_text_ffi() -> Bytes = "lockwire_native_npcap_list_interfaces_text"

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
