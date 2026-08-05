///|
test "exact SafeOp project closes one operation-only native runnable" {
  let composition = try! exact_vt_ex_ca20_safeop_project_composition()
  let record = composition.revision_record()
  let runnable = composition.runnable()
  let activated = runnable.activated()
  let plan = activated.plan()
  @debug.assert_eq(record.document().id().value(), "moonecat-safeop-readonly")
  @debug.assert_eq(record.pin().revision().value(), 1L)
  assert_true(record.matches_activated(activated))
  @debug.assert_eq(record.selected_assets().length(), 4)
  let returned_assets = record.selected_assets()
  returned_assets.clear()
  @debug.assert_eq(record.selected_assets().length(), 4)
  @debug.assert_eq(plan.preset_id(), "safeop-readonly")
  @debug.assert_eq(plan.mode(), @model.Native)
  @debug.assert_eq(plan.target(), @model.NativeHost)
  @debug.assert_eq(plan.backend_id().value(), "native.npcap")
  @debug.assert_eq(plan.deployment_ids(), ["safeop-observation-on-axis"])
  @debug.assert_eq(plan.task_binding_ids(), ["safeop-observation-cycle-binding"])
  @debug.assert_eq(activated.inspection().runner_requirements().length(), 0)
  @debug.assert_eq(activated.inspection().runner_assignments().length(), 0)
  @debug.assert_eq(activated.runner_assignments().length(), 0)
  guard record.document().deployment("safeop-observation-on-axis")
    is Some(deployment) &&
    deployment.task_bindings() is [binding] else {
    fail("expected exact SafeOp deployment")
  }
  assert_true(binding.protocol_role_binding_ids().is_empty())
  let budget = plan.resolved_budget()
  @debug.assert_eq(
    budget.max_trace_events(),
    @ar7v_contract.ar7m7_safeop_max_trace_events,
  )
  @debug.assert_eq(budget.max_frames(), @ar7v_contract.ar7m7_safeop_max_frames)
  @debug.assert_eq(budget.max_frame_octets(), 2048)
  @debug.assert_eq(
    budget.max_duration_ns(),
    @ar7v_contract.ar7m7_safeop_run_deadline_ns,
  )
  let capture_policy = try! @pcapng.PcapngCapturePolicy::verification_target(
    "\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
  )
  @debug.assert_eq(capture_policy.max_duration_seconds(), 30)
  @debug.assert_eq(capture_policy.max_packets(), 8192)
  @debug.assert_eq(capture_policy.max_blocks(), 16_384)
  assert_true(
    budget.max_duration_ns() <=
    capture_policy.max_duration_seconds().to_int64() * 1_000_000_000L,
  )
  assert_eq(budget.max_frames(), capture_policy.max_packets())
  assert_eq(
    composition.asset_bundle().policy().max_evidence_events(),
    @ar7v_contract.ar7m7_safeop_max_evidence_events,
  )
  let links = activated.inspection().resolved_links()
  guard links is [link] else { fail("expected one exact SafeOp link") }
  @debug.assert_eq(link.link_requirement_id(), "ethercat-link")
  @debug.assert_eq(link.backend_id().value(), "native.npcap")
  @debug.assert_eq(
    composition.provider_manifest_id(),
    "moonecat.safeop-readonly-pdo.manifest.v1",
  )
  @debug.assert_eq(composition.provider_manifest_revision(), 1)
  @debug.assert_eq(
    composition.provider_manifest_digest(),
    "0f7aa498337a62a48cd242dffc417221311fb95c869d2b8c500f0c89a645877f",
  )
  @debug.assert_eq(
    composition.assurance_policy().digest_hex(),
    "a4058c33cf0257960e80e8f1b418ffecbf9fb91a728fcde32a03107d0dd290cf",
  )
  @debug.assert_eq(
    composition.digest_hex(),
    "5cb616e0a07137385690b9d277342e0ef332fc6bcedfc2f78d7c0124c19d31e8",
  )
  @debug.assert_eq(
    try! exact_vt_ex_ca20_safeop_project_composition().digest_hex(),
    composition.digest_hex(),
  )
}

///|
test "SafeOp assurance policy keeps link PDO and WKC scopes atomic" {
  let policy = try! moonecat_safeop_assurance_policy()
  @debug.assert_eq(
    policy.policy_id(),
    "policy.moonecat.windows-npcap.safeop-readonly-pdo",
  )
  @debug.assert_eq(policy.admission_operation(), "moonecat.safeop-readonly-pdo")
  @debug.assert_eq(policy.admission_environment(), "windows-npcap.i226v-2")
  let requirements = policy.requirements()
  @debug.assert_eq(requirements.length(), 3)
  for
    operation in [
      "lockwire.windows-npcap.link-io", "moonecat.safeop-readonly-pdo", "moonecat.safeop-wkc",
    ] {
    assert_true(
      requirements.any(requirement => {
        requirement.operation() == operation &&
        requirement.environment() == "windows-npcap.i226v-2" &&
        requirement.verifier_id() == "moonecat.safeop.verifier.v1"
      }),
    )
  }
  requirements.clear()
  @debug.assert_eq(policy.requirements().length(), 3)
}

