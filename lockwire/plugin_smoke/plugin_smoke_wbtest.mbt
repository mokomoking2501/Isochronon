///|
test "plugin call chain selects virtual implementation and skips external vocabulary" {
  let report = run_plugin_call_chain_smoke()
  assert_eq(report.provider_id, "lockwire.plugin_mock")
  assert_eq(report.medium_family, "mock")
  assert_eq(report.diagnostic_label, "external")
}
