///|
/// Fieldbus core root package.

///|
pub fn package_id() -> String {
  "fieldbus_core"
}

///|
pub using @profile_cia402 {
  type Cia402CoeBinding,
  type Cia402State,
  type Cia402Transition,
  type ControlwordCommand,
  type DriveFault,
  type DriveOperationEnabled,
  type DriveReadyToSwitchOn,
  type DriveSwitchedOn,
  type DriveSwitchOnDisabled,
  cia402_actual_position_index,
  cia402_coe_bindings,
  cia402_controlword_index,
  cia402_enable_fault_reset_protocol,
  cia402_fault_index,
  cia402_mode_of_operation_index,
  cia402_object_contracts,
  cia402_statusword_index,
  cia402_target_position_index,
  decode_statusword,
}
