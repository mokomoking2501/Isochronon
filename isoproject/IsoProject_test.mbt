///|
test "root facade owns one canonical project document use case" {
  let project = project_document_fixture()
  let canonical = project_document_to_canonical_json(project)
  let decoded = try! project_document_from_canonical_json(canonical)
  assert_eq(
    project_document_digest_hex(decoded),
    project_document_digest_hex(project),
  )
}
