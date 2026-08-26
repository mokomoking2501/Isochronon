///|
test "frontend typed bridges use concrete API codecs" {
  let request = start_request(
    "frontend-session", "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
  )
  let decoded = try! @api.decode_start_request(request)
  assert_eq(decoded.session_id, "frontend-session")
  assert_eq(decoded.schema, "isochronon.workbench.start-run.v1")
  let verification = decode_verification(
    @api.encode_verification_response({
      schema: "isochronon.workbench.verification-run.v3",
      available: false,
      session_id: None,
      authorization_status: "not-observed",
      permit_digest: None,
      runnable_digest: None,
      operation_id: None,
      target_identity: None,
      terminal: None,
      failure_stage: None,
      failure_detail: None,
      bundle_digest: None,
      assessments: [],
      claims: [],
      evidence_artifacts: [],
      interface_evidence: None,
      capture_evidence: None,
      related_grants: [],
      stages: [],
    }),
  )
  assert_true(verification.contains("verification-run.v3"))
  assert_true(verification.contains("evidence_artifacts"))
  assert_true(verification.contains("related_grants"))
  let production = decode_production_admission(
    @api.encode_production_admission_response({
      schema: "isochronon.workbench.production-admission.v1",
      available: false,
      status: "not-observed",
      receipt_digest: None,
      provider_operation_id: None,
      backend_id: None,
      resolved_backend_binding_digest: None,
      run_configuration_digest: None,
      target_identity: None,
      permit_nonce: None,
      admitted_at_ns: None,
      grant_claim_digests: [],
      grant: None,
      permit: None,
    }),
  )
  assert_true(production.contains("production-admission.v1"))
  let digest = "a".repeat(64)
  let ethercat_action = try! @api.decode_ethercat_action_request(
    ethercat_start_gate_request(
      "frontend-ethercat-gate",
      digest,
      "b".repeat(64),
      "c".repeat(64),
      "windows-npcap.i226v-2",
    ),
  )
  assert_eq(ethercat_action.action, @api.EtherCatStartRun)
  assert_eq(ethercat_action.request_id, "frontend-ethercat-gate")
  assert_eq(ethercat_action.expected_project_revision_digest, digest)
  let verification_action = try! @api.decode_ethercat_action_request(
    ethercat_verify_request(
      "frontend-ethercat-verify",
      digest,
      "b".repeat(64),
      "c".repeat(64),
      "windows-npcap.i226v-2",
    ),
  )
  assert_eq(verification_action.action, @api.EtherCatVerifyRun)
  assert_eq(verification_action.permit_digest, None)
  assert_eq(verification_action.grant_digest, None)
}
