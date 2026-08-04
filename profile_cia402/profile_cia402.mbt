///|
/// Protocol-neutral CiA 402 profile MVP for Isochronon W0.

///|
pub fn package_id() -> String {
  "profile_cia402"
}

///|
pub let cia402_controlword_index : UInt = 0x6040U

///|
pub let cia402_statusword_index : UInt = 0x6041U

///|
pub let cia402_mode_of_operation_index : UInt = 0x6060U

///|
pub let cia402_actual_position_index : UInt = 0x6064U

///|
pub let cia402_target_position_index : UInt = 0x607AU

///|
pub let cia402_fault_index : UInt = 0x603FU

///|
pub(all) enum Cia402State {
  NotReadyToSwitchOn
  SwitchOnDisabled
  ReadyToSwitchOn
  SwitchedOn
  OperationEnabled
  QuickStopActive
  FaultReactionActive
  Fault
} derive(Eq, Debug)

///|
pub fn Cia402State::label(self : Cia402State) -> String {
  match self {
    NotReadyToSwitchOn => "not_ready_to_switch_on"
    SwitchOnDisabled => "switch_on_disabled"
    ReadyToSwitchOn => "ready_to_switch_on"
    SwitchedOn => "switched_on"
    OperationEnabled => "operation_enabled"
    QuickStopActive => "quick_stop_active"
    FaultReactionActive => "fault_reaction_active"
    Fault => "fault"
  }
}

///|
pub fn Cia402State::statusword_pattern(self : Cia402State) -> UInt {
  match self {
    NotReadyToSwitchOn => 0x0000U
    SwitchOnDisabled => 0x0040U
    ReadyToSwitchOn => 0x0021U
    SwitchedOn => 0x0023U
    OperationEnabled => 0x0027U
    QuickStopActive => 0x0007U
    FaultReactionActive => 0x000FU
    Fault => 0x0008U
  }
}

///|
pub fn decode_statusword(statusword : UInt) -> Cia402State? {
  match statusword & 0x006FU {
    0x0000U => Some(NotReadyToSwitchOn)
    0x0040U => Some(SwitchOnDisabled)
    0x0021U => Some(ReadyToSwitchOn)
    0x0023U => Some(SwitchedOn)
    0x0027U => Some(OperationEnabled)
    0x0007U => Some(QuickStopActive)
    0x000FU => Some(FaultReactionActive)
    _ => if (statusword & 0x0008U) != 0U { Some(Fault) } else { None }
  }
}

///|
pub(all) enum ControlwordCommand {
  Shutdown
  SwitchOn
  EnableOperation
  DisableOperation
  DisableVoltage
  QuickStop
  FaultReset
  FaultDetected
} derive(Eq, Debug)

///|
pub fn ControlwordCommand::label(self : ControlwordCommand) -> String {
  match self {
    Shutdown => "shutdown"
    SwitchOn => "switch_on"
    EnableOperation => "enable_operation"
    DisableOperation => "disable_operation"
    DisableVoltage => "disable_voltage"
    QuickStop => "quick_stop"
    FaultReset => "fault_reset"
    FaultDetected => "fault_detected"
  }
}

///|
pub fn ControlwordCommand::controlword_value(
  self : ControlwordCommand,
) -> UInt? {
  match self {
    Shutdown => Some(0x0006U)
    SwitchOn => Some(0x0007U)
    EnableOperation => Some(0x000FU)
    DisableOperation => Some(0x0007U)
    DisableVoltage => Some(0x0000U)
    QuickStop => Some(0x0002U)
    FaultReset => Some(0x0080U)
    FaultDetected => None
  }
}

///|
pub(all) struct Cia402Transition {
  from : Cia402State
  command : ControlwordCommand
  to : Cia402State
  accepted : Bool
  reason : String
} derive(Eq, Debug)

///|
pub fn Cia402Transition::is_accepted(self : Cia402Transition) -> Bool {
  self.accepted
}

///|
pub fn transition(
  from : Cia402State,
  command : ControlwordCommand,
) -> Cia402Transition {
  let next = next_state(from, command)
  match next {
    Some(to) => { from, command, to, accepted: true, reason: "" }
    None =>
      {
        from,
        command,
        to: from,
        accepted: false,
        reason: "illegal " + command.label() + " from " + from.label(),
      }
  }
}

