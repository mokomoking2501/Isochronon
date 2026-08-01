///|
fn storage_project() -> @model.ProjectDocument {
  storage_project_with_id("storage-project", "Storage Project")
}

///|
fn storage_policy_ref() -> @isoassurance.AssurancePolicyRef {
  try! @isoassurance.AssurancePolicyRef::new(
    policy_id="policy.offline.fixture",
    revision=1,
    digest_hex="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
  )
}

///|
fn storage_project_with_id(
  id : String,
  name : String,
) -> @model.ProjectDocument {
  try! @model.ProjectDocument::new(
    id~,
    name~,
    devices=[try! @model.DeviceNode::new(id="host", label="Host")],
    applications=[try! @model.Application::new(id="app", label="App")],
    deployments=[
      try! @model.ApplicationDeployment::new(
        id="deployment",
        application_id="app",
        device_id="host",
        task_bindings=[
          try! @model.TaskBinding::new(
            id="binding",
            task_config_id="task",
            link_requirement_id="link",
          ),
        ],
      ),
    ],
    timing_requirements=[
      try! @model.TimingRequirement::new(id="timing", period_ns=1_000L),
    ],
    tasks=[
      try! @model.TaskConfig::new(id="task", timing_requirement_id="timing"),
    ],
    link_requirements=[
      try! @model.LinkRequirement::new(
        id="link",
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Causal,
        max_frame_octets=64,
      ),
    ],
    dependencies=try! @model.ProjectDependencies::new(),
    run_presets=[
      try! @model.RunPreset::new(
        id="sim",
        mode=@model.Simulation,
        target=@model.Wasm,
        deployment_ids=["deployment"],
        assurance_policy=storage_policy_ref(),
        budget=try! @model.RunBudget::new(
          max_trace_events=8,
          max_frames=4,
          max_frame_octets=64,
          max_duration_ns=10_000L,
        ),
      ),
    ],
  )
}

///|
fn storage_runnable(
  project : @model.ProjectDocument,
) -> @activation.RunnableRevision {
  let backend = try! @activation.BackendOffer::new(
    backend_id="sim",
    mode=@model.Simulation,
    target=@model.Wasm,
    single_initiator=true,
    bounded_delay=true,
    total_order_delivery=true,
    partition_possible=false,
    clock_sync=@model.Causal,
    budget=try! @model.RunBudget::new(
      max_trace_events=8,
      max_frames=4,
      max_frame_octets=64,
      max_duration_ns=10_000L,
    ),
  )
  let catalog = try! @activation.ProjectCompilationCatalog::new(
    generation=1L,
    backends=[backend],
    runners=[],
  )
  let activated = try! @activation.activate_project(
    @activation.inspect_project(
      project,
      try! @document.ProjectRevision::new(1L),
      catalog,
      "sim",
    ),
  )
  try! @activation.promote_runnable_revision(
    activated,
    try! @activation.RuntimeAvailability::new(
      composition_pin=catalog.pin(),
      backend_ids=[try! @model.backend_id("sim")],
      runner_ids=[],
      service_budget=try! @model.RunBudget::new(
        max_trace_events=8,
        max_frames=4,
        max_frame_octets=64,
        max_duration_ns=10_000L,
      ),
    ),
    now_ns=1L,
  )
}

///|
test "three in-memory storage adapters preserve pins and defensive data" {
  let project = storage_project()
  let revision = try! @document.ProjectRevision::new(1L)
  let revision_pin = @document.ProjectRevisionPin::new(project, revision)
  let projects = InMemoryProjectRevisionStore::new()
  ProjectRevisionStore::save(projects, revision_pin, project)
  assert_eq(
    ProjectRevisionStore::latest_pin(projects, project.id())
    .unwrap()
    .revision()
    .value(),
    1L,
  )
  assert_eq(
    ProjectRevisionStore::load(projects, project.id(), revision)
    .unwrap()
    .id()
    .value(),
    "storage-project",
  )
  let runnable = storage_runnable(project)
  let journal = InMemoryRunJournalStore::new()
  RunJournalStore::append(
    journal,
    try! RunJournalEntry::new(
      session_id="session-1",
      runnable_pin=runnable.pin(),
      sequence=1L,
      terminal=false,
      canonical_record=b"start",
    ),
  )
  RunJournalStore::append(
    journal,
    try! RunJournalEntry::new(
      session_id="session-1",
      runnable_pin=runnable.pin(),
      sequence=2L,
      terminal=true,
      canonical_record=b"terminal",
    ),
  )
  let entries = RunJournalStore::entries(journal, "session-1")
  assert_eq(entries.length(), 2)
  assert_eq(entries[1].canonical_record(), b"terminal")
  entries.clear()
  assert_eq(RunJournalStore::entries(journal, "session-1").length(), 2)
  let artifacts = InMemoryArtifactStore::new()
  let digest = "a".repeat(64)
  ArtifactStore::put(
    artifacts,
    try! StoredArtifact::new(
      artifact_digest=digest,
      runnable_pin=runnable.pin(),
      canonical_bundle=b"bundle",
    ),
  )
  assert_eq(
    ArtifactStore::get(artifacts, digest).unwrap().canonical_bundle(),
    b"bundle",
  )
}

