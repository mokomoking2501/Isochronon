///|
/// Offline switched-fabric queue/capacity/load model for L3F.

///|
pub(all) enum SwitchedFabricQueueDiscipline {
  FifoQueue
  StrictPriorityQueue
} derive(Eq, Debug)

///|
pub fn SwitchedFabricQueueDiscipline::label(
  self : SwitchedFabricQueueDiscipline,
) -> String {
  match self {
    FifoQueue => "fifo"
    StrictPriorityQueue => "strict-priority"
  }
}

///|
pub(all) struct SwitchedFabricPort {
  port_id : @core.PortId
  endpoint : @core.EndpointId
  name : String
  capacity_octets_per_tick : Int
  queue_limit_octets : Int
  base_delay : @core.Duration
} derive(Eq, Debug)

///|
pub fn SwitchedFabricPort::new(
  port_id~ : @core.PortId,
  endpoint~ : @core.EndpointId,
  name~ : String,
  capacity_octets_per_tick~ : Int,
  queue_limit_octets~ : Int,
  base_delay~ : @core.Duration,
) -> SwitchedFabricPort {
  {
    port_id,
    endpoint,
    name,
    capacity_octets_per_tick,
    queue_limit_octets,
    base_delay,
  }
}

///|
pub(all) struct SwitchedFabricTrafficFlow {
  flow_id : Int
  source : @core.EndpointId
  target : @core.EndpointId
  label : String
  priority : Int
  frame_size_octets : Int
  start_ns : Int64
  period_ns : Int64
  burst_count : Int
  background : Bool
} derive(Eq, Debug)

///|
pub fn SwitchedFabricTrafficFlow::is_background(
  self : SwitchedFabricTrafficFlow,
) -> Bool {
  self.background
}

///|
pub(all) struct SwitchedFabricOfflineProfile {
  name : String
  queue_discipline : SwitchedFabricQueueDiscipline
  ports : Array[SwitchedFabricPort]
  flows : Array[SwitchedFabricTrafficFlow]
  reorder_window_ns : Int64
  complete_switched_fabric : Bool
  live_io_evidence : Bool
  real_netload_evidence : Bool
} derive(Eq, Debug)

///|
pub fn SwitchedFabricOfflineProfile::background_flow_count(
  self : SwitchedFabricOfflineProfile,
) -> Int {
  let mut count = 0
  for flow in self.flows {
    if flow.is_background() {
      count += 1
    }
  }
  count
}

///|
pub(all) struct SwitchedFabricFrameRecord {
  record_id : Int
  flow_id : Int
  flow_label : String
  source : @core.EndpointId
  target : @core.EndpointId
  output_port : @core.PortId
  priority : Int
  frame_size_octets : Int
  enqueue_time : @core.VTime
  depart_time : @core.VTime?
  arrive_time : @core.VTime?
  serialization_delay : @core.Duration
  queue_occupancy_before : Int
  queue_occupancy_after : Int
  jitter_ns : Int64
  dropped : Bool
  reordered : Bool
  background : Bool
} derive(Eq, Debug)

///|
pub(all) struct SwitchedFabricOfflineRun {
  seed : Int
  profile : SwitchedFabricOfflineProfile
  frames : Array[SwitchedFabricFrameRecord]
  trace : @trace.TraceLog
  digest : @core.SimDigest
  replay_count : Int
  delivered_count : Int
  dropped_count : Int
  reordered_count : Int
  jittered_count : Int
  background_frame_count : Int
  total_payload_octets : Int
  total_background_octets : Int
  netload_octets : Int
  max_queue_occupancy_octets : Int
} derive(Debug)

///|
pub fn SwitchedFabricOfflineRun::passes(
  self : SwitchedFabricOfflineRun,
) -> Bool {
  self.profile.complete_switched_fabric &&
  !self.profile.live_io_evidence &&
  !self.profile.real_netload_evidence &&
  self.frames.length() >= 5 &&
  self.delivered_count > 0 &&
  self.dropped_count > 0 &&
  self.reordered_count > 0 &&
  self.jittered_count > 0 &&
  self.background_frame_count > 0 &&
  self.netload_octets ==
  self.total_payload_octets + self.total_background_octets &&
  self.max_queue_occupancy_octets > 0 &&
  self.trace.len() > self.frames.length() &&
  self.replay_count == self.trace.len()
}

