///|
/// The three persistent ports owned by the headless IsoProject application.

///|
pub(all) suberror ProjectStorageError {
  InvalidStorageRecord(String)
  ProjectPinMismatch
  ProjectClosureMismatch
  MissingProjectRevision(String, Int64)
  RevisionConflict(String, Int64)
  JournalSequenceConflict(String, Int64)
  ArtifactConflict(String)
  MissingArtifactNode(String)
  CorruptArtifactNode(String)
  ClaimGraphRequired(String)
  StorageIoFailure(String)
  StorageTransactionInterrupted(String)
  GarbageCollectionWhileRunning
} derive(Eq, Debug)

///|
pub struct RunJournalEntry {
  priv session_id : String
  priv runnable_pin_digest : String
  priv sequence : Int64
  priv terminal : Bool
  priv canonical_record : Bytes
}

///|
pub fn RunJournalEntry::new(
  session_id~ : String,
  runnable_pin~ : @activation.RunnableRevisionPin,
  sequence~ : Int64,
  terminal~ : Bool,
  canonical_record~ : Bytes,
) -> RunJournalEntry raise ProjectStorageError {
  run_journal_entry_from_fields(
    session_id,
    runnable_pin.digest_hex(),
    sequence,
    terminal,
    canonical_record,
  )
}

///|
fn run_journal_entry_from_fields(
  session_id : String,
  runnable_pin_digest : String,
  sequence : Int64,
  terminal : Bool,
  canonical_record : Bytes,
) -> RunJournalEntry raise ProjectStorageError {
  if session_id.is_empty() ||
    !valid_storage_key_component(session_id) ||
    !valid_storage_digest(runnable_pin_digest) ||
    sequence <= 0L ||
    canonical_record.length() == 0 {
    raise InvalidStorageRecord("run journal entry is invalid")
  }
  {
    session_id,
    runnable_pin_digest,
    sequence,
    terminal,
    canonical_record: copy_storage_bytes(canonical_record),
  }
}

///|
pub fn RunJournalEntry::session_id(self : RunJournalEntry) -> String {
  self.session_id
}

///|
pub fn RunJournalEntry::runnable_pin_digest(self : RunJournalEntry) -> String {
  self.runnable_pin_digest
}

///|
pub fn RunJournalEntry::sequence(self : RunJournalEntry) -> Int64 {
  self.sequence
}

///|
pub fn RunJournalEntry::is_terminal(self : RunJournalEntry) -> Bool {
  self.terminal
}

///|
pub fn RunJournalEntry::canonical_record(self : RunJournalEntry) -> Bytes {
  copy_storage_bytes(self.canonical_record)
}

///|
pub(open) trait ProjectRevisionStore {
  fn save(Self, ProjectRevisionRecord) -> Unit raise ProjectStorageError
  fn load(Self, @model.ProjectId, @document.ProjectRevision) -> ProjectRevisionRecord? raise ProjectStorageError
  fn latest(Self, @model.ProjectId) -> ProjectRevisionRecord? raise ProjectStorageError
}

///|
pub(open) trait RunJournalStore {
  fn append(Self, RunJournalEntry) -> Unit raise ProjectStorageError
  fn entries(Self, String) -> Array[RunJournalEntry] raise ProjectStorageError
}

///|
pub(open) trait ArtifactStore {
  fn put(Self, ArtifactGraphNode) -> Unit raise ProjectStorageError
  fn get(Self, String) -> ArtifactGraphNode? raise ProjectStorageError
  fn pin_claim(Self, String) -> Unit raise ProjectStorageError
  fn resolve_claim_graph(Self, String) -> ArtifactGraphResolution raise ProjectStorageError
}

///|
/// Promotion gate that proves the activated closure is exactly the immutable
/// record loaded through the ProjectRevisionStore port.
pub fn[S : ProjectRevisionStore] promote_stored_runnable_revision(
  store : S,
  activated : @activation.ActivatedProjectRevision,
  availability : @activation.RuntimeAvailability,
  now_ns~ : Int64,
) -> @activation.RunnableRevision raise ProjectStorageError {
  let pin = activated.pin().revision_pin()
  guard store.load(pin.project_id(), pin.revision()) is Some(record) else {
    raise MissingProjectRevision(
      pin.project_id().value(),
      pin.revision().value(),
    )
  }
  if !record.matches_activated(activated) {
    raise ProjectClosureMismatch
  }
  @activation.promote_runnable_revision(activated, availability, now_ns~) catch {
    error =>
      raise InvalidStorageRecord("runnable promotion failed: \{Repr(error)}")
  }
}

