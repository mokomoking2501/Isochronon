///|
test "root facade exposes only stable protocol neutral packages" {
  assert_eq(@lockwire.project_name, "Lockwire")
  assert_eq(@lockwire.framework_name, "Isochronon")
  assert_eq(@lockwire.package_ids().length(), 7)
  assert_eq(
    @lockwire.m0_scope(),
    "Protocol-neutral deterministic run-test substrate",
  )
  assert_true(@lockwire.backend_profiles().length() > 0)
  assert_true(@lockwire.mvp_stages().length() > 0)
}
