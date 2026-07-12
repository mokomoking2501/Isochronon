///|
/// PROFINET RT clock adapter binding profinet_master's rawnet clock surface to
/// the **pluggable** live clock/RT surface in `mokomoking2501/lockwire/live_transport`.
/// The concrete highres/monotonic/sleep/RT-affinity provider (Windows native,
/// STM32/ThreadX, ...) is registered by a backend plugin; on wasm-gc none is
/// registered so the surface returns 0 / unsupported, proving the bridge shape
/// without live scheduling.
pub(all) struct ProfinetLockwireClockAdapter {
  highres_micros : Int64
} derive(Debug)

///|
pub fn ProfinetLockwireClockAdapter::new() -> ProfinetLockwireClockAdapter {
  { highres_micros: @live.live_highres_micros() }
}

///|
pub fn ProfinetLockwireClockAdapter::now_micros(
  _self : ProfinetLockwireClockAdapter,
) -> Int64 {
  @live.live_highres_micros()
}

///|
pub fn ProfinetLockwireClockAdapter::now_millis(
  _self : ProfinetLockwireClockAdapter,
) -> Int64 {
  @live.live_now_millis()
}

///|
pub fn ProfinetLockwireClockAdapter::sleep_until(
  _self : ProfinetLockwireClockAdapter,
  deadline_micros : Int64,
) -> Int {
  @live.live_sleep_until(deadline_micros)
}

///|
pub fn ProfinetLockwireClockAdapter::win_rt_supported(
  _self : ProfinetLockwireClockAdapter,
) -> Bool {
  @live.live_win_rt_supported() != 0
}

///|
pub fn ProfinetLockwireClockAdapter::set_win_rt_affinity(
  _self : ProfinetLockwireClockAdapter,
  mask : UInt,
  priority : Int,
) -> Int {
  @live.live_win_rt_set_affinity(mask, priority)
}
