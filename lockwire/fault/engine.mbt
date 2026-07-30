///|
/// Errors from the single compiled fault execution chain.
pub(all) suberror FaultEngineError {
  InvalidPermit(String)
  PermitRequired
  PermitExhausted
  PermitAlreadyConsumed
  ProgramMismatch
  UnsupportedFaultKind
  InvalidRule(String)
  InvalidApplication(String)
} derive(Eq, Debug)

///|
pub(all) enum FaultLane {
  TxFaultLane
  RxFaultLane
} derive(Eq, Debug)

///|
/// Domain marker for one immutable compiled fault program.
pub(all) enum FaultProgramDomain {
  FaultProgramContent
}

///|
pub impl @isocontent.ContentDomain for FaultProgramDomain with fn separator(
  _self,
) {
  "lockwire.fault-program"
}

///|
/// Immutable snapshot produced from a FaultPlan for one run.
pub struct FaultProgram {
  priv seed : Int
  priv rules : Array[FaultRule]
  priv digest : @isocontent.ContentDigest[FaultProgramDomain]
}

///|
pub fn FaultPlan::compile(self : FaultPlan) -> FaultProgram {
  let rules : Array[FaultRule] = []
  let canonical = StringBuilder::new()
  canonical.write_string("seed=" + self.seed.to_string() + "\n")
  for rule in self.rules {
    rules.push(try! FaultRule::new(rule.kind, rule.schedule))
    canonical.write_string("kind=" + canonical_fault_kind(rule.kind) + "\n")
    canonical.write_string(
      "schedule=" + canonical_fault_schedule(rule.schedule) + "\n",
    )
  }
  {
    seed: self.seed,
    rules,
    digest: (try! @isocontent.CanonicalBytes::new(
      FaultProgramContent,
      schema_version=1,
      @utf8.encode(canonical.to_string()),
    )).digest(),
  }
}

///|
pub fn FaultProgram::digest(
  self : FaultProgram,
) -> @isocontent.ContentDigest[FaultProgramDomain] {
  self.digest
}

///|
pub fn FaultProgram::rule_count(self : FaultProgram) -> Int {
  self.rules.length()
}

///|
/// Exact authorization required when a compiled fault program is used live.
pub struct FaultPermit {
  priv backend_id : String
  priv session_id : String
  priv generation : Int64
  priv program_digest : @isocontent.ContentDigest[FaultProgramDomain]
  priv max_hits : Int
  priv mut consumed : Bool
}

///|
pub fn FaultPermit::new(
  backend_id~ : String,
  session_id~ : String,
  generation~ : Int64,
  program_digest~ : @isocontent.ContentDigest[FaultProgramDomain],
  max_hits~ : Int,
) -> FaultPermit raise FaultEngineError {
  if backend_id == "" || session_id == "" || generation <= 0L || max_hits <= 0 {
    raise InvalidPermit(
      "backend/session identity, generation, and positive max_hits are required",
    )
  }
  {
    backend_id,
    session_id,
    generation,
    program_digest,
    max_hits,
    consumed: false,
  }
}

///|
pub fn FaultPermit::backend_id(self : FaultPermit) -> String {
  self.backend_id
}

///|
pub fn FaultPermit::session_id(self : FaultPermit) -> String {
  self.session_id
}

///|
pub fn FaultPermit::generation(self : FaultPermit) -> Int64 {
  self.generation
}

///|
pub fn FaultPermit::program_digest(
  self : FaultPermit,
) -> @isocontent.ContentDigest[FaultProgramDomain] {
  self.program_digest
}

///|
pub fn FaultPermit::max_hits(self : FaultPermit) -> Int {
  self.max_hits
}

///|
fn FaultPermit::claim(
  self : FaultPermit,
  backend_id : String,
  session_id : String,
  generation : Int64,
  program_digest : @isocontent.ContentDigest[FaultProgramDomain],
) -> Unit raise FaultEngineError {
  if self.consumed {
    raise PermitAlreadyConsumed
  }
  if self.backend_id != backend_id ||
    self.session_id != session_id ||
    self.generation != generation ||
    self.program_digest.to_hex() != program_digest.to_hex() {
    raise ProgramMismatch
  }
  self.consumed = true
}

///|
/// Per-run executor created from one immutable FaultProgram.
pub struct FaultEngine {
  priv program : FaultProgram
  priv rules : Array[FaultRule]
  priv live_backend_id : String?
  priv permit : FaultPermit?
  priv hits : Array[FaultHit]
  priv mut held_tx : Bytes?
  priv mut held_rx : Bytes?
  priv mut step : Int
  priv mut used_hits : Int
}

///|
pub fn FaultEngine::offline(program : FaultProgram) -> FaultEngine {
  let rules : Array[FaultRule] = []
  for rule in program.rules {
    rules.push(try! FaultRule::new(rule.kind, rule.schedule))
  }
  {
    program,
    rules,
    live_backend_id: None,
    permit: None,
    hits: [],
    held_tx: None,
    held_rx: None,
    step: 0,
    used_hits: 0,
  }
}

