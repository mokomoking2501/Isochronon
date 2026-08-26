///|
test "state machine enable fault reset flow" {
  let disabled = @profile_cia402.DriveSwitchOnDisabled::new(axis_id="axis")
  let ready = disabled.shutdown()
  let switched = ready.switch_on()
  let enabled = switched.enable_operation()
  let fault = enabled.fault_detected()
  let reset = fault.fault_reset()
  assert_eq(reset.axis_id, "axis")
  assert_true(
    @profile_cia402.transition(
      @profile_cia402.SwitchOnDisabled,
      @profile_cia402.Shutdown,
    ).is_accepted(),
  )
  assert_false(
    @profile_cia402.transition(
      @profile_cia402.SwitchOnDisabled,
      @profile_cia402.EnableOperation,
    ).is_accepted(),
  )
}

///|
test "statusword constants and typed manifest are stable" {
  assert_eq(
    @profile_cia402.cia402_safe_output_effect_assurance_operation, "cia402.safe-output-effect",
  )
  assert_eq(@profile_cia402.cia402_controlword_index, 0x6040U)
  assert_eq(@profile_cia402.cia402_statusword_index, 0x6041U)
  assert_eq(@profile_cia402.cia402_mode_of_operation_index, 0x6060U)
  assert_eq(@profile_cia402.cia402_target_position_index, 0x607AU)
  assert_eq(@profile_cia402.cia402_actual_position_index, 0x6064U)
  assert_true(
    @profile_cia402.decode_statusword(0x0027U)
    is Some(@profile_cia402.OperationEnabled),
  )
  let manifest = @profile_cia402.cia402_profile_manifest()
  assert_eq(manifest.profile_id(), "cia402")
  assert_eq(manifest.revision(), 1)
  assert_eq(manifest.contract_ids().length(), 6)
  assert_eq(manifest.digest_hex().length(), 64)
  let copy = manifest.contract_ids()
  copy.clear()
  assert_eq(manifest.contract_ids().length(), 6)
}

///|
test "cia402 object contracts and protocol lint without provider knowledge" {
  let contracts = @profile_cia402.cia402_object_contracts()
  assert_eq(contracts.contract_count(), 6)
  assert_true(
    contracts.contains(try! @isocontract.ContractId::new("axis.controlword")),
  )
  let protocol = @profile_cia402.cia402_enable_fault_reset_protocol()
  assert_true(protocol.lint(contracts).passes())
  assert_eq(protocol.interactions().length(), 8)
  let projection = try! protocol.project(
    try! @protocol_ast.role(name="controller"),
  )
  assert_eq(projection.protocol_id(), "CiA402EnableFaultReset")
}
