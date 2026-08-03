///|
test "Windows named mutex is cooperative and released explicitly" {
  let name = "Local\\Isochronon.Lockwire.NamedMutex.Test"
  let first = try! NativeNamedMutexLease::acquire(name)
  assert_true(first.is_active())
  try NativeNamedMutexLease::acquire(name) catch {
    LeaseUnavailable(value) => assert_eq(value, name)
    _ => fail("unexpected named mutex error")
  } noraise {
    _ => fail("second cooperative lease must be rejected")
  }
  first.release()
  assert_false(first.is_active())
  let second = try! NativeNamedMutexLease::acquire(name)
  second.release()
}

///|
test "Windows secure random adapter returns fresh 32-octet material" {
  let first = try! native_secure_random_32()
  let second = try! native_secure_random_32()
  assert_eq(first.length(), 32)
  assert_eq(second.length(), 32)
  assert_false(first == second)
}

///|
test "Windows UTC clock returns Unix epoch nanoseconds" {
  let value = try! native_utc_now_ns()
  // 2020-01-01T00:00:00Z. This rejects monotonic uptime accidentally exposed
  // as persisted wall-clock metadata without making the test time-sensitive.
  assert_true(value >= 1_577_836_800_000_000_000L)
}
