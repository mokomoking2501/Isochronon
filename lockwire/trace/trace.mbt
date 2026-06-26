///|
/// Trace package for M3-TRACE-REPLAY.

///|
pub fn package_id() -> String {
  "lockwire/trace"
}

///|
pub(all) enum TraceDirection {
  Tx
  Rx
  Fault
  Tick
  Charge
  Process
  Resource
  Probe
  Meta
} derive(Eq, Debug)

///|
pub fn TraceDirection::code(self : TraceDirection) -> Int {
  match self {
    Tx => 1
    Rx => 2
    Fault => 3
    Tick => 4
    Charge => 5
    Process => 6
    Resource => 7
    Probe => 8
    Meta => 9
  }
}

///|
pub fn TraceDirection::label(self : TraceDirection) -> String {
  match self {
    Tx => "tx"
    Rx => "rx"
    Fault => "fault"
    Tick => "tick"
    Charge => "charge"
    Process => "process"
    Resource => "resource"
    Probe => "probe"
    Meta => "meta"
  }
}

///|
pub(all) struct TraceEvent {
  event_id : Int
  parent_id : Int?
  vtime : @core.VTime
  clock_domain : String
  raw_ns : Int64
  node_id : String
  medium_id : String
  channel_id : @core.ChannelId?
  direction : TraceDirection
  payload_digest : Int?
  rng_step : Int
  seed : Int
  backend : @core.BackendProfile
  label : String
} derive(Eq, Debug)

///|
pub fn TraceEvent::make(
  event_id~ : Int,
  parent_id~ : Int?,
  vtime~ : @core.VTime,
  clock_domain~ : String,
  raw_ns~ : Int64,
  node_id~ : String,
  medium_id~ : String,
  channel_id~ : @core.ChannelId?,
  direction~ : TraceDirection,
  payload_digest~ : Int?,
  rng_step~ : Int,
  seed~ : Int,
  backend~ : @core.BackendProfile,
  label~ : String,
) -> TraceEvent {
  {
    event_id,
    parent_id,
    vtime,
    clock_domain,
    raw_ns,
    node_id,
    medium_id,
    channel_id,
    direction,
    payload_digest,
    rng_step,
    seed,
    backend,
    label,
  }
}

///|
pub fn payload_digest_placeholder(payload : Bytes) -> Int {
  let mut digest = 17
  for i in 0..<payload.length() {
    digest = digest * 131 + payload[i].to_int()
  }
  digest
}

///|
pub fn tx_event_to_trace(
  ev : @core.TxEvent,
  seed~ : Int,
  rng_step~ : Int,
  clock_domain~ : String,
  node_id~ : String,
  medium_id~ : String,
  backend~ : @core.BackendProfile,
) -> TraceEvent {
  TraceEvent::make(
    event_id=ev.id,
    parent_id=ev.parent_id,
    vtime=ev.vtime,
    clock_domain~,
    raw_ns=ev.vtime.ns(),
    node_id~,
    medium_id~,
    channel_id=Some(ev.channel_id),
    direction=Tx,
    payload_digest=Some(payload_digest_placeholder(ev.frame.payload)),
    rng_step~,
    seed~,
    backend~,
    label="tx",
  )
}

///|
pub fn rx_event_to_trace(
  ev : @core.RxEvent,
  seed~ : Int,
  rng_step~ : Int,
  clock_domain~ : String,
  node_id~ : String,
  medium_id~ : String,
  backend~ : @core.BackendProfile,
) -> TraceEvent {
  TraceEvent::make(
    event_id=ev.id,
    parent_id=Some(ev.parent_id),
    vtime=ev.vtime,
    clock_domain~,
    raw_ns=ev.vtime.ns(),
    node_id~,
    medium_id~,
    channel_id=Some(ev.channel_id),
    direction=Rx,
    payload_digest=Some(payload_digest_placeholder(ev.frame.payload)),
    rng_step~,
    seed~,
    backend~,
    label="rx",
  )
}

