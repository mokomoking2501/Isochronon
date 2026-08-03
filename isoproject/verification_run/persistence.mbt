///|
/// Adapter over the existing in-memory RunJournalStore and ArtifactStore.
/// It introduces no additional persistence truth.
pub struct InMemoryVerificationPersistence {
  priv journal : @storage.InMemoryRunJournalStore
  priv artifacts : @storage.InMemoryArtifactStore
}

///|
pub fn InMemoryVerificationPersistence::new() -> InMemoryVerificationPersistence {
  {
    journal: @storage.InMemoryRunJournalStore::new(),
    artifacts: @storage.InMemoryArtifactStore::new(),
  }
}

///|
pub fn InMemoryVerificationPersistence::journal_entries(
  self : InMemoryVerificationPersistence,
  session_id : String,
) -> Array[@storage.RunJournalEntry] raise VerificationRunError {
  @storage.RunJournalStore::entries(self.journal, session_id) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
pub fn InMemoryVerificationPersistence::artifact(
  self : InMemoryVerificationPersistence,
  digest : String,
) -> @storage.ArtifactGraphNode? raise VerificationRunError {
  @storage.ArtifactStore::get(self.artifacts, digest) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
pub fn InMemoryVerificationPersistence::resolve_claim_graph(
  self : InMemoryVerificationPersistence,
  claim_digest : String,
) -> @storage.ArtifactGraphResolution raise VerificationRunError {
  @storage.ArtifactStore::resolve_claim_graph(self.artifacts, claim_digest) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
pub impl VerificationPersistencePort for InMemoryVerificationPersistence with fn ensure_session_available(
  self,
  request,
) {
  verification_ensure_session_available(self.journal, request.session_id())
}

///|
pub impl VerificationPersistencePort for InMemoryVerificationPersistence with fn record_authorization(
  self,
  authorization,
) {
  verification_store_authorization(self.artifacts, authorization)
}

///|
pub impl VerificationPersistencePort for InMemoryVerificationPersistence with fn record_admission(
  self,
  request,
  consumed,
  lease,
) {
  verification_record_admission(self.journal, request, consumed, lease)
}

///|
pub impl VerificationPersistencePort for InMemoryVerificationPersistence with fn commit_bundle(
  self,
  bundle,
) {
  verification_prepare_bundle_graph(self.artifacts, bundle)
  verification_ensure_admission(self.journal, bundle)
  let terminal = verification_terminal_entry(bundle)
  let artifact = verification_run_artifact_node(bundle)
  @storage.commit_terminal_artifact(
    self.journal,
    terminal,
    self.artifacts,
    artifact,
  ) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
pub impl VerificationPersistencePort for InMemoryVerificationPersistence with fn append_assessment(
  self,
  bundle,
  assessment,
) {
  verification_store_assessment(self.artifacts, bundle, assessment)
}

///|
pub impl VerificationPersistencePort for InMemoryVerificationPersistence with fn append_claim(
  self,
  bundle,
  claim,
) {
  verification_store_claim(self.artifacts, bundle, claim)
}

///|
/// File-backed adapter over the existing shared FileStorage unit of work. The
/// same value implements ProjectRevisionStore, RunJournalStore and
/// ArtifactStore; this wrapper only maps application lifecycle calls.
pub struct FileVerificationPersistence[F] {
  priv storage : @storage.FileStorage[F]
  priv active_sessions : Array[String]
}

///|
pub fn[F] FileVerificationPersistence::new(
  storage : @storage.FileStorage[F],
) -> FileVerificationPersistence[F] {
  { storage, active_sessions: [] }
}

///|
pub fn[F : @storage.StorageFileSystem] FileVerificationPersistence::journal_entries(
  self : FileVerificationPersistence[F],
  session_id : String,
) -> Array[@storage.RunJournalEntry] raise VerificationRunError {
  @storage.RunJournalStore::entries(self.storage, session_id) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
pub fn[F : @storage.StorageFileSystem] FileVerificationPersistence::artifact(
  self : FileVerificationPersistence[F],
  digest : String,
) -> @storage.ArtifactGraphNode? raise VerificationRunError {
  @storage.ArtifactStore::get(self.storage, digest) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
pub fn[F : @storage.StorageFileSystem] FileVerificationPersistence::resolve_claim_graph(
  self : FileVerificationPersistence[F],
  claim_digest : String,
) -> @storage.ArtifactGraphResolution raise VerificationRunError {
  @storage.ArtifactStore::resolve_claim_graph(self.storage, claim_digest) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
pub impl[F : @storage.StorageFileSystem] VerificationPersistencePort for FileVerificationPersistence[
  F,
] with fn ensure_session_available(self, request) {
  if self.active_sessions.contains(request.session_id()) {
    raise PersistenceRejected("verification session is already active")
  }
  verification_ensure_session_available(self.storage, request.session_id())
}

///|
pub impl[F : @storage.StorageFileSystem] VerificationPersistencePort for FileVerificationPersistence[
  F,
] with fn record_authorization(self, authorization) {
  verification_store_authorization(self.storage, authorization)
}

///|
pub impl[F : @storage.StorageFileSystem] VerificationPersistencePort for FileVerificationPersistence[
  F,
] with fn record_admission(self, request, consumed, lease) {
  self.ensure_active(request.session_id())
  verification_record_admission(self.storage, request, consumed, lease)
}

///|
pub impl[F : @storage.StorageFileSystem] VerificationPersistencePort for FileVerificationPersistence[
  F,
] with fn commit_bundle(self, bundle) {
  self.ensure_active(bundle.session_id())
  verification_prepare_bundle_graph(self.storage, bundle)
  verification_ensure_admission(self.storage, bundle)
  self.storage.commit_terminal_artifact(
    verification_terminal_entry(bundle),
    verification_run_artifact_node(bundle),
  ) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
  self.storage.finish_run(bundle.session_id()) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
  verification_remove_session(self.active_sessions, bundle.session_id())
}

///|
pub impl[F : @storage.StorageFileSystem] VerificationPersistencePort for FileVerificationPersistence[
  F,
] with fn append_assessment(self, bundle, assessment) {
  verification_store_assessment(self.storage, bundle, assessment)
}

///|
pub impl[F : @storage.StorageFileSystem] VerificationPersistencePort for FileVerificationPersistence[
  F,
] with fn append_claim(self, bundle, claim) {
  verification_store_claim(self.storage, bundle, claim)
}

///|
fn[F] FileVerificationPersistence::ensure_active(
  self : FileVerificationPersistence[F],
  session_id : String,
) -> Unit raise VerificationRunError {
  if self.active_sessions.contains(session_id) {
    return
  }
  self.storage.begin_run(session_id) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
  self.active_sessions.push(session_id)
}

///|
fn verification_remove_session(
  sessions : Array[String],
  value : String,
) -> Unit {
  let retained = sessions.filter(item => item != value)
  sessions.clear()
  sessions.push_iter(retained.iter())
}

///|
fn[S : @storage.RunJournalStore] verification_ensure_session_available(
  store : S,
  session_id : String,
) -> Unit raise VerificationRunError {
  let existing = @storage.RunJournalStore::entries(store, session_id) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
  if !existing.is_empty() {
    raise PersistenceRejected("verification session nonce was already used")
  }
}

///|
fn[S : @storage.ArtifactStore] verification_store_authorization(
  store : S,
  authorization : VerificationAuthorizationAudit,
) -> Unit raise VerificationRunError {
  @storage.ArtifactStore::put(
    store,
    @storage.ArtifactGraphNode::evidence_blob(
      artifact_digest=authorization.digest_hex(),
      canonical_payload=authorization.canonical_bytes(),
    ) catch {
      error => raise PersistenceRejected("\{Repr(error)}")
    },
  ) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
fn[S : @storage.RunJournalStore] verification_record_admission(
  store : S,
  request : VerificationRunRequest,
  consumed : @activation.ConsumedRunPermit,
  lease : VerificationRunLease,
) -> Unit raise VerificationRunError {
  let existing = @storage.RunJournalStore::entries(store, request.session_id()) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
  if !existing.is_empty() {
    raise PersistenceRejected("verification session was already admitted")
  }
  let record = verification_canonical_bytes([
    "isochronon.verification-run-admission.v1",
    request.session_id(),
    request.runnable().pin().digest_hex(),
    consumed.permit_digest(),
    consumed.nonce(),
    lease.identity(),
  ])
  @storage.RunJournalStore::append(
    store,
    @storage.RunJournalEntry::new(
      session_id=request.session_id(),
      runnable_pin=request.runnable().pin(),
      sequence=1L,
      terminal=false,
      canonical_record=record,
    ) catch {
      error => raise PersistenceRejected("\{Repr(error)}")
    },
  ) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
fn[S : @storage.RunJournalStore] verification_ensure_admission(
  store : S,
  bundle : VerificationRunBundle,
) -> Unit raise VerificationRunError {
  let existing = @storage.RunJournalStore::entries(store, bundle.session_id()) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
  if !existing.is_empty() {
    return
  }
  @storage.RunJournalStore::append(
    store,
    @storage.RunJournalEntry::new(
      session_id=bundle.session_id(),
      runnable_pin=bundle.runnable_pin(),
      sequence=1L,
      terminal=false,
      canonical_record=verification_canonical_bytes([
        "isochronon.verification-run-admission-recovery.v1",
        bundle.session_id(),
        bundle.runnable_digest(),
        bundle.permit_digest(),
        bundle.authorization_digest(),
      ]),
    ) catch {
      error => raise PersistenceRejected("\{Repr(error)}")
    },
  ) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
fn[S : @storage.ArtifactStore] verification_prepare_bundle_graph(
  store : S,
  bundle : VerificationRunBundle,
) -> Unit raise VerificationRunError {
  verification_store_authorization(store, bundle.authorization())
  for artifact in bundle.evidence() {
    @storage.ArtifactStore::put(
      store,
      @storage.ArtifactGraphNode::evidence_blob(
        artifact_digest=artifact.digest_hex(),
        canonical_payload=artifact.canonical_bytes(),
      ) catch {
        error => raise PersistenceRejected("\{Repr(error)}")
      },
    ) catch {
      error => raise PersistenceRejected("\{Repr(error)}")
    }
  }
}

///|
fn verification_bundle_references(
  bundle : VerificationRunBundle,
) -> Array[String] {
  let references = [bundle.authorization_digest()]
  for artifact in bundle.evidence() {
    if !references.contains(artifact.digest_hex()) {
      references.push(artifact.digest_hex())
    }
  }
  references.sort()
  references
}

///|
fn verification_terminal_entry(
  bundle : VerificationRunBundle,
) -> @storage.RunJournalEntry raise VerificationRunError {
  @storage.RunJournalEntry::new(
    session_id=bundle.session_id(),
    runnable_pin=bundle.runnable_pin(),
    sequence=2L,
    terminal=true,
    canonical_record=bundle.canonical_bytes(),
  ) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
fn verification_run_artifact_node(
  bundle : VerificationRunBundle,
) -> @storage.ArtifactGraphNode raise VerificationRunError {
  @storage.ArtifactGraphNode::run_artifact(
    artifact_digest=bundle.digest_hex(),
    runnable_pin=bundle.runnable_pin(),
    references=verification_bundle_references(bundle),
    canonical_payload=bundle.canonical_bytes(),
  ) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
fn[S : @storage.ArtifactStore] verification_store_assessment(
  store : S,
  bundle : VerificationRunBundle,
  assessment : @isoassurance.AssuranceAssessment,
) -> Unit raise VerificationRunError {
  let stored_bundle = @storage.ArtifactStore::get(store, bundle.digest_hex()) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
  guard stored_bundle is Some(_) else {
    raise PersistenceRejected("assessment requires a frozen run bundle")
  }
  @storage.ArtifactStore::put(
    store,
    @storage.ArtifactGraphNode::assurance_assessment(
      artifact_digest=assessment.digest_hex(),
      references=assessment.artifact_digests(),
      canonical_payload=assessment.canonical_bytes(),
    ) catch {
      error => raise PersistenceRejected("\{Repr(error)}")
    },
  ) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
}

///|
fn[S : @storage.ArtifactStore] verification_store_claim(
  store : S,
  bundle : VerificationRunBundle,
  claim : @isoassurance.VerificationClaim,
) -> Unit raise VerificationRunError {
  let body = claim.body()
  let stored_assessment = @storage.ArtifactStore::get(
    store,
    body.assessment_digest(),
  ) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
  guard stored_assessment is Some(_) else {
    raise PersistenceRejected("claim requires its stored assessment")
  }
  let references = [body.assessment_digest()]
  for digest in body.artifact_digests() {
    if !references.contains(digest) {
      references.push(digest)
    }
  }
  @storage.ArtifactStore::put(
    store,
    @storage.ArtifactGraphNode::verification_claim(
      artifact_digest=claim.digest_hex(),
      references~,
      canonical_payload=claim.canonical_bytes(),
    ) catch {
      error => raise PersistenceRejected("\{Repr(error)}")
    },
  ) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
  let stored_bundle = @storage.ArtifactStore::get(store, bundle.digest_hex()) catch {
    error => raise PersistenceRejected("\{Repr(error)}")
  }
  guard stored_bundle is Some(_) else {
    raise PersistenceRejected("claim lost its frozen run bundle")
  }
}
