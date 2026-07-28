///|
/// Protocol-neutral deterministic Fabric load-profile mechanism.

///|
pub(all) enum FabricLoadClass {
  RealtimeCyclicLoad
  BackgroundBestEffortLoad
  AcyclicLoad
  PlaceholderLoad
} derive(Eq, Debug)

///|
pub fn FabricLoadClass::label(self : FabricLoadClass) -> String {
  match self {
    RealtimeCyclicLoad => "realtime-cyclic"
    BackgroundBestEffortLoad => "background-best-effort"
    AcyclicLoad => "acyclic"
    PlaceholderLoad => "placeholder"
  }
}

///|
pub(all) struct FabricBackgroundFlow {
  flow_id : Int
  source : @core.EndpointId
  target : @core.EndpointId
  label : String
  frame_size_octets : Int
  period_ns : Int64
  load_class : FabricLoadClass
} derive(Eq, Debug)

///|
pub fn FabricBackgroundFlow::is_realtime(self : FabricBackgroundFlow) -> Bool {
  self.load_class == RealtimeCyclicLoad
}

///|
pub fn FabricBackgroundFlow::is_background(self : FabricBackgroundFlow) -> Bool {
  self.load_class == BackgroundBestEffortLoad || self.load_class == AcyclicLoad
}

///|
pub(all) struct FabricLoadProfile {
  name : String
  flows : Array[FabricBackgroundFlow]
  load_semantics : String
  complete_switched_fabric : Bool
  live_measurement_evidence : Bool
} derive(Eq, Debug)

///|
pub fn FabricLoadProfile::background_load_enabled(
  self : FabricLoadProfile,
) -> Bool {
  self.flows.any(fn(flow) { flow.is_background() })
}

///|
pub fn FabricLoadProfile::declared_fixture_octets(
  self : FabricLoadProfile,
) -> Int {
  let mut total = 0
  for flow in self.flows {
    total += flow.frame_size_octets
  }
  total
}

///|
pub(all) struct FabricLoadProfileRun {
  seed : Int
  profile : FabricLoadProfile
  fabric_event_count : Int
  realtime_event_count : Int
  background_event_count : Int
  placeholder_event_count : Int
  trace : @trace.TraceLog
  digest : @core.SimDigest
} derive(Debug)

///|
pub fn FabricLoadProfileRun::passes(self : FabricLoadProfileRun) -> Bool {
  self.profile.background_load_enabled() &&
  self.fabric_event_count > 0 &&
  self.realtime_event_count >= 2 &&
  self.background_event_count >= 1 &&
  self.trace.len() ==
  self.fabric_event_count +
  self.realtime_event_count +
  self.background_event_count +
  self.placeholder_event_count &&
  !self.profile.complete_switched_fabric &&
  !self.profile.live_measurement_evidence
}

///|
pub(all) struct FabricLoadTraceReport {
  trace_event_count : Int
  replay_count : Int
  same_seed_stable : Bool
  digest : @core.SimDigest
  realtime_event_count : Int
  background_event_count : Int
  placeholder_event_count : Int
  complete_switched_fabric : Bool
  live_measurement_evidence : Bool
} derive(Eq, Debug)

///|
pub fn FabricLoadTraceReport::passes_offline_boundary(
  self : FabricLoadTraceReport,
) -> Bool {
  self.trace_event_count > 0 &&
  self.replay_count == self.trace_event_count &&
  self.same_seed_stable &&
  self.realtime_event_count >= 2 &&
  self.background_event_count >= 1 &&
  !self.complete_switched_fabric &&
  !self.live_measurement_evidence
}

