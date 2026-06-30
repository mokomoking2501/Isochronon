///|
test "profinet offline stage summaries cover required stages" {
  let summaries = @profinet_trace_bridge.profinet_offline_stage_summaries()
  assert_eq(summaries.length(), 9)
  assert_true(profinet_has_stage(summaries, @profinet_trace_bridge.DcpStage))
  assert_true(
    profinet_has_stage(summaries, @profinet_trace_bridge.EndpointMapperStage),
  )
  assert_true(
    profinet_has_stage(summaries, @profinet_trace_bridge.ConnectStage),
  )
  assert_true(profinet_has_stage(summaries, @profinet_trace_bridge.PrmEndStage))
  assert_true(
    profinet_has_stage(summaries, @profinet_trace_bridge.AppReadyStage),
  )
  assert_true(
    profinet_has_stage(summaries, @profinet_trace_bridge.RtExchangeStage),
  )
  assert_true(profinet_has_stage(summaries, @profinet_trace_bridge.AlarmStage))
  assert_true(
    profinet_has_stage(summaries, @profinet_trace_bridge.ReleaseStage),
  )
  for summary in summaries {
    assert_true(summary.step_count > 0)
    assert_true(summary.payload_octets > 0)
    assert_true(!summary.live_evidence)
  }
}

///|
test "profinet offline trace fixture replays with stage labels" {
  let trace = @profinet_trace_bridge.profinet_offline_trace_fixture(seed=501)
  let steps = @profinet_trace_bridge.profinet_offline_steps()
  assert_eq(trace.len(), steps.length())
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
  let replay = @trace.Replay::from_log(trace)
  for _ in 0..<trace.len() {
    assert_true(replay.next_event() is Some(_))
  }
  assert_true(replay.is_exhausted())
}

///|
test "profinet offline protocol monitor consumes the bridge trace" {
  let trace = @profinet_trace_bridge.profinet_offline_trace_fixture(seed=502)
  let report = @profinet_trace_bridge.profinet_offline_protocol_report(seed=502)
  assert_true(report.passes())
  assert_eq(report.matched_steps, trace.len())
  assert_true(report.last_event_time is Some(_))
}

///|
test "profinet offline bridge report stays non-live and root-isolated" {
  let report = @profinet_trace_bridge.profinet_offline_trace_bridge_report(
    seed=503,
  )
  assert_true(report.passes())
  assert_eq(report.stage_count, 9)
  assert_eq(report.replay_count, report.trace_event_count)
  assert_eq(report.protocol_matched_steps, report.trace_event_count)
  assert_true(report.source_scenario_count >= 5)
  assert_true(!report.live_rawnet_evidence)
  assert_true(!report.root_reexported)
}

///|
fn profinet_has_stage(
  summaries : Array[@profinet_trace_bridge.ProfinetOfflineStageSummary],
  stage : @profinet_trace_bridge.ProfinetOfflineStage,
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
fn profinet_trace_has_label(trace : @trace.TraceLog, label : String) -> Bool {
  let mut found = false
  for event in trace.events {
    if event.label == label {
      found = true
    }
  }
  found
}
