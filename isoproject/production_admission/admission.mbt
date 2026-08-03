///|
pub(all) suberror ProductionAdmissionError {
  InvalidProductionAdmission(String)
  ArtifactGraphRejected(String)
  ClaimGraphRejected(String)
  DispositionGraphRejected(String)
  AssuranceGrantRejected(String)
  ProductionPermitRejected(String)
  RuntimeSwitchRejected
} derive(Eq, Debug)

///|
priv enum ProductionAdmissionReceiptContentDomain {
  ProductionAdmissionReceiptContent
}

///|
impl @isocontent.ContentDomain for ProductionAdmissionReceiptContentDomain with fn separator(
  _,
) {
  "isochronon.production-admission-receipt"
}

///|
pub struct ProductionRunSelectionSlot {
  priv mut resolved_backend_binding_digest : String
  priv mut run_configuration_digest : String
  priv mut target_identity : String
  priv mut admitted : Bool
}

///|
pub fn ProductionRunSelectionSlot::new(
  resolved_backend_binding_digest~ : String,
  run_configuration_digest~ : String,
  target_identity~ : String,
) -> ProductionRunSelectionSlot raise ProductionAdmissionError {
  validate_production_digest(
    "resolved backend binding", resolved_backend_binding_digest,
  )
  validate_production_digest("run configuration", run_configuration_digest)
  validate_production_identity("target identity", target_identity)
  {
    resolved_backend_binding_digest,
    run_configuration_digest,
    target_identity,
    admitted: false,
  }
}

///|
pub fn ProductionRunSelectionSlot::switch_before_run(
  self : ProductionRunSelectionSlot,
  resolved_backend_binding_digest~ : String,
  run_configuration_digest~ : String,
  target_identity~ : String,
) -> Unit raise ProductionAdmissionError {
  if self.admitted {
    raise RuntimeSwitchRejected
  }
  validate_production_digest(
    "resolved backend binding", resolved_backend_binding_digest,
  )
  validate_production_digest("run configuration", run_configuration_digest)
  validate_production_identity("target identity", target_identity)
  self.resolved_backend_binding_digest = resolved_backend_binding_digest
  self.run_configuration_digest = run_configuration_digest
  self.target_identity = target_identity
}

///|
pub fn ProductionRunSelectionSlot::resolved_backend_binding_digest(
  self : ProductionRunSelectionSlot,
) -> String {
  self.resolved_backend_binding_digest
}

///|
pub fn ProductionRunSelectionSlot::run_configuration_digest(
  self : ProductionRunSelectionSlot,
) -> String {
  self.run_configuration_digest
}

///|
pub fn ProductionRunSelectionSlot::target_identity(
  self : ProductionRunSelectionSlot,
) -> String {
  self.target_identity
}

///|
pub fn ProductionRunSelectionSlot::is_admitted(
  self : ProductionRunSelectionSlot,
) -> Bool {
  self.admitted
}

///|
pub struct ProductionAdmissionRequest {
  priv runnable : @activation.RunnableRevision
  priv operation : String
  priv environment : String
  priv provider_operation_id : String
  priv backend_id : @model.BackendId
  priv effects : Array[@activation.OperationEffect]
  priv claim_digests : Array[String]
  priv disposition_digests : Array[String]
  priv now_ns : Int64
}

///|
pub fn ProductionAdmissionRequest::new(
  runnable~ : @activation.RunnableRevision,
  operation~ : String,
  environment~ : String,
  provider_operation_id~ : String,
  backend_id~ : @model.BackendId,
  effects~ : Array[@activation.OperationEffect],
  claim_digests~ : Array[String],
  disposition_digests? : Array[String] = [],
  now_ns~ : Int64,
) -> ProductionAdmissionRequest raise ProductionAdmissionError {
  validate_production_identity("admission operation", operation)
  validate_production_identity("admission environment", environment)
  validate_production_identity("provider operation", provider_operation_id)
  if now_ns < 0L || effects.is_empty() {
    raise InvalidProductionAdmission("time/effects")
  }
  let sorted_effects = effects.copy()
  sorted_effects.sort_by((left, right) => {
    compare_production_text(left.label(), right.label())
  })
  for index in 1..<sorted_effects.length() {
    if sorted_effects[index - 1] == sorted_effects[index] {
      raise InvalidProductionAdmission(
        "duplicate effect:" + sorted_effects[index].label(),
      )
    }
  }
  {
    runnable,
    operation,
    environment,
    provider_operation_id,
    backend_id,
    effects: sorted_effects,
    claim_digests: bounded_production_digests("claim", claim_digests, false),
    disposition_digests: bounded_production_digests(
      "disposition", disposition_digests, true,
    ),
    now_ns,
  }
}

