///|
/// Log-structured adapter implementing all three domain ports over one basic
/// filesystem capability. The shared value is the adapter-specific unit of
/// work boundary; it is not a fourth persistence contract.
pub struct FileStorage[F] {
  priv filesystem : F
  priv active_sessions : Array[String]
}

///|
pub fn[F] FileStorage::new(filesystem : F) -> FileStorage[F] {
  { filesystem, active_sessions: [] }
}

///|
pub impl[F : StorageFileSystem] ProjectRevisionStore for FileStorage[F] with fn save(
  self,
  record,
) -> Unit raise ProjectStorageError {
  let pin = record.pin()
  match
    load_file_project_revision(
      self.filesystem,
      pin.project_id(),
      pin.revision(),
    ) {
    Some(existing) => {
      if existing.digest_hex() == record.digest_hex() {
        return
      }
      raise RevisionConflict(pin.project_id().value(), pin.revision().value())
    }
    None => ()
  }
  let manifest = FileStorageManifest::new(
    StoreProjectRevision,
    [
      { name: "project-id", value: pin.project_id().value() },
      { name: "revision", value: pin.revision().value().to_string() },
    ],
    [
      (
        "project-record",
        @utf8.encode(project_revision_record_to_canonical_json(record)),
      ),
    ],
  )
  write_file_transaction(self.filesystem, manifest)
}

///|
pub impl[F : StorageFileSystem] ProjectRevisionStore for FileStorage[F] with fn load(
  self,
  project_id,
  revision,
) {
  load_file_project_revision(self.filesystem, project_id, revision)
}

///|
pub impl[F : StorageFileSystem] ProjectRevisionStore for FileStorage[F] with fn latest(
  self,
  project_id,
) {
  let mut latest : ProjectRevisionRecord? = None
  for transaction in list_file_transactions(self.filesystem) {
    if transaction.manifest.operation != StoreProjectRevision ||
      transaction.manifest.attribute("project-id") != Some(project_id.value()) {
      continue
    }
    if transaction.quarantined {
      raise InvalidStorageRecord("project revision transaction is quarantined")
    }
    let record = decode_project_revision_part(self.filesystem, transaction)
    match latest {
      Some(current) =>
        if record.pin().revision().value() > current.pin().revision().value() {
          latest = Some(record)
        }
      None => latest = Some(record)
    }
  }
  latest
}

///|
fn[F : StorageFileSystem] load_file_project_revision(
  filesystem : F,
  project_id : @model.ProjectId,
  revision : @document.ProjectRevision,
) -> ProjectRevisionRecord? raise ProjectStorageError {
  let mut found : ProjectRevisionRecord? = None
  for transaction in list_file_transactions(filesystem) {
    if transaction.manifest.operation != StoreProjectRevision ||
      transaction.manifest.attribute("project-id") != Some(project_id.value()) ||
      transaction.manifest.attribute("revision") !=
      Some(revision.value().to_string()) {
      continue
    }
    if transaction.quarantined {
      raise InvalidStorageRecord("project revision transaction is quarantined")
    }
    let record = decode_project_revision_part(filesystem, transaction)
    match found {
      Some(existing) =>
        if existing.digest_hex() != record.digest_hex() {
          raise RevisionConflict(project_id.value(), revision.value())
        }
      None => found = Some(record)
    }
  }
  found
}

///|
fn[F : StorageFileSystem] decode_project_revision_part(
  filesystem : F,
  transaction : CommittedFileTransaction,
) -> ProjectRevisionRecord raise ProjectStorageError {
  let payload = read_file_transaction_part(
    filesystem, transaction, "project-record",
  )
  let text = @utf8.decode(payload) catch {
    _ => raise InvalidStorageRecord("project revision record is not UTF-8")
  }
  let record = project_revision_record_from_canonical_json(text)
  let pin = record.pin()
  if transaction.manifest.attribute("project-id") !=
    Some(pin.project_id().value()) ||
    transaction.manifest.attribute("revision") !=
    Some(pin.revision().value().to_string()) {
    quarantine_file_transaction(
      filesystem,
      transaction.transaction_id,
      "project revision transaction identity mismatch",
    )
    raise InvalidStorageRecord("project revision transaction identity mismatch")
  }
  record
}

