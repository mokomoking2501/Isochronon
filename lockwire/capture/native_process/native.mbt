///|
struct NativeProcessSlot {
  id : Int64
  handle : NativeProcessHandle
}

///|
/// Native no-shell HostProcessPort. Process handles are GC external objects;
/// their finalizer terminates an unfinished job and closes every Windows
/// handle. One port value owns one bounded process roster.
pub struct NativeHostProcessPort {
  priv slots : Array[NativeProcessSlot]
  priv mut next_id : Int64
}

///|
pub fn NativeHostProcessPort::new() -> NativeHostProcessPort {
  { slots: [], next_id: 1L }
}

///|
/// Re-read a fixed host executable's SHA-256 and Windows file version without
/// spawning it. This is a read-only preflight check; success is not execution
/// evidence and does not create a process handle.
pub fn native_host_tool_identity_matches(
  tool : @pcapng.HostToolIdentity,
) -> Bool {
  native_process_verify_tool_ffi(
    @utf8.encode(tool.absolute_path()),
    @utf8.encode(tool.version()),
    @utf8.encode(tool.sha256()),
  ) ==
  1
}

///|
pub impl @pcapng.HostProcessPort for NativeHostProcessPort with fn spawn(
  self,
  request,
) {
  native_process_validate_deadline(request.deadline())
  self.prune_completed()
  if self.slots.length() >= 16 {
    raise @pcapng.InvalidProcessPlan("native process roster is full")
  }
  let handle = native_process_spawn_ffi(
    @utf8.encode(request.tool().absolute_path()),
    @utf8.encode(request.tool().version()),
    @utf8.encode(request.tool().sha256()),
    native_process_encode_argv(request.argv()),
    request.stdin(),
    request.stdout_limit(),
    request.stderr_limit(),
  )
  if native_process_valid_ffi(handle) == 0 {
    raise native_process_error(handle, "spawn")
  }
  let pid = native_process_pid_ffi(handle)
  if pid <= 0L {
    ignore(native_process_terminate_ffi(handle))
    raise native_process_error(handle, "spawn pid")
  }
  let id = self.next_id
  self.next_id = self.next_id + 1L
  self.slots.push({ id, handle })
  @pcapng.HostProcessId::new(id)
}

///|
fn NativeHostProcessPort::prune_completed(self : NativeHostProcessPort) -> Unit {
  let retained : Array[NativeProcessSlot] = []
  for slot in self.slots {
    let status = native_process_poll_ffi(slot.handle)
    if status != 1 ||
      native_process_stdout_complete_ffi(slot.handle) == 0 ||
      native_process_stderr_complete_ffi(slot.handle) == 0 {
      retained.push(slot)
    }
  }
  self.slots.clear()
  self.slots.push_iter(retained.iter())
}

///|
pub impl @pcapng.HostProcessPort for NativeHostProcessPort with fn read_stdout(
  self,
  id,
  limit,
) {
  if limit <= 0 {
    raise @pcapng.InvalidProcessPlan("stdout read limit must be positive")
  }
  let handle = self.find(id)
  let bytes = native_process_read_stdout_ffi(handle, limit)
  if native_process_error_code_ffi(handle) != 0 {
    raise native_process_error(handle, "read stdout")
  }
  Bytes::from_array(bytes.to_array())
}

///|
pub impl @pcapng.HostProcessPort for NativeHostProcessPort with fn read_stderr(
  self,
  id,
  limit,
) {
  if limit <= 0 {
    raise @pcapng.InvalidProcessPlan("stderr read limit must be positive")
  }
  let handle = self.find(id)
  let bytes = native_process_read_stderr_ffi(handle, limit)
  if native_process_error_code_ffi(handle) != 0 {
    raise native_process_error(handle, "read stderr")
  }
  Bytes::from_array(bytes.to_array())
}