///|
pub struct InMemoryProjectRevisionStore {
  priv revisions : Array[ProjectRevisionRecord]
}

///|
pub fn InMemoryProjectRevisionStore::new() -> InMemoryProjectRevisionStore {
  { revisions: [] }
}

///|
pub impl ProjectRevisionStore for InMemoryProjectRevisionStore with fn save(
  self,
  record,
) -> Unit raise ProjectStorageError {
  let pin = record.pin()
  for existing in self.revisions {
    if existing.pin().project_id() == pin.project_id() &&
      existing.pin().revision().value() == pin.revision().value() {
      if existing.digest_hex() == record.digest_hex() {
        return
      }
      raise RevisionConflict(pin.project_id().value(), pin.revision().value())
    }
  }
  self.revisions.push(copy_project_revision_record(record))
}

///|
pub impl ProjectRevisionStore for InMemoryProjectRevisionStore with fn load(
  self,
  project_id,
  revision,
) {
  for existing in self.revisions {
    if existing.pin().project_id() == project_id &&
      existing.pin().revision().value() == revision.value() {
      return Some(copy_project_revision_record(existing))
    }
  }
  None
}

///|
pub impl ProjectRevisionStore for InMemoryProjectRevisionStore with fn latest(
  self,
  project_id,
) {
  let mut latest : ProjectRevisionRecord? = None
  for existing in self.revisions {
    if existing.pin().project_id() == project_id {
      match latest {
        Some(current) =>
          if existing.pin().revision().value() >
            current.pin().revision().value() {
            latest = Some(existing)
          }
        None => latest = Some(existing)
      }
    }
  }
  latest.map(copy_project_revision_record)
}

///|
pub struct InMemoryRunJournalStore {
  priv values : Array[RunJournalEntry]
}

///|
pub fn InMemoryRunJournalStore::new() -> InMemoryRunJournalStore {
  { values: [] }
}

///|
pub fn InMemoryRunJournalStore::snapshot_entries(
  self : InMemoryRunJournalStore,
  session_id : String,
) -> Array[RunJournalEntry] {
  let entries : Array[RunJournalEntry] = []
  for value in self.values {
    if value.session_id() == session_id {
      entries.push(copy_journal_entry(value))
    }
  }
  sort_journal_entries(entries)
  entries
}

///|
fn validate_journal_append(
  values : Array[RunJournalEntry],
  entry : RunJournalEntry,
) -> Bool raise ProjectStorageError {
  let mut latest_sequence = 0L
  let mut terminal_seen = false
  for existing in values {
    if existing.session_id() == entry.session_id() &&
      existing.sequence() == entry.sequence() {
      if existing.runnable_pin_digest() == entry.runnable_pin_digest() &&
        existing.is_terminal() == entry.is_terminal() &&
        existing.canonical_record() == entry.canonical_record() {
        return false
      }
      raise JournalSequenceConflict(entry.session_id(), entry.sequence())
    }
    if existing.session_id() == entry.session_id() {
      if existing.runnable_pin_digest() != entry.runnable_pin_digest() {
        raise InvalidStorageRecord(
          "run journal session cannot change runnable revision pin",
        )
      }
      if existing.sequence() > latest_sequence {
        latest_sequence = existing.sequence()
      }
      if existing.is_terminal() {
        terminal_seen = true
      }
    }
  }
  if terminal_seen {
    raise InvalidStorageRecord("cannot append after terminal journal entry")
  }
  if entry.sequence() != latest_sequence + 1L {
    raise JournalSequenceConflict(entry.session_id(), entry.sequence())
  }
  true
}

///|
pub impl RunJournalStore for InMemoryRunJournalStore with fn append(self, entry) -> Unit raise ProjectStorageError {
  if entry.is_terminal() {
    raise InvalidStorageRecord(
      "terminal journal entry requires atomic artifact commit",
    )
  }
  if validate_journal_append(self.values, entry) {
    self.values.push(copy_journal_entry(entry))
  }
}

///|
pub impl RunJournalStore for InMemoryRunJournalStore with fn entries(
  self,
  session_id,
) {
  self.snapshot_entries(session_id)
}

///|
pub struct InMemoryArtifactStore {
  priv mut values : Array[ArtifactGraphNode]
  priv pinned_claims : Array[String]
  priv active_sessions : Array[String]
}

///|
pub fn InMemoryArtifactStore::new() -> InMemoryArtifactStore {
  { values: [], pinned_claims: [], active_sessions: [] }
}

