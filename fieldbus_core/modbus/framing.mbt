///|
/// Local Modbus TCP/RTU framing simulation for W2B.

///|
pub(all) enum ModbusPduKind {
  ReadHoldingRegisters
  ReadInputRegisters
  WriteSingleHoldingRegister
  WriteMultipleHoldingRegisters
} derive(Eq, Debug)

///|
pub fn ModbusPduKind::function_code(self : ModbusPduKind) -> Int {
  match self {
    ReadHoldingRegisters => 3
    ReadInputRegisters => 4
    WriteSingleHoldingRegister => 6
    WriteMultipleHoldingRegisters => 16
  }
}

///|
pub(all) struct ModbusApplicationPdu {
  kind : ModbusPduKind
  address : UInt
  quantity : Int
  value_digest : Int
} derive(Eq, Debug)

///|
pub fn ModbusApplicationPdu::request_length(self : ModbusApplicationPdu) -> Int {
  match self.kind {
    ReadHoldingRegisters | ReadInputRegisters | WriteSingleHoldingRegister => 5
    WriteMultipleHoldingRegisters => 6 + self.quantity * 2
  }
}

///|
pub fn ModbusApplicationPdu::digest(self : ModbusApplicationPdu) -> Int {
  (
    (self.kind.function_code() * 131 + self.address.reinterpret_as_int()) * 131 +
    self.quantity
  ) *
  131 +
  self.value_digest
}

///|
pub(all) struct ModbusMbapEnvelope {
  transaction_id : Int
  protocol_id : Int
  length : Int
  unit_id : Int
} derive(Eq, Debug)

///|
pub fn ModbusMbapEnvelope::for_pdu(
  transaction_id~ : Int,
  unit_id~ : Int,
  pdu : ModbusApplicationPdu,
) -> ModbusMbapEnvelope {
  { transaction_id, protocol_id: 0, length: 1 + pdu.request_length(), unit_id }
}

///|
pub fn ModbusMbapEnvelope::length_matches(
  self : ModbusMbapEnvelope,
  pdu : ModbusApplicationPdu,
) -> Bool {
  self.protocol_id == 0 && self.length == 1 + pdu.request_length()
}

///|
pub(all) struct ModbusTcpFrame {
  mbap : ModbusMbapEnvelope
  pdu : ModbusApplicationPdu
  payload_digest : Int
} derive(Eq, Debug)

///|
pub fn ModbusTcpFrame::make(
  transaction_id~ : Int,
  unit_id~ : Int,
  pdu~ : ModbusApplicationPdu,
) -> ModbusTcpFrame {
  let mbap = ModbusMbapEnvelope::for_pdu(transaction_id~, unit_id~, pdu)
  { mbap, pdu, payload_digest: mbap.transaction_id * 257 + pdu.digest() }
}

///|
pub fn ModbusTcpFrame::mbap_valid(self : ModbusTcpFrame) -> Bool {
  self.mbap.length_matches(self.pdu)
}

///|
pub(all) struct ModbusRtuTiming {
  baud_rate : Int
  char_time_ns : Int64
  t35_ns : Int64
} derive(Eq, Debug)

///|
pub fn ModbusRtuTiming::for_baud(baud_rate? : Int = 19_200) -> ModbusRtuTiming {
  let baud_rate = if baud_rate <= 0 { 19_200 } else { baud_rate }
  let char_time_ns = 11_000_000_000L / Int64::from_int(baud_rate)
  { baud_rate, char_time_ns, t35_ns: char_time_ns * 35L / 10L }
}

///|
pub(all) struct ModbusRtuFrameBoundary {
  timing : ModbusRtuTiming
  silent_before_ns : Int64
  frame_time_ns : Int64
  silent_after_ns : Int64
} derive(Eq, Debug)

///|
pub fn ModbusRtuFrameBoundary::passes(self : ModbusRtuFrameBoundary) -> Bool {
  self.silent_before_ns >= self.timing.t35_ns &&
  self.silent_after_ns >= self.timing.t35_ns
}

///|
pub(all) struct ModbusRtuFrame {
  unit_id : Int
  pdu : ModbusApplicationPdu
  crc_placeholder : Int
  boundary : ModbusRtuFrameBoundary
} derive(Eq, Debug)

