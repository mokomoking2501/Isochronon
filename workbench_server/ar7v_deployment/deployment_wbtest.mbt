///|
test "AR7V deployment pins one exact verifier image and trust key" {
  let tool = try! ar7v_verifier_tool()
  assert_eq(tool.absolute_path(), @contract.ar7v_verifier_path)
  assert_eq(tool.sha256(), ar7v_verifier_sha256)
  assert_eq(try! ar7v_verifier_public_key().length(), 32)
  assert_eq(try! ar7v_production_trust_bundle().keys().length(), 1)
}

///|
test "AR7V deployment owns one concrete multi-scope identity policy" {
  let operation = @moonecat.production_operation_catalog().inspect_bus_identity()
  let operation_scope = operation.assurance_scopes()[0]
  let policy = try! ar7v_production_assurance_policy()
  assert_eq(policy.policy_id(), "policy.moonecat.windows-npcap.identity")
  assert_eq(policy.revision(), 1)
  assert_eq(policy.admission_operation(), operation_scope)
  assert_eq(policy.admission_environment(), @contract.ar7v_target_identity)
  let requirements = policy.requirements()
  assert_eq(requirements.length(), 2)
  assert_true(
    requirements.any(item => {
      item.operation() == @contract.ar7v_link_scope_operation &&
      item.environment() == @contract.ar7v_target_identity &&
      item.verifier_id() == @contract.ar7v_verifier_id
    }),
  )
  assert_true(
    requirements.any(item => {
      item.operation() == operation_scope &&
      item.environment() == @contract.ar7v_target_identity &&
      item.verifier_id() == @contract.ar7v_verifier_id
    }),
  )
  inspect(
    policy.digest_hex(),
    content="7658529c90a8d2c295c70da0be36d07ec978639517b6a145840fd33a7faf34c4",
  )
}

///|
test "AR7VF Workbench snapshot selection is exact sorted and defensive" {
  let snapshot = ar7vf_workbench_evidence_snapshot()
  assert_eq(
    snapshot.bundle_digest(),
    "25924f480b886c319b9136a542d918a5a8a695041ec9959b46af7b0a791d0b61",
  )
  assert_eq(snapshot.assessment_digests().length(), 2)
  assert_eq(snapshot.claim_digests().length(), 2)
  let exported = snapshot.claim_digests()
  exported.clear()
  assert_eq(snapshot.claim_digests().length(), 2)
  assert_eq(
    snapshot.grant_digest(),
    "652184ff267fabef58ce49438b317561d2915c902afc9a89842a8575133824cc",
  )
}