///|
pub fn ProductionAdmissionRequest::runnable(
  self : ProductionAdmissionRequest,
) -> @activation.RunnableRevision {
  self.runnable
}

///|
pub fn ProductionAdmissionRequest::operation(
  self : ProductionAdmissionRequest,
) -> String {
  self.operation
}

///|
pub fn ProductionAdmissionRequest::environment(
  self : ProductionAdmissionRequest,
) -> String {
  self.environment
}

///|
pub fn ProductionAdmissionRequest::provider_operation_id(
  self : ProductionAdmissionRequest,
) -> String {
  self.provider_operation_id
}

///|
pub fn ProductionAdmissionRequest::backend_id(
  self : ProductionAdmissionRequest,
) -> @model.BackendId {
  self.backend_id
}

///|
pub fn ProductionAdmissionRequest::effects(
  self : ProductionAdmissionRequest,
) -> Array[@activation.OperationEffect] {
  self.effects.copy()
}

///|
pub fn ProductionAdmissionRequest::claim_digests(
  self : ProductionAdmissionRequest,
) -> Array[String] {
  self.claim_digests.copy()
}

///|
pub fn ProductionAdmissionRequest::disposition_digests(
  self : ProductionAdmissionRequest,
) -> Array[String] {
  self.disposition_digests.copy()
}

///|
pub fn ProductionAdmissionRequest::now_ns(
  self : ProductionAdmissionRequest,
) -> Int64 {
  self.now_ns
}

///|
pub struct ProductionAdmissionReceipt {
  priv grant_digest : String
  priv grant_expires_at_ns : Int64
  priv permit_digest : String
  priv permit_expires_at_ns : Int64
  priv runnable_digest : String
  priv operation : String
  priv environment : String
  priv provider_operation_id : String
  priv backend_id : @model.BackendId
  priv resolved_backend_binding_digest : String
  priv run_configuration_digest : String
  priv target_identity : String
  priv effects : Array[@activation.OperationEffect]
  priv permit_nonce : String
  priv admitted_at_ns : Int64
  priv canonical_bytes : Bytes
  priv digest : @isocontent.ContentDigest[
    ProductionAdmissionReceiptContentDomain,
  ]
}

///|
fn ProductionAdmissionReceipt::new(
  grant : @isoassurance.AssuranceGrant,
  permit : @activation.RunPermit,
  consumed : @activation.ConsumedRunPermit,
  request : ProductionAdmissionRequest,
  selection : ProductionRunSelectionSlot,
) -> ProductionAdmissionReceipt raise ProductionAdmissionError {
  let effects = consumed.effects()
  let fields = [
    "isochronon.production-admission-receipt.v1",
    grant.digest_hex(),
    grant.expires_at_ns().to_string(),
    consumed.permit_digest(),
    permit.expires_at_ns().to_string(),
    consumed.runnable_digest(),
    request.operation,
    request.environment,
    request.provider_operation_id,
    consumed.backend_id().value(),
    selection.resolved_backend_binding_digest,
    selection.run_configuration_digest,
    selection.target_identity,
  ]
  let builder = StringBuilder::new()
  for field in fields {
    write_production_field(builder, field)
  }
  for effect in effects {
    write_production_field(builder, effect.label())
  }
  write_production_field(builder, consumed.nonce())
  write_production_field(builder, request.now_ns.to_string())
  let canonical_bytes = @utf8.encode(builder.to_string())
  let content = @isocontent.CanonicalBytes::new(
    ProductionAdmissionReceiptContent,
    schema_version=1,
    canonical_bytes,
  ) catch {
    error => raise InvalidProductionAdmission("receipt: \{Repr(error)}")
  }
  {
    grant_digest: grant.digest_hex(),
    grant_expires_at_ns: grant.expires_at_ns(),
    permit_digest: consumed.permit_digest(),
    permit_expires_at_ns: permit.expires_at_ns(),
    runnable_digest: consumed.runnable_digest(),
    operation: request.operation,
    environment: request.environment,
    provider_operation_id: request.provider_operation_id,
    backend_id: consumed.backend_id(),
    resolved_backend_binding_digest: selection.resolved_backend_binding_digest,
    run_configuration_digest: selection.run_configuration_digest,
    target_identity: selection.target_identity,
    effects,
    permit_nonce: consumed.nonce(),
    admitted_at_ns: request.now_ns,
    canonical_bytes,
    digest: content.digest(),
  }
}

///|
pub fn ProductionAdmissionReceipt::grant_digest(
  self : ProductionAdmissionReceipt,
) -> String {
  self.grant_digest
}

