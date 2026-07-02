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
pub(all) struct BuggifyGate {
  point_id : String
  threshold_per_mille : Int
  fault_kind : FaultKind
} derive(Eq, Debug)

///|
pub fn BuggifyGate::make(
  point_id~ : String,
  threshold_per_mille~ : Int,
  fault_kind~ : FaultKind,
) -> BuggifyGate {
  { point_id, threshold_per_mille, fault_kind }
}

///|
pub fn BuggifyGate::should_trigger(self : BuggifyGate, seed : Int) -> Bool {
  gate_score(seed, self.point_id) < clamp_per_mille(self.threshold_per_mille)
}

///|
pub(all) struct SwarmSeedPool {
  id : String
  seeds : Array[Int]
} derive(Eq, Debug)

///|
pub fn SwarmSeedPool::make(id~ : String, seeds~ : Array[Int]) -> SwarmSeedPool {
  { id, seeds }
}

///|
pub fn default_swarm_seed_pool() -> SwarmSeedPool {
  SwarmSeedPool::make(id="lockwire.l4a.default", seeds=[7, 11, 23, 31, 42])
}

///|
pub fn default_buggify_gates() -> Array[BuggifyGate] {
  [
    BuggifyGate::make(
      point_id="retry.cleanup.delay",
      threshold_per_mille=650,
      fault_kind=Delay(@core.Duration::from_ns(2L)),
    ),
    BuggifyGate::make(
      point_id="rx.drop.boundary",
      threshold_per_mille=450,
      fault_kind=Drop,
    ),
    BuggifyGate::make(
      point_id="payload.corrupt.branch",
      threshold_per_mille=350,
      fault_kind=Corrupt(offset=0, value=b'!'),
    ),
  ]
}

///|
pub(all) struct FaultCampaignCase {
  seed : Int
  point_id : String
  fault_kind_label : String
  fault_kind_code : Int
  triggered : Bool
  fault_hit_count : Int
  digest : @core.SimDigest
  failed : Bool
  failure_summary : String
} derive(Eq, Debug)

///|
pub(all) struct FaultCampaignReport {
  campaign_id : String
  seed_pool_id : String
  seed_count : Int
  gate_count : Int
  cases : Array[FaultCampaignCase]
  triggered_case_count : Int
  fault_hit_count : Int
  failure_count : Int
  first_failure_seed : Int?
  first_failure_point_id : String
  first_failure_summary : String
  shrink_candidate_seed : Int?
  shrink_status : String
  digest : @core.SimDigest
  real_hot_path : Bool
} derive(Eq, Debug)

///|
pub fn FaultCampaignReport::passes(self : FaultCampaignReport) -> Bool {
  self.seed_count > 0 &&
  self.gate_count > 0 &&
  self.cases.length() == self.seed_count * self.gate_count &&
  self.triggered_case_count > 0 &&
  self.fault_hit_count == self.triggered_case_count &&
  self.failure_count > 0 &&
  self.first_failure_summary != "" &&
  self.shrink_status == "placeholder-first-failure-seed-not-minimized" &&
  !self.real_hot_path
}

///|
pub fn FaultCampaignReport::to_text(self : FaultCampaignReport) -> String {
  let buf = StringBuilder::new()
  buf.write_string("schema=lockwire.fault-campaign-report.v1\n")
  buf.write_string("campaign_id=" + self.campaign_id + "\n")
  buf.write_string("seed_pool_id=" + self.seed_pool_id + "\n")
  buf.write_string("seed_count=" + self.seed_count.to_string() + "\n")
  buf.write_string("gate_count=" + self.gate_count.to_string() + "\n")
  buf.write_string(
    "triggered_case_count=" + self.triggered_case_count.to_string() + "\n",
  )
  buf.write_string("fault_hit_count=" + self.fault_hit_count.to_string() + "\n")
  buf.write_string("failure_count=" + self.failure_count.to_string() + "\n")
  buf.write_string(
    "first_failure_seed=" + int_option_text(self.first_failure_seed) + "\n",
  )
  buf.write_string(
    "first_failure_point_id=" + self.first_failure_point_id + "\n",
  )
  buf.write_string("first_failure_summary=" + self.first_failure_summary + "\n")
  buf.write_string(
    "shrink_candidate_seed=" +
    int_option_text(self.shrink_candidate_seed) +
    "\n",
  )
  buf.write_string("shrink_status=" + self.shrink_status + "\n")
  buf.write_string(
    "digest_state=" + self.digest.state_digest.to_string() + "\n",
  )
  buf.write_string(
    "digest_events=" + self.digest.event_count.to_string() + "\n",
  )
  buf.write_string("real_hot_path=" + bool_text(self.real_hot_path) + "\n")
  for case in self.cases {
    buf.write_string("case=" + case.to_text_line() + "\n")
  }
  buf.to_string()
}