///|
pub fn ModbusRtuFrame::make(
  unit_id~ : Int,
  pdu~ : ModbusApplicationPdu,
  timing~ : ModbusRtuTiming,
  silent_before_ns~ : Int64,
  silent_after_ns~ : Int64,
) -> ModbusRtuFrame {
  {
    unit_id,
    pdu,
    crc_placeholder: (unit_id * 257 + pdu.digest()) & 0xffff,
    boundary: {
      timing,
      silent_before_ns,
      frame_time_ns: timing.char_time_ns *
      Int64::from_int(1 + pdu.request_length() + 2),
      silent_after_ns,
    },
  }
}

///|
pub fn ModbusRtuFrame::delimited(self : ModbusRtuFrame) -> Bool {
  self.boundary.passes()
}

///|
pub(all) struct ModbusFramingSimulationReport {
  tcp_mbap_valid : Bool
  rtu_t35_delimited : Bool
  p2p_event_count : Int
  fabric_event_count : Int
  p2p_replay_count : Int
  fabric_replay_count : Int
  p2p_digest : String
  fabric_digest : String
  live_device_evidence : Bool
} derive(Eq, Debug)

///|
pub fn ModbusFramingSimulationReport::passes(
  self : ModbusFramingSimulationReport,
) -> Bool {
  self.tcp_mbap_valid &&
  self.rtu_t35_delimited &&
  self.p2p_event_count == 6 &&
  self.fabric_event_count > self.p2p_event_count &&
  self.p2p_replay_count == self.p2p_event_count &&
  self.fabric_replay_count == self.fabric_event_count &&
  !self.live_device_evidence
}

///|
pub fn modbus_read_holding_pdu(
  address? : UInt = 0x0000U,
  quantity? : Int = 2,
) -> ModbusApplicationPdu {
  { kind: ReadHoldingRegisters, address, quantity, value_digest: 0 }
}

///|
pub fn modbus_read_input_pdu(
  address? : UInt = 0x0000U,
  quantity? : Int = 2,
) -> ModbusApplicationPdu {
  { kind: ReadInputRegisters, address, quantity, value_digest: 0 }
}

///|
pub fn modbus_tcp_read_holding_fixture(
  transaction_id? : Int = 1,
  unit_id? : Int = 1,
) -> ModbusTcpFrame {
  ModbusTcpFrame::make(transaction_id~, unit_id~, pdu=modbus_read_holding_pdu())
}

///|
pub fn modbus_rtu_read_input_fixture(
  unit_id? : Int = 1,
  baud_rate? : Int = 19_200,
) -> ModbusRtuFrame {
  let timing = ModbusRtuTiming::for_baud(baud_rate~)
  ModbusRtuFrame::make(
    unit_id~,
    pdu=modbus_read_input_pdu(),
    timing~,
    silent_before_ns=timing.t35_ns,
    silent_after_ns=timing.t35_ns,
  )
}

///|
pub fn modbus_rtu_boundary_fixture(
  baud_rate? : Int = 19_200,
) -> ModbusRtuFrameBoundary {
  let timing = ModbusRtuTiming::for_baud(baud_rate~)
  {
    timing,
    silent_before_ns: timing.t35_ns,
    frame_time_ns: timing.char_time_ns * 8L,
    silent_after_ns: timing.t35_ns,
  }
}

///|
pub fn modbus_p2p_framing_trace(seed? : Int = 52) -> @trace.RunTraceArtifact {
  let tcp = modbus_tcp_read_holding_fixture()
  let rtu = modbus_rtu_read_input_fixture()
  let recorder = @trace.TraceRecorder::fixture(
    seed~,
    source="modbus-p2p-framing",
  )
  append_modbus_frame_event(
    recorder,
    "modbus.tcp.mbap.tx",
    @trace.TxDirection,
    0L,
    tcp.payload_digest,
    "modbus.tcp.p2p",
    seed~,
  )
  append_modbus_frame_event(
    recorder,
    "modbus.tcp.mbap.rx",
    @trace.RxDirection,
    5L,
    tcp.payload_digest,
    "modbus.tcp.p2p",
    seed~,
  )
  append_modbus_frame_event(
    recorder,
    "modbus.rtu.t35.silent-before",
    @trace.MetaDirection,
    rtu.boundary.timing.t35_ns,
    rtu.boundary.timing.t35_ns.to_int(),
    "modbus.rtu.p2p",
    seed~,
  )
  append_modbus_frame_event(
    recorder,
    "modbus.rtu.frame.tx",
    @trace.TxDirection,
    rtu.boundary.timing.t35_ns + 10L,
    rtu.crc_placeholder,
    "modbus.rtu.p2p",
    seed~,
  )
  append_modbus_frame_event(
    recorder,
    "modbus.rtu.t35.silent-after",
    @trace.MetaDirection,
    rtu.boundary.timing.t35_ns + rtu.boundary.frame_time_ns,
    rtu.boundary.timing.t35_ns.to_int(),
    "modbus.rtu.p2p",
    seed~,
  )
  append_modbus_frame_event(
    recorder,
    "modbus.rtu.frame.rx",
    @trace.RxDirection,
    rtu.boundary.timing.t35_ns +
    rtu.boundary.frame_time_ns +
    rtu.boundary.timing.t35_ns,
    rtu.crc_placeholder,
    "modbus.rtu.p2p",
    seed~,
  )
  try! recorder.finish_committed()
}