///|
pub(all) struct TraceLog {
  events : Array[TraceEvent]
} derive(Debug)

///|
pub fn TraceLog::new() -> TraceLog {
  { events: [] }
}

///|
pub fn TraceLog::append(self : TraceLog, event : TraceEvent) -> Unit {
  self.events.push(event)
}

///|
pub fn TraceLog::len(self : TraceLog) -> Int {
  self.events.length()
}

///|
pub fn TraceLog::digest(self : TraceLog, seed~ : Int) -> @core.SimDigest {
  let mut digest = @core.SimDigest::empty(seed~)
  let mut max_rng_step = 0
  for event in self.events {
    digest = mix_event(digest, event)
    if event.rng_step > max_rng_step {
      max_rng_step = event.rng_step
    }
  }
  {
    state_digest: digest.state_digest,
    rng_steps: max_rng_step,
    event_count: self.events.length(),
  }
}

///|
pub fn TraceLog::portable_digest(
  self : TraceLog,
  seed~ : Int,
) -> @core.SimDigest {
  let mut digest = @core.SimDigest::empty(seed~)
  let mut max_rng_step = 0
  for event in self.events {
    digest = mix_portable_event(digest, event)
    if event.rng_step > max_rng_step {
      max_rng_step = event.rng_step
    }
  }
  {
    state_digest: digest.state_digest,
    rng_steps: max_rng_step,
    event_count: self.events.length(),
  }
}

///|
pub fn TraceLog::to_golden_text(self : TraceLog) -> String {
  let buf = StringBuilder::new()
  for i, event in self.events {
    if i > 0 {
      buf.write_char('\n')
    }
    buf.write_string(event.to_golden_line())
  }
  buf.to_string()
}

///|
pub struct Recording {
  priv log : TraceLog
} derive(Debug)

///|
pub fn Recording::new() -> Recording {
  { log: TraceLog::new() }
}

///|
pub fn Recording::record(self : Recording, event : TraceEvent) -> Unit {
  self.log.append(event)
}

///|
pub fn Recording::record_tx(
  self : Recording,
  ev : @core.TxEvent,
  seed~ : Int,
  rng_step~ : Int,
  clock_domain~ : String,
  node_id~ : String,
  medium_id~ : String,
  backend~ : @core.BackendProfile,
) -> TraceEvent {
  let event = tx_event_to_trace(
    ev,
    seed~,
    rng_step~,
    clock_domain~,
    node_id~,
    medium_id~,
    backend~,
  )
  self.record(event)
  event
}

///|
pub fn Recording::record_rx(
  self : Recording,
  ev : @core.RxEvent,
  seed~ : Int,
  rng_step~ : Int,
  clock_domain~ : String,
  node_id~ : String,
  medium_id~ : String,
  backend~ : @core.BackendProfile,
) -> TraceEvent {
  let event = rx_event_to_trace(
    ev,
    seed~,
    rng_step~,
    clock_domain~,
    node_id~,
    medium_id~,
    backend~,
  )
  self.record(event)
  event
}

///|
pub fn Recording::get_log(self : Recording) -> TraceLog {
  self.log
}

///|
pub fn Recording::digest(self : Recording, seed~ : Int) -> @core.SimDigest {
  self.log.digest(seed~)
}

///|
pub struct Replay {
  priv log : TraceLog
  priv mut cursor : Int
} derive(Debug)

///|
pub fn Replay::from_log(log : TraceLog) -> Replay {
  { log, cursor: 0 }
}

///|
pub fn Replay::remaining(self : Replay) -> Int {
  self.log.len() - self.cursor
}

///|
pub fn Replay::is_exhausted(self : Replay) -> Bool {
  self.cursor >= self.log.len()
}

///|
pub fn Replay::peek(self : Replay) -> TraceEvent? {
  self.log.events.get(self.cursor)
}

///|
pub fn Replay::next_event(self : Replay) -> TraceEvent? {
  match self.peek() {
    Some(event) => {
      self.cursor += 1
      Some(event)
    }
    None => None
  }
}

