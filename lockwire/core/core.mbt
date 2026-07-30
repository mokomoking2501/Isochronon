///|
/// Protocol-neutral value types shared by the terminal Lockwire runtime.

///|
pub fn package_id() -> String {
  "lockwire/core"
}

///|
pub(all) enum Duration {
  Duration(Int64)
} derive(Eq, Debug, Compare)

///|
pub fn Duration::from_ns(ns : Int64) -> Duration {
  Duration(ns)
}

///|
pub fn Duration::ns(self : Duration) -> Int64 {
  match self {
    Duration(ns) => ns
  }
}

///|
/// The backend selected before a run starts.
///
/// Fault injection is a decorator and therefore is not a backend mode.
pub(all) enum BackendMode {
  SimulationMode
  ReplayMode
  NativeMode
} derive(Eq, Debug)

///|
pub fn BackendMode::label(self : BackendMode) -> String {
  match self {
    SimulationMode => "simulation"
    ReplayMode => "replay"
    NativeMode => "native"
  }
}

///|
/// Deterministic runtime identity produced by one SimulationKernel.
///
/// This value is not persistent content identity. Persistent artifacts use
/// typed SHA-256 identities from `mokomoking2501/isocontent`.
pub(all) struct SimulationFingerprint {
  state : Int64
  choice_count : Int
  event_count : Int
} derive(Eq, Debug)

///|
pub fn SimulationFingerprint::initial(seed : Int) -> SimulationFingerprint {
  {
    state: seed.to_int64() * 6364136223846793005L + 1442695040888963407L,
    choice_count: 0,
    event_count: 0,
  }
}

///|
pub fn SimulationFingerprint::mix(
  self : SimulationFingerprint,
  value : Int64,
) -> SimulationFingerprint {
  {
    state: (self.state ^ value) * 1099511628211L,
    choice_count: self.choice_count,
    event_count: self.event_count + 1,
  }
}

///|
pub fn SimulationFingerprint::choose(
  self : SimulationFingerprint,
  value : Int64,
) -> SimulationFingerprint {
  {
    state: (self.state ^ value) * 1099511628211L,
    choice_count: self.choice_count + 1,
    event_count: self.event_count,
  }
}

///|
pub(all) enum ChannelId {
  ChannelId(Int)
} derive(Eq, Debug, Compare)

///|
pub fn ChannelId::value(self : ChannelId) -> Int {
  match self {
    ChannelId(value) => value
  }
}