///|
test "journal refuses records after terminal" {
  let runnable = storage_runnable(storage_project())
  let journal = InMemoryRunJournalStore::new()
  RunJournalStore::append(
    journal,
    try! RunJournalEntry::new(
      session_id="session",
      runnable_pin=runnable.pin(),
      sequence=1L,
      terminal=true,
      canonical_record=b"terminal",
    ),
  )
  RunJournalStore::append(
    journal,
    try! RunJournalEntry::new(
      session_id="session",
      runnable_pin=runnable.pin(),
      sequence=2L,
      terminal=false,
      canonical_record=b"late",
    ),
  ) catch {
    InvalidStorageRecord(_) => ()
    _ => fail("expected terminal journal rejection")
  }
}

///|
test "journal requires contiguous per-session sequence" {
  let runnable = storage_runnable(storage_project())
  let journal = InMemoryRunJournalStore::new()
  RunJournalStore::append(
    journal,
    try! RunJournalEntry::new(
      session_id="session",
      runnable_pin=runnable.pin(),
      sequence=2L,
      terminal=false,
      canonical_record=b"gap",
    ),
  ) catch {
    JournalSequenceConflict(session_id, sequence) => {
      assert_eq(session_id, "session")
      assert_eq(sequence, 2L)
      return
    }
    _ => fail("expected contiguous journal rejection")
  }
  fail("expected contiguous journal rejection")
}

///|
test "journal fixes terminal state and runnable pin for one session" {
  let runnable = storage_runnable(storage_project())
  let journal = InMemoryRunJournalStore::new()
  RunJournalStore::append(
    journal,
    try! RunJournalEntry::new(
      session_id="session",
      runnable_pin=runnable.pin(),
      sequence=1L,
      terminal=false,
      canonical_record=b"same-record",
    ),
  )
  RunJournalStore::append(
    journal,
    try! RunJournalEntry::new(
      session_id="session",
      runnable_pin=runnable.pin(),
      sequence=1L,
      terminal=true,
      canonical_record=b"same-record",
    ),
  ) catch {
    JournalSequenceConflict(_, _) => ()
    _ => fail("expected terminal-state conflict")
  }
  let other = storage_runnable(
    storage_project_with_id("other-storage-project", "Other Storage Project"),
  )
  RunJournalStore::append(
    journal,
    try! RunJournalEntry::new(
      session_id="session",
      runnable_pin=other.pin(),
      sequence=2L,
      terminal=false,
      canonical_record=b"other-pin",
    ),
  ) catch {
    InvalidStorageRecord(_) => return
    _ => fail("expected runnable pin conflict")
  }
  fail("expected runnable pin conflict")
}

///|
test "terminal journal and artifact commit is atomic and idempotent" {
  let runnable = storage_runnable(storage_project())
  let journal = InMemoryRunJournalStore::new()
  let artifacts = InMemoryArtifactStore::new()
  RunJournalStore::append(
    journal,
    try! RunJournalEntry::new(
      session_id="atomic-session",
      runnable_pin=runnable.pin(),
      sequence=1L,
      terminal=false,
      canonical_record=b"started",
    ),
  )
  let conflicting_digest = "c".repeat(64)
  ArtifactStore::put(
    artifacts,
    try! StoredArtifact::new(
      artifact_digest=conflicting_digest,
      runnable_pin=runnable.pin(),
      canonical_bundle=b"existing",
    ),
  )
  let terminal = try! RunJournalEntry::new(
    session_id="atomic-session",
    runnable_pin=runnable.pin(),
    sequence=2L,
    terminal=true,
    canonical_record=b"terminal",
  )
  try
    commit_terminal_artifact(
      journal,
      terminal,
      artifacts,
      try! StoredArtifact::new(
        artifact_digest=conflicting_digest,
        runnable_pin=runnable.pin(),
        canonical_bundle=b"different",
      ),
    )
  catch {
    ArtifactConflict(_) => ()
    error => fail("unexpected atomic preflight error: \{Repr(error)}")
  } noraise {
    _ => fail("artifact conflict was accepted")
  }
  assert_eq(RunJournalStore::entries(journal, "atomic-session").length(), 1)
  let committed_digest = "d".repeat(64)
  let committed = try! StoredArtifact::new(
    artifact_digest=committed_digest,
    runnable_pin=runnable.pin(),
    canonical_bundle=b"committed",
  )
  commit_terminal_artifact(journal, terminal, artifacts, committed)
  commit_terminal_artifact(journal, terminal, artifacts, committed)
  let entries = RunJournalStore::entries(journal, "atomic-session")
  assert_eq(entries.length(), 2)
  assert_true(entries[1].is_terminal())
  assert_eq(
    ArtifactStore::get(artifacts, committed_digest).unwrap().canonical_bundle(),
    b"committed",
  )
}