///|
pub impl[F : StorageFileSystem] RunJournalStore for FileStorage[F] with fn append(
  self,
  entry,
) -> Unit raise ProjectStorageError {
  if entry.is_terminal() {
    raise InvalidStorageRecord(
      "terminal journal entry requires atomic artifact commit",
    )
  }
  let existing = load_file_journal_entries(self.filesystem, entry.session_id())
  if !validate_journal_append(existing, entry) {
    return
  }
  let manifest = FileStorageManifest::new(
    AppendJournalEntry,
    [
      { name: "sequence", value: entry.sequence().to_string() },
      { name: "session-id", value: entry.session_id() },
    ],
    [("journal-entry", encode_journal_entry(entry))],
  )
  write_file_transaction(self.filesystem, manifest)
}

///|
pub impl[F : StorageFileSystem] RunJournalStore for FileStorage[F] with fn entries(
  self,
  session_id,
) {
  load_file_journal_entries(self.filesystem, session_id)
}

///|
fn[F : StorageFileSystem] load_file_journal_entries(
  filesystem : F,
  session_id : String,
) -> Array[RunJournalEntry] raise ProjectStorageError {
  if !valid_storage_key_component(session_id) {
    raise InvalidStorageRecord("journal session id is invalid")
  }
  let entries : Array[RunJournalEntry] = []
  for transaction in list_file_transactions(filesystem) {
    let operation = transaction.manifest.operation
    if (operation != AppendJournalEntry && operation != CommitTerminalArtifact) ||
      transaction.manifest.attribute("session-id") != Some(session_id) {
      continue
    }
    if transaction.quarantined {
      raise InvalidStorageRecord("journal transaction is quarantined")
    }
    entries.push(decode_checked_journal_entry(filesystem, transaction))
  }
  sort_journal_entries(entries)
  let validated : Array[RunJournalEntry] = []
  for entry in entries {
    if validate_journal_append(validated, entry) {
      validated.push(entry)
    }
  }
  validated
}

///|
fn[F : StorageFileSystem] decode_checked_journal_entry(
  filesystem : F,
  transaction : CommittedFileTransaction,
) -> RunJournalEntry raise ProjectStorageError {
  let entry = decode_journal_entry(
    read_file_transaction_part(filesystem, transaction, "journal-entry"),
  )
  let operation = transaction.manifest.operation
  if transaction.manifest.attribute("session-id") != Some(entry.session_id()) ||
    transaction.manifest.attribute("sequence") !=
    Some(entry.sequence().to_string()) ||
    (operation == AppendJournalEntry && entry.is_terminal()) ||
    (operation == CommitTerminalArtifact && !entry.is_terminal()) {
    quarantine_file_transaction(
      filesystem,
      transaction.transaction_id,
      "journal transaction identity mismatch",
    )
    raise InvalidStorageRecord("journal transaction identity mismatch")
  }
  entry
}

///|
pub impl[F : StorageFileSystem] ArtifactStore for FileStorage[F] with fn put(
  self,
  node,
) -> Unit raise ProjectStorageError {
  if node.kind() == RunArtifactNode {
    raise InvalidStorageRecord(
      "run artifact must be committed with its terminal journal entry",
    )
  }
  match load_file_artifact_node(self.filesystem, node.artifact_digest()) {
    Some(existing) => {
      if same_artifact_node(existing, node) {
        return
      }
      raise ArtifactConflict(node.artifact_digest())
    }
    None => ()
  }
  let manifest = FileStorageManifest::new(
    StoreArtifactNode,
    [{ name: "artifact-digest", value: node.artifact_digest() }],
    [("artifact-node", encode_artifact_node(node))],
  )
  write_file_transaction(self.filesystem, manifest)
}

///|
pub impl[F : StorageFileSystem] ArtifactStore for FileStorage[F] with fn get(
  self,
  digest,
) {
  load_file_artifact_node(self.filesystem, digest)
}

