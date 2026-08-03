///|
priv enum FileStorageOperation {
  StoreProjectRevision
  AppendJournalEntry
  StoreArtifactNode
  CommitTerminalArtifact
  PinVerificationClaim
} derive(Eq)

///|
fn FileStorageOperation::tag(self : FileStorageOperation) -> Byte {
  match self {
    StoreProjectRevision => b'P'
    AppendJournalEntry => b'J'
    StoreArtifactNode => b'A'
    CommitTerminalArtifact => b'T'
    PinVerificationClaim => b'C'
  }
}

///|
fn file_storage_operation_from_tag(
  tag : Byte,
) -> FileStorageOperation raise ProjectStorageError {
  match tag {
    b'P' => StoreProjectRevision
    b'J' => AppendJournalEntry
    b'A' => StoreArtifactNode
    b'T' => CommitTerminalArtifact
    b'C' => PinVerificationClaim
    _ => raise InvalidStorageRecord("unknown file transaction operation")
  }
}

///|
priv struct FileStorageAttribute {
  name : String
  value : String
}

///|
priv struct FileStoragePart {
  name : String
  checksum : String
  frame : Bytes
}

///|
priv struct FileStorageManifest {
  operation : FileStorageOperation
  attributes : Array[FileStorageAttribute]
  parts : Array[FileStoragePart]
}

///|
fn FileStorageManifest::new(
  operation : FileStorageOperation,
  attributes : Array[FileStorageAttribute],
  parts : Array[(String, Bytes)],
) -> FileStorageManifest raise ProjectStorageError {
  if attributes.is_empty() || parts.is_empty() || parts.length() > 4 {
    raise InvalidStorageRecord("file transaction manifest shape is invalid")
  }
  let sorted_attributes = attributes.copy()
  sorted_attributes.sort_by((left, right) => left.name.compare(right.name))
  let mut previous_attribute : String? = None
  for attribute in sorted_attributes {
    if !valid_storage_key_component(attribute.name) ||
      attribute.value.is_empty() ||
      previous_attribute == Some(attribute.name) {
      raise InvalidStorageRecord("file transaction attribute is invalid")
    }
    previous_attribute = Some(attribute.name)
  }
  let framed_parts : Array[FileStoragePart] = []
  for item in parts {
    let (name, payload) = item
    if !valid_storage_key_component(name) {
      raise InvalidStorageRecord("file transaction part name is invalid")
    }
    let frame = encode_checksum_frame(payload)
    framed_parts.push({ name, checksum: storage_checksum_hex(frame), frame })
  }
  framed_parts.sort_by((left, right) => left.name.compare(right.name))
  let mut previous_part : String? = None
  for part in framed_parts {
    if previous_part == Some(part.name) {
      raise InvalidStorageRecord("file transaction part name is duplicate")
    }
    previous_part = Some(part.name)
  }
  let manifest = {
    operation,
    attributes: sorted_attributes,
    parts: framed_parts,
  }
  validate_file_storage_manifest_shape(manifest)
  manifest
}

///|
fn validate_file_storage_manifest_shape(
  manifest : FileStorageManifest,
) -> Unit raise ProjectStorageError {
  let expected = match manifest.operation {
    StoreProjectRevision => (["project-id", "revision"], ["project-record"])
    AppendJournalEntry => (["sequence", "session-id"], ["journal-entry"])
    StoreArtifactNode => (["artifact-digest"], ["artifact-node"])
    CommitTerminalArtifact =>
      (
        ["artifact-digest", "sequence", "session-id"],
        ["artifact-node", "journal-entry"],
      )
    PinVerificationClaim => (["claim-digest"], ["claim-pin"])
  }
  let (attribute_names, part_names) = expected
  if manifest.attributes.length() != attribute_names.length() ||
    manifest.parts.length() != part_names.length() {
    raise InvalidStorageRecord("file transaction operation shape is invalid")
  }
  for expected_name in attribute_names {
    if !manifest.attributes.any(attribute => attribute.name == expected_name) {
      raise InvalidStorageRecord(
        "file transaction operation attributes are invalid",
      )
    }
  }
  for expected_name in part_names {
    if !manifest.parts.any(part => part.name == expected_name) {
      raise InvalidStorageRecord("file transaction operation parts are invalid")
    }
  }
}

