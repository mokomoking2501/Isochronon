///|
#borrow(root)
extern "c" fn native_storage_open_ffi(root : Bytes) -> Int =
  "isochronon_native_storage_open"

///|
#borrow(root, key, bytes)
extern "c" fn native_storage_write_ffi(
  root : Bytes,
  key : Bytes,
  bytes : Bytes,
) -> Int = "isochronon_native_storage_write"

///|
#borrow(root, key)
extern "c" fn native_storage_flush_ffi(root : Bytes, key : Bytes) -> Int =
  "isochronon_native_storage_flush"

///|
#borrow(root, key)
extern "c" fn native_storage_exists_ffi(root : Bytes, key : Bytes) -> Int =
  "isochronon_native_storage_exists"

///|
#borrow(root, key)
extern "c" fn native_storage_read_ffi(root : Bytes, key : Bytes) -> Bytes =
  "isochronon_native_storage_read"

///|
#borrow(root, prefix)
extern "c" fn native_storage_list_ffi(root : Bytes, prefix : Bytes) -> Bytes =
  "isochronon_native_storage_list"

///|
#borrow(root, key)
extern "c" fn native_storage_remove_ffi(root : Bytes, key : Bytes) -> Int =
  "isochronon_native_storage_remove"

///|
extern "c" fn native_storage_last_error_code_ffi() -> Int =
  "isochronon_native_storage_last_error_code"

///|
fn ffi_native_storage_open(root : Bytes) -> Int {
  native_storage_open_ffi(root)
}

///|
fn ffi_native_storage_write(root : Bytes, key : Bytes, bytes : Bytes) -> Int {
  native_storage_write_ffi(root, key, bytes)
}

///|
fn ffi_native_storage_flush(root : Bytes, key : Bytes) -> Int {
  native_storage_flush_ffi(root, key)
}

///|
fn ffi_native_storage_exists(root : Bytes, key : Bytes) -> Int {
  native_storage_exists_ffi(root, key)
}

///|
fn ffi_native_storage_read(root : Bytes, key : Bytes) -> Bytes {
  native_storage_read_ffi(root, key)
}

///|
fn ffi_native_storage_list(root : Bytes, prefix : Bytes) -> Bytes {
  native_storage_list_ffi(root, prefix)
}

///|
fn ffi_native_storage_remove(root : Bytes, key : Bytes) -> Int {
  native_storage_remove_ffi(root, key)
}

///|
fn ffi_native_storage_last_error_code() -> Int {
  native_storage_last_error_code_ffi()
}
