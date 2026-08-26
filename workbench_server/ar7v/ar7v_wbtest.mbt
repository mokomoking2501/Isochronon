///|
fn ar7v_test_digest(value : Char) -> String {
  let output = StringBuilder()
  for _ in 0..<64 {
    output.write_char(value)
  }
  output.to_string()
}

///|
fn ar7v_test_assessment() -> @isoassurance.AssuranceAssessment {
  try! @isoassurance.AssuranceAssessment::new(
    status=@isoassurance.Passed,
    scope=try! @isoassurance.AssuranceScope::new(
      subject=ar7v_test_digest('a'),
      operation=@contract.ar7v_link_scope_operation,
      environment=@contract.ar7v_target_identity,
    ),
    policy=try! @isoassurance.AssurancePolicyRef::new(
      policy_id="ar7v-policy",
      revision=1,
      digest_hex=ar7v_test_digest('b'),
    ),
    verifier_id=@contract.ar7v_verifier_id,
    assessed_at_ns=100L,
    artifact_digests=[ar7v_test_digest('c')],
    detail="fixture",
  )
}

///|
test "AR7V typed verifier responses reopen without text ambiguity" {
  let assessment = ar7v_test_assessment()
  let assessments = try! @contract.decode_ar7v_assess_response(
    @utf8.encode(@contract.ar7v_assess_response_text([assessment]) + "\n"),
  )
  assert_eq(assessments.length(), 1)
  assert_eq(assessments[0].digest_hex(), assessment.digest_hex())
  let signature = Bytes::make(64, b'\x2a')
  let signed = try! @contract.decode_ar7v_sign_response(
    @utf8.encode(
      @contract.ar7v_sign_response_text(
        key_id=@contract.ar7v_verifier_key_id,
        issued_at_ns=100L,
        expires_at_ns=200L,
        signature~,
      ) +
      "\n",
    ),
  )
  assert_eq(signed.signature(), signature)
  let public_key = Bytes::make(32, b'\x33')
  assert_eq(
    try! @contract.decode_ar7v_init_response(
      @utf8.encode(@contract.ar7v_init_response_text(public_key) + "\n"),
    ),
    public_key,
  )
}

///|
test "AR7V identity composition consumes the shared fixed target identity" {
  assert_eq(
    @contract.ar7v_target_identity, @fixed_target.fixed_npcap_target_identity,
  )
  let composition = try! @composition.default_moonecat_identity_composition()
  assert_eq(
    composition.operation_contract().capture_filter().canonical_bpf(),
    "ether proto 0x88a4 and not vlan",
  )
}
