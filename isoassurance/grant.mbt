///|
priv enum AssuranceGrantContentDomain {
  AssuranceGrantContent
}

///|
priv enum TrustedClaimState {
  ActiveTrustedClaim
  RevokedTrustedClaim
  SupersededTrustedClaim(String)
}

///|
impl @isocontent.ContentDomain for AssuranceGrantContentDomain with fn separator(
  _self,
) {
  "isochronon.assurance-grant"
}

///|
pub struct AssuranceGrant {
  priv policy : AssurancePolicyRef
  priv runnable_digest : String
  priv operation : String
  priv environment : String
  priv claim_digests : Array[String]
  priv issued_at_ns : Int64
  priv expires_at_ns : Int64
  priv canonical_bytes : Bytes
  priv digest : @isocontent.ContentDigest[AssuranceGrantContentDomain]
}

///|
pub fn derive_assurance_grant(
  policy~ : AssurancePolicy,
  runnable_digest~ : String,
  operation~ : String,
  environment~ : String,
  claims~ : Array[TrustedClaim],
  dispositions~ : Array[TrustedDisposition],
  now_ns~ : Int64,
) -> AssuranceGrant raise AssuranceError {
  validate_digest(runnable_digest)
  validate_assurance_identity("grant operation", operation)
  validate_assurance_identity("grant environment", environment)
  if now_ns < 0L {
    raise InvalidTime("grant issue time must not be negative")
  }
  if policy.admission_operation() != operation ||
    policy.admission_environment() != environment {
    raise GrantMismatch("requested admission does not match policy")
  }
  let selected : Array[TrustedClaim] = []
  for requirement in policy.requirements() {
    let matching = claims.filter(trusted => {
      let body = trusted.claim().body()
      let scope = body.scope()
      body.policy() == policy.reference() &&
      scope.subject() == runnable_digest &&
      scope.operation() == requirement.operation() &&
      scope.environment() == requirement.environment() &&
      body.verifier_id() == requirement.verifier_id() &&
      body.issued_at_ns() <= now_ns &&
      body.expires_at_ns() > now_ns &&
      claim_is_active(trusted, claims, dispositions)
    })
    if matching.is_empty() {
      raise MissingClaim(requirement.canonical_key())
    }
    if matching.length() != 1 {
      raise AmbiguousClaim(requirement.canonical_key())
    }
    selected.push(matching[0])
  }
  let claim_digests = selected.map(claim => claim.digest_hex())
  claim_digests.sort()
  for index in 1..<claim_digests.length() {
    if claim_digests[index - 1] == claim_digests[index] {
      raise DuplicateEntry("grant claim:" + claim_digests[index])
    }
  }
  for trusted in claims {
    let digest = trusted.digest_hex()
    if !claim_digests.contains(digest) {
      let consumed_by_supersession = match
        trusted_claim_state(trusted, claims, dispositions) {
        SupersededTrustedClaim(replacement) =>
          claim_digests.contains(replacement)
        _ => false
      }
      if !consumed_by_supersession {
        raise UnconsumedClaim(digest)
      }
    }
  }
  let supplied_claim_digests = claims.map(claim => claim.digest_hex())
  for trusted in dispositions {
    let disposition = trusted.disposition()
    if !supplied_claim_digests.contains(disposition.body().prior_claim_digest()) {
      raise UnconsumedDisposition(disposition.digest_hex())
    }
  }
  let mut expires_at_ns = now_ns + policy.grant_ttl_ns()
  if expires_at_ns <= now_ns {
    raise InvalidTime("grant ttl overflow")
  }
  for trusted in selected {
    let claim_expiry = trusted.claim().body().expires_at_ns()
    if claim_expiry < expires_at_ns {
      expires_at_ns = claim_expiry
    }
  }
  let builder = StringBuilder::new()
  assurance_field(builder, "scheme", "isochronon.assurance-grant.v1")
  assurance_field(builder, "policy-id", policy.policy_id())
  assurance_field(builder, "policy-revision", policy.revision().to_string())
  assurance_field(builder, "policy-digest", policy.digest_hex())
  assurance_field(builder, "runnable-digest", runnable_digest)
  assurance_field(builder, "operation", operation)
  assurance_field(builder, "environment", environment)
  for digest in claim_digests {
    assurance_field(builder, "claim-digest", digest)
  }
  assurance_field(builder, "issued-at-ns", now_ns.to_string())
  assurance_field(builder, "expires-at-ns", expires_at_ns.to_string())
  let canonical_bytes = @utf8.encode(builder.to_string())
  let content = try! @isocontent.CanonicalBytes::new(
    AssuranceGrantContent,
    schema_version=1,
    canonical_bytes,
  )
  {
    policy: policy.reference(),
    runnable_digest,
    operation,
    environment,
    claim_digests,
    issued_at_ns: now_ns,
    expires_at_ns,
    canonical_bytes,
    digest: content.digest(),
  }
}

