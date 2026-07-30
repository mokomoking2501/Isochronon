///|
test "external consumer sees typed domains and canonical wire form" {
  let project = project_digest(b"same")
  let artifact = artifact_digest(b"same")
  assert_eq(project.length(), 64)
  assert_eq(artifact.length(), 64)
  assert_true(project != artifact)
  assert_true(project_digest_matches(b"same", project))
  assert_false(project_digest_matches(b"changed", project))
}
