///|
test "AR7V deployment pins one exact verifier image and trust key" {
  let tool = try! ar7v_verifier_tool()
  assert_eq(tool.absolute_path(), @contract.ar7v_verifier_path)
  assert_eq(tool.sha256(), ar7v_verifier_sha256)
  assert_eq(try! ar7v_verifier_public_key().length(), 32)
}
