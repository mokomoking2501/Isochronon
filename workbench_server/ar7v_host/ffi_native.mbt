///|
priv type NativeNamedMutexHandle

///|
#borrow(name)
extern "c" fn named_mutex_acquire_ffi(name : Bytes) -> NativeNamedMutexHandle = "lockwire_native_named_mutex_acquire"

///|
#borrow(handle)
extern "c" fn named_mutex_status_ffi(handle : NativeNamedMutexHandle) -> Int = "lockwire_native_named_mutex_status"

///|
#borrow(handle)
extern "c" fn named_mutex_release_ffi(handle : NativeNamedMutexHandle) -> Int = "lockwire_native_named_mutex_release"

///|
extern "c" fn native_secure_random_32_ffi() -> Bytes = "lockwire_native_secure_random_32"

///|
extern "c" fn native_utc_now_ns_ffi() -> Int64 = "lockwire_native_utc_now_ns"

///|
fn ffi_named_mutex_acquire(name : Bytes) -> NativeNamedMutexHandle {
  named_mutex_acquire_ffi(name)
}

///|
fn ffi_named_mutex_status(handle : NativeNamedMutexHandle) -> Int {
  named_mutex_status_ffi(handle)
}

///|
fn ffi_named_mutex_release(handle : NativeNamedMutexHandle) -> Int {
  named_mutex_release_ffi(handle)
}

///|
fn ffi_native_secure_random_32() -> Bytes {
  native_secure_random_32_ffi()
}

///|
fn ffi_native_utc_now_ns() -> Int64 {
  native_utc_now_ns_ffi()
}