///|
pub fn ProductionAdmissionReceipt::grant_expires_at_ns(
  self : ProductionAdmissionReceipt,
) -> Int64 {
  self.grant_expires_at_ns
}

///|
pub fn ProductionAdmissionReceipt::permit_digest(
  self : ProductionAdmissionReceipt,
) -> String {
  self.permit_digest
}

///|
pub fn ProductionAdmissionReceipt::permit_expires_at_ns(
  self : ProductionAdmissionReceipt,
) -> Int64 {
  self.permit_expires_at_ns
}

///|
pub fn ProductionAdmissionReceipt::runnable_digest(
  self : ProductionAdmissionReceipt,
) -> String {
  self.runnable_digest
}

///|
pub fn ProductionAdmissionReceipt::operation(
  self : ProductionAdmissionReceipt,
) -> String {
  self.operation
}

///|
pub fn ProductionAdmissionReceipt::environment(
  self : ProductionAdmissionReceipt,
) -> String {
  self.environment
}

///|
pub fn ProductionAdmissionReceipt::provider_operation_id(
  self : ProductionAdmissionReceipt,
) -> String {
  self.provider_operation_id
}

///|
pub fn ProductionAdmissionReceipt::backend_id(
  self : ProductionAdmissionReceipt,
) -> @model.BackendId {
  self.backend_id
}

///|
pub fn ProductionAdmissionReceipt::resolved_backend_binding_digest(
  self : ProductionAdmissionReceipt,
) -> String {
  self.resolved_backend_binding_digest
}

///|
pub fn ProductionAdmissionReceipt::run_configuration_digest(
  self : ProductionAdmissionReceipt,
) -> String {
  self.run_configuration_digest
}

///|
pub fn ProductionAdmissionReceipt::target_identity(
  self : ProductionAdmissionReceipt,
) -> String {
  self.target_identity
}

///|
pub fn ProductionAdmissionReceipt::effects(
  self : ProductionAdmissionReceipt,
) -> Array[@activation.OperationEffect] {
  self.effects.copy()
}

///|
pub fn ProductionAdmissionReceipt::permit_nonce(
  self : ProductionAdmissionReceipt,
) -> String {
  self.permit_nonce
}

///|
pub fn ProductionAdmissionReceipt::admitted_at_ns(
  self : ProductionAdmissionReceipt,
) -> Int64 {
  self.admitted_at_ns
}

