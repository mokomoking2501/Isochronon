///|
test "modbus register profiles cover holding input command query lifecycle" {
  let profiles = @provider_modbus.modbus_register_profiles(unit_id=7)
  assert_eq(profiles.length(), 6)
  assert_eq(profiles[0].object_id, "modbus.lifecycle")
  assert_true(profiles[0].area == @provider_modbus.HoldingRegister)
  assert_true(profiles[0].object_kind == @isocontract.Lifecycle)
  assert_eq(profiles[1].label, "modbus.holding.command.write")
  assert_eq(profiles[2].word_count, 2)
  assert_true(profiles[3].area == @provider_modbus.InputRegister)
  assert_true(profiles[5].object_kind == @isocontract.Query)
  assert_eq(profiles[5].area.read_function_code(), 3)
  assert_true(profiles[3].area.write_function_code() is None)
}

///|
test "modbus register bindings lint with explicit register addresses" {
  let contracts = @provider_modbus.modbus_register_contracts(unit_id=1)
  assert_eq(contracts.contract_count(), 6)
  let bindings = @provider_modbus.modbus_register_bindings(unit_id=1)
  assert_eq(bindings.length(), 6)
  for binding in bindings {
    assert_eq(binding.medium_id(), @provider_modbus.modbus_medium_id())
    assert_eq(binding.provider_id(), "provider.modbus")
    assert_true(
      binding.address().has_prefix("holding_register:") ||
      binding.address().has_prefix("input_register:"),
    )
  }
  assert_true(
    contracts.resolve(try! @isocontract.ContractId::new("modbus.lifecycle"))
    is Some(object) &&
    object.kind() == @isocontract.Lifecycle,
  )
  assert_true(
    contracts.resolve(try! @isocontract.ContractId::new("modbus.command"))
    is Some(object) &&
    object.kind() == @isocontract.Command,
  )
  assert_true(
    contracts.resolve(try! @isocontract.ContractId::new("modbus.status"))
    is Some(object) &&
    object.kind() == @isocontract.Signal,
  )
  assert_true(
    contracts.resolve(try! @isocontract.ContractId::new("modbus.parameter"))
    is Some(object) &&
    object.kind() == @isocontract.Query,
  )
}

///|
test "modbus register trace passes unified conformance" {
  let trace = @provider_modbus.modbus_register_trace_fixture(unit_id=1)
  assert_eq(trace.event_count(), 6)
  assert_eq(
    trace.events()[0].detail(),
    "modbus.lifecycle.eventless.register-model",
  )
  assert_true(trace_has_label(trace, "modbus.holding.lifecycle.write"))
  assert_true(trace_has_label(trace, "modbus.holding.setpoint.write"))
  assert_true(trace_has_label(trace, "modbus.input.actual.read"))
  let combined = @provider_modbus.modbus_register_conformance_verdict(unit_id=1)
  assert_true(combined.passes())
  assert_eq(combined.checked_object_fact_count(), 5)
  assert_eq(combined.matched_interaction_count(), 5)
}

///|
test "modbus query fixture validates protocol-less query contract path" {
  let trace = @provider_modbus.modbus_query_trace_fixture(unit_id=2)
  assert_eq(trace.event_count(), 1)
  let verdict = @provider_modbus.modbus_query_conformance_verdict(unit_id=2)
  assert_true(verdict.passes())
  assert_eq(verdict.checked_object_fact_count(), 1)
  assert_eq(verdict.matched_interaction_count(), 1)
}

///|
test "modbus register profile report stays local and eventless" {
  let report = @provider_modbus.modbus_register_profile_report(unit_id=1)
  assert_true(report.passes())
  assert_true(report.eventless_lifecycle)
  assert_true(!report.live_device_evidence)
  assert_eq(report.object_count, 6)
  assert_eq(report.binding_count, 6)
  assert_eq(report.checked_object_facts, 5)
  assert_eq(report.matched_interactions, 5)
}

///|
fn trace_has_label(trace : @trace.RunTraceArtifact, label : String) -> Bool {
  let mut found = false
  for event in trace.events() {
    if event.detail() == label {
      found = true
    }
  }
  found
}