///|
pub fn AssuranceGrant::from_canonical_bytes(
  canonical_bytes : Bytes,
) -> AssuranceGrant raise AssuranceError {
  let fields = parse_assurance_fields(canonical_bytes, "grant")
  if fields.length() < 10 ||
    fields[0] != ("scheme", "isochronon.assurance-grant.v1") ||
    fields[1].0 != "policy-id" ||
    fields[2].0 != "policy-revision" ||
    fields[3].0 != "policy-digest" ||
    fields[4].0 != "runnable-digest" ||
    fields[5].0 != "operation" ||
    fields[6].0 != "environment" ||
    fields[fields.length() - 2].0 != "issued-at-ns" ||
    fields[fields.length() - 1].0 != "expires-at-ns" {
    raise InvalidIdentity("grant canonical shape")
  }
  let policy_revision = @string.parse_int(fields[2].1[:]) catch {
    _ => raise InvalidIdentity("grant policy revision")
  }
  let issued_at_ns = @string.parse_int64(fields[fields.length() - 2].1[:]) catch {
    _ => raise InvalidTime("grant issue time")
  }
  let expires_at_ns = @string.parse_int64(fields[fields.length() - 1].1[:]) catch {
    _ => raise InvalidTime("grant expiry time")
  }
  if policy_revision.to_string() != fields[2].1 ||
    issued_at_ns.to_string() != fields[fields.length() - 2].1 ||
    expires_at_ns.to_string() != fields[fields.length() - 1].1 ||
    issued_at_ns < 0L ||
    expires_at_ns <= issued_at_ns {
    raise InvalidIdentity("grant non-canonical time or revision")
  }
  validate_digest(fields[4].1)
  validate_assurance_identity("grant operation", fields[5].1)
  validate_assurance_identity("grant environment", fields[6].1)
  let claims : Array[String] = []
  for index in 7..<(fields.length() - 2) {
    if fields[index].0 != "claim-digest" {
      raise InvalidIdentity("grant claim field")
    }
    claims.push(fields[index].1)
  }
  let claim_digests = sorted_unique_digests("grant claim", claims)
  let policy = AssurancePolicyRef::new(
    policy_id=fields[1].1,
    revision=policy_revision,
    digest_hex=fields[3].1,
  )
  let content = try! @isocontent.CanonicalBytes::new(
    AssuranceGrantContent,
    schema_version=1,
    canonical_bytes,
  )
  let grant : AssuranceGrant = {
    policy,
    runnable_digest: fields[4].1,
    operation: fields[5].1,
    environment: fields[6].1,
    claim_digests,
    issued_at_ns,
    expires_at_ns,
    canonical_bytes: Bytes::from_array(canonical_bytes.to_array()),
    digest: content.digest(),
  }
  let builder = StringBuilder::new()
  assurance_field(builder, "scheme", "isochronon.assurance-grant.v1")
  assurance_field(builder, "policy-id", policy.policy_id())
  assurance_field(builder, "policy-revision", policy.revision().to_string())
  assurance_field(builder, "policy-digest", policy.digest_hex())
  assurance_field(builder, "runnable-digest", grant.runnable_digest())
  assurance_field(builder, "operation", grant.operation())
  assurance_field(builder, "environment", grant.environment())
  for digest in grant.claim_digests() {
    assurance_field(builder, "claim-digest", digest)
  }
  assurance_field(builder, "issued-at-ns", grant.issued_at_ns().to_string())
  assurance_field(builder, "expires-at-ns", grant.expires_at_ns().to_string())
  if @utf8.encode(builder.to_string()) != canonical_bytes {
    raise InvalidIdentity("grant payload is non-canonical")
  }
  grant
}

///|
fn claim_is_active(
  claim : TrustedClaim,
  claims : Array[TrustedClaim],
  dispositions : Array[TrustedDisposition],
) -> Bool raise AssuranceError {
  match trusted_claim_state(claim, claims, dispositions) {
    ActiveTrustedClaim => true
    RevokedTrustedClaim | SupersededTrustedClaim(_) => false
  }
}

