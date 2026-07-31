///|
test "external consumer compiles the canonical activation lifecycle" {
  assert_eq(external_activation_lifecycle().length(), 64)
  assert_eq(external_revision_storage_lifecycle(), 8L)
}
