///|
priv enum VerificationEvidenceContentDomain {
  VerificationEvidenceContent
}

///|
priv enum VerificationBundleContentDomain {
  VerificationBundleContent
}

///|
priv enum VerificationAuthorizationContentDomain {
  VerificationAuthorizationContent
}

///|
impl @isocontent.ContentDomain for VerificationEvidenceContentDomain with fn separator(
  _,
) {
  "isochronon.verification-run-evidence"
}

///|
impl @isocontent.ContentDomain for VerificationBundleContentDomain with fn separator(
  _,
) {
  "isochronon.verification-run-bundle"
}

///|
impl @isocontent.ContentDomain for VerificationAuthorizationContentDomain with fn separator(
  _,
) {
  "isochronon.verification-run-authorization"
}

///|
pub(all) suberror VerificationRunError {
  InvalidVerificationRequest(String)
  AuthorizationRejected(String)
  StageRejected(VerificationRunStage, String)
  PersistenceRejected(String)
  VerifierRejected(String)
  ClaimIssuerRejected(String)
} derive(Eq, Debug)

///|
pub(all) enum VerificationRunStage {
  AdmissionStage
  CaptureStartStage
  EnvironmentSampleStage
  CaptureReadyStage
  BackendOpenStage
  ProviderOperationStage
  BackendTerminalStage
  CaptureFinalizeStage
  BundleCommitStage
  VerifierStage
  AssessmentAppendStage
  ClaimAppendStage
} derive(Eq, Debug)

///|
pub fn VerificationRunStage::label(self : VerificationRunStage) -> String {
  match self {
    AdmissionStage => "admission"
    CaptureStartStage => "capture-start"
    EnvironmentSampleStage => "environment-sample"
    CaptureReadyStage => "capture-ready"
    BackendOpenStage => "backend-open"
    ProviderOperationStage => "provider-operation"
    BackendTerminalStage => "backend-terminal"
    CaptureFinalizeStage => "capture-finalize"
    BundleCommitStage => "bundle-commit"
    VerifierStage => "verifier"
    AssessmentAppendStage => "assessment-append"
    ClaimAppendStage => "claim-append"
  }
}

///|
pub fn verification_run_stage_order() -> Array[VerificationRunStage] {
  [
    AdmissionStage,
    CaptureStartStage,
    EnvironmentSampleStage,
    CaptureReadyStage,
    BackendOpenStage,
    ProviderOperationStage,
    BackendTerminalStage,
    CaptureFinalizeStage,
    BundleCommitStage,
    VerifierStage,
    AssessmentAppendStage,
    ClaimAppendStage,
  ]
}

///|
pub(all) enum VerificationStageDisposition {
  StageCompleted
  StageRejectedBeforePermit
  StageFailedAfterPermit
  StageSkipped
} derive(Eq, Debug)

///|
pub fn VerificationStageDisposition::label(
  self : VerificationStageDisposition,
) -> String {
  match self {
    StageCompleted => "completed"
    StageRejectedBeforePermit => "rejected-before-permit"
    StageFailedAfterPermit => "failed-after-permit"
    StageSkipped => "skipped"
  }
}

///|
pub struct VerificationStageRecord {
  priv stage : VerificationRunStage
  priv disposition : VerificationStageDisposition
  priv detail : String
}

///|
fn VerificationStageRecord::new(
  stage : VerificationRunStage,
  disposition : VerificationStageDisposition,
  detail : String,
) -> VerificationStageRecord {
  { stage, disposition, detail }
}

///|
pub fn VerificationStageRecord::stage(
  self : VerificationStageRecord,
) -> VerificationRunStage {
  self.stage
}

///|
pub fn VerificationStageRecord::disposition(
  self : VerificationStageRecord,
) -> VerificationStageDisposition {
  self.disposition
}

///|
pub fn VerificationStageRecord::detail(
  self : VerificationStageRecord,
) -> String {
  self.detail
}

