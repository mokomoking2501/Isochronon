///|
test "external consumer compiles against the terminal facade" {
  assert_true(runtime_package_ids().contains("lockwire/runtime"))
  assert_true(runtime_package_ids().contains("lockwire/trace"))
  assert_true(runtime_package_ids().contains("lockwire/backends"))
  assert_eq(run_simulation_fixture().length(), 64)
  assert_eq(configured_decorator_labels(), ["recording", "fault", "backend"])
  let (filter_digest, capture_argv) = capture_process_contract_fixture()
  assert_eq(filter_digest.length(), 64)
  assert_true(capture_argv.contains("pcapng"))
  assert_eq(capture_argv[capture_argv.length() - 1], "-")
}