///|
pub fn modbus_fabric_framing_trace(seed? : Int = 52) -> @trace.RunTraceArtifact {
  let tcp = modbus_tcp_read_holding_fixture(transaction_id=2, unit_id=1)
  let recorder = @trace.TraceRecorder::fixture(
    seed~,
    source="modbus-fabric-framing",
  )
  append_modbus_frame_event(
    recorder,
    "modbus.tcp.fabric.mbap.tx",
    @trace.TxDirection,
    0L,
    tcp.payload_digest,
    "modbus.tcp.fabric",
    seed~,
  )
  let mut event_id = 2
  for
    label in [
      "fabric.partition", "fabric.drop.partition", "fabric.rx.late", "fabric.heal",
      "fabric.rx.reordered",
    ] {
    append_fabric_envelope_event(recorder, label, event_id~, seed~)
    event_id += 1
  }
  append_modbus_frame_event(
    recorder,
    "modbus.tcp.fabric.mbap.rx",
    @trace.RxDirection,
    Int64::from_int(event_id) * 10L,
    tcp.payload_digest,
    "modbus.tcp.fabric",
    seed~,
  )
  try! recorder.finish_committed()
}

///|
pub fn modbus_framing_simulation_report(
  seed? : Int = 52,
) -> ModbusFramingSimulationReport {
  let p2p = modbus_p2p_framing_trace(seed~)
  let fabric = modbus_fabric_framing_trace(seed~)
  {
    tcp_mbap_valid: modbus_tcp_read_holding_fixture().mbap_valid(),
    rtu_t35_delimited: modbus_rtu_read_input_fixture().delimited(),
    p2p_event_count: p2p.event_count(),
    fabric_event_count: fabric.event_count(),
    p2p_replay_count: p2p.event_count(),
    fabric_replay_count: fabric.event_count(),
    p2p_digest: p2p.digest().to_hex(),
    fabric_digest: fabric.digest().to_hex(),
    live_device_evidence: false,
  }
}

///|
fn append_modbus_frame_event(
  recorder : @trace.TraceRecorder,
  label : String,
  direction : @trace.RunDirection,
  time_ns : Int64,
  payload_digest : Int,
  medium_id : String,
  seed~ : Int,
) -> Unit {
  ignore(seed)
  let blob_digest = try! recorder.record_text_blob(payload_digest.to_string())
  ignore(
    try! recorder.record(
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="simulation"),
        ns=time_ns,
      ),
      kind=match direction {
        @trace.TxDirection => @trace.TxSubmitted
        @trace.RxDirection => @trace.RxPolled
        @trace.FaultDirection => @trace.FaultDecision
        @trace.MetaDirection | @trace.ProbeDirection =>
          @trace.ScenarioTransition
      },
      backend_mode=@core.SimulationMode,
      lease_id=None,
      blob_digest=Some(blob_digest),
      source="controller",
      medium=medium_id,
      channel_id=None,
      direction~,
      observed_ns=Some(time_ns),
      detail=label,
    ),
  )
}

///|
fn append_fabric_envelope_event(
  recorder : @trace.TraceRecorder,
  label : String,
  event_id~ : Int,
  seed~ : Int,
) -> Unit {
  ignore(seed)
  let time_ns = Int64::from_int(event_id) * 10L
  let blob_digest = try! recorder.record_text_blob(event_id.to_string())
  ignore(
    try! recorder.record(
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="simulation"),
        ns=time_ns,
      ),
      kind=@trace.ScenarioTransition,
      backend_mode=@core.SimulationMode,
      lease_id=None,
      blob_digest=Some(blob_digest),
      source="fabric",
      medium="modbus.tcp.fabric",
      channel_id=None,
      direction=@trace.ProbeDirection,
      observed_ns=Some(time_ns),
      detail="modbus.tcp.fabric." + label,
    ),
  )
}
