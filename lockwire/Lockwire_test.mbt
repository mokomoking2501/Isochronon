///|
test "root package metadata" {
  assert_eq(@lockwire.project_name, "Lockwire")
  assert_eq(@lockwire.framework_name, "Isochronon")
  assert_eq(@lockwire.package_ids().length(), 9)
}

///|
test "mvp stages exported through facade" {
  let stages = @lockwire.mvp_stages()
  assert_eq(stages.length(), 8)
  assert_eq(@lockwire.mvp_stage_label(stages[0]), "M0 Skeleton")
}
