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
  storage_project_with_dependencies(
    id,
    name,
    try! @model.ProjectDependencies::new(),
  )
}

///|
fn storage_project_with_dependencies(
  id : String,
  name : String,
  dependencies : @model.ProjectDependencies,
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
    dependencies~,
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
fn storage_activated(
  project : @model.ProjectDocument,
) -> (
  @activation.ActivatedProjectRevision,
  @activation.ProjectCompilationCatalog,
) {
  storage_activated_with_generation(project, 1L)
}

///|
fn storage_activated_with_generation(
  project : @model.ProjectDocument,
  generation : Int64,
) -> (
  @activation.ActivatedProjectRevision,
  @activation.ProjectCompilationCatalog,
) {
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
    generation~,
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
  (activated, catalog)
}

///|
fn storage_runnable(
  project : @model.ProjectDocument,
) -> @activation.RunnableRevision {
  let (activated, catalog) = storage_activated(project)
  let projects = InMemoryProjectRevisionStore::new()
  try! ProjectRevisionStore::save(
    projects,
    try! ProjectRevisionRecord::new(project, activated),
  )
  try! promote_stored_runnable_revision(
    projects,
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
  let (activated, _) = storage_activated(project)
  let record = try! ProjectRevisionRecord::new(project, activated)
  let revision = record.pin().revision()
  let projects = InMemoryProjectRevisionStore::new()
  ProjectRevisionStore::save(projects, record)
  assert_eq(
    ProjectRevisionStore::latest(projects, project.id())
    .unwrap()
    .pin()
    .revision()
    .value(),
    1L,
  )
  assert_eq(
    ProjectRevisionStore::load(projects, project.id(), revision)
    .unwrap()
    .document()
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
  let artifacts = InMemoryArtifactStore::new()
  let run_digest = "9".repeat(64)
  commit_terminal_artifact(
    journal,
    try! RunJournalEntry::new(
      session_id="session-1",
      runnable_pin=runnable.pin(),
      sequence=2L,
      terminal=true,
      canonical_record=b"terminal",
    ),
    artifacts,
    try! ArtifactGraphNode::run_artifact(
      artifact_digest=run_digest,
      runnable_pin=runnable.pin(),
      canonical_payload=b"run-bundle",
    ),
  )
  let entries = RunJournalStore::entries(journal, "session-1")
  assert_eq(entries.length(), 2)
  assert_eq(entries[1].canonical_record(), b"terminal")
  entries.clear()
  assert_eq(RunJournalStore::entries(journal, "session-1").length(), 2)
  let digest = "a".repeat(64)
  ArtifactStore::put(
    artifacts,
    try! ArtifactGraphNode::evidence_blob(
      artifact_digest=digest,
      canonical_payload=b"bundle",
    ),
  )
  assert_eq(
    ArtifactStore::get(artifacts, digest).unwrap().canonical_payload(),
    b"bundle",
  )
}

///|
test "journal refuses records after terminal" {
  let runnable = storage_runnable(storage_project())
  let journal = InMemoryRunJournalStore::new()
  let artifacts = InMemoryArtifactStore::new()
  commit_terminal_artifact(
    journal,
    try! RunJournalEntry::new(
      session_id="session",
      runnable_pin=runnable.pin(),
      sequence=1L,
      terminal=true,
      canonical_record=b"terminal",
    ),
    artifacts,
    try! ArtifactGraphNode::run_artifact(
      artifact_digest="8".repeat(64),
      runnable_pin=runnable.pin(),
      canonical_payload=b"terminal-bundle",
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
test "journal append rejects terminal entries and fixes runnable pin" {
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
    InvalidStorageRecord(_) => ()
    _ => fail("expected direct terminal append rejection")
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
    try! ArtifactGraphNode::evidence_blob(
      artifact_digest=conflicting_digest,
      canonical_payload=b"existing",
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
      try! ArtifactGraphNode::run_artifact(
        artifact_digest=conflicting_digest,
        runnable_pin=runnable.pin(),
        canonical_payload=b"different",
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
  let committed = try! ArtifactGraphNode::run_artifact(
    artifact_digest=committed_digest,
    runnable_pin=runnable.pin(),
    canonical_payload=b"committed",
  )
  commit_terminal_artifact(journal, terminal, artifacts, committed)
  commit_terminal_artifact(journal, terminal, artifacts, committed)
  let entries = RunJournalStore::entries(journal, "atomic-session")
  assert_eq(entries.length(), 2)
  assert_true(entries[1].is_terminal())
  assert_eq(
    ArtifactStore::get(artifacts, committed_digest).unwrap().canonical_payload(),
    b"committed",
  )
}

///|
test "assurance grant node is immutable and strongly references claims" {
  let claim_digest = "e".repeat(64)
  let grant_digest = "f".repeat(64)
  let source = b"grant-payload".to_array()
  let references = [claim_digest]
  let node = try! ArtifactGraphNode::assurance_grant(
    artifact_digest=grant_digest,
    references~,
    canonical_payload=Bytes::from_array(source),
  )
  source[0] = b'X'
  references.clear()
  assert_eq(node.kind(), AssuranceGrantNode)
  assert_eq(node.references(), [claim_digest])
  assert_eq(node.canonical_payload(), b"grant-payload")
  try
    ArtifactGraphNode::assurance_grant(
      artifact_digest=grant_digest,
      references=[],
      canonical_payload=b"grant-payload",
    )
  catch {
    InvalidStorageRecord(_) => ()
    error => fail("unexpected empty grant reference error: \{Repr(error)}")
  } noraise {
    _ => fail("grant without claim references was accepted")
  }
}
