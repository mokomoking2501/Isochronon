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
  assert_true(report.real_embedded_count >= 6)
  assert_true(report.irq_count >= 3)
  assert_true(report.dma_count >= 3)
  assert_true(report.link_port_count >= 4)
  assert_true(report.native_frame_pool_count >= 1)
}

///|
test "threadx hal skeleton defines board hooks without sim or wasm defaults" {
  let descriptor = @hal.threadx_hal_skeleton_descriptor()
  assert_true(descriptor.passes_static_boundary())
  assert_true(descriptor.profile == @os.ProfileRealEmbedded)
  assert_eq(descriptor.reactor_id, "reactor.threadx")
  assert_true(descriptor.requires_bsp_profile)
  assert_true(descriptor.requires_threadx_build)
  assert_true(descriptor.defer_thread_restricted_calls)
  assert_false(descriptor.moonbit_c_ffi_surface)
  assert_false(descriptor.sim_default_enabled)
  assert_false(descriptor.wasm_ui_default_enabled)
  assert_false(descriptor.board_evidence_present)
  assert_false(descriptor.threadx_build_evidence_present)
  assert_true(descriptor.includes_package("lockwire/core"))
  assert_true(descriptor.includes_package("lockwire/clock"))
  assert_true(descriptor.includes_package("lockwire/hal"))
  assert_true(descriptor.excludes_package("lockwire/sim"))
  assert_true(descriptor.excludes_package("lockwire/wasm"))
  assert_true(descriptor.excludes_package("lockwire/driver/native"))
}

///|
test "threadx hal skeleton covers required embedded hook families" {
  let descriptor = @hal.threadx_hal_skeleton_descriptor()
  assert_eq(descriptor.hook_count(), 7)
  assert_true(descriptor.has_hook_kind(@hal.ThreadxHookClock))
  assert_true(descriptor.has_hook_kind(@hal.ThreadxHookIrq))
  assert_true(descriptor.has_hook_kind(@hal.ThreadxHookDma))
  assert_true(descriptor.has_hook_kind(@hal.ThreadxHookMac))
  assert_true(descriptor.has_hook_kind(@hal.ThreadxHookCanFd))
  assert_true(descriptor.has_hook_kind(@hal.ThreadxHookUart))
  assert_true(descriptor.has_hook_kind(@hal.ThreadxHookFramePool))
  assert_true(descriptor.has_hal_capability("hal.clock.embedded"))
  assert_true(descriptor.has_hal_capability("hal.irq.embedded"))
  assert_true(descriptor.has_hal_capability("hal.dma.embedded"))
  assert_true(descriptor.has_hal_capability("hal.mac.link_port.embedded"))
  assert_true(descriptor.has_hal_capability("hal.canfd.link_port.embedded"))
  assert_true(descriptor.has_hal_capability("hal.uart.link_port.embedded"))
  assert_true(descriptor.has_hal_capability("hal.frame_pool.embedded"))
  assert_eq(
    descriptor.missing_hal_reference_count(@hal.hal_capability_catalog()),
    0,
  )
}

///|
test "threadx hal skeleton report keeps board evidence blocked" {
  let report = @hal.threadx_hal_skeleton_report()
  assert_true(report.passes())
  assert_eq(report.descriptor_count, 1)
  assert_eq(report.hook_count, 7)
  assert_eq(report.bsp_hook_count, report.hook_count)
  assert_eq(report.missing_hal_reference_count, 0)
  assert_false(report.c_ffi_surface_present)
  assert_false(report.sim_default_enabled)
  assert_false(report.wasm_ui_default_enabled)
  assert_false(report.board_evidence_present)
  assert_false(report.threadx_build_evidence_present)
}
