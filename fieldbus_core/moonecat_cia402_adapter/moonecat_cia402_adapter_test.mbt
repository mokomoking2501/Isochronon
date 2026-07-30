///|
test "moonecat cia402 assets cover canonical profile objects" {
  let assets = @moonecat_cia402_adapter.moonecat_cia402_assets()
  assert_eq(assets.length(), 6)
  assert_eq(assets[0].object_id, "axis.controlword")
  assert_eq(assets[0].index, @profile_cia402.cia402_controlword_index)
  assert_eq(assets[1].index, @profile_cia402.cia402_statusword_index)
  assert_eq(assets[2].index, @profile_cia402.cia402_mode_of_operation_index)
  assert_eq(assets[3].index, @profile_cia402.cia402_target_position_index)
  assert_eq(assets[4].index, @profile_cia402.cia402_actual_position_index)
  assert_eq(assets[5].index, @profile_cia402.cia402_fault_index)
  assert_eq(assets[5].channel, "profile-event")
  assert_true(assets[5].behavior.contains("does not currently expose 0x603F"))
}

///|
test "moonecat cia402 bindings reuse profile canonical bindings" {
  let bindings = @moonecat_cia402_adapter.moonecat_cia402_bindings()
  let expected = @profile_cia402.cia402_coe_bindings()
  assert_eq(bindings.length(), expected.length())
  for index in 0..<expected.length() {
    assert_true(bindings[index] == expected[index])
  }
}

///|
test "moonecat cia402 fixture passes object protocol and observer monitors" {
  let trace = @moonecat_cia402_adapter.moonecat_cia402_trace_fixture()
  assert_eq(trace.event_count(), 8)
  let registry = @moonecat_cia402_adapter.moonecat_cia402_contracts()
  let object_report = @isocontract.ObjectMonitor::new(registry~).check_trace(
    trace,
  )
  assert_true(object_report.passes())
  assert_eq(object_report.checked_events, 8)
  let projection = @moonecat_cia402_adapter.moonecat_cia402_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let protocol_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(trace)
  assert_true(protocol_report.passes())
  assert_eq(protocol_report.matched_steps, 8)
  let combined = @moonecat_cia402_adapter.moonecat_cia402_observer_report()
  assert_true(combined.passes())
  assert_eq(combined.checked_events, 8)
  assert_eq(combined.matched_steps, 8)
  assert_true(combined.first_failure is None)
}
