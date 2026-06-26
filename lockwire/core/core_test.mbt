///|
test "mvp stage order is stable" {
  let stages = @core.mvp_stages()
  assert_eq(stages.length(), 8)
  assert_eq(@core.mvp_stage_label(stages[0]), "M0 Skeleton")
  assert_eq(@core.mvp_stage_label(stages[7]), "M7 Packaging")
}

///|
test "backend profile labels" {
  let profiles = @core.backend_profiles()
  assert_eq(profiles.length(), 5)
  assert_eq(@core.backend_profile_label(profiles[0]), "sim-native")
  assert_true(profiles[0].is_deterministic())
  assert_false(profiles[3].is_deterministic())
}
