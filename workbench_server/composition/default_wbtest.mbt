///|
fn finish_default_run(
  app : @application.WorkbenchApplication,
  session_id : String,
) -> @workbench_api.RunReadModel {
  let mut run = app.run(cursor=1L)
  let mut remaining = 64
  while run.state == @workbench_api.RunActive && remaining > 0 {
    run = try! app.poll({
      schema: "isochronon.workbench.poll-run.v1",
      session_id,
    })
    remaining = remaining - 1
  }
  if run.state == @workbench_api.RunActive {
    abort("default provider session did not terminate")
  }
  run
}

///|
fn application_fixture() -> @application.WorkbenchApplication {
  default_workbench_application() catch {
    error => abort("default workbench application: \{Repr(error)}")
  }
}

///|
fn journal_event_fixture(
  store : @storage.InMemoryRunJournalStore,
  session_id : String,
) -> Array[@workbench_api.RunStreamEvent] {
  store
  .snapshot_entries(session_id)
  .map(entry => {
    try! @workbench_api.decode_stream_event(
      try! @utf8.decode(entry.canonical_record()),
    )
  })
}

///|
fn default_revision_record_fixture() -> @storage.ProjectRevisionRecord {
  let project = default_project()
  let revision = try! @document.ProjectRevision::new(1L)
  let catalog = default_catalog(project, revision)
  let activated = try! @activation.activate_project(
    @activation.inspect_project(project, revision, catalog, "selected"),
  )
  try! @storage.ProjectRevisionRecord::new(project, activated)
}

///|
test "verification runnable pins the deployment-owned concrete policy" {
  let runnable = try! default_verification_runnable()
  assert_eq(
    runnable.activated().plan().assurance_policy(),
    try! @ar7v_deployment.ar7v_production_assurance_policy().reference(),
  )
}

///|
test "MoonECAT identity composition consumes the exact persisted profile closure" {
  @debug.assert_eq(
    default_moonecat_binding().config().pdo_download(),
    @device_profile.MoonEcatPdoDownloadSelection::disabled(),
  )
  let composition = default_moonecat_identity_composition() catch {
    error => abort("default MoonECAT identity composition: \{Repr(error)}")
  }
  assert_eq(
    composition.provider_package_id(),
    "mokomoking2501/MoonECAT/isochronon_provider",
  )
  assert_eq(composition.provider_id(), "moonecat")
  let operation = composition.operation_contract()
  assert_eq(operation.family(), @isochronon_provider.InspectIdentity)
  assert_eq(operation.revision(), 1)
  assert_eq(operation.operation_id(), "inspect-bus-identity")
  assert_eq(operation.assurance_scopes(), ["moonecat.inspect-bus-identity"])
  assert_true(operation.operation_id() != operation.assurance_scopes()[0])
  assert_eq(operation.cleanup(), @isochronon_provider.NoProtocolStateOwned)
  assert_eq(operation.budget().max_devices(), 64)
  assert_eq(operation.budget().max_wire_transactions(), Some(8192))
  assert_eq(composition.operation_effects(), [
    @activation.MutateVolatileExternalState,
    @activation.OpenExternalInterface,
    @activation.TransmitExternalData,
  ])
  assert_eq(operation.operation_id(), "inspect-bus-identity")
  assert_eq(
    operation.result_schema_id(),
    "moonecat.inspect-bus-identity.result.v1",
  )
  assert_eq(composition.expected_topology().count(), 1)
  assert_eq(composition.selected_profile_requirement_ids(), [
    "moonecat-device-profile",
  ])
  let returned = composition.selected_profile_digests()
  returned[0] = "0".repeat(64)
  assert_true(composition.selected_profile_digests()[0] != returned[0])
  assert_eq(composition.digest_hex().length(), 64)
  let record = default_revision_record_fixture()
  assert_eq(composition.project_revision_record_digest(), record.digest_hex())
  let selected_profile_assets = record
    .selected_assets()
    .filter(asset => {
      asset.kind() == @activation.ProfileDependency &&
      asset.requirement_id() == "moonecat-device-profile"
    })
  assert_eq(selected_profile_assets.length(), 1)
  assert_eq(
    selected_profile_assets[0].digest(),
    composition.selected_profile_digests()[0],
  )
}

