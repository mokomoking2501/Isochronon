///|
test "native link driver catalog covers udp socket npcap raw socket and pcap" {
  let catalog = @driver.native_link_driver_catalog()
  assert_eq(catalog.length(), 8)
  assert_true(driver_catalog_has_kind(catalog, @driver.RawEthernetSocket))
  assert_true(driver_catalog_has_kind(catalog, @driver.UdpDatagramSocket))
  assert_true(driver_catalog_has_kind(catalog, @driver.PacketCaptureWriter))
  assert_true(driver_catalog_has_kind(catalog, @driver.ZeroCopyFramePool))
  assert_true(driver_catalog_has_runtime(catalog, @driver.WindowsNpcap))
  assert_true(driver_catalog_has_runtime(catalog, @driver.LinuxRawSocket))
  assert_true(driver_catalog_has_runtime(catalog, @driver.WinsockUdp))
  assert_true(driver_catalog_has_runtime(catalog, @driver.BsdUdpSocket))
  assert_true(driver_catalog_has_runtime(catalog, @driver.PcapFileWriter))
}

///|
test "driver catalog keeps native gates locked and protocol import free" {
  for spec in @driver.native_link_driver_catalog() {
    assert_true(spec.requires_native)
    assert_true(spec.requires_runtime)
    assert_true(spec.live_validation_locked)
    assert_true(spec.protocol_import_free)
    assert_true(spec.operation_count() > 0)
  }
  let raw = @driver.native_link_driver_catalog()[0]
  assert_true(raw.has_operation("send"))
  assert_true(raw.has_operation("recv"))
}

///|
test "driver catalog trace fixture is replayable and non-live" {
  let trace = @driver.native_link_driver_trace_fixture(seed=702)
  assert_eq(trace.len(), @driver.native_link_driver_catalog().length())
  assert_true(
    driver_trace_has_label(
      trace, "driver.catalog.moonecat-hal-native.raw-ethernet-socket.windows-npcap",
    ),
  )
  assert_true(
    driver_trace_has_label(
      trace, "driver.catalog.profinet-udpnet.udp-datagram-socket.winsock-udp",
    ),
  )
  assert_true(driver_trace_has_no_tx_rx_fault(trace))
}

///|
test "master harness descriptor is provider owned and catalog validated" {
  let harness = provider_owned_harness_fixture()
  let catalog = @driver.native_link_driver_catalog()
  assert_true(harness.passes_against(catalog))
  assert_true(harness.provider_owned_delivery)
  assert_true(harness.supports_scan)
  assert_true(harness.supports_recording)
  assert_true(!harness.lockwire_owns_protocol_semantics)
  assert_true(harness.uses_driver("moonecat.windows_npcap.raw_frame"))
  let report = @driver.validate_master_harness_descriptors([harness], seed=704)
  assert_true(report.passes())
  assert_eq(report.descriptor_count, 1)
  assert_eq(report.provider_owned_descriptor_count, 1)
  let no_cyclic_io : @driver.LinkMasterHarnessDescriptor = {
    id: "negative.no_cyclic_io",
    provider_id: "provider.fixture",
    stack_id: "fixture.master",
    stack_family: "fixture",
    descriptor_path: "provider/fixture/harness.mbt",
    protocol_stack_path: "provider/runtime",
    master_control_path: "provider/runtime/run.mbt",
    driver_ids: ["moonecat.windows_npcap.raw_frame"],
    supports_scan: true,
    supports_cyclic_io: false,
    supports_recording: true,
    minimal_master_candidate: true,
    live_validation_locked: true,
    provider_owned_delivery: true,
    lockwire_owns_protocol_semantics: false,
  }
  let missing_driver : @driver.LinkMasterHarnessDescriptor = {
    id: "negative.missing_driver",
    provider_id: "provider.fixture",
    stack_id: "fixture.master",
    stack_family: "fixture",
    descriptor_path: "provider/fixture/harness.mbt",
    protocol_stack_path: "provider/runtime",
    master_control_path: "provider/runtime/run.mbt",
    driver_ids: ["provider.driver.not_in_lockwire_catalog"],
    supports_scan: true,
    supports_cyclic_io: true,
    supports_recording: true,
    minimal_master_candidate: true,
    live_validation_locked: true,
    provider_owned_delivery: true,
    lockwire_owns_protocol_semantics: false,
  }
  let lockwire_owned_semantics : @driver.LinkMasterHarnessDescriptor = {
    id: "negative.lockwire_owned_semantics",
    provider_id: "provider.fixture",
    stack_id: "fixture.master",
    stack_family: "fixture",
    descriptor_path: "provider/fixture/harness.mbt",
    protocol_stack_path: "provider/runtime",
    master_control_path: "provider/runtime/run.mbt",
    driver_ids: ["moonecat.windows_npcap.raw_frame"],
    supports_scan: true,
    supports_cyclic_io: true,
    supports_recording: true,
    minimal_master_candidate: true,
    live_validation_locked: true,
    provider_owned_delivery: false,
    lockwire_owns_protocol_semantics: true,
  }
  assert_true(!no_cyclic_io.passes_against(catalog))
  assert_true(!missing_driver.passes_against(catalog))
  assert_true(!lockwire_owned_semantics.passes_against(catalog))
  let negative_report = @driver.validate_master_harness_descriptors(
    [harness, lockwire_owned_semantics],
    seed=704,
  )
  assert_true(!negative_report.passes())
}

