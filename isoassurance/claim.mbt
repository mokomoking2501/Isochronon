///|
priv enum VerificationClaimContentDomain {
  VerificationClaimContent
}

///|
impl @isocontent.ContentDomain for VerificationClaimContentDomain with fn separator(
  _self,
) {
  "isochronon.verification-claim"
}

///|
pub struct VerificationClaimBody {
  priv scope : AssuranceScope
  priv policy : AssurancePolicyRef
  priv verifier_id : String
  priv key_id : String
  priv assessment_digest : String
  priv artifact_digests : Array[String]
  priv issued_at_ns : Int64
  priv expires_at_ns : Int64
  priv signing_bytes : Bytes
}

///|
pub fn VerificationClaimBody::from_passed_assessment(
  assessment~ : AssuranceAssessment,
  key_id~ : String,
  issued_at_ns~ : Int64,
  expires_at_ns~ : Int64,
) -> VerificationClaimBody raise AssuranceError {
  if assessment.status() != Passed {
    raise AssessmentNotPassed
  }
  validate_assurance_identity("verifier key", key_id)
  if issued_at_ns < assessment.assessed_at_ns() || expires_at_ns <= issued_at_ns {
    raise InvalidTime("claim lifetime is invalid")
  }
  let artifacts = assessment.artifact_digests()
  let builder = StringBuilder::new()
  assurance_field(builder, "scheme", "isochronon.verification-claim.ed25519-v1")
  append_scope(builder, assessment.scope())
  assurance_field(builder, "policy-id", assessment.policy().policy_id())
  assurance_field(
    builder,
    "policy-revision",
    assessment.policy().revision().to_string(),
  )
  assurance_field(builder, "policy-digest", assessment.policy().digest_hex())
  assurance_field(builder, "verifier-id", assessment.verifier_id())
  assurance_field(builder, "key-id", key_id)
  assurance_field(builder, "assessment-digest", assessment.digest_hex())
  for digest in artifacts {
    assurance_field(builder, "artifact-digest", digest)
  }
  assurance_field(builder, "issued-at-ns", issued_at_ns.to_string())
  assurance_field(builder, "expires-at-ns", expires_at_ns.to_string())
  {
    scope: assessment.scope(),
    policy: assessment.policy(),
    verifier_id: assessment.verifier_id(),
    key_id,
    assessment_digest: assessment.digest_hex(),
    artifact_digests: artifacts,
    issued_at_ns,
    expires_at_ns,
    signing_bytes: @utf8.encode(builder.to_string()),
  }
}

///|
pub fn VerificationClaimBody::scope(
  self : VerificationClaimBody,
) -> AssuranceScope {
  self.scope
}

///|
pub fn VerificationClaimBody::policy(
  self : VerificationClaimBody,
) -> AssurancePolicyRef {
  self.policy
}

///|
pub fn VerificationClaimBody::verifier_id(
  self : VerificationClaimBody,
) -> String {
  self.verifier_id
}

///|
pub fn VerificationClaimBody::key_id(self : VerificationClaimBody) -> String {
  self.key_id
}

///|
pub fn VerificationClaimBody::assessment_digest(
  self : VerificationClaimBody,
) -> String {
  self.assessment_digest
}

///|
pub fn VerificationClaimBody::artifact_digests(
  self : VerificationClaimBody,
) -> Array[String] {
  self.artifact_digests.copy()
}

///|
pub fn VerificationClaimBody::issued_at_ns(
  self : VerificationClaimBody,
) -> Int64 {
  self.issued_at_ns
}

///|
pub fn VerificationClaimBody::expires_at_ns(
  self : VerificationClaimBody,
) -> Int64 {
  self.expires_at_ns
}

///|
pub fn VerificationClaimBody::signing_bytes(
  self : VerificationClaimBody,
) -> Bytes {
  Bytes::from_array(self.signing_bytes.to_array())
}

///|
pub struct VerificationClaim {
  priv body : VerificationClaimBody
  priv signature : Bytes
  priv canonical_bytes : Bytes
  priv digest : @isocontent.ContentDigest[VerificationClaimContentDomain]
}

