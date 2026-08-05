///|
pub fn stack_owned_moonecat_composition_contract() -> Array[String] {
  let composition = try! @composition.default_moonecat_identity_composition()
  let operation = composition.operation_contract()
  let filter = operation.capture_filter()
  if composition.provider_package_id() !=
    "mokomoking2501/MoonECAT/isochronon_provider" ||
    composition.provider_id() != "moonecat" ||
    operation.operation_id() != "inspect-bus-identity" ||
    operation.result_schema_id() !=
    "moonecat.inspect-bus-identity.result.v1" ||
    filter.provider_id() != composition.provider_id() ||
    filter.operation_id() != operation.operation_id() ||
    composition.provider_manifest_id() !=
    "moonecat.inspect-bus-identity.manifest.v1" ||
    composition.provider_manifest_revision() != 1 ||
    operation.family() != @isochronon_provider.InspectIdentity ||
    operation.revision() != 1 ||
    operation.cleanup() != @isochronon_provider.NoProtocolStateOwned ||
    operation.budget().max_devices() != 64 ||
    operation.budget().max_wire_transactions() != Some(8192) ||
    composition.operation_effects() != [
      @activation.MutateVolatileExternalState,
      @activation.OpenExternalInterface,
      @activation.TransmitExternalData,
    ] ||
    composition.expected_topology().count() != 1 ||
    composition.selected_profile_requirement_ids() !=
    ["moonecat-device-profile"] ||
    composition.selected_profile_digests().length() != 1 {
    abort("stack-owned MoonECAT composition contract changed")
  }
  [
    composition.digest_hex(),
    composition.project_revision_record_digest(),
    composition.provider_manifest_digest(),
    operation.digest(),
    filter.digest_hex(),
    composition.expected_topology().digest(),
    composition.policy().digest(),
    composition.selected_profile_digests()[0],
  ]
}

///|
pub fn stack_owned_moonecat_safeop_contract() -> Array[String] {
  let composition = try! @composition.exact_vt_ex_ca20_safeop_project_composition()
  let bundle = composition.asset_bundle()
  let operation = bundle.operation_contract()
  if operation.family() != @isochronon_provider.RunCyclic ||
    operation.operation_id() != "moonecat.safeop-readonly-pdo" ||
    operation.revision() != 2 ||
    operation.result_schema_id() !=
    "moonecat.safeop-readonly-pdo-result.v2" ||
    operation.cleanup() != @isochronon_provider.ReturnToPreOperational ||
    operation.budget().max_devices() != 1 ||
    operation.budget().max_cycles() != Some(1000) ||
    operation.budget().max_evidence_events() != Some(16384) ||
    operation.assurance_scopes() != [
      "moonecat.safeop-readonly-pdo", "moonecat.safeop-wkc",
    ] ||
    bundle.operation_effects() != [
      @activation.MutateVolatileExternalState,
      @activation.OpenExternalInterface,
      @activation.TransmitExternalData,
    ] ||
    composition.assurance_policy().admission_operation() !=
    operation.assurance_scopes()[0] {
    abort("stack-owned MoonECAT SafeOp contract changed")
  }
  [
    composition.digest_hex(),
    composition.provider_manifest_digest(),
    composition.assurance_policy().digest_hex(),
    bundle.digest_hex(),
    operation.digest(),
    operation.capture_filter().digest_hex(),
  ]
}

///|
pub fn provider_catalog_digest() -> String {
  let composition = try! @composition.default_workbench_composition()
  if composition.provider_count() != 2 || composition.backend_count() != 1 {
    abort("default offline provider catalog shape changed")
  }
  composition.provider_catalog_digest()
}

///|
pub fn default_offline_run_artifact_digest() -> String {
  let app = try! @composition.default_workbench_application()
  let project = app.project()
  let session_id = "external-provider-composition"
  ignore(
    try! app.start({
      schema: "isochronon.workbench.start-run.v1",
      session_id,
      expected_activated_digest: project.activated_digest,
    }),
  )
  let mut run = app.run(cursor=1L)
  let mut remaining = 64
  while run.state == @workbench_api.RunActive && remaining > 0 {
    run = try! app.poll({
      schema: "isochronon.workbench.poll-run.v1",
      session_id,
    })
    remaining = remaining - 1
  }
  if run.state != @workbench_api.RunCompleted ||
    run.assignment_count != 1 ||
    remaining == 0 {
    abort("default offline provider run did not terminate exactly")
  }
  guard run.terminal_artifact_digest is Some(digest) else {
    abort("default offline provider run did not publish an artifact")
  }
  digest
}
