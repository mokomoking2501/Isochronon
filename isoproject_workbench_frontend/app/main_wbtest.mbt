///|
test "frontend typed bridges use concrete API codecs" {
  let request = start_request(
    "frontend-session", "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
  )
  let decoded = try! @api.decode_start_request(request)
  assert_eq(decoded.session_id, "frontend-session")
  assert_eq(decoded.schema, "isochronon.workbench.start-run.v1")
}