///|
pub fn run_buggify_swarm_seed_pool(
  seed_pool : SwarmSeedPool,
  gates : Array[BuggifyGate],
) -> FaultCampaignReport {
  let cases : Array[FaultCampaignCase] = []
  for seed in seed_pool.seeds {
    for gate in gates {
      cases.push(run_buggify_case(seed, gate))
    }
  }
  let mut digest = @core.SimDigest::empty(seed=seed_pool.seeds.length())
  digest = mix_string(digest, seed_pool.id)
  for case in cases {
    digest = mix_case(digest, case)
  }
  let first_failure = find_first_failure(cases)
  {
    campaign_id: seed_pool.id + ".buggify-swarm",
    seed_pool_id: seed_pool.id,
    seed_count: seed_pool.seeds.length(),
    gate_count: gates.length(),
    cases,
    triggered_case_count: count_triggered(cases),
    fault_hit_count: count_fault_hits(cases),
    failure_count: count_failures(cases),
    first_failure_seed: first_failure_seed(first_failure),
    first_failure_point_id: first_failure_point(first_failure),
    first_failure_summary: first_failure_summary(first_failure),
    shrink_candidate_seed: first_failure_seed(first_failure),
    shrink_status: "placeholder-first-failure-seed-not-minimized",
    digest,
    real_hot_path: false,
  }
}

///|
pub fn buggify_swarm_seed_pool_fixture() -> FaultCampaignReport {
  run_buggify_swarm_seed_pool(
    default_swarm_seed_pool(),
    default_buggify_gates(),
  )
}

