///|
test "provider fixture owns profinet labels over generic fabric mechanism" {
  let profile = @profinet_load_profile.profinet_rt_load_profile(seed=601)
  assert_eq(profile.flows.length(), 4)
  assert_true(profile.flows[0].label.contains("profinet"))
  assert_true(profile.flows[2].label.contains("dcp"))
  let run = @profinet_load_profile.run_profinet_rt_load_profile(seed=602)
  assert_true(run.passes())
  assert_eq(run.realtime_event_count, 2)
  assert_eq(run.background_event_count, 2)
  assert_eq(run.placeholder_event_count, 1)
  let report = @profinet_load_profile.profinet_rt_load_profile_report(seed=603)
  assert_true(report.passes())
  assert_false(report.art_pi_certification_evidence)
  assert_eq(
    @profinet_load_profile.profinet_rt_load_trace_fixture(seed=603).len(),
    report.runtime.trace_event_count,
  )
}
