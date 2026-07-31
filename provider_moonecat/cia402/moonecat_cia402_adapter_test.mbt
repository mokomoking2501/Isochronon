///|
test "moonecat cia402 typed descriptors cover canonical profile objects" {
  let assets = @cia402.moonecat_cia402_descriptors()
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
test "moonecat owns its cia402 transport bindings" {
  let bindings = @cia402.moonecat_cia402_bindings()
  assert_eq(bindings.length(), 6)
  assert_eq(bindings[0].provider_id(), "provider.moonecat")
  assert_eq(bindings[0].address(), "coe:0x6040:0")
}

///|
test "moonecat cia402 fixture passes unified conformance" {
  let trace = @cia402.moonecat_cia402_trace_fixture()
  assert_eq(trace.event_count(), 8)
  let verdict = @cia402.moonecat_cia402_conformance_verdict()
  assert_true(verdict.passes())
  assert_eq(verdict.checked_object_fact_count(), 8)
  assert_eq(verdict.matched_interaction_count(), 8)
  assert_eq(verdict.violations().length(), 0)
}