///|
fn next_state(from : Cia402State, command : ControlwordCommand) -> Cia402State? {
  match (from, command) {
    (_, FaultDetected) => Some(Fault)
    (SwitchOnDisabled, Shutdown) => Some(ReadyToSwitchOn)
    (ReadyToSwitchOn, SwitchOn) => Some(SwitchedOn)
    (SwitchedOn, EnableOperation) => Some(OperationEnabled)
    (OperationEnabled, DisableOperation) => Some(SwitchedOn)
    (SwitchedOn, Shutdown) => Some(ReadyToSwitchOn)
    (OperationEnabled, Shutdown) => Some(ReadyToSwitchOn)
    (ReadyToSwitchOn, DisableVoltage) => Some(SwitchOnDisabled)
    (SwitchedOn, DisableVoltage) => Some(SwitchOnDisabled)
    (OperationEnabled, DisableVoltage) => Some(SwitchOnDisabled)
    (ReadyToSwitchOn, QuickStop) => Some(QuickStopActive)
    (SwitchedOn, QuickStop) => Some(QuickStopActive)
    (OperationEnabled, QuickStop) => Some(QuickStopActive)
    (Fault, FaultReset) => Some(SwitchOnDisabled)
    _ => None
  }
}

///|
pub(all) struct DriveSwitchOnDisabled {
  axis_id : String
} derive(Eq, Debug)

///|
pub(all) struct DriveReadyToSwitchOn {
  axis_id : String
} derive(Eq, Debug)

///|
pub(all) struct DriveSwitchedOn {
  axis_id : String
} derive(Eq, Debug)

///|
pub(all) struct DriveOperationEnabled {
  axis_id : String
} derive(Eq, Debug)

///|
pub(all) struct DriveFault {
  axis_id : String
} derive(Eq, Debug)

///|
pub fn DriveSwitchOnDisabled::new(axis_id~ : String) -> DriveSwitchOnDisabled {
  { axis_id, }
}

///|
pub fn DriveSwitchOnDisabled::shutdown(
  self : DriveSwitchOnDisabled,
) -> DriveReadyToSwitchOn {
  { axis_id: self.axis_id }
}

///|
pub fn DriveReadyToSwitchOn::switch_on(
  self : DriveReadyToSwitchOn,
) -> DriveSwitchedOn {
  { axis_id: self.axis_id }
}

///|
pub fn DriveSwitchedOn::enable_operation(
  self : DriveSwitchedOn,
) -> DriveOperationEnabled {
  { axis_id: self.axis_id }
}

///|
pub fn DriveOperationEnabled::disable_operation(
  self : DriveOperationEnabled,
) -> DriveSwitchedOn {
  { axis_id: self.axis_id }
}

///|
pub fn DriveOperationEnabled::fault_detected(
  self : DriveOperationEnabled,
) -> DriveFault {
  { axis_id: self.axis_id }
}

///|
pub fn DriveFault::fault_reset(self : DriveFault) -> DriveSwitchOnDisabled {
  { axis_id: self.axis_id }
}

///|
pub fn cia402_object_contracts() -> @isocontract.ContractSet {
  let controller = try! @isocontract.AuthorityPolicy::producer_role(
    "controller",
  )
  try! @isocontract.ContractSet::new([
    cia402_command_contract(
      "axis.controlword",
      @isocontract.U16Value,
      controller,
      freshness_ns=1_000_000L,
      validity_ns=1_000_000L,
    ),
    cia402_signal_contract(
      "axis.statusword",
      @isocontract.U16Value,
      freshness_ns=2_000_000L,
    ),
    cia402_command_contract(
      "axis.mode",
      @isocontract.I8Value,
      controller,
      freshness_ns=10_000_000L,
      validity_ns=10_000_000L,
    ),
    cia402_command_contract(
      "axis.target_position",
      @isocontract.I32Value,
      controller,
      freshness_ns=1_000_000L,
      validity_ns=1_000_000L,
    ),
    cia402_signal_contract(
      "axis.actual_position",
      @isocontract.I32Value,
      freshness_ns=2_000_000L,
    ),
    try! @isocontract.ObjectContract::new(
      id=try! @isocontract.ContractId::new("axis.fault"),
      kind=@isocontract.Event,
      schema=@isocontract.BoolValue,
      authority=@isocontract.ReadOnly,
      temporal=try! @isocontract.TemporalPolicy::new(
        timeout_ns=5_000_000L,
        timeout_action=@isocontract.HoldLast,
      ),
    ),
  ])
}