///|
pub fn buggify_swarm_trace_fixture(
  report : FaultCampaignReport,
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

///|
fn run_buggify_case(seed : Int, gate : BuggifyGate) -> FaultCampaignCase {
  let triggered = gate.should_trigger(seed)
  let plan = FaultPlan::new(seed~)
  if triggered {
    plan.add_rule(FaultRule::new(gate.fault_kind, Once))
  }
  let outcome = plan.apply(case_payload(seed, gate.point_id))
  let report = plan.report()
  let failed = outcome.dropped
  let failure_summary = if failed {
    "seed=" +
    seed.to_string() +
    "|point=" +
    gate.point_id +
    "|kind=" +
    gate.fault_kind.label() +
    "|step=0"
  } else {
    ""
  }
  {
    seed,
    point_id: gate.point_id,
    fault_kind_label: gate.fault_kind.label(),
    fault_kind_code: gate.fault_kind.code(),
    triggered,
    fault_hit_count: report.hits.length(),
    digest: case_digest(seed, gate, outcome),
    failed,
    failure_summary,
  }
}

///|
fn case_payload(seed : Int, point_id : String) -> Bytes {
  Bytes::from_array([
    (abs_int(seed) % 251).to_byte(),
    (point_id.length() % 251).to_byte(),
    b'L',
    b'4',
    b'A',
  ])
}

///|
fn case_digest(
  seed : Int,
  gate : BuggifyGate,
  outcome : FaultOutcome,
) -> @core.SimDigest {
  let mut digest = @core.SimDigest::empty(seed~)
  digest = mix_string(digest, gate.point_id)
  digest = digest.mix(gate.fault_kind.code())
  digest = digest.mix(if gate.should_trigger(seed) { 1 } else { 0 })
  digest = digest.mix(if outcome.is_faulted() { 1 } else { 0 })
  digest = digest.mix(if outcome.dropped { 1 } else { 0 })
  digest = digest.mix(outcome.frames.length())
  for frame in outcome.frames {
    digest = mix_bytes(digest, frame)
  }
  digest
}

///|
fn mix_case(
  digest : @core.SimDigest,
  case : FaultCampaignCase,
) -> @core.SimDigest {
  let mut out = digest
  out = out.mix(case.seed)
  out = mix_string(out, case.point_id)
  out = mix_string(out, case.fault_kind_label)
  out = out.mix(case.fault_kind_code)
  out = out.mix(if case.triggered { 1 } else { 0 })
  out = out.mix(case.fault_hit_count)
  out = out.mix(if case.failed { 1 } else { 0 })
  out = mix_string(out, case.failure_summary)
  out = out.mix(case.digest.state_digest.to_int())
  out.mix(case.digest.event_count)
}

///|
fn mix_bytes(digest : @core.SimDigest, bytes : Bytes) -> @core.SimDigest {
  let mut out = digest.mix(bytes.length())
  for i in 0..<bytes.length() {
    out = out.mix(bytes[i].to_int())
  }
  out
}

///|
fn mix_string(digest : @core.SimDigest, value : String) -> @core.SimDigest {
  let mut out = digest.mix(value.length())
  for c in value {
    out = out.mix(c.to_int())
  }
  out
}

///|
fn gate_score(seed : Int, point_id : String) -> Int {
  let mut score = abs_int(seed) * 131 + point_id.length()
  for c in point_id {
    score = (score * 33 + c.to_int()) % 1000
  }
  score % 1000
}

///|
fn clamp_per_mille(value : Int) -> Int {
  if value < 0 {
    0
  } else if value > 1000 {
    1000
  } else {
    value
  }
}

///|
fn abs_int(value : Int) -> Int {
  if value < 0 {
    -value
  } else {
    value
  }
}

///|
fn count_triggered(cases : ArrayView[FaultCampaignCase]) -> Int {
  count_cases(cases, fn(case) { case.triggered })
}

///|
fn count_fault_hits(cases : ArrayView[FaultCampaignCase]) -> Int {
  let mut count = 0
  for case in cases {
    count += case.fault_hit_count
  }
  count
}

///|
fn count_failures(cases : ArrayView[FaultCampaignCase]) -> Int {
  count_cases(cases, fn(case) { case.failed })
}

///|
fn count_cases(
  cases : ArrayView[FaultCampaignCase],
  pred : (FaultCampaignCase) -> Bool,
) -> Int {
  let mut count = 0
  for case in cases {
    if pred(case) {
      count += 1
    }
  }
  count
}

///|
fn find_first_failure(
  cases : ArrayView[FaultCampaignCase],
) -> FaultCampaignCase? {
  for case in cases {
    if case.failed {
      return Some(case)
    }
  }
  None
}

///|
fn first_failure_seed(case : FaultCampaignCase?) -> Int? {
  match case {
    Some(value) => Some(value.seed)
    None => None
  }
}

///|
fn first_failure_point(case : FaultCampaignCase?) -> String {
  match case {
    Some(value) => value.point_id
    None => ""
  }
}

///|
fn first_failure_summary(case : FaultCampaignCase?) -> String {
  match case {
    Some(value) => value.failure_summary
    None => ""
  }
}

///|
fn FaultCampaignCase::to_text_line(self : FaultCampaignCase) -> String {
  "seed=" +
  self.seed.to_string() +
  "|point=" +
  self.point_id +
  "|kind=" +
  self.fault_kind_label +
  "|triggered=" +
  bool_text(self.triggered) +
  "|fault_hit_count=" +
  self.fault_hit_count.to_string() +
  "|digest=" +
  self.digest.state_digest.to_string() +
  "|failed=" +
  bool_text(self.failed) +
  "|failure=" +
  self.failure_summary
}

///|
fn int_option_text(value : Int?) -> String {
  match value {
    Some(v) => v.to_string()
    None => "<none>"
  }
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
