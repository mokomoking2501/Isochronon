///|
test "profinet offline stage summaries cover required stages" {
  let summaries = @trace_bridge.profinet_offline_stage_summaries()
  assert_eq(summaries.length(), 9)
  assert_true(profinet_has_stage(summaries, @trace_bridge.DcpStage))
  assert_true(profinet_has_stage(summaries, @trace_bridge.EndpointMapperStage))
  assert_true(profinet_has_stage(summaries, @trace_bridge.ConnectStage))
  assert_true(profinet_has_stage(summaries, @trace_bridge.PrmEndStage))
  assert_true(profinet_has_stage(summaries, @trace_bridge.AppReadyStage))
  assert_true(profinet_has_stage(summaries, @trace_bridge.RtExchangeStage))
  assert_true(profinet_has_stage(summaries, @trace_bridge.AlarmStage))
  assert_true(profinet_has_stage(summaries, @trace_bridge.ReleaseStage))
  for summary in summaries {
    assert_true(summary.step_count > 0)
    assert_true(summary.payload_octets > 0)
  }
}

///|
test "profinet offline trace fixture replays with stage labels" {
  let trace = @trace_bridge.profinet_offline_trace_fixture(seed=501)
  let steps = @trace_bridge.profinet_offline_steps()
  assert_eq(trace.event_count(), steps.length())
  assert_true(profinet_trace_has_label(trace, "profinet.dcp.tx"))
  assert_true(profinet_trace_has_label(trace, "profinet.dcp.rx"))
  assert_true(profinet_trace_has_label(trace, "profinet.endpoint_mapper.tx"))
  assert_true(profinet_trace_has_label(trace, "profinet.endpoint_mapper.rx"))
  assert_true(profinet_trace_has_label(trace, "profinet.connect.tx"))
  assert_true(profinet_trace_has_label(trace, "profinet.prmend.tx"))
  assert_true(profinet_trace_has_label(trace, "profinet.appready.tx"))
  assert_true(profinet_trace_has_label(trace, "profinet.rt_exchange.tx"))
  assert_true(profinet_trace_has_label(trace, "profinet.alarm.rx"))
  assert_true(profinet_trace_has_label(trace, "profinet.release.tx"))
  assert_true(@trace.TraceChecker::new(trace).passes())
}

///|
test "profinet offline conformance consumes the bridge trace" {
  let trace = @trace_bridge.profinet_offline_trace_fixture(seed=502)
  let report = @trace_bridge.profinet_offline_conformance_verdict(seed=502)
  assert_true(report.passes())
  assert_eq(report.matched_interaction_count(), trace.event_count())
  assert_eq(report.checked_object_fact_count(), trace.event_count())
}

///|
test "profinet offline stage order is deterministic" {
  let summaries = @trace_bridge.profinet_offline_stage_summaries()
  for index, summary in summaries {
    assert_eq(summary.stage.code(), index + 1)
  }
  let steps = @trace_bridge.profinet_offline_steps()
  assert_true(steps.length() > summaries.length())
  assert_eq(steps[0].stage, @trace_bridge.DcpStage)
  assert_eq(steps[steps.length() - 1].stage, @trace_bridge.ReleaseStage)
}

///|
fn profinet_has_stage(
  summaries : Array[@trace_bridge.ProfinetOfflineStageSummary],
  stage : @trace_bridge.ProfinetOfflineStage,
) -> Bool {
  let mut found = false
  for summary in summaries {
    if summary.stage == stage {
      found = true
    }
  }
  found
}

///|
fn profinet_trace_has_label(
  trace : @trace.RunTraceArtifact,
  label : String,
) -> Bool {
  let mut found = false
  for event in trace.events() {
    if event.detail() == label {
      found = true
    }
  }
  found
}