///|
pub(all) struct SwitchedFabricOfflineReport {
  profile_name : String
  seed : Int
  queue_discipline : SwitchedFabricQueueDiscipline
  trace_event_count : Int
  replay_count : Int
  same_seed_stable : Bool
  digest : @core.SimDigest
  delivered_count : Int
  dropped_count : Int
  reordered_count : Int
  jittered_count : Int
  background_frame_count : Int
  netload_octets : Int
  max_queue_occupancy_octets : Int
  complete_switched_fabric : Bool
  live_io_evidence : Bool
  real_netload_evidence : Bool
} derive(Eq, Debug)

///|
pub fn SwitchedFabricOfflineReport::passes(
  self : SwitchedFabricOfflineReport,
) -> Bool {
  self.trace_event_count > 0 &&
  self.replay_count == self.trace_event_count &&
  self.same_seed_stable &&
  self.delivered_count > 0 &&
  self.dropped_count > 0 &&
  self.reordered_count > 0 &&
  self.jittered_count > 0 &&
  self.background_frame_count > 0 &&
  self.netload_octets > 0 &&
  self.max_queue_occupancy_octets > 0 &&
  self.complete_switched_fabric &&
  !self.live_io_evidence &&
  !self.real_netload_evidence
}

///|
pub fn switched_fabric_offline_profile(
  seed? : Int = 704,
) -> SwitchedFabricOfflineProfile {
  {
    name: "switched-fabric-offline-\{switched_normalized_seed(seed)}",
    queue_discipline: FifoQueue,
    ports: [
      SwitchedFabricPort::new(
        port_id=@core.PortId(1),
        endpoint=@core.EndpointId(1),
        name="controller",
        capacity_octets_per_tick=96,
        queue_limit_octets=512,
        base_delay=@core.Duration::from_ns(5L),
      ),
      SwitchedFabricPort::new(
        port_id=@core.PortId(2),
        endpoint=@core.EndpointId(2),
        name="drive-a",
        capacity_octets_per_tick=64,
        queue_limit_octets=256,
        base_delay=@core.Duration::from_ns(8L),
      ),
      SwitchedFabricPort::new(
        port_id=@core.PortId(3),
        endpoint=@core.EndpointId(3),
        name="drive-b",
        capacity_octets_per_tick=64,
        queue_limit_octets=256,
        base_delay=@core.Duration::from_ns(8L),
      ),
    ],
    flows: [
      {
        flow_id: 2,
        source: @core.EndpointId(3),
        target: @core.EndpointId(1),
        label: "background.diagnostic.burst",
        priority: 4,
        frame_size_octets: 192,
        start_ns: 55L,
        period_ns: 90L,
        burst_count: 2,
        background: true,
      },
      {
        flow_id: 1,
        source: @core.EndpointId(1),
        target: @core.EndpointId(2),
        label: "cyclic.control",
        priority: 1,
        frame_size_octets: 80,
        start_ns: 10L,
        period_ns: 20L,
        burst_count: 3,
        background: false,
      },
      {
        flow_id: 3,
        source: @core.EndpointId(2),
        target: @core.EndpointId(1),
        label: "acyclic.record",
        priority: 3,
        frame_size_octets: 144,
        start_ns: 70L,
        period_ns: 0L,
        burst_count: 1,
        background: true,
      },
      {
        flow_id: 4,
        source: @core.EndpointId(1),
        target: @core.EndpointId(3),
        label: "oversize.queue-drop",
        priority: 2,
        frame_size_octets: 384,
        start_ns: 12L,
        period_ns: 0L,
        burst_count: 1,
        background: false,
      },
    ],
    reorder_window_ns: 12L,
    complete_switched_fabric: true,
    live_io_evidence: false,
    real_netload_evidence: false,
  }
}

