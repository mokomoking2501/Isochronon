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
      schema: "isochronon.workbench.verification-run.v1",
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
      assessment_status: None,
      assessment_digest: None,
      claim_digest: None,
      stages: [],
    }),
  )
  assert_true(verification.contains("verification-run.v1"))
}
