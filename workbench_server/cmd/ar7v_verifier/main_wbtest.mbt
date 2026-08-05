///|
fn ar7v_verifier_test_digest(value : Char) -> String {
  let output = StringBuilder::new()
  for _ in 0..<64 {
    output.write_char(value)
  }
  output.to_string()
}

///|
fn ar7v_verifier_test_assessment(
  verifier_id~ : String,
  status? : @isoassurance.AssuranceAssessmentStatus = @isoassurance.Passed,
) -> @isoassurance.AssuranceAssessment {
  try! @isoassurance.AssuranceAssessment::new(
    status~,
    scope=try! @isoassurance.AssuranceScope::new(
      subject=ar7v_verifier_test_digest('a'),
      operation=@contract.ar7v_link_scope_operation,
      environment=@contract.ar7v_target_identity,
    ),
    policy=try! @isoassurance.AssurancePolicyRef::new(
      policy_id="ar7v-policy",
      revision=1,
      digest_hex=ar7v_verifier_test_digest('b'),
    ),
    verifier_id~,
    assessed_at_ns=100L,
    artifact_digests=[ar7v_verifier_test_digest('c')],
    detail="fixture",
  )
}

///|
test "claim signer requires passed assessment with fixed verifier identity" {
  let identity = ar7v_verifier_test_assessment(
    verifier_id=@contract.ar7v_verifier_id,
  )
  let safeop = ar7v_verifier_test_assessment(
    verifier_id=@contract.ar7m7_safeop_verifier_id,
  )
  assert_true(
    ar7v_claim_signer_accepts_assessment(identity, identity.digest_hex()),
  )
  assert_true(ar7v_claim_signer_accepts_assessment(safeop, safeop.digest_hex()))
  assert_false(
    ar7v_claim_signer_accepts_assessment(safeop, ar7v_verifier_test_digest('d')),
  )
  for
    status in [
      @isoassurance.Failed,
      @isoassurance.Incomplete,
      @isoassurance.Untrusted,
    ] {
    let rejected = ar7v_verifier_test_assessment(
      verifier_id=@contract.ar7m7_safeop_verifier_id,
      status~,
    )
    assert_false(
      ar7v_claim_signer_accepts_assessment(rejected, rejected.digest_hex()),
    )
  }
  let unknown = ar7v_verifier_test_assessment(verifier_id="verifier.unknown.v1")
  assert_false(
    ar7v_claim_signer_accepts_assessment(unknown, unknown.digest_hex()),
  )
}
