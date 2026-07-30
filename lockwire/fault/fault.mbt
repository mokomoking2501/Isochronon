///|
pub fn package_id() -> String {
  "lockwire/fault"
}

///|
/// Compile-time-open fault vocabulary. Runtime dispatch remains closed inside
/// the immutable FaultProgram and never uses a global handler registry.
pub(all) extenum FaultKind {
  Delay(@core.Duration)
  Drop
  Corrupt(offset~ : Int, value~ : Byte)
  Duplicate
  Reorder
}

///|
pub fn FaultKind::label(self : FaultKind) -> String {
  match self {
    Delay(_) => "delay"
    Drop => "drop"
    Corrupt(..) => "corrupt"
    Duplicate => "duplicate"
    Reorder => "reorder"
    _ => "family"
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
    _ => 1000
  }
}

///|
pub impl @debug.Debug for FaultKind with fn to_repr(self) {
  @debug.Repr::ctor("FaultKind", [(None, @debug.Repr::string(self.label()))])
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
pub struct FaultRule {
  kind : FaultKind
  schedule : FaultSchedule
  mut fired_count : Int
} derive(Debug)

///|
pub fn FaultRule::new(
  kind : FaultKind,
  schedule : FaultSchedule,
) -> FaultRule raise FaultEngineError {
  if kind.code() >= 1000 {
    raise UnsupportedFaultKind
  }
  match kind {
    Delay(duration) if duration.ns() < 0L =>
      raise InvalidRule("fault delay must not be negative")
    Corrupt(offset~, ..) if offset < 0 =>
      raise InvalidRule("corrupt offset must not be negative")
    _ => ()
  }
  match schedule {
    CountDown(count) if count <= 0 =>
      raise InvalidRule("count-down schedule must be positive")
    AfterStep(step) | AtStep(step) if step < 0 =>
      raise InvalidRule("fault schedule step must not be negative")
    _ => ()
  }
  { kind, schedule, fired_count: 0 }
}

///|
fn FaultRule::matches(self : FaultRule, step : Int) -> Bool {
  match self.schedule {
    Always => true
    Once => self.fired_count == 0
    CountDown(count) => self.fired_count < count
    AfterStep(first_step) => step >= first_step
    AtStep(target_step) => step == target_step && self.fired_count == 0
  }
}

///|
fn FaultRule::mark_fired(self : FaultRule) -> Unit {
  self.fired_count += 1
}

///|
pub(all) struct FaultHit {
  seed : Int
  step : Int
  kind : FaultKind
  label : String
} derive(Debug)

///|
pub(all) struct FaultOutcome {
  hit : FaultHit?
  frames : Array[Bytes]
  delayed_by : @core.Duration?
  dropped : Bool
} derive(Debug)

///|
pub fn FaultOutcome::is_faulted(self : FaultOutcome) -> Bool {
  self.hit is Some(_)
}

///|
pub(all) struct FaultReport {
  seed : Int
  total_steps : Int
  hits : Array[FaultHit]
} derive(Debug)

///|
/// Mutable builder used only before a run. Execution starts only after compile.
pub struct FaultPlan {
  priv seed : Int
  priv rules : Array[FaultRule]
}

///|
pub fn FaultPlan::new(seed~ : Int) -> FaultPlan {
  { seed, rules: [] }
}

///|
pub fn FaultPlan::add_rule(self : FaultPlan, rule : FaultRule) -> Unit {
  self.rules.push(rule)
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
  let buffer = FixedArray::make(payload.length(), b'\x00')
  for index in 0..<payload.length() {
    buffer[index] = payload[index]
  }
  buffer[offset] = value
  Bytes::from_array(buffer)
}
