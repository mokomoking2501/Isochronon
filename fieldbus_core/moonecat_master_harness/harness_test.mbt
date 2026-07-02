///|
test "moonecat master harness descriptor is provider owned" {
  let descriptor = moonecat_minimal_master_harness()
  assert_eq(descriptor.provider_id, "moonecat")
  assert_eq(descriptor.stack_family, "ethercat")
  assert_true(descriptor.provider_owned_delivery)
  assert_true(!descriptor.lockwire_owns_protocol_semantics)
  assert_true(descriptor.passes_against(@driver.native_link_driver_catalog()))
  assert_true(descriptor.uses_driver("moonecat.windows_npcap.raw_frame"))
}

///|
test "moonecat master harness descriptor can be consumed by lockwire" {
  let descriptor = moonecat_minimal_master_harness()
  let report = @driver.validate_master_harness_descriptors(
    [descriptor],
    seed=711,
  )
  assert_true(report.passes())
  assert_eq(report.descriptor_count, 1)
  let trace = @driver.provider_master_harness_trace_fixture(
    [descriptor],
    seed=711,
  )
  assert_eq(trace.len(), 1)
  assert_eq(
    trace.events[0].label,
    "driver.master.provider.moonecat.ethercat.master.runtime.moonecat.minimal_ethercat_master",
  )
}

///|
test "moonecat session bindings cover HAL traits without importing MoonECAT" {
  let report = moonecat_lockwire_session_binding_report()
  assert_true(report.passes())
  assert_eq(report.nic_binding_count, 2)
  assert_eq(report.zero_copy_binding_count, 1)
  assert_eq(report.clock_binding_count, 1)
  assert_eq(report.direct_moonecat_import_count, 0)
  assert_true(!report.live_evidence_present)
}

///|
test "moonecat session bindings reference lockwire native sessions" {
  let bindings = moonecat_lockwire_session_bindings()
  assert_eq(bindings.length(), 4)
  assert_true(
    bindings.any(fn(binding) {
      binding.hal_trait == "@hal.Nic" &&
      binding.lockwire_session_id == "native.link-session.npcap" &&
      binding.lockwire_api_symbol == "@native.NativeNpcapLinkSession"
    }),
  )
  assert_true(
    bindings.any(fn(binding) {
      binding.hal_trait == "@hal.Nic" &&
      binding.lockwire_session_id == "native.link-session.raw-socket" &&
      binding.lockwire_api_symbol == "@native.NativeRawSocketLinkSession"
    }),
  )
  assert_true(
    bindings.any(fn(binding) {
      binding.hal_trait == "@hal.ZeroCopyNic" &&
      binding.lockwire_api_symbol.contains("NativeFramePool")
    }),
  )
  assert_true(
    bindings.any(fn(binding) {
      binding.hal_trait == "@hal.Clock" &&
      binding.provider_wrapper_symbol == "MoonEcatLockwireClockAdapter::new"
    }),
  )
}
