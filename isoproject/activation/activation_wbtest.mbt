///|
fn activation_digest(char : Char) -> String {
  char.to_string().repeat(64)
}

///|
fn activation_policy_ref() -> @isoassurance.AssurancePolicyRef {
  try! @isoassurance.AssurancePolicyRef::new(
    policy_id="policy.offline.fixture",
    revision=1,
    digest_hex=activation_digest('a'),
  )
}

///|
fn activation_project(
  mode : @model.RunMode,
  target : @model.RunTarget,
  select_contracts? : Bool = true,
) -> @model.ProjectDocument {
  let contracts = @isocontract.axis_authority_contracts()
  let protocol = @concord.axis_authority_protocol()
  try! @model.ProjectDocument::new(
    id="axis-project",
    name="Axis Project",
    devices=[
      try! @model.DeviceNode::new(id="controller", label="Controller"),
      try! @model.DeviceNode::new(
        id="axis",
        label="Axis",
        parent_id="controller",
      ),
    ],
    applications=[
      try! @model.Application::new(
        id="motion",
        label="Motion",
        object_contract_requirement_ids=if select_contracts {
          ["axis-contracts"]
        } else {
          []
        },
        protocol_requirement_ids=["axis-protocol"],
        profile_requirement_ids=["cia402-profile"],
      ),
    ],
    deployments=[
      try! @model.ApplicationDeployment::new(
        id="motion-on-axis",
        application_id="motion",
        device_id="axis",
        task_bindings=[
          try! @model.TaskBinding::new(
            id="cycle-binding",
            task_config_id="cycle",
            link_requirement_id="link",
            protocol_role_binding_ids=["axis-controller"],
          ),
        ],
      ),
    ],
    timing_requirements=[
      try! @model.TimingRequirement::new(
        id="one-ms",
        period_ns=1_000_000L,
        deadline_ns=900_000L,
      ),
    ],
    tasks=[
      try! @model.TaskConfig::new(id="cycle", timing_requirement_id="one-ms"),
    ],
    link_requirements=[
      try! @model.LinkRequirement::new(
        id="link",
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Causal,
        max_frame_octets=1518,
      ),
    ],
    protocol_role_bindings=[
      try! @model.ProtocolRoleBinding::new(
        id="axis-controller",
        protocol_requirement_id="axis-protocol",
        role="controller",
        device_id="axis",
        provider_requirement_id="cia402-provider",
      ),
    ],
    dependencies=try! @model.ProjectDependencies::new(
      object_contracts=[
        try! @model.ObjectContractRequirement::new(
          id="axis-contracts",
          contract_set_digest=contracts.digest_hex(),
        ),
      ],
      protocols=[
        try! @model.ProtocolRequirement::new(
          id="axis-protocol",
          protocol_id=protocol.protocol_id(),
          protocol_digest=protocol.digest_hex(),
        ),
      ],
      profiles=[
        try! @model.ProfileRequirement::new(
          id="cia402-profile",
          profile_id="cia402",
          revision=1,
          profile_digest=activation_digest('c'),
        ),
      ],
      providers=[
        try! @model.ProviderRequirement::new(
          id="cia402-provider",
          provider_id="provider.cia402",
          manifest_id="manifest.cia402",
          manifest_revision=1,
          manifest_digest=activation_digest('d'),
        ),
      ],
    ),
    run_presets=[
      try! @model.RunPreset::new(
        id="selected",
        mode~,
        target~,
        deployment_ids=["motion-on-axis"],
        assurance_policy=activation_policy_ref(),
        budget=try! @model.RunBudget::new(
          max_trace_events=1024,
          max_frames=256,
          max_frame_octets=1518,
          max_duration_ns=10_000_000L,
        ),
      ),
    ],
  )
}