///|
fn validate_artifact_put(
  values : Array[ArtifactGraphNode],
  node : ArtifactGraphNode,
) -> Bool raise ProjectStorageError {
  for existing in values {
    if existing.artifact_digest() == node.artifact_digest() {
      if same_artifact_node(existing, node) {
        return false
      }
      raise ArtifactConflict(node.artifact_digest())
    }
  }
  true
}

///|
pub impl ArtifactStore for InMemoryArtifactStore with fn put(self, node) -> Unit raise ProjectStorageError {
  if node.kind() == RunArtifactNode {
    raise InvalidStorageRecord(
      "run artifact must be committed with its terminal journal entry",
    )
  }
  if validate_artifact_put(self.values, node) {
    self.values.push(copy_artifact_node(node))
  }
}

///|
pub impl ArtifactStore for InMemoryArtifactStore with fn get(self, digest) {
  find_artifact_node(self.values, digest).map(copy_artifact_node)
}

///|
pub impl ArtifactStore for InMemoryArtifactStore with fn pin_claim(
  self,
  claim_digest,
) -> Unit raise ProjectStorageError {
  let resolution = resolve_artifact_graph(self.values, claim_digest)
  ignore(resolution)
  if !self.pinned_claims.contains(claim_digest) {
    self.pinned_claims.push(claim_digest)
    self.pinned_claims.sort()
  }
}

///|
pub impl ArtifactStore for InMemoryArtifactStore with fn resolve_claim_graph(
  self,
  claim_digest,
) {
  resolve_artifact_graph(self.values, claim_digest)
}

///|
pub fn InMemoryArtifactStore::begin_run(
  self : InMemoryArtifactStore,
  session_id : String,
) -> Unit raise ProjectStorageError {
  if !valid_storage_key_component(session_id) ||
    self.active_sessions.contains(session_id) {
    raise InvalidStorageRecord("active run session is invalid or duplicate")
  }
  self.active_sessions.push(session_id)
}

///|
pub fn InMemoryArtifactStore::finish_run(
  self : InMemoryArtifactStore,
  session_id : String,
) -> Unit raise ProjectStorageError {
  let remaining : Array[String] = []
  let mut found = false
  for active in self.active_sessions {
    if active == session_id {
      found = true
    } else {
      remaining.push(active)
    }
  }
  if !found {
    raise InvalidStorageRecord("active run session is missing")
  }
  self.active_sessions.clear()
  self.active_sessions.push_iter(remaining.iter())
}

///|
pub fn InMemoryArtifactStore::collect_garbage(
  self : InMemoryArtifactStore,
  retained_roots? : Array[String] = [],
) -> GarbageCollectionReport raise ProjectStorageError {
  if !self.active_sessions.is_empty() {
    raise GarbageCollectionWhileRunning
  }
  let roots = artifact_gc_roots(self.values, self.pinned_claims, retained_roots)
  let reachable = resolve_reachable_artifacts(self.values, roots)
  let survivors : Array[ArtifactGraphNode] = []
  let removed : Array[String] = []
  for node in self.values {
    if reachable.contains(node.artifact_digest()) {
      survivors.push(node)
    } else {
      removed.push(node.artifact_digest())
    }
  }
  self.values = survivors
  GarbageCollectionReport::new(self.values.length(), removed)
}

///|
/// Atomically closes one in-memory journal session with its run artifact. This
/// is an adapter-specific unit of work over the existing two persistent ports.
pub fn commit_terminal_artifact(
  journal_store : InMemoryRunJournalStore,
  terminal_entry : RunJournalEntry,
  artifact_store : InMemoryArtifactStore,
  artifact : ArtifactGraphNode,
) -> Unit raise ProjectStorageError {
  validate_terminal_artifact_pair(terminal_entry, artifact)
  let append_journal = validate_journal_append(
    journal_store.values,
    terminal_entry,
  )
  let put_artifact = validate_artifact_put(artifact_store.values, artifact)
  if append_journal != put_artifact {
    raise InvalidStorageRecord(
      "terminal commit refuses a pre-existing partial journal/artifact pair",
    )
  }
  if append_journal {
    journal_store.values.push(copy_journal_entry(terminal_entry))
    artifact_store.values.push(copy_artifact_node(artifact))
  }
}

