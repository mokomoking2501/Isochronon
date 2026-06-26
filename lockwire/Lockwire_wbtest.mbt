///|
test "root package compiles" {
  assert_eq(project_name, "Lockwire")
  assert_eq(framework_name, "Isochronon")
  assert_eq(
    m0_scope(),
    "MoonBit workspace member skeleton for Lockwire MVP packages",
  )
}
