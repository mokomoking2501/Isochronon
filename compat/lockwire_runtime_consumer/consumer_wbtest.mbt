///|
test "external consumer compiles against the terminal facade" {
  assert_true(runtime_package_ids().contains("lockwire/runtime"))
  assert_true(runtime_package_ids().contains("lockwire/trace"))
  assert_true(runtime_package_ids().contains("lockwire/backends"))
  assert_eq(run_simulation_fixture().length(), 64)
  assert_eq(
    configured_decorator_labels(),
    ["recording", "fault", "backend"],
  )
}
