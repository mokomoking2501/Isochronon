///|
/// Trace projection kept outside the fault engine dependency core.

///|
pub fn fault_hit_to_trace_event(
  hit : @fault.FaultHit,
  event_id~ : Int,
  vtime~ : @core.VTime,
  clock_domain~ : String,
  node_id~ : String,
  medium_id~ : String,
  backend~ : @core.BackendProfile,
) -> @trace.TraceEvent {
  @trace.TraceEvent::make(
    event_id~,
    parent_id=None,
    vtime~,
    clock_domain~,
    raw_ns=vtime.ns(),
    node_id~,
    medium_id~,
    channel_id=None,
    direction=@trace.Fault,
    payload_digest=None,
    rng_step=hit.step,
    seed=hit.seed,
    backend~,
    label=hit.label,
  )
}

///|
pub fn topology_fault_hit_to_trace_event(
  hit : @fault.TopologyFaultHit,
  event_id~ : Int,
  vtime~ : @core.VTime,
  clock_domain~ : String,
  node_id~ : String,
  medium_id~ : String,
  backend~ : @core.BackendProfile,
) -> @trace.TraceEvent {
  @trace.TraceEvent::make(
    event_id~,
    parent_id=None,
    vtime~,
    clock_domain~,
    raw_ns=vtime.ns(),
    node_id~,
    medium_id~,
    channel_id=None,
    direction=match hit.kind {
      @fault.Partition => @trace.Fault
      @fault.Heal => @trace.Meta
    },
    payload_digest=Some(hit.kind.code()),
    rng_step=hit.step,
    seed=hit.seed,
    backend~,
    label=hit.label,
  )
}

///|
pub fn buggify_swarm_trace_fixture(
  report : @fault.FaultCampaignReport,
) -> @trace.TraceLog {
  let log = @trace.TraceLog::new()
  let mut event_id = 1
  for case in report.cases {
    if case.triggered {
      let ns = Int64::from_int(event_id) * 100L
      log.append(
        @trace.TraceEvent::make(
          event_id~,
          parent_id=None,
          vtime=@core.VTime::from_ns(ns),
          clock_domain="sim",
          raw_ns=ns,
          node_id="buggify-swarm",
          medium_id=report.campaign_id,
          channel_id=None,
          direction=@trace.Fault,
          payload_digest=Some(case.fault_kind_code),
          rng_step=case.seed,
          seed=case.seed,
          backend=@core.SimNative,
          label="buggify." + case.point_id,
        ),
      )
      event_id += 1
    }
  }
  log
}
