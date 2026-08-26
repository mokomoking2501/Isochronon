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
    "moonecat.run-cyclic.manifest.v3",
  )
  @debug.assert_eq(composition.provider_manifest_revision(), 3)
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
    composition.base_coe_probe().digest(),
    plan_template.base_coe_probe().digest(),
  )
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
      #|ae25c8a774a6bac3df383ba8a8c14b19eb707909bb1e2bccd73a088b8a9623ca
    ),
  )
  inspect(
    composition.provider_manifest_digest(),
    content=(
      #|6b3c46e6c6023a9925f881df54892ced86cebdfc537bf16ab0e53305cf044845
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
      #|89104cb5eeb7bb6abab52b78b96eac9185696fb2e9293895706e5057631dccc7
    ),
  )
  inspect(
    network_plan.digest(),
    content=(
      #|4802ca2498be2e8fadd0fff3404e8e3563a8cabf8ab5631fbb98a79ecd8cf338
    ),
  )
  inspect(
    runnable.pin().digest_hex(),
    content=(
      #|2f17c4a177a1701d97c8abb066ef7623c8ed5dd3f77f592aac24a3a53a5bebf6
    ),
  )
  inspect(
    composition.digest_hex(),
    content=(
      #|a5e0fe1145300455b0e8e9a7c4a56fa29a5f9bd3f74a873567976f20d7e76d82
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
      #|12732963fcb5f8d0e6f008d3673f26fc1686b4ebd92340d2ee6fa761423490e1,771f9aad250a425657724f1c4cc7c7615a28fd7ae3fe8435c99ae448b2a649e1,ffabb03fec356f2cae5a6efbb075f020cb7ae472e254dd994f583a75729de638,2f17c4a177a1701d97c8abb066ef7623c8ed5dd3f77f592aac24a3a53a5bebf6
    ),
  )
  inspect(
    compositions.map(composition => composition.digest_hex()).join(","),
    content=(
      #|a113af4bd2acfaf0297d24975f73d7c8c38382a2cb5c4b4468cc22848e54f455,ed5d8f58aad063e40d605dfdb63503e367712c6e533251e0bca79206b3ce3faf,dfe943d304a71080161af13c32ba6ae2767d53d7eff63e84ad3592c4c746d7b0,a5e0fe1145300455b0e8e9a7c4a56fa29a5f9bd3f74a873567976f20d7e76d82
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
