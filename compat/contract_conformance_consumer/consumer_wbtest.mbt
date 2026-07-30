///|
test "external consumer compiles against terminal contract APIs" {
  assert_eq(public_interface_versions(), [1, 1, 1])
  let verdict = external_conformance_fixture()
  assert_true(verdict.passes())
  assert_eq(verdict.matched_interaction_count(), 4)
  assert_eq(verdict.checked_object_fact_count(), 4)
  let digests = persistent_truth_digests()
  assert_eq(digests.length(), 2)
  assert_true(digests.all(digest => digest.length() == 64))
}