///|
/// Read-only application semantics for one SafeOp TxPDO observation sample.
/// EtherCAT mapping and byte layout remain owned by MoonECAT; this profile only
/// names the CiA 402 values after the provider has produced an opaque sample.
pub fn cia402_safeop_readonly_observation_contracts() -> @isocontract.ContractSet {
  try! @isocontract.ContractSet::new([
    cia402_signal_contract(
      "axis.statusword",
      @isocontract.U16Value,
      freshness_ns=8_000_000L,
    ),
    cia402_signal_contract(
      "axis.actual_position",
      @isocontract.I32Value,
      freshness_ns=8_000_000L,
    ),
    cia402_signal_contract(
      "axis.actual_velocity",
      @isocontract.I32Value,
      freshness_ns=8_000_000L,
    ),
    cia402_signal_contract(
      "axis.mode_display",
      @isocontract.I8Value,
      freshness_ns=8_000_000L,
    ),
    cia402_signal_contract(
      "axis.actual_current",
      @isocontract.I16Value,
      freshness_ns=8_000_000L,
    ),
    cia402_signal_contract(
      "axis.actual_torque",
      @isocontract.I16Value,
      freshness_ns=8_000_000L,
    ),
    cia402_signal_contract(
      "axis.touchprobe_status",
      @isocontract.I16Value,
      freshness_ns=8_000_000L,
    ),
    cia402_signal_contract(
      "axis.touchprobe_position",
      @isocontract.I32Value,
      freshness_ns=8_000_000L,
    ),
  ])
}

///|
fn cia402_command_contract(
  id : String,
  schema : @isocontract.ValueSchema,
  authority : @isocontract.AuthorityPolicy,
  freshness_ns~ : Int64,
  validity_ns~ : Int64,
) -> @isocontract.ObjectContract {
  try! @isocontract.ObjectContract::new(
    id=try! @isocontract.ContractId::new(id),
    kind=@isocontract.Command,
    schema~,
    authority~,
    temporal=try! @isocontract.TemporalPolicy::new(
      freshness_ns~,
      timeout_ns=freshness_ns,
      validity=try! @isocontract.ValidityPolicy::valid_for(validity_ns),
      timeout_action=@isocontract.HoldLast,
    ),
  )
}

///|
fn cia402_signal_contract(
  id : String,
  schema : @isocontract.ValueSchema,
  freshness_ns~ : Int64,
) -> @isocontract.ObjectContract {
  try! @isocontract.ObjectContract::new(
    id=try! @isocontract.ContractId::new(id),
    kind=@isocontract.Signal,
    schema~,
    authority=@isocontract.ReadOnly,
    temporal=try! @isocontract.TemporalPolicy::new(
      freshness_ns~,
      timeout_ns=freshness_ns,
      timeout_action=@isocontract.HoldLast,
    ),
  )
}

///|
pub fn cia402_enable_fault_reset_protocol() -> @protocol_ast.GlobalProtocol {
  let controller = try! @protocol_ast.role(name="controller")
  let drive = try! @protocol_ast.role(name="drive")
  let specs = [
    (controller, drive, "cia402.controlword.write", "axis.controlword"),
    (drive, controller, "cia402.statusword.read", "axis.statusword"),
    (controller, drive, "cia402.mode.write", "axis.mode"),
    (controller, drive, "cia402.target_position.write", "axis.target_position"),
    (drive, controller, "cia402.actual_position.read", "axis.actual_position"),
    (drive, controller, "cia402.fault.detected", "axis.fault"),
    (controller, drive, "cia402.controlword.write", "axis.controlword"),
    (drive, controller, "cia402.statusword.read", "axis.statusword"),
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
    protocol_id="CiA402EnableFaultReset",
    interactions~,
  )
}

///|
/// One canonical read-only observation sample. Repetition and EtherCAT cycle
/// execution are provider/runtime concerns and are not encoded as write steps.
pub fn cia402_safeop_readonly_observation_protocol() -> @protocol_ast.GlobalProtocol {
  let controller = try! @protocol_ast.role(name="controller")
  let drive = try! @protocol_ast.role(name="drive")
  let specs = [
    ("cia402.statusword.observe", "axis.statusword"),
    ("cia402.actual_position.observe", "axis.actual_position"),
    ("cia402.actual_velocity.observe", "axis.actual_velocity"),
    ("cia402.mode_display.observe", "axis.mode_display"),
    ("cia402.actual_current.observe", "axis.actual_current"),
    ("cia402.actual_torque.observe", "axis.actual_torque"),
    ("cia402.touchprobe_status.observe", "axis.touchprobe_status"),
    ("cia402.touchprobe_position.observe", "axis.touchprobe_position"),
  ]
  try! @protocol_ast.GlobalProtocol::linear(
    protocol_id="CiA402SafeOpReadonlyObservation",
    interactions=specs.map(spec => {
      let (label, id) = spec
      try! @protocol_ast.Interaction::new(
        from=drive,
        to=controller,
        label~,
        contract_id=try! @isocontract.ContractId::new(id),
      )
    }),
  )
}
