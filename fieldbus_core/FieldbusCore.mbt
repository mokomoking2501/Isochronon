///|
/// Fieldbus core root package.

///|
pub fn package_id() -> String {
  "fieldbus_core"
}

///|
pub using @profile_cia402 {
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

///|
pub using @moonecat_cia402_adapter {
  type MoonEcatCia402Asset,
  moonecat_cia402_assets,
  moonecat_cia402_bindings,
  moonecat_cia402_contracts,
  moonecat_cia402_observer_backend,
  moonecat_cia402_observer_report,
  moonecat_cia402_protocol,
  moonecat_cia402_trace_fixture,
}

///|
pub using @cia402_scenario_loop {
  type Cia402ConformanceArtifact,
  type Cia402ScenarioReport,
  type Cia402ScenarioVariant,
  run_cia402_conformance_artifact,
  run_cia402_scenario,
}
