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
  @debug.assert_eq(record.selected_assets().length(), 2)
  @debug.assert_eq(document.dependencies().object_contracts().length(), 0)
  @debug.assert_eq(document.dependencies().protocols().length(), 0)
  @debug.assert_eq(document.protocol_role_bindings().length(), 0)
  @debug.assert_eq(document.dependencies().profiles().length(), 1)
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
  @debug.assert_eq(operation.revision(), 4)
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
    "moonecat.run-cyclic.manifest.v1",
  )
  @debug.assert_eq(composition.provider_manifest_revision(), 1)
  @debug.assert_eq(composition.provider_manifest_digest().length(), 64)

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
  @debug.assert_eq(
    composition.asset_bundle().digest_hex(),
    "2401b502098be663ed8218fc45dd2fc15d4c10485b31f95089e29b2f398f15f4",
  )
  @debug.assert_eq(
    composition.provider_manifest_digest(),
    "ded7baf2181d346d75fc7d950a63703a8a2df372ab1abfc8701c0111bc0c17f4",
  )
  @debug.assert_eq(
    composition.assurance_policy().digest_hex(),
    "583c40f175fe332e99b4fa394016f96d4246e06f164e0291a8e2bab1a223ab63",
  )
  @debug.assert_eq(
    record.digest_hex(),
    "03d00920b496dc513643213bc5fd9e1005be5c0524000967a3d0af3d15653806",
  )
  @debug.assert_eq(
    network_plan.digest(),
    "8ecf0bf0021863152dad8533135fa48ca7e34ea547830d99bd958e312157603e",
  )
  @debug.assert_eq(
    runnable.pin().digest_hex(),
    "dc7f4a9e13928c27f65db7fef1f95c2ec812e7290933e187e51a8a04a9856233",
  )
  @debug.assert_eq(
    composition.digest_hex(),
    "c16d4c9efd72d5d6bf23d25e5bb22ac53a50201f778656569f110a2d1a8a582e",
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
  let expected_runnables = [
    "b9829872c7bd05fb19125224a0e34292f383c90b05e391adfe82127d7b69551a", "e5162abc8bd191815aa0c8fb99c96e7a152731d672aa1354d077151a0252fcc6",
    "7175bc6351a1ec419023100b792fdd966aaf2f815090b5b51f3a2d6c6ee9644f", "dc7f4a9e13928c27f65db7fef1f95c2ec812e7290933e187e51a8a04a9856233",
  ]
  let expected_compositions = [
    "8a73a6cef01d0bb126633b47dcfd9c4c2b5479b0cc90be951fae9ca1f2f0a806", "cae7703875a25436f536c22ff410f3ce26befbb943110a106627ef909adaa114",
    "03a220d27cd3434abee7a1faf1373dde30e5a5d8cfd6203c6235d274faf9e122", "c16d4c9efd72d5d6bf23d25e5bb22ac53a50201f778656569f110a2d1a8a582e",
  ]
  let compositions = modes.map(mode => {
    try! exact_vt_ex_ca20_full_run_project_composition(mode)
  })
  let first = compositions[0]
  for index, composition in compositions {
    @debug.assert_eq(composition.selected_mode(), modes[index])
    @debug.assert_eq(
      composition.runnable().pin().digest_hex(),
      expected_runnables[index],
    )
    @debug.assert_eq(composition.digest_hex(), expected_compositions[index])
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
  @debug.assert_eq(policy.admission_operation(), "moonecat.cyclic-rxpdo")
  @debug.assert_eq(policy.admission_environment(), "windows-npcap.i226v-2")
  let requirements = policy.requirements()
  @debug.assert_eq(requirements.length(), 5)
  for
    operation in [
      "moonecat.cyclic-rxpdo", "moonecat.cyclic-txpdo", "moonecat.cyclic-wkc", "moonecat.dc-register-configuration",
      "moonecat.dc-register-lock",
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
test "full-run resolver rejects SafeOp and selected-mode substitution" {
  let full = try! exact_vt_ex_ca20_full_run_project_composition(@model.Native)
  let safeop = try! exact_vt_ex_ca20_safeop_project_composition()
  try {
    ignore(
      resolve_moonecat_full_run_project_composition(
        safeop.revision_record(),
        safeop.runnable(),
        full.asset_bundle(),
        @model.Native,
      ),
    )
    fail("historical SafeOp closure was accepted as full-run r4")
  } catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected SafeOp/full-run mismatch error: \{Repr(error)}")
  }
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