///|
fn validate_terminal_artifact_pair(
  terminal_entry : RunJournalEntry,
  artifact : ArtifactGraphNode,
) -> Unit raise ProjectStorageError {
  if !terminal_entry.is_terminal() || artifact.kind() != RunArtifactNode {
    raise InvalidStorageRecord(
      "terminal commit requires terminal journal and run artifact",
    )
  }
  if artifact.runnable_pin_digest() !=
    Some(terminal_entry.runnable_pin_digest()) {
    raise InvalidStorageRecord(
      "terminal journal and artifact must share one runnable revision pin",
    )
  }
}

///|
fn resolve_artifact_graph(
  values : Array[ArtifactGraphNode],
  claim_digest : String,
) -> ArtifactGraphResolution raise ProjectStorageError {
  guard find_artifact_node(values, claim_digest) is Some(root) else {
    raise MissingArtifactNode(claim_digest)
  }
  if root.kind() != VerificationClaimNode {
    raise ClaimGraphRequired(claim_digest)
  }
  let reachable = resolve_reachable_artifacts(values, [claim_digest])
  ArtifactGraphResolution::new(claim_digest, reachable)
}

///|
fn resolve_reachable_artifacts(
  values : Array[ArtifactGraphNode],
  roots : Array[String],
) -> Array[String] raise ProjectStorageError {
  let pending = roots.copy()
  let reachable : Array[String] = []
  while !pending.is_empty() {
    if reachable.length() > 4_096 {
      raise InvalidStorageRecord("artifact graph exceeds bounded traversal")
    }
    let digest = pending.pop().unwrap()
    if reachable.contains(digest) {
      continue
    }
    guard find_artifact_node(values, digest) is Some(node) else {
      raise MissingArtifactNode(digest)
    }
    reachable.push(digest)
    for reference in node.references() {
      pending.push(reference)
    }
  }
  reachable.sort()
  reachable
}

///|
fn artifact_gc_roots(
  values : Array[ArtifactGraphNode],
  pinned_claims : Array[String],
  retained_roots : Array[String],
) -> Array[String] raise ProjectStorageError {
  let roots = pinned_claims.copy()
  for root in retained_roots {
    if !valid_storage_digest(root) {
      raise InvalidStorageRecord("GC retention root digest is invalid")
    }
    if !roots.contains(root) {
      roots.push(root)
    }
  }
  for node in values {
    if node.kind() == RunArtifactNode && !roots.contains(node.artifact_digest()) {
      roots.push(node.artifact_digest())
    }
  }
  roots.sort()
  roots
}

///|
fn find_artifact_node(
  values : Array[ArtifactGraphNode],
  digest : String,
) -> ArtifactGraphNode? {
  for node in values {
    if node.artifact_digest() == digest {
      return Some(node)
    }
  }
  None
}

///|
fn same_artifact_node(
  left : ArtifactGraphNode,
  right : ArtifactGraphNode,
) -> Bool {
  left.kind() == right.kind() &&
  left.artifact_digest() == right.artifact_digest() &&
  left.runnable_pin_digest() == right.runnable_pin_digest() &&
  left.references() == right.references() &&
  left.canonical_payload() == right.canonical_payload()
}

///|
fn copy_project_revision_record(
  record : ProjectRevisionRecord,
) -> ProjectRevisionRecord {
  try! project_revision_record_from_canonical_json(
    project_revision_record_to_canonical_json(record),
  )
}

///|
fn copy_journal_entry(entry : RunJournalEntry) -> RunJournalEntry {
  {
    session_id: entry.session_id(),
    runnable_pin_digest: entry.runnable_pin_digest(),
    sequence: entry.sequence(),
    terminal: entry.is_terminal(),
    canonical_record: entry.canonical_record(),
  }
}

///|
fn sort_journal_entries(entries : Array[RunJournalEntry]) -> Unit {
  entries.sort_by((left, right) => {
    if left.sequence() < right.sequence() {
      -1
    } else if left.sequence() > right.sequence() {
      1
    } else {
      0
    }
  })
}

///|
fn copy_storage_bytes(value : Bytes) -> Bytes {
  Bytes::from_array(value.to_array())
}

///|
fn valid_storage_digest(value : String) -> Bool {
  if value.length() != 64 {
    return false
  }
  value.all(char => (char >= '0' && char <= '9') || (char >= 'a' && char <= 'f'))
}

///|
fn valid_storage_key_component(value : String) -> Bool {
  if value.is_empty() || value.length() > 128 || value == "." || value == ".." {
    return false
  }
  value.all(char => {
    (char >= 'a' && char <= 'z') ||
    (char >= 'A' && char <= 'Z') ||
    (char >= '0' && char <= '9') ||
    char == '-' ||
    char == '_' ||
    char == '.'
  })
}
