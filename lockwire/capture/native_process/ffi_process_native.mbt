///|
priv type NativeProcessHandle

///|
#borrow(path, version, sha256)
extern "c" fn native_process_verify_tool_ffi(
  path : Bytes,
  version : Bytes,
  sha256 : Bytes,
) -> Int = "lockwire_native_process_verify_tool"

///|
#borrow(path, version, sha256, argv_blob, stdin)
extern "c" fn native_process_spawn_ffi(
  path : Bytes,
  version : Bytes,
  sha256 : Bytes,
  argv_blob : Bytes,
  stdin : Bytes,
  stdout_limit : Int,
  stderr_limit : Int,
) -> NativeProcessHandle = "lockwire_native_process_spawn"

///|
#borrow(handle)
extern "c" fn native_process_valid_ffi(handle : NativeProcessHandle) -> Int = "lockwire_native_process_valid"

///|
#borrow(handle)
extern "c" fn native_process_pid_ffi(handle : NativeProcessHandle) -> Int64 = "lockwire_native_process_pid"

///|
#borrow(handle)
extern "c" fn native_process_read_stdout_ffi(
  handle : NativeProcessHandle,
  limit : Int,
) -> Bytes = "lockwire_native_process_read_stdout"

///|
#borrow(handle)
extern "c" fn native_process_read_stderr_ffi(
  handle : NativeProcessHandle,
  limit : Int,
) -> Bytes = "lockwire_native_process_read_stderr"

///|
#borrow(handle)
extern "c" fn native_process_poll_ffi(handle : NativeProcessHandle) -> Int = "lockwire_native_process_poll"

///|
#borrow(handle)
extern "c" fn native_process_exit_code_ffi(handle : NativeProcessHandle) -> Int = "lockwire_native_process_exit_code"

///|
#borrow(handle)
extern "c" fn native_process_stdout_complete_ffi(
  handle : NativeProcessHandle,
) -> Int = "lockwire_native_process_stdout_complete"

///|
#borrow(handle)
extern "c" fn native_process_stderr_complete_ffi(
  handle : NativeProcessHandle,
) -> Int = "lockwire_native_process_stderr_complete"

///|
#borrow(handle)
extern "c" fn native_process_terminate_ffi(handle : NativeProcessHandle) -> Int = "lockwire_native_process_terminate"

///|
#borrow(handle)
extern "c" fn native_process_error_code_ffi(
  handle : NativeProcessHandle,
) -> Int = "lockwire_native_process_error_code"

///|
#borrow(handle)
extern "c" fn native_process_error_message_ffi(
  handle : NativeProcessHandle,
) -> Bytes = "lockwire_native_process_error_message"

///|
extern "c" fn native_process_now_ns_ffi() -> Int64 = "lockwire_native_process_now_ns"

///|
extern "c" fn native_process_pause_one_millisecond_ffi() -> Int = "lockwire_native_process_pause_one_millisecond"

///|
extern "c" fn native_process_read_standard_input_ffi(limit : Int) -> Bytes = "lockwire_native_process_read_standard_input"