///|
fn activation_catalog(
  project : @model.ProjectDocument,
  revision : @document.ProjectRevision,
  mode : @model.RunMode,
  target : @model.RunTarget,
  backend_ids : Array[String],
) -> ProjectCompilationCatalog {
  let contracts = @isocontract.axis_authority_contracts()
  let protocol = @concord.axis_authority_protocol()
  let backends : Array[BackendOffer] = []
  let runners : Array[RunnerOffer] = []
  let assignments : Array[RunnerAssignmentOffer] = []
  let revision_pin = @document.ProjectRevisionPin::new(project, revision)
  for backend_id in backend_ids {
    backends.push(
      try! BackendOffer::new(
        backend_id~,
        mode~,
        target~,
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Windowed,
        budget=try! @model.RunBudget::new(
          max_trace_events=2048,
          max_frames=512,
          max_frame_octets=2048,
          max_duration_ns=20_000_000L,
        ),
      ),
    )
    runners.push(
      try! RunnerOffer::new(
        runner_id="runner-" + backend_id,
        provider_id="provider.cia402",
        backend_ids=[backend_id],
        modes=[mode],
        targets=[target],
      ),
    )
    assignments.push(
      try! RunnerAssignmentOffer::new(
        revision_pin~,
        preset_id="selected",
        deployment_id="motion-on-axis",
        task_binding_id="cycle-binding",
        protocol_role_binding_id="axis-controller",
        runner_id="runner-" + backend_id,
        backend_id~,
      ),
    )
  }
  try! ProjectCompilationCatalog::new(
    generation=1L,
    object_contracts=[
      try! ObjectContractRegistration::new(
        requirement_id="axis-contracts",
        contracts~,
      ),
    ],
    protocols=[
      try! ProtocolRegistration::new(requirement_id="axis-protocol", protocol~),
    ],
    profiles=[
      try! ProfileOffer::new(
        profile_id="cia402",
        revision=1,
        digest=activation_digest('c'),
      ),
    ],
    provider_manifests=[
      try! ProviderManifestOffer::new(
        provider_id="provider.cia402",
        manifest_id="manifest.cia402",
        revision=1,
        digest=activation_digest('d'),
      ),
    ],
    backends~,
    runners~,
    runner_assignments=assignments,
  )
}

///|
test "inspection activation and offline runnable promotion share exact pins" {
  let project = activation_project(@model.Simulation, @model.Wasm)
  let revision = try! @document.ProjectRevision::new(3L)
  let catalog = activation_catalog(
    project,
    revision,
    @model.Simulation,
    @model.Wasm,
    ["sim-backend"],
  )
  let inspection = inspect_project(project, revision, catalog, "selected")
  assert_true(inspection.passes())
  assert_eq(inspection.resolved_dependencies().length(), 4)
  assert_true(
    inspection
    .resolved_dependencies()
    .any(dependency => {
      match dependency.identity() {
        ProviderManifestIdentity(provider_id, manifest_id) =>
          provider_id.value() == "provider.cia402" &&
          manifest_id.value() == "manifest.cia402"
        _ => false
      }
    }),
  )
  assert_eq(inspection.resolved_links().length(), 1)
  assert_eq(inspection.runner_requirements().length(), 1)
  assert_eq(inspection.runner_assignments().length(), 1)
  let activated = try! activate_project(inspection)
  let plan = activated.plan()
  assert_eq(plan.backend_id().value(), "sim-backend")
  assert_eq(
    activated.runner_assignments()[0].runner_id().value(),
    "runner-sim-backend",
  )
  let assignment = activated.runner_assignments()[0]
  assert_true(assignment.activated_pin().equals(activated.pin()))
  assert_eq(assignment.run_profile_plan_digest(), plan.digest_hex())
  assert_eq(assignment.resolved_link().deployment_id(), "motion-on-axis")
  assert_eq(assignment.resolved_link().task_binding_id(), "cycle-binding")
  let assignment_copy = activated.runner_assignments()
  assignment_copy.clear()
  assert_eq(activated.runner_assignments().length(), 1)
  let available = try! RuntimeAvailability::new(
    composition_pin=catalog.pin(),
    backend_ids=[try! @model.backend_id("sim-backend")],
    runner_ids=[try! @model.runner_id("runner-sim-backend")],
    service_budget=try! @model.RunBudget::new(
      max_trace_events=2048,
      max_frames=512,
      max_frame_octets=2048,
      max_duration_ns=20_000_000L,
    ),
  )
  let runnable = try! promote_runnable_revision(
    activated,
    available,
    now_ns=10L,
  )
  assert_true(runnable.pin().digest_hex().length() == 64)
}