///|
test "MoonECAT operation effects map exhaustively without labels" {
  assert_eq(
    [
      @isochronon_provider.OpenExternalInterface,
      @isochronon_provider.TransmitExternalData,
      @isochronon_provider.MutateVolatileExternalState,
      @isochronon_provider.MutatePersistentExternalState,
      @isochronon_provider.DrivePhysicalOutput,
      @isochronon_provider.InjectPhysicalFault,
    ].map(moonecat_operation_effect),
    [
      @activation.OpenExternalInterface,
      @activation.TransmitExternalData,
      @activation.MutateVolatileExternalState,
      @activation.MutatePersistentExternalState,
      @activation.DrivePhysicalOutput,
      @activation.InjectPhysicalFault,
    ],
  )
}

///|
test "MoonECAT identity composition rejects a missing exact profile selection" {
  let record = default_revision_record_fixture()
  try
    resolve_moonecat_identity_composition(record, [
      try! MoonEcatProjectProfileBinding::new(
        requirement_id="missing-profile",
        activated_profile=default_moonecat_activated_profile(),
        binding=default_moonecat_binding(),
      ),
    ])
  catch {
    @application.InvalidComposition(_) => ()
    error => fail("unexpected MoonECAT closure error: \{Repr(error)}")
  } noraise {
    _ => fail("missing MoonECAT profile selection was accepted")
  }
}

///|
test "an additional unselected ESI candidate cannot change the selected closure" {
  let default_candidate = try! @device_profile.DeviceProfileCandidate::from_esi_xml(
    asset_id=default_moonecat_asset_id,
    declared_source_sha256=default_moonecat_asset_sha256,
    @utf8.encode(default_moonecat_asset_xml),
  )
  let extra_xml = "<?xml version=\"1.0\"?><EtherCATInfo><Vendor><Id>#x00001234</Id></Vendor><Descriptions><Devices><Device Physics=\"YY\"><Type ProductCode=\"7\" RevisionNo=\"2\">Extra</Type><Name>Extra unselected</Name></Device></Devices></Descriptions></EtherCATInfo>"
  let extra_candidate = try! @device_profile.DeviceProfileCandidate::from_esi_xml(
    asset_id="moonecat.embedded.extra-unselected.v1.xml",
    declared_source_sha256="8f8f0f5bf72e259c5127eb585ccc6733ab782e7e3bf8f14e1f4baaf083e288ee",
    @utf8.encode(extra_xml),
  )
  guard default_candidate.profiles() is [profile] else {
    fail("default candidate did not contain exactly one profile")
  }
  let selection = try! @device_profile.DeviceProfileSelection::new(
    source_asset_id=profile.source_asset_id(),
    vendor_id=profile.vendor_id(),
    product_code=profile.product_code(),
    revision=profile.revision(),
    expected_profile_digest=profile.digest(),
  )
  let preview = try! @device_profile.DeviceProfilePreview::new([
    extra_candidate, default_candidate,
  ])
  let activated = try! @device_profile.DeviceProfileCatalog::activate(preview, [
    selection,
  ]).resolve_exact(selection)
  let binding = try! @device_profile.ProviderDeviceInstanceBinding::new(
    device_node_id="ethercat-axis",
    protocol_role_binding_id="ethercat-controller",
    activated_profile=activated,
    physical_position=0,
    config=default_moonecat_binding().config(),
  )
  let composed = try! resolve_moonecat_identity_composition(
    default_revision_record_fixture(),
    [
      try! MoonEcatProjectProfileBinding::new(
        requirement_id="moonecat-device-profile",
        activated_profile=activated,
        binding~,
      ),
    ],
  )
  assert_eq(
    composed.digest_hex(),
    try! default_moonecat_identity_composition().digest_hex(),
  )
}

