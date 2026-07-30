///|
/// Local Modbus register-backed object profile for W2A.

///|
pub fn package_id() -> String {
  "fieldbus_core/modbus"
}

///|
pub fn modbus_medium_id() -> String {
  "modbus"
}

///|
pub(all) enum ModbusRegisterArea {
  HoldingRegister
  InputRegister
} derive(Eq, Debug)

///|
pub fn ModbusRegisterArea::channel(self : ModbusRegisterArea) -> String {
  match self {
    HoldingRegister => "holding_register"
    InputRegister => "input_register"
  }
}

///|
pub fn ModbusRegisterArea::read_function_code(self : ModbusRegisterArea) -> Int {
  match self {
    HoldingRegister => 3
    InputRegister => 4
  }
}

///|
pub fn ModbusRegisterArea::write_function_code(
  self : ModbusRegisterArea,
) -> Int? {
  match self {
    HoldingRegister => Some(6)
    InputRegister => None
  }
}

///|
pub(all) struct ModbusRegisterProfile {
  object_id : String
  label : String
  area : ModbusRegisterArea
  address : UInt
  word_count : Int
  direction : @trace.RunDirection
  object_kind : @isocontract.ObjectKind
  behavior : String
} derive(Eq, Debug)

///|
pub(all) struct ModbusRegisterProfileReport {
  object_count : Int
  binding_count : Int
  trace_event_count : Int
  checked_object_facts : Int
  matched_interactions : Int
  eventless_lifecycle : Bool
  live_device_evidence : Bool
  conformance : @isoconformance.ConformanceVerdict
} derive(Debug)

///|
pub fn ModbusRegisterProfileReport::passes(
  self : ModbusRegisterProfileReport,
) -> Bool {
  self.conformance.passes() &&
  self.object_count == 6 &&
  self.binding_count == 6 &&
  self.trace_event_count == 6 &&
  self.checked_object_facts == 5 &&
  self.matched_interactions == 5 &&
  self.eventless_lifecycle &&
  !self.live_device_evidence
}

///|
pub fn modbus_register_profiles(
  unit_id? : Int = 1,
) -> Array[ModbusRegisterProfile] {
  [
    register_profile(
      object_id="modbus.lifecycle",
      label="modbus.holding.lifecycle.write",
      area=HoldingRegister,
      address=0x0000U,
      word_count=1,
      direction=@trace.TxDirection,
      object_kind=@isocontract.Lifecycle,
      behavior="event-less lifecycle command encoded as a holding register write",
      unit_id~,
    ),
    register_profile(
      object_id="modbus.command",
      label="modbus.holding.command.write",
      area=HoldingRegister,
      address=0x0001U,
      word_count=1,
      direction=@trace.TxDirection,
      object_kind=@isocontract.Command,
      behavior="single-register command word written by the controller",
      unit_id~,
    ),
    register_profile(
      object_id="modbus.setpoint",
      label="modbus.holding.setpoint.write",
      area=HoldingRegister,
      address=0x0002U,
      word_count=2,
      direction=@trace.TxDirection,
      object_kind=@isocontract.Command,
      behavior="two-register setpoint write; framing is deferred to W2B",
      unit_id~,
    ),
    register_profile(
      object_id="modbus.status",
      label="modbus.input.status.read",
      area=InputRegister,
      address=0x0000U,
      word_count=1,
      direction=@trace.RxDirection,
      object_kind=@isocontract.Signal,
      behavior="status signal read from input register space",
      unit_id~,
    ),
    register_profile(
      object_id="modbus.actual_value",
      label="modbus.input.actual.read",
      area=InputRegister,
      address=0x0001U,
      word_count=2,
      direction=@trace.RxDirection,
      object_kind=@isocontract.Signal,
      behavior="actual value signal read from input registers",
      unit_id~,
    ),
    register_profile(
      object_id="modbus.parameter",
      label="modbus.holding.parameter.query",
      area=HoldingRegister,
      address=0x0010U,
      word_count=1,
      direction=@trace.RxDirection,
      object_kind=@isocontract.Query,
      behavior="register-backed parameter query response; request framing is deferred to W2B",
      unit_id~,
    ),
  ]
}

///|
pub fn modbus_register_bindings(
  unit_id? : Int = 1,
) -> Array[@adapter.ResolvedProviderBinding] {
  let bindings : Array[@adapter.ResolvedProviderBinding] = []
  for profile in modbus_register_profiles(unit_id~) {
    bindings.push(modbus_binding(profile, unit_id~))
  }
  bindings
}

///|
pub fn modbus_register_contracts(
  unit_id? : Int = 1,
) -> @isocontract.ContractSet {
  let contracts : Array[@isocontract.ObjectContract] = []
  for profile in modbus_register_profiles(unit_id~) {
    contracts.push(contract_for_profile(profile))
  }
  try! @isocontract.ContractSet::new(contracts)
}