///|
fn FileStorageManifest::attribute(
  self : FileStorageManifest,
  name : String,
) -> String? {
  for attribute in self.attributes {
    if attribute.name == name {
      return Some(attribute.value)
    }
  }
  None
}

///|
fn encode_file_storage_manifest(manifest : FileStorageManifest) -> Bytes {
  let output : Array[Byte] = []
  append_storage_u32(output, 1)
  output.push(manifest.operation.tag())
  append_storage_u32(output, manifest.attributes.length())
  for attribute in manifest.attributes {
    try! append_storage_sized_text(output, attribute.name)
    try! append_storage_sized_text(output, attribute.value)
  }
  append_storage_u32(output, manifest.parts.length())
  for part in manifest.parts {
    try! append_storage_sized_text(output, part.name)
    try! append_storage_sized_text(output, part.checksum)
  }
  Bytes::from_array(output)
}

///|
fn decode_file_storage_manifest(
  payload : Bytes,
) -> FileStorageManifest raise ProjectStorageError {
  let cursor = StorageBinaryCursor::new(payload)
  if cursor.read_u32() != 1 {
    raise InvalidStorageRecord("unsupported file transaction manifest version")
  }
  let operation = file_storage_operation_from_tag(cursor.read_byte())
  let attribute_count = cursor.read_u32()
  if attribute_count <= 0 || attribute_count > 8 {
    raise InvalidStorageRecord("file transaction attribute count is invalid")
  }
  let attributes : Array[FileStorageAttribute] = []
  for _ in 0..<attribute_count {
    attributes.push({ name: cursor.read_text(), value: cursor.read_text() })
  }
  let part_count = cursor.read_u32()
  if part_count <= 0 || part_count > 4 {
    raise InvalidStorageRecord("file transaction part count is invalid")
  }
  let parts : Array[FileStoragePart] = []
  for _ in 0..<part_count {
    parts.push({
      name: cursor.read_text(),
      checksum: cursor.read_text(),
      frame: b"placeholder",
    })
  }
  cursor.finish()
  let sorted_attributes = attributes.copy()
  sorted_attributes.sort_by((left, right) => left.name.compare(right.name))
  let sorted_parts = parts.copy()
  sorted_parts.sort_by((left, right) => left.name.compare(right.name))
  if attributes.length() != sorted_attributes.length() ||
    parts.length() != sorted_parts.length() {
    raise InvalidStorageRecord("file transaction manifest shape changed")
  }
  for index in 0..<attributes.length() {
    if attributes[index].name != sorted_attributes[index].name ||
      attributes[index].value != sorted_attributes[index].value ||
      !valid_storage_key_component(attributes[index].name) ||
      attributes[index].value.is_empty() ||
      (index > 0 && attributes[index - 1].name == attributes[index].name) {
      raise InvalidStorageRecord(
        "file transaction attributes are non-canonical",
      )
    }
  }
  for index in 0..<parts.length() {
    if parts[index].name != sorted_parts[index].name ||
      parts[index].checksum != sorted_parts[index].checksum ||
      !valid_storage_key_component(parts[index].name) ||
      !valid_storage_digest(parts[index].checksum) ||
      (index > 0 && parts[index - 1].name == parts[index].name) {
      raise InvalidStorageRecord("file transaction parts are non-canonical")
    }
  }
  let manifest = { operation, attributes, parts }
  validate_file_storage_manifest_shape(manifest)
  manifest
}

///|
fn FileStorageManifest::transaction_id(self : FileStorageManifest) -> String {
  storage_checksum_hex(encode_file_storage_manifest(self))
}

///|
fn file_storage_staging_key(
  transaction_id : String,
  part_name : String,
) -> String {
  "staging/" + transaction_id + "/" + part_name + ".frame"
}

///|
fn file_storage_commit_key(transaction_id : String) -> String {
  "commits/" + transaction_id + ".commit"
}

///|
fn file_storage_quarantine_key(transaction_id : String) -> String {
  "quarantine/" + transaction_id + ".record"
}

///|
priv struct CommittedFileTransaction {
  transaction_id : String
  manifest : FileStorageManifest
  quarantined : Bool
}