///|
test "two device instances may reuse one selected MoonECAT profile" {
  let base = default_project()
  let devices = base.devices()
  devices.push(
    try! @model.DeviceNode::new(
      id="ethercat-axis-second",
      label="EtherCAT Axis Second",
      parent_id="controller",
    ),
  )
  let roles = base.protocol_role_bindings()
  roles.push(
    try! @model.ProtocolRoleBinding::new(
      id="ethercat-controller-second",
      protocol_requirement_id="cia-protocol",
      role="controller",
      device_id="ethercat-axis-second",
      provider_requirement_id="moonecat-provider",
    ),
  )
  let deployments = base.deployments()
  deployments.push(
    try! @model.ApplicationDeployment::new(
      id="motion-on-axis-second",
      application_id="motion",
      device_id="ethercat-axis-second",
      task_bindings=[
        try! @model.TaskBinding::new(
          id="motion-cycle-binding-second",
          task_config_id="motion-cycle",
          link_requirement_id="industrial-link",
          protocol_role_binding_ids=["ethercat-controller-second"],
        ),
      ],
    ),
  )
  let project = try! @model.ProjectDocument::new(
    id="workbench-two-moonecat-devices",
    name="Workbench Two MoonECAT Devices",
    devices~,
    applications=base.applications(),
    deployments~,
    timing_requirements=base.timing_requirements(),
    tasks=base.tasks(),
    link_requirements=base.link_requirements(),
    protocol_role_bindings=roles,
    dependencies=base.dependencies(),
    run_presets=base.run_presets(),
  )
  let revision = try! @document.ProjectRevision::new(1L)
  let catalog = default_catalog(project, revision)
  let record = try! @storage.ProjectRevisionRecord::new(
    project,
    try! @activation.activate_project(
      @activation.inspect_project(project, revision, catalog, "selected"),
    ),
  )
  let activated_profile = default_moonecat_activated_profile()
  let second_binding = try! @device_profile.ProviderDeviceInstanceBinding::new(
    device_node_id="ethercat-axis-second",
    protocol_role_binding_id="ethercat-controller-second",
    activated_profile~,
    physical_position=1,
    config=try! @device_profile.MoonEcatDeviceConfig::new(
      configured_station_address=4098U,
      cycle_time_ns=1_000_000L,
      watchdog_timeout_ns=100_000_000L,
      startup_target=@device_profile.MoonEcatStartupTarget::pre_operational(),
    ),
  )
  let composition = try! resolve_moonecat_identity_composition(record, [
    try! MoonEcatProjectProfileBinding::new(
      requirement_id="moonecat-device-profile",
      activated_profile~,
      binding=default_moonecat_binding(),
    ),
    try! MoonEcatProjectProfileBinding::new(
      requirement_id="moonecat-device-profile",
      activated_profile~,
      binding=second_binding,
    ),
  ])
  assert_eq(composition.expected_topology().count(), 2)
  assert_eq(composition.selected_profile_requirement_ids().length(), 1)
  assert_eq(composition.selected_profile_digests().length(), 1)
}

///|
fn same_provider_project() -> @model.ProjectDocument {
  let base = default_project()
  let deployments = base.deployments()
  deployments.push(
    try! @model.ApplicationDeployment::new(
      id="io-on-device-second",
      application_id="io",
      device_id="profinet-device",
      task_bindings=[
        try! @model.TaskBinding::new(
          id="io-cycle-binding-second",
          task_config_id="io-cycle",
          link_requirement_id="industrial-link",
          protocol_role_binding_ids=["profinet-controller-second"],
        ),
      ],
    ),
  )
  let roles = base.protocol_role_bindings()
  roles.push(
    try! @model.ProtocolRoleBinding::new(
      id="profinet-controller-second",
      protocol_requirement_id="pn-protocol",
      role="controller",
      device_id="profinet-device",
      provider_requirement_id="profinet-provider",
    ),
  )
  try! @model.ProjectDocument::new(
    id="workbench-same-provider",
    name="Workbench Same Provider",
    devices=base.devices(),
    applications=base.applications(),
    deployments~,
    timing_requirements=base.timing_requirements(),
    tasks=base.tasks(),
    link_requirements=base.link_requirements(),
    protocol_role_bindings=roles,
    dependencies=base.dependencies(),
    run_presets=[
      try! @model.RunPreset::new(
        id="selected",
        mode=@model.Simulation,
        target=@model.Wasm,
        deployment_ids=["io-on-device", "io-on-device-second"],
        assurance_policy=default_assurance_policy(),
        budget=default_budget(),
      ),
    ],
  )
}