///|
pub fn modbus_register_protocol() -> @protocol_ast.GlobalProtocol {
  let controller = try! @protocol_ast.role(name="controller")
  let device = try! @protocol_ast.role(name="modbus-device")
  let specs = [
    (controller, device, "modbus.holding.lifecycle.write", "modbus.lifecycle"),
    (controller, device, "modbus.holding.command.write", "modbus.command"),
    (controller, device, "modbus.holding.setpoint.write", "modbus.setpoint"),
    (device, controller, "modbus.input.status.read", "modbus.status"),
    (device, controller, "modbus.input.actual.read", "modbus.actual_value"),
  ]
  let interactions = specs.map(spec => {
    let (from, to, label, id) = spec
    try! @protocol_ast.Interaction::new(
      from~,
      to~,
      label~,
      contract_id=try! @isocontract.ContractId::new(id),
    )
  })
  try! @protocol_ast.GlobalProtocol::linear(
    protocol_id="ModbusRegisterProfile",
    interactions~,
  )
}

///|
pub fn modbus_query_protocol() -> @protocol_ast.GlobalProtocol {
  let controller = try! @protocol_ast.role(name="controller")
  let device = try! @protocol_ast.role(name="modbus-device")
  try! @protocol_ast.GlobalProtocol::linear(protocol_id="ModbusRegisterQuery", interactions=[
    try! @protocol_ast.Interaction::new(
      from=device,
      to=controller,
      label="modbus.holding.parameter.query",
      contract_id=try! @isocontract.ContractId::new("modbus.parameter"),
    ),
  ])
}

///|
pub fn modbus_register_trace_fixture(
  unit_id? : Int = 1,
) -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed=520 + unit_id,
    source="modbus-register",
  )
  modbus_event(
    recorder,
    "modbus.lifecycle.eventless.register-model",
    @trace.MetaDirection,
    0L,
    None,
  )
  modbus_event(
    recorder,
    "modbus.holding.lifecycle.write",
    @trace.TxDirection,
    10L,
    Some(1),
  )
  modbus_event(
    recorder,
    "modbus.holding.command.write",
    @trace.TxDirection,
    20L,
    Some(0x0006),
  )
  modbus_event(
    recorder,
    "modbus.holding.setpoint.write",
    @trace.TxDirection,
    30L,
    Some(12_345),
  )
  modbus_event(
    recorder,
    "modbus.input.status.read",
    @trace.RxDirection,
    40L,
    Some(0x0021),
  )
  modbus_event(
    recorder,
    "modbus.input.actual.read",
    @trace.RxDirection,
    50L,
    Some(12_300),
  )
  try! recorder.finish_committed()
}

///|
pub fn modbus_query_trace_fixture(
  unit_id? : Int = 1,
) -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::fixture(
    seed=620 + unit_id,
    source="modbus-query",
  )
  modbus_event(
    recorder,
    "modbus.holding.parameter.query",
    @trace.RxDirection,
    0L,
    Some(0x0042),
  )
  try! recorder.finish_committed()
}

///|
pub fn modbus_register_conformance_verdict(
  unit_id? : Int = 1,
) -> @isoconformance.ConformanceVerdict {
  try! @adapter.check_trace(
    contracts=modbus_register_contracts(unit_id~),
    protocol=modbus_register_protocol(),
    bindings=modbus_register_bindings(unit_id~),
    trace=modbus_register_trace_fixture(unit_id~),
  )
}

///|
pub fn modbus_query_conformance_verdict(
  unit_id? : Int = 1,
) -> @isoconformance.ConformanceVerdict {
  try! @adapter.check_trace(
    contracts=modbus_register_contracts(unit_id~),
    protocol=modbus_query_protocol(),
    bindings=modbus_register_bindings(unit_id~),
    trace=modbus_query_trace_fixture(unit_id~),
  )
}

///|
pub fn modbus_register_profile_report(
  unit_id? : Int = 1,
) -> ModbusRegisterProfileReport {
  let profiles = modbus_register_profiles(unit_id~)
  let bindings = modbus_register_bindings(unit_id~)
  let trace = modbus_register_trace_fixture(unit_id~)
  let conformance = try! @adapter.check_trace(
    contracts=modbus_register_contracts(unit_id~),
    protocol=modbus_register_protocol(),
    bindings~,
    trace~,
  )
  {
    object_count: profiles.length(),
    binding_count: bindings.length(),
    trace_event_count: trace.event_count(),
    checked_object_facts: conformance.checked_object_fact_count(),
    matched_interactions: conformance.matched_interaction_count(),
    eventless_lifecycle: true,
    live_device_evidence: false,
    conformance,
  }
}