///|
test "SafeOp catalog rejects missing duplicate ambiguous and runner injection" {
  let bundle = try! exact_vt_ex_ca20_safeop_asset_bundle()
  let manifest = moonecat_safeop_provider_manifest(bundle)
  let policy = try! moonecat_safeop_assurance_policy()
  let project = moonecat_safeop_project(bundle, manifest, policy)
  let revision = try! @document.ProjectRevision::new(1L)
  let base = moonecat_safeop_catalog(bundle, manifest)
  let missing = try! @activation.ProjectCompilationCatalog::new(
    generation=base.pin().generation(),
    object_contracts=base.object_contracts(),
    protocols=base.protocols(),
    profiles=base.profiles(),
    provider_manifests=[],
    backends=base.backends(),
    runners=[],
    runner_assignments=[],
  )
  let missing_inspection = @activation.inspect_project(
    project, revision, missing, "safeop-readonly",
  )
  assert_false(missing_inspection.passes())
  assert_true(
    missing_inspection
    .rejections()
    .any(item => item.code() == @activation.MissingProviderManifest),
  )
  let duplicate_manifests = base.provider_manifests()
  duplicate_manifests.push(duplicate_manifests[0])
  try {
    ignore(
      @activation.ProjectCompilationCatalog::new(
        generation=base.pin().generation(),
        object_contracts=base.object_contracts(),
        protocols=base.protocols(),
        profiles=base.profiles(),
        provider_manifests=duplicate_manifests,
        backends=base.backends(),
        runners=[],
        runner_assignments=[],
      ),
    )
    fail("duplicate SafeOp manifest was accepted")
  } catch {
    @activation.DuplicateRegistration(_, _) => ()
    error => fail("unexpected duplicate manifest error: \{Repr(error)}")
  }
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
      budget=moonecat_safeop_budget(),
    ),
  )
  let ambiguous = try! @activation.ProjectCompilationCatalog::new(
    generation=base.pin().generation(),
    object_contracts=base.object_contracts(),
    protocols=base.protocols(),
    profiles=base.profiles(),
    provider_manifests=base.provider_manifests(),
    backends=ambiguous_backends,
    runners=[],
    runner_assignments=[],
  )
  let ambiguous_inspection = @activation.inspect_project(
    project, revision, ambiguous, "safeop-readonly",
  )
  assert_false(ambiguous_inspection.passes())
  assert_true(
    ambiguous_inspection
    .rejections()
    .any(item => item.code() == @activation.AmbiguousBackend),
  )
  let runner = try! @activation.RunnerOffer::new(
    runner_id="forbidden.safeop.runner",
    provider_id="moonecat",
    backend_ids=["native.npcap"],
    modes=[@model.Native],
    targets=[@model.NativeHost],
  )
  let injected = try! @activation.ProjectCompilationCatalog::new(
    generation=base.pin().generation(),
    object_contracts=base.object_contracts(),
    protocols=base.protocols(),
    profiles=base.profiles(),
    provider_manifests=base.provider_manifests(),
    backends=base.backends(),
    runners=[runner],
    runner_assignments=[
      try! @activation.RunnerAssignmentOffer::new(
        revision_pin=@document.ProjectRevisionPin::new(project, revision),
        preset_id="safeop-readonly",
        deployment_id="safeop-observation-on-axis",
        task_binding_id="safeop-observation-cycle-binding",
        protocol_role_binding_id="ethercat-controller",
        runner_id="forbidden.safeop.runner",
        backend_id="native.npcap",
      ),
    ],
  )
  let injected_inspection = @activation.inspect_project(
    project, revision, injected, "safeop-readonly",
  )
  assert_false(injected_inspection.passes())
  assert_true(
    injected_inspection
    .rejections()
    .any(item => item.code() == @activation.UnconsumedRunnerAssignment),
  )
}

///|
test "SafeOp resolver rejects the historical identity project closure" {
  let exact = try! exact_vt_ex_ca20_safeop_project_composition()
  let historical = try! default_verification_runnable()
  let historical_record = try! @storage.ProjectRevisionRecord::new(
    default_project(),
    historical.activated(),
  )
  try {
    ignore(
      resolve_moonecat_safeop_project_composition(
        historical_record,
        historical,
        exact.asset_bundle(),
      ),
    )
    fail("historical identity closure was accepted as SafeOp")
  } catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected SafeOp mismatch error: \{Repr(error)}")
  }
}

///|
test "SafeOp exact resolver rejects an otherwise valid expanded catalog" {
  let exact = try! exact_vt_ex_ca20_safeop_project_composition()
  let bundle = exact.asset_bundle()
  let manifest = moonecat_safeop_provider_manifest(bundle)
  let policy = try! moonecat_safeop_assurance_policy()
  let project = moonecat_safeop_project(bundle, manifest, policy)
  let revision = try! @document.ProjectRevision::new(1L)
  let base = moonecat_safeop_catalog(bundle, manifest)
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
    object_contracts=base.object_contracts(),
    protocols=base.protocols(),
    profiles=base.profiles(),
    provider_manifests=manifests,
    backends=base.backends(),
    runners=[],
    runner_assignments=[],
  )
  let inspection = @activation.inspect_project(
    project, revision, expanded, "safeop-readonly",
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
      service_budget=moonecat_safeop_budget(),
    ),
    now_ns=1L,
  )
  try {
    ignore(
      resolve_moonecat_safeop_project_composition(record, runnable, bundle),
    )
    fail("expanded catalog was accepted as the exact SafeOp composition")
  } catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected expanded catalog error: \{Repr(error)}")
  }
}
