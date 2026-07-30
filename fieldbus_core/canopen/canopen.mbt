///|
/// Local CANopen CiA 402 binding skeleton for W1A.

///|
pub fn package_id() -> String {
  "fieldbus_core/canopen"
}

///|
pub fn canopen_medium_id() -> String {
  "canopen"
}

///|
pub let canopen_nmt_cob_id : Int = 0x000

///|
pub let canopen_tpdo1_base_cob_id : Int = 0x180

///|
pub let canopen_rpdo1_base_cob_id : Int = 0x200

///|
pub let canopen_sdo_upload_base_cob_id : Int = 0x580

///|
pub let canopen_sdo_download_base_cob_id : Int = 0x600

///|
pub let canopen_heartbeat_base_cob_id : Int = 0x700

///|
pub fn canopen_tpdo1_cob_id(node_id~ : Int) -> Int {
  canopen_tpdo1_base_cob_id + node_id
}

///|
pub fn canopen_rpdo1_cob_id(node_id~ : Int) -> Int {
  canopen_rpdo1_base_cob_id + node_id
}

///|
pub fn canopen_sdo_upload_cob_id(node_id~ : Int) -> Int {
  canopen_sdo_upload_base_cob_id + node_id
}

///|
pub fn canopen_sdo_download_cob_id(node_id~ : Int) -> Int {
  canopen_sdo_download_base_cob_id + node_id
}

///|
pub fn canopen_heartbeat_cob_id(node_id~ : Int) -> Int {
  canopen_heartbeat_base_cob_id + node_id
}

///|
pub(all) enum CanopenNmtCommand {
  EnterOperational
  EnterStopped
  EnterPreOperational
  ResetNode
  ResetCommunication
} derive(Eq, Debug)

///|
pub fn CanopenNmtCommand::code(self : CanopenNmtCommand) -> Int {
  match self {
    EnterOperational => 1
    EnterStopped => 2
    EnterPreOperational => 128
    ResetNode => 129
    ResetCommunication => 130
  }
}

///|
pub fn CanopenNmtCommand::label(self : CanopenNmtCommand) -> String {
  match self {
    EnterOperational => "enter_operational"
    EnterStopped => "enter_stopped"
    EnterPreOperational => "enter_pre_operational"
    ResetNode => "reset_node"
    ResetCommunication => "reset_communication"
  }
}

///|
pub(all) enum CanopenNmtState {
  Bootup
  PreOperational
  Operational
  Stopped
} derive(Eq, Debug)

///|
pub fn CanopenNmtState::code(self : CanopenNmtState) -> Int {
  match self {
    Bootup => 0
    PreOperational => 127
    Operational => 5
    Stopped => 4
  }
}

///|
pub fn CanopenNmtState::label(self : CanopenNmtState) -> String {
  match self {
    Bootup => "bootup"
    PreOperational => "pre_operational"
    Operational => "operational"
    Stopped => "stopped"
  }
}

///|
pub(all) struct CanopenCia402Asset {
  object_id : String
  label : String
  index : UInt
  subindex : Byte
  channel : String
  cob_id : Int
  direction : @trace.RunDirection
  behavior : String
} derive(Eq, Debug)

