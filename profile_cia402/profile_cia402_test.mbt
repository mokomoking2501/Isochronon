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

///|
test "SafeOp observation profile is read-only and complete" {
  let contracts = @profile_cia402.cia402_safeop_readonly_observation_contracts()
  let protocol = @profile_cia402.cia402_safeop_readonly_observation_protocol()
  assert_eq(contracts.contract_count(), 8)
  let expected = [
    ("axis.statusword", @isocontract.U16Value),
    ("axis.actual_position", @isocontract.I32Value),
    ("axis.actual_velocity", @isocontract.I32Value),
    ("axis.mode_display", @isocontract.I8Value),
    ("axis.actual_current", @isocontract.I16Value),
    ("axis.actual_torque", @isocontract.I16Value),
    ("axis.touchprobe_status", @isocontract.I16Value),
    ("axis.touchprobe_position", @isocontract.I32Value),
  ]
  assert_true(
    expected.all(entry => {
      let (id, schema) = entry
      match contracts.resolve(try! @isocontract.ContractId::new(id)) {
        Some(contract) =>
          contract.kind() == @isocontract.Signal &&
          contract.schema() == schema &&
          contract.authority() == @isocontract.ReadOnly &&
          contract.temporal().freshness_ns() == Some(8_000_000L)
        None => false
      }
    }),
  )
  assert_true(protocol.lint(contracts).passes())
  assert_eq(protocol.protocol_id(), "CiA402SafeOpReadonlyObservation")
  let interactions = protocol.interactions()
  assert_eq(interactions.length(), 8)
  assert_true(
    interactions.all(interaction => {
      interaction.from().label() == "drive" &&
      interaction.to().label() == "controller" &&
      interaction.label().has_suffix(".observe") &&
      !interaction.label().contains("write")
    }),
  )
}
