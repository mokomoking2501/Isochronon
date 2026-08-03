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
  let policy = try! ar7v_production_assurance_policy()
  assert_eq(policy.policy_id(), "policy.moonecat.windows-npcap.identity")
  assert_eq(policy.revision(), 1)
  assert_eq(
    policy.admission_operation(),
    @contract.ar7v_identity_scope_operation,
  )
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
      item.operation() == @contract.ar7v_identity_scope_operation &&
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
    "cfc37e9864e9a6403004fcac65a389ec7cb9858f1defc6523c224164f639c43a",
  )
  assert_eq(snapshot.assessment_digests().length(), 2)
  assert_eq(snapshot.claim_digests().length(), 2)
  let exported = snapshot.claim_digests()
  exported.clear()
  assert_eq(snapshot.claim_digests().length(), 2)
  assert_eq(
    snapshot.grant_digest(),
    "ccb16c8119a2c9eec74a92421c56fc81ee1310bb44556f8b1e0c56c0624f4cab",
  )
}
