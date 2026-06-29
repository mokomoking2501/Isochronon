///|
/// Fault package for M4-FAULT-RESOURCE.

///|
pub fn package_id() -> String {
  "lockwire/fault"
}

///|
pub(all) enum FaultKind {
  Delay(@core.Duration)
  Drop
  Corrupt(offset~ : Int, value~ : Byte)
  Duplicate
  Reorder
} derive(Eq, Debug)

///|
pub fn FaultKind::label(self : FaultKind) -> String {
  match self {
    Delay(_) => "delay"
    Drop => "drop"
    Corrupt(..) => "corrupt"
    Duplicate => "dup"
    Reorder => "reorder"
  }
}

///|
pub fn FaultKind::code(self : FaultKind) -> Int {
  match self {
    Delay(_) => 1
    Drop => 2
    Corrupt(..) => 3
    Duplicate => 4
    Reorder => 5
  }
}

///|
pub(all) enum FaultSchedule {
  Always
  Once
  CountDown(Int)
  AfterStep(Int)
  AtStep(Int)
} derive(Eq, Debug)

///|
pub(all) struct FaultRule {
  kind : FaultKind
  schedule : FaultSchedule
  mut fired_count : Int
} derive(Eq, Debug)

///|
pub fn FaultRule::new(kind : FaultKind, schedule : FaultSchedule) -> FaultRule {
  { kind, schedule, fired_count: 0 }
}

///|
pub fn FaultRule::should_fire(self : FaultRule, step : Int) -> Bool {
  let fires = match self.schedule {
    Always => true
    Once => self.fired_count == 0
    CountDown(n) => self.fired_count < n
    AfterStep(n) => step >= n
    AtStep(n) => step == n && self.fired_count == 0
  }
  if fires {
    self.fired_count += 1
  }
  fires
}

///|
pub(all) struct FaultHit {
  seed : Int
  step : Int
  kind : FaultKind
  label : String
} derive(Eq, Debug)

///|
pub fn FaultHit::to_trace_event(
  self : FaultHit,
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
    rng_step=self.step,
    seed=self.seed,
    backend~,
    label=self.label,
  )
}

///|
pub(all) enum TopologyFaultKind {
  Partition
  Heal
} derive(Eq, Debug)

///|
pub fn TopologyFaultKind::label(self : TopologyFaultKind) -> String {
  match self {
    Partition => "partition"
    Heal => "heal"
  }
}

///|
pub fn TopologyFaultKind::code(self : TopologyFaultKind) -> Int {
  match self {
    Partition => 101
    Heal => 102
  }
}

///|
pub(all) struct TopologyFaultHit {
  seed : Int
  step : Int
  kind : TopologyFaultKind
  label : String
} derive(Eq, Debug)

///|
pub fn TopologyFaultHit::make(
  seed~ : Int,
  step~ : Int,
  kind~ : TopologyFaultKind,
) -> TopologyFaultHit {
  { seed, step, kind, label: "fabric." + kind.label() }
}

///|
pub fn TopologyFaultHit::to_trace_event(
  self : TopologyFaultHit,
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
    direction=topology_fault_direction(self.kind),
    payload_digest=Some(self.kind.code()),
    rng_step=self.step,
    seed=self.seed,
    backend~,
    label=self.label,
  )
}

///|
fn topology_fault_direction(kind : TopologyFaultKind) -> @trace.TraceDirection {
  match kind {
    Partition => @trace.Fault
    Heal => @trace.Meta
  }
}

///|
pub(all) struct FaultOutcome {
  hit : FaultHit?
  frames : Array[Bytes]
  delayed_by : @core.Duration?
  dropped : Bool
} derive(Eq, Debug)

///|
pub fn FaultOutcome::is_faulted(self : FaultOutcome) -> Bool {
  self.hit is Some(_)
}

///|
pub(all) struct FaultReport {
  seed : Int
  total_steps : Int
  hits : Array[FaultHit]
} derive(Eq, Debug)

///|
pub struct FaultPlan {
  priv seed : Int
  priv rules : Array[FaultRule]
  priv hits : Array[FaultHit]
  priv mut step : Int
}