///|
pub impl @pcapng.HostProcessPort for NativeHostProcessPort with fn wait(
  self,
  id,
  deadline,
) {
  native_process_validate_deadline_domain(deadline)
  let handle = self.find(id)
  let status = native_process_poll_ffi(handle)
  if status < 0 {
    raise native_process_error(handle, "wait")
  }
  if status == 0 {
    if native_process_now_ns() >= deadline.ns {
      ignore(native_process_terminate_ffi(handle))
      return Some(
        @pcapng.HostProcessExit::new(
          exit_code=-1,
          timed_out=true,
          stdout_complete=native_process_stdout_complete_ffi(handle) != 0,
          stderr_complete=native_process_stderr_complete_ffi(handle) != 0,
        ),
      )
    }
    return None
  }
  Some(
    @pcapng.HostProcessExit::new(
      exit_code=native_process_exit_code_ffi(handle),
      timed_out=false,
      stdout_complete=native_process_stdout_complete_ffi(handle) != 0,
      stderr_complete=native_process_stderr_complete_ffi(handle) != 0,
    ),
  )
}

///|
pub impl @pcapng.HostProcessPort for NativeHostProcessPort with fn terminate(
  self,
  id,
) {
  let handle = self.find(id)
  if native_process_terminate_ffi(handle) < 0 {
    raise native_process_error(handle, "terminate")
  }
}

///|
fn NativeHostProcessPort::find(
  self : NativeHostProcessPort,
  id : @pcapng.HostProcessId,
) -> NativeProcessHandle raise @pcapng.PcapngError {
  for slot in self.slots {
    if slot.id == id.value() {
      return slot.handle
    }
  }
  raise @pcapng.InvalidProcessPlan("native process id is unknown")
}

///|
fn native_process_error(
  handle : NativeProcessHandle,
  operation : String,
) -> @pcapng.PcapngError {
  let message = @utf8.decode_lossy(native_process_error_message_ffi(handle))
  @pcapng.InvalidProcessPlan(
    operation +
    " failed (" +
    native_process_error_code_ffi(handle).to_string() +
    "): " +
    message,
  )
}

///|
fn native_process_validate_deadline(
  deadline : @clock.DomainInstant,
) -> Unit raise @pcapng.PcapngError {
  native_process_validate_deadline_domain(deadline)
  if deadline.ns <= native_process_now_ns() {
    raise @pcapng.InvalidProcessPlan("native process deadline already expired")
  }
}

///|
fn native_process_validate_deadline_domain(
  deadline : @clock.DomainInstant,
) -> Unit raise @pcapng.PcapngError {
  if deadline.domain.name() != "native-monotonic" || deadline.ns < 0L {
    raise @pcapng.InvalidProcessPlan(
      "native process requires native-monotonic deadline",
    )
  }
}

///|
fn native_process_now_ns() -> Int64 {
  native_process_now_ns_ffi()
}

///|
pub fn host_process_now_ns() -> Int64 {
  native_process_now_ns()
}

///|
pub fn host_process_pause_one_millisecond() -> Unit {
  ignore(native_process_pause_one_millisecond_ffi())
}

///|
/// Bounded child-side standard input read for fixed HostProcessPort tools.
pub fn host_process_read_standard_input(
  limit : Int,
) -> Bytes raise @pcapng.PcapngError {
  if limit <= 0 || limit > 4096 {
    raise @pcapng.InvalidProcessPlan("standard input bound is invalid")
  }
  native_process_read_standard_input_ffi(limit)
}

///|
fn native_process_encode_argv(argv : Array[String]) -> Bytes {
  let output : Array[Byte] = []
  native_process_append_u32(output, argv.length())
  for argument in argv {
    let encoded = @utf8.encode(argument)
    native_process_append_u32(output, encoded.length())
    for byte in encoded {
      output.push(byte)
    }
  }
  Bytes::from_array(output)
}

///|
fn native_process_append_u32(output : Array[Byte], value : Int) -> Unit {
  output.push((value >> 24).to_byte())
  output.push((value >> 16).to_byte())
  output.push((value >> 8).to_byte())
  output.push(value.to_byte())
}
