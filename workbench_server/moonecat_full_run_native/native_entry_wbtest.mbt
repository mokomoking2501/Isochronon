///|
test "native deadline is bounded by budget and safety manifest" {
  @debug.assert_eq(
    moonecat_full_run_native_deadline(1_000L, 10_000L, 2_000L),
    3_000L,
  )
  @debug.assert_eq(
    moonecat_full_run_native_deadline(1_000L, 2_500L, 2_000L),
    2_500L,
  )
  try moonecat_full_run_native_deadline(2_500L, 2_500L, 2_000L) catch {
    InvalidMoonEcatFullRunNative(detail) =>
      assert_true(detail.contains("expired"))
  } noraise {
    _ => fail("expired manifest produced a native deadline")
  }
}

///|
test "native canonical field encoding is byte exact and order sensitive" {
  let first = moonecat_full_run_native_fields(["alpha", "beta"])
  let second = moonecat_full_run_native_fields(["beta", "alpha"])
  @debug.assert_eq(first, b"5:alpha4:beta")
  assert_true(first != second)
}
