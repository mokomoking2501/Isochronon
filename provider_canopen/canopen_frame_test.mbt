///|
test "canopen frame envelope keeps standard data frame shape" {
  let rpdo = @provider_canopen.canopen_rpdo1_frame_fixture(node_id=2)
  assert_eq(rpdo.frame.envelope.cob_id, 0x202)
  assert_eq(rpdo.frame.envelope.dlc, 8)
  assert_true(!rpdo.frame.envelope.rtr)
  assert_true(!rpdo.frame.envelope.extended)
  assert_true(rpdo.frame.valid())
  let invalid = @provider_canopen.CanopenFrameEnvelope::make(
    cob_id=0x800,
    node_id=2,
    dlc=9,
    kind=@provider_canopen.Rpdo1Frame,
    payload_digest=1,
  )
  assert_true(!invalid.valid_standard_data_frame())
}

///|
test "canopen expedited sdo fixtures carry download and upload cob ids" {
  let download = @provider_canopen.canopen_sdo_expedited_download_fixture(
    node_id=1,
  )
  let upload = @provider_canopen.canopen_sdo_expedited_upload_fixture(node_id=1)
  assert_true(download.valid())
  assert_true(upload.valid())
  assert_eq(download.frame.envelope.cob_id, 0x601)
  assert_eq(upload.frame.envelope.cob_id, 0x581)
  assert_eq(download.command_specifier, 0x23)
  assert_eq(upload.command_specifier, 0x43)
  guard download.frame.object_index is Some(download_index) else {
    fail("expected download object index")
  }
  guard upload.frame.object_index is Some(upload_index) else {
    fail("expected upload object index")
  }
  assert_eq(download_index, @profile_cia402.cia402_mode_of_operation_index)
  assert_eq(upload_index, @profile_cia402.cia402_fault_index)
}

///|
test "canopen pdo fixtures expose mapped cia402 objects" {
  let rpdo = @provider_canopen.canopen_rpdo1_frame_fixture(node_id=1)
  let tpdo = @provider_canopen.canopen_tpdo1_frame_fixture(node_id=1)
  assert_true(rpdo.valid())
  assert_true(tpdo.valid())
  assert_eq(rpdo.channel, "rpdo1")
  assert_eq(tpdo.channel, "tpdo1")
  assert_true(rpdo.direction == @trace.TxDirection)
  assert_true(tpdo.direction == @trace.RxDirection)
  assert_eq(rpdo.mapped_objects.length(), 2)
  assert_eq(tpdo.mapped_objects.length(), 2)
  assert_eq(rpdo.mapped_objects[0], "axis.controlword")
  assert_eq(tpdo.mapped_objects[1], "axis.actual_position")
}

///|
test "canopen arbitration and error state skeletons are deterministic" {
  let arbitration = @provider_canopen.canopen_arbitration_sample_fixture(
    node_id=1,
  )
  assert_true(arbitration.passes())
  assert_eq(arbitration.winner.envelope.cob_id, 0x181)
  assert_eq(arbitration.loser.envelope.cob_id, 0x201)
  let active : @provider_canopen.CanopenErrorCounters = {
    tx_error_count: 0,
    rx_error_count: 0,
  }
  let passive : @provider_canopen.CanopenErrorCounters = {
    tx_error_count: 127,
    rx_error_count: 128,
  }
  let bus_off : @provider_canopen.CanopenErrorCounters = {
    tx_error_count: 256,
    rx_error_count: 0,
  }
  assert_true(active.state() == @provider_canopen.ErrorActive)
  assert_true(passive.state() == @provider_canopen.ErrorPassive)
  assert_true(bus_off.state() == @provider_canopen.BusOff)
  assert_true(@provider_canopen.canopen_error_state_sample_fixture().passes())
}

///|
test "canopen frame medium trace replays and preserves cia402 monitors" {
  let trace = @provider_canopen.canopen_frame_medium_trace_fixture(
    node_id=1,
    seed=401,
  )
  assert_eq(trace.event_count(), 16)
  assert_true(
    canopen_frame_trace_has_label(trace, "canopen.frame.sdo.download.expedited"),
  )
  assert_true(
    canopen_frame_trace_has_label(trace, "canopen.frame.sdo.upload.expedited"),
  )
  assert_true(canopen_frame_trace_has_label(trace, "canopen.frame.rpdo1.tx"))
  assert_true(canopen_frame_trace_has_label(trace, "canopen.frame.tpdo1.rx"))
  assert_true(
    canopen_frame_trace_has_label(trace, "canopen.arbitration.winner.tpdo1"),
  )
  assert_true(
    canopen_frame_trace_has_label(trace, "canopen.error_state.error_passive"),
  )
  assert_true(@trace.TraceChecker::new(trace).passes())
  let verdict = try! @adapter.check_trace(
    contracts=@provider_canopen.canopen_cia402_contracts(node_id=1),
    protocol=@provider_canopen.canopen_cia402_protocol(),
    bindings=@provider_canopen.canopen_cia402_bindings(node_id=1),
    trace~,
  )
  assert_true(verdict.passes())
  assert_eq(verdict.checked_object_fact_count(), 8)
  assert_eq(verdict.matched_interaction_count(), 8)
  let left = trace.digest().to_hex()
  let right = @provider_canopen.canopen_frame_medium_trace_fixture(
      node_id=1,
      seed=401,
    )
    .digest()
    .to_hex()
  assert_true(left == right)
}

///|
test "canopen frame medium report passes without live can evidence" {
  let report = @provider_canopen.canopen_frame_medium_report(
    node_id=1,
    seed=402,
  )
  assert_true(report.passes())
  assert_true(report.sdo_expedited_valid)
  assert_true(report.pdo_frames_valid)
  assert_true(report.arbitration_valid)
  assert_true(report.error_state_valid)
  assert_eq(report.trace_event_count, 16)
  assert_eq(report.replay_count, report.trace_event_count)
  assert_eq(report.checked_object_facts, 8)
  assert_eq(report.matched_interactions, 8)
  assert_true(!report.live_can_evidence)
}

///|
fn canopen_frame_trace_has_label(
  trace : @trace.RunTraceArtifact,
  label : String,
) -> Bool {
  let mut found = false
  for event in trace.events() {
    if event.detail() == label {
      found = true
    }
  }
  found
}