///|
pub impl[F : StorageFileSystem] ArtifactStore for FileStorage[F] with fn pin_claim(
  self,
  claim_digest,
) -> Unit raise ProjectStorageError {
  ignore(resolve_file_claim_graph(self, claim_digest))
  if file_pinned_claims(self.filesystem).contains(claim_digest) {
    return
  }
  let manifest = FileStorageManifest::new(
    PinVerificationClaim,
    [{ name: "claim-digest", value: claim_digest }],
    [("claim-pin", @utf8.encode(claim_digest))],
  )
  write_file_transaction(self.filesystem, manifest)
}

///|
pub impl[F : StorageFileSystem] ArtifactStore for FileStorage[F] with fn resolve_claim_graph(
  self,
  claim_digest,
) {
  resolve_file_claim_graph(self, claim_digest)
}

///|
fn[F : StorageFileSystem] load_file_artifact_node(
  filesystem : F,
  digest : String,
) -> ArtifactGraphNode? raise ProjectStorageError {
  if !valid_storage_digest(digest) {
    raise InvalidStorageRecord("artifact lookup digest is invalid")
  }
  let mut found : ArtifactGraphNode? = None
  for transaction in list_file_transactions(filesystem) {
    let operation = transaction.manifest.operation
    if (operation != StoreArtifactNode && operation != CommitTerminalArtifact) ||
      transaction.manifest.attribute("artifact-digest") != Some(digest) {
      continue
    }
    if transaction.quarantined {
      raise CorruptArtifactNode(digest)
    }
    let node = decode_artifact_node(
      read_file_transaction_part(filesystem, transaction, "artifact-node") catch {
        _ => raise CorruptArtifactNode(digest)
      },
    ) catch {
      _ => {
        quarantine_file_transaction(
          filesystem,
          transaction.transaction_id,
          "artifact node codec is invalid",
        )
        raise CorruptArtifactNode(digest)
      }
    }
    if node.artifact_digest() != digest {
      quarantine_file_transaction(
        filesystem,
        transaction.transaction_id,
        "artifact transaction identity mismatch",
      )
      raise CorruptArtifactNode(digest)
    }
    if (operation == StoreArtifactNode && node.kind() == RunArtifactNode) ||
      (operation == CommitTerminalArtifact && node.kind() != RunArtifactNode) {
      quarantine_file_transaction(
        filesystem,
        transaction.transaction_id,
        "artifact transaction kind mismatch",
      )
      raise CorruptArtifactNode(digest)
    }
    if operation == CommitTerminalArtifact {
      let terminal_entry = decode_checked_journal_entry(filesystem, transaction)
      validate_terminal_artifact_pair(terminal_entry, node) catch {
        _ => {
          quarantine_file_transaction(
            filesystem,
            transaction.transaction_id,
            "terminal artifact pair mismatch",
          )
          raise CorruptArtifactNode(digest)
        }
      }
    }
    match found {
      Some(existing) =>
        if !same_artifact_node(existing, node) {
          raise ArtifactConflict(digest)
        }
      None => found = Some(node)
    }
  }
  found
}

///|
fn[F : StorageFileSystem] resolve_file_claim_graph(
  storage : FileStorage[F],
  claim_digest : String,
) -> ArtifactGraphResolution raise ProjectStorageError {
  guard ArtifactStore::get(storage, claim_digest) is Some(root) else {
    raise MissingArtifactNode(claim_digest)
  }
  if root.kind() != VerificationClaimNode {
    raise ClaimGraphRequired(claim_digest)
  }
  let pending : Array[String] = [claim_digest]
  let reachable : Array[String] = []
  while !pending.is_empty() {
    if reachable.length() > 4_096 {
      raise InvalidStorageRecord("artifact graph exceeds bounded traversal")
    }
    let digest = pending.pop().unwrap()
    if reachable.contains(digest) {
      continue
    }
    guard ArtifactStore::get(storage, digest) is Some(node) else {
      raise MissingArtifactNode(digest)
    }
    reachable.push(digest)
    for reference in node.references() {
      pending.push(reference)
    }
  }
  ArtifactGraphResolution::new(claim_digest, reachable)
}

