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
  assert_true(
    ar7v_claim_signer_accepts_assessment(identity, identity.digest_hex()),
  )
  assert_false(
    ar7v_claim_signer_accepts_assessment(
      identity,
      ar7v_verifier_test_digest('d'),
    ),
  )
  for
    status in [
      @isoassurance.Failed,
      @isoassurance.Incomplete,
      @isoassurance.Untrusted,
    ] {
    let rejected = ar7v_verifier_test_assessment(
      verifier_id=@contract.ar7v_verifier_id,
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
  let full_run = ar7v_verifier_test_assessment(
    verifier_id=@composition.moonecat_full_run_verifier_identity(),
  )
  assert_false(
    ar7v_claim_signer_accepts_assessment(full_run, full_run.digest_hex()),
  )
}

///|
test "full-run tshark projection parser is bounded and exact" {
  @debug.assert_eq(full_run_projection_values("0x0a,0x0c"[:]), ["0x0a", "0x0c"])
  @debug.assert_eq(full_run_projection_values(""[:]), [])
  assert_true(full_run_exact_decimal("12"[:], 12))
  assert_false(full_run_exact_decimal("012"[:], 12))
  assert_false(full_run_exact_decimal("12x"[:], 12))
  let lines = try! full_run_tshark_lines(b"one\r\ntwo\n")
  @debug.assert_eq(lines, ["one", "two"])
}

///|
test "full-run scope closure rejects duplicate missing and preserves PDO direction" {
  let composition = try! @composition.exact_vt_ex_ca20_full_run_project_composition(
    @model.Native,
  )
  let expected = try! composition
    .live_assurance_plan()
    .assurance_scopes(composition.runnable().pin().digest_hex())
  assert_true(full_run_scopes_exact(expected, expected))
  let duplicate = expected.copy()
  duplicate[8] = duplicate[0]
  assert_false(full_run_scopes_exact(duplicate, expected))
  @debug.assert_eq(
    full_run_scope_expected_octets("moonecat.cyclic-rxpdo", composition),
    composition.network_plan().resource().output_octets(),
  )
  @debug.assert_eq(
    full_run_scope_expected_octets("moonecat.cyclic-txpdo", composition),
    composition.network_plan().resource().input_octets(),
  )
  assert_true(
    full_run_scope_expected_octets("moonecat.cyclic-rxpdo", composition) !=
    full_run_scope_expected_octets("moonecat.cyclic-txpdo", composition),
  )
}

///|
test "full-run wire slice is bounded and byte exact" {
  @debug.assert_eq(full_run_slice(b"abcdef", 2U, 3), Some(b"cde"))
  @debug.assert_eq(full_run_slice(b"abcdef", 6U, 0), Some(b""))
  @debug.assert_eq(full_run_slice(b"abcdef", 5U, 2), None)
}

///|
fn ar7v_full_run_test_assessment(
  operation : String,
) -> @isoassurance.AssuranceAssessment {
  let composition = try! @composition.exact_vt_ex_ca20_full_run_project_composition(
    @model.Native,
  )
  let artifacts = [
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'a', 'b', 'c', 'd',
  ].map(ar7v_verifier_test_digest)
  try! @isoassurance.AssuranceAssessment::new(
    status=@isoassurance.Passed,
    scope=try! @isoassurance.AssuranceScope::new(
      subject=composition.runnable().pin().digest_hex(),
      operation~,
      environment=composition.target_identity(),
    ),
    policy=composition.assurance_policy().reference(),
    verifier_id=composition.verifier_id(),
    assessed_at_ns=1_800_000_000_000_000_000L,
    artifact_digests=artifacts,
    detail="fixture",
  )
}

///|
test "full-run signer selects sorted bundle node and allows only fresh V1 shape" {
  let entries = [
    (@storage.EvidenceBlobNode, ar7v_verifier_test_digest('1')),
    (@storage.RunArtifactNode, ar7v_verifier_test_digest('8')),
    (@storage.AssuranceAssessmentNode, ar7v_verifier_test_digest('f')),
  ]
  @debug.assert_eq(
    ar7v_unique_run_artifact_digest(entries),
    Some(ar7v_verifier_test_digest('8')),
  )
  @debug.assert_eq(
    ar7v_unique_run_artifact_digest(
      [..entries, (@storage.RunArtifactNode, ar7v_verifier_test_digest('9'))],
    ),
    None,
  )
  let composition = try! @composition.exact_vt_ex_ca20_full_run_project_composition(
    @model.Native,
  )
  assert_true(
    ar7v_full_run_assessment_shape_is_claimable(
      ar7v_full_run_test_assessment("moonecat.cyclic-rxpdo"),
      composition,
    ),
  )
  assert_false(
    ar7v_full_run_assessment_shape_is_claimable(
      ar7v_full_run_test_assessment("moonecat.dc-register-lock"),
      composition,
    ),
  )
  assert_false(
    ar7v_full_run_assessment_shape_is_claimable(
      ar7v_full_run_test_assessment("moonecat.forged"),
      composition,
    ),
  )
  assert_true(
    ar7v_full_run_assessment_time_is_fresh(
      1_800_000_000_000_000_000L, 1_800_000_001_000_000_000L,
    ),
  )
  assert_false(
    ar7v_full_run_assessment_time_is_fresh(
      1_800_000_000_000_000_000L, 1_800_000_061_000_000_000L,
    ),
  )
}

///|
test "full-run evidence identity closure accepts only exact 13 plus optional external" {
  let fixed : Array[String] = []
  for index in 0..<13 {
    fixed.push("fixed-" + index.to_string())
  }
  assert_true(full_run_fixed_evidence_identity_shape(fixed, fixed))
  assert_true(
    full_run_fixed_evidence_identity_shape([..fixed, "external"], fixed),
  )
  let missing = fixed.copy()
  ignore(missing.pop())
  assert_false(full_run_fixed_evidence_identity_shape(missing, fixed))
  let duplicate = fixed.copy()
  duplicate[11] = duplicate[0]
  assert_false(full_run_fixed_evidence_identity_shape(duplicate, fixed))
  assert_false(
    full_run_fixed_evidence_identity_shape(
      [..fixed, "external-a", "external-b"],
      fixed,
    ),
  )
}

///|
test "full-run provider cycles join exact multi-PDU wire projection" {
  let executed = try! @full_run_fixture.execute_moonecat_full_run_fixture(
    @model.Simulation,
    run_nonce="verifier-wire-join",
  )
  guard executed.bundle() is Some(bundle) else {
    fail("full-run fixture lost its bundle")
  }
  let composition = try! @composition.exact_vt_ex_ca20_full_run_project_composition(
    @model.Simulation,
  )
  guard bundle
    .evidence()
    .filter(artifact => {
      artifact.owner() == @moonecat.isochronon_provider_package_id() &&
      artifact.schema_id() == "moonecat.provider-main-device-evidence.v1"
    })
    is [provider_artifact] else {
    fail("full-run fixture lost provider evidence")
  }
  let provider = try! @moonecat.ProviderMainDeviceEvidenceArtifact::from_canonical_bytes(
    provider_artifact.canonical_bytes(),
    expected_digest=provider_artifact.digest_hex(),
  )
  let pdus : Array[FullRunPduProjection] = []
  for cycle in provider.cycles() {
    for fact in cycle.datagrams() {
      guard full_run_cyclic_command(
          composition,
          fact.frame_ordinal(),
          fact.command_ordinal(),
        )
        is Some(command) &&
        full_run_cycle_wire_payload(cycle, command) is Some(data) else {
        fail("fixture datagram does not belong to the exact cyclic plan")
      }
      pdus.push({
        command: command.command().command(),
        index: fact.index(),
        wkc: fact.actual_wkc(),
        data,
      })
    }
  }
  assert_true(pdus.length() > 8)
  let projection = FullRunTsharkProjection::{
    datagram_count: pdus.length(),
    logical_datagram_count: pdus.length(),
    coe_message_count: 1,
    al_op_observation_count: 1,
    pdus,
  }
  assert_true(full_run_provider_wire_join(provider, composition, projection))
  let tampered_pdus = projection.pdus.copy()
  let first = tampered_pdus[0]
  tampered_pdus[0] = { ..first, index: first.index + 1 }
  assert_false(
    full_run_provider_wire_join(provider, composition, {
      ..projection,
      pdus: tampered_pdus,
    }),
  )
}

///|
test "full-run Base CoE gate delegates to the provider-owned exact matcher" {
  let executed = try! @full_run_fixture.execute_moonecat_full_run_fixture(
    @model.Simulation,
    run_nonce="verifier-base-coe",
  )
  guard executed.bundle() is Some(bundle) else {
    fail("full-run fixture lost its bundle")
  }
  let composition = try! @composition.exact_vt_ex_ca20_full_run_project_composition(
    @model.Simulation,
  )
  guard bundle
    .evidence()
    .filter(artifact => {
      artifact.owner() == @moonecat.isochronon_provider_package_id() &&
      artifact.schema_id() == "moonecat.provider-main-device-evidence.v1"
    })
    is [provider_artifact] else {
    fail("full-run fixture lost provider evidence")
  }
  let provider = try! @moonecat.ProviderMainDeviceEvidenceArtifact::from_canonical_bytes(
    provider_artifact.canonical_bytes(),
    expected_digest=provider_artifact.digest_hex(),
  )
  assert_true(full_run_base_coe_provider_passes(provider, composition))
}

///|
test "full-run verifier reopens the producer program without deriving its nonce" {
  let composition = try! @composition.exact_vt_ex_ca20_full_run_project_composition(
    @model.Native,
  )
  let producer = try! @composition.MoonEcatFullRunProgram::new(
    composition,
    cycle_count=@composition.moonecat_full_run_verification_cycle_count,
    run_nonce="verifier-program-original-fresh-nonce",
  )
  let reopened = try! full_run_reopen_program(
    producer.canonical_bytes(),
    producer.digest_hex(),
    composition,
    producer.session_id(),
  )
  @debug.assert_eq(reopened.digest_hex(), producer.digest_hex())
  @debug.assert_eq(reopened.session_id(), producer.session_id())
  for case in ["digest", "session", "bytes"] {
    let bytes = producer.canonical_bytes().to_array()
    if case == "bytes" {
      bytes[bytes.length() - 1] = b'x'
    }
    try
      full_run_reopen_program(
        Bytes::from_array(bytes),
        if case == "digest" {
          ar7v_verifier_test_digest('f')
        } else {
          producer.digest_hex()
        },
        composition,
        if case == "session" {
          "moonecat-full-run.tampered"
        } else {
          producer.session_id()
        },
      )
    catch {
      @verification_run.VerifierRejected(_) => ()
      error => fail("unexpected verifier program rejection: \{Repr(error)}")
    } noraise {
      _ => fail("verifier accepted tampered program \{case}")
    }
  }
}

///|
test "full-run deployment pin helper rejects tool trust and key drift" {
  let tool = try! @pcapng.HostToolIdentity::windows_independent_verifier(
    absolute_path=@contract.ar7v_verifier_path,
    sha256=ar7v_verifier_test_digest('a'),
  )
  let tshark = try! @pcapng.HostToolIdentity::windows_tshark(
    absolute_path="C:\\Program Files\\Wireshark\\tshark.exe",
    version="4.6.3",
    sha256=ar7v_verifier_test_digest('b'),
  )
  let public_key = try! @contract.ar7v_public_key_from_hex(
    @contract.ar7v_verifier_public_key_hex,
  )
  let deployment = try! @composition.MoonEcatFullRunVerifierDeployment::new(
    tool,
    tshark,
    public_key~,
  )
  assert_true(
    full_run_deployment_pins_match(
      deployment,
      tool.sha256(),
      deployment.verifier_id(),
      tshark.digest_hex(),
      public_key,
    ),
  )
  assert_false(
    full_run_deployment_pins_match(
      deployment,
      ar7v_verifier_test_digest('c'),
      deployment.verifier_id(),
      tshark.digest_hex(),
      public_key,
    ),
  )
  assert_false(
    full_run_deployment_pins_match(
      deployment,
      tool.sha256(),
      deployment.verifier_id(),
      tshark.digest_hex(),
      Bytes::make(32, b'\x00'),
    ),
  )
}
