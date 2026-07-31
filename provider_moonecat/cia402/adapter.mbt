///|
/// Local MoonECAT CiA 402 adapter for offline Isochronon conformance fixtures.

///|
pub fn package_id() -> String {
  "provider_moonecat/cia402"
}

///|
pub(all) struct MoonEcatCia402BindingDescriptor {
  object_id : String
  label : String
  index : UInt
  subindex : Byte
  channel : String
  behavior : String
} derive(Eq, Debug)

///|
pub fn moonecat_cia402_descriptors() -> Array[MoonEcatCia402BindingDescriptor] {
  [
    {
      object_id: "axis.controlword",
      label: "cia402.controlword.write",
      index: @profile_cia402.cia402_controlword_index,
      subindex: b'\x00',
      channel: "sdo/rxpdo",
      behavior: "writes 0x0006 to 0x6040:0 when DS402 channels expose a 16-bit controlword in RxPDO",
    },
    {
      object_id: "axis.statusword",
      label: "cia402.statusword.read",
      index: @profile_cia402.cia402_statusword_index,
      subindex: b'\x00',
      channel: "sdo/txpdo",
      behavior: "uploads 0x6041:0 statusword through CoE SDO retry fixtures and maps it in TxPDO fixtures",
    },
    {
      object_id: "axis.mode",
      label: "cia402.mode.write",
      index: @profile_cia402.cia402_mode_of_operation_index,
      subindex: b'\x00',
      channel: "sdo/rxpdo",
      behavior: "selects 0x08 profile position mode when 0x607A:0 target position is present in RxPDO",
    },
    {
      object_id: "axis.target_position",
      label: "cia402.target_position.write",
      index: @profile_cia402.cia402_target_position_index,
      subindex: b'\x00',
      channel: "rxpdo",
      behavior: "records 0x607A:0 target position as a 32-bit RxPDO entry",
    },
    {
      object_id: "axis.actual_position",
      label: "cia402.actual_position.read",
      index: @profile_cia402.cia402_actual_position_index,
      subindex: b'\x00',
      channel: "txpdo",
      behavior: "records 0x6064:0 actual position as a 32-bit TxPDO entry",
    },
    {
      object_id: "axis.fault",
      label: "cia402.fault.detected",
      index: @profile_cia402.cia402_fault_index,
      subindex: b'\x00',
      channel: "profile-event",
      behavior: "normalizes MoonECAT runtime fault surface to a profile-level axis.fault event; MoonECAT does not currently expose 0x603F directly",
    },
  ]
}

///|
pub fn moonecat_cia402_bindings() -> Array[@adapter.ResolvedProviderBinding] {
  let controller = try! @protocol_ast.role(name="controller")
  let drive = try! @protocol_ast.role(name="drive")
  [
    moonecat_binding(
      contract_id="axis.controlword",
      binding_id="coe." +
        @profile_cia402.cia402_controlword_index.to_string() +
        ".write",
      label="cia402.controlword.write",
      direction=@trace.TxDirection,
      producer=controller,
      address="coe:0x6040:0",
      value_source=@adapter.BlobInteger,
    ),
    moonecat_binding(
      contract_id="axis.statusword",
      binding_id="coe." +
        @profile_cia402.cia402_statusword_index.to_string() +
        ".read",
      label="cia402.statusword.read",
      direction=@trace.RxDirection,
      producer=drive,
      address="coe:0x6041:0",
      value_source=@adapter.BlobInteger,
    ),
    moonecat_binding(
      contract_id="axis.mode",
      binding_id="coe." +
        @profile_cia402.cia402_mode_of_operation_index.to_string() +
        ".write",
      label="cia402.mode.write",
      direction=@trace.TxDirection,
      producer=controller,
      address="coe:0x6060:0",
      value_source=@adapter.BlobInteger,
    ),
    moonecat_binding(
      contract_id="axis.target_position",
      binding_id="coe." +
        @profile_cia402.cia402_target_position_index.to_string() +
        ".write",
      label="cia402.target_position.write",
      direction=@trace.TxDirection,
      producer=controller,
      address="rxpdo:0x607a:0",
      value_source=@adapter.BlobInteger,
    ),
    moonecat_binding(
      contract_id="axis.actual_position",
      binding_id="coe." +
        @profile_cia402.cia402_actual_position_index.to_string() +
        ".read",
      label="cia402.actual_position.read",
      direction=@trace.RxDirection,
      producer=drive,
      address="txpdo:0x6064:0",
      value_source=@adapter.BlobInteger,
    ),
    moonecat_binding(
      contract_id="axis.fault",
      binding_id="coe." +
        @profile_cia402.cia402_fault_index.to_string() +
        ".detected",
      label="cia402.fault.detected",
      direction=@trace.RxDirection,
      producer=drive,
      address="coe:0x603f:0",
      value_source=@adapter.BlobBoolean,
    ),
  ]
}