///|
pub fn run_switched_fabric_offline(
  seed? : Int = 704,
) -> SwitchedFabricOfflineRun {
  let profile = switched_fabric_offline_profile(seed~)
  let frames : Array[SwitchedFabricFrameRecord] = []
  let trace = @trace.TraceLog::new()
  let queue_end_by_port : Array[Int64] = []
  let queue_occupancy_by_port : Array[Int] = []
  for _port in profile.ports {
    queue_end_by_port.push(0L)
    queue_occupancy_by_port.push(0)
  }
  let mut record_id = 1
  let mut event_id = 1
  let mut delivered_count = 0
  let mut dropped_count = 0
  let mut reordered_count = 0
  let mut jittered_count = 0
  let mut background_frame_count = 0
  let mut total_payload_octets = 0
  let mut total_background_octets = 0
  let mut max_queue_occupancy_octets = 0
  let mut last_arrive_ns = 0L
  for flow in profile.flows {
    let bursts = if flow.burst_count <= 0 { 1 } else { flow.burst_count }
    for burst in 0..<bursts {
      let port_index = find_switched_port_index(profile, flow.target)
      let port = profile.ports[port_index]
      let enqueue_ns = flow.start_ns + flow.period_ns * Int64::from_int(burst)
      let jitter_ns = switched_jitter_ns(seed, flow.flow_id, burst)
      let queue_before = if queue_end_by_port[port_index] > enqueue_ns {
        queue_occupancy_by_port[port_index]
      } else {
        0
      }
      let dropped = queue_before + flow.frame_size_octets >
        port.queue_limit_octets
      let serialization = serialization_delay(
        flow.frame_size_octets,
        port.capacity_octets_per_tick,
      )
      let depart_ns = if dropped {
        0L
      } else {
        max_i64(enqueue_ns, queue_end_by_port[port_index]) + serialization.ns()
      }
      let arrive_ns = if dropped {
        0L
      } else {
        depart_ns + port.base_delay.ns() + jitter_ns
      }
      let reordered = !dropped &&
        last_arrive_ns > 0L &&
        arrive_ns + profile.reorder_window_ns < last_arrive_ns
      let queue_after = if dropped {
        queue_before
      } else {
        min_int(port.queue_limit_octets, queue_before + flow.frame_size_octets)
      }
      let record : SwitchedFabricFrameRecord = {
        record_id,
        flow_id: flow.flow_id,
        flow_label: flow.label,
        source: flow.source,
        target: flow.target,
        output_port: port.port_id,
        priority: flow.priority,
        frame_size_octets: flow.frame_size_octets,
        enqueue_time: @core.VTime::from_ns(enqueue_ns),
        depart_time: if dropped {
          None
        } else {
          Some(@core.VTime::from_ns(depart_ns))
        },
        arrive_time: if dropped {
          None
        } else {
          Some(@core.VTime::from_ns(arrive_ns))
        },
        serialization_delay: serialization,
        queue_occupancy_before: queue_before,
        queue_occupancy_after: queue_after,
        jitter_ns,
        dropped,
        reordered,
        background: flow.background,
      }
      frames.push(record)
      event_id = append_switched_frame_trace(trace, record, seed~, event_id~)
      if dropped {
        dropped_count += 1
      } else {
        delivered_count += 1
        queue_end_by_port[port_index] = depart_ns
        queue_occupancy_by_port[port_index] = flow.frame_size_octets
        last_arrive_ns = arrive_ns
      }
      if reordered {
        reordered_count += 1
      }
      if jitter_ns > 0L {
        jittered_count += 1
      }
      if flow.background {
        background_frame_count += 1
        total_background_octets += flow.frame_size_octets
      } else {
        total_payload_octets += flow.frame_size_octets
      }
      if queue_after > max_queue_occupancy_octets {
        max_queue_occupancy_octets = queue_after
      }
      record_id += 1
    }
  }
  append_switched_netload_trace(
    trace,
    event_id~,
    seed~,
    total_payload_octets~,
    total_background_octets~,
    max_queue_occupancy_octets~,
  )
  let digest = trace.portable_digest(seed~)
  {
    seed,
    profile,
    frames,
    trace,
    digest,
    replay_count: switched_replay_count(trace),
    delivered_count,
    dropped_count,
    reordered_count,
    jittered_count,
    background_frame_count,
    total_payload_octets,
    total_background_octets,
    netload_octets: total_payload_octets + total_background_octets,
    max_queue_occupancy_octets,
  }
}