///|
fn[F : StorageFileSystem] write_file_transaction(
  filesystem : F,
  manifest : FileStorageManifest,
) -> Unit raise ProjectStorageError {
  let transaction_id = manifest.transaction_id()
  let commit_key = file_storage_commit_key(transaction_id)
  match filesystem.read_file(commit_key) {
    Some(existing) => {
      let payload = decode_checksum_frame(existing)
      if payload != encode_file_storage_manifest(manifest) {
        raise InvalidStorageRecord("transaction digest collision")
      }
      return
    }
    None => ()
  }
  for part in manifest.parts {
    let key = file_storage_staging_key(transaction_id, part.name)
    filesystem.write_file(key, part.frame)
    filesystem.flush_file(key)
  }
  let marker = encode_checksum_frame(encode_file_storage_manifest(manifest))
  filesystem.write_file(commit_key, marker)
  filesystem.flush_file(commit_key)
}

///|
fn[F : StorageFileSystem] list_file_transactions(
  filesystem : F,
) -> Array[CommittedFileTransaction] raise ProjectStorageError {
  list_file_transactions_with_mode(filesystem, tolerate_invalid_marker=false)
}

///|
fn[F : StorageFileSystem] list_file_transactions_with_mode(
  filesystem : F,
  tolerate_invalid_marker~ : Bool,
) -> Array[CommittedFileTransaction] raise ProjectStorageError {
  let transactions : Array[CommittedFileTransaction] = []
  for key in list_bounded_storage_files(filesystem, "commits/") {
    if !key.has_prefix("commits/") || !key.has_suffix(".commit") {
      continue
    }
    let transaction_id = key[8:key.length() - 7].to_owned()
    if !valid_storage_digest(transaction_id) {
      quarantine_file_transaction(
        filesystem, transaction_id, "invalid commit key",
      )
      if tolerate_invalid_marker {
        continue
      }
      raise InvalidStorageRecord("commit key identity is invalid")
    }
    guard filesystem.read_file(key) is Some(marker) else { continue }
    let manifest = try {
      let payload = decode_checksum_frame(marker)
      if storage_checksum_hex(payload) != transaction_id {
        raise InvalidStorageRecord("commit marker transaction digest mismatch")
      }
      decode_file_storage_manifest(payload)
    } catch {
      error => {
        quarantine_file_transaction(
          filesystem,
          transaction_id,
          "invalid commit marker: \{Repr(error)}",
        )
        if tolerate_invalid_marker {
          continue
        }
        raise InvalidStorageRecord("commit marker is corrupt")
      }
    }
    transactions.push({
      transaction_id,
      manifest,
      quarantined: filesystem.read_file(
        file_storage_quarantine_key(transaction_id),
      )
      is Some(_),
    })
  }
  transactions.sort_by((left, right) => {
    left.transaction_id.compare(right.transaction_id)
  })
  transactions
}

///|
fn[F : StorageFileSystem] read_file_transaction_part(
  filesystem : F,
  transaction : CommittedFileTransaction,
  part_name : String,
) -> Bytes raise ProjectStorageError {
  if transaction.quarantined {
    raise CorruptArtifactNode(transaction.transaction_id)
  }
  let mut selected : FileStoragePart? = None
  for candidate in transaction.manifest.parts {
    if candidate.name == part_name {
      selected = Some(candidate)
    }
  }
  guard selected is Some(part) else {
    raise InvalidStorageRecord("transaction part is not declared")
  }
  let key = file_storage_staging_key(transaction.transaction_id, part_name)
  guard filesystem.read_file(key) is Some(frame) else {
    quarantine_file_transaction(
      filesystem,
      transaction.transaction_id,
      "missing staged part",
    )
    raise InvalidStorageRecord("committed transaction part is missing")
  }
  if storage_checksum_hex(frame) != part.checksum {
    quarantine_file_transaction(
      filesystem,
      transaction.transaction_id,
      "staged part checksum mismatch",
    )
    raise InvalidStorageRecord("committed transaction part checksum mismatch")
  }
  decode_checksum_frame(frame) catch {
    error => {
      quarantine_file_transaction(
        filesystem,
        transaction.transaction_id,
        "invalid staged part: \{Repr(error)}",
      )
      raise InvalidStorageRecord("committed transaction part is corrupt")
    }
  }
}

