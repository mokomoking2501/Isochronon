///|
fn assert_first_failure(
  report : @isoconformance.ConformanceVerdict,
  kind : @isoconformance.ConformanceViolationKind,
  reason_fragment : String,
) -> Unit raise {
  guard report.violations().get(0) is Some(failure) else {
    fail("expected first conformance failure")
  }
  assert_true(failure.kind == kind)
  assert_true(failure.message.contains(reason_fragment))
}

///|
test "cia402 nominal scenario produces a valid canonical run trace" {
  let report = @cia402_scenario_loop.run_cia402_scenario(seed=42)
  assert_true(report.passes())
  assert_true(report.variant == @cia402_scenario_loop.Nominal)
  assert_eq(report.trace.event_count(), 8)
  assert_eq(report.conformance.checked_object_fact_count(), 8)
  assert_eq(report.conformance.matched_interaction_count(), 8)
  assert_eq(report.conformance.violations().length(), 0)
  assert_true(@trace.TraceChecker::new(report.trace).passes())
  assert_eq(report.scenario_fingerprint.event_count, 8)
  assert_eq(report.fault_report.hits.length(), 0)
}

///|
test "cia402 run trace identity is deterministic and pins backend mode" {
  let first = @cia402_scenario_loop.run_cia402_scenario(
    seed=42,
    backend=@core.SimulationMode,
  )
  let second = @cia402_scenario_loop.run_cia402_scenario(
    seed=42,
    backend=@core.SimulationMode,
  )
  assert_eq(first.trace.digest().to_hex(), second.trace.digest().to_hex())
  assert_eq(first.trace.header().backend_mode(), @core.SimulationMode)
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
    @isoconformance.Freshness,
    "arrival age exceeded",
  )
  assert_true(@trace.TraceChecker::new(report.trace).passes())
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
    @isoconformance.UnexpectedInteraction,
    "unexpected interaction",
  )
  assert_true(@trace.TraceChecker::new(report.trace).passes())
}

///|
test "cia402 injected terminal fault scenario fails command after fault" {
  let report = @cia402_scenario_loop.run_cia402_scenario(
    seed=42,
    variant=@cia402_scenario_loop.InjectedFault,
  )
  assert_true(!report.passes())
  assert_eq(report.trace.event_count(), 9)
  assert_eq(report.fault_report.hits.length(), 1)
  assert_first_failure(
    report.conformance,
    @isoconformance.UnexpectedInteraction,
    "unexpected interaction",
  )
  assert_true(@trace.TraceChecker::new(report.trace).passes())
}

///|
test "cia402 conformance artifact exports trace and summary" {
  let artifact = @cia402_scenario_loop.run_cia402_conformance_artifact(seed=42)
  assert_true(artifact.passes())
  assert_true(artifact.summary.contains("scenario=cia402|variant=nominal"))
  assert_true(artifact.summary.contains("|passes=true|"))
  assert_true(artifact.summary.contains("|first_failure=none"))
  assert_eq(artifact.trace_artifact.event_count(), 8)
  assert_eq(
    artifact.trace_artifact.digest().to_hex(),
    artifact.scenario.trace.digest().to_hex(),
  )
}

///|
test "cia402 conformance artifact records failing summary" {
  let artifact = @cia402_scenario_loop.run_cia402_conformance_artifact(
    seed=42,
    variant=@cia402_scenario_loop.StaleCommand,
  )
  assert_true(!artifact.passes())
  assert_true(artifact.summary.contains("|passes=false|"))
  assert_true(
    artifact.summary.contains("|first_failure=freshness:1:controller:"),
  )
  assert_true(artifact.summary.contains("arrival age exceeded"))
}

///|
test "cia402 provider exports stable runtime adapter manifest text" {
  let first = @cia402_scenario_loop.cia402_protocol_runtime_adapter_manifest_text()
  let second = @cia402_scenario_loop.cia402_protocol_runtime_adapter_manifest_text()
  assert_eq(first, second)
  assert_true(first.contains("isoproject.protocol-runtime-adapter-manifest.v2"))
  assert_true(first.contains("cia402-deterministic-runtime-adapter"))
  assert_true(
    first.contains("mokomoking2501/fieldbus_core/cia402_scenario_loop"),
  )
  assert_true(first.contains("axis-control-cia402-axis-authority"))
  assert_true(
    first.contains("\"trace_source_id\":\"cia402-deterministic-runner\""),
  )
  assert_true(!first.contains("\"manifest_digest\":\"\""))
  let asset = @cia402_scenario_loop.cia402_protocol_runtime_adapter_manifest_asset()
  assert_eq(asset.asset_id, "cia402-deterministic-runtime-adapter-manifest")
  assert_eq(asset.manifest_id, "cia402-deterministic-runtime-adapter")
  assert_eq(asset.text, first)
  assert_true(asset.manifest_digest.length() > 0)
}
