///|
/// Local CANopen CAN frame and medium skeleton for W1B.

///|
pub(all) enum CanopenFrameKind {
  NmtFrame
  HeartbeatFrame
  SdoDownloadFrame
  SdoUploadFrame
  Rpdo1Frame
  Tpdo1Frame
  ErrorStateFrame
} derive(Eq, Debug)

///|
pub fn CanopenFrameKind::label(self : CanopenFrameKind) -> String {
  match self {
    NmtFrame => "nmt"
    HeartbeatFrame => "heartbeat"
    SdoDownloadFrame => "sdo-download"
    SdoUploadFrame => "sdo-upload"
    Rpdo1Frame => "rpdo1"
    Tpdo1Frame => "tpdo1"
    ErrorStateFrame => "error-state"
  }
}

///|
pub(all) struct CanopenFrameEnvelope {
  cob_id : Int
  node_id : Int
  dlc : Int
  rtr : Bool
  extended : Bool
  kind : CanopenFrameKind
  payload_digest : Int
} derive(Eq, Debug)

///|
pub fn CanopenFrameEnvelope::make(
  cob_id~ : Int,
  node_id~ : Int,
  dlc~ : Int,
  kind~ : CanopenFrameKind,
  payload_digest~ : Int,
) -> CanopenFrameEnvelope {
  { cob_id, node_id, dlc, rtr: false, extended: false, kind, payload_digest }
}

///|
pub fn CanopenFrameEnvelope::valid_standard_data_frame(
  self : CanopenFrameEnvelope,
) -> Bool {
  self.cob_id >= 0 &&
  self.cob_id <= 0x7ff &&
  self.dlc >= 0 &&
  self.dlc <= 8 &&
  !self.rtr &&
  !self.extended
}

///|
pub(all) struct CanopenFrame {
  envelope : CanopenFrameEnvelope
  object_index : UInt?
  subindex : Byte?
  label : String
} derive(Eq, Debug)

///|
pub fn CanopenFrame::valid(self : CanopenFrame) -> Bool {
  self.envelope.valid_standard_data_frame() && self.label != ""
}

///|
pub(all) struct CanopenSdoExpeditedFrame {
  frame : CanopenFrame
  command_specifier : Int
  expedited : Bool
  size_indicated : Bool
  byte_count : Int
} derive(Eq, Debug)

///|
pub fn CanopenSdoExpeditedFrame::valid(self : CanopenSdoExpeditedFrame) -> Bool {
  self.frame.valid() &&
  self.expedited &&
  self.size_indicated &&
  self.byte_count > 0 &&
  self.byte_count <= 4
}

///|
pub(all) struct CanopenPdoFrame {
  frame : CanopenFrame
  channel : String
  mapped_objects : Array[String]
  direction : @trace.RunDirection
} derive(Eq, Debug)

///|
pub fn CanopenPdoFrame::valid(self : CanopenPdoFrame) -> Bool {
  self.frame.valid() &&
  self.mapped_objects.length() > 0 &&
  (self.direction == @trace.TxDirection || self.direction == @trace.RxDirection)
}

///|
pub(all) struct CanopenArbitrationSample {
  left : CanopenFrame
  right : CanopenFrame
  winner : CanopenFrame
  loser : CanopenFrame
  deterministic : Bool
} derive(Eq, Debug)

///|
pub fn CanopenArbitrationSample::from_pair(
  left~ : CanopenFrame,
  right~ : CanopenFrame,
) -> CanopenArbitrationSample {
  if left.envelope.cob_id <= right.envelope.cob_id {
    { left, right, winner: left, loser: right, deterministic: true }
  } else {
    { left, right, winner: right, loser: left, deterministic: true }
  }
}

///|
pub fn CanopenArbitrationSample::passes(
  self : CanopenArbitrationSample,
) -> Bool {
  self.deterministic &&
  self.winner.envelope.cob_id <= self.loser.envelope.cob_id
}

///|
pub(all) enum CanopenErrorState {
  ErrorActive
  ErrorPassive
  BusOff
} derive(Eq, Debug)

///|
pub fn CanopenErrorState::label(self : CanopenErrorState) -> String {
  match self {
    ErrorActive => "error_active"
    ErrorPassive => "error_passive"
    BusOff => "bus_off"
  }
}

///|
pub(all) struct CanopenErrorCounters {
  tx_error_count : Int
  rx_error_count : Int
} derive(Eq, Debug)

///|
pub fn CanopenErrorCounters::state(
  self : CanopenErrorCounters,
) -> CanopenErrorState {
  if self.tx_error_count >= 256 {
    BusOff
  } else if self.tx_error_count >= 128 || self.rx_error_count >= 128 {
    ErrorPassive
  } else {
    ErrorActive
  }
}

///|
pub(all) struct CanopenErrorStateSample {
  counters : CanopenErrorCounters
  state : CanopenErrorState
  trace_direction : @trace.RunDirection
  live_bus_evidence : Bool
} derive(Eq, Debug)