///|
fn trusted_claim_state(
  claim : TrustedClaim,
  claims : Array[TrustedClaim],
  dispositions : Array[TrustedDisposition],
) -> TrustedClaimState raise AssuranceError {
  let claim_digest = claim.digest_hex()
  let matches = dispositions.filter(trusted => {
    trusted.disposition().body().prior_claim_digest() == claim_digest
  })
  if matches.length() > 1 {
    raise AmbiguousClaim("multiple dispositions:" + claim_digest)
  }
  guard matches is [trusted] else { return ActiveTrustedClaim }
  let disposition = trusted.disposition().body()
  let claim_body = claim.claim().body()
  if disposition.verifier_id() != claim_body.verifier_id() {
    raise ClaimDispositionMismatch("verifier-owner:" + claim_digest)
  }
  if disposition.issued_at_ns() < claim_body.issued_at_ns() {
    raise ClaimDispositionMismatch("disposition-before-claim:" + claim_digest)
  }
  match disposition.kind() {
    RevokeClaim => RevokedTrustedClaim
    SupersedeClaim => {
      guard disposition.replacement_claim_digest() is Some(replacement_digest) else {
        raise ClaimDispositionMismatch("missing-replacement:" + claim_digest)
      }
      let replacements = claims.filter(candidate => {
        candidate.digest_hex() == replacement_digest
      })
      if replacements.is_empty() {
        raise MissingClaim("supersession replacement:" + replacement_digest)
      }
      if replacements.length() != 1 {
        raise AmbiguousClaim("supersession replacement:" + replacement_digest)
      }
      let replacement_body = replacements[0].claim().body()
      if replacement_body.verifier_id() != claim_body.verifier_id() ||
        replacement_body.policy() != claim_body.policy() ||
        replacement_body.scope() != claim_body.scope() ||
        replacement_body.issued_at_ns() <= claim_body.issued_at_ns() ||
        disposition.issued_at_ns() < replacement_body.issued_at_ns() {
        raise ClaimDispositionMismatch(
          "invalid-replacement:" + replacement_digest,
        )
      }
      SupersededTrustedClaim(replacement_digest)
    }
  }
}

///|
pub fn AssuranceGrant::policy(self : AssuranceGrant) -> AssurancePolicyRef {
  self.policy
}

///|
pub fn AssuranceGrant::runnable_digest(self : AssuranceGrant) -> String {
  self.runnable_digest
}

///|
pub fn AssuranceGrant::operation(self : AssuranceGrant) -> String {
  self.operation
}

///|
pub fn AssuranceGrant::environment(self : AssuranceGrant) -> String {
  self.environment
}

///|
pub fn AssuranceGrant::claim_digests(self : AssuranceGrant) -> Array[String] {
  self.claim_digests.copy()
}

///|
pub fn AssuranceGrant::issued_at_ns(self : AssuranceGrant) -> Int64 {
  self.issued_at_ns
}

///|
pub fn AssuranceGrant::expires_at_ns(self : AssuranceGrant) -> Int64 {
  self.expires_at_ns
}

///|
pub fn AssuranceGrant::digest_hex(self : AssuranceGrant) -> String {
  self.digest.to_hex()
}

///|
pub fn AssuranceGrant::canonical_bytes(self : AssuranceGrant) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub struct AssuranceAdmission {
  priv purpose : RunPurpose
  priv grant_digest : String?
}

///|
pub fn AssuranceAdmission::purpose(self : AssuranceAdmission) -> RunPurpose {
  self.purpose
}

///|
pub fn AssuranceAdmission::grant_digest(self : AssuranceAdmission) -> String? {
  self.grant_digest
}

///|
pub fn admit_assurance(
  purpose~ : RunPurpose,
  policy~ : AssurancePolicyRef,
  runnable_digest~ : String,
  operation~ : String,
  environment~ : String,
  grant? : AssuranceGrant,
  now_ns~ : Int64,
) -> AssuranceAdmission raise AssuranceError {
  validate_digest(runnable_digest)
  validate_assurance_identity("admission operation", operation)
  validate_assurance_identity("admission environment", environment)
  if now_ns < 0L {
    raise InvalidTime("admission time must not be negative")
  }
  match purpose {
    VerificationRun => { purpose, grant_digest: None }
    ProductionRun => {
      guard grant is Some(value) else { raise GrantRequired }
      if value.policy() != policy ||
        value.runnable_digest() != runnable_digest ||
        value.operation() != operation ||
        value.environment() != environment {
        raise GrantMismatch("production admission scope mismatch")
      }
      if value.issued_at_ns() > now_ns {
        raise GrantMismatch("production grant is not active")
      }
      if value.expires_at_ns() <= now_ns {
        raise GrantExpired
      }
      { purpose, grant_digest: Some(value.digest_hex()) }
    }
  }
}