///|
fn[F : StorageFileSystem] quarantine_file_transaction(
  filesystem : F,
  transaction_id : String,
  reason : String,
) -> Unit {
  if !valid_storage_digest(transaction_id) {
    return
  }
  let key = file_storage_quarantine_key(transaction_id)
  try {
    let frame = encode_checksum_frame(@utf8.encode(reason))
    filesystem.write_file(key, frame)
    filesystem.flush_file(key)
  } catch {
    _ => ()
  }
}

///|
fn encode_journal_entry(entry : RunJournalEntry) -> Bytes {
  let output : Array[Byte] = []
  append_storage_u32(output, 1)
  try! append_storage_sized_text(output, entry.session_id())
  try! append_storage_sized_text(output, entry.runnable_pin_digest())
  append_storage_u64(output, entry.sequence())
  output.push(if entry.is_terminal() { b'1' } else { b'0' })
  try! append_storage_sized_bytes(output, entry.canonical_record())
  Bytes::from_array(output)
}

///|
fn decode_journal_entry(
  payload : Bytes,
) -> RunJournalEntry raise ProjectStorageError {
  let cursor = StorageBinaryCursor::new(payload)
  if cursor.read_u32() != 1 {
    raise InvalidStorageRecord("unsupported journal entry version")
  }
  let session_id = cursor.read_text()
  let runnable_pin_digest = cursor.read_text()
  let sequence = cursor.read_u64()
  let terminal = match cursor.read_byte() {
    b'0' => false
    b'1' => true
    _ => raise InvalidStorageRecord("journal terminal flag is invalid")
  }
  let canonical_record = cursor.read_bytes()
  cursor.finish()
  run_journal_entry_from_fields(
    session_id, runnable_pin_digest, sequence, terminal, canonical_record,
  )
}

///|
fn artifact_node_kind_tag(kind : ArtifactNodeKind) -> Byte {
  match kind {
    RunArtifactNode => b'R'
    EvidenceBlobNode => b'B'
    AssuranceAssessmentNode => b'A'
    VerificationClaimNode => b'C'
    ClaimDispositionNode => b'D'
    AssuranceGrantNode => b'G'
  }
}

///|
fn artifact_node_kind_from_tag(
  tag : Byte,
) -> ArtifactNodeKind raise ProjectStorageError {
  match tag {
    b'R' => RunArtifactNode
    b'B' => EvidenceBlobNode
    b'A' => AssuranceAssessmentNode
    b'C' => VerificationClaimNode
    b'D' => ClaimDispositionNode
    b'G' => AssuranceGrantNode
    _ => raise InvalidStorageRecord("unknown artifact node tag")
  }
}

///|
fn encode_artifact_node(node : ArtifactGraphNode) -> Bytes {
  let output : Array[Byte] = []
  append_storage_u32(output, 1)
  output.push(artifact_node_kind_tag(node.kind()))
  try! append_storage_sized_text(output, node.artifact_digest())
  match node.runnable_pin_digest() {
    Some(digest) => {
      output.push(b'1')
      try! append_storage_sized_text(output, digest)
    }
    None => output.push(b'0')
  }
  let references = node.references()
  append_storage_u32(output, references.length())
  for reference in references {
    try! append_storage_sized_text(output, reference)
  }
  try! append_storage_sized_bytes(output, node.canonical_payload())
  Bytes::from_array(output)
}

///|
fn decode_artifact_node(
  payload : Bytes,
) -> ArtifactGraphNode raise ProjectStorageError {
  let cursor = StorageBinaryCursor::new(payload)
  if cursor.read_u32() != 1 {
    raise InvalidStorageRecord("unsupported artifact node version")
  }
  let kind = artifact_node_kind_from_tag(cursor.read_byte())
  let digest = cursor.read_text()
  let runnable_pin = match cursor.read_byte() {
    b'0' => None
    b'1' => Some(cursor.read_text())
    _ => raise InvalidStorageRecord("artifact runnable pin flag is invalid")
  }
  let reference_count = cursor.read_u32()
  if reference_count > 4_096 {
    raise InvalidStorageRecord("artifact reference count exceeds bound")
  }
  let references : Array[String] = []
  for _ in 0..<reference_count {
    references.push(cursor.read_text())
  }
  let canonical_payload = cursor.read_bytes()
  cursor.finish()
  artifact_graph_node(kind, digest, runnable_pin, references, canonical_payload)
}