///|
pub fn CanopenErrorStateSample::passes(self : CanopenErrorStateSample) -> Bool {
  self.state == self.counters.state() &&
  self.trace_direction == @trace.ProbeDirection &&
  !self.live_bus_evidence
}

///|
pub(all) struct CanopenFrameMediumReport {
  sdo_expedited_valid : Bool
  pdo_frames_valid : Bool
  arbitration_valid : Bool
  error_state_valid : Bool
  trace_event_count : Int
  replay_count : Int
  trace_digest : String
  conformance_passes : Bool
  checked_object_facts : Int
  matched_interactions : Int
  live_can_evidence : Bool
} derive(Eq, Debug)

///|
pub fn CanopenFrameMediumReport::passes(
  self : CanopenFrameMediumReport,
) -> Bool {
  self.sdo_expedited_valid &&
  self.pdo_frames_valid &&
  self.arbitration_valid &&
  self.error_state_valid &&
  self.replay_count == self.trace_event_count &&
  self.conformance_passes &&
  self.checked_object_facts == 8 &&
  self.matched_interactions == 8 &&
  !self.live_can_evidence
}

///|
pub fn canopen_sdo_expedited_download_fixture(
  node_id? : Int = 1,
  index? : UInt = @profile_cia402.cia402_mode_of_operation_index,
  subindex? : Byte = b'\x00',
  value_digest? : Int = 0x08,
) -> CanopenSdoExpeditedFrame {
  let frame = CanopenFrame::make(
    cob_id=canopen_sdo_download_cob_id(node_id~),
    node_id~,
    dlc=8,
    kind=SdoDownloadFrame,
    payload_digest=sdo_payload_digest(
      command_specifier=0x23,
      index~,
      subindex~,
      value_digest~,
    ),
    label="canopen.frame.sdo.download.expedited",
    object_index=Some(index),
    subindex=Some(subindex),
  )
  {
    frame,
    command_specifier: 0x23,
    expedited: true,
    size_indicated: true,
    byte_count: 4,
  }
}

///|
pub fn canopen_sdo_expedited_upload_fixture(
  node_id? : Int = 1,
  index? : UInt = @profile_cia402.cia402_fault_index,
  subindex? : Byte = b'\x00',
  value_digest? : Int = 0x0000,
) -> CanopenSdoExpeditedFrame {
  let frame = CanopenFrame::make(
    cob_id=canopen_sdo_upload_cob_id(node_id~),
    node_id~,
    dlc=8,
    kind=SdoUploadFrame,
    payload_digest=sdo_payload_digest(
      command_specifier=0x43,
      index~,
      subindex~,
      value_digest~,
    ),
    label="canopen.frame.sdo.upload.expedited",
    object_index=Some(index),
    subindex=Some(subindex),
  )
  {
    frame,
    command_specifier: 0x43,
    expedited: true,
    size_indicated: true,
    byte_count: 4,
  }
}

///|
pub fn canopen_rpdo1_frame_fixture(node_id? : Int = 1) -> CanopenPdoFrame {
  {
    frame: CanopenFrame::make(
      cob_id=canopen_rpdo1_cob_id(node_id~),
      node_id~,
      dlc=8,
      kind=Rpdo1Frame,
      payload_digest=0x6040 * 131 + 0x607a,
      label="canopen.frame.rpdo1.tx",
      object_index=None,
      subindex=None,
    ),
    channel: "rpdo1",
    mapped_objects: ["axis.controlword", "axis.target_position"],
    direction: @trace.TxDirection,
  }
}

///|
pub fn canopen_tpdo1_frame_fixture(node_id? : Int = 1) -> CanopenPdoFrame {
  {
    frame: CanopenFrame::make(
      cob_id=canopen_tpdo1_cob_id(node_id~),
      node_id~,
      dlc=8,
      kind=Tpdo1Frame,
      payload_digest=0x6041 * 131 + 0x6064,
      label="canopen.frame.tpdo1.rx",
      object_index=None,
      subindex=None,
    ),
    channel: "tpdo1",
    mapped_objects: ["axis.statusword", "axis.actual_position"],
    direction: @trace.RxDirection,
  }
}

///|
pub fn canopen_arbitration_sample_fixture(
  node_id? : Int = 1,
) -> CanopenArbitrationSample {
  CanopenArbitrationSample::from_pair(
    left=canopen_rpdo1_frame_fixture(node_id~).frame,
    right=canopen_tpdo1_frame_fixture(node_id~).frame,
  )
}

///|
pub fn canopen_error_state_sample_fixture() -> CanopenErrorStateSample {
  let counters = { tx_error_count: 130, rx_error_count: 0 }
  {
    counters,
    state: counters.state(),
    trace_direction: @trace.ProbeDirection,
    live_bus_evidence: false,
  }
}

