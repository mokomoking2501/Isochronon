///|
fn storage_runtime_availability(
  catalog : @activation.ProjectCompilationCatalog,
) -> @activation.RuntimeAvailability {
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
  )
}

///|
fn file_storage_fixture() -> (
  MemoryStorageFileSystem,
  FileStorage[MemoryStorageFileSystem],
) {
  let filesystem = MemoryStorageFileSystem::new()
  (filesystem, FileStorage::new(filesystem))
}

///|
priv struct OversizedStorageListing {}

///|
impl StorageFileSystem for OversizedStorageListing with fn write_file(
  _self,
  _key,
  _bytes,
) -> Unit raise ProjectStorageError {
  ()
}

///|
impl StorageFileSystem for OversizedStorageListing with fn flush_file(
  _self,
  _key,
) -> Unit raise ProjectStorageError {
  ()
}

///|
impl StorageFileSystem for OversizedStorageListing with fn read_file(
  _self,
  _key,
) -> Bytes? raise ProjectStorageError {
  None
}

///|
impl StorageFileSystem for OversizedStorageListing with fn list_files(
  _self,
  _prefix,
) -> Array[String] raise ProjectStorageError {
  Array::make(
    STORAGE_FILE_LIST_MAX_ENTRIES + 1,
    "commits/" + "a".repeat(64) + ".commit",
  )
}

///|
impl StorageFileSystem for OversizedStorageListing with fn remove_file(
  _self,
  _key,
) -> Unit raise ProjectStorageError {
  ()
}

///|
test "project revision record canonicalizes activated closure and gates promotion" {
  let project = storage_project()
  let (activated, catalog) = storage_activated_with_generation(project, 7L)
  let record = try! ProjectRevisionRecord::new(project, activated)
  let canonical = project_revision_record_to_canonical_json(record)
  let decoded = try! project_revision_record_from_canonical_json(canonical)
  assert_eq(project_revision_record_to_canonical_json(decoded), canonical)
  assert_eq(decoded.composition_generation(), 7L)
  assert_eq(decoded.composition_digest(), catalog.pin().digest_hex())
  let assets = decoded.selected_assets()
  assets.clear()
  assert_eq(decoded.selected_assets().length(), 0)
  let store = InMemoryProjectRevisionStore::new()
  ProjectRevisionStore::save(store, decoded)
  let runnable = try! promote_stored_runnable_revision(
    store,
    activated,
    storage_runtime_availability(catalog),
    now_ns=1L,
  )
  assert_eq(
    runnable.pin().activated_pin().revision_pin().revision().value(),
    1L,
  )
  let (different_activation, different_catalog) = storage_activated_with_generation(
    project, 8L,
  )
  ignore(
    promote_stored_runnable_revision(
      store,
      different_activation,
      storage_runtime_availability(different_catalog),
      now_ns=1L,
    ),
  ) catch {
    ProjectClosureMismatch => return
    error => fail("unexpected stored closure error: \{Repr(error)}")
  }
  fail("composition drift passed the stored revision gate")
}

///|
test "project revision record fixes exact selected provider asset closure" {
  let manifest_digest = "b".repeat(64)
  let project = storage_project_with_dependencies(
    "provider-storage-project",
    "Provider Storage Project",
    try! @model.ProjectDependencies::new(providers=[
      try! @model.ProviderRequirement::new(
        id="provider-requirement",
        provider_id="provider.owner",
        manifest_id="manifest.asset",
        manifest_revision=3,
        manifest_digest~,
      ),
    ]),
  )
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
    generation=9L,
    provider_manifests=[
      try! @activation.ProviderManifestOffer::new(
        provider_id="provider.owner",
        manifest_id="manifest.asset",
        revision=3,
        digest=manifest_digest,
      ),
      try! @activation.ProviderManifestOffer::new(
        provider_id="provider.unselected",
        manifest_id="manifest.extra",
        revision=1,
        digest="c".repeat(64),
      ),
    ],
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
  let record = try! ProjectRevisionRecord::new(project, activated)
  let assets = record.selected_assets()
  assert_eq(assets.length(), 1)
  assert_eq(assets[0].kind(), @activation.ProviderManifestDependency)
  assert_eq(assets[0].requirement_id(), "provider-requirement")
  assert_eq(assets[0].owner_identity(), "provider.owner")
  assert_eq(assets[0].asset_identity(), "manifest.asset")
  assert_eq(assets[0].revision(), 3)
  assert_eq(assets[0].digest(), manifest_digest)
  assert_false(
    project_revision_record_to_canonical_json(record).contains(
      "provider.unselected",
    ),
  )
}

