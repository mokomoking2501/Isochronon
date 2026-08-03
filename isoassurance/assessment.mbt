///|
priv enum AssuranceAssessmentContentDomain {
  AssuranceAssessmentContent
}

///|
impl @isocontent.ContentDomain for AssuranceAssessmentContentDomain with fn separator(
  _self,
) {
  "isochronon.assurance-assessment"
}

///|
pub(all) enum AssuranceAssessmentStatus {
  Passed
  Failed
  Incomplete
  Untrusted
} derive(Eq, Debug)

///|
pub fn AssuranceAssessmentStatus::label(
  self : AssuranceAssessmentStatus,
) -> String {
  match self {
    Passed => "passed"
    Failed => "failed"
    Incomplete => "incomplete"
    Untrusted => "untrusted"
  }
}

///|
pub struct AssuranceAssessment {
  priv status : AssuranceAssessmentStatus
  priv scope : AssuranceScope
  priv policy : AssurancePolicyRef
  priv verifier_id : String
  priv assessed_at_ns : Int64
  priv artifact_digests : Array[String]
  priv detail : String
  priv canonical_bytes : Bytes
  priv digest : @isocontent.ContentDigest[AssuranceAssessmentContentDomain]
}

///|
pub fn AssuranceAssessment::new(
  status~ : AssuranceAssessmentStatus,
  scope~ : AssuranceScope,
  policy~ : AssurancePolicyRef,
  verifier_id~ : String,
  assessed_at_ns~ : Int64,
  artifact_digests~ : Array[String],
  detail~ : String,
) -> AssuranceAssessment raise AssuranceError {
  validate_assurance_identity("verifier", verifier_id)
  if assessed_at_ns < 0L {
    raise InvalidTime("assessment time must not be negative")
  }
  if detail.is_empty() {
    raise InvalidIdentity("assessment detail must not be empty")
  }
  let artifacts = sorted_unique_digests(
    "assessment artifact digest", artifact_digests,
  )
  let builder = StringBuilder::new()
  assurance_field(builder, "scheme", "isochronon.assurance-assessment.v1")
  assurance_field(builder, "status", status.label())
  append_scope(builder, scope)
  assurance_field(builder, "policy-id", policy.policy_id())
  assurance_field(builder, "policy-revision", policy.revision().to_string())
  assurance_field(builder, "policy-digest", policy.digest_hex())
  assurance_field(builder, "verifier-id", verifier_id)
  assurance_field(builder, "assessed-at-ns", assessed_at_ns.to_string())
  for digest in artifacts {
    assurance_field(builder, "artifact-digest", digest)
  }
  assurance_field(builder, "detail", detail)
  let canonical_bytes = @utf8.encode(builder.to_string())
  let content = try! @isocontent.CanonicalBytes::new(
    AssuranceAssessmentContent,
    schema_version=1,
    canonical_bytes,
  )
  {
    status,
    scope,
    policy,
    verifier_id,
    assessed_at_ns,
    artifact_digests: artifacts,
    detail,
    canonical_bytes,
    digest: content.digest(),
  }
}

///|
pub fn AssuranceAssessment::status(
  self : AssuranceAssessment,
) -> AssuranceAssessmentStatus {
  self.status
}

///|
pub fn AssuranceAssessment::scope(self : AssuranceAssessment) -> AssuranceScope {
  self.scope
}

///|
pub fn AssuranceAssessment::policy(
  self : AssuranceAssessment,
) -> AssurancePolicyRef {
  self.policy
}

///|
pub fn AssuranceAssessment::verifier_id(self : AssuranceAssessment) -> String {
  self.verifier_id
}

///|
pub fn AssuranceAssessment::assessed_at_ns(self : AssuranceAssessment) -> Int64 {
  self.assessed_at_ns
}

///|
pub fn AssuranceAssessment::artifact_digests(
  self : AssuranceAssessment,
) -> Array[String] {
  self.artifact_digests.copy()
}

///|
pub fn AssuranceAssessment::detail(self : AssuranceAssessment) -> String {
  self.detail
}

///|
pub fn AssuranceAssessment::canonical_bytes(
  self : AssuranceAssessment,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn AssuranceAssessment::digest_hex(self : AssuranceAssessment) -> String {
  self.digest.to_hex()
}