///|
fn[F : StorageFileSystem] file_pinned_claims(
  filesystem : F,
) -> Array[String] raise ProjectStorageError {
  let claims : Array[String] = []
  for transaction in list_file_transactions(filesystem) {
    if transaction.manifest.operation != PinVerificationClaim {
      continue
    }
    if transaction.quarantined {
      raise InvalidStorageRecord("claim pin transaction is quarantined")
    }
    let digest = @utf8.decode(
      read_file_transaction_part(filesystem, transaction, "claim-pin"),
    ) catch {
      _ => raise InvalidStorageRecord("claim pin is not UTF-8")
    }
    if !valid_storage_digest(digest) ||
      transaction.manifest.attribute("claim-digest") != Some(digest) {
      raise InvalidStorageRecord("claim pin identity is invalid")
    }
    if !claims.contains(digest) {
      claims.push(digest)
    }
  }
  claims.sort()
  claims
}

///|
pub fn[F : StorageFileSystem] FileStorage::commit_terminal_artifact(
  self : FileStorage[F],
  terminal_entry : RunJournalEntry,
  artifact : ArtifactGraphNode,
) -> Unit raise ProjectStorageError {
  validate_terminal_artifact_pair(terminal_entry, artifact)
  let entries = load_file_journal_entries(
    self.filesystem,
    terminal_entry.session_id(),
  )
  let append_journal = validate_journal_append(entries, terminal_entry)
  let put_artifact = match
    load_file_artifact_node(self.filesystem, artifact.artifact_digest()) {
    Some(existing) =>
      if same_artifact_node(existing, artifact) {
        false
      } else {
        raise ArtifactConflict(artifact.artifact_digest())
      }
    None => true
  }
  if append_journal != put_artifact {
    raise InvalidStorageRecord(
      "terminal commit refuses a pre-existing partial journal/artifact pair",
    )
  }
  if !append_journal {
    return
  }
  let manifest = FileStorageManifest::new(
    CommitTerminalArtifact,
    [
      { name: "artifact-digest", value: artifact.artifact_digest() },
      { name: "sequence", value: terminal_entry.sequence().to_string() },
      { name: "session-id", value: terminal_entry.session_id() },
    ],
    [
      ("artifact-node", encode_artifact_node(artifact)),
      ("journal-entry", encode_journal_entry(terminal_entry)),
    ],
  )
  write_file_transaction(self.filesystem, manifest)
}

///|
pub fn[F] FileStorage::begin_run(
  self : FileStorage[F],
  session_id : String,
) -> Unit raise ProjectStorageError {
  if !valid_storage_key_component(session_id) ||
    self.active_sessions.contains(session_id) {
    raise InvalidStorageRecord("active run session is invalid or duplicate")
  }
  self.active_sessions.push(session_id)
}

