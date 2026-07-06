///|
extern "c" fn win_rt_set_affinity_ffi(mask : UInt, priority : Int) -> Int = "lockwire_native_win_rt_set_affinity"

///|
extern "c" fn win_rt_supported_ffi() -> Int = "lockwire_native_win_rt_supported"

///|
fn ffi_win_rt_set_affinity(mask : UInt, priority : Int) -> Int {
  win_rt_set_affinity_ffi(mask, priority)
}

///|
fn ffi_win_rt_supported() -> Int {
  win_rt_supported_ffi()
}