///|
fn same_provider_catalog(
  project : @model.ProjectDocument,
  revision : @document.ProjectRevision,
) -> @activation.ProjectCompilationCatalog {
  let revision_pin = @document.ProjectRevisionPin::new(project, revision)
  default_catalog(
    project,
    revision,
    runner_assignments=Some([
      try! @activation.RunnerAssignmentOffer::new(
        revision_pin~,
        preset_id="selected",
        deployment_id="io-on-device",
        task_binding_id="io-cycle-binding",
        protocol_role_binding_id="profinet-controller",
        runner_id=@provider_profinet.profinet_runner_id,
        backend_id=default_backend_id,
      ),
      try! @activation.RunnerAssignmentOffer::new(
        revision_pin~,
        preset_id="selected",
        deployment_id="io-on-device-second",
        task_binding_id="io-cycle-binding-second",
        protocol_role_binding_id="profinet-controller-second",
        runner_id=@provider_profinet.profinet_runner_id,
        backend_id=default_backend_id,
      ),
    ]),
  )
}

///|
test "selected offline provider produces one terminal artifact bundle" {
  let app = application_fixture()
  let project = app.project()
  assert_true(project.passes_boundary())
  assert_eq(project.assignments.length(), 1)
  let host = app.host()
  assert_true(host.passes_boundary())
  assert_eq(host.provider_count, 2)
  assert_eq(host.providers.filter(item => item.selected_by_project).length(), 1)
  let started = app.start({
    schema: "isochronon.workbench.start-run.v1",
    session_id: "multi-provider-1",
    expected_activated_digest: project.activated_digest,
  }) catch {
    error => {
      println("start multi-provider run: \{Repr(error)}")
      abort("start failed")
    }
  }
  assert_eq(started.state, @workbench_api.RunActive)
  assert_eq(started.assignment_count, 1)
  let terminal = finish_default_run(app, "multi-provider-1")
  assert_eq(terminal.state, @workbench_api.RunCompleted)
  assert_true(terminal.terminal_artifact_digest is Some(_))
  assert_eq(terminal.dropped_before_cursor, 0)
  let artifact = app.artifact()
  assert_true(artifact.passes_boundary())
  assert_true(artifact.complete)
  assert_eq(artifact.provider_contributions.length(), 1)
  assert_eq(artifact.conformance_verdicts.length(), 1)
  assert_true(artifact.report is Some(_))
  assert_true(artifact.timeline is Some(_))
  assert_true(artifact.assurance is Some(_))
  assert_false({ ..artifact, complete: false }.passes_boundary())
  guard artifact.assurance is Some(assurance) else {
    fail("missing assurance projection")
  }
  assert_eq(assurance.assessments.length(), 0)
  assert_eq(assurance.claims.length(), 0)
  assert_eq(assurance.grants.length(), 0)
  assert_true(assurance.permit is None)
  guard app.latest_artifact_bundle() is Some(bundle) else {
    fail("application did not retain the terminal bundle")
  }
  assert_eq(bundle.activated_digest(), project.activated_digest)
  let canonical = try! @utf8.decode(bundle.canonical_bytes())
  assert_true(canonical.contains("\"activated_digest\""))
  assert_true(canonical.contains("\"traces\""))
  assert_true(canonical.contains("\"canonical_octets\""))
  assert_true(canonical.contains("\"blobs\""))
  assert_true(canonical.contains("\"violations\""))
}

///|
test "project replacement is atomic and cannot hot-switch an active session" {
  let app = application_fixture()
  let first = app.project()
  ignore(
    app.start({
      schema: "isochronon.workbench.start-run.v1",
      session_id: "replacement-run",
      expected_activated_digest: first.activated_digest,
    }) catch {
      error => {
        println("start replacement run: \{Repr(error)}")
        abort("start failed")
      }
    },
  )
  let active_before = app.run(cursor=1L)
  guard active_before.runnable_digest is Some(frozen_runnable) else {
    fail("run had no runnable pin")
  }
  let canonical = @document.project_document_to_canonical_json(
    default_project(),
  )
  let replaced = try! app.replace_project({
    schema: "isochronon.workbench.replace-project.v1",
    expected_revision: 1L,
    preset_id: "selected",
    canonical_project_document: canonical,
  })
  assert_eq(replaced.revision, 2L)
  assert_true(replaced.activated_digest != first.activated_digest)
  assert_eq(replaced.runnable_digest, None)
  assert_eq(replaced.activation_state, @workbench_api.ProjectActivated)
  assert_eq(app.run(cursor=1L).runnable_digest, Some(frozen_runnable))
  let terminal = finish_default_run(app, "replacement-run")
  assert_eq(terminal.runnable_digest, Some(frozen_runnable))
  let before_rejection = app.project()
  try
    app.replace_project({
      schema: "isochronon.workbench.replace-project.v1",
      expected_revision: 1L,
      preset_id: "selected",
      canonical_project_document: canonical,
    })
  catch {
    @application.RevisionConflict(2L, 1L) => ()
    error => fail("unexpected replacement error: \{Repr(error)}")
  } noraise {
    _ => fail("stale replacement was accepted")
  }
  assert_eq(app.project(), before_rejection)
}

