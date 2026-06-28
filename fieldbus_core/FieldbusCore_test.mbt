///|
test "root re-exports cia402 profile" {
  assert_eq(@fieldbus_core.cia402_coe_bindings().length(), 6)
}

///|
test "root re-exports moonecat cia402 adapter" {
  assert_true(@fieldbus_core.moonecat_cia402_observer_report().passes())
}

///|
test "root re-exports cia402 scenario loop" {
  assert_true(@fieldbus_core.run_cia402_scenario(seed=42).passes())
}
