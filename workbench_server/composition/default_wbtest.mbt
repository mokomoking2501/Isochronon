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
fn same_provider_project() -> @model.ProjectDocument {
  let base = default_project()
  let deployments = base.deployments()
  deployments.push(
    try! @model.ApplicationDeployment::new(
      id="motion-on-axis-second",
      application_id="motion",
      device_id="ethercat-axis",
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
  let roles = base.protocol_role_bindings()
  roles.push(
    try! @model.ProtocolRoleBinding::new(
      id="ethercat-controller-second",
      protocol_requirement_id="cia-protocol",
      role="controller",
      device_id="ethercat-axis",
      provider_requirement_id="moonecat-provider",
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
        deployment_ids=[
          "motion-on-axis", "io-on-device", "motion-on-axis-second",
        ],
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
        deployment_id="motion-on-axis",
        task_binding_id="motion-cycle-binding",
        protocol_role_binding_id="ethercat-controller",
        runner_id=@provider_moonecat.moonecat_runner_id,
        backend_id=default_backend_id,
      ),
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
        deployment_id="motion-on-axis-second",
        task_binding_id="motion-cycle-binding-second",
        protocol_role_binding_id="ethercat-controller-second",
        runner_id=@provider_moonecat.moonecat_runner_id,
        backend_id=default_backend_id,
      ),
    ]),
  )
}

///|
test "one multi-provider session produces one terminal artifact bundle" {
  let app = application_fixture()
  let project = app.project()
  assert_true(project.passes_boundary())
  assert_eq(project.assignments.length(), 2)
  let host = app.host()
  assert_true(host.passes_boundary())
  assert_eq(host.provider_count, 3)
  assert_eq(host.providers.filter(item => item.selected_by_project).length(), 2)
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
  assert_eq(started.assignment_count, 2)
  let terminal = finish_default_run(app, "multi-provider-1")
  assert_eq(terminal.state, @workbench_api.RunCompleted)
  assert_true(terminal.terminal_artifact_digest is Some(_))
  assert_true(terminal.dropped_before_cursor > 0)
  let artifact = app.artifact()
  assert_true(artifact.passes_boundary())
  assert_true(artifact.complete)
  assert_eq(artifact.provider_contributions.length(), 2)
  assert_eq(artifact.conformance_verdicts.length(), 2)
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
  assert_eq(artifact.provider_contributions.length(), 2)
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
      provider_id=@provider_moonecat.moonecat_provider_id,
      evaluate_fn=trace => {
        if fail_once[0] {
          fail_once[0] = false
          raise @application.ConformanceEvaluation("injected-once")
        }
        evaluate_moonecat_trace(trace)
      },
    ),
    try! @application.ConformanceRegistration::new(
      provider_id=@provider_profinet.profinet_provider_id,
      evaluate_fn=evaluate_profinet_trace,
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
    2,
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
    2,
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
  assert_eq(app.project().assignments.length(), 3)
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
      item.provider_id().value() == @provider_moonecat.moonecat_provider_id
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
