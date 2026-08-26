///|
pub struct NativeHostProcessPort {
  priv marker : Unit
}

///|
pub fn NativeHostProcessPort::new() -> NativeHostProcessPort {
  { marker: () }
}

///|
pub fn native_host_tool_identity_matches(
  _tool : @pcapng.HostToolIdentity,
) -> Bool {
  false
}

///|
pub fn host_process_now_ns() -> Int64 {
  -1L
}

///|
pub fn host_process_pause_one_millisecond() -> Unit {
  ()
}

///|
pub fn host_process_read_standard_input(
  limit : Int,
) -> Bytes raise @pcapng.PcapngError {
  raise @pcapng.InvalidProcessPlan(
    "standard input adapter is unavailable on this target (bound=" +
    limit.to_string() +
    ")",
  )
}

///|
pub impl @pcapng.HostProcessPort for NativeHostProcessPort with fn spawn(
  self,
  request,
) {
  let _ = self.marker
  let path_octets = @utf8.encode(request.tool().absolute_path()).length()
  raise @pcapng.InvalidProcessPlan(
    "native host process adapter is unavailable on this target (fixed tool path bytes=" +
    path_octets.to_string() +
    ")",
  )
}

///|
pub impl @pcapng.HostProcessPort for NativeHostProcessPort with fn read_stdout(
  _self,
  _id,
  _limit,
) {
  raise @pcapng.InvalidProcessPlan(
    "native host process adapter is unavailable on this target",
  )
}

///|
pub impl @pcapng.HostProcessPort for NativeHostProcessPort with fn read_stderr(
  _self,
  _id,
  _limit,
) {
  raise @pcapng.InvalidProcessPlan(
    "native host process adapter is unavailable on this target",
  )
}

///|
pub impl @pcapng.HostProcessPort for NativeHostProcessPort with fn wait(
  _self,
  _id,
  deadline,
) {
  let exact_deadline : @clock.DomainInstant = deadline
  let _ = exact_deadline.domain.name()
  raise @pcapng.InvalidProcessPlan(
    "native host process adapter is unavailable on this target",
  )
}

///|
pub impl @pcapng.HostProcessPort for NativeHostProcessPort with fn terminate(
  _self,
  _id,
) {
  raise @pcapng.InvalidProcessPlan(
    "native host process adapter is unavailable on this target",
  )
}
