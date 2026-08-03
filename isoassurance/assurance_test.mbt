///|
// Black-box test-only signing authority; production source exposes verification only.
fn test_seed() -> Bytes {
  b"\x9d\x61\xb1\x9d\xef\xfd\x5a\x60\xba\x84\x4a\xf4\x92\xec\x2c\xc4\x44\x49\xc5\x69\x7b\x32\x69\x19\x70\x3b\xac\x03\x1c\xae\x7f\x60"
}

///|
fn other_test_seed() -> Bytes {
  b"\x4c\xcd\x08\x9b\x28\xff\x96\xda\x9d\xb6\xc3\x46\xec\x11\x4e\x0f\x5b\x8a\x31\x9f\x35\xab\xa6\x24\xda\x8c\xf6\xed\x4f\xb8\xa6\xfb"
}

///|
fn digest_a() -> String {
  "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
}

///|
fn digest_b() -> String {
  "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
}

///|
fn digest_c() -> String {
  "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
}

///|
fn test_scope(
  subject? : String = digest_c(),
  operation? : String = "moonecat.inspect-bus-identity",
) -> @isoassurance.AssuranceScope {
  try! @isoassurance.AssuranceScope::new(
    subject~,
    operation~,
    environment="windows-npcap.i226v-2",
  )
}

///|
fn test_policy(
  requirements? : Array[@isoassurance.ClaimRequirement] = [
    try! @isoassurance.ClaimRequirement::new(
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      verifier_id="verifier.primary",
    ),
  ],
) -> @isoassurance.AssurancePolicy {
  try! @isoassurance.AssurancePolicy::new(
    policy_id="policy.moonecat.identity",
    revision=1,
    admission_operation="moonecat.inspect-bus-identity",
    admission_environment="windows-npcap.i226v-2",
    requirements~,
    grant_ttl_ns=1_000L,
  )
}

///|
fn test_assessment(
  policy : @isoassurance.AssurancePolicy,
  scope? : @isoassurance.AssuranceScope = test_scope(),
  status? : @isoassurance.AssuranceAssessmentStatus = @isoassurance.Passed,
  assessed_at_ns? : Int64 = 100L,
  artifact_digests? : Array[String] = [digest_a(), digest_b()],
) -> @isoassurance.AssuranceAssessment {
  try! @isoassurance.AssuranceAssessment::new(
    status~,
    scope~,
    policy=policy.reference(),
    verifier_id="verifier.primary",
    assessed_at_ns~,
    artifact_digests~,
    detail="independent verifier result",
  )
}

///|
test "assessment canonical payload reopens byte exactly" {
  let original = test_assessment(test_policy())
  let reopened = try! @isoassurance.AssuranceAssessment::from_canonical_bytes(
    original.canonical_bytes(),
  )
  assert_eq(reopened.digest_hex(), original.digest_hex())
  assert_eq(reopened.scope(), original.scope())
  assert_eq(reopened.artifact_digests(), original.artifact_digests())
}

///|
fn signed_claim(
  policy : @isoassurance.AssurancePolicy,
  scope? : @isoassurance.AssuranceScope = test_scope(),
  assessed_at_ns? : Int64 = 100L,
  issued_at_ns? : Int64 = 110L,
  expires_at_ns? : Int64 = 10_000L,
) -> @isoassurance.VerificationClaim {
  let body = try! @isoassurance.VerificationClaimBody::from_passed_assessment(
    assessment=test_assessment(policy, scope~, assessed_at_ns~),
    key_id="key.primary",
    issued_at_ns~,
    expires_at_ns~,
  )
  try! @isoassurance.VerificationClaim::new(
    body~,
    signature=try! @ed25519.sign(test_seed(), body.signing_bytes()),
  )
}

///|
fn trust_bundle(
  trust : @isoassurance.VerifierKeyTrust,
) -> @isoassurance.VerifierTrustBundle {
  try! @isoassurance.VerifierTrustBundle::new([
    try! @isoassurance.VerifierKey::new(
      verifier_id="verifier.primary",
      key_id="key.primary",
      public_key=try! @ed25519.derive_public_key(test_seed()),
      trust~,
      valid_from_ns=1L,
      valid_until_ns=20_000L,
    ),
  ])
}

