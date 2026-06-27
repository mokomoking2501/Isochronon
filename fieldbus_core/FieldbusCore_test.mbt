///|
test "root re-exports cia402 profile" {
  assert_eq(@fieldbus_core.cia402_coe_bindings().length(), 6)
}