///|
pub fn ProductionAdmissionReceipt::canonical_bytes(
  self : ProductionAdmissionReceipt,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn ProductionAdmissionReceipt::digest_hex(
  self : ProductionAdmissionReceipt,
) -> String {
  self.digest.to_hex()
}

///|
pub struct ProductionAdmissionResult {
  priv grant : @isoassurance.AssuranceGrant
  priv consumed_permit : @activation.ConsumedRunPermit
  priv receipt : ProductionAdmissionReceipt
}

///|
pub fn ProductionAdmissionResult::grant(
  self : ProductionAdmissionResult,
) -> @isoassurance.AssuranceGrant {
  self.grant
}

///|
pub fn ProductionAdmissionResult::consumed_permit(
  self : ProductionAdmissionResult,
) -> @activation.ConsumedRunPermit {
  self.consumed_permit
}

///|
pub fn ProductionAdmissionResult::receipt(
  self : ProductionAdmissionResult,
) -> ProductionAdmissionReceipt {
  self.receipt
}

///|
pub fn[S : @storage.ArtifactStore] admit_production_run(
  store : S,
  policy : @isoassurance.AssurancePolicy,
  trust : @isoassurance.VerifierTrustBundle,
  request : ProductionAdmissionRequest,
  selection : ProductionRunSelectionSlot,
  permit : @activation.RunPermit,
) -> ProductionAdmissionResult raise ProductionAdmissionError {
  if selection.admitted {
    raise RuntimeSwitchRejected
  }
  if request.runnable.activated().plan().assurance_policy() !=
    policy.reference() {
    raise AssuranceGrantRejected("runnable policy ref mismatch")
  }
  let trusted_claims : Array[@isoassurance.TrustedClaim] = []
  for digest in request.claim_digests {
    trusted_claims.push(
      load_trusted_claim(store, trust, digest, request.now_ns),
    )
  }
  let trusted_dispositions : Array[@isoassurance.TrustedDisposition] = []
  for digest in request.disposition_digests {
    trusted_dispositions.push(
      load_trusted_disposition(store, trust, digest, request.now_ns),
    )
  }
  let grant = @isoassurance.derive_assurance_grant(
    policy~,
    runnable_digest=request.runnable.pin().digest_hex(),
    operation=request.operation,
    environment=request.environment,
    claims=trusted_claims,
    dispositions=trusted_dispositions,
    now_ns=request.now_ns,
  ) catch {
    error => raise AssuranceGrantRejected("derive: \{Repr(error)}")
  }
  @storage.ArtifactStore::put(
    store,
    @storage.ArtifactGraphNode::assurance_grant(
      artifact_digest=grant.digest_hex(),
      references=grant.claim_digests(),
      canonical_payload=grant.canonical_bytes(),
    ) catch {
      error => raise ArtifactGraphRejected("grant node: \{Repr(error)}")
    },
  ) catch {
    error => raise ArtifactGraphRejected("store grant: \{Repr(error)}")
  }
  ignore(
    @isoassurance.admit_assurance(
      purpose=@isoassurance.ProductionRun,
      policy=policy.reference(),
      runnable_digest=request.runnable.pin().digest_hex(),
      operation=request.operation,
      environment=request.environment,
      grant~,
      now_ns=request.now_ns,
    ) catch {
      error => raise AssuranceGrantRejected("admit: \{Repr(error)}")
    },
  )
  permit.validate_for_provider_operation(
    purpose=@isoassurance.ProductionRun,
    runnable=request.runnable,
    operation_id=request.provider_operation_id,
    backend_id=request.backend_id,
    resolved_backend_binding_digest=selection.resolved_backend_binding_digest,
    run_configuration_digest=selection.run_configuration_digest,
    target_identity=selection.target_identity,
    effects=request.effects,
    now_ns=request.now_ns,
  ) catch {
    error => raise ProductionPermitRejected("validate: \{Repr(error)}")
  }
  for digest in request.claim_digests {
    @storage.ArtifactStore::pin_claim(store, digest) catch {
      error =>
        raise ArtifactGraphRejected(
          "pin admitted claim " + digest + ": \{Repr(error)}",
        )
    }
  }
  let consumed = permit.consume_for_provider_operation(
    purpose=@isoassurance.ProductionRun,
    runnable=request.runnable,
    operation_id=request.provider_operation_id,
    backend_id=request.backend_id,
    resolved_backend_binding_digest=selection.resolved_backend_binding_digest,
    run_configuration_digest=selection.run_configuration_digest,
    target_identity=selection.target_identity,
    effects=request.effects,
    now_ns=request.now_ns,
  ) catch {
    error => raise ProductionPermitRejected("consume: \{Repr(error)}")
  }
  let receipt = ProductionAdmissionReceipt::new(
    grant, permit, consumed, request, selection,
  )
  selection.admitted = true
  { grant, consumed_permit: consumed, receipt }
}

///|
fn[S : @storage.ArtifactStore] load_trusted_claim(
  store : S,
  trust : @isoassurance.VerifierTrustBundle,
  digest : String,
  now_ns : Int64,
) -> @isoassurance.TrustedClaim raise ProductionAdmissionError {
  ignore(
    @storage.ArtifactStore::resolve_claim_graph(store, digest) catch {
      error =>
        raise ClaimGraphRejected("resolve " + digest + ": \{Repr(error)}")
    },
  )
  let node = load_exact_node(store, digest, @storage.VerificationClaimNode)
  let claim = @isoassurance.VerificationClaim::from_canonical_bytes(
    node.canonical_payload(),
  ) catch {
    error =>
      raise ClaimGraphRejected("claim codec " + digest + ": \{Repr(error)}")
  }
  if claim.digest_hex() != digest {
    raise ClaimGraphRejected("claim digest mismatch:" + digest)
  }
  let body = claim.body()
  let assessment_node = load_exact_node(
    store,
    body.assessment_digest(),
    @storage.AssuranceAssessmentNode,
  )
  let assessment = @isoassurance.AssuranceAssessment::from_canonical_bytes(
    assessment_node.canonical_payload(),
  ) catch {
    error =>
      raise ClaimGraphRejected(
        "assessment codec " + body.assessment_digest() + ": \{Repr(error)}",
      )
  }
  if assessment.digest_hex() != body.assessment_digest() ||
    assessment.status() != @isoassurance.Passed ||
    assessment.scope() != body.scope() ||
    assessment.policy() != body.policy() ||
    assessment.verifier_id() != body.verifier_id() ||
    assessment.artifact_digests() != body.artifact_digests() ||
    assessment_node.references() != body.artifact_digests() {
    raise ClaimGraphRejected("assessment consistency:" + digest)
  }
  let expected_references = [body.assessment_digest()]
  for artifact in body.artifact_digests() {
    if !expected_references.contains(artifact) {
      expected_references.push(artifact)
    }
  }
  expected_references.sort()
  if node.references() != expected_references {
    raise ClaimGraphRejected("claim direct references:" + digest)
  }
  trust.verify_claim(claim, now_ns~) catch {
    error =>
      raise ClaimGraphRejected("claim trust " + digest + ": \{Repr(error)}")
  }
}

///|
fn[S : @storage.ArtifactStore] load_trusted_disposition(
  store : S,
  trust : @isoassurance.VerifierTrustBundle,
  digest : String,
  now_ns : Int64,
) -> @isoassurance.TrustedDisposition raise ProductionAdmissionError {
  let node = load_exact_node(store, digest, @storage.ClaimDispositionNode)
  let disposition = @isoassurance.SignedClaimDisposition::from_canonical_bytes(
    node.canonical_payload(),
  ) catch {
    error =>
      raise DispositionGraphRejected(
        "disposition codec " + digest + ": \{Repr(error)}",
      )
  }
  if disposition.digest_hex() != digest {
    raise DispositionGraphRejected("disposition digest mismatch:" + digest)
  }
  let body = disposition.body()
  let expected = [body.prior_claim_digest()]
  match body.replacement_claim_digest() {
    Some(replacement) => expected.push(replacement)
    None => ()
  }
  expected.sort()
  if node.references() != expected {
    raise DispositionGraphRejected("disposition references:" + digest)
  }
  trust.verify_disposition(disposition, now_ns~) catch {
    error =>
      raise DispositionGraphRejected(
        "disposition trust " + digest + ": \{Repr(error)}",
      )
  }
}

///|
fn[S : @storage.ArtifactStore] load_exact_node(
  store : S,
  digest : String,
  kind : @storage.ArtifactNodeKind,
) -> @storage.ArtifactGraphNode raise ProductionAdmissionError {
  let node = @storage.ArtifactStore::get(store, digest) catch {
    error => raise ArtifactGraphRejected("get " + digest + ": \{Repr(error)}")
  }
  guard node is Some(value) else {
    raise ArtifactGraphRejected("missing:" + digest)
  }
  if value.artifact_digest() != digest || value.kind() != kind {
    raise ArtifactGraphRejected("identity/kind:" + digest)
  }
  value
}

///|
fn bounded_production_digests(
  kind : String,
  values : Array[String],
  allow_empty : Bool,
) -> Array[String] raise ProductionAdmissionError {
  if (!allow_empty && values.is_empty()) || values.length() > 32 {
    raise InvalidProductionAdmission(kind + " digest count")
  }
  let sorted = values.copy()
  for value in sorted {
    validate_production_digest(kind, value)
  }
  sorted.sort()
  for index in 1..<sorted.length() {
    if sorted[index - 1] == sorted[index] {
      raise InvalidProductionAdmission(
        "duplicate " + kind + ":" + sorted[index],
      )
    }
  }
  sorted
}

///|
fn validate_production_digest(
  kind : String,
  value : String,
) -> Unit raise ProductionAdmissionError {
  let bytes = @utf8.encode(value)
  if bytes.length() != 64 {
    raise InvalidProductionAdmission(kind + " digest")
  }
  for byte in bytes {
    let code = byte.to_int()
    if !((code >= b'0'.to_int() && code <= b'9'.to_int()) ||
      (code >= b'a'.to_int() && code <= b'f'.to_int())) {
      raise InvalidProductionAdmission(kind + " digest")
    }
  }
}

///|
fn validate_production_identity(
  kind : String,
  value : String,
) -> Unit raise ProductionAdmissionError {
  let bytes = @utf8.encode(value)
  if bytes.is_empty() || bytes.length() > 256 {
    raise InvalidProductionAdmission(kind)
  }
  for byte in bytes {
    let code = byte.to_int()
    if !((code >= b'a'.to_int() && code <= b'z'.to_int()) ||
      (code >= b'0'.to_int() && code <= b'9'.to_int()) ||
      code == b'.'.to_int() ||
      code == b'-'.to_int() ||
      code == b'_'.to_int() ||
      code == b'/'.to_int() ||
      code == b':'.to_int()) {
      raise InvalidProductionAdmission(kind)
    }
  }
}

///|
fn write_production_field(builder : StringBuilder, value : String) -> Unit {
  builder.write_string(@utf8.encode(value).length().to_string())
  builder.write_char(':')
  builder.write_string(value)
  builder.write_char('\n')
}

///|
fn compare_production_text(left : String, right : String) -> Int {
  if left < right {
    -1
  } else if left > right {
    1
  } else {
    0
  }
}
