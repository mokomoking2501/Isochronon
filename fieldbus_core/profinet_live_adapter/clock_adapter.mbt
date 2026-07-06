///|
/// PROFINET RT clock adapter binding profinet_master's rawnet clock surface to
/// the lockwire native highres/monotonic/sleep capabilities (F1). On wasm-gc
/// the underlying FFI returns 0 / unsupported, so this only proves the bridge
/// shape without live scheduling.
pub(all) struct ProfinetLockwireClockAdapter {
  highres_micros : Int64
} derive(Debug)

///|
pub fn ProfinetLockwireClockAdapter::new() -> ProfinetLockwireClockAdapter {
  { highres_micros: @native.highres_micros() }
}

///|
pub fn ProfinetLockwireClockAdapter::now_micros(
  self : ProfinetLockwireClockAdapter,
) -> Int64 {
  @native.highres_micros()
}

///|
pub fn ProfinetLockwireClockAdapter::now_millis(
  self : ProfinetLockwireClockAdapter,
) -> Int64 {
  @native.monotonic_millis()
}

///|
pub fn ProfinetLockwireClockAdapter::sleep_until(
  self : ProfinetLockwireClockAdapter,
  deadline_micros : Int64,
) -> Int {
  @native.sleep_until_micros(deadline_micros)
}

///|
pub fn ProfinetLockwireClockAdapter::win_rt_supported(
  self : ProfinetLockwireClockAdapter,
) -> Bool {
  @native.win_rt_supported() != 0
}

///|
pub fn ProfinetLockwireClockAdapter::set_win_rt_affinity(
  self : ProfinetLockwireClockAdapter,
  mask : UInt,
  priority : Int,
) -> Int {
  @native.win_rt_set_affinity(mask, priority)
}
