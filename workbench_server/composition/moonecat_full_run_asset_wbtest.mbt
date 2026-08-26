///|
test "exact VT EX CA20 full-run asset consumes only provider-owned seams" {
  let bundle = try! exact_vt_ex_ca20_full_run_asset_bundle()
  let operation = bundle.operation_contract()
  @debug.assert_eq(operation.operation_id(), "moonecat.run-cyclic")
  @debug.assert_eq(operation.revision(), 5)
  @debug.assert_eq(
    operation.result_schema_id(),
    "moonecat.run-cyclic-result.v4",
  )
  @debug.assert_eq(operation.cleanup(), @isochronon_provider.ReturnToInit)
  @debug.assert_eq(bundle.operation_effects(), [
    @activation.DrivePhysicalOutput,
    @activation.MutateVolatileExternalState,
    @activation.OpenExternalInterface,
    @activation.TransmitExternalData,
  ])
  let plan_template = bundle.plan_template()
  let probe = bundle.base_coe_probe()
  @debug.assert_eq(
    plan_template.operation_contract().digest(),
    operation.digest(),
  )
  @debug.assert_eq(
    plan_template.eni_asset_id(),
    "moonecat.vendor.vt-ex-ca20-20250705.full-run.eni.xml",
  )
  @debug.assert_eq(plan_template.eni_source_sha256().length(), 64)
  @debug.assert_eq(plan_template.eni_document_sha256().length(), 64)
  @debug.assert_eq(plan_template.eni_digest().length(), 64)
  @debug.assert_eq(plan_template.network_policy_digest().length(), 64)
  @debug.assert_eq(plan_template.link_digest().length(), 64)
  @debug.assert_eq(
    probe.probe_id(),
    "moonecat.vt-ex-ca20.identity-vendor-id.v1",
  )
  @debug.assert_eq(probe.device_node_id(), "ethercat-axis")
  @debug.assert_eq(probe.physical_position(), 0)
  @debug.assert_eq(probe.completion_cycle_budget(), 8)
  @debug.assert_eq(probe.digest(), plan_template.base_coe_probe().digest())
  let profiles = bundle.profiles()
  let bindings = bundle.bindings()
  @debug.assert_eq(profiles.length(), 1)
  @debug.assert_eq(bindings.length(), 1)
  @debug.assert_eq(bindings[0].device_node_id(), "ethercat-axis")
  @debug.assert_eq(
    bindings[0].protocol_role_binding_id(),
    "ethercat-controller",
  )
  @debug.assert_eq(
    bindings[0].profile_pin().profile_digest(),
    profiles[0].digest(),
  )
  profiles.clear()
  bindings.clear()
  @debug.assert_eq(bundle.profiles().length(), 1)
  @debug.assert_eq(bundle.bindings().length(), 1)
  @debug.assert_eq(bundle.digest_hex().length(), 64)
  @debug.assert_eq(
    try! exact_vt_ex_ca20_full_run_asset_bundle().digest_hex(),
    bundle.digest_hex(),
  )
}