///|
pub fn VerificationClaim::new(
  body~ : VerificationClaimBody,
  signature~ : Bytes,
) -> VerificationClaim raise AssuranceError {
  if signature.length() != 64 {
    raise InvalidSignatureLength(signature.length())
  }
  let signature_copy = Bytes::from_array(signature.to_array())
  let payload : Array[Byte] = []
  for byte in body.signing_bytes() {
    payload.push(byte)
  }
  for byte in signature_copy {
    payload.push(byte)
  }
  let canonical_bytes = Bytes::from_array(payload)
  let content = try! @isocontent.CanonicalBytes::new(
    VerificationClaimContent,
    schema_version=1,
    canonical_bytes,
  )
  { body, signature: signature_copy, canonical_bytes, digest: content.digest() }
}

///|
/// Rebuild a persisted claim and reject any non-canonical body or signature
/// framing before trust verification is attempted.
pub fn VerificationClaim::from_canonical_bytes(
  canonical_bytes : Bytes,
) -> VerificationClaim raise AssuranceError {
  if canonical_bytes.length() <= 64 || canonical_bytes.length() > 1024 * 1024 {
    raise InvalidIdentity("claim canonical size")
  }
  let body_length = canonical_bytes.length() - 64
  let signing_bytes = Bytes::makei(body_length, index => canonical_bytes[index])
  let signature = Bytes::makei(64, index => canonical_bytes[body_length + index])
  let fields = parse_assurance_fields(signing_bytes, "claim")
  if fields.length() < 13 ||
    fields[0] != ("scheme", "isochronon.verification-claim.ed25519-v1") ||
    fields[1].0 != "subject" ||
    fields[2].0 != "operation" ||
    fields[3].0 != "environment" ||
    fields[4].0 != "policy-id" ||
    fields[5].0 != "policy-revision" ||
    fields[6].0 != "policy-digest" ||
    fields[7].0 != "verifier-id" ||
    fields[8].0 != "key-id" ||
    fields[9].0 != "assessment-digest" ||
    fields[fields.length() - 2].0 != "issued-at-ns" ||
    fields[fields.length() - 1].0 != "expires-at-ns" {
    raise InvalidIdentity("claim canonical shape")
  }
  let policy_revision = @string.parse_int(fields[5].1[:]) catch {
    _ => raise InvalidIdentity("claim policy revision")
  }
  let issued_at_ns = @string.parse_int64(fields[fields.length() - 2].1[:]) catch {
    _ => raise InvalidTime("claim issue time")
  }
  let expires_at_ns = @string.parse_int64(fields[fields.length() - 1].1[:]) catch {
    _ => raise InvalidTime("claim expiry time")
  }
  if policy_revision.to_string() != fields[5].1 ||
    issued_at_ns.to_string() != fields[fields.length() - 2].1 ||
    expires_at_ns.to_string() != fields[fields.length() - 1].1 ||
    issued_at_ns < 0L ||
    expires_at_ns <= issued_at_ns {
    raise InvalidIdentity("claim non-canonical time or revision")
  }
  validate_assurance_identity("verifier", fields[7].1)
  validate_assurance_identity("verifier key", fields[8].1)
  validate_digest(fields[9].1)
  let artifacts : Array[String] = []
  for index in 10..<(fields.length() - 2) {
    if fields[index].0 != "artifact-digest" {
      raise InvalidIdentity("claim artifact field")
    }
    artifacts.push(fields[index].1)
  }
  let sorted_artifacts = sorted_unique_digests(
    "claim artifact digest", artifacts,
  )
  let body : VerificationClaimBody = {
    scope: AssuranceScope::new(
      subject=fields[1].1,
      operation=fields[2].1,
      environment=fields[3].1,
    ),
    policy: AssurancePolicyRef::new(
      policy_id=fields[4].1,
      revision=policy_revision,
      digest_hex=fields[6].1,
    ),
    verifier_id: fields[7].1,
    key_id: fields[8].1,
    assessment_digest: fields[9].1,
    artifact_digests: sorted_artifacts,
    issued_at_ns,
    expires_at_ns,
    signing_bytes,
  }
  let claim = VerificationClaim::new(body~, signature~)
  if claim.canonical_bytes() != canonical_bytes {
    raise InvalidIdentity("claim payload is non-canonical")
  }
  claim
}

///|
pub fn VerificationClaim::body(
  self : VerificationClaim,
) -> VerificationClaimBody {
  self.body
}

///|
pub fn VerificationClaim::signature(self : VerificationClaim) -> Bytes {
  Bytes::from_array(self.signature.to_array())
}

///|
pub fn VerificationClaim::canonical_bytes(self : VerificationClaim) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn VerificationClaim::digest_hex(self : VerificationClaim) -> String {
  self.digest.to_hex()
}