///|
pub fn switched_fabric_offline_report(
  seed? : Int = 704,
) -> SwitchedFabricOfflineReport {
  let run = run_switched_fabric_offline(seed~)
  let same_seed = run.digest == run_switched_fabric_offline(seed~).digest
  {
    profile_name: run.profile.name,
    seed,
    queue_discipline: run.profile.queue_discipline,
    trace_event_count: run.trace.len(),
    replay_count: run.replay_count,
    same_seed_stable: same_seed,
    digest: run.digest,
    delivered_count: run.delivered_count,
    dropped_count: run.dropped_count,
    reordered_count: run.reordered_count,
    jittered_count: run.jittered_count,
    background_frame_count: run.background_frame_count,
    netload_octets: run.netload_octets,
    max_queue_occupancy_octets: run.max_queue_occupancy_octets,
    complete_switched_fabric: run.profile.complete_switched_fabric,
    live_io_evidence: run.profile.live_io_evidence,
    real_netload_evidence: run.profile.real_netload_evidence,
  }
}

///|
pub fn SwitchedFabricOfflineRun::timeline_text(
  self : SwitchedFabricOfflineRun,
) -> String {
  let buf = StringBuilder::new()
  buf.write_string("fabric=switched-offline|seed=")
  buf.write_string(self.seed.to_string())
  buf.write_string("|queue=")
  buf.write_string(self.profile.queue_discipline.label())
  buf.write_string("|frames=")
  buf.write_string(self.frames.length().to_string())
  buf.write_string("|delivered=")
  buf.write_string(self.delivered_count.to_string())
  buf.write_string("|dropped=")
  buf.write_string(self.dropped_count.to_string())
  buf.write_string("|reordered=")
  buf.write_string(self.reordered_count.to_string())
  buf.write_string("|netload_octets=")
  buf.write_string(self.netload_octets.to_string())
  for frame in self.frames {
    buf.write_char('\n')
    buf.write_string("frame=")
    buf.write_string(frame.record_id.to_string())
    buf.write_string("|flow=")
    buf.write_string(frame.flow_label)
    buf.write_string("|port=")
    buf.write_string(frame.output_port_text())
    buf.write_string("|enqueue_ns=")
    buf.write_string(frame.enqueue_time.ns().to_string())
    buf.write_string("|queue_before=")
    buf.write_string(frame.queue_occupancy_before.to_string())
    buf.write_string("|dropped=")
    buf.write_string(frame.dropped.to_string())
    buf.write_string("|reordered=")
    buf.write_string(frame.reordered.to_string())
  }
  buf.to_string()
}

///|
fn SwitchedFabricFrameRecord::output_port_text(
  self : SwitchedFabricFrameRecord,
) -> String {
  match self.output_port {
    @core.PortId(value) => value.to_string()
  }
}