///|
pub fn FaultEngine::live(
  program : FaultProgram,
  backend_id~ : String,
  session_id~ : String,
  generation~ : Int64,
  permit~ : FaultPermit?,
) -> FaultEngine raise FaultEngineError {
  guard permit is Some(permit) else { raise PermitRequired }
  permit.claim(backend_id, session_id, generation, program.digest())
  let rules : Array[FaultRule] = []
  for rule in program.rules {
    rules.push(try! FaultRule::new(rule.kind, rule.schedule))
  }
  {
    program,
    rules,
    live_backend_id: Some(backend_id),
    permit: Some(permit),
    hits: [],
    held_tx: None,
    held_rx: None,
    step: 0,
    used_hits: 0,
  }
}

///|
pub fn FaultEngine::step(self : FaultEngine) -> Int {
  self.step
}

///|
pub fn FaultEngine::used_hits(self : FaultEngine) -> Int {
  self.used_hits
}

///|
pub fn FaultEngine::report(self : FaultEngine) -> FaultReport {
  { seed: self.program.seed, total_steps: self.step, hits: self.hits.copy() }
}

///|
pub fn FaultEngine::pending_count(self : FaultEngine) -> Int {
  (if self.held_tx is Some(_) { 1 } else { 0 }) +
  (if self.held_rx is Some(_) { 1 } else { 0 })
}

///|
pub fn FaultEngine::apply(
  self : FaultEngine,
  lane : FaultLane,
  payload : Bytes,
) -> FaultOutcome raise FaultEngineError {
  let rule_index = self.next_rule_index()
  let kind = match rule_index {
    Some(index) => Some(self.rules[index].kind)
    None => None
  }
  match kind {
    Some(kind) if kind.code() >= 1000 => raise UnsupportedFaultKind
    Some(Corrupt(offset~, value~)) =>
      if offset >= payload.length() || payload[offset] == value {
        raise InvalidApplication(
          "corrupt must target an in-range octet and change its value",
        )
      }
    _ => ()
  }
  match kind {
    Some(_) => {
      self.claim_hit()
      guard rule_index is Some(index) else {
        raise InvalidApplication("fault rule selection was lost")
      }
      self.rules[index].mark_fired()
    }
    None => ()
  }
  let outcome = match kind {
    None => forward([payload])
    Some(Delay(duration)) =>
      faulted(self.hit(Delay(duration)), [payload], Some(duration), false)
    Some(Drop) => faulted(self.hit(Drop), [], None, true)
    Some(Corrupt(offset~, value~)) =>
      faulted(
        self.hit(Corrupt(offset~, value~)),
        [corrupt_payload(payload, offset, value)],
        None,
        false,
      )
    Some(Duplicate) =>
      faulted(self.hit(Duplicate), [payload, payload], None, false)
    Some(Reorder) => {
      let hit = self.hit(Reorder)
      match self.take_held(lane) {
        Some(held) => faulted(hit, [payload, held], None, false)
        None => {
          self.store_held(lane, payload)
          faulted(hit, [], None, false)
        }
      }
    }
    Some(_) => raise UnsupportedFaultKind
  }
  if !(kind is Some(Reorder)) {
    match self.take_held(lane) {
      Some(held) => outcome.frames.push(held)
      None => ()
    }
  }
  self.step += 1
  outcome
}

///|
fn FaultEngine::take_held(self : FaultEngine, lane : FaultLane) -> Bytes? {
  match lane {
    TxFaultLane => {
      let held = self.held_tx
      self.held_tx = None
      held
    }
    RxFaultLane => {
      let held = self.held_rx
      self.held_rx = None
      held
    }
  }
}

///|
fn FaultEngine::store_held(
  self : FaultEngine,
  lane : FaultLane,
  payload : Bytes,
) -> Unit {
  match lane {
    TxFaultLane => self.held_tx = Some(payload)
    RxFaultLane => self.held_rx = Some(payload)
  }
}

///|
fn FaultEngine::next_rule_index(self : FaultEngine) -> Int? {
  for index, rule in self.rules {
    if rule.matches(self.step) {
      return Some(index)
    }
  }
  None
}

///|
fn FaultEngine::claim_hit(self : FaultEngine) -> Unit raise FaultEngineError {
  match (self.live_backend_id, self.permit) {
    (Some(_), Some(permit)) =>
      if self.used_hits >= permit.max_hits() {
        raise PermitExhausted
      }
    (Some(_), None) => raise PermitRequired
    _ => ()
  }
  self.used_hits += 1
}

///|
fn FaultEngine::hit(self : FaultEngine, kind : FaultKind) -> FaultHit {
  let hit = {
    seed: self.program.seed,
    step: self.step,
    kind,
    label: kind.label(),
  }
  self.hits.push(hit)
  hit
}

///|
fn canonical_fault_kind(kind : FaultKind) -> String {
  match kind {
    Delay(duration) => "delay:" + duration.ns().to_string()
    Drop => "drop"
    Corrupt(offset~, value~) =>
      "corrupt:" + offset.to_string() + ":" + value.to_int().to_string()
    Duplicate => "duplicate"
    Reorder => "reorder"
    _ => "unsupported-family"
  }
}

///|
fn canonical_fault_schedule(schedule : FaultSchedule) -> String {
  match schedule {
    Always => "always"
    Once => "once"
    CountDown(value) => "count-down:" + value.to_string()
    AfterStep(value) => "after-step:" + value.to_string()
    AtStep(value) => "at-step:" + value.to_string()
  }
}