///|
pub struct VerificationEvidenceArtifact {
  priv owner : String
  priv schema_id : String
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn VerificationEvidenceArtifact::new(
  owner~ : String,
  schema_id~ : String,
  canonical_bytes~ : Bytes,
) -> VerificationEvidenceArtifact raise VerificationRunError {
  if !verification_identity_valid(owner) ||
    !verification_identity_valid(schema_id) ||
    canonical_bytes.is_empty() ||
    canonical_bytes.length() > 16 * 1024 * 1024 {
    raise InvalidVerificationRequest("verification evidence is invalid")
  }
  let owned = verification_copy_bytes(canonical_bytes)
  let canonical = try! @isocontent.CanonicalBytes::new(
    VerificationEvidenceContent,
    schema_version=1,
    verification_canonical_bytes([owner, schema_id], payload=owned),
  )
  {
    owner,
    schema_id,
    canonical_bytes: owned,
    digest: canonical.digest().to_hex(),
  }
}

///|
/// Wraps an artifact whose content identity is owned by another bounded
/// domain such as Lockwire pcapng or a stack-owned provider result. The
/// independent verifier must recompute that owner digest from the bytes.
pub fn VerificationEvidenceArtifact::from_content_address(
  owner~ : String,
  schema_id~ : String,
  content_digest~ : String,
  canonical_bytes~ : Bytes,
) -> VerificationEvidenceArtifact raise VerificationRunError {
  if !verification_identity_valid(owner) ||
    !verification_identity_valid(schema_id) ||
    !verification_digest_valid(content_digest) ||
    canonical_bytes.is_empty() ||
    canonical_bytes.length() > 16 * 1024 * 1024 {
    raise InvalidVerificationRequest(
      "content-addressed verification evidence is invalid",
    )
  }
  {
    owner,
    schema_id,
    canonical_bytes: verification_copy_bytes(canonical_bytes),
    digest: content_digest,
  }
}

///|
pub fn VerificationEvidenceArtifact::owner(
  self : VerificationEvidenceArtifact,
) -> String {
  self.owner
}

///|
pub fn VerificationEvidenceArtifact::schema_id(
  self : VerificationEvidenceArtifact,
) -> String {
  self.schema_id
}

///|
pub fn VerificationEvidenceArtifact::canonical_bytes(
  self : VerificationEvidenceArtifact,
) -> Bytes {
  verification_copy_bytes(self.canonical_bytes)
}

///|
pub fn VerificationEvidenceArtifact::digest_hex(
  self : VerificationEvidenceArtifact,
) -> String {
  self.digest
}

///|
pub struct VerificationRunRequest {
  priv session_id : String
  priv runnable : @activation.RunnableRevision
  priv permit : @activation.RunPermit
  priv operation_id : String
  priv backend_id : @model.BackendId
  priv resolved_backend_binding_digest : String
  priv run_configuration_digest : String
  priv target_identity : String
  priv verifier_id : String
  priv expected_scopes : Array[@isoassurance.AssuranceScope]
  priv effects : Array[@activation.OperationEffect]
  priv now_ns : Int64
  priv deadline_ns : Int64
}

///|
pub fn VerificationRunRequest::new(
  session_id~ : String,
  runnable~ : @activation.RunnableRevision,
  permit~ : @activation.RunPermit,
  operation_id~ : String,
  backend_id~ : @model.BackendId,
  resolved_backend_binding_digest~ : String,
  run_configuration_digest~ : String,
  target_identity~ : String,
  verifier_id~ : String,
  expected_scopes~ : Array[@isoassurance.AssuranceScope],
  effects~ : Array[@activation.OperationEffect],
  now_ns~ : Int64,
  deadline_ns~ : Int64,
) -> VerificationRunRequest raise VerificationRunError {
  if !verification_identity_valid(session_id) ||
    !verification_identity_valid(operation_id) ||
    !verification_identity_valid(target_identity) ||
    !verification_identity_valid(verifier_id) ||
    !verification_digest_valid(resolved_backend_binding_digest) ||
    !verification_digest_valid(run_configuration_digest) ||
    now_ns < 0L ||
    deadline_ns <= now_ns ||
    expected_scopes.is_empty() ||
    expected_scopes.length() > 16 ||
    effects.is_empty() {
    raise InvalidVerificationRequest("verification request is invalid")
  }
  if session_id != permit.nonce() {
    raise InvalidVerificationRequest(
      "verification session must be the one-time permit nonce",
    )
  }
  let scope_copy = expected_scopes.copy()
  scope_copy.sort_by((left, right) => {
    verification_text_compare(
      verification_scope_key(left),
      verification_scope_key(right),
    )
  })
  for index in 1..<scope_copy.length() {
    if scope_copy[index - 1] == scope_copy[index] {
      raise InvalidVerificationRequest(
        "verification expected scopes contain duplicate",
      )
    }
  }
  for scope in scope_copy {
    if !verification_digest_valid(scope.subject()) {
      raise InvalidVerificationRequest(
        "verification expected scope subject must be a content digest",
      )
    }
  }
  let effect_copy = effects.copy()
  effect_copy.sort_by((left, right) => {
    verification_text_compare(left.label(), right.label())
  })
  for index in 1..<effect_copy.length() {
    if effect_copy[index - 1] == effect_copy[index] {
      raise InvalidVerificationRequest("verification effects contain duplicate")
    }
  }
  {
    session_id,
    runnable,
    permit,
    operation_id,
    backend_id,
    resolved_backend_binding_digest,
    run_configuration_digest,
    target_identity,
    verifier_id,
    expected_scopes: scope_copy,
    effects: effect_copy,
    now_ns,
    deadline_ns,
  }
}

///|
pub fn VerificationRunRequest::session_id(
  self : VerificationRunRequest,
) -> String {
  self.session_id
}

///|
pub fn VerificationRunRequest::permit_digest(
  self : VerificationRunRequest,
) -> String {
  self.permit.digest_hex()
}

///|
pub fn VerificationRunRequest::runnable(
  self : VerificationRunRequest,
) -> @activation.RunnableRevision {
  self.runnable
}

///|
pub fn VerificationRunRequest::operation_id(
  self : VerificationRunRequest,
) -> String {
  self.operation_id
}

///|
pub fn VerificationRunRequest::backend_id(
  self : VerificationRunRequest,
) -> @model.BackendId {
  self.backend_id
}

///|
pub fn VerificationRunRequest::resolved_backend_binding_digest(
  self : VerificationRunRequest,
) -> String {
  self.resolved_backend_binding_digest
}

///|
pub fn VerificationRunRequest::run_configuration_digest(
  self : VerificationRunRequest,
) -> String {
  self.run_configuration_digest
}

///|
pub fn VerificationRunRequest::target_identity(
  self : VerificationRunRequest,
) -> String {
  self.target_identity
}

///|
pub fn VerificationRunRequest::verifier_id(
  self : VerificationRunRequest,
) -> String {
  self.verifier_id
}

///|
pub fn VerificationRunRequest::expected_scopes(
  self : VerificationRunRequest,
) -> Array[@isoassurance.AssuranceScope] {
  self.expected_scopes.copy()
}

///|
pub fn VerificationRunRequest::effects(
  self : VerificationRunRequest,
) -> Array[@activation.OperationEffect] {
  self.effects.copy()
}

///|
pub fn VerificationRunRequest::now_ns(self : VerificationRunRequest) -> Int64 {
  self.now_ns
}

///|
pub fn VerificationRunRequest::deadline_ns(
  self : VerificationRunRequest,
) -> Int64 {
  self.deadline_ns
}

///|
fn VerificationRunRequest::validate_permit(
  self : VerificationRunRequest,
  admission_now_ns : Int64,
) -> Unit raise VerificationRunError {
  self.permit.validate_for_provider_operation(
    purpose=@isoassurance.VerificationRun,
    runnable=self.runnable,
    operation_id=self.operation_id,
    backend_id=self.backend_id,
    resolved_backend_binding_digest=self.resolved_backend_binding_digest,
    run_configuration_digest=self.run_configuration_digest,
    target_identity=self.target_identity,
    effects=self.effects,
    now_ns=admission_now_ns,
  ) catch {
    error => raise AuthorizationRejected("\{Repr(error)}")
  }
}

///|
fn VerificationRunRequest::consume_permit(
  self : VerificationRunRequest,
  admission_now_ns : Int64,
) -> @activation.ConsumedRunPermit raise VerificationRunError {
  self.permit.consume_for_provider_operation(
    purpose=@isoassurance.VerificationRun,
    runnable=self.runnable,
    operation_id=self.operation_id,
    backend_id=self.backend_id,
    resolved_backend_binding_digest=self.resolved_backend_binding_digest,
    run_configuration_digest=self.run_configuration_digest,
    target_identity=self.target_identity,
    effects=self.effects,
    now_ns=admission_now_ns,
  ) catch {
    error => raise AuthorizationRejected("\{Repr(error)}")
  }
}

///|
pub struct VerificationAuthorizationAudit {
  priv session_id : String
  priv permit_digest : String
  priv permit_nonce : String
  priv accepted : Bool
  priv detail : String
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
fn VerificationAuthorizationAudit::new(
  request : VerificationRunRequest,
  accepted : Bool,
  detail : String,
) -> VerificationAuthorizationAudit {
  let fields = [
    "isochronon.verification-run-authorization.v1",
    request.session_id,
    request.permit.digest_hex(),
    request.permit.nonce(),
    if accepted {
      "accepted"
    } else {
      "rejected"
    },
    detail,
  ]
  let canonical_bytes = verification_canonical_bytes(fields)
  let canonical = try! @isocontent.CanonicalBytes::new(
    VerificationAuthorizationContent,
    schema_version=1,
    canonical_bytes,
  )
  {
    session_id: request.session_id,
    permit_digest: request.permit.digest_hex(),
    permit_nonce: request.permit.nonce(),
    accepted,
    detail,
    canonical_bytes,
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn VerificationAuthorizationAudit::accepted(
  self : VerificationAuthorizationAudit,
) -> Bool {
  self.accepted
}

///|
pub fn VerificationAuthorizationAudit::session_id(
  self : VerificationAuthorizationAudit,
) -> String {
  self.session_id
}

///|
pub fn VerificationAuthorizationAudit::detail(
  self : VerificationAuthorizationAudit,
) -> String {
  self.detail
}

///|
pub fn VerificationAuthorizationAudit::permit_digest(
  self : VerificationAuthorizationAudit,
) -> String {
  self.permit_digest
}

///|
pub fn VerificationAuthorizationAudit::permit_nonce(
  self : VerificationAuthorizationAudit,
) -> String {
  self.permit_nonce
}

///|
pub fn VerificationAuthorizationAudit::canonical_bytes(
  self : VerificationAuthorizationAudit,
) -> Bytes {
  verification_copy_bytes(self.canonical_bytes)
}

///|
pub fn VerificationAuthorizationAudit::digest_hex(
  self : VerificationAuthorizationAudit,
) -> String {
  self.digest
}

///|
/// Restart-safe read-only reconstruction of an authorization audit. It does
/// not recreate or consume a RunPermit.
pub struct VerificationAuthorizationAuditView {
  priv session_id : String
  priv permit_digest : String
  priv permit_nonce : String
  priv accepted : Bool
  priv detail : String
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn VerificationAuthorizationAuditView::from_canonical_bytes(
  canonical_bytes : Bytes,
) -> VerificationAuthorizationAuditView raise VerificationRunError {
  let fields = verification_parse_canonical_fields(canonical_bytes)
  if fields.length() != 6 ||
    fields[0] != "isochronon.verification-run-authorization.v1" ||
    !verification_identity_valid(fields[1]) ||
    !verification_digest_valid(fields[2]) ||
    !verification_identity_valid(fields[3]) ||
    !(fields[4] == "accepted" || fields[4] == "rejected") ||
    fields[5].is_empty() ||
    fields[5].length() > 1024 {
    raise InvalidVerificationRequest("authorization audit is invalid")
  }
  let canonical = @isocontent.CanonicalBytes::new(
    VerificationAuthorizationContent,
    schema_version=1,
    canonical_bytes,
  ) catch {
    error =>
      raise InvalidVerificationRequest("authorization content: \{Repr(error)}")
  }
  {
    session_id: fields[1],
    permit_digest: fields[2],
    permit_nonce: fields[3],
    accepted: fields[4] == "accepted",
    detail: fields[5],
    canonical_bytes: verification_copy_bytes(canonical_bytes),
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn VerificationAuthorizationAuditView::session_id(
  self : VerificationAuthorizationAuditView,
) -> String {
  self.session_id
}

///|
pub fn VerificationAuthorizationAuditView::permit_digest(
  self : VerificationAuthorizationAuditView,
) -> String {
  self.permit_digest
}

///|
pub fn VerificationAuthorizationAuditView::permit_nonce(
  self : VerificationAuthorizationAuditView,
) -> String {
  self.permit_nonce
}

///|
pub fn VerificationAuthorizationAuditView::accepted(
  self : VerificationAuthorizationAuditView,
) -> Bool {
  self.accepted
}

///|
pub fn VerificationAuthorizationAuditView::detail(
  self : VerificationAuthorizationAuditView,
) -> String {
  self.detail
}

///|
pub fn VerificationAuthorizationAuditView::canonical_bytes(
  self : VerificationAuthorizationAuditView,
) -> Bytes {
  verification_copy_bytes(self.canonical_bytes)
}

///|
pub fn VerificationAuthorizationAuditView::digest_hex(
  self : VerificationAuthorizationAuditView,
) -> String {
  self.digest
}

///|
pub(all) enum VerificationRunTerminal {
  VerificationCompleted
  VerificationIncomplete
} derive(Eq, Debug)

///|
pub fn VerificationRunTerminal::label(self : VerificationRunTerminal) -> String {
  match self {
    VerificationCompleted => "completed"
    VerificationIncomplete => "incomplete"
  }
}

///|
pub struct VerificationRunBundle {
  priv session_id : String
  priv runnable_pin : @activation.RunnableRevisionPin
  priv runnable_digest : String
  priv operation_id : String
  priv target_identity : String
  priv verifier_id : String
  priv expected_scopes : Array[@isoassurance.AssuranceScope]
  priv permit_digest : String
  priv authorization : VerificationAuthorizationAudit
  priv terminal : VerificationRunTerminal
  priv failure_stage : VerificationRunStage?
  priv failure_detail : String
  priv evidence : Array[VerificationEvidenceArtifact]
  priv stage_records : Array[VerificationStageRecord]
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
fn VerificationRunBundle::new(
  request : VerificationRunRequest,
  permit_digest : String,
  authorization : VerificationAuthorizationAudit,
  terminal : VerificationRunTerminal,
  failure_stage : VerificationRunStage?,
  failure_detail : String,
  evidence : Array[VerificationEvidenceArtifact],
  stage_records : Array[VerificationStageRecord],
) -> VerificationRunBundle {
  let fields : Array[String] = [
    "isochronon.verification-run-bundle.v3",
    request.session_id,
    request.runnable.pin().digest_hex(),
    request.operation_id,
    request.target_identity,
    request.verifier_id,
    request.runnable.activated().plan().assurance_policy().policy_id(),
    request.runnable
    .activated()
    .plan()
    .assurance_policy()
    .revision()
    .to_string(),
    request.runnable.activated().plan().assurance_policy().digest_hex(),
    permit_digest,
    authorization.digest_hex(),
    terminal.label(),
    match failure_stage {
      Some(stage) => stage.label()
      None => "none"
    },
    failure_detail,
    request.expected_scopes().length().to_string(),
  ]
  for scope in request.expected_scopes() {
    fields.push(scope.subject())
    fields.push(scope.operation())
    fields.push(scope.environment())
  }
  for item in evidence {
    fields.push(item.owner())
    fields.push(item.schema_id())
    fields.push(item.digest_hex())
  }
  fields.insert(
    15 + request.expected_scopes().length() * 3,
    evidence.length().to_string(),
  )
  fields.push(stage_records.length().to_string())
  for record in stage_records {
    fields.push(record.stage().label())
    fields.push(record.disposition().label())
    fields.push(record.detail())
  }
  let canonical_bytes = verification_canonical_bytes(fields)
  let canonical = try! @isocontent.CanonicalBytes::new(
    VerificationBundleContent,
    schema_version=3,
    canonical_bytes,
  )
  {
    session_id: request.session_id,
    runnable_pin: request.runnable.pin(),
    runnable_digest: request.runnable.pin().digest_hex(),
    operation_id: request.operation_id,
    target_identity: request.target_identity,
    verifier_id: request.verifier_id,
    expected_scopes: request.expected_scopes(),
    permit_digest,
    authorization,
    terminal,
    failure_stage,
    failure_detail,
    evidence: evidence.copy(),
    stage_records: stage_records.copy(),
    canonical_bytes,
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn VerificationRunBundle::session_id(
  self : VerificationRunBundle,
) -> String {
  self.session_id
}

///|
pub fn VerificationRunBundle::runnable_digest(
  self : VerificationRunBundle,
) -> String {
  self.runnable_digest
}

///|
pub fn VerificationRunBundle::runnable_pin(
  self : VerificationRunBundle,
) -> @activation.RunnableRevisionPin {
  self.runnable_pin
}

///|
pub fn VerificationRunBundle::operation_id(
  self : VerificationRunBundle,
) -> String {
  self.operation_id
}

///|
pub fn VerificationRunBundle::target_identity(
  self : VerificationRunBundle,
) -> String {
  self.target_identity
}

///|
pub fn VerificationRunBundle::verifier_id(
  self : VerificationRunBundle,
) -> String {
  self.verifier_id
}

///|
pub fn VerificationRunBundle::expected_scopes(
  self : VerificationRunBundle,
) -> Array[@isoassurance.AssuranceScope] {
  self.expected_scopes.copy()
}

///|
pub fn VerificationRunBundle::permit_digest(
  self : VerificationRunBundle,
) -> String {
  self.permit_digest
}

///|
pub fn VerificationRunBundle::authorization_digest(
  self : VerificationRunBundle,
) -> String {
  self.authorization.digest_hex()
}

///|
pub fn VerificationRunBundle::authorization(
  self : VerificationRunBundle,
) -> VerificationAuthorizationAudit {
  self.authorization
}

///|
pub fn VerificationRunBundle::terminal(
  self : VerificationRunBundle,
) -> VerificationRunTerminal {
  self.terminal
}

///|
pub fn VerificationRunBundle::failure_stage(
  self : VerificationRunBundle,
) -> VerificationRunStage? {
  self.failure_stage
}

///|
pub fn VerificationRunBundle::failure_detail(
  self : VerificationRunBundle,
) -> String {
  self.failure_detail
}

///|
pub fn VerificationRunBundle::evidence(
  self : VerificationRunBundle,
) -> Array[VerificationEvidenceArtifact] {
  self.evidence.copy()
}

///|
pub fn VerificationRunBundle::stage_records(
  self : VerificationRunBundle,
) -> Array[VerificationStageRecord] {
  self.stage_records.copy()
}

///|
pub fn VerificationRunBundle::canonical_bytes(
  self : VerificationRunBundle,
) -> Bytes {
  verification_copy_bytes(self.canonical_bytes)
}

///|
pub fn VerificationRunBundle::digest_hex(
  self : VerificationRunBundle,
) -> String {
  self.digest
}

///|
/// Immutable evidence metadata recovered from a persisted bundle. Payloads
/// remain separate content-addressed artifact nodes.
pub struct VerificationEvidenceReference {
  priv owner : String
  priv schema_id : String
  priv digest : String
}

///|
pub fn VerificationEvidenceReference::owner(
  self : VerificationEvidenceReference,
) -> String {
  self.owner
}

///|
pub fn VerificationEvidenceReference::schema_id(
  self : VerificationEvidenceReference,
) -> String {
  self.schema_id
}

///|
pub fn VerificationEvidenceReference::digest_hex(
  self : VerificationEvidenceReference,
) -> String {
  self.digest
}

///|
/// Strict restart-safe projection of a frozen bundle. It intentionally does
/// not recreate authorization or runnable objects: an independent verifier
/// needs their immutable identities, scopes and evidence references only.
pub struct VerificationRunBundleView {
  priv session_id : String
  priv runnable_digest : String
  priv operation_id : String
  priv target_identity : String
  priv verifier_id : String
  priv policy : @isoassurance.AssurancePolicyRef
  priv permit_digest : String
  priv authorization_digest : String
  priv terminal : String
  priv failure_stage : String
  priv failure_detail : String
  priv scopes : Array[@isoassurance.AssuranceScope]
  priv evidence : Array[VerificationEvidenceReference]
  priv stage_records : Array[VerificationStageRecord]
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn VerificationRunBundleView::from_canonical_bytes(
  canonical_bytes : Bytes,
) -> VerificationRunBundleView raise VerificationRunError {
  let fields = verification_parse_canonical_fields(canonical_bytes)
  if fields.length() < 17 ||
    fields[0] != "isochronon.verification-run-bundle.v3" ||
    !verification_identity_valid(fields[1]) ||
    !verification_digest_valid(fields[2]) ||
    !verification_identity_valid(fields[3]) ||
    !verification_identity_valid(fields[4]) ||
    !verification_identity_valid(fields[5]) ||
    !verification_identity_valid(fields[6]) ||
    !verification_digest_valid(fields[8]) ||
    !verification_digest_valid(fields[9]) ||
    !verification_digest_valid(fields[10]) ||
    !verification_terminal_label_valid(fields[11]) ||
    !(fields[12] == "none" || verification_stage_label_valid(fields[12])) {
    raise InvalidVerificationRequest("verification bundle header is invalid")
  }
  let policy_revision = @string.parse_int(fields[7][:]) catch {
    _ => raise InvalidVerificationRequest("verification bundle policy revision")
  }
  if policy_revision.to_string() != fields[7] {
    raise InvalidVerificationRequest(
      "verification bundle policy revision is non-canonical",
    )
  }
  let policy = @isoassurance.AssurancePolicyRef::new(
    policy_id=fields[6],
    revision=policy_revision,
    digest_hex=fields[8],
  ) catch {
    error => raise InvalidVerificationRequest("bundle policy: \{Repr(error)}")
  }
  let scope_count = verification_parse_count(fields[14], 1, 16)
  let mut cursor = 15
  let scopes : Array[@isoassurance.AssuranceScope] = []
  for _ in 0..<scope_count {
    if cursor + 3 > fields.length() {
      raise InvalidVerificationRequest(
        "verification bundle scopes are truncated",
      )
    }
    scopes.push(
      @isoassurance.AssuranceScope::new(
        subject=fields[cursor],
        operation=fields[cursor + 1],
        environment=fields[cursor + 2],
      ) catch {
        error =>
          raise InvalidVerificationRequest("bundle scope: \{Repr(error)}")
      },
    )
    cursor += 3
  }
  if cursor >= fields.length() {
    raise InvalidVerificationRequest(
      "verification bundle evidence count is missing",
    )
  }
  let evidence_count = verification_parse_count(fields[cursor], 1, 64)
  cursor += 1
  let evidence : Array[VerificationEvidenceReference] = []
  for _ in 0..<evidence_count {
    if cursor + 3 > fields.length() ||
      !verification_identity_valid(fields[cursor]) ||
      !verification_identity_valid(fields[cursor + 1]) ||
      !verification_digest_valid(fields[cursor + 2]) {
      raise InvalidVerificationRequest(
        "verification bundle evidence is invalid",
      )
    }
    evidence.push({
      owner: fields[cursor],
      schema_id: fields[cursor + 1],
      digest: fields[cursor + 2],
    })
    cursor += 3
  }
  if cursor >= fields.length() {
    raise InvalidVerificationRequest(
      "verification bundle stage count is missing",
    )
  }
  let record_count = verification_parse_count(fields[cursor], 1, 32)
  cursor += 1
  let stage_records : Array[VerificationStageRecord] = []
  for _ in 0..<record_count {
    if cursor + 3 > fields.length() ||
      !verification_stage_label_valid(fields[cursor]) ||
      !verification_disposition_label_valid(fields[cursor + 1]) {
      raise InvalidVerificationRequest(
        "verification bundle stage record is invalid",
      )
    }
    stage_records.push(
      VerificationStageRecord::new(
        verification_stage_from_label(fields[cursor]),
        verification_disposition_from_label(fields[cursor + 1]),
        fields[cursor + 2],
      ),
    )
    cursor += 3
  }
  if cursor != fields.length() {
    raise InvalidVerificationRequest("verification bundle has trailing fields")
  }
  let canonical = @isocontent.CanonicalBytes::new(
    VerificationBundleContent,
    schema_version=3,
    canonical_bytes,
  ) catch {
    error => raise InvalidVerificationRequest("bundle content: \{Repr(error)}")
  }
  {
    session_id: fields[1],
    runnable_digest: fields[2],
    operation_id: fields[3],
    target_identity: fields[4],
    verifier_id: fields[5],
    policy,
    permit_digest: fields[9],
    authorization_digest: fields[10],
    terminal: fields[11],
    failure_stage: fields[12],
    failure_detail: fields[13],
    scopes,
    evidence,
    stage_records,
    canonical_bytes: verification_copy_bytes(canonical_bytes),
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn VerificationRunBundleView::session_id(
  self : VerificationRunBundleView,
) -> String {
  self.session_id
}

///|
pub fn VerificationRunBundleView::runnable_digest(
  self : VerificationRunBundleView,
) -> String {
  self.runnable_digest
}

///|
pub fn VerificationRunBundleView::operation_id(
  self : VerificationRunBundleView,
) -> String {
  self.operation_id
}

///|
pub fn VerificationRunBundleView::target_identity(
  self : VerificationRunBundleView,
) -> String {
  self.target_identity
}

///|
pub fn VerificationRunBundleView::verifier_id(
  self : VerificationRunBundleView,
) -> String {
  self.verifier_id
}

///|
pub fn VerificationRunBundleView::assurance_policy(
  self : VerificationRunBundleView,
) -> @isoassurance.AssurancePolicyRef {
  self.policy
}

///|
pub fn VerificationRunBundleView::permit_digest(
  self : VerificationRunBundleView,
) -> String {
  self.permit_digest
}

///|
pub fn VerificationRunBundleView::authorization_digest(
  self : VerificationRunBundleView,
) -> String {
  self.authorization_digest
}

///|
pub fn VerificationRunBundleView::terminal_label(
  self : VerificationRunBundleView,
) -> String {
  self.terminal
}

///|
pub fn VerificationRunBundleView::failure_stage_label(
  self : VerificationRunBundleView,
) -> String {
  self.failure_stage
}

///|
pub fn VerificationRunBundleView::failure_detail(
  self : VerificationRunBundleView,
) -> String {
  self.failure_detail
}

///|
pub fn VerificationRunBundleView::scopes(
  self : VerificationRunBundleView,
) -> Array[@isoassurance.AssuranceScope] {
  self.scopes.copy()
}

///|
pub fn VerificationRunBundleView::evidence(
  self : VerificationRunBundleView,
) -> Array[VerificationEvidenceReference] {
  self.evidence.copy()
}

///|
pub fn VerificationRunBundleView::stage_records(
  self : VerificationRunBundleView,
) -> Array[VerificationStageRecord] {
  self.stage_records.copy()
}

///|
pub fn VerificationRunBundleView::canonical_bytes(
  self : VerificationRunBundleView,
) -> Bytes {
  verification_copy_bytes(self.canonical_bytes)
}

///|
pub fn VerificationRunBundleView::digest_hex(
  self : VerificationRunBundleView,
) -> String {
  self.digest
}

///|
pub struct VerificationRunResult {
  priv authorization : VerificationAuthorizationAudit
  priv bundle : VerificationRunBundle?
  priv assessments : Array[@isoassurance.AssuranceAssessment]
  priv claims : Array[@isoassurance.VerificationClaim]
}

///|
fn VerificationRunResult::make(
  authorization : VerificationAuthorizationAudit,
  bundle : VerificationRunBundle?,
  assessments : Array[@isoassurance.AssuranceAssessment],
  claims : Array[@isoassurance.VerificationClaim],
) -> VerificationRunResult {
  {
    authorization,
    bundle,
    assessments: assessments.copy(),
    claims: claims.copy(),
  }
}

///|
pub fn VerificationRunResult::authorization(
  self : VerificationRunResult,
) -> VerificationAuthorizationAudit {
  self.authorization
}

///|
pub fn VerificationRunResult::bundle(
  self : VerificationRunResult,
) -> VerificationRunBundle? {
  self.bundle
}

///|
pub fn VerificationRunResult::assessments(
  self : VerificationRunResult,
) -> Array[@isoassurance.AssuranceAssessment] {
  self.assessments.copy()
}

///|
pub fn VerificationRunResult::claims(
  self : VerificationRunResult,
) -> Array[@isoassurance.VerificationClaim] {
  self.claims.copy()
}

///|
fn verification_identity_valid(value : String) -> Bool {
  let bytes = @utf8.encode(value)
  if bytes.is_empty() || bytes.length() > 256 {
    return false
  }
  for byte in bytes {
    if byte < 0x21 || byte > 0x7e {
      return false
    }
  }
  true
}

///|
fn verification_scope_key(scope : @isoassurance.AssuranceScope) -> String {
  scope.subject() + "|" + scope.operation() + "|" + scope.environment()
}

///|
fn verification_text_compare(left : String, right : String) -> Int {
  let left_bytes = @utf8.encode(left)
  let right_bytes = @utf8.encode(right)
  let limit = if left_bytes.length() < right_bytes.length() {
    left_bytes.length()
  } else {
    right_bytes.length()
  }
  for index in 0..<limit {
    let left_value = left_bytes[index].to_int()
    let right_value = right_bytes[index].to_int()
    if left_value < right_value {
      return -1
    }
    if left_value > right_value {
      return 1
    }
  }
  if left_bytes.length() < right_bytes.length() {
    -1
  } else if left_bytes.length() > right_bytes.length() {
    1
  } else {
    0
  }
}

///|
fn verification_digest_valid(value : String) -> Bool {
  let bytes = @utf8.encode(value)
  if bytes.length() != 64 {
    return false
  }
  for byte in bytes {
    if !((byte >= b'0' && byte <= b'9') || (byte >= b'a' && byte <= b'f')) {
      return false
    }
  }
  true
}

///|
fn verification_copy_bytes(value : Bytes) -> Bytes {
  Bytes::makei(value.length(), index => value[index])
}

///|
fn verification_write_field(output : Array[Byte], value : Bytes) -> Unit {
  for byte in @utf8.encode(value.length().to_string()) {
    output.push(byte)
  }
  output.push(b':')
  for byte in value {
    output.push(byte)
  }
}

///|
fn verification_canonical_bytes(
  fields : Array[String],
  payload? : Bytes = b"",
) -> Bytes {
  let output : Array[Byte] = []
  for field in fields {
    verification_write_field(output, @utf8.encode(field))
  }
  if !payload.is_empty() {
    verification_write_field(output, payload)
  }
  Bytes::from_array(output)
}

///|
fn verification_parse_canonical_fields(
  bytes : Bytes,
) -> Array[String] raise VerificationRunError {
  if bytes.is_empty() || bytes.length() > 4 * 1024 * 1024 {
    raise InvalidVerificationRequest("verification bundle size is invalid")
  }
  let fields : Array[String] = []
  let mut cursor = 0
  while cursor < bytes.length() {
    let start = cursor
    let mut length = 0
    while cursor < bytes.length() && bytes[cursor] != b':' {
      let digit = bytes[cursor].to_int() - b'0'.to_int()
      if digit < 0 || digit > 9 || cursor - start >= 8 {
        raise InvalidVerificationRequest("verification field length is invalid")
      }
      length = length * 10 + digit
      cursor += 1
    }
    if cursor == start ||
      cursor >= bytes.length() ||
      (cursor - start > 1 && bytes[start] == b'0') {
      raise InvalidVerificationRequest(
        "verification field length is non-canonical",
      )
    }
    cursor += 1
    if length > bytes.length() - cursor {
      raise InvalidVerificationRequest("verification field is truncated")
    }
    let field = @utf8.decode(
      Bytes::makei(length, index => bytes[cursor + index]),
    ) catch {
      _ => raise InvalidVerificationRequest("verification field is not UTF-8")
    }
    fields.push(field)
    cursor += length
  }
  fields
}

///|
fn verification_parse_count(
  value : String,
  minimum : Int,
  maximum : Int,
) -> Int raise VerificationRunError {
  let bytes = @utf8.encode(value)
  if bytes.is_empty() ||
    bytes.length() > 3 ||
    (bytes.length() > 1 && bytes[0] == b'0') {
    raise InvalidVerificationRequest("verification section count is invalid")
  }
  let mut count = 0
  for byte in bytes {
    let digit = byte.to_int() - b'0'.to_int()
    if digit < 0 || digit > 9 {
      raise InvalidVerificationRequest(
        "verification section count is not decimal",
      )
    }
    count = count * 10 + digit
  }
  if count < minimum || count > maximum {
    raise InvalidVerificationRequest(
      "verification section count exceeds bounds",
    )
  }
  count
}

///|
fn verification_terminal_label_valid(value : String) -> Bool {
  value == "completed" || value == "incomplete"
}

///|
fn verification_stage_label_valid(value : String) -> Bool {
  for stage in verification_run_stage_order() {
    if stage.label() == value {
      return true
    }
  }
  false
}

///|
fn verification_disposition_label_valid(value : String) -> Bool {
  value == "completed" ||
  value == "rejected-before-permit" ||
  value == "failed-after-permit" ||
  value == "skipped"
}

///|
fn verification_stage_from_label(
  value : String,
) -> VerificationRunStage raise VerificationRunError {
  for stage in verification_run_stage_order() {
    if stage.label() == value {
      return stage
    }
  }
  raise InvalidVerificationRequest("verification stage label")
}

///|
fn verification_disposition_from_label(
  value : String,
) -> VerificationStageDisposition raise VerificationRunError {
  match value {
    "completed" => StageCompleted
    "rejected-before-permit" => StageRejectedBeforePermit
    "failed-after-permit" => StageFailedAfterPermit
    "skipped" => StageSkipped
    _ => raise InvalidVerificationRequest("verification disposition label")
  }
}
