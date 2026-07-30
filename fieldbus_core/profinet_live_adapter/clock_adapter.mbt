///|
/// Transitional PROFINET clock adapter. Generic measurements enter RunTrace;
/// target timing evidence remains an AR7 concern.
pub(all) struct ProfinetLockwireClockAdapter {
  highres_micros : Int64
} derive(Debug)

///|
pub fn ProfinetLockwireClockAdapter::new() -> ProfinetLockwireClockAdapter {
  { highres_micros: @native.highres_micros() }
}

///|
pub fn ProfinetLockwireClockAdapter::now_micros(
  _self : ProfinetLockwireClockAdapter,
) -> Int64 {
  @native.highres_micros()
}

///|
pub fn ProfinetLockwireClockAdapter::now_millis(
  _self : ProfinetLockwireClockAdapter,
) -> Int64 {
  @native.highres_micros() / 1000L
}

///|
pub fn ProfinetLockwireClockAdapter::sleep_until(
  _self : ProfinetLockwireClockAdapter,
  _deadline_micros : Int64,
) -> Int {
  -1
}

///|
pub fn ProfinetLockwireClockAdapter::win_rt_supported(
  _self : ProfinetLockwireClockAdapter,
) -> Bool {
  false
}

///|
pub fn ProfinetLockwireClockAdapter::set_win_rt_affinity(
  _self : ProfinetLockwireClockAdapter,
  _mask : UInt,
  _priority : Int,
) -> Int {
  -1
}