///|
fn trusted_claim(
  claim : @isoassurance.VerificationClaim,
) -> @isoassurance.TrustedClaim {
  try! trust_bundle(@isoassurance.AcceptedVerifierKey).verify_claim(
    claim,
    now_ns=200L,
  )
}

///|
fn signed_supersession(
  prior : @isoassurance.VerificationClaim,
  replacement : @isoassurance.VerificationClaim,
) -> @isoassurance.SignedClaimDisposition {
  let body = try! @isoassurance.ClaimDispositionBody::supersede(
    prior_claim_digest=prior.digest_hex(),
    replacement_claim_digest=replacement.digest_hex(),
    verifier_id="verifier.primary",
    key_id="key.primary",
    issued_at_ns=160L,
    reason="replacement verified against a newer committed artifact",
  )
  try! @isoassurance.SignedClaimDisposition::new(
    body~,
    signature=try! @ed25519.sign(test_seed(), body.signing_bytes()),
  )
}

///|
test "policy canonical form is order independent and defensive" {
  let first = try! @isoassurance.ClaimRequirement::new(
    operation="lockwire.windows-npcap.link-io",
    environment="windows-npcap.i226v-2",
    verifier_id="verifier.primary",
  )
  let second = try! @isoassurance.ClaimRequirement::new(
    operation="moonecat.inspect-bus-identity",
    environment="windows-npcap.i226v-2",
    verifier_id="verifier.primary",
  )
  let source = [first, second]
  let policy = test_policy(requirements=source)
  let reverse = test_policy(requirements=[second, first])
  source.clear()
  assert_eq(policy.digest_hex(), reverse.digest_hex())
  assert_eq(policy.requirements().length(), 2)
  let copy = policy.requirements()
  copy.clear()
  assert_eq(policy.requirements().length(), 2)
  assert_eq(policy.admission_operation(), "moonecat.inspect-bus-identity")
  assert_eq(policy.admission_environment(), "windows-npcap.i226v-2")
  inspect(
    policy.digest_hex(),
    content="69d66682418c34a6691cd9a2b86831412c4ddccb8ccd6d32af54c477e3c0a4f5",
  )
  try
    @isoassurance.AssurancePolicy::new(
      policy_id="policy.moonecat.identity",
      revision=1,
      admission_operation="moonecat.inspect-bus-identity",
      admission_environment="windows-npcap.i226v-2",
      requirements=[first, first],
      grant_ttl_ns=1_000L,
    )
  catch {
    DuplicateEntry(reason) =>
      assert_true(reason.has_prefix("policy requirement:"))
    error => fail("unexpected duplicate-requirement error: \{Repr(error)}")
  } noraise {
    _ => fail("duplicate policy requirement was accepted")
  }
}

