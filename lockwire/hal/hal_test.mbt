///|
test "hal catalog keeps wasm profile pure and deterministic" {
  let catalog = @hal.hal_capability_catalog()
  assert_true(catalog.length() >= 8)
  for item in catalog {
    assert_false(item.violates_wasm_boundary())
    if item.supports_profile(@os.ProfileSimWasm) {
      assert_false(item.requires_c_ffi)
      assert_false(item.requires_irq)
      assert_false(item.requires_dma)
      assert_false(item.live_io)
      assert_true(item.deterministic)
    }
  }
}

///|
test "hal catalog records embedded irq dma and link port gates" {
  let report = @hal.hal_capability_report()
  assert_true(report.passes())
  assert_eq(report.wasm_violation_count, 0)
  assert_true(report.real_embedded_count >= 5)
  assert_true(report.irq_count >= 3)
  assert_true(report.dma_count >= 2)
  assert_true(report.link_port_count >= 3)
  assert_true(report.native_frame_pool_count >= 1)
}
