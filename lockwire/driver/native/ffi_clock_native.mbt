///|
extern "c" fn highres_micros_ffi() -> Int64 = "lockwire_native_highres_micros"

///|
fn ffi_highres_micros() -> Int64 {
  highres_micros_ffi()
}