///|
pub fn Replay::digest(self : Replay, seed~ : Int) -> @core.SimDigest {
  self.log.digest(seed~)
}

///|
pub fn TraceEvent::to_golden_line(self : TraceEvent) -> String {
  "event_id=" +
  self.event_id.to_string() +
  "|parent_id=" +
  int_option_to_text(self.parent_id) +
  "|vtime_ns=" +
  self.vtime.ns().to_string() +
  "|clock_domain=" +
  escape_text(self.clock_domain) +
  "|raw_ns=" +
  self.raw_ns.to_string() +
  "|node_id=" +
  escape_text(self.node_id) +
  "|medium_id=" +
  escape_text(self.medium_id) +
  "|channel_id=" +
  channel_option_to_text(self.channel_id) +
  "|direction=" +
  self.direction.label() +
  "|payload_digest=" +
  int_option_to_text(self.payload_digest) +
  "|rng_step=" +
  self.rng_step.to_string() +
  "|seed=" +
  self.seed.to_string() +
  "|backend=" +
  @core.backend_profile_label(self.backend) +
  "|label=" +
  escape_text(self.label)
}

///|
fn mix_event(digest : @core.SimDigest, event : TraceEvent) -> @core.SimDigest {
  let digest = digest
    .mix(event.event_id)
    .mix(event.vtime.ns().to_int())
    .mix(event.raw_ns.to_int())
    .mix(event.direction.code())
    .mix(event.rng_step)
    .mix(event.seed)
    .mix(backend_code(event.backend))
  let digest = mix_int_option(digest, event.parent_id)
  let digest = mix_channel_option(digest, event.channel_id)
  let digest = mix_int_option(digest, event.payload_digest)
  let digest = mix_string(digest, event.clock_domain)
  let digest = mix_string(digest, event.node_id)
  let digest = mix_string(digest, event.medium_id)
  mix_string(digest, event.label)
}

///|
fn mix_portable_event(
  digest : @core.SimDigest,
  event : TraceEvent,
) -> @core.SimDigest {
  let digest = digest
    .mix(event.event_id)
    .mix(event.vtime.ns().to_int())
    .mix(event.raw_ns.to_int())
    .mix(event.direction.code())
    .mix(event.rng_step)
    .mix(event.seed)
  let digest = mix_int_option(digest, event.parent_id)
  let digest = mix_channel_option(digest, event.channel_id)
  let digest = mix_int_option(digest, event.payload_digest)
  let digest = mix_string(digest, event.clock_domain)
  let digest = mix_string(digest, event.node_id)
  let digest = mix_string(digest, event.medium_id)
  mix_string(digest, event.label)
}

///|
fn backend_code(profile : @core.BackendProfile) -> Int {
  match profile {
    SimNative => 1
    SimWasm => 2
    Replay => 3
    RealLinux => 4
    RealEmbedded => 5
  }
}

///|
fn mix_int_option(digest : @core.SimDigest, value : Int?) -> @core.SimDigest {
  match value {
    Some(v) => digest.mix(1).mix(v)
    None => digest.mix(0)
  }
}

///|
fn mix_channel_option(
  digest : @core.SimDigest,
  value : @core.ChannelId?,
) -> @core.SimDigest {
  match value {
    Some(v) => digest.mix(1).mix(v.value())
    None => digest.mix(0)
  }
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
fn int_option_to_text(value : Int?) -> String {
  match value {
    Some(v) => v.to_string()
    None => "none"
  }
}

///|
fn channel_option_to_text(value : @core.ChannelId?) -> String {
  match value {
    Some(v) => v.value().to_string()
    None => "none"
  }
}

///|
fn escape_text(value : String) -> String {
  let buf = StringBuilder::new()
  for c in value {
    match c {
      '\n' => buf.write_string("\\n")
      '\r' => buf.write_string("\\r")
      '\\' => buf.write_string("\\\\")
      '|' => buf.write_string("\\|")
      _ => buf.write_char(c)
    }
  }
  buf.to_string()
}
