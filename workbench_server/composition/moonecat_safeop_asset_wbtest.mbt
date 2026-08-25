///|
test "exact VT EX CA20 bundle pins only stack-owned SafeOp asset seams" {
  let bundle = try! exact_vt_ex_ca20_safeop_asset_bundle()
  @debug.assert_eq(
    bundle.asset().asset_id(),
    "moonecat.vendor.vt-ex-ca20-20250705.xml",
  )
  @debug.assert_eq(
    bundle.asset().source_esi_sha256(),
    "b43db4729c60f4de54b4c769d4d0e308b0884fae66d85bf45eccae4a3a417fc2",
  )
  @debug.assert_eq(
    bundle.asset().projection_sha256(),
    "d7f73a441dce1cccb3bb23d8452c730b370cd4b36b42b3319cd6ea8a789be636",
  )
  let profile = bundle.profile().profile()
  @debug.assert_eq(profile.vendor_id(), 0x00556666U)
  @debug.assert_eq(profile.product_code(), 40200U)
  @debug.assert_eq(profile.revision(), 2025070500U)
  @debug.assert_eq(profile.serial(), None)
  let binding = bundle.binding()
  @debug.assert_eq(binding.device_node_id(), "ethercat-axis")
  @debug.assert_eq(binding.protocol_role_binding_id(), "ethercat-controller")
  @debug.assert_eq(binding.physical_position(), 0)
  @debug.assert_eq(binding.profile_pin().profile_digest(), profile.digest())
  let config = binding.config()
  @debug.assert_eq(config.configured_station_address(), 4097U)
  @debug.assert_eq(config.cycle_time_ns(), 4_000_000L)
  @debug.assert_eq(config.watchdog_timeout_ns(), 100_000_000L)
  @debug.assert_eq(
    config.startup_target(),
    @device_profile.MoonEcatStartupTarget::safe_operational(),
  )
  @debug.assert_eq(
    config.pdo_download(),
    @device_profile.MoonEcatPdoDownloadSelection::assignment_and_configuration(),
  )
  assert_true(config.pdo_download().downloads_assignment())
  assert_true(config.pdo_download().downloads_configuration())
  let preserve_device_binding = try! @device_profile.ProviderDeviceInstanceBinding::new(
    device_node_id=binding.device_node_id(),
    protocol_role_binding_id=binding.protocol_role_binding_id(),
    activated_profile=bundle.profile(),
    physical_position=binding.physical_position(),
    config=try! @device_profile.MoonEcatDeviceConfig::new(
      configured_station_address=config.configured_station_address(),
      cycle_time_ns=config.cycle_time_ns(),
      watchdog_timeout_ns=config.watchdog_timeout_ns(),
      startup_target=config.startup_target(),
      dc_selection=@device_profile.MoonEcatDeviceDcSelection::free_run(),
    ),
  )
  @debug.assert_eq(
    preserve_device_binding.config().pdo_download(),
    @device_profile.MoonEcatPdoDownloadSelection::disabled(),
  )
  assert_true(preserve_device_binding.digest() != binding.digest())
  @debug.assert_eq(bundle.policy().cycles(), 1000)
  @debug.assert_eq(bundle.policy().cycle_period_ns(), 4_000_000L)
  @debug.assert_eq(bundle.policy().transaction_timeout_ns(), 2_000_000L)
  @debug.assert_eq(bundle.policy().max_consecutive_wkc_mismatches(), 3)
  let operation = bundle.operation_contract()
  @debug.assert_eq(operation.family(), @isochronon_provider.RunCyclic)
  @debug.assert_eq(operation.revision(), 2)
  @debug.assert_eq(
    operation.cleanup(),
    @isochronon_provider.ReturnToPreOperational,
  )
  @debug.assert_eq(operation.budget().max_devices(), 1)
  @debug.assert_eq(operation.budget().max_cycles(), Some(1000))
  @debug.assert_eq(operation.budget().max_evidence_events(), Some(16384))
  @debug.assert_eq(bundle.operation_effects(), [
    @activation.MutateVolatileExternalState,
    @activation.OpenExternalInterface,
    @activation.TransmitExternalData,
  ])
  @debug.assert_eq(operation.operation_id(), "moonecat.safeop-readonly-pdo")
  @debug.assert_eq(
    operation.result_schema_id(),
    "moonecat.safeop-readonly-pdo-result.v2",
  )
  @debug.assert_eq(operation.assurance_scopes(), [
    "moonecat.safeop-readonly-pdo", "moonecat.safeop-wkc",
  ])
  @debug.assert_eq(operation.capture_filter().provider_id(), "moonecat")
  @debug.assert_eq(
    operation.capture_filter().operation_id(),
    operation.operation_id(),
  )
  @debug.assert_eq(
    operation.capture_filter().asset_id(),
    "moonecat.safeop-readonly-pdo.ethercat-non-vlan.v1",
  )
  @debug.assert_eq(
    bundle.digest_hex(),
    "7ff118fe774fa0bbdfe5b8337119f5a73524c09dd22196f4d477e9267da62eca",
  )
  @debug.assert_eq(
    try! exact_vt_ex_ca20_safeop_asset_bundle().digest_hex(),
    bundle.digest_hex(),
  )
}
