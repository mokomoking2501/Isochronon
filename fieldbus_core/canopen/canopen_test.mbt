///|
test "canopen default cob ids and nmt codes match local reference constants" {
  assert_eq(@canopen.canopen_nmt_cob_id, 0x000)
  assert_eq(@canopen.canopen_tpdo1_cob_id(node_id=1), 0x181)
  assert_eq(@canopen.canopen_rpdo1_cob_id(node_id=1), 0x201)
  assert_eq(@canopen.canopen_sdo_upload_cob_id(node_id=1), 0x581)
  assert_eq(@canopen.canopen_sdo_download_cob_id(node_id=1), 0x601)
  assert_eq(@canopen.canopen_heartbeat_cob_id(node_id=1), 0x701)
  assert_eq(@canopen.EnterOperational.code(), 1)
  assert_eq(@canopen.EnterPreOperational.code(), 128)
  assert_eq(@canopen.Operational.code(), 5)
  assert_eq(@canopen.PreOperational.code(), 127)
}

///|
test "canopen cia402 assets cover canonical profile objects" {
  let assets = @canopen.canopen_cia402_assets(node_id=2)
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
  let canopen = @canopen.canopen_cia402_contracts(node_id=1)
  assert_true(canopen.lint().passes())
  assert_eq(canopen.objects.length(), coe.objects.length())
  for index in 0..<coe.objects.length() {
    let expected = coe.objects[index]
    let actual = canopen.objects[index]
    assert_eq(actual.id, expected.id)
    assert_true(actual.kind == expected.kind)
    assert_true(actual.schema == expected.schema)
    assert_true(actual.timing == expected.timing)
    assert_true(actual.safety == expected.safety)
    assert_eq(actual.bindings.length(), 1)
    assert_eq(actual.bindings[0].medium_id, @canopen.canopen_medium_id())
    assert_eq(actual.bindings[0].object_id, expected.bindings[0].object_id)
    assert_eq(actual.bindings[0].label, expected.bindings[0].label)
  }
  assert_true(canopen.objects[0].bindings[0].kind == @isocontract.CanopenPdo)
  assert_true(canopen.objects[2].bindings[0].kind == @isocontract.CanopenSdo)
  assert_true(
    canopen.objects[0].bindings[0].kind != coe.objects[0].bindings[0].kind,
  )
}

///|
test "canopen cia402 fixture carries nmt sdo pdo and passes monitors" {
  let trace = @canopen.canopen_cia402_trace_fixture(node_id=1)
  assert_eq(trace.event_count(), 10)
  assert_eq(trace.events()[0].detail(), "canopen.nmt.enter_operational")
  assert_eq(trace.events()[9].detail(), "canopen.heartbeat.operational")
  assert_true(trace_has_label(trace, "cia402.mode.write"))
  assert_true(trace_has_label(trace, "cia402.target_position.write"))
  assert_true(trace_has_label(trace, "cia402.actual_position.read"))
  let registry = @canopen.canopen_cia402_contracts(node_id=1)
  let object_report = @isocontract.ObjectMonitor::new(registry~).check_trace(
    trace,
  )
  assert_true(object_report.passes())
  assert_eq(object_report.checked_events, 8)
  let projection = @canopen.canopen_cia402_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let protocol_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(trace)
  assert_true(protocol_report.passes())
  assert_eq(protocol_report.matched_steps, 8)
  let combined = @canopen.canopen_cia402_observer_report(node_id=1)
  assert_true(combined.passes())
  assert_eq(combined.checked_events, 8)
  assert_eq(combined.matched_steps, 8)
  assert_true(combined.first_failure is None)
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
