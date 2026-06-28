///|
fn assert_first_failure(
  report : @protocol_ast.ConformanceReport,
  source : @protocol_ast.ConformanceFailureSource,
  reason : String,
) -> Unit raise {
  guard report.first_failure is Some(failure) else {
    fail("expected first conformance failure")
  }
  assert_true(failure.source == source)
  assert_eq(failure.reason, reason)
}

///|
test "cia402 nominal scenario passes conformance and replay digest" {
  let report = @cia402_scenario_loop.run_cia402_scenario(seed=42)
  assert_true(report.passes())
  assert_true(report.variant == @cia402_scenario_loop.Nominal)
  assert_eq(report.trace.len(), 8)
  assert_eq(report.conformance.checked_events, 8)
  assert_eq(report.conformance.matched_steps, 8)
  assert_true(report.conformance.first_failure is None)
  assert_true(report.replay_digest_matches())
  assert_eq(report.recording_digest.event_count, 8)
  assert_eq(report.replay_digest.event_count, 8)
  assert_eq(report.fault_report.hits.length(), 0)
}

///|
test "cia402 portable digest is stable across backend profiles" {
  let native = @cia402_scenario_loop.run_cia402_scenario(
    seed=42,
    backend=@core.SimNative,
  )
  let wasm = @cia402_scenario_loop.run_cia402_scenario(
    seed=42,
    backend=@core.SimWasm,
  )
  assert_true(native.recording_digest != wasm.recording_digest)
  assert_true(native.portable_digest == wasm.portable_digest)
}

///|
test "cia402 stale command scenario fails object monitor" {
  let report = @cia402_scenario_loop.run_cia402_scenario(
    seed=42,
    variant=@cia402_scenario_loop.StaleCommand,
  )
  assert_true(!report.passes())
  assert_first_failure(
    report.conformance,
    @protocol_ast.ObjectContractFailure,
    "max_age_ns exceeded",
  )
  assert_true(report.replay_digest_matches())
}

///|
test "cia402 out of order status scenario fails protocol monitor" {
  let report = @cia402_scenario_loop.run_cia402_scenario(
    seed=42,
    variant=@cia402_scenario_loop.OutOfOrderStatus,
  )
  assert_true(!report.passes())
  assert_first_failure(
    report.conformance,
    @protocol_ast.ProtocolContractFailure,
    "unexpected protocol message",
  )
  assert_true(report.replay_digest_matches())
}

///|
test "cia402 injected terminal fault scenario fails command after fault" {
  let report = @cia402_scenario_loop.run_cia402_scenario(
    seed=42,
    variant=@cia402_scenario_loop.InjectedFault,
  )
  assert_true(!report.passes())
  assert_eq(report.trace.len(), 9)
  assert_eq(report.fault_report.hits.length(), 1)
  assert_first_failure(
    report.conformance,
    @protocol_ast.ObjectContractFailure,
    "command observed after terminal fault",
  )
  assert_true(report.replay_digest_matches())
}