///|
test "revision record rejects non canonical JSON and immutable revision conflict" {
  let project = storage_project()
  let (first_activation, _) = storage_activated_with_generation(project, 1L)
  let (second_activation, _) = storage_activated_with_generation(project, 2L)
  let first = try! ProjectRevisionRecord::new(project, first_activation)
  let second = try! ProjectRevisionRecord::new(project, second_activation)
  try
    project_revision_record_from_canonical_json(
      " " + project_revision_record_to_canonical_json(first),
    )
  catch {
    InvalidStorageRecord(_) => ()
    error => fail("unexpected revision JSON error: \{Repr(error)}")
  } noraise {
    _ => fail("non-canonical revision record was accepted")
  }
  let store = InMemoryProjectRevisionStore::new()
  ProjectRevisionStore::save(store, first)
  ProjectRevisionStore::save(store, second) catch {
    RevisionConflict(project_id, revision) => {
      assert_eq(project_id, "storage-project")
      assert_eq(revision, 1L)
      return
    }
    error => fail("unexpected immutable revision error: \{Repr(error)}")
  }
  fail("conflicting immutable project revision was accepted")
}

///|
test "memory filesystem exposes only flushed durable defensive bytes" {
  let filesystem = MemoryStorageFileSystem::new()
  let source : Array[Byte] = [b'a', b'b']
  StorageFileSystem::write_file(
    filesystem,
    "fixture/value",
    Bytes::from_array(source),
  )
  source[0] = b'z'
  assert_eq(
    StorageFileSystem::read_file(filesystem, "fixture/value"),
    Some(b"ab"),
  )
  let before_flush = filesystem.reboot()
  assert_eq(StorageFileSystem::read_file(before_flush, "fixture/value"), None)
  StorageFileSystem::flush_file(filesystem, "fixture/value")
  let rebooted = filesystem.reboot()
  let returned = StorageFileSystem::read_file(rebooted, "fixture/value").unwrap()
  let mutable = returned.to_array()
  mutable[0] = b'z'
  assert_eq(
    StorageFileSystem::read_file(rebooted, "fixture/value"),
    Some(b"ab"),
  )
  StorageFileSystem::write_file(filesystem, "../escape", b"x") catch {
    StorageIoFailure(_) => return
    error => fail("unexpected path boundary error: \{Repr(error)}")
  }
  fail("filesystem accepted path traversal")
}

///|
test "file project store survives reboot only after commit marker flush" {
  let project = storage_project()
  let (activated, _) = storage_activated(project)
  let record = try! ProjectRevisionRecord::new(project, activated)
  let (filesystem, storage) = file_storage_fixture()
  ProjectRevisionStore::save(storage, record)
  let rebooted = filesystem.reboot()
  let reopened = FileStorage::new(rebooted)
  let loaded = ProjectRevisionStore::load(
    reopened,
    project.id(),
    record.pin().revision(),
  ).unwrap()
  assert_eq(loaded.digest_hex(), record.digest_hex())
  let report = reopened.recover()
  assert_eq(report.committed_transaction_count(), 1)
  assert_eq(report.abandoned_staging_count(), 0)
  assert_eq(report.recovered_live_session_count(), 0)
}

///|
test "power cut before commit flush leaves only abandoned staging" {
  let project = storage_project()
  let (activated, _) = storage_activated(project)
  let record = try! ProjectRevisionRecord::new(project, activated)
  let (filesystem, storage) = file_storage_fixture()
  filesystem.interrupt_after_mutations(3)
  try ProjectRevisionStore::save(storage, record) catch {
    StorageTransactionInterrupted(_) => ()
    error => fail("unexpected injected interruption: \{Repr(error)}")
  } noraise {
    _ => fail("injected project commit interruption did not fire")
  }
  let rebooted = filesystem.reboot()
  let reopened = FileStorage::new(rebooted)
  assert_true(
    ProjectRevisionStore::load(reopened, project.id(), record.pin().revision())
    is None,
  )
  let report = reopened.recover()
  assert_eq(report.committed_transaction_count(), 0)
  assert_eq(report.abandoned_staging_count(), 1)
}

///|
test "transaction identity ignores declaration order" {
  let first = try! FileStorageManifest::new(
    CommitTerminalArtifact,
    [
      { name: "session-id", value: "ordered-session" },
      { name: "artifact-digest", value: "e".repeat(64) },
      { name: "sequence", value: "2" },
    ],
    [("journal-entry", b"journal"), ("artifact-node", b"artifact")],
  )
  let second = try! FileStorageManifest::new(
    CommitTerminalArtifact,
    [
      { name: "artifact-digest", value: "e".repeat(64) },
      { name: "session-id", value: "ordered-session" },
      { name: "sequence", value: "2" },
    ],
    [("artifact-node", b"artifact"), ("journal-entry", b"journal")],
  )
  assert_eq(first.transaction_id(), second.transaction_id())
  assert_eq(
    encode_file_storage_manifest(first),
    encode_file_storage_manifest(second),
  )
}

