///|
fn moonecat_identity_operation_contract() -> @isochronon_provider.ProductionOperationContract {
  @isochronon_provider.production_operation_catalog().inspect_bus_identity()
}

///|
fn moonecat_full_run_operation_contract() -> @isochronon_provider.ProductionOperationContract {
  @isochronon_provider.production_operation_catalog().run_cyclic()
}

///|
/// Exhaustive typed ownership crossing. No provider label or string is used to
/// construct a generic RunPermit effect.
fn moonecat_operation_effect(
  effect : @isochronon_provider.ProductionOperationEffect,
) -> @activation.OperationEffect {
  match effect {
    @isochronon_provider.OpenExternalInterface =>
      @activation.OpenExternalInterface
    @isochronon_provider.TransmitExternalData =>
      @activation.TransmitExternalData
    @isochronon_provider.MutateVolatileExternalState =>
      @activation.MutateVolatileExternalState
    @isochronon_provider.MutatePersistentExternalState =>
      @activation.MutatePersistentExternalState
    @isochronon_provider.DrivePhysicalOutput => @activation.DrivePhysicalOutput
    @isochronon_provider.InjectPhysicalFault => @activation.InjectPhysicalFault
  }
}

///|
fn moonecat_operation_effects(
  contract : @isochronon_provider.ProductionOperationContract,
) -> Array[@activation.OperationEffect] {
  contract.effects().map(moonecat_operation_effect)
}

///|
fn validate_moonecat_identity_operation(
  contract : @isochronon_provider.ProductionOperationContract,
  policy : @isochronon_provider.InspectBusIdentityPolicy,
  selected_devices : Int,
) -> Unit raise @application.WorkbenchApplicationError {
  let requirements = contract.requirements()
  let effects = contract.effects()
  if contract.family() != @isochronon_provider.InspectIdentity ||
    contract.revision() != 1 ||
    contract.cleanup() != @isochronon_provider.NoProtocolStateOwned ||
    contract.assurance_scopes().length() != 1 ||
    effects !=
    [
      @isochronon_provider.MutateVolatileExternalState,
      @isochronon_provider.OpenExternalInterface,
      @isochronon_provider.TransmitExternalData,
    ] ||
    requirements !=
    [
      @isochronon_provider.AbsoluteDeadline,
      @isochronon_provider.BoundedResult,
      @isochronon_provider.CallerOwnedLinkSession,
      @isochronon_provider.ExclusiveLinkLease,
    ] {
    raise @application.InvalidComposition(
      "MoonECAT identity operation contract is not the exact supported shape",
    )
  }
  let budget = contract.budget()
  let max_wire_transactions = match budget.max_wire_transactions() {
    Some(value) => value
    None =>
      raise @application.InvalidComposition(
        "MoonECAT identity operation has no finite transaction budget",
      )
  }
  if selected_devices <= 0 ||
    selected_devices > budget.max_devices() ||
    policy.max_slaves() > budget.max_devices() ||
    policy.max_wire_transactions() > max_wire_transactions {
    raise @application.InvalidComposition(
      "MoonECAT identity policy exceeds its production operation budget",
    )
  }
}

///|
fn validate_moonecat_full_run_operation(
  contract : @isochronon_provider.ProductionOperationContract,
) -> Unit raise @application.WorkbenchApplicationError {
  if contract.digest() != moonecat_full_run_operation_contract().digest() ||
    contract.family() != @isochronon_provider.RunCyclic ||
    contract.operation_id() != "moonecat.run-cyclic" ||
    contract.revision() != 5 ||
    contract.result_schema_id() != "moonecat.run-cyclic-result.v4" ||
    contract.cleanup() != @isochronon_provider.ReturnToInit ||
    contract.requirements() !=
    [
      @isochronon_provider.AbsoluteDeadline,
      @isochronon_provider.ActivatedDeviceProfile,
      @isochronon_provider.BoundedEvidenceSink,
      @isochronon_provider.BoundedResult,
      @isochronon_provider.CallerOwnedLinkSession,
      @isochronon_provider.ExclusiveLinkLease,
    ] ||
    contract.effects() !=
    [
      @isochronon_provider.DrivePhysicalOutput,
      @isochronon_provider.MutateVolatileExternalState,
      @isochronon_provider.OpenExternalInterface,
      @isochronon_provider.TransmitExternalData,
    ] ||
    contract.assurance_scopes() !=
    [
      "moonecat.base-coe", "moonecat.cyclic-rxpdo", "moonecat.cyclic-txpdo", "moonecat.cyclic-wkc",
      "moonecat.dc-register-configuration", "moonecat.dc-register-lock", "moonecat.esm-op",
    ] {
    raise @application.InvalidComposition(
      "MoonECAT full-run operation contract is not the exact final MainDevice shape",
    )
  }
  let budget = contract.budget()
  if budget.max_devices() != 64 ||
    budget.max_wire_transactions() != Some(65_536) ||
    budget.max_cycles() != Some(1000) ||
    budget.max_evidence_events() != Some(65_536) {
    raise @application.InvalidComposition(
      "MoonECAT full-run operation budget is not exact",
    )
  }
}