///|
pub fn[F] FileStorage::finish_run(
  self : FileStorage[F],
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
pub fn[F : StorageFileSystem] FileStorage::collect_garbage(
  self : FileStorage[F],
  retained_roots? : Array[String] = [],
) -> GarbageCollectionReport raise ProjectStorageError {
  if !self.active_sessions.is_empty() {
    raise GarbageCollectionWhileRunning
  }
  let transactions = list_file_transactions(self.filesystem)
  let nodes : Array[ArtifactGraphNode] = []
  for transaction in transactions {
    let operation = transaction.manifest.operation
    if operation == StoreArtifactNode || operation == CommitTerminalArtifact {
      let digest = transaction.manifest.attribute("artifact-digest").unwrap()
      guard load_file_artifact_node(self.filesystem, digest) is Some(node) else {
        raise MissingArtifactNode(digest)
      }
      if find_artifact_node(nodes, digest) is None {
        nodes.push(node)
      }
    }
  }
  let roots = artifact_gc_roots(
    nodes,
    file_pinned_claims(self.filesystem),
    retained_roots,
  )
  let reachable = resolve_reachable_artifacts(nodes, roots)
  let removed : Array[String] = []
  for transaction in transactions {
    if transaction.manifest.operation != StoreArtifactNode {
      continue
    }
    let digest = transaction.manifest.attribute("artifact-digest").unwrap()
    if reachable.contains(digest) {
      continue
    }
    for part in transaction.manifest.parts {
      self.filesystem.remove_file(
        file_storage_staging_key(transaction.transaction_id, part.name),
      )
    }
    self.filesystem.remove_file(
      file_storage_commit_key(transaction.transaction_id),
    )
    self.filesystem.remove_file(
      file_storage_quarantine_key(transaction.transaction_id),
    )
    removed.push(digest)
  }
  GarbageCollectionReport::new(nodes.length() - removed.length(), removed)
}

///|
pub struct FileStorageRecoveryReport {
  priv committed_transaction_count : Int
  priv quarantined_transaction_count : Int
  priv abandoned_staging_count : Int
  priv non_terminal_session_ids : Array[String]
}

///|
pub fn FileStorageRecoveryReport::committed_transaction_count(
  self : FileStorageRecoveryReport,
) -> Int {
  self.committed_transaction_count
}

///|
pub fn FileStorageRecoveryReport::quarantined_transaction_count(
  self : FileStorageRecoveryReport,
) -> Int {
  self.quarantined_transaction_count
}

///|
pub fn FileStorageRecoveryReport::abandoned_staging_count(
  self : FileStorageRecoveryReport,
) -> Int {
  self.abandoned_staging_count
}

///|
pub fn FileStorageRecoveryReport::non_terminal_session_ids(
  self : FileStorageRecoveryReport,
) -> Array[String] {
  self.non_terminal_session_ids.copy()
}

///|
pub fn FileStorageRecoveryReport::recovered_live_session_count(
  _self : FileStorageRecoveryReport,
) -> Int {
  0
}

///|
pub fn[F : StorageFileSystem] FileStorage::recover(
  self : FileStorage[F],
) -> FileStorageRecoveryReport raise ProjectStorageError {
  let initial = list_file_transactions_with_mode(
    self.filesystem,
    tolerate_invalid_marker=true,
  )
  for transaction in initial {
    if transaction.quarantined {
      continue
    }
    for part in transaction.manifest.parts {
      ignore(
        read_file_transaction_part(self.filesystem, transaction, part.name),
      ) catch {
        _ => ()
      }
    }
  }
  let transactions = list_file_transactions_with_mode(
    self.filesystem,
    tolerate_invalid_marker=true,
  )
  let committed_ids : Array[String] = []
  let mut quarantined_count = 0
  for transaction in transactions {
    committed_ids.push(transaction.transaction_id)
    if transaction.quarantined {
      quarantined_count = quarantined_count + 1
    }
  }
  let quarantine_paths = list_bounded_storage_files(
    self.filesystem,
    "quarantine/",
  )
  if quarantine_paths.length() > quarantined_count {
    quarantined_count = quarantine_paths.length()
  }
  let abandoned : Array[String] = []
  for key in list_bounded_storage_files(self.filesystem, "staging/") {
    let suffix = key[8:].to_owned()
    let pieces = suffix.split("/").to_array()
    if pieces.length() >= 2 {
      let transaction_id = pieces[0].to_owned()
      if valid_storage_digest(transaction_id) &&
        !committed_ids.contains(transaction_id) &&
        !abandoned.contains(transaction_id) {
        abandoned.push(transaction_id)
      }
    }
  }
  let session_ids : Array[String] = []
  for transaction in transactions {
    let operation = transaction.manifest.operation
    if operation == AppendJournalEntry || operation == CommitTerminalArtifact {
      match transaction.manifest.attribute("session-id") {
        Some(session_id) =>
          if !session_ids.contains(session_id) {
            session_ids.push(session_id)
          }
        None => ()
      }
    }
  }
  let non_terminal : Array[String] = []
  for session_id in session_ids {
    let entries = load_file_journal_entries(self.filesystem, session_id) catch {
      _ => continue
    }
    if !entries.is_empty() && !entries[entries.length() - 1].is_terminal() {
      non_terminal.push(session_id)
    }
  }
  non_terminal.sort()
  {
    committed_transaction_count: transactions.length(),
    quarantined_transaction_count: quarantined_count,
    abandoned_staging_count: abandoned.length(),
    non_terminal_session_ids: non_terminal,
  }
}
