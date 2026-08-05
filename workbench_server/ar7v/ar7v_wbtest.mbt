///|
fn ar7v_test_digest(value : Char) -> String {
  let output = StringBuilder::new()
  for _ in 0..<64 {
    output.write_char(value)
  }
  output.to_string()
}

///|
fn ar7v_test_facts(
  config : @native.NativeLinkSessionConfig,
) -> @native.NativeNpcapBindingFacts {
  {
    npf_interface_name: config.interface_name,
    interface_guid: "{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}",
    interface_luid: "1689399716741120",
    interface_index: 11,
    current_mac: "c8:ff:bf:03:53:af",
    permanent_mac: "c8:ff:bf:03:53:af",
    interface_type: 6,
    physical_medium: 14,
    media_connect_state: 1,
    link_up: true,
    transmit_speed_bps: 100_000_000L,
    receive_speed_bps: 100_000_000L,
    wpcap_path: "C:\\Windows\\System32\\Npcap\\wpcap.dll",
    wpcap_sha256: "cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678",
    packet_path: "C:\\Windows\\System32\\Npcap\\Packet.dll",
    packet_sha256: "6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb",
  }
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
fn ar7m7_test_request(
  target : Ar7vSafeOpTarget,
  verifier_id~ : String,
) -> @verification_run.VerificationRunRequest {
  let session_id = "ar7m7-request-fixture"
  let now_ns = 100L
  let backend_id = try! @model.backend_id("native.npcap")
  let effects = target.operation_effects()
  let binding_digest = target.binding().digest().to_hex()
  let configuration_digest = target.run_configuration().digest().to_hex()
  let operation_id = target
    .composition()
    .asset_bundle()
    .operation_contract()
    .operation_id()
  let permit = try! @activation.RunPermit::new(
    purpose=@isoassurance.VerificationRun,
    activated_pin=target.runnable().activated().pin(),
    runnable_digest=target.runnable().pin().digest_hex(),
    backend_id~,
    subject=@activation.RunPermitSubject::provider_operation(operation_id),
    resolved_backend_binding_digest=binding_digest,
    run_configuration_digest=configuration_digest,
    target_identity=@contract.ar7v_target_identity,
    effects~,
    expires_at_ns=300L,
    nonce=session_id,
  )
  try! @verification_run.VerificationRunRequest::new(
    session_id~,
    runnable=target.runnable(),
    permit~,
    operation_id~,
    backend_id~,
    resolved_backend_binding_digest=binding_digest,
    run_configuration_digest=configuration_digest,
    target_identity=@contract.ar7v_target_identity,
    verifier_id~,
    expected_scopes=target.expected_scopes(),
    effects~,
    now_ns~,
    deadline_ns=200L,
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
test "AR7V fixed composition accepts a fresh index inside exact stable identity" {
  let config = ar7v_fixed_config()
  let target = ar7v_identity_target_from_host(
    Ar7vFixedHostTarget::from_facts(
      session_id="ar7v-fixture",
      verifier_path=@contract.ar7v_verifier_path,
      verifier_sha256=ar7v_test_digest('d'),
      config,
      ar7v_test_facts(config),
    ),
  ) catch {
    error => fail("target: \{Repr(error)}")
  }
  assert_eq(target.facts().interface_index, 11)
  assert_eq(target.facts().transmit_speed_bps, 100_000_000L)
  assert_eq(target.expected_scopes().length(), 2)
  assert_eq(target.verifier().absolute_path(), @contract.ar7v_verifier_path)
}

///|
test "AR7M7 fixed SafeOp target pins project, verifier and atomic scopes without live open" {
  let config = ar7v_fixed_config()
  let target = ar7v_safeop_target_from_host(
    Ar7vFixedHostTarget::from_facts(
      session_id="ar7m7-fixture",
      verifier_path=@contract.ar7v_verifier_path,
      verifier_sha256=ar7v_test_digest('e'),
      config,
      ar7v_test_facts(config),
    ),
  ) catch {
    error => fail("SafeOp target: \{Repr(error)}")
  }
  let composition = target.composition()
  let bundle = composition.asset_bundle()
  let operation = bundle.operation_contract()
  let verification_target = target.verification_target()
  assert_eq(composition.verifier_id(), @contract.ar7m7_safeop_verifier_id)
  assert_eq(target.runnable().activated().runner_assignments().length(), 0)
  assert_eq(verification_target.input_logical_address(), 0x0001_0019U)
  assert_eq(verification_target.input_length(), 21)
  assert_eq(verification_target.expected_wkc(), 1)
  assert_eq(verification_target.cycles(), 1000)
  let scopes = target.expected_scopes()
  assert_eq(scopes.length(), 3)
  assert_eq(scopes[0].operation(), @contract.ar7v_link_scope_operation)
  assert_eq(scopes[1].operation(), operation.assurance_scopes()[0])
  assert_eq(scopes[2].operation(), operation.assurance_scopes()[1])
  assert_true(
    scopes.all(scope => {
      scope.subject() == target.runnable().pin().digest_hex() &&
      scope.environment() == @contract.ar7v_target_identity
    }),
  )
  let environment = try! @contract.Ar7vSafeOpEnvironmentEvidence::parse(
    ar7v_safeop_environment_bytes(
      target,
      reobserved_at_ns=1_785_781_427_829_804_300L,
    ),
  )
  assert_eq(environment.interface_index(), 11)
  assert_eq(environment.verifier_sha256(), ar7v_test_digest('e'))
  assert_eq(environment.composition_digest(), composition.digest_hex())
  assert_eq(
    environment.verification_target_digest(),
    verification_target.digest(),
  )
  assert_eq(
    environment.identity_policy_digest(),
    target.identity_policy().digest(),
  )
  assert_eq(environment.binding_digest(), bundle.binding().digest())
  assert_eq(environment.profile_digest(), bundle.profile().profile().digest())
  assert_eq(environment.operation_policy_digest(), bundle.policy().digest())
  assert_eq(environment.mapping_digest(), verification_target.mapping_digest())
  assert_true(
    ar7v_safeop_request_matches(
      target,
      ar7m7_test_request(target, verifier_id=composition.verifier_id()),
    ),
  )
  assert_false(
    ar7v_safeop_request_matches(
      target,
      ar7m7_test_request(target, verifier_id="moonecat.other.verifier.v1"),
    ),
  )
}