///|
test "transaction codec rejects operation-specific schema confusion" {
  let valid = try! FileStorageManifest::new(
    StoreArtifactNode,
    [{ name: "artifact-digest", value: "e".repeat(64) }],
    [("artifact-node", b"artifact")],
  )
  let confused = encode_file_storage_manifest(valid).to_array()
  confused[4] = b'C'
  ignore(decode_file_storage_manifest(Bytes::from_array(confused))) catch {
    InvalidStorageRecord(_) => return
    error => fail("unexpected schema-confusion error: \{Repr(error)}")
  }
  fail("operation-specific transaction schema confusion was accepted")
}

///|
test "transaction scan rejects oversized filesystem listings" {
  ignore(list_file_transactions(OversizedStorageListing::{  })) catch {
    StorageIoFailure(_) => return
    error => fail("unexpected oversized-listing error: \{Repr(error)}")
  }
  fail("oversized filesystem listing was accepted")
}

///|
test "partial checksum framed journal is quarantined and never projected" {
  let runnable = storage_runnable(storage_project())
  let (filesystem, storage) = file_storage_fixture()
  RunJournalStore::append(
    storage,
    try! RunJournalEntry::new(
      session_id="corrupt-journal",
      runnable_pin=runnable.pin(),
      sequence=1L,
      terminal=false,
      canonical_record=b"started",
    ),
  )
  let transactions = try! list_file_transactions(filesystem)
  assert_eq(transactions.length(), 1)
  let transaction_id = transactions[0].transaction_id
  filesystem.corrupt_durable_file(
    file_storage_staging_key(transaction_id, "journal-entry"),
    b"partial",
  )
  let rebooted = filesystem.reboot()
  let reopened = FileStorage::new(rebooted)
  try ignore(RunJournalStore::entries(reopened, "corrupt-journal")) catch {
    InvalidStorageRecord(_) => ()
    error => fail("unexpected corrupt journal error: \{Repr(error)}")
  } noraise {
    _ => fail("partial journal frame was projected")
  }
  let report = reopened.recover()
  assert_eq(report.quarantined_transaction_count(), 1)
  assert_eq(report.non_terminal_session_ids(), [])
}

///|
test "terminal journal and run artifact remain atomic across power loss" {
  let runnable = storage_runnable(storage_project())
  let (filesystem, storage) = file_storage_fixture()
  let started = try! RunJournalEntry::new(
    session_id="file-terminal",
    runnable_pin=runnable.pin(),
    sequence=1L,
    terminal=false,
    canonical_record=b"started",
  )
  RunJournalStore::append(storage, started)
  let terminal = try! RunJournalEntry::new(
    session_id="file-terminal",
    runnable_pin=runnable.pin(),
    sequence=2L,
    terminal=true,
    canonical_record=b"terminal",
  )
  let digest = "d".repeat(64)
  let artifact = try! ArtifactGraphNode::run_artifact(
    artifact_digest=digest,
    runnable_pin=runnable.pin(),
    canonical_payload=b"run-bundle",
  )
  filesystem.interrupt_after_mutations(5)
  try storage.commit_terminal_artifact(terminal, artifact) catch {
    StorageTransactionInterrupted(_) => ()
    error => fail("unexpected terminal interruption: \{Repr(error)}")
  } noraise {
    _ => fail("injected terminal interruption did not fire")
  }
  let rebooted = filesystem.reboot()
  let reopened = FileStorage::new(rebooted)
  let entries = RunJournalStore::entries(reopened, "file-terminal")
  assert_eq(entries.length(), 1)
  assert_false(entries[0].is_terminal())
  assert_true(ArtifactStore::get(reopened, digest) is None)
  let report = reopened.recover()
  assert_eq(report.abandoned_staging_count(), 1)
  assert_eq(report.non_terminal_session_ids(), ["file-terminal"])
  assert_eq(report.recovered_live_session_count(), 0)
  reopened.commit_terminal_artifact(terminal, artifact)
  let durable_again = rebooted.reboot()
  let final_store = FileStorage::new(durable_again)
  assert_true(
    RunJournalStore::entries(final_store, "file-terminal")[1].is_terminal(),
  )
  assert_eq(
    ArtifactStore::get(final_store, digest).unwrap().canonical_payload(),
    b"run-bundle",
  )
}