///|
test "cancel closes providers and emits one incomplete artifact" {
  let app = application_fixture()
  let project = app.project()
  ignore(
    app.start({
      schema: "isochronon.workbench.start-run.v1",
      session_id: "cancel-run",
      expected_activated_digest: project.activated_digest,
    }) catch {
      error => {
        println("start cancel run: \{Repr(error)}")
        abort("start failed")
      }
    },
  )
  let cancelled = app.cancel({
    schema: "isochronon.workbench.cancel-run.v1",
    session_id: "cancel-run",
    reason: "operator-cancelled",
  }) catch {
    error => {
      println("cancel run: \{Repr(error)}")
      abort("cancel failed")
    }
  }
  assert_eq(cancelled.state, @workbench_api.RunCancelled)
  assert_eq(cancelled.completed_assignment_count, 0)
  let artifact = app.artifact()
  assert_true(artifact.available)
  assert_false(artifact.complete)
  assert_eq(artifact.terminal_kind, Some("cancelled"))
  assert_eq(artifact.provider_contributions.length(), 1)
  try
    app.cancel({
      schema: "isochronon.workbench.cancel-run.v1",
      session_id: "cancel-run",
      reason: "again",
    })
  catch {
    @application.SessionNotFound("cancel-run") => ()
    error => fail("unexpected second cancel error: \{Repr(error)}")
  } noraise {
    _ => fail("second terminal artifact was accepted")
  }
  try
    app.start({
      schema: "isochronon.workbench.start-run.v1",
      session_id: "cancel-run",
      expected_activated_digest: project.activated_digest,
    })
  catch {
    @application.SessionConflict("cancel-run") => ()
    error => fail("unexpected reused session error: \{Repr(error)}")
  } noraise {
    _ => fail("terminal session id was reused")
  }
}

///|
test "journal reservation survives application rebuild and terminal storage is paired" {
  let project_store = @storage.InMemoryProjectRevisionStore::new()
  let journal_store = @storage.InMemoryRunJournalStore::new()
  let artifact_store = @storage.InMemoryArtifactStore::new()
  let first = try! @application.WorkbenchApplication::new(
    default_workbench_composition(),
    project_store~,
    journal_store~,
    artifact_store~,
  )
  let project = first.project()
  ignore(
    try! first.start({
      schema: "isochronon.workbench.start-run.v1",
      session_id: "persistent-session",
      expected_activated_digest: project.activated_digest,
    }),
  )
  let cancelled = try! first.cancel({
    schema: "isochronon.workbench.cancel-run.v1",
    session_id: "persistent-session",
    reason: "persistent-cancel",
  })
  guard cancelled.terminal_artifact_digest is Some(artifact_digest) else {
    fail("cancelled session did not expose its artifact digest")
  }
  let entries = journal_store.snapshot_entries("persistent-session")
  assert_eq(entries.filter(entry => entry.is_terminal()).length(), 1)
  assert_true(artifact_store.get(artifact_digest) is Some(_))
  let rebuilt = try! @application.WorkbenchApplication::new(
    default_workbench_composition(),
    project_store~,
    journal_store~,
    artifact_store~,
  )
  let before = journal_store.snapshot_entries("persistent-session").length()
  try
    rebuilt.start({
      schema: "isochronon.workbench.start-run.v1",
      session_id: "persistent-session",
      expected_activated_digest: rebuilt.project().activated_digest,
    })
  catch {
    @application.SessionConflict("persistent-session") => ()
    error => fail("unexpected persisted session error: \{Repr(error)}")
  } noraise {
    _ => fail("application rebuild reused a persisted session id")
  }
  assert_eq(
    journal_store.snapshot_entries("persistent-session").length(),
    before,
  )
  assert_eq(rebuilt.run(cursor=1L).state, @workbench_api.RunIdle)
}