///|
fn moonecat_binding(
  contract_id~ : String,
  binding_id~ : String,
  label~ : String,
  direction~ : @trace.RunDirection,
  producer~ : @protocol_ast.Role,
  address~ : String,
  value_source~ : @adapter.ProviderValueSource,
) -> @adapter.ResolvedProviderBinding {
  try! @adapter.ResolvedProviderBinding::new(
    contract_id=try! @isocontract.ContractId::new(contract_id),
    binding_id~,
    provider_id="provider.moonecat",
    medium_id="trace",
    label~,
    direction~,
    producer~,
    address~,
    codec="cia402.logical-value.v1",
    value_source~,
  )
}

///|
pub fn moonecat_cia402_contracts() -> @isocontract.ContractSet {
  @profile_cia402.cia402_object_contracts()
}

///|
pub fn moonecat_cia402_protocol() -> @protocol_ast.GlobalProtocol {
  @profile_cia402.cia402_enable_fault_reset_protocol()
}

///|
pub fn moonecat_cia402_trace_fixture() -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed=402,
    source="moonecat-cia402-adapter",
  )
  for
    item in [
      ("cia402.controlword.write", @trace.TxDirection, 0L, Some(0x0006)),
      ("cia402.statusword.read", @trace.RxDirection, 10L, Some(0x0021)),
      ("cia402.mode.write", @trace.TxDirection, 20L, Some(0x08)),
      ("cia402.target_position.write", @trace.TxDirection, 30L, Some(607_000)),
      ("cia402.actual_position.read", @trace.RxDirection, 40L, Some(606_400)),
      ("cia402.fault.detected", @trace.RxDirection, 50L, Some(1)),
      ("cia402.controlword.write", @trace.TxDirection, 60L, Some(0x0080)),
      ("cia402.statusword.read", @trace.RxDirection, 70L, Some(0x0040)),
    ] {
    let (label, direction, time_ns, payload_value) = item
    adapter_event(recorder, label, direction, time_ns, payload_value)
  }
  try! recorder.finish_committed()
}

///|
pub fn moonecat_cia402_conformance_verdict() -> @isoconformance.ConformanceVerdict {
  moonecat_cia402_conformance_verdict_for_trace(moonecat_cia402_trace_fixture())
}

///|
pub fn moonecat_cia402_conformance_verdict_for_trace(
  trace : @trace.RunTraceArtifact,
) -> @isoconformance.ConformanceVerdict {
  try! @adapter.check_trace(
    contracts=moonecat_cia402_contracts(),
    protocol=moonecat_cia402_protocol(),
    bindings=moonecat_cia402_bindings(),
    trace~,
  )
}

///|
fn adapter_event(
  recorder : @trace.TraceRecorder,
  label : String,
  direction : @trace.RunDirection,
  time_ns : Int64,
  payload_value : Int?,
) -> Unit {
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
      medium="trace",
      channel_id=None,
      direction~,
      observed_ns=Some(time_ns),
      detail=label,
    ),
  )
}