///|
fn register_profile(
  object_id~ : String,
  label~ : String,
  area~ : ModbusRegisterArea,
  address~ : UInt,
  word_count~ : Int,
  direction~ : @trace.RunDirection,
  object_kind~ : @isocontract.ObjectKind,
  behavior~ : String,
  unit_id~ : Int,
) -> ModbusRegisterProfile {
  ignore(unit_id)
  {
    object_id,
    label,
    area,
    address,
    word_count,
    direction,
    object_kind,
    behavior,
  }
}

///|
fn contract_for_profile(
  profile : ModbusRegisterProfile,
) -> @isocontract.ObjectContract {
  let controller = try! @isocontract.AuthorityPolicy::producer_role(
    "controller",
  )
  match profile.object_kind {
    @isocontract.Command =>
      try! @isocontract.ObjectContract::new(
        id=try! @isocontract.ContractId::new(profile.object_id),
        kind=@isocontract.Command,
        schema=if profile.word_count == 1 {
          @isocontract.U16Value
        } else {
          @isocontract.I32Value
        },
        authority=controller,
        temporal=try! @isocontract.TemporalPolicy::new(
          freshness_ns=1_000_000L,
          timeout_ns=1_000_000L,
          validity=try! @isocontract.ValidityPolicy::valid_for(1_000_000L),
          timeout_action=@isocontract.HoldLast,
        ),
      )
    @isocontract.Signal =>
      try! @isocontract.ObjectContract::new(
        id=try! @isocontract.ContractId::new(profile.object_id),
        kind=@isocontract.Signal,
        schema=if profile.word_count == 1 {
          @isocontract.U16Value
        } else {
          @isocontract.I32Value
        },
        authority=@isocontract.ReadOnly,
        temporal=try! @isocontract.TemporalPolicy::new(
          freshness_ns=20_000_000L,
          timeout_ns=20_000_000L,
          timeout_action=@isocontract.HoldLast,
        ),
      )
    @isocontract.Query =>
      try! @isocontract.ObjectContract::new(
        id=try! @isocontract.ContractId::new(profile.object_id),
        kind=@isocontract.Query,
        schema=@isocontract.U16Value,
        authority=@isocontract.ReadOnly,
      )
    @isocontract.Lifecycle =>
      try! @isocontract.ObjectContract::new(
        id=try! @isocontract.ContractId::new(profile.object_id),
        kind=@isocontract.Lifecycle,
        schema=@isocontract.StateValue,
        authority=controller,
        temporal=try! @isocontract.TemporalPolicy::new(
          freshness_ns=20_000_000L,
          timeout_ns=20_000_000L,
          timeout_action=@isocontract.HoldLast,
        ),
      )
    @isocontract.Event =>
      try! @isocontract.ObjectContract::new(
        id=try! @isocontract.ContractId::new(profile.object_id),
        kind=@isocontract.Event,
        schema=@isocontract.BoolValue,
        authority=@isocontract.ReadOnly,
        temporal=try! @isocontract.TemporalPolicy::new(
          freshness_ns=20_000_000L,
          timeout_ns=20_000_000L,
          timeout_action=@isocontract.HoldLast,
        ),
      )
  }
}

///|
fn modbus_binding(
  profile : ModbusRegisterProfile,
  unit_id~ : Int,
) -> @adapter.ResolvedProviderBinding {
  let producer = try! @protocol_ast.role(
    name=if profile.direction == @trace.TxDirection {
      "controller"
    } else {
      "modbus-device"
    },
  )
  try! @adapter.ResolvedProviderBinding::new(
    contract_id=try! @isocontract.ContractId::new(profile.object_id),
    binding_id="modbus.unit" +
      unit_id.to_string() +
      "." +
      profile.area.channel() +
      "." +
      profile.address.to_string(),
    provider_id="provider.modbus",
    medium_id=modbus_medium_id(),
    label=profile.label,
    direction=profile.direction,
    producer~,
    address=profile.area.channel() +
      ":address=" +
      profile.address.to_string() +
      ":words=" +
      profile.word_count.to_string(),
    codec="modbus.logical-value.v1",
    value_source=if profile.object_kind == @isocontract.Lifecycle {
      @adapter.FixedState("active")
    } else {
      @adapter.BlobInteger
    },
  )
}

///|
fn modbus_event(
  recorder : @trace.TraceRecorder,
  label : String,
  direction : @trace.RunDirection,
  time_ns : Int64,
  payload_digest : Int?,
) -> Unit {
  let blob_digest = match payload_digest {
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
      medium=modbus_medium_id(),
      channel_id=None,
      direction~,
      observed_ns=Some(time_ns),
      detail=label,
    ),
  )
}
