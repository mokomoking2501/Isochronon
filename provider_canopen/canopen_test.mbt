///|
test "canopen default cob ids and nmt codes match local reference constants" {
  assert_eq(@provider_canopen.canopen_nmt_cob_id, 0x000)
  assert_eq(@provider_canopen.canopen_tpdo1_cob_id(node_id=1), 0x181)
  assert_eq(@provider_canopen.canopen_rpdo1_cob_id(node_id=1), 0x201)
  assert_eq(@provider_canopen.canopen_sdo_upload_cob_id(node_id=1), 0x581)
  assert_eq(@provider_canopen.canopen_sdo_download_cob_id(node_id=1), 0x601)
  assert_eq(@provider_canopen.canopen_heartbeat_cob_id(node_id=1), 0x701)
  assert_eq(@provider_canopen.EnterOperational.code(), 1)
  assert_eq(@provider_canopen.EnterPreOperational.code(), 128)
  assert_eq(@provider_canopen.Operational.code(), 5)
  assert_eq(@provider_canopen.PreOperational.code(), 127)
}

///|
test "canopen cia402 assets cover canonical profile objects" {
  let assets = @provider_canopen.canopen_cia402_assets(node_id=2)
  assert_eq(assets.length(), 6)
  assert_eq(assets[0].object_id, "axis.controlword")
  assert_eq(assets[0].index, @profile_cia402.cia402_controlword_index)
  assert_eq(assets[0].cob_id, 0x202)
  assert_eq(assets[1].index, @profile_cia402.cia402_statusword_index)
  assert_eq(assets[1].cob_id, 0x182)
  assert_eq(assets[2].channel, "sdo-download")
  assert_eq(assets[2].cob_id, 0x602)
  assert_eq(assets[3].index, @profile_cia402.cia402_target_position_index)
  assert_eq(assets[4].index, @profile_cia402.cia402_actual_position_index)
  assert_eq(assets[5].channel, "sdo-upload")
  assert_eq(assets[5].cob_id, 0x582)
}

///|
test "canopen cia402 contracts reuse profile semantics with different bindings" {
  let coe = @profile_cia402.cia402_object_contracts()
  let canopen = @provider_canopen.canopen_cia402_contracts(node_id=1)
  assert_eq(canopen.contract_count(), coe.contract_count())
  assert_true(canopen.contracts() == coe.contracts())
  let bindings = @provider_canopen.canopen_cia402_bindings(node_id=1)
  assert_eq(bindings.length(), 6)
  assert_eq(bindings[0].medium_id(), @provider_canopen.canopen_medium_id())
  assert_eq(bindings[0].address(), "rpdo1:index=24640:subindex=0")
  assert_eq(bindings[2].address(), "sdo-download:index=24672:subindex=0")
  assert_eq(bindings[0].provider_id(), "provider.canopen")
}

///|
test "canopen cia402 fixture carries nmt sdo pdo and passes conformance" {
  let trace = @provider_canopen.canopen_cia402_trace_fixture(node_id=1)
  assert_eq(trace.event_count(), 10)
  assert_eq(trace.events()[0].detail(), "canopen.nmt.enter_operational")
  assert_eq(trace.events()[9].detail(), "canopen.heartbeat.operational")
  assert_true(trace_has_label(trace, "cia402.mode.write"))
  assert_true(trace_has_label(trace, "cia402.target_position.write"))
  assert_true(trace_has_label(trace, "cia402.actual_position.read"))
  let combined = @provider_canopen.canopen_cia402_conformance_verdict(node_id=1)
  assert_true(combined.passes())
  assert_eq(combined.checked_object_fact_count(), 8)
  assert_eq(combined.matched_interaction_count(), 8)
  assert_eq(combined.violations().length(), 0)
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