///|
test "grant binds every required atomic claim to the requested runnable" {
  let policy = test_policy(requirements=[
    try! @isoassurance.ClaimRequirement::new(
      operation="lockwire.windows-npcap.link-io",
      environment="windows-npcap.i226v-2",
      verifier_id="verifier.primary",
    ),
    try! @isoassurance.ClaimRequirement::new(
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      verifier_id="verifier.primary",
    ),
  ])
  let link = signed_claim(
    policy,
    scope=test_scope(operation="lockwire.windows-npcap.link-io"),
  )
  let identity = signed_claim(policy)
  let grant = try! @isoassurance.derive_assurance_grant(
    policy~,
    runnable_digest=digest_c(),
    operation="moonecat.inspect-bus-identity",
    environment="windows-npcap.i226v-2",
    claims=[trusted_claim(link), trusted_claim(identity)],
    dispositions=[],
    now_ns=200L,
  )
  assert_eq(grant.claim_digests().length(), 2)
  let wrong_subject = signed_claim(policy, scope=test_scope(subject=digest_b()))
  try
    @isoassurance.derive_assurance_grant(
      policy~,
      runnable_digest=digest_c(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      claims=[trusted_claim(link), trusted_claim(wrong_subject)],
      dispositions=[],
      now_ns=200L,
    )
  catch {
    MissingClaim(_) => ()
    error => fail("unexpected wrong-subject error: \{Repr(error)}")
  } noraise {
    _ => fail("claim for another runnable produced a grant")
  }
  try
    @isoassurance.derive_assurance_grant(
      policy~,
      runnable_digest=digest_c(),
      operation="moonecat.cyclic-exchange",
      environment="windows-npcap.i226v-2",
      claims=[trusted_claim(link), trusted_claim(identity)],
      dispositions=[],
      now_ns=200L,
    )
  catch {
    GrantMismatch(_) => ()
    error => fail("unexpected admission-operation error: \{Repr(error)}")
  } noraise {
    _ => fail("identity policy authorized cyclic exchange")
  }
  try
    @isoassurance.derive_assurance_grant(
      policy~,
      runnable_digest=digest_c(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.other",
      claims=[trusted_claim(link), trusted_claim(identity)],
      dispositions=[],
      now_ns=200L,
    )
  catch {
    GrantMismatch(_) => ()
    error => fail("unexpected admission-environment error: \{Repr(error)}")
  } noraise {
    _ => fail("identity policy authorized another environment")
  }
  let unrelated = signed_claim(
    policy,
    scope=test_scope(operation="moonecat.unrelated"),
  )
  try
    @isoassurance.derive_assurance_grant(
      policy~,
      runnable_digest=digest_c(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      claims=[
        trusted_claim(link),
        trusted_claim(identity),
        trusted_claim(unrelated),
      ],
      dispositions=[],
      now_ns=200L,
    )
  catch {
    UnconsumedClaim(digest) => assert_eq(digest, unrelated.digest_hex())
    error => fail("unexpected extra-claim error: \{Repr(error)}")
  } noraise {
    _ => fail("unconsumed claim was ignored")
  }
  let incompatible_disposition = try! trust_bundle(
    @isoassurance.AcceptedVerifierKey,
  ).verify_disposition(signed_supersession(unrelated, identity), now_ns=200L)
  try
    @isoassurance.derive_assurance_grant(
      policy~,
      runnable_digest=digest_c(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      claims=[
        trusted_claim(link),
        trusted_claim(identity),
        trusted_claim(unrelated),
      ],
      dispositions=[incompatible_disposition],
      now_ns=200L,
    )
  catch {
    ClaimDispositionMismatch(reason) =>
      assert_true(reason.has_prefix("invalid-replacement:"))
    error => fail("unexpected incompatible supersession error: \{Repr(error)}")
  } noraise {
    _ => fail("incompatible supersession consumed an unrelated claim")
  }
  let unrelated_disposition_body = try! @isoassurance.ClaimDispositionBody::revoke(
    prior_claim_digest=digest_a(),
    verifier_id="verifier.primary",
    key_id="key.primary",
    issued_at_ns=160L,
    reason="not part of the requested claim set",
  )
  let unrelated_disposition = try! trust_bundle(
    @isoassurance.AcceptedVerifierKey,
  ).verify_disposition(
    try! @isoassurance.SignedClaimDisposition::new(
      body=unrelated_disposition_body,
      signature=try! @ed25519.sign(
        test_seed(),
        unrelated_disposition_body.signing_bytes(),
      ),
    ),
    now_ns=200L,
  )
  try
    @isoassurance.derive_assurance_grant(
      policy~,
      runnable_digest=digest_c(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      claims=[trusted_claim(link), trusted_claim(identity)],
      dispositions=[unrelated_disposition],
      now_ns=200L,
    )
  catch {
    UnconsumedDisposition(_) => ()
    error => fail("unexpected extra-disposition error: \{Repr(error)}")
  } noraise {
    _ => fail("unconsumed disposition was ignored")
  }
}

///|
test "assessment has four closed states and only Passed can form a claim" {
  let policy = test_policy()
  assert_eq(test_assessment(policy).status().label(), "passed")
  assert_eq(
    test_assessment(policy, status=@isoassurance.Failed).status().label(),
    "failed",
  )
  assert_eq(
    test_assessment(policy, status=@isoassurance.Incomplete).status().label(),
    "incomplete",
  )
  assert_eq(
    test_assessment(policy, status=@isoassurance.Untrusted).status().label(),
    "untrusted",
  )
  try
    @isoassurance.VerificationClaimBody::from_passed_assessment(
      assessment=test_assessment(policy, status=@isoassurance.Incomplete),
      key_id="key.primary",
      issued_at_ns=110L,
      expires_at_ns=1_000L,
    )
  catch {
    AssessmentNotPassed => ()
    error => fail("unexpected non-passed assessment error: \{Repr(error)}")
  } noraise {
    _ => fail("non-passed assessment produced a claim body")
  }
}

///|
test "Ed25519 v1 verifies accepted keys and rejects test-only or tampered claims" {
  let policy = test_policy()
  let claim = signed_claim(policy)
  let accepted = trust_bundle(@isoassurance.AcceptedVerifierKey)
  try accepted.verify_claim(claim, now_ns=109L) catch {
    ClaimNotYetValid(_) => ()
    error => fail("unexpected future claim error: \{Repr(error)}")
  } noraise {
    _ => fail("future claim was accepted before its issue time")
  }
  let trusted = try! accepted.verify_claim(claim, now_ns=200L)
  assert_eq(trusted.digest_hex(), claim.digest_hex())
  try
    trust_bundle(@isoassurance.TestOnlyVerifierKey).verify_claim(
      claim,
      now_ns=200L,
    )
  catch {
    UntrustedVerifier(reason) => assert_true(reason.has_prefix("test-only:"))
    error => fail("unexpected test signer error: \{Repr(error)}")
  } noraise {
    _ => fail("test-only signer entered accepted trust")
  }
  let tampered = claim.signature().to_array()
  tampered[0] = (tampered[0].to_int() ^ 1).to_byte()
  let tampered_claim = try! @isoassurance.VerificationClaim::new(
    body=claim.body(),
    signature=Bytes::from_array(tampered),
  )
  try accepted.verify_claim(tampered_claim, now_ns=200L) catch {
    SignatureRejected => ()
    error => fail("unexpected tamper error: \{Repr(error)}")
  } noraise {
    _ => fail("tampered signature was accepted")
  }
  inspect(
    claim.digest_hex(),
    content="fceddee36c1ba6218a0fb602058b3b01b812a1f7cbcdca60c0d8624176772a6e",
  )
}

///|
test "grant rejects ambiguity and signed supersession selects one exact claim" {
  let policy = test_policy()
  let first = signed_claim(policy, assessed_at_ns=100L, issued_at_ns=110L)
  let second = signed_claim(policy, assessed_at_ns=130L, issued_at_ns=140L)
  let claims = [trusted_claim(first), trusted_claim(second)]
  try
    @isoassurance.derive_assurance_grant(
      policy~,
      runnable_digest=digest_c(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      claims~,
      dispositions=[],
      now_ns=200L,
    )
  catch {
    AmbiguousClaim(_) => ()
    error => fail("unexpected ambiguous claim error: \{Repr(error)}")
  } noraise {
    _ => fail("latest-wins ambiguity was accepted")
  }
  let supersession = signed_supersession(first, second)
  inspect(
    supersession.digest_hex(),
    content="7430d0308a115d16fd5e5f2618178718b087ff3622d9c2be1e006693bb5a771f",
  )
  let trusted_disposition = try! trust_bundle(@isoassurance.AcceptedVerifierKey).verify_disposition(
    supersession,
    now_ns=200L,
  )
  let grant = try! @isoassurance.derive_assurance_grant(
    policy~,
    runnable_digest=digest_c(),
    operation="moonecat.inspect-bus-identity",
    environment="windows-npcap.i226v-2",
    claims~,
    dispositions=[trusted_disposition],
    now_ns=200L,
  )
  assert_eq(grant.claim_digests(), [second.digest_hex()])
  assert_eq(grant.expires_at_ns(), 1_200L)
  inspect(
    grant.digest_hex(),
    content="aa0167fe464a90c1507cd99d7e5a060a51434d06313d3ee8097733452856f9e4",
  )
}

///|
test "supersession requires its exact replacement claim" {
  let policy = test_policy()
  let first = signed_claim(policy, assessed_at_ns=100L, issued_at_ns=110L)
  let replacement = signed_claim(policy, assessed_at_ns=130L, issued_at_ns=140L)
  let unrelated_newer = signed_claim(
    policy,
    assessed_at_ns=170L,
    issued_at_ns=180L,
  )
  let disposition = try! trust_bundle(@isoassurance.AcceptedVerifierKey).verify_disposition(
    signed_supersession(first, replacement),
    now_ns=200L,
  )
  try
    @isoassurance.derive_assurance_grant(
      policy~,
      runnable_digest=digest_c(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      claims=[trusted_claim(first), trusted_claim(unrelated_newer)],
      dispositions=[disposition],
      now_ns=200L,
    )
  catch {
    MissingClaim(reason) =>
      assert_true(reason.has_prefix("supersession replacement:"))
    error => fail("unexpected missing replacement error: \{Repr(error)}")
  } noraise {
    _ => fail("an unrelated newer claim replaced the signed target")
  }
}

///|
test "signed revocation removes a claim without mutating its run artifact" {
  let policy = test_policy()
  let claim = signed_claim(policy)
  let body = try! @isoassurance.ClaimDispositionBody::revoke(
    prior_claim_digest=claim.digest_hex(),
    verifier_id="verifier.primary",
    key_id="key.primary",
    issued_at_ns=150L,
    reason="external artifact quarantine",
  )
  let signed = try! @isoassurance.SignedClaimDisposition::new(
    body~,
    signature=try! @ed25519.sign(test_seed(), body.signing_bytes()),
  )
  let disposition = try! trust_bundle(@isoassurance.AcceptedVerifierKey).verify_disposition(
    signed,
    now_ns=200L,
  )
  try
    @isoassurance.derive_assurance_grant(
      policy~,
      runnable_digest=digest_c(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      claims=[trusted_claim(claim)],
      dispositions=[disposition],
      now_ns=200L,
    )
  catch {
    MissingClaim(_) => ()
    error => fail("unexpected revocation result: \{Repr(error)}")
  } noraise {
    _ => fail("revoked claim produced a grant")
  }
}

///|
test "accepted verifier cannot revoke another verifier's claim" {
  let policy = test_policy()
  let claim = signed_claim(policy)
  let body = try! @isoassurance.ClaimDispositionBody::revoke(
    prior_claim_digest=claim.digest_hex(),
    verifier_id="verifier.other",
    key_id="key.other",
    issued_at_ns=150L,
    reason="cross-verifier revocation must not be authoritative",
  )
  let signed = try! @isoassurance.SignedClaimDisposition::new(
    body~,
    signature=try! @ed25519.sign(other_test_seed(), body.signing_bytes()),
  )
  let trust = try! @isoassurance.VerifierTrustBundle::new([
    try! @isoassurance.VerifierKey::new(
      verifier_id="verifier.primary",
      key_id="key.primary",
      public_key=try! @ed25519.derive_public_key(test_seed()),
      trust=@isoassurance.AcceptedVerifierKey,
      valid_from_ns=1L,
      valid_until_ns=20_000L,
    ),
    try! @isoassurance.VerifierKey::new(
      verifier_id="verifier.other",
      key_id="key.other",
      public_key=try! @ed25519.derive_public_key(other_test_seed()),
      trust=@isoassurance.AcceptedVerifierKey,
      valid_from_ns=1L,
      valid_until_ns=20_000L,
    ),
  ])
  let disposition = try! trust.verify_disposition(signed, now_ns=200L)
  try
    @isoassurance.derive_assurance_grant(
      policy~,
      runnable_digest=digest_c(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      claims=[trusted_claim(claim)],
      dispositions=[disposition],
      now_ns=200L,
    )
  catch {
    ClaimDispositionMismatch(reason) =>
      assert_true(reason.has_prefix("verifier-owner:"))
    error => fail("unexpected cross-verifier error: \{Repr(error)}")
  } noraise {
    _ => fail("cross-verifier revocation was accepted")
  }
}

///|
test "VerificationRun bootstraps while ProductionRun requires an exact grant" {
  let policy = test_policy()
  let claim = signed_claim(policy)
  let grant = try! @isoassurance.derive_assurance_grant(
    policy~,
    runnable_digest=digest_c(),
    operation="moonecat.inspect-bus-identity",
    environment="windows-npcap.i226v-2",
    claims=[trusted_claim(claim)],
    dispositions=[],
    now_ns=200L,
  )
  let verification = try! @isoassurance.admit_assurance(
    purpose=@isoassurance.VerificationRun,
    policy=policy.reference(),
    runnable_digest=digest_c(),
    operation="moonecat.inspect-bus-identity",
    environment="windows-npcap.i226v-2",
    now_ns=300L,
  )
  assert_eq(verification.grant_digest(), None)
  try
    @isoassurance.admit_assurance(
      purpose=@isoassurance.ProductionRun,
      policy=policy.reference(),
      runnable_digest=digest_c(),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
      now_ns=300L,
    )
  catch {
    GrantRequired => ()
    error => fail("unexpected production admission error: \{Repr(error)}")
  } noraise {
    _ => fail("production run was admitted without a grant")
  }
  let production = try! @isoassurance.admit_assurance(
    purpose=@isoassurance.ProductionRun,
    policy=policy.reference(),
    runnable_digest=digest_c(),
    operation="moonecat.inspect-bus-identity",
    environment="windows-npcap.i226v-2",
    grant~,
    now_ns=300L,
  )
  assert_eq(production.grant_digest(), Some(grant.digest_hex()))
}

///|
test "claim disposition and grant canonical payloads reopen byte exactly" {
  let policy = test_policy()
  let claim = signed_claim(policy)
  let reopened_claim = try! @isoassurance.VerificationClaim::from_canonical_bytes(
    claim.canonical_bytes(),
  )
  assert_eq(reopened_claim.digest_hex(), claim.digest_hex())
  assert_eq(reopened_claim.body().scope(), claim.body().scope())
  let replacement = signed_claim(policy, assessed_at_ns=130L, issued_at_ns=140L)
  let disposition = signed_supersession(claim, replacement)
  let reopened_disposition = try! @isoassurance.SignedClaimDisposition::from_canonical_bytes(
    disposition.canonical_bytes(),
  )
  assert_eq(reopened_disposition.digest_hex(), disposition.digest_hex())
  assert_eq(
    reopened_disposition.body().replacement_claim_digest(),
    Some(replacement.digest_hex()),
  )
  let grant = try! @isoassurance.derive_assurance_grant(
    policy~,
    runnable_digest=digest_c(),
    operation="moonecat.inspect-bus-identity",
    environment="windows-npcap.i226v-2",
    claims=[trusted_claim(claim)],
    dispositions=[],
    now_ns=200L,
  )
  let reopened_grant = try! @isoassurance.AssuranceGrant::from_canonical_bytes(
    grant.canonical_bytes(),
  )
  assert_eq(reopened_grant.digest_hex(), grant.digest_hex())
  assert_eq(reopened_grant.claim_digests(), grant.claim_digests())
}

///|
test "canonical reconstruction rejects tamper and returns defensive bytes" {
  let policy = test_policy()
  let claim = signed_claim(policy)
  let claim_bytes = claim.canonical_bytes().to_array()
  claim_bytes[0] = b'X'
  assert_eq(claim.canonical_bytes()[0], b's')
  try
    @isoassurance.VerificationClaim::from_canonical_bytes(
      Bytes::from_array(claim_bytes),
    )
  catch {
    InvalidIdentity(_) => ()
    error => fail("unexpected tampered claim error: \{Repr(error)}")
  } noraise {
    _ => fail("tampered claim canonical payload was accepted")
  }
  let body = try! @isoassurance.ClaimDispositionBody::revoke(
    prior_claim_digest=claim.digest_hex(),
    verifier_id="verifier.primary",
    key_id="key.primary",
    issued_at_ns=160L,
    reason="revoked by verifier",
  )
  let disposition = try! @isoassurance.SignedClaimDisposition::new(
    body~,
    signature=try! @ed25519.sign(test_seed(), body.signing_bytes()),
  )
  let signature = disposition.signature().to_array()
  signature[0] = b'X'
  assert_true(disposition.signature()[0] != b'X')
  let canonical = disposition.canonical_bytes().to_array()
  canonical[0] = b'X'
  assert_eq(disposition.canonical_bytes()[0], b's')
}
