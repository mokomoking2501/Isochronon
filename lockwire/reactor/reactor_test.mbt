///|
test "reactor backend catalog records four planned backends" {
  let catalog = @reactor.reactor_backend_catalog()
  assert_eq(catalog.length(), 4)
  assert_eq(catalog[0].id, "reactor.sim")
  assert_eq(catalog[0].kind.label(), "reactor_sim")
  assert_eq(catalog[1].kind.label(), "reactor_epoll")
  assert_eq(catalog[2].kind.label(), "reactor_iocp")
  assert_eq(catalog[3].kind.label(), "reactor_threadx")
}

///|
test "reactor sim backend is deterministic and wasm safe" {
  let sim = find_backend("reactor.sim")
  assert_true(sim.supports_profile(@os.ProfileSimNative))
  assert_true(sim.supports_profile(@os.ProfileSimWasm))
  assert_true(sim.supports_profile(@os.ProfileReplay))
  assert_true(sim.deterministic)
  assert_false(sim.live_runtime)
  assert_false(sim.requires_native)
  assert_false(sim.requires_c_ffi)
  assert_false(sim.requires_os_fd)
  assert_false(sim.requires_threadx)
  assert_false(sim.violates_wasm_boundary())
}

///|
test "reactor real backends are gated away from deterministic profiles" {
  let epoll = find_backend("reactor.epoll")
  assert_true(epoll.supports_profile(@os.ProfileRealLinux))
  assert_true(epoll.is_real_only())
  assert_true(epoll.requires_native)
  assert_true(epoll.requires_c_ffi)
  assert_true(epoll.requires_os_fd)
  assert_true(epoll.live_runtime)
  assert_false(epoll.deterministic)
  assert_false(epoll.supports_profile(@os.ProfileSimWasm))

  let iocp = find_backend("reactor.iocp")
  assert_true(iocp.supports_profile(@os.ProfileNativeReal))
  assert_true(iocp.is_real_only())
  assert_true(iocp.requires_native)
  assert_true(iocp.requires_c_ffi)
  assert_true(iocp.requires_os_fd)
  assert_true(iocp.live_runtime)
  assert_false(iocp.deterministic)
  assert_false(iocp.supports_profile(@os.ProfileSimWasm))

  let threadx = find_backend("reactor.threadx")
  assert_true(threadx.supports_profile(@os.ProfileRealEmbedded))
  assert_true(threadx.is_real_only())
  assert_true(threadx.requires_native)
  assert_false(threadx.requires_c_ffi)
  assert_false(threadx.requires_os_fd)
  assert_true(threadx.requires_threadx)
  assert_true(threadx.live_runtime)
  assert_false(threadx.deterministic)
  assert_false(threadx.supports_profile(@os.ProfileSimWasm))
}

///|
test "reactor backend report passes profile boundary checks" {
  let report = @reactor.reactor_backend_report()
  assert_true(report.passes())
  assert_eq(report.catalog_count, 4)
  assert_eq(report.sim_backend_count, 1)
  assert_eq(report.sim_wasm_count, 1)
  assert_eq(report.deterministic_count, 1)
  assert_eq(report.native_real_count, 1)
  assert_eq(report.real_linux_count, 1)
  assert_eq(report.real_embedded_count, 1)
  assert_eq(report.os_fd_count, 2)
  assert_eq(report.c_ffi_count, 2)
  assert_eq(report.live_runtime_count, 3)
  assert_eq(report.threadx_count, 1)
  assert_eq(report.wasm_violation_count, 0)
}

///|
fn find_backend(id : String) -> @reactor.ReactorBackendDescriptor raise {
  for item in @reactor.reactor_backend_catalog() {
    if item.id == id {
      return item
    }
  }
  fail("missing reactor backend")
}
