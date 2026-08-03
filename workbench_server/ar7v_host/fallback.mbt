///|
priv struct NativeNamedMutexHandle {
  marker : Unit
}

///|
fn ffi_named_mutex_acquire(_name : Bytes) -> NativeNamedMutexHandle {
  { marker: () }
}

///|
fn ffi_named_mutex_status(handle : NativeNamedMutexHandle) -> Int {
  let _ = handle.marker
  -3
}

///|
fn ffi_named_mutex_release(handle : NativeNamedMutexHandle) -> Int {
  let _ = handle.marker
  -3
}

///|
fn ffi_native_secure_random_32() -> Bytes {
  b""
}

///|
fn ffi_native_utc_now_ns() -> Int64 {
  -1L
}
