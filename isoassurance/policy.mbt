///|
priv enum AssurancePolicyContentDomain {
  AssurancePolicyContent
}

///|
impl @isocontent.ContentDomain for AssurancePolicyContentDomain with fn separator(
  _self,
) {
  "isochronon.assurance-policy"
}

///|
pub struct ClaimRequirement {
  priv scope : AssuranceScope
  priv verifier_id : String
} derive(Eq, Debug)

///|
pub fn ClaimRequirement::new(
  scope~ : AssuranceScope,
  verifier_id~ : String,
) -> ClaimRequirement raise AssuranceError {
  validate_assurance_identity("verifier", verifier_id)
  { scope, verifier_id }
}

///|
pub fn ClaimRequirement::scope(self : ClaimRequirement) -> AssuranceScope {
  self.scope
}

///|
pub fn ClaimRequirement::verifier_id(self : ClaimRequirement) -> String {
  self.verifier_id
}

///|
fn ClaimRequirement::canonical_key(self : ClaimRequirement) -> String {
  self.scope.canonical_key() + "|" + self.verifier_id
}

///|
pub struct AssurancePolicyRef {
  priv policy_id : String
  priv revision : Int
  priv digest_hex : String
} derive(Eq, Debug)

///|
pub fn AssurancePolicyRef::new(
  policy_id~ : String,
  revision~ : Int,
  digest_hex~ : String,
) -> AssurancePolicyRef raise AssuranceError {
  validate_assurance_identity("policy", policy_id)
  if revision <= 0 {
    raise InvalidTime("policy revision must be positive")
  }
  validate_digest(digest_hex)
  { policy_id, revision, digest_hex }
}

///|
pub fn AssurancePolicyRef::policy_id(self : AssurancePolicyRef) -> String {
  self.policy_id
}

///|
pub fn AssurancePolicyRef::revision(self : AssurancePolicyRef) -> Int {
  self.revision
}

///|
pub fn AssurancePolicyRef::digest_hex(self : AssurancePolicyRef) -> String {
  self.digest_hex
}

///|
pub struct AssurancePolicy {
  priv policy_id : String
  priv revision : Int
  priv requirements : Array[ClaimRequirement]
  priv grant_ttl_ns : Int64
  priv digest : @isocontent.ContentDigest[AssurancePolicyContentDomain]
}

///|
pub fn AssurancePolicy::new(
  policy_id~ : String,
  revision~ : Int,
  requirements~ : Array[ClaimRequirement],
  grant_ttl_ns~ : Int64,
) -> AssurancePolicy raise AssuranceError {
  validate_assurance_identity("policy", policy_id)
  if revision <= 0 || grant_ttl_ns <= 0L {
    raise InvalidTime("policy revision and grant ttl must be positive")
  }
  if requirements.is_empty() {
    raise EmptyCollection("policy requirements")
  }
  let sorted = requirements.copy()
  sorted.sort_by((left, right) => {
    assurance_text_compare(left.canonical_key(), right.canonical_key())
  })
  for index in 1..<sorted.length() {
    if sorted[index - 1] == sorted[index] {
      raise DuplicateEntry(
        "policy requirement:" + sorted[index].canonical_key(),
      )
    }
  }
  let builder = StringBuilder::new()
  assurance_field(builder, "scheme", "isochronon.assurance-policy.v1")
  assurance_field(builder, "policy-id", policy_id)
  assurance_field(builder, "revision", revision.to_string())
  assurance_field(builder, "grant-ttl-ns", grant_ttl_ns.to_string())
  for requirement in sorted {
    assurance_field(builder, "requirement", requirement.canonical_key())
  }
  let content = try! @isocontent.CanonicalBytes::new(
    AssurancePolicyContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  {
    policy_id,
    revision,
    requirements: sorted,
    grant_ttl_ns,
    digest: content.digest(),
  }
}

///|
pub fn AssurancePolicy::policy_id(self : AssurancePolicy) -> String {
  self.policy_id
}

///|
pub fn AssurancePolicy::revision(self : AssurancePolicy) -> Int {
  self.revision
}

///|
pub fn AssurancePolicy::requirements(
  self : AssurancePolicy,
) -> Array[ClaimRequirement] {
  self.requirements.copy()
}

///|
pub fn AssurancePolicy::grant_ttl_ns(self : AssurancePolicy) -> Int64 {
  self.grant_ttl_ns
}

///|
pub fn AssurancePolicy::digest_hex(self : AssurancePolicy) -> String {
  self.digest.to_hex()
}

///|
pub fn AssurancePolicy::reference(self : AssurancePolicy) -> AssurancePolicyRef {
  {
    policy_id: self.policy_id,
    revision: self.revision,
    digest_hex: self.digest.to_hex(),
  }
}
