///|
test "full-run native composition closes project runnable operation and plan" {
  let composition = try! exact_vt_ex_ca20_full_run_project_composition(
    @model.Native,
  )
  let record = composition.revision_record()
  let runnable = composition.runnable()
  let activated = runnable.activated()
  let run_profile_plan = activated.plan()
  let document = record.document()
  @debug.assert_eq(document.id().value(), "moonecat-full-run")
  @debug.assert_eq(record.pin().revision().value(), 1L)
  assert_true(record.matches_activated(activated))
  @debug.assert_eq(record.selected_assets().length(), 3)
  @debug.assert_eq(document.dependencies().object_contracts().length(), 0)
  @debug.assert_eq(document.dependencies().protocols().length(), 0)
  @debug.assert_eq(document.protocol_role_bindings().length(), 0)
  @debug.assert_eq(document.dependencies().profiles().length(), 2)
  @debug.assert_eq(document.dependencies().providers().length(), 1)
  guard document.deployment("full-run-on-axis") is Some(deployment) &&
    deployment.task_bindings() is [task_binding] else {
    fail("expected exact full-run operation-only deployment")
  }
  @debug.assert_eq(deployment.device_id(), "ethercat-axis")
  @debug.assert_eq(task_binding.protocol_role_binding_ids(), [])
  @debug.assert_eq(run_profile_plan.preset_id(), "full-run-native")
  @debug.assert_eq(run_profile_plan.mode(), @model.Native)
  @debug.assert_eq(run_profile_plan.target(), @model.NativeHost)
  @debug.assert_eq(run_profile_plan.backend_id().value(), "native.npcap")
  @debug.assert_eq(run_profile_plan.deployment_ids(), ["full-run-on-axis"])
  @debug.assert_eq(run_profile_plan.task_binding_ids(), [
    "full-run-cycle-binding",
  ])
  @debug.assert_eq(activated.inspection().runner_requirements().length(), 0)
  @debug.assert_eq(activated.inspection().runner_assignments().length(), 0)
  @debug.assert_eq(activated.runner_assignments().length(), 0)
  guard activated.inspection().resolved_links() is [link] else {
    fail("expected one exact full-run link")
  }
  @debug.assert_eq(link.link_requirement_id(), "ethercat-full-run-link")
  @debug.assert_eq(link.backend_id().value(), "native.npcap")

  let operation = composition.operation_contract()
  @debug.assert_eq(operation.operation_id(), "moonecat.run-cyclic")
  @debug.assert_eq(operation.revision(), 5)
  @debug.assert_eq(
    operation.result_schema_id(),
    "moonecat.run-cyclic-result.v4",
  )
  @debug.assert_eq(composition.operation_effects(), [
    @activation.DrivePhysicalOutput,
    @activation.MutateVolatileExternalState,
    @activation.OpenExternalInterface,
    @activation.TransmitExternalData,
  ])
  @debug.assert_eq(
    composition.provider_manifest_id(),
    "moonecat.run-cyclic.manifest.v2",
  )
  @debug.assert_eq(composition.provider_manifest_revision(), 2)
  @debug.assert_eq(composition.provider_manifest_digest().length(), 64)
  let live_assurance_plan = composition.live_assurance_plan()
  @debug.assert_eq(
    live_assurance_plan.schema_id(),
    "isochronon.moonecat-full-run-live-assurance-plan.v1",
  )
  @debug.assert_eq(live_assurance_plan.entries().length(), 9)
  @debug.assert_eq(
    live_assurance_plan.protocol_operation_digest(),
    operation.digest(),
  )

  let network_plan = composition.network_plan()
  let plan_template = composition.asset_bundle().plan_template()
  @debug.assert_eq(
    network_plan.eni_plan().project_revision_digest(),
    record.digest_hex(),
  )
  @debug.assert_eq(
    network_plan.eni_plan().activated_eni_digest(),
    plan_template.eni_digest(),
  )
  @debug.assert_eq(
    network_plan.eni_plan().link().digest(),
    plan_template.link_digest(),
  )
  @debug.assert_eq(
    network_plan.policy_digest(),
    plan_template.network_policy_digest(),
  )
  @debug.assert_eq(
    network_plan.schema_id(),
    "moonecat.ethercat-network-plan.v4",
  )
  @debug.assert_eq(composition.selected_mode(), @model.Native)
  inspect(
    composition.asset_bundle().digest_hex(),
    content=(
      #|e417e0002ecf822a184e172234ec991d8eaabc07bd8e51cd081b58195a4e7178
    ),
  )
  inspect(
    composition.provider_manifest_digest(),
    content=(
      #|2190230e25b6a5e70af94b5006191afc3b9be44dd26bb52b7d6b455149b7371d
    ),
  )
  inspect(
    composition.live_assurance_plan().digest_hex(),
    content=(
      #|9254ace2dc3c95a308b387179134e70442f0908c9b8a453ceda83c1804ebcffb
    ),
  )
  inspect(
    composition.assurance_policy().digest_hex(),
    content=(
      #|dadad49c323f08670f2817a83d3847b9ab3b0a1fc444aa2852e548cb66fa1aa3
    ),
  )
  inspect(
    record.digest_hex(),
    content=(
      #|23a4f28034686fdeff57c10b19268447e4216fb354decad52dcbac54d487cf22
    ),
  )
  inspect(
    network_plan.digest(),
    content=(
      #|4c573ab9218cf432ee64515a2aa095c0c7112743391da6ed4afe45e9478a592e
    ),
  )
  inspect(
    runnable.pin().digest_hex(),
    content=(
      #|d801a598e698454a662cd3260cb31b4add5484587ddf8b8890d941f31f12d0a2
    ),
  )
  inspect(
    composition.digest_hex(),
    content=(
      #|96e807590b26cb5b248db6ab8a7c7be01d6a6dc85b31d858f067f6f0ad2a5356
    ),
  )
  @debug.assert_eq(
    try! exact_vt_ex_ca20_full_run_project_composition(@model.Native).digest_hex(),
    composition.digest_hex(),
  )
}