///|
test "catalog and inspection identities ignore declaration order" {
  let project = activation_project(@model.Simulation, @model.Wasm)
  let revision = try! @document.ProjectRevision::new(1L)
  let first = activation_catalog(
    project,
    revision,
    @model.Simulation,
    @model.Wasm,
    ["backend-a", "backend-b"],
  )
  let second = activation_catalog(
    project,
    revision,
    @model.Simulation,
    @model.Wasm,
    ["backend-b", "backend-a"],
  )
  assert_eq(first.pin().digest_hex(), second.pin().digest_hex())
  let copied = first.backends()
  copied.clear()
  assert_eq(first.backends().length(), 2)
  let inspection = inspect_project(project, revision, first, "selected")
  assert_false(inspection.passes())
  assert_true(
    inspection
    .rejections()
    .any(rejection => rejection.code() == AmbiguousBackend),
  )
}

///|
test "catalog identity length-prefixes delimiter-bearing runner fields" {
  let project = activation_project(@model.Simulation, @model.Wasm)
  let revision = try! @document.ProjectRevision::new(2L)
  let base = activation_catalog(
    project,
    revision,
    @model.Simulation,
    @model.Wasm,
    ["sim-backend"],
  )
  let first = try! ProjectCompilationCatalog::new(
    generation=1L,
    backends=base.backends(),
    runners=[
      try! RunnerOffer::new(
        runner_id="runner:a",
        provider_id="b",
        backend_ids=["sim-backend"],
        modes=[@model.Simulation],
        targets=[@model.Wasm],
      ),
    ],
  )
  let second = try! ProjectCompilationCatalog::new(
    generation=1L,
    backends=base.backends(),
    runners=[
      try! RunnerOffer::new(
        runner_id="runner",
        provider_id="a:b",
        backend_ids=["sim-backend"],
        modes=[@model.Simulation],
        targets=[@model.Wasm],
      ),
    ],
  )
  assert_true(first.pin().digest_hex() != second.pin().digest_hex())
  let manifest_catalog = try! ProjectCompilationCatalog::new(
    generation=1L,
    provider_manifests=[
      try! ProviderManifestOffer::new(
        provider_id="a:b",
        manifest_id="c",
        revision=1,
        digest=activation_digest('a'),
      ),
      try! ProviderManifestOffer::new(
        provider_id="a",
        manifest_id="b:c",
        revision=1,
        digest=activation_digest('b'),
      ),
    ],
    backends=base.backends(),
  )
  assert_eq(manifest_catalog.provider_manifests().length(), 2)
}