///|
fn append_switched_frame_trace(
  trace : @trace.TraceLog,
  frame : SwitchedFabricFrameRecord,
  seed~ : Int,
  event_id~ : Int,
) -> Int {
  let mut next = event_id
  trace.append(
    switched_trace_event(
      event_id=next,
      parent_id=None,
      vtime=frame.enqueue_time,
      direction=@trace.Tx,
      payload_digest=Some(frame.frame_size_octets),
      seed~,
      label="fabric.switched.tx." + frame.flow_label,
    ),
  )
  next += 1
  trace.append(
    switched_trace_event(
      event_id=next,
      parent_id=Some(frame.record_id),
      vtime=frame.enqueue_time,
      direction=@trace.Resource,
      payload_digest=Some(frame.queue_occupancy_after),
      seed~,
      label="fabric.switched.queue." + frame.flow_label,
    ),
  )
  next += 1
  if frame.dropped {
    trace.append(
      switched_trace_event(
        event_id=next,
        parent_id=Some(frame.record_id),
        vtime=frame.enqueue_time,
        direction=@trace.Fault,
        payload_digest=Some(frame.queue_occupancy_after),
        seed~,
        label="fabric.switched.drop.queue",
      ),
    )
    next += 1
  } else {
    guard frame.arrive_time is Some(arrive) else { return next }
    trace.append(
      switched_trace_event(
        event_id=next,
        parent_id=Some(frame.record_id),
        vtime=arrive,
        direction=@trace.Rx,
        payload_digest=Some(frame.frame_size_octets),
        seed~,
        label="fabric.switched.rx." + frame.flow_label,
      ),
    )
    next += 1
    if frame.reordered {
      trace.append(
        switched_trace_event(
          event_id=next,
          parent_id=Some(frame.record_id),
          vtime=arrive,
          direction=@trace.Probe,
          payload_digest=Some(frame.priority),
          seed~,
          label="fabric.switched.reorder",
        ),
      )
      next += 1
    }
  }
  next
}

///|
fn append_switched_netload_trace(
  trace : @trace.TraceLog,
  event_id~ : Int,
  seed~ : Int,
  total_payload_octets~ : Int,
  total_background_octets~ : Int,
  max_queue_occupancy_octets~ : Int,
) -> Unit {
  trace.append(
    switched_trace_event(
      event_id~,
      parent_id=None,
      vtime=@core.VTime::from_ns(999L),
      direction=@trace.Probe,
      payload_digest=Some(
        total_payload_octets +
        total_background_octets +
        max_queue_occupancy_octets,
      ),
      seed~,
      label="fabric.switched.netload.accounting",
    ),
  )
}

///|
fn switched_trace_event(
  event_id~ : Int,
  parent_id~ : Int?,
  vtime~ : @core.VTime,
  direction~ : @trace.TraceDirection,
  payload_digest~ : Int?,
  seed~ : Int,
  label~ : String,
) -> @trace.TraceEvent {
  @trace.TraceEvent::make(
    event_id~,
    parent_id~,
    vtime~,
    clock_domain="sim",
    raw_ns=vtime.ns(),
    node_id="switched-fabric",
    medium_id="switched-fabric-offline",
    channel_id=Some(@core.ChannelId(event_id)),
    direction~,
    payload_digest~,
    rng_step=event_id,
    seed~,
    backend=@core.SimNative,
    label~,
  )
}

///|
fn find_switched_port_index(
  profile : SwitchedFabricOfflineProfile,
  endpoint : @core.EndpointId,
) -> Int {
  for index, port in profile.ports {
    if port.endpoint == endpoint {
      return index
    }
  }
  0
}

///|
fn serialization_delay(
  frame_size_octets : Int,
  capacity_octets_per_tick : Int,
) -> @core.Duration {
  let capacity = if capacity_octets_per_tick <= 0 {
    1
  } else {
    capacity_octets_per_tick
  }
  let ticks = (frame_size_octets + capacity - 1) / capacity
  @core.Duration::from_ns(Int64::from_int(ticks))
}

///|
fn switched_jitter_ns(seed : Int, flow_id : Int, burst : Int) -> Int64 {
  let value = switched_normalized_seed(seed + flow_id * 17 + burst * 31) % 5
  Int64::from_int(value * 3)
}

///|
fn switched_replay_count(trace : @trace.TraceLog) -> Int {
  let replay = @trace.Replay::from_log(trace)
  let mut count = 0
  while !replay.is_exhausted() {
    ignore(replay.next_event())
    count += 1
  }
  count
}

///|
fn switched_normalized_seed(seed : Int) -> Int {
  if seed < 0 {
    -seed
  } else {
    seed
  }
}

///|
fn max_i64(left : Int64, right : Int64) -> Int64 {
  if left >= right {
    left
  } else {
    right
  }
}

///|
fn min_int(left : Int, right : Int) -> Int {
  if left <= right {
    left
  } else {
    right
  }
}