///|
test "full-run backend modes are pre-run selections over one immutable plan" {
  let modes = [@model.Simulation, @model.Replay, @model.Fault, @model.Native]
  let expected_backends = [
    "lockwire.simulation", "lockwire.replay", "lockwire.fault-over-simulation", "native.npcap",
  ]
  let compositions = modes.map(mode => {
    try! exact_vt_ex_ca20_full_run_project_composition(mode)
  })
  inspect(
    compositions
    .map(composition => composition.runnable().pin().digest_hex())
    .join(","),
    content=(
      #|6959d7a18be020977f1f58044b94cbb91148d1aab75452801e3e08130265e348,769f208d69aff75cc828161764dfcc8163801dfdd2d08ea77eb2c925eba7dcd7,65d3740c9658496220af03406e1041384437368997f24d01338826410f5aa946,d801a598e698454a662cd3260cb31b4add5484587ddf8b8890d941f31f12d0a2
    ),
  )
  inspect(
    compositions.map(composition => composition.digest_hex()).join(","),
    content=(
      #|28bd20881558d9e209f6fc884a79371ff1962071414d73230286d3dfc77609de,968c2dc7ba5c3f8e6cfdb6770980d1b013e04d6ac6189e3f4c687e9d0cead1d3,4a3f0c02f696bb8dad0118d269fc3a2b05dd7fe477bd0b9b3bb4df83dcc20dea,96e807590b26cb5b248db6ab8a7c7be01d6a6dc85b31d858f067f6f0ad2a5356
    ),
  )
  let first = compositions[0]
  for index, composition in compositions {
    @debug.assert_eq(composition.selected_mode(), modes[index])
    @debug.assert_eq(
      composition.runnable().activated().plan().backend_id().value(),
      expected_backends[index],
    )
    @debug.assert_eq(
      composition.revision_record().pin().document_digest().to_hex(),
      first.revision_record().pin().document_digest().to_hex(),
    )
    @debug.assert_eq(
      composition.asset_bundle().digest_hex(),
      first.asset_bundle().digest_hex(),
    )
    @debug.assert_eq(
      composition.provider_manifest_digest(),
      first.provider_manifest_digest(),
    )
    @debug.assert_eq(
      composition.assurance_policy().digest_hex(),
      first.assurance_policy().digest_hex(),
    )
    @debug.assert_eq(
      composition.network_plan().digest(),
      first.network_plan().digest(),
    )
    @debug.assert_eq(
      composition.runnable().activated().runner_assignments().length(),
      0,
    )
  }
  for index in 0..<compositions.length() {
    for other in (index + 1)..<compositions.length() {
      assert_true(
        compositions[index].runnable().pin().digest_hex() !=
        compositions[other].runnable().pin().digest_hex(),
      )
      assert_true(
        compositions[index].digest_hex() != compositions[other].digest_hex(),
      )
    }
  }
}