///|
test "native promotion is structural and exact run permit consumes at admission" {
  let project = activation_project(@model.Native, @model.NativeHost)
  let revision = try! @document.ProjectRevision::new(9L)
  let catalog = activation_catalog(
    project,
    revision,
    @model.Native,
    @model.NativeHost,
    ["native-backend"],
  )
  let activated = try! activate_project(
    inspect_project(project, revision, catalog, "selected"),
  )
  let available = try! RuntimeAvailability::new(
    composition_pin=catalog.pin(),
    backend_ids=[try! @model.backend_id("native-backend")],
    runner_ids=[try! @model.runner_id("runner-native-backend")],
    service_budget=try! @model.RunBudget::new(
      max_trace_events=2048,
      max_frames=512,
      max_frame_octets=2048,
      max_duration_ns=20_000_000L,
    ),
  )
  let runnable = try! promote_runnable_revision(
    activated,
    available,
    now_ns=100L,
  )
  let permit = try! RunPermit::new(
    purpose=@isoassurance.VerificationRun,
    activated_pin=activated.pin(),
    runnable_digest=runnable.pin().digest_hex(),
    backend_id=activated.plan().backend_id(),
    subject=try! RunPermitSubject::runner_execution(
      activated.runner_assignments().map(assignment => assignment.runner_id()),
    ),
    resolved_backend_binding_digest=activation_digest('e'),
    run_configuration_digest=activation_digest('f'),
    target_identity="windows-npcap.i226v-2",
    effects=[OpenExternalInterface, TransmitExternalData],
    expires_at_ns=200L,
    nonce="permit-1",
  )
  try
    permit.consume_for_runner_execution(
      purpose=@isoassurance.VerificationRun,
      runnable~,
      runner_ids=activated
        .runner_assignments()
        .map(assignment => assignment.runner_id()),
      backend_id=activated.plan().backend_id(),
      resolved_backend_binding_digest=activation_digest('e'),
      run_configuration_digest=activation_digest('f'),
      target_identity="windows-npcap.i226v-2",
      effects=[OpenExternalInterface, TransmitExternalData],
      now_ns=-1L,
    )
  catch {
    RunPermitMismatch => ()
    error => fail("unexpected negative-time error: \{Repr(error)}")
  } noraise {
    _ => fail("permit accepted a negative admission time")
  }
  assert_false(permit.is_consumed())
  let consumed = try! permit.consume_for_runner_execution(
    purpose=@isoassurance.VerificationRun,
    runnable~,
    runner_ids=activated
      .runner_assignments()
      .map(assignment => assignment.runner_id()),
    backend_id=activated.plan().backend_id(),
    resolved_backend_binding_digest=activation_digest('e'),
    run_configuration_digest=activation_digest('f'),
    target_identity="windows-npcap.i226v-2",
    effects=[TransmitExternalData, OpenExternalInterface],
    now_ns=100L,
  )
  assert_eq(consumed.nonce(), "permit-1")
  assert_true(consumed.activated_pin().equals(activated.pin()))
  assert_eq(consumed.runnable_digest(), runnable.pin().digest_hex())
  assert_eq(consumed.backend_id(), activated.plan().backend_id())
  assert_eq(consumed.resolved_backend_binding_digest(), activation_digest('e'))
  assert_eq(consumed.run_configuration_digest(), activation_digest('f'))
  assert_eq(consumed.target_identity(), "windows-npcap.i226v-2")
  let exported_effects = consumed.effects()
  exported_effects.clear()
  assert_eq(consumed.effects().length(), 2)
  assert_true(permit.is_consumed())
  try
    permit.consume_for_runner_execution(
      purpose=@isoassurance.VerificationRun,
      runnable~,
      runner_ids=activated
        .runner_assignments()
        .map(assignment => assignment.runner_id()),
      backend_id=activated.plan().backend_id(),
      resolved_backend_binding_digest=activation_digest('e'),
      run_configuration_digest=activation_digest('f'),
      target_identity="windows-npcap.i226v-2",
      effects=[OpenExternalInterface, TransmitExternalData],
      now_ns=101L,
    )
  catch {
    RunPermitConsumed => ()
    error => fail("unexpected permit reuse error: \{Repr(error)}")
  } noraise {
    _ => fail("one-time permit was reusable")
  }
}