///|
pub fn canopen_cia402_assets(node_id? : Int = 1) -> Array[CanopenCia402Asset] {
  [
    {
      object_id: "axis.controlword",
      label: "cia402.controlword.write",
      index: @profile_cia402.cia402_controlword_index,
      subindex: b'\x00',
      channel: "rpdo1",
      cob_id: canopen_rpdo1_cob_id(node_id~),
      direction: @trace.TxDirection,
      behavior: "controller command path uses RPDO1 for 0x6040:0 controlword",
    },
    {
      object_id: "axis.statusword",
      label: "cia402.statusword.read",
      index: @profile_cia402.cia402_statusword_index,
      subindex: b'\x00',
      channel: "tpdo1",
      cob_id: canopen_tpdo1_cob_id(node_id~),
      direction: @trace.RxDirection,
      behavior: "drive feedback path uses TPDO1 for 0x6041:0 statusword",
    },
    {
      object_id: "axis.mode",
      label: "cia402.mode.write",
      index: @profile_cia402.cia402_mode_of_operation_index,
      subindex: b'\x00',
      channel: "sdo-download",
      cob_id: canopen_sdo_download_cob_id(node_id~),
      direction: @trace.TxDirection,
      behavior: "controller writes 0x6060:0 mode of operation through SDO download",
    },
    {
      object_id: "axis.target_position",
      label: "cia402.target_position.write",
      index: @profile_cia402.cia402_target_position_index,
      subindex: b'\x00',
      channel: "rpdo1",
      cob_id: canopen_rpdo1_cob_id(node_id~),
      direction: @trace.TxDirection,
      behavior: "controller cyclic setpoint path uses RPDO1 for 0x607A:0 target position",
    },
    {
      object_id: "axis.actual_position",
      label: "cia402.actual_position.read",
      index: @profile_cia402.cia402_actual_position_index,
      subindex: b'\x00',
      channel: "tpdo1",
      cob_id: canopen_tpdo1_cob_id(node_id~),
      direction: @trace.RxDirection,
      behavior: "drive cyclic feedback path uses TPDO1 for 0x6064:0 actual position",
    },
    {
      object_id: "axis.fault",
      label: "cia402.fault.detected",
      index: @profile_cia402.cia402_fault_index,
      subindex: b'\x00',
      channel: "sdo-upload",
      cob_id: canopen_sdo_upload_cob_id(node_id~),
      direction: @trace.RxDirection,
      behavior: "controller reads 0x603F:0 error code through SDO upload as a profile fault event",
    },
  ]
}

///|
pub fn canopen_cia402_bindings(
  node_id? : Int = 1,
) -> Array[@adapter.ResolvedProviderBinding] {
  let controller = try! @protocol_ast.role(name="controller")
  let drive = try! @protocol_ast.role(name="drive")
  [
    canopen_binding(
      contract_id="axis.controlword",
      binding_id="canopen.node" + node_id.to_string() + ".rpdo1.6040.write",
      label="cia402.controlword.write",
      direction=@trace.TxDirection,
      producer=controller,
      index=@profile_cia402.cia402_controlword_index,
      channel="rpdo1",
      value_source=@adapter.BlobInteger,
    ),
    canopen_binding(
      contract_id="axis.statusword",
      binding_id="canopen.node" + node_id.to_string() + ".tpdo1.6041.read",
      label="cia402.statusword.read",
      direction=@trace.RxDirection,
      producer=drive,
      index=@profile_cia402.cia402_statusword_index,
      channel="tpdo1",
      value_source=@adapter.BlobInteger,
    ),
    canopen_binding(
      contract_id="axis.mode",
      binding_id="canopen.node" + node_id.to_string() + ".sdo.6060.write",
      label="cia402.mode.write",
      direction=@trace.TxDirection,
      producer=controller,
      index=@profile_cia402.cia402_mode_of_operation_index,
      channel="sdo-download",
      value_source=@adapter.BlobInteger,
    ),
    canopen_binding(
      contract_id="axis.target_position",
      binding_id="canopen.node" + node_id.to_string() + ".rpdo1.607a.write",
      label="cia402.target_position.write",
      direction=@trace.TxDirection,
      producer=controller,
      index=@profile_cia402.cia402_target_position_index,
      channel="rpdo1",
      value_source=@adapter.BlobInteger,
    ),
    canopen_binding(
      contract_id="axis.actual_position",
      binding_id="canopen.node" + node_id.to_string() + ".tpdo1.6064.read",
      label="cia402.actual_position.read",
      direction=@trace.RxDirection,
      producer=drive,
      index=@profile_cia402.cia402_actual_position_index,
      channel="tpdo1",
      value_source=@adapter.BlobInteger,
    ),
    canopen_binding(
      contract_id="axis.fault",
      binding_id="canopen.node" + node_id.to_string() + ".sdo.603f.detected",
      label="cia402.fault.detected",
      direction=@trace.RxDirection,
      producer=drive,
      index=@profile_cia402.cia402_fault_index,
      channel="sdo-upload",
      value_source=@adapter.BlobBoolean,
    ),
  ]
}

