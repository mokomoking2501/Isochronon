///|
extern "c" fn stub_version_ffi() -> Int = "lockwire_native_stub_version"

///|
extern "c" fn last_error_code_ffi() -> Int = "lockwire_native_last_error_code"

///|
extern "c" fn last_error_message_ffi() -> Bytes = "lockwire_native_last_error_message"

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