///|
pub(all) enum VerifierKeyTrust {
  AcceptedVerifierKey
  TestOnlyVerifierKey
} derive(Eq, Debug)

///|
pub struct VerifierKey {
  priv verifier_id : String
  priv key_id : String
  priv public_key : Bytes
  priv trust : VerifierKeyTrust
  priv valid_from_ns : Int64
  priv valid_until_ns : Int64
}

///|
pub fn VerifierKey::new(
  verifier_id~ : String,
  key_id~ : String,
  public_key~ : Bytes,
  trust~ : VerifierKeyTrust,
  valid_from_ns~ : Int64,
  valid_until_ns~ : Int64,
) -> VerifierKey raise AssuranceError {
  validate_assurance_identity("verifier", verifier_id)
  validate_assurance_identity("verifier key", key_id)
  if public_key.length() != 32 {
    raise InvalidKeyLength(public_key.length())
  }
  if valid_from_ns < 0L || valid_until_ns <= valid_from_ns {
    raise InvalidTime("verifier key lifetime is invalid")
  }
  {
    verifier_id,
    key_id,
    public_key: Bytes::from_array(public_key.to_array()),
    trust,
    valid_from_ns,
    valid_until_ns,
  }
}

///|
pub fn VerifierKey::verifier_id(self : VerifierKey) -> String {
  self.verifier_id
}

///|
pub fn VerifierKey::key_id(self : VerifierKey) -> String {
  self.key_id
}

///|
pub fn VerifierKey::public_key(self : VerifierKey) -> Bytes {
  Bytes::from_array(self.public_key.to_array())
}

///|
pub fn VerifierKey::trust(self : VerifierKey) -> VerifierKeyTrust {
  self.trust
}

///|
fn VerifierKey::canonical_key(self : VerifierKey) -> String {
  self.verifier_id + "|" + self.key_id
}

///|
pub struct VerifierTrustBundle {
  priv keys : Array[VerifierKey]
}

///|
pub fn VerifierTrustBundle::new(
  keys : Array[VerifierKey],
) -> VerifierTrustBundle raise AssuranceError {
  if keys.is_empty() {
    raise EmptyCollection("verifier trust keys")
  }
  let sorted = keys.copy()
  sorted.sort_by((left, right) => {
    assurance_text_compare(left.canonical_key(), right.canonical_key())
  })
  for index in 1..<sorted.length() {
    if sorted[index - 1].canonical_key() == sorted[index].canonical_key() {
      raise DuplicateEntry("verifier key:" + sorted[index].canonical_key())
    }
  }
  { keys: sorted }
}

///|
pub fn VerifierTrustBundle::keys(
  self : VerifierTrustBundle,
) -> Array[VerifierKey] {
  self.keys.copy()
}

///|
pub struct TrustedClaim {
  priv claim : VerificationClaim
}

///|
pub fn TrustedClaim::claim(self : TrustedClaim) -> VerificationClaim {
  self.claim
}

///|
pub fn TrustedClaim::digest_hex(self : TrustedClaim) -> String {
  self.claim.digest_hex()
}

///|
pub fn VerifierTrustBundle::verify_claim(
  self : VerifierTrustBundle,
  claim : VerificationClaim,
  now_ns~ : Int64,
) -> TrustedClaim raise AssuranceError {
  if now_ns < 0L {
    raise InvalidTime("trust verification time must not be negative")
  }
  let body = claim.body()
  let matches = self.keys.filter(key => {
    key.verifier_id() == body.verifier_id() && key.key_id() == body.key_id()
  })
  if matches.length() != 1 {
    raise UntrustedVerifier(body.verifier_id() + "/" + body.key_id())
  }
  let key = matches[0]
  if key.trust != AcceptedVerifierKey {
    raise UntrustedVerifier("test-only:" + key.canonical_key())
  }
  if body.issued_at_ns() < key.valid_from_ns ||
    body.expires_at_ns() > key.valid_until_ns {
    raise UntrustedVerifier("key-lifetime:" + key.canonical_key())
  }
  if body.expires_at_ns() <= now_ns {
    raise ClaimExpired(claim.digest_hex())
  }
  if body.issued_at_ns() > now_ns {
    raise ClaimNotYetValid(claim.digest_hex())
  }
  if !@ed25519.verify(key.public_key, body.signing_bytes(), claim.signature()) {
    raise SignatureRejected
  }
  { claim, }
}
