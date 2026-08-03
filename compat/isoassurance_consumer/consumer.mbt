///|
fn digest_fixture(char : Char) -> String {
  char.to_string().repeat(64)
}

///|
fn external_policy() -> @isoassurance.AssurancePolicy {
  let scope = try! @isoassurance.AssuranceScope::new(
    subject="fixture.subject",
    operation="fixture.operation",
    environment="fixture.environment",
  )
  try! @isoassurance.AssurancePolicy::new(
    policy_id="policy.external.consumer",
    revision=1,
    admission_operation="fixture.operation",
    admission_environment="fixture.environment",
    requirements=[
      try! @isoassurance.ClaimRequirement::new(
        operation=scope.operation(),
        environment=scope.environment(),
        verifier_id="verifier.external",
      ),
    ],
    grant_ttl_ns=1_000L,
  )
}

///|
pub fn external_assurance_contract_gate() -> Bool {
  let policy = external_policy()
  let assessment = try! @isoassurance.AssuranceAssessment::new(
    status=@isoassurance.Passed,
    scope=try! @isoassurance.AssuranceScope::new(
      subject="fixture.subject",
      operation=policy.requirements()[0].operation(),
      environment=policy.requirements()[0].environment(),
    ),
    policy=policy.reference(),
    verifier_id="verifier.external",
    assessed_at_ns=10L,
    artifact_digests=[digest_fixture('b')],
    detail="external consumer fixture",
  )
  let claim_body = try! @isoassurance.VerificationClaimBody::from_passed_assessment(
    assessment~,
    key_id="key.external",
    issued_at_ns=11L,
    expires_at_ns=100L,
  )
  let admission = try! @isoassurance.admit_assurance(
    purpose=@isoassurance.VerificationRun,
    policy=policy.reference(),
    runnable_digest=digest_fixture('c'),
    operation="fixture.operation",
    environment="fixture.environment",
    now_ns=12L,
  )
  @isoassurance.package_id() == "mokomoking2501/isoassurance" &&
  assessment.status() == @isoassurance.Passed &&
  claim_body.assessment_digest() == assessment.digest_hex() &&
  claim_body.signing_bytes().length() > 0 &&
  admission.purpose() == @isoassurance.VerificationRun &&
  admission.grant_digest() is None
}