///|
pub fn FaultPlan::new(seed~ : Int) -> FaultPlan {
  { seed, rules: [], hits: [], step: 0 }
}

///|
pub fn FaultPlan::from_seed(seed~ : Int) -> FaultPlan {
  let plan = FaultPlan::new(seed~)
  let target = (if seed < 0 { -seed } else { seed }) % 5
  plan.add_rule(
    FaultRule::new(Delay(@core.Duration::from_ns(1L)), AtStep(target)),
  )
  plan
}

///|
pub fn FaultPlan::add_rule(self : FaultPlan, rule : FaultRule) -> Unit {
  self.rules.push(rule)
}

///|
pub fn FaultPlan::step(self : FaultPlan) -> Int {
  self.step
}

///|
pub fn FaultPlan::hit_count(self : FaultPlan) -> Int {
  self.hits.length()
}

///|
pub fn FaultPlan::report(self : FaultPlan) -> FaultReport {
  { seed: self.seed, total_steps: self.step, hits: self.hits.copy() }
}

///|
pub fn FaultPlan::apply(self : FaultPlan, payload : Bytes) -> FaultOutcome {
  let kind = self.next_kind()
  let outcome = match kind {
    None => forward([payload])
    Some(Delay(duration)) =>
      faulted(
        self.record_hit(Delay(duration)),
        [payload],
        Some(duration),
        false,
      )
    Some(Drop) => faulted(self.record_hit(Drop), [], None, true)
    Some(Corrupt(offset~, value~)) => {
      let hit = self.record_hit(Corrupt(offset~, value~))
      faulted(hit, [corrupt_payload(payload, offset, value)], None, false)
    }
    Some(Duplicate) =>
      faulted(self.record_hit(Duplicate), [payload, payload], None, false)
    Some(Reorder) => faulted(self.record_hit(Reorder), [payload], None, false)
  }
  self.step += 1
  outcome
}

///|
pub fn FaultPlan::apply_pair(
  self : FaultPlan,
  first : Bytes,
  second : Bytes,
) -> FaultOutcome {
  let kind = self.next_kind()
  let outcome = match kind {
    Some(Reorder) =>
      faulted(self.record_hit(Reorder), [second, first], None, false)
    Some(Drop) => faulted(self.record_hit(Drop), [second], None, true)
    Some(Delay(duration)) =>
      faulted(
        self.record_hit(Delay(duration)),
        [first, second],
        Some(duration),
        false,
      )
    Some(Corrupt(offset~, value~)) => {
      let hit = self.record_hit(Corrupt(offset~, value~))
      faulted(hit, [corrupt_payload(first, offset, value), second], None, false)
    }
    Some(Duplicate) =>
      faulted(self.record_hit(Duplicate), [first, first, second], None, false)
    None => forward([first, second])
  }
  self.step += 1
  outcome
}

///|
fn FaultPlan::next_kind(self : FaultPlan) -> FaultKind? {
  for rule in self.rules {
    if rule.should_fire(self.step) {
      return Some(rule.kind)
    }
  }
  None
}

///|
fn FaultPlan::record_hit(self : FaultPlan, kind : FaultKind) -> FaultHit {
  let hit : FaultHit = {
    seed: self.seed,
    step: self.step,
    kind,
    label: kind.label(),
  }
  self.hits.push(hit)
  hit
}

///|
fn forward(frames : Array[Bytes]) -> FaultOutcome {
  { hit: None, frames, delayed_by: None, dropped: false }
}

///|
fn faulted(
  hit : FaultHit,
  frames : Array[Bytes],
  delayed_by : @core.Duration?,
  dropped : Bool,
) -> FaultOutcome {
  { hit: Some(hit), frames, delayed_by, dropped }
}

///|
fn corrupt_payload(payload : Bytes, offset : Int, value : Byte) -> Bytes {
  if offset < 0 || offset >= payload.length() {
    return payload
  }
  let buf = FixedArray::make(payload.length(), b'\x00')
  for i in 0..<payload.length() {
    buf[i] = payload[i]
  }
  buf[offset] = value
  Bytes::from_array(buf)
}
