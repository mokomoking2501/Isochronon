///|
test "profinet master harness descriptor is provider owned" {
  let descriptor = profinet_minimal_master_harness()
  assert_eq(descriptor.provider_id, "profinet_master")
  assert_eq(descriptor.stack_family, "profinet")
  assert_true(descriptor.provider_owned_delivery)
  assert_true(!descriptor.lockwire_owns_protocol_semantics)
  assert_true(descriptor.passes_against(@driver.native_link_driver_catalog()))
  assert_true(descriptor.uses_driver("profinet.udpnet.winsock_udp"))
}

///|
test "profinet master harness descriptor can be consumed by lockwire" {
  let descriptor = profinet_minimal_master_harness()
  let report = @driver.validate_master_harness_descriptors(
    [descriptor],
    seed=712,
  )
  assert_true(report.passes())
  assert_eq(report.descriptor_count, 1)
  let trace = @driver.provider_master_harness_trace_fixture(
    [descriptor],
    seed=712,
  )
  assert_eq(trace.len(), 1)
  assert_eq(
    trace.events[0].label,
    "driver.master.provider.profinet_master.profinet.master.controller.profinet_master.minimal_controller",
  )
}