///|
test "runner registration and exact assignment are separate pre-run inputs" {
  let project = activation_project(@model.Simulation, @model.Wasm)
  let revision = try! @document.ProjectRevision::new(12L)
  let base = activation_catalog(
    project,
    revision,
    @model.Simulation,
    @model.Wasm,
    ["sim-backend"],
  )
  let missing = try! ProjectCompilationCatalog::new(
    generation=base.pin().generation(),
    object_contracts=base.object_contracts(),
    protocols=base.protocols(),
    profiles=base.profiles(),
    provider_manifests=base.provider_manifests(),
    backends=base.backends(),
    runners=base.runners(),
    runner_assignments=[],
  )
  let missing_inspection = inspect_project(
    project, revision, missing, "selected",
  )
  assert_false(missing_inspection.passes())
  assert_true(
    missing_inspection
    .rejections()
    .any(rejection => rejection.code() == MissingRunnerAssignment),
  )
  let extra = try! RunnerAssignmentOffer::new(
    revision_pin=@document.ProjectRevisionPin::new(project, revision),
    preset_id="selected",
    deployment_id="motion-on-axis",
    task_binding_id="cycle-binding",
    protocol_role_binding_id="unbound-role",
    runner_id="runner-sim-backend",
    backend_id="sim-backend",
  )
  let assignments = base.runner_assignments()
  assignments.push(extra)
  let unconsumed = try! ProjectCompilationCatalog::new(
    generation=base.pin().generation(),
    object_contracts=base.object_contracts(),
    protocols=base.protocols(),
    profiles=base.profiles(),
    provider_manifests=base.provider_manifests(),
    backends=base.backends(),
    runners=base.runners(),
    runner_assignments=assignments,
  )
  let unconsumed_inspection = inspect_project(
    project, revision, unconsumed, "selected",
  )
  assert_false(unconsumed_inspection.passes())
  assert_true(
    unconsumed_inspection
    .rejections()
    .any(rejection => rejection.code() == UnconsumedRunnerAssignment),
  )
}

///|
test "activation replacement validates before swap and preserves old value" {
  let project = activation_project(@model.Simulation, @model.Wasm)
  let revision_1 = try! @document.ProjectRevision::new(20L)
  let catalog_1 = activation_catalog(
    project,
    revision_1,
    @model.Simulation,
    @model.Wasm,
    ["sim-backend"],
  )
  let slot = ProjectActivationSlot::new()
  let first = try! slot.replace(
    inspect_project(project, revision_1, catalog_1, "selected"),
  )
  let first_digest = first.pin().digest_hex()
  let rejected_catalog = try! ProjectCompilationCatalog::new(
    generation=2L,
    object_contracts=catalog_1.object_contracts(),
    protocols=catalog_1.protocols(),
    profiles=catalog_1.profiles(),
    provider_manifests=catalog_1.provider_manifests(),
    backends=catalog_1.backends(),
    runners=catalog_1.runners(),
    runner_assignments=[],
  )
  try {
    ignore(
      slot.replace(
        inspect_project(project, revision_1, rejected_catalog, "selected"),
      ),
    )
    fail("expected rejected replacement")
  } catch {
    InspectionRejected(_) => ()
    _ => fail("expected rejected replacement")
  }
  assert_eq(slot.active().unwrap().pin().digest_hex(), first_digest)
  let revision_2 = try! @document.ProjectRevision::new(21L)
  let catalog_2 = activation_catalog(
    project,
    revision_2,
    @model.Simulation,
    @model.Wasm,
    ["sim-backend"],
  )
  let second = try! slot.replace(
    inspect_project(project, revision_2, catalog_2, "selected"),
  )
  assert_true(second.pin().digest_hex() != first_digest)
  assert_eq(first.pin().digest_hex(), first_digest)
}

///|
test "protocol lint uses the owning application contract selection" {
  let project = activation_project(
    @model.Simulation,
    @model.Wasm,
    select_contracts=false,
  )
  let revision = try! @document.ProjectRevision::new(30L)
  let catalog = activation_catalog(
    project,
    revision,
    @model.Simulation,
    @model.Wasm,
    ["sim-backend"],
  )
  let inspection = inspect_project(project, revision, catalog, "selected")
  assert_false(inspection.passes())
  assert_true(
    inspection
    .rejections()
    .any(rejection => {
      rejection.code() == ProtocolLintRejected &&
      rejection.subject() == "motion:axis-protocol"
    }),
  )
}
