///|
pub fn stack_owned_moonecat_composition_contract() -> Array[String] {
  let composition = try! @composition.default_moonecat_identity_composition()
  let operation = composition.operation_contract()
  let filter = operation.capture_filter()
  if composition.provider_package_id() !=
    "mokomoking2501/MoonECAT/isochronon_provider" ||
    composition.provider_id() != "moonecat" ||
    operation.operation_id() != "inspect-bus-identity" ||
    operation.result_schema_id() != "moonecat.inspect-bus-identity.result.v1" ||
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
    composition.operation_effects() !=
    [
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
pub fn stack_owned_moonecat_full_run_contract() -> Array[String] {
  let modes = [@model.Simulation, @model.Replay, @model.Fault, @model.Native]
  let expected_backends = [
    "lockwire.simulation", "lockwire.replay", "lockwire.fault-over-simulation", "native.npcap",
  ]
  let output : Array[String] = []
  let mut expected_plan_digest = ""
  let mut expected_revision_digest = ""
  for index, mode in modes {
    let composition = try! @composition.exact_vt_ex_ca20_full_run_project_composition(
      mode,
    )
    let operation = composition.operation_contract()
    let live_assurance_plan = composition.live_assurance_plan()
    let network_plan = composition.network_plan()
    let base_coe_probe = composition.base_coe_probe()
    let revision_digest = composition.revision_record().digest_hex()
    if operation.operation_id() != "moonecat.run-cyclic" ||
      operation.revision() != 5 ||
      operation.result_schema_id() != "moonecat.run-cyclic-result.v4" ||
      composition.provider_manifest_id() != "moonecat.run-cyclic.manifest.v3" ||
      composition.provider_manifest_revision() != 3 ||
      base_coe_probe.digest() !=
      composition.asset_bundle().base_coe_probe().digest() ||
      base_coe_probe.completion_cycle_budget() != 8 ||
      live_assurance_plan.entries().length() != 9 ||
      live_assurance_plan
      .entries_for_track(@composition.V1OpPdoCoeTrack)
      .length() !=
      7 ||
      live_assurance_plan
      .entries_for_track(@composition.V2DistributedClocksTrack)
      .length() !=
      2 ||
      live_assurance_plan.protocol_result_schema_id() !=
      "moonecat.run-cyclic-result.v4" ||
      operation.cleanup() != @isochronon_provider.ReturnToInit ||
      composition.operation_effects() !=
      [
        @activation.DrivePhysicalOutput,
        @activation.MutateVolatileExternalState,
        @activation.OpenExternalInterface,
        @activation.TransmitExternalData,
      ] ||
      composition.selected_mode() != mode ||
      composition.runnable().activated().plan().backend_id().value() !=
      expected_backends[index] ||
      !composition.runnable().activated().runner_assignments().is_empty() ||
      network_plan.schema_id() != "moonecat.ethercat-network-plan.v4" ||
      network_plan.eni_plan().project_revision_digest() != revision_digest {
      abort("stack-owned MoonECAT full-run contract changed")
    }
    if index == 0 {
      expected_plan_digest = network_plan.digest()
      expected_revision_digest = revision_digest
      output.push(composition.asset_bundle().digest_hex())
      output.push(composition.provider_manifest_digest())
      output.push(composition.assurance_policy().digest_hex())
      output.push(live_assurance_plan.digest_hex())
      output.push(operation.digest())
      output.push(base_coe_probe.digest())
      output.push(expected_plan_digest)
      output.push(expected_revision_digest)
    } else if network_plan.digest() != expected_plan_digest ||
      revision_digest != expected_revision_digest {
      abort("full-run backend selection changed project or network plan truth")
    }
    output.push(composition.runnable().pin().digest_hex())
    output.push(composition.digest_hex())
  }
  output
}

///|
pub fn fixed_npcap_preflight_public_contract_shape() -> Array[String] {
  [
    @fixed_npcap_target.fixed_npcap_target_identity,
    @fixed_npcap_target.FixedNpcapPreflightReady.label(),
    @fixed_npcap_target.FixedNpcapPreflightRejected.label(),
    @fixed_npcap_target.LinkOffline.label(),
  ]
}

///|
pub fn inspect_fixed_npcap_preflight_result(
  result : @fixed_npcap_target.FixedNpcapPreflightResult,
) -> Array[String] {
  let artifact = result.artifact()
  [
    artifact.status().label(),
    artifact.digest_hex(),
    artifact.binding_digest().unwrap_or(""),
    artifact.catalog_digest().unwrap_or(""),
    artifact.issues().map(issue => issue.label()).join(","),
    result.is_ready().to_string(),
  ]
}

///|
pub fn stack_owned_moonecat_full_run_fixture_contract() -> Array[String] {
  let report = try! @full_run_fixture.run_moonecat_full_run_fixture(
    @model.Simulation,
  )
  if report.terminal() != "completed" ||
    report.cycle_count() != 8 ||
    report.assessment_count() != 9 ||
    !report.link_terminal() ||
    !report.session_id().contains(report.program_digest()) ||
    !report.text().contains("live_connected=false") ||
    !report.text().contains("runtime_verified=false") ||
    !report.text().contains("physical_output_verified=false") ||
    !report.text().contains("wire_timing_verified=false") {
    abort("external full-run fixture crossed its public no-live boundary")
  }
  [
    report.program_digest(),
    report.run_configuration_digest(),
    report.permit_digest(),
    report.bundle_digest(),
    report.provider_artifact_digest(),
    report.trace_artifact_digest(),
  ]
}

///|
pub fn stack_owned_moonecat_workbench_verification_contract() -> Array[String] {
  let app = try! @composition.default_workbench_application()
  let registration = try! @composition.moonecat_full_run_verification_registration(launch_fn=server_nonce => {
      @full_run_fixture.execute_moonecat_full_run_fixture(
        @model.Native,
        run_nonce=server_nonce,
      ) catch {
        @full_run_fixture.InvalidMoonEcatFullRunFixture(detail) =>
          raise @application.InvalidApplicationState(
            "external fixture launch: " + detail,
          )
      }
    },
  )
  let surface = try! app.install_ethercat_verification(registration)
  let response = try! app.submit_ethercat_action({
    schema: "isochronon.workbench.ethercat-action.v1",
    request_id: "external-moonecat-verification",
    action: @workbench_api.EtherCatVerifyRun,
    expected_project_revision_digest: surface.project_revision_digest,
    expected_runnable_digest: surface.runnable_digest,
    expected_operation_digest: surface.run_control.operation_digest,
    target_identity: surface.target_identity,
    device_node_id: None,
    object_index: None,
    object_subindex: None,
    input_digest: None,
    permit_digest: None,
    grant_digest: None,
  })
  let verification = app.verification()
  if response.disposition != @workbench_api.EtherCatActionCompleted ||
    !response.executed ||
    verification.authorization_status != "accepted" ||
    verification.terminal != Some("completed") ||
    verification.assessments.length() != 9 ||
    verification.assessments.any(item => item.status != "incomplete") ||
    !verification.claims.is_empty() {
    abort("external Workbench verification crossed its no-live boundary")
  }
  guard response.artifact_digest is Some(bundle_digest) &&
    verification.permit_digest is Some(permit_digest) &&
    verification.runnable_digest is Some(runnable_digest) else {
    abort("external Workbench verification lost exact provenance")
  }
  [bundle_digest, permit_digest, runnable_digest]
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
