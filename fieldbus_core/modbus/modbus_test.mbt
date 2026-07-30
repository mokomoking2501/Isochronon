///|
test "modbus register profiles cover holding input command query lifecycle" {
  let profiles = @modbus.modbus_register_profiles(unit_id=7)
  assert_eq(profiles.length(), 6)
  assert_eq(profiles[0].object_id, "modbus.lifecycle")
  assert_true(profiles[0].area == @modbus.HoldingRegister)
  assert_true(profiles[0].object_kind == @isocontract.Lifecycle)
  assert_eq(profiles[1].label, "modbus.holding.command.write")
  assert_eq(profiles[2].word_count, 2)
  assert_true(profiles[3].area == @modbus.InputRegister)
  assert_true(profiles[5].object_kind == @isocontract.Query)
  assert_eq(profiles[5].area.read_function_code(), 3)
  assert_true(profiles[3].area.write_function_code() is None)
}

///|
test "modbus register bindings lint with explicit register addresses" {
  let registry = @modbus.modbus_register_contracts(unit_id=1)
  let report = registry.lint()
  assert_true(report.passes())
  assert_eq(registry.objects.length(), 6)
  for object in registry.objects {
    assert_eq(object.bindings.length(), 1)
    let binding = object.bindings[0]
    assert_eq(binding.medium_id, @modbus.modbus_medium_id())
    assert_true(binding.kind == @isocontract.ModbusRegister)
    assert_true(binding.index is Some(_))
    assert_true(
      binding.channel == "holding_register" ||
      binding.channel == "input_register",
    )
  }
  assert_true(registry.objects[0].kind == @isocontract.Lifecycle)
  assert_true(registry.objects[1].kind == @isocontract.Command)
  assert_true(registry.objects[3].kind == @isocontract.Signal)
  assert_true(registry.objects[5].kind == @isocontract.Query)
}

///|
test "modbus register trace passes object protocol and observer monitors" {
  let trace = @modbus.modbus_register_trace_fixture(unit_id=1)
  assert_eq(trace.event_count(), 6)
  assert_eq(
    trace.events()[0].detail(),
    "modbus.lifecycle.eventless.register-model",
  )
  assert_true(trace_has_label(trace, "modbus.holding.lifecycle.write"))
  assert_true(trace_has_label(trace, "modbus.holding.setpoint.write"))
  assert_true(trace_has_label(trace, "modbus.input.actual.read"))
  let registry = @modbus.modbus_register_contracts(unit_id=1)
  let object_report = @isocontract.ObjectMonitor::new(registry~).check_trace(
    trace,
  )
  assert_true(object_report.passes())
  assert_eq(object_report.checked_events, 5)
  let projection = @modbus.modbus_register_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let protocol_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(trace)
  assert_true(protocol_report.passes())
  assert_eq(protocol_report.matched_steps, 5)
  let combined = @modbus.modbus_register_observer_report(unit_id=1)
  assert_true(combined.passes())
  assert_eq(combined.checked_events, 5)
  assert_eq(combined.matched_steps, 5)
}

///|
test "modbus query fixture validates protocol-less query contract path" {
  let trace = @modbus.modbus_query_trace_fixture(unit_id=2)
  let registry = @modbus.modbus_register_contracts(unit_id=2)
  let object_report = @isocontract.ObjectMonitor::new(registry~).check_trace(
    trace,
  )
  assert_true(object_report.passes())
  assert_eq(object_report.checked_events, 1)
}

///|
test "modbus register profile report stays local and eventless" {
  let report = @modbus.modbus_register_profile_report(unit_id=1)
  assert_true(report.passes())
  assert_true(report.eventless_lifecycle)
  assert_true(!report.live_device_evidence)
  assert_eq(report.object_count, 6)
  assert_eq(report.binding_count, 6)
  assert_eq(report.checked_events, 5)
  assert_eq(report.matched_steps, 5)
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