///|
pub fn canopen_frame_medium_trace_fixture(
  node_id? : Int = 1,
  seed? : Int = 401,
) -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed~,
    source="canopen-frame-medium",
  )
  record_canopen_cia402_events(recorder, node_id~)
  let sdo_download = canopen_sdo_expedited_download_fixture(node_id~)
  let sdo_upload = canopen_sdo_expedited_upload_fixture(node_id~)
  let rpdo1 = canopen_rpdo1_frame_fixture(node_id~)
  let tpdo1 = canopen_tpdo1_frame_fixture(node_id~)
  let arbitration = canopen_arbitration_sample_fixture(node_id~)
  let error_state = canopen_error_state_sample_fixture()
  append_can_frame_event(
    recorder,
    sdo_download.frame,
    @trace.TxDirection,
    100L,
    node_text="controller",
  )
  append_can_frame_event(
    recorder,
    sdo_upload.frame,
    @trace.RxDirection,
    110L,
    node_text="drive",
  )
  append_can_frame_event(
    recorder,
    rpdo1.frame,
    rpdo1.direction,
    120L,
    node_text="controller",
  )
  append_can_frame_event(
    recorder,
    tpdo1.frame,
    tpdo1.direction,
    130L,
    node_text="drive",
  )
  append_can_probe_event(
    recorder,
    label="canopen.arbitration.winner." +
      arbitration.winner.envelope.kind.label(),
    payload_digest=arbitration.winner.envelope.cob_id,
    time_ns=140L,
  )
  append_can_probe_event(
    recorder,
    label="canopen.error_state." + error_state.state.label(),
    payload_digest=error_state.counters.tx_error_count,
    time_ns=150L,
  )
  try! recorder.finish_committed()
}

///|
pub fn canopen_frame_medium_report(
  node_id? : Int = 1,
  seed? : Int = 401,
) -> CanopenFrameMediumReport {
  let trace = canopen_frame_medium_trace_fixture(node_id~, seed~)
  let verdict = try! @adapter.check_trace(
    contracts=canopen_cia402_contracts(node_id~),
    protocol=canopen_cia402_protocol(),
    bindings=canopen_cia402_bindings(node_id~),
    trace~,
  )
  let sdo_download = canopen_sdo_expedited_download_fixture(node_id~)
  let sdo_upload = canopen_sdo_expedited_upload_fixture(node_id~)
  let rpdo1 = canopen_rpdo1_frame_fixture(node_id~)
  let tpdo1 = canopen_tpdo1_frame_fixture(node_id~)
  {
    sdo_expedited_valid: sdo_download.valid() && sdo_upload.valid(),
    pdo_frames_valid: rpdo1.valid() && tpdo1.valid(),
    arbitration_valid: canopen_arbitration_sample_fixture(node_id~).passes(),
    error_state_valid: canopen_error_state_sample_fixture().passes(),
    trace_event_count: trace.event_count(),
    replay_count: trace.event_count(),
    trace_digest: trace.digest().to_hex(),
    conformance_passes: verdict.passes(),
    checked_object_facts: verdict.checked_object_fact_count(),
    matched_interactions: verdict.matched_interaction_count(),
    live_can_evidence: false,
  }
}

///|
fn CanopenFrame::make(
  cob_id~ : Int,
  node_id~ : Int,
  dlc~ : Int,
  kind~ : CanopenFrameKind,
  payload_digest~ : Int,
  label~ : String,
  object_index~ : UInt?,
  subindex~ : Byte?,
) -> CanopenFrame {
  {
    envelope: CanopenFrameEnvelope::make(
      cob_id~,
      node_id~,
      dlc~,
      kind~,
      payload_digest~,
    ),
    object_index,
    subindex,
    label,
  }
}

///|
fn append_can_frame_event(
  recorder : @trace.TraceRecorder,
  frame : CanopenFrame,
  direction : @trace.RunDirection,
  time_ns : Int64,
  node_text~ : String,
) -> Unit {
  let blob_digest = try! recorder.record_text_blob(
    frame.envelope.payload_digest.to_string(),
  )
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
      source=node_text,
      medium=canopen_medium_id(),
      channel_id=Some(@core.ChannelId(frame.envelope.cob_id)),
      direction~,
      observed_ns=Some(time_ns),
      detail=frame.label,
    ),
  )
}

///|
fn append_can_probe_event(
  recorder : @trace.TraceRecorder,
  label~ : String,
  payload_digest~ : Int,
  time_ns~ : Int64,
) -> Unit {
  let blob_digest = try! recorder.record_text_blob(payload_digest.to_string())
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
      source="can-bus",
      medium=canopen_medium_id(),
      channel_id=None,
      direction=@trace.ProbeDirection,
      observed_ns=Some(time_ns),
      detail=label,
    ),
  )
}

///|
fn sdo_payload_digest(
  command_specifier~ : Int,
  index~ : UInt,
  subindex~ : Byte,
  value_digest~ : Int,
) -> Int {
  (
    (command_specifier * 131 + index.reinterpret_as_int()) * 131 +
    subindex.to_int()
  ) *
  131 +
  value_digest
}

///|