///|
pub fn canopen_cia402_contracts(node_id? : Int = 1) -> @isocontract.ContractSet {
  ignore(node_id)
  @profile_cia402.cia402_object_contracts()
}

///|
pub fn canopen_cia402_protocol() -> @protocol_ast.GlobalProtocol {
  @profile_cia402.cia402_enable_fault_reset_protocol()
}

///|
pub fn canopen_cia402_trace_fixture(
  node_id? : Int = 1,
) -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed=301 + node_id,
    source="canopen-cia402",
  )
  record_canopen_cia402_events(recorder, node_id~)
  try! recorder.finish_committed()
}

///|
pub fn canopen_cia402_conformance_verdict(
  node_id? : Int = 1,
) -> @isoconformance.ConformanceVerdict {
  try! @adapter.check_trace(
    contracts=canopen_cia402_contracts(node_id~),
    protocol=canopen_cia402_protocol(),
    bindings=canopen_cia402_bindings(node_id~),
    trace=canopen_cia402_trace_fixture(node_id~),
  )
}

///|
fn canopen_binding(
  contract_id~ : String,
  binding_id~ : String,
  label~ : String,
  direction~ : @trace.RunDirection,
  producer~ : @protocol_ast.Role,
  index~ : UInt,
  channel~ : String,
  value_source~ : @adapter.ProviderValueSource,
) -> @adapter.ResolvedProviderBinding {
  try! @adapter.ResolvedProviderBinding::new(
    contract_id=try! @isocontract.ContractId::new(contract_id),
    binding_id~,
    provider_id="provider.canopen",
    medium_id=canopen_medium_id(),
    label~,
    direction~,
    producer~,
    address=channel + ":index=" + index.to_string() + ":subindex=0",
    codec="canopen.logical-value.v1",
    value_source~,
  )
}

///|
fn record_canopen_cia402_events(
  recorder : @trace.TraceRecorder,
  node_id~ : Int,
) -> Unit {
  for
    item in [
      (
        "canopen.nmt." + EnterOperational.label(),
        @trace.MetaDirection,
        0L,
        Some(EnterOperational.code()),
      ),
      ("cia402.controlword.write", @trace.TxDirection, 10L, Some(0x0006)),
      ("cia402.statusword.read", @trace.RxDirection, 20L, Some(0x0021)),
      ("cia402.mode.write", @trace.TxDirection, 30L, Some(0x08)),
      ("cia402.target_position.write", @trace.TxDirection, 40L, Some(607_000)),
      ("cia402.actual_position.read", @trace.RxDirection, 50L, Some(606_400)),
      ("cia402.fault.detected", @trace.RxDirection, 60L, Some(1)),
      ("cia402.controlword.write", @trace.TxDirection, 70L, Some(0x0080)),
      ("cia402.statusword.read", @trace.RxDirection, 80L, Some(0x0040)),
      (
        "canopen.heartbeat." + Operational.label(),
        @trace.MetaDirection,
        90L,
        Some(Operational.code()),
      ),
    ] {
    let (label, direction, time_ns, payload_value) = item
    canopen_event(recorder, label, direction, time_ns, payload_value, node_id~)
  }
}

///|
fn canopen_event(
  recorder : @trace.TraceRecorder,
  label : String,
  direction : @trace.RunDirection,
  time_ns : Int64,
  payload_value : Int?,
  node_id~ : Int,
) -> Unit {
  ignore(node_id)
  let blob_digest = match payload_value {
    Some(value) => Some(try! recorder.record_text_blob(value.to_string()))
    None => None
  }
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
      blob_digest~,
      source="controller",
      medium=canopen_medium_id(),
      channel_id=None,
      direction~,
      observed_ns=Some(time_ns),
      detail=label,
    ),
  )
}
