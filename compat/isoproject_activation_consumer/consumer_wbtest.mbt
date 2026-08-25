///|
test "external consumer compiles the canonical activation lifecycle" {
  assert_eq(@project.interface_version(), 2)
  assert_eq(external_verification_operation_step().length(), 64)
  assert_eq(external_activation_lifecycle().length(), 64)
  assert_eq(external_revision_storage_lifecycle(), 8L)
  assert_eq(external_artifact_graph_lifecycle(), 3)
}
