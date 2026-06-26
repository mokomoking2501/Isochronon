///|
fn timeline_event() -> @trace.TraceEvent {
  @trace.TraceEvent::make(
    event_id=1,
    parent_id=None,
    vtime=@core.VTime::from_ns(9L),
    clock_domain="sim",
    raw_ns=9L,
    node_id="node-a",
    medium_id="timeline",
    channel_id=None,
    direction=@trace.Probe,
    payload_digest=None,
    rng_step=0,
    seed=7,
    backend=@core.SimNative,
    label="probe-sample",
  )
}

///|
test "timeline probe stores trace events and metrics" {
  let probe = @observe.TimelineProbe::new()
  let event = timeline_event()
  let metric = @observe.MetricPoint::make(
    name="queue_depth",
    vtime=@core.VTime::from_ns(9L),
    value=3L,
    unit="items",
  )
  probe.record_trace(event)
  probe.record_metric(metric)
  assert_eq(probe.event_count(), 1)
  assert_eq(probe.metric_count(), 1)
  assert_eq(probe.events[0].label, "probe-sample")
  assert_eq(probe.metrics[0].name, "queue_depth")
}
