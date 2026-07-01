///|
test "os capability profiles preserve planned labels" {
  let profiles = @os.capability_profiles()
  assert_eq(profiles.length(), 6)
  assert_eq(profiles[0].label(), "sim-native")
  assert_eq(profiles[1].label(), "sim-wasm")
  assert_eq(profiles[3].label(), "native-real")
  assert_true(profiles[0].is_deterministic())
  assert_false(profiles[3].is_deterministic())
}

///|
test "os capability catalog gates wasm away from native ffi and raw nic" {
  let catalog = @os.os_capability_catalog()
  assert_true(catalog.length() >= 9)
  for item in catalog {
    assert_false(item.violates_wasm_boundary())
    if item.supports_profile(@os.ProfileSimWasm) {
      assert_false(item.requires_c_ffi)
      assert_false(item.requires_raw_nic)
      assert_false(item.live_io)
    }
  }
}

///|
test "os capability report covers native real raw nic and deterministic sim" {
  let report = @os.os_capability_report()
  assert_true(report.passes())
  assert_eq(report.wasm_violation_count, 0)
  assert_true(report.raw_nic_live_count >= 2)
  assert_true(report.deterministic_non_live_count >= 2)
}