///|
test "missing or corrupt evidence blob blocks claim graph resolution" {
  let missing_digest = "1".repeat(64)
  let claim_digest = "2".repeat(64)
  let (filesystem, storage) = file_storage_fixture()
  ArtifactStore::put(
    storage,
    try! ArtifactGraphNode::verification_claim(
      artifact_digest=claim_digest,
      references=[missing_digest],
      canonical_payload=b"claim",
    ),
  )
  try ArtifactStore::resolve_claim_graph(storage, claim_digest) catch {
    MissingArtifactNode(digest) => assert_eq(digest, missing_digest)
    error => fail("unexpected missing graph error: \{Repr(error)}")
  } noraise {
    _ => fail("claim with missing blob resolved")
  }
  ArtifactStore::put(
    storage,
    try! ArtifactGraphNode::evidence_blob(
      artifact_digest=missing_digest,
      canonical_payload=b"blob",
    ),
  )
  assert_eq(
    ArtifactStore::resolve_claim_graph(storage, claim_digest).reachable_digests(),
    [missing_digest, claim_digest],
  )
  let mut blob_transaction_id = ""
  let transactions = try! list_file_transactions(filesystem)
  for transaction in transactions {
    if transaction.manifest.attribute("artifact-digest") == Some(missing_digest) {
      blob_transaction_id = transaction.transaction_id
    }
  }
  assert_false(blob_transaction_id.is_empty())
  let blob_path = file_storage_staging_key(blob_transaction_id, "artifact-node")
  filesystem.corrupt_durable_file(blob_path, b"partial")
  let rebooted = filesystem.reboot()
  let reopened = FileStorage::new(rebooted)
  try ArtifactStore::resolve_claim_graph(reopened, claim_digest) catch {
    CorruptArtifactNode(digest) => assert_eq(digest, missing_digest)
    error => fail("unexpected corrupt graph error: \{Repr(error)}")
  } noraise {
    _ => fail("claim with corrupt blob resolved")
  }
  assert_true(
    StorageFileSystem::read_file(
      rebooted,
      file_storage_quarantine_key(blob_transaction_id),
    )
    is Some(_),
  )
}

///|
test "claim pin protects graph and running session blocks garbage collection" {
  let blob_digest = "3".repeat(64)
  let claim_digest = "4".repeat(64)
  let garbage_digest = "5".repeat(64)
  let (_, storage) = file_storage_fixture()
  ArtifactStore::put(
    storage,
    try! ArtifactGraphNode::evidence_blob(
      artifact_digest=blob_digest,
      canonical_payload=b"pinned-blob",
    ),
  )
  ArtifactStore::put(
    storage,
    try! ArtifactGraphNode::verification_claim(
      artifact_digest=claim_digest,
      references=[blob_digest],
      canonical_payload=b"pinned-claim",
    ),
  )
  ArtifactStore::put(
    storage,
    try! ArtifactGraphNode::evidence_blob(
      artifact_digest=garbage_digest,
      canonical_payload=b"garbage",
    ),
  )
  ArtifactStore::pin_claim(storage, claim_digest)
  storage.begin_run("active-run")
  try storage.collect_garbage() catch {
    GarbageCollectionWhileRunning => ()
    error => fail("unexpected active-run GC error: \{Repr(error)}")
  } noraise {
    _ => fail("GC ran while a session was active")
  }
  storage.finish_run("active-run")
  let report = storage.collect_garbage()
  assert_eq(report.removed_digests(), [garbage_digest])
  assert_true(ArtifactStore::get(storage, blob_digest) is Some(_))
  assert_true(ArtifactStore::get(storage, claim_digest) is Some(_))
  assert_true(ArtifactStore::get(storage, garbage_digest) is None)
}

///|
test "file storage roundtrips assurance grant node kind and payload" {
  let claim_digest = "6".repeat(64)
  let grant_digest = "7".repeat(64)
  let (filesystem, storage) = file_storage_fixture()
  ArtifactStore::put(
    storage,
    try! ArtifactGraphNode::verification_claim(
      artifact_digest=claim_digest,
      references=["8".repeat(64)],
      canonical_payload=b"claim",
    ),
  )
  ArtifactStore::put(
    storage,
    try! ArtifactGraphNode::assurance_grant(
      artifact_digest=grant_digest,
      references=[claim_digest],
      canonical_payload=b"grant",
    ),
  )
  let reopened = FileStorage::new(filesystem.reboot())
  let node = ArtifactStore::get(reopened, grant_digest).unwrap()
  assert_eq(node.kind(), AssuranceGrantNode)
  assert_eq(node.references(), [claim_digest])
  assert_eq(node.canonical_payload(), b"grant")
}
