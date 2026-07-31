///|
test "modbus tcp mbap envelope length follows unit plus pdu length" {
  let pdu = @provider_modbus.modbus_read_holding_pdu(
    address=0x0010U,
    quantity=2,
  )
  assert_eq(pdu.kind.function_code(), 3)
  assert_eq(pdu.request_length(), 5)
  let frame = @provider_modbus.ModbusTcpFrame::make(
    transaction_id=9,
    unit_id=3,
    pdu~,
  )
  assert_eq(frame.mbap.protocol_id, 0)
  assert_eq(frame.mbap.length, 6)
  assert_eq(frame.mbap.unit_id, 3)
  assert_true(frame.mbap_valid())
}

///|
test "modbus rtu boundary models t35 silent intervals" {
  let boundary = @provider_modbus.modbus_rtu_boundary_fixture(baud_rate=19_200)
  assert_true(boundary.passes())
  assert_true(boundary.timing.t35_ns > boundary.timing.char_time_ns)
  let normalized = @provider_modbus.ModbusRtuTiming::for_baud(baud_rate=0)
  assert_eq(normalized.baud_rate, 19_200)
  let bad : @provider_modbus.ModbusRtuFrameBoundary = {
    timing: boundary.timing,
    silent_before_ns: boundary.timing.t35_ns,
    frame_time_ns: boundary.frame_time_ns,
    silent_after_ns: boundary.timing.t35_ns - 1L,
  }
  assert_true(!bad.passes())
  let frame = @provider_modbus.modbus_rtu_read_input_fixture(unit_id=1)
  assert_true(frame.delimited())
  assert_true(frame.crc_placeholder >= 0)
}

///|
test "modbus p2p framing trace is replayable and deterministic" {
  let trace = @provider_modbus.modbus_p2p_framing_trace(seed=52)
  assert_eq(trace.event_count(), 6)
  assert_true(framing_trace_has_label(trace, "modbus.tcp.mbap.tx"))
  assert_true(framing_trace_has_label(trace, "modbus.tcp.mbap.rx"))
  assert_true(framing_trace_has_label(trace, "modbus.rtu.t35.silent-before"))
  assert_true(framing_trace_has_label(trace, "modbus.rtu.frame.rx"))
  assert_true(@trace.TraceChecker::new(trace).passes())
  let left = trace.digest().to_hex()
  let right = @provider_modbus.modbus_p2p_framing_trace(seed=52)
    .digest()
    .to_hex()
  assert_true(left == right)
}

///|
test "modbus fabric framing trace carries minimal fabric envelope" {
  let trace = @provider_modbus.modbus_fabric_framing_trace(seed=53)
  assert_true(trace.event_count() > 6)
  assert_true(framing_trace_has_label(trace, "modbus.tcp.fabric.mbap.tx"))
  assert_true(framing_trace_has_label(trace, "modbus.tcp.fabric.mbap.rx"))
  assert_true(
    framing_trace_has_label(trace, "modbus.tcp.fabric.fabric.partition"),
  )
  assert_true(framing_trace_has_label(trace, "modbus.tcp.fabric.fabric.heal"))
  assert_true(
    framing_trace_has_label(trace, "modbus.tcp.fabric.fabric.rx.late"),
  )
  assert_true(no_fabric_fault_direction(trace))
}

///|
test "modbus framing simulation report passes without live evidence" {
  let report = @provider_modbus.modbus_framing_simulation_report(seed=54)
  assert_true(report.passes())
  assert_true(report.tcp_mbap_valid)
  assert_true(report.rtu_t35_delimited)
  assert_eq(report.p2p_event_count, 6)
  assert_eq(report.p2p_replay_count, report.p2p_event_count)
  assert_eq(report.fabric_replay_count, report.fabric_event_count)
  assert_true(report.p2p_digest != report.fabric_digest)
  assert_true(!report.live_device_evidence)
}

///|
fn framing_trace_has_label(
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

///|
fn no_fabric_fault_direction(trace : @trace.RunTraceArtifact) -> Bool {
  let mut ok = true
  for event in trace.events() {
    if event.medium() == "modbus.tcp.fabric" &&
      event.direction() == @trace.FaultDirection {
      ok = false
    }
  }
  ok
}