///|
test "full-run assurance policy remains atomic and unfulfilled" {
  let policy = try! moonecat_full_run_assurance_policy()
  @debug.assert_eq(policy.policy_id(), "policy.moonecat.windows-npcap.full-run")
  @debug.assert_eq(policy.revision(), 2)
  @debug.assert_eq(policy.admission_operation(), "moonecat.cyclic-rxpdo")
  @debug.assert_eq(policy.admission_environment(), "windows-npcap.i226v-2")
  let requirements = policy.requirements()
  @debug.assert_eq(requirements.length(), 9)
  for
    operation in [
      "cia402.safe-output-effect", "lockwire.windows-npcap.link-io", "moonecat.base-coe",
      "moonecat.cyclic-rxpdo", "moonecat.cyclic-txpdo", "moonecat.cyclic-wkc", "moonecat.dc-register-configuration",
      "moonecat.dc-register-lock", "moonecat.esm-op",
    ] {
    assert_true(
      requirements.any(requirement => requirement.operation() == operation),
    )
  }
  for requirement in requirements {
    @debug.assert_eq(requirement.environment(), "windows-npcap.i226v-2")
    @debug.assert_eq(requirement.verifier_id(), "moonecat.full-run.verifier.v1")
  }
}

///|
test "full-run resolver rejects selected-mode substitution" {
  let full = try! exact_vt_ex_ca20_full_run_project_composition(@model.Native)
  try {
    ignore(
      resolve_moonecat_full_run_project_composition(
        full.revision_record(),
        full.runnable(),
        full.asset_bundle(),
        @model.Simulation,
      ),
    )
    fail("active native runnable was switched to simulation")
  } catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected pre-run mode mismatch error: \{Repr(error)}")
  }
}