///|
pub fn run_fabric_load_profile(
  profile : FabricLoadProfile,
  seed? : Int = 601,
) -> FabricLoadProfileRun {
  let baseline = run_fabric_partition_heal(seed~)
  let log = @trace.TraceLog::new()
  let mut event_id = 1
  let mut realtime_event_count = 0
  let mut background_event_count = 0
  let mut placeholder_event_count = 0
  for event in baseline.trace.events {
    append_baseline_fabric_event(log, event, event_id~, seed~)
    event_id += 1
  }
  for flow in profile.flows {
    match flow.load_class {
      RealtimeCyclicLoad => {
        append_load_flow_event(log, event_id~, flow, @trace.Tx, seed~)
        event_id += 1
        append_load_flow_event(log, event_id~, flow, @trace.Rx, seed~)
        event_id += 1
        realtime_event_count += 2
      }
      BackgroundBestEffortLoad | AcyclicLoad => {
        append_load_flow_event(log, event_id~, flow, @trace.Probe, seed~)
        event_id += 1
        background_event_count += 1
      }
      PlaceholderLoad => {
        append_load_flow_event(log, event_id~, flow, @trace.Probe, seed~)
        event_id += 1
        placeholder_event_count += 1
      }
    }
  }
  {
    seed,
    profile,
    fabric_event_count: baseline.trace.len(),
    realtime_event_count,
    background_event_count,
    placeholder_event_count,
    trace: log,
    digest: log.portable_digest(seed~),
  }
}

///|
pub fn fabric_load_trace_fixture(
  profile : FabricLoadProfile,
  seed? : Int = 601,
) -> @trace.TraceLog {
  run_fabric_load_profile(profile, seed~).trace
}

///|
pub fn fabric_load_profile_report(
  profile : FabricLoadProfile,
  seed? : Int = 601,
) -> FabricLoadTraceReport {
  let run = run_fabric_load_profile(profile, seed~)
  let same_seed = run.digest == run_fabric_load_profile(profile, seed~).digest
  {
    trace_event_count: run.trace.len(),
    replay_count: replay_count(run.trace),
    same_seed_stable: same_seed,
    digest: run.digest,
    realtime_event_count: run.realtime_event_count,
    background_event_count: run.background_event_count,
    placeholder_event_count: run.placeholder_event_count,
    complete_switched_fabric: run.profile.complete_switched_fabric,
    live_measurement_evidence: run.profile.live_measurement_evidence,
  }
}

///|
fn append_baseline_fabric_event(
  log : @trace.TraceLog,
  event : @trace.TraceEvent,
  event_id~ : Int,
  seed~ : Int,
) -> Unit {
  let direction = match event.direction {
    @trace.Fault => @trace.Probe
    other => other
  }
  log.append(
    @trace.TraceEvent::make(
      event_id~,
      parent_id=event.parent_id,
      vtime=event.vtime,
      clock_domain="sim",
      raw_ns=event.raw_ns,
      node_id="fabric",
      medium_id="fabric-load",
      channel_id=event.channel_id,
      direction~,
      payload_digest=event.payload_digest,
      rng_step=event_id,
      seed~,
      backend=@core.SimNative,
      label="fabric.load.baseline." + event.label,
    ),
  )
}

///|
fn append_load_flow_event(
  log : @trace.TraceLog,
  event_id~ : Int,
  flow : FabricBackgroundFlow,
  direction : @trace.TraceDirection,
  seed~ : Int,
) -> Unit {
  let time_ns = 200L + Int64::from_int(event_id) * 10L
  log.append(
    @trace.TraceEvent::make(
      event_id~,
      parent_id=None,
      vtime=@core.VTime::from_ns(time_ns),
      clock_domain="sim",
      raw_ns=time_ns,
      node_id="fabric-load",
      medium_id="fabric-load",
      channel_id=Some(@core.ChannelId(flow.flow_id)),
      direction~,
      payload_digest=Some(
        flow.frame_size_octets + flow.load_class.code() * 1000,
      ),
      rng_step=event_id,
      seed~,
      backend=@core.SimNative,
      label="fabric.load." + flow.label + "." + direction.label(),
    ),
  )
}

///|
fn FabricLoadClass::code(self : FabricLoadClass) -> Int {
  match self {
    RealtimeCyclicLoad => 1
    BackgroundBestEffortLoad => 2
    AcyclicLoad => 3
    PlaceholderLoad => 4
  }
}

///|
fn replay_count(log : @trace.TraceLog) -> Int {
  let replay = @trace.Replay::from_log(log)
  let mut count = 0
  while !replay.is_exhausted() {
    ignore(replay.next_event())
    count += 1
  }
  count
}
