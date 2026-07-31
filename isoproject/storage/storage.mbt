///|
/// The three persistent ports owned by the headless IsoProject application.

///|
pub(all) suberror ProjectStorageError {
  InvalidStorageRecord(String)
  ProjectPinMismatch
  RevisionConflict(String, Int64)
  JournalSequenceConflict(String, Int64)
  ArtifactConflict(String)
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
  if session_id.is_empty() || sequence <= 0L || canonical_record.length() == 0 {
    raise InvalidStorageRecord("run journal entry is invalid")
  }
  {
    session_id,
    runnable_pin_digest: runnable_pin.digest_hex(),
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
pub struct StoredArtifact {
  priv artifact_digest : String
  priv runnable_pin_digest : String
  priv canonical_bundle : Bytes
}

///|
pub fn StoredArtifact::new(
  artifact_digest~ : String,
  runnable_pin~ : @activation.RunnableRevisionPin,
  canonical_bundle~ : Bytes,
) -> StoredArtifact raise ProjectStorageError {
  if !valid_storage_digest(artifact_digest) || canonical_bundle.length() == 0 {
    raise InvalidStorageRecord("stored artifact is invalid")
  }
  {
    artifact_digest,
    runnable_pin_digest: runnable_pin.digest_hex(),
    canonical_bundle: copy_storage_bytes(canonical_bundle),
  }
}

///|
pub fn StoredArtifact::artifact_digest(self : StoredArtifact) -> String {
  self.artifact_digest
}

///|
pub fn StoredArtifact::runnable_pin_digest(self : StoredArtifact) -> String {
  self.runnable_pin_digest
}

///|
pub fn StoredArtifact::canonical_bundle(self : StoredArtifact) -> Bytes {
  copy_storage_bytes(self.canonical_bundle)
}

///|
pub(open) trait ProjectRevisionStore {
  fn save(Self, @document.ProjectRevisionPin, @model.ProjectDocument) -> Unit raise ProjectStorageError
  fn load(Self, @model.ProjectId, @document.ProjectRevision) -> @model.ProjectDocument?
  fn latest_pin(Self, @model.ProjectId) -> @document.ProjectRevisionPin?
}

///|
pub(open) trait RunJournalStore {
  fn append(Self, RunJournalEntry) -> Unit raise ProjectStorageError
  fn entries(Self, String) -> Array[RunJournalEntry]
}

///|
pub(open) trait ArtifactStore {
  fn put(Self, StoredArtifact) -> Unit raise ProjectStorageError
  fn get(Self, String) -> StoredArtifact?
}

///|
priv struct StoredProjectRevision {
  pin : @document.ProjectRevisionPin
  document : @model.ProjectDocument
}

///|
pub struct InMemoryProjectRevisionStore {
  priv revisions : Array[StoredProjectRevision]
}

///|
pub fn InMemoryProjectRevisionStore::new() -> InMemoryProjectRevisionStore {
  { revisions: [] }
}

///|
pub impl ProjectRevisionStore for InMemoryProjectRevisionStore with fn save(
  self,
  pin,
  document,
) -> Unit raise ProjectStorageError {
  if !pin.matches(document) {
    raise ProjectPinMismatch
  }
  for existing in self.revisions {
    if existing.pin.project_id() == pin.project_id() &&
      existing.pin.revision().value() == pin.revision().value() {
      if existing.pin.document_digest().to_hex() ==
        pin.document_digest().to_hex() {
        return
      }
      raise RevisionConflict(pin.project_id().value(), pin.revision().value())
    }
  }
  self.revisions.push({ pin, document })
}

///|
pub impl ProjectRevisionStore for InMemoryProjectRevisionStore with fn load(
  self,
  project_id,
  revision,
) {
  for existing in self.revisions {
    if existing.pin.project_id() == project_id &&
      existing.pin.revision().value() == revision.value() {
      return Some(existing.document)
    }
  }
  None
}

///|
pub impl ProjectRevisionStore for InMemoryProjectRevisionStore with fn latest_pin(
  self,
  project_id,
) {
  let mut latest : @document.ProjectRevisionPin? = None
  for existing in self.revisions {
    if existing.pin.project_id() == project_id {
      match latest {
        Some(current) =>
          if existing.pin.revision().value() > current.revision().value() {
            latest = Some(existing.pin)
          }
        None => latest = Some(existing.pin)
      }
    }
  }
  latest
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
fn InMemoryRunJournalStore::validate_append(
  self : InMemoryRunJournalStore,
  entry : RunJournalEntry,
) -> Bool raise ProjectStorageError {
  let mut latest_sequence = 0L
  let mut terminal_seen = false
  for existing in self.values {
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
  if self.validate_append(entry) {
    self.values.push(copy_journal_entry(entry))
  }
}

///|
pub impl RunJournalStore for InMemoryRunJournalStore with fn entries(
  self,
  session_id,
) {
  let entries : Array[RunJournalEntry] = []
  for value in self.values {
    if value.session_id() == session_id {
      entries.push(copy_journal_entry(value))
    }
  }
  entries.sort_by((left, right) => {
    if left.sequence() < right.sequence() {
      -1
    } else if left.sequence() > right.sequence() {
      1
    } else {
      0
    }
  })
  entries
}

///|
pub struct InMemoryArtifactStore {
  priv values : Array[StoredArtifact]
}

///|
pub fn InMemoryArtifactStore::new() -> InMemoryArtifactStore {
  { values: [] }
}

///|
fn InMemoryArtifactStore::validate_put(
  self : InMemoryArtifactStore,
  artifact : StoredArtifact,
) -> Bool raise ProjectStorageError {
  for existing in self.values {
    if existing.artifact_digest() == artifact.artifact_digest() {
      if existing.runnable_pin_digest() == artifact.runnable_pin_digest() &&
        existing.canonical_bundle() == artifact.canonical_bundle() {
        return false
      }
      raise ArtifactConflict(artifact.artifact_digest())
    }
  }
  true
}

///|
pub impl ArtifactStore for InMemoryArtifactStore with fn put(self, artifact) -> Unit raise ProjectStorageError {
  if self.validate_put(artifact) {
    self.values.push(copy_artifact(artifact))
  }
}

///|
/// Atomically closes one in-memory journal session with its content-addressed
/// artifact. This is an adapter-specific unit of work over the existing two
/// persistent ports, not a fourth persistence contract.
pub fn commit_terminal_artifact(
  journal_store : InMemoryRunJournalStore,
  terminal_entry : RunJournalEntry,
  artifact_store : InMemoryArtifactStore,
  artifact : StoredArtifact,
) -> Unit raise ProjectStorageError {
  if !terminal_entry.is_terminal() {
    raise InvalidStorageRecord(
      "terminal commit requires a terminal journal entry",
    )
  }
  if terminal_entry.runnable_pin_digest() != artifact.runnable_pin_digest() {
    raise InvalidStorageRecord(
      "terminal journal and artifact must share one runnable revision pin",
    )
  }
  let append_journal = journal_store.validate_append(terminal_entry)
  let put_artifact = artifact_store.validate_put(artifact)
  if append_journal != put_artifact {
    raise InvalidStorageRecord(
      "terminal commit refuses a pre-existing partial journal/artifact pair",
    )
  }
  if append_journal {
    journal_store.values.push(copy_journal_entry(terminal_entry))
    artifact_store.values.push(copy_artifact(artifact))
  }
}

///|
pub impl ArtifactStore for InMemoryArtifactStore with fn get(
  self,
  artifact_digest,
) {
  for existing in self.values {
    if existing.artifact_digest() == artifact_digest {
      return Some(copy_artifact(existing))
    }
  }
  None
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
fn copy_artifact(artifact : StoredArtifact) -> StoredArtifact {
  {
    artifact_digest: artifact.artifact_digest(),
    runnable_pin_digest: artifact.runnable_pin_digest(),
    canonical_bundle: artifact.canonical_bundle(),
  }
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
