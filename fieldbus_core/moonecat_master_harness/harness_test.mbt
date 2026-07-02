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

///|
test "moonecat live command handoffs stay provider owned" {
  let handoffs = moonecat_live_command_handoffs()
  assert_eq(handoffs.length(), 10)
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "list-if" &&
      handoff.capability == "interface-listing" &&
      handoff.required_binding_id.contains(
        "moonecat.nic.windows_npcap.to_lockwire_session",
      )
    }),
  )
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "scan" &&
      handoff.runtime_entry == "@runtime.scan" &&
      handoff.manual_evidence_slot == "manual-scan-report"
    }),
  )
  assert_true(
    handoffs.any(fn(handoff) {
      handoff.command == "run-zc" &&
      handoff.required_binding_id.contains(
        "moonecat.zero_copy.frame_pool.to_lockwire_frame_pool",
      )
    }),
  )
  assert_true(
    handoffs.all(fn(handoff) {
      handoff.provider_harness_entry ==
      "fieldbus_core/moonecat_master_harness/moonecat_live_command_handoffs" &&
      handoff.manual_evidence_slot != "" &&
      !handoff.live_open_default_allowed &&
      !handoff.lockwire_dependency_in_moonecat &&
      handoff.protocol_runtime_import_free
    }),
  )
}

///|
test "moonecat live command ownership report covers native cli surface" {
  let report = moonecat_live_command_ownership_report()
  assert_true(report.passes())
  assert_eq(report.handoff_count, 10)
  assert_eq(report.list_interface_count, 1)
  assert_true(report.scan_capability_count >= 2)
  assert_eq(report.cyclic_capability_count, 2)
  assert_eq(report.live_default_open_allowed_count, 0)
  assert_eq(report.lockwire_dependency_in_moonecat_count, 0)
  assert_true(report.provider_harness_entry_documented)
  assert_true(!report.live_evidence_present)
}
