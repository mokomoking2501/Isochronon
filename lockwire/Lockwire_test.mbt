///|
test "root package metadata" {
  assert_eq(@lockwire.project_name, "Lockwire")
  assert_eq(@lockwire.framework_name, "Isochronon")
  assert_eq(@lockwire.package_ids().length(), 10)
}

///|
test "driver layer exported through facade" {
  let report = @lockwire.native_link_driver_merge_report(seed=704)
  assert_true(report.passes())
  assert_true(@lockwire.native_link_driver_catalog().length() >= 8)
}

///|
test "mvp stages exported through facade" {
  let stages = @lockwire.mvp_stages()
  assert_eq(stages.length(), 8)
  assert_eq(@lockwire.mvp_stage_label(stages[0]), "M0 Skeleton")
}