///|
test "full-run exact resolver rejects expanded catalog and runner injection" {
  let bundle = try! exact_vt_ex_ca20_full_run_asset_bundle()
  let manifest = moonecat_full_run_provider_manifest(bundle)
  let policy = try! moonecat_full_run_assurance_policy()
  let project = moonecat_full_run_project(bundle, manifest, policy)
  let revision = try! @document.ProjectRevision::new(1L)
  let base = moonecat_full_run_catalog(bundle, manifest)
  let missing_provider = try! @activation.ProjectCompilationCatalog::new(
    generation=base.pin().generation(),
    object_contracts=[],
    protocols=[],
    profiles=base.profiles(),
    provider_manifests=[],
    backends=base.backends(),
    runners=[],
    runner_assignments=[],
  )
  let missing_inspection = @activation.inspect_project(
    project, revision, missing_provider, "full-run-native",
  )
  assert_false(missing_inspection.passes())
  assert_true(
    missing_inspection
    .rejections()
    .any(item => item.code() == @activation.MissingProviderManifest),
  )
  let ambiguous_backends = base.backends()
  ambiguous_backends.push(
    try! @activation.BackendOffer::new(
      backend_id="native.npcap.shadow",
      mode=@model.Native,
      target=@model.NativeHost,
      single_initiator=true,
      bounded_delay=true,
      total_order_delivery=true,
      partition_possible=false,
      clock_sync=@model.Windowed,
      budget=moonecat_full_run_budget(),
    ),
  )
  let ambiguous_catalog = try! @activation.ProjectCompilationCatalog::new(
    generation=base.pin().generation(),
    object_contracts=[],
    protocols=[],
    profiles=base.profiles(),
    provider_manifests=base.provider_manifests(),
    backends=ambiguous_backends,
    runners=[],
    runner_assignments=[],
  )
  let ambiguous_inspection = @activation.inspect_project(
    project, revision, ambiguous_catalog, "full-run-native",
  )
  assert_false(ambiguous_inspection.passes())
  assert_true(
    ambiguous_inspection
    .rejections()
    .any(item => item.code() == @activation.AmbiguousBackend),
  )
  let manifests = base.provider_manifests()
  manifests.push(
    try! @activation.ProviderManifestOffer::new(
      provider_id="unselected.provider",
      manifest_id="unselected.manifest",
      revision=1,
      digest="0".repeat(64),
    ),
  )
  let expanded = try! @activation.ProjectCompilationCatalog::new(
    generation=base.pin().generation(),
    object_contracts=[],
    protocols=[],
    profiles=base.profiles(),
    provider_manifests=manifests,
    backends=base.backends(),
    runners=[],
    runner_assignments=[],
  )
  let inspection = @activation.inspect_project(
    project, revision, expanded, "full-run-native",
  )
  assert_true(inspection.passes())
  let activated = try! @activation.activate_project(inspection)
  let record = try! @storage.ProjectRevisionRecord::new(project, activated)
  let runnable = try! @activation.promote_runnable_revision(
    activated,
    @activation.RuntimeAvailability::new(
      composition_pin=expanded.pin(),
      backend_ids=[try! @model.backend_id("native.npcap")],
      runner_ids=[],
      service_budget=moonecat_full_run_budget(),
    ),
    now_ns=1L,
  )
  try {
    ignore(
      resolve_moonecat_full_run_project_composition(
        record,
        runnable,
        bundle,
        @model.Native,
      ),
    )
    fail("expanded catalog was accepted as exact full-run composition")
  } catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected expanded full-run error: \{Repr(error)}")
  }

  let runner = try! @activation.RunnerOffer::new(
    runner_id="forbidden.full-run.runner",
    provider_id="moonecat",
    backend_ids=["native.npcap"],
    modes=[@model.Native],
    targets=[@model.NativeHost],
  )
  let injected = try! @activation.ProjectCompilationCatalog::new(
    generation=base.pin().generation(),
    object_contracts=[],
    protocols=[],
    profiles=base.profiles(),
    provider_manifests=base.provider_manifests(),
    backends=base.backends(),
    runners=[runner],
    runner_assignments=[
      try! @activation.RunnerAssignmentOffer::new(
        revision_pin=@document.ProjectRevisionPin::new(project, revision),
        preset_id="full-run-native",
        deployment_id="full-run-on-axis",
        task_binding_id="full-run-cycle-binding",
        protocol_role_binding_id="ethercat-controller",
        runner_id="forbidden.full-run.runner",
        backend_id="native.npcap",
      ),
    ],
  )
  let injected_inspection = @activation.inspect_project(
    project, revision, injected, "full-run-native",
  )
  assert_false(injected_inspection.passes())
  assert_true(
    injected_inspection
    .rejections()
    .any(item => item.code() == @activation.UnconsumedRunnerAssignment),
  )
}