///|
test "provider master harness trace is metadata not live traffic" {
  let harness = provider_owned_harness_fixture()
  let trace = @driver.provider_master_harness_trace_fixture([harness], seed=705)
  assert_eq(trace.len(), 1)
  assert_true(
    driver_trace_has_label(
      trace, "driver.master.provider.provider.fixture.fixture.master.provider.fixture.minimal_master",
    ),
  )
  assert_true(driver_trace_has_no_tx_rx_fault(trace))
}

///|
test "driver merge report no longer owns built-in protocol stack harnesses" {
  let report = @driver.native_link_driver_merge_report(seed=703)
  assert_true(report.passes())
  assert_eq(report.catalog_count, 8)
  assert_eq(report.raw_ethernet_count, 3)
  assert_eq(report.udp_datagram_count, 2)
  assert_eq(report.pcap_count, 1)
  assert_eq(report.zero_copy_count, 1)
  assert_eq(report.provider_master_harness_count, 0)
  assert_eq(report.lockwire_builtin_master_harness_count, 0)
  assert_true(report.protocol_import_free)
  assert_true(!report.lockwire_protocol_semantics_owned)
  assert_true(!report.live_adapter_evidence)
}

///|
test "multi target link readiness matrix covers windows linux and stm32 threadx" {
  let targets = @driver.link_readiness_targets()
  assert_eq(targets.length(), 3)
  assert_true(driver_target_has_kind(targets, @driver.LinkTargetWindowsNpcap))
  assert_true(driver_target_has_kind(targets, @driver.LinkTargetLinuxRaw))
  assert_true(driver_target_has_kind(targets, @driver.LinkTargetStm32Threadx))
  let report = @driver.link_readiness_matrix_report(seed=757)
  assert_true(report.passes())
  assert_eq(report.windows_target_count, 1)
  assert_eq(report.linux_target_count, 1)
  assert_eq(report.stm32_threadx_target_count, 1)
  assert_eq(report.embedded_driver_gap_count, 1)
  assert_eq(report.driver_reference_failure_count, 0)
  assert_eq(report.hal_reference_failure_count, 0)
  assert_eq(report.os_reference_failure_count, 0)
  assert_eq(report.reactor_reference_failure_count, 0)
  assert_false(report.live_evidence_present)
}

///|
test "multi target link readiness matrix keeps embedded board blocked" {
  let targets = @driver.link_readiness_targets()
  let mut found = false
  for target in targets {
    if target.kind == @driver.LinkTargetStm32Threadx {
      found = true
      assert_true(target.requires_threadx)
      assert_true(target.requires_bsp)
      assert_true(target.requires_hardware)
      assert_true(target.live_validation_locked)
      assert_false(target.no_live_plan_ready)
      assert_eq(target.driver_count(), 0)
      assert_true(target.hal_count() >= 6)
      assert_true(target.references_hal(@hal.hal_capability_catalog()))
      assert_true(target.references_reactor(@reactor.reactor_backend_catalog()))
    }
  }
  assert_true(found)
}

///|
test "multi target link readiness trace is replayable metadata" {
  let first = @driver.link_readiness_matrix_trace_fixture(seed=758)
  let second = @driver.link_readiness_matrix_trace_fixture(seed=758)
  assert_eq(first.len(), @driver.link_readiness_targets().length())
  assert_true(
    first.portable_digest(seed=758) == second.portable_digest(seed=758),
  )
  assert_true(
    driver_trace_has_label(
      first, "driver.readiness.windows-npcap.target.windows.npcap.full_link",
    ),
  )
  assert_true(
    driver_trace_has_label(
      first, "driver.readiness.stm32-threadx.target.stm32.threadx.mac_can_uart",
    ),
  )
  assert_true(driver_trace_has_no_tx_rx_fault(first))
}

///|
fn provider_owned_harness_fixture() -> @driver.LinkMasterHarnessDescriptor {
  {
    id: "provider.fixture.minimal_master",
    provider_id: "provider.fixture",
    stack_id: "fixture.master",
    stack_family: "fixture",
    descriptor_path: "provider/fixture/harness.mbt",
    protocol_stack_path: "provider/runtime",
    master_control_path: "provider/runtime/run.mbt",
    driver_ids: [
      "moonecat.windows_npcap.raw_frame", "moonecat.native.zero_copy_frame_pool",
    ],
    supports_scan: true,
    supports_cyclic_io: true,
    supports_recording: true,
    minimal_master_candidate: true,
    live_validation_locked: true,
    provider_owned_delivery: true,
    lockwire_owns_protocol_semantics: false,
  }
}

///|
fn driver_target_has_kind(
  targets : ArrayView[@driver.LinkReadinessTarget],
  kind : @driver.LinkReadinessTargetKind,
) -> Bool {
  targets.any(fn(target) { target.kind == kind })
}

///|
fn driver_catalog_has_kind(
  catalog : ArrayView[@driver.LinkDriverSpec],
  kind : @driver.LinkDriverKind,
) -> Bool {
  catalog.any(fn(spec) { spec.kind == kind })
}

///|
fn driver_catalog_has_runtime(
  catalog : ArrayView[@driver.LinkDriverSpec],
  runtime : @driver.LinkDriverRuntime,
) -> Bool {
  catalog.any(fn(spec) { spec.runtime == runtime })
}

///|
fn driver_trace_has_label(trace : @trace.TraceLog, label : String) -> Bool {
  trace.events.any(fn(event) { event.label == label })
}

///|
fn driver_trace_has_no_tx_rx_fault(trace : @trace.TraceLog) -> Bool {
  !trace.events.any(fn(event) {
    event.direction == @trace.Tx ||
    event.direction == @trace.Rx ||
    event.direction == @trace.Fault
  })
}

///|
