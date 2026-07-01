///|
test "root package metadata" {
  assert_eq(@lockwire.project_name, "Lockwire")
  assert_eq(@lockwire.framework_name, "Isochronon")
  assert_eq(@lockwire.package_ids().length(), 13)
}

///|
test "driver layer exported through facade" {
  let report = @lockwire.native_link_driver_merge_report(seed=704)
  assert_true(report.passes())
  assert_true(@lockwire.native_link_driver_catalog().length() >= 8)
}

///|
test "native driver stub report exported through facade" {
  let report = @lockwire.native_link_stub_report()
  assert_true(report.lockwire_owns_c_stubs)
  assert_eq(
    report.udp_socket_adapter_implemented,
    report.native_backend_present,
  )
  let probe = @lockwire.native_npcap_runtime_probe()
  assert_true(probe.passes_no_live_boundary())
  assert_true(!probe.live_capture_evidence)
  let frame_pool = @lockwire.native_frame_pool_smoke()
  assert_true(frame_pool.passes_no_live_boundary())
  assert_true(!frame_pool.zero_copy_live_evidence)
}

///|
test "native stub module catalog exported through facade" {
  let report = @lockwire.native_stub_module_report()
  assert_true(report.passes())
  assert_eq(report.module_count, 9)
  assert_eq(@lockwire.native_stub_declared_c_files().length(), 9)
  assert_eq(@lockwire.native_stub_catalog_c_files().length(), 9)
  for entry in @lockwire.native_stub_module_catalog() {
    assert_true(entry.respects_no_live_boundary())
  }
}

///|
test "os hal capability gates exported through facade" {
  let os_report = @lockwire.os_capability_report()
  assert_true(os_report.passes())
  assert_eq(os_report.wasm_violation_count, 0)
  let hal_report = @lockwire.hal_capability_report()
  assert_true(hal_report.passes())
  assert_eq(hal_report.wasm_violation_count, 0)
}

///|
test "mvp stages exported through facade" {
  let stages = @lockwire.mvp_stages()
  assert_eq(stages.length(), 8)
  assert_eq(@lockwire.mvp_stage_label(stages[0]), "M0 Skeleton")
}
