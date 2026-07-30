///|
test "moonecat medium evidence adapter smoke consumes selected provider" {
  let report = @moonecat_medium_evidence_adapter_smoke.run_moonecat_medium_evidence_adapter_smoke()
  assert_eq(report.provider_id, "moonecat.runtime.simulation")
  assert_eq(report.provider_kind, "mock-replay-simulation")
  assert_true(report.source_covers_sixpack)
  assert_true(report.adapter_passes)
  assert_eq(report.trace_event_count, 6)
  assert_true(report.conformance_passes)
  assert_true(!report.live_claimed)
}