///|
test "conformance failure retries terminalization without repeating providers" {
  let fail_once = [true]
  let conformance = [
    try! @application.ConformanceRegistration::new(
      provider_id=@provider_profinet.profinet_provider_id,
      evaluate_fn=trace => {
        if fail_once[0] {
          fail_once[0] = false
          raise @application.ConformanceEvaluation("injected-once")
        }
        evaluate_profinet_trace(trace)
      },
    ),
  ]
  let journal_store = @storage.InMemoryRunJournalStore::new()
  let artifact_store = @storage.InMemoryArtifactStore::new()
  let app = try! @application.WorkbenchApplication::new(
    workbench_composition(
      project=default_project(),
      catalog_factory=(project, revision) => default_catalog(project, revision),
      conformance~,
    ),
    project_store=@storage.InMemoryProjectRevisionStore::new(),
    journal_store~,
    artifact_store~,
  )
  ignore(
    try! app.start({
      schema: "isochronon.workbench.start-run.v1",
      session_id: "retry-terminal",
      expected_activated_digest: app.project().activated_digest,
    }),
  )
  let mut failure_observed = false
  let mut remaining = 64
  while !failure_observed && remaining > 0 {
    ignore(
      app.poll({
        schema: "isochronon.workbench.poll-run.v1",
        session_id: "retry-terminal",
      }),
    ) catch {
      @application.ConformanceEvaluation("injected-once") =>
        failure_observed = true
      error => fail("unexpected terminal retry error: \{Repr(error)}")
    }
    remaining = remaining - 1
  }
  assert_true(failure_observed)
  assert_eq(app.run(cursor=1L).state, @workbench_api.RunActive)
  let staged = journal_event_fixture(journal_store, "retry-terminal")
  assert_eq(
    staged.filter(event => event.kind == "provider-stopped").length(),
    1,
  )
  assert_eq(staged.filter(event => event.terminal).length(), 0)
  assert_false(app.artifact().available)
  let completed = try! app.poll({
    schema: "isochronon.workbench.poll-run.v1",
    session_id: "retry-terminal",
  })
  assert_eq(completed.state, @workbench_api.RunCompleted)
  let durable = journal_event_fixture(journal_store, "retry-terminal")
  assert_eq(
    durable.filter(event => event.kind == "provider-stopped").length(),
    1,
  )
  assert_eq(durable.filter(event => event.terminal).length(), 1)
  guard completed.terminal_artifact_digest is Some(artifact_digest) else {
    fail("retried terminal session did not expose an artifact")
  }
  assert_true(artifact_store.get(artifact_digest) is Some(_))
}

///|
test "one provider may own two exact assignments without identity collision" {
  let project = same_provider_project()
  let app = try! @application.WorkbenchApplication::new(
    workbench_composition(
      project~,
      catalog_factory=(project, revision) => {
        same_provider_catalog(project, revision)
      },
      conformance=default_conformance_registrations(),
    ),
    project_store=@storage.InMemoryProjectRevisionStore::new(),
    journal_store=@storage.InMemoryRunJournalStore::new(),
    artifact_store=@storage.InMemoryArtifactStore::new(),
  )
  assert_eq(app.project().assignments.length(), 2)
  ignore(
    try! app.start({
      schema: "isochronon.workbench.start-run.v1",
      session_id: "same-provider",
      expected_activated_digest: app.project().activated_digest,
    }),
  )
  assert_eq(
    finish_default_run(app, "same-provider").state,
    @workbench_api.RunCompleted,
  )
  guard app.latest_artifact_bundle() is Some(bundle) else {
    fail("same-provider run did not retain a bundle")
  }
  let contributions = bundle
    .provider_contributions()
    .filter(item => {
      item.provider_id().value() == @provider_profinet.profinet_provider_id
    })
  assert_eq(contributions.length(), 2)
  assert_true(
    contributions[0].deployment_id() != contributions[1].deployment_id(),
  )
  assert_true(
    contributions[0].trace().header().session_id() !=
    contributions[1].trace().header().session_id(),
  )
}
