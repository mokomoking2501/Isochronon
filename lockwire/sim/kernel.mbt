///|
pub fn package_id() -> String {
  "lockwire/sim"
}

///|
pub(all) suberror SimulationError {
  InvalidKernel(String)
  TimeRegression
  InvalidSubmission(String)
} derive(Eq, Debug)

///|
pub struct KernelEvent {
  priv event_id : Int64
  priv logical_time_ns : Int64
  priv priority : Int
  priv insertion_sequence : Int64
  priv label : String
}

///|
pub fn KernelEvent::event_id(self : KernelEvent) -> Int64 {
  self.event_id
}

///|
pub fn KernelEvent::logical_time_ns(self : KernelEvent) -> Int64 {
  self.logical_time_ns
}

///|
pub fn KernelEvent::priority(self : KernelEvent) -> Int {
  self.priority
}

///|
pub fn KernelEvent::insertion_sequence(self : KernelEvent) -> Int64 {
  self.insertion_sequence
}

///|
pub fn KernelEvent::label(self : KernelEvent) -> String {
  self.label
}

///|
/// The sole owner of virtual time, stable ordering, event identity, and seeded
/// choices for a simulation run.
pub struct SimulationKernel {
  priv domain : @clock.DomainId
  priv seed : Int
  priv mut now_ns : Int64
  priv events : Array[KernelEvent]
  priv mut next_event_id : Int64
  priv mut next_insertion_sequence : Int64
  priv mut choice_state : Int64
  priv mut fingerprint : @core.SimulationFingerprint
}

///|
pub fn SimulationKernel::new(
  domain~ : @clock.DomainId,
  seed~ : Int,
) -> SimulationKernel {
  {
    domain,
    seed,
    now_ns: 0L,
    events: [],
    next_event_id: 1L,
    next_insertion_sequence: 1L,
    choice_state: seed.to_int64() * 6364136223846793005L + 1442695040888963407L,
    fingerprint: @core.SimulationFingerprint::initial(seed),
  }
}

///|
pub fn SimulationKernel::seed(self : SimulationKernel) -> Int {
  self.seed
}

///|
pub fn SimulationKernel::now(self : SimulationKernel) -> @clock.DomainInstant {
  @clock.DomainInstant::new(domain=self.domain, ns=self.now_ns)
}

///|
pub fn SimulationKernel::schedule(
  self : SimulationKernel,
  logical_time_ns~ : Int64,
  priority~ : Int,
  label~ : String,
) -> Int64 raise SimulationError {
  if logical_time_ns < self.now_ns || label == "" {
    raise InvalidKernel("event must be named and not precede kernel time")
  }
  let event_id = self.next_event_id
  self.next_event_id += 1L
  self.events.push({
    event_id,
    logical_time_ns,
    priority,
    insertion_sequence: self.next_insertion_sequence,
    label,
  })
  self.next_insertion_sequence += 1L
  event_id
}

///|
pub fn SimulationKernel::lookahead(self : SimulationKernel) -> Int64? {
  match self.next_event_index() {
    Some(index) => Some(self.events[index].logical_time_ns)
    None => None
  }
}

///|
pub fn SimulationKernel::advance(
  self : SimulationKernel,
  target_ns : Int64,
) -> Unit raise SimulationError {
  if target_ns < self.now_ns {
    raise TimeRegression
  }
  self.now_ns = target_ns
}

///|
pub fn SimulationKernel::next_ready(self : SimulationKernel) -> KernelEvent? {
  guard self.next_event_index() is Some(index) else { return None }
  let event = self.events[index]
  if event.logical_time_ns > self.now_ns {
    return None
  }
  ignore(self.events.remove(index))
  let mut label_fingerprint = 1469598103934665603L
  for char in event.label {
    label_fingerprint = (label_fingerprint ^ char.to_int().to_int64()) *
      1099511628211L
  }
  self.fingerprint = self.fingerprint.mix(
    event.event_id ^
    event.logical_time_ns ^
    event.priority.to_int64() ^
    event.insertion_sequence ^
    label_fingerprint,
  )
  Some(event)
}

///|
pub fn SimulationKernel::choose(
  self : SimulationKernel,
  upper_exclusive : Int,
) -> Int raise SimulationError {
  if upper_exclusive <= 0 {
    raise InvalidKernel("choice bound must be positive")
  }
  self.choice_state = self.choice_state * 2862933555777941757L + 3037000493L
  let non_negative = self.choice_state & 0x7FFFFFFFFFFFFFFFL
  let choice = (non_negative % upper_exclusive.to_int64()).to_int()
  self.fingerprint = self.fingerprint.choose(choice.to_int64())
  choice
}

///|
pub fn SimulationKernel::fingerprint(
  self : SimulationKernel,
) -> @core.SimulationFingerprint {
  self.fingerprint
}

///|
fn SimulationKernel::next_event_index(self : SimulationKernel) -> Int? {
  let mut best : Int? = None
  for index, event in self.events {
    match best {
      None => best = Some(index)
      Some(current) =>
        if kernel_event_precedes(event, self.events[current]) {
          best = Some(index)
        }
    }
  }
  best
}

///|
fn kernel_event_precedes(left : KernelEvent, right : KernelEvent) -> Bool {
  left.logical_time_ns < right.logical_time_ns ||
  (
    left.logical_time_ns == right.logical_time_ns &&
    (
      left.priority < right.priority ||
      (
        left.priority == right.priority &&
        (
          left.insertion_sequence < right.insertion_sequence ||
          (
            left.insertion_sequence == right.insertion_sequence &&
            left.event_id < right.event_id
          )
        )
      )
    )
  )
}

///|
pub(all) enum MediumFamily {
  SegmentModel
  FabricModel
  ArbitratedBusModel
} derive(Eq, Debug)

///|
pub struct MediumCapabilities {
  priv family : MediumFamily
  priv max_frame_octets : Int
  priv deterministic : Bool
} derive(Eq, Debug)

///|
pub fn MediumCapabilities::new(
  family~ : MediumFamily,
  max_frame_octets~ : Int,
  deterministic~ : Bool,
) -> MediumCapabilities raise SimulationError {
  if max_frame_octets <= 0 {
    raise InvalidSubmission("medium max_frame_octets must be positive")
  }
  { family, max_frame_octets, deterministic }
}

///|
pub fn MediumCapabilities::family(self : MediumCapabilities) -> MediumFamily {
  self.family
}

///|
pub fn MediumCapabilities::max_frame_octets(self : MediumCapabilities) -> Int {
  self.max_frame_octets
}

///|
pub fn MediumCapabilities::is_deterministic(self : MediumCapabilities) -> Bool {
  self.deterministic
}

///|
pub struct MediumSubmission {
  priv submission_id : Int64
  priv source : String
  priv target : String
  priv payload : Bytes
  priv submitted_at_ns : Int64
}

///|
pub fn MediumSubmission::new(
  submission_id~ : Int64,
  source~ : String,
  target~ : String,
  payload~ : Bytes,
  submitted_at_ns~ : Int64,
) -> MediumSubmission raise SimulationError {
  if submission_id <= 0L || source == "" || target == "" {
    raise InvalidSubmission("submission identity/source/target is invalid")
  }
  { submission_id, source, target, payload, submitted_at_ns }
}

///|
pub fn MediumSubmission::submission_id(self : MediumSubmission) -> Int64 {
  self.submission_id
}

///|
pub fn MediumSubmission::source(self : MediumSubmission) -> String {
  self.source
}

///|
pub fn MediumSubmission::target(self : MediumSubmission) -> String {
  self.target
}

///|
pub fn MediumSubmission::payload(self : MediumSubmission) -> Bytes {
  self.payload
}

///|
pub fn MediumSubmission::submitted_at_ns(self : MediumSubmission) -> Int64 {
  self.submitted_at_ns
}

///|
pub struct MediumOutcome {
  priv submission_id : Int64
  priv source : String
  priv target : String
  priv payload : Bytes
  priv ready_at_ns : Int64
}

///|
pub fn MediumOutcome::submission_id(self : MediumOutcome) -> Int64 {
  self.submission_id
}

///|
pub fn MediumOutcome::source(self : MediumOutcome) -> String {
  self.source
}

///|
pub fn MediumOutcome::target(self : MediumOutcome) -> String {
  self.target
}

///|
pub fn MediumOutcome::payload(self : MediumOutcome) -> Bytes {
  self.payload
}

///|
pub fn MediumOutcome::ready_at_ns(self : MediumOutcome) -> Int64 {
  self.ready_at_ns
}

///|
/// Type-erased deep module for an offline medium model.
pub struct MediumModel {
  priv capabilities_value : MediumCapabilities
  priv submit_fn : (MediumSubmission) -> Unit raise SimulationError
  priv advance_fn : (Int64) -> Unit raise SimulationError
  priv next_outcome_fn : () -> MediumOutcome?
  priv lookahead_fn : () -> Int64?
}

///|
pub fn MediumModel::new(
  capabilities~ : MediumCapabilities,
  submit_fn~ : (MediumSubmission) -> Unit raise SimulationError,
  advance_fn~ : (Int64) -> Unit raise SimulationError,
  next_outcome_fn~ : () -> MediumOutcome?,
  lookahead_fn~ : () -> Int64?,
) -> MediumModel {
  {
    capabilities_value: capabilities,
    submit_fn,
    advance_fn,
    next_outcome_fn,
    lookahead_fn,
  }
}

///|
pub fn MediumModel::capabilities(self : MediumModel) -> MediumCapabilities {
  self.capabilities_value
}

///|
pub fn MediumModel::submit(
  self : MediumModel,
  submission : MediumSubmission,
) -> Unit raise SimulationError {
  if submission.payload().length() > self.capabilities_value.max_frame_octets() {
    raise InvalidSubmission("frame exceeds medium capability")
  }
  (self.submit_fn)(submission)
}

///|
pub fn MediumModel::advance(
  self : MediumModel,
  target_ns : Int64,
) -> Unit raise SimulationError {
  (self.advance_fn)(target_ns)
}

///|
pub fn MediumModel::next_outcome(self : MediumModel) -> MediumOutcome? {
  (self.next_outcome_fn)()
}

///|
pub fn MediumModel::lookahead(self : MediumModel) -> Int64? {
  (self.lookahead_fn)()
}

///|
/// Deterministic point-to-point segment with one fixed propagation delay.
pub fn segment_medium(
  propagation_ns~ : Int64,
  max_frame_octets? : Int = 1518,
) -> MediumModel raise SimulationError {
  ordered_medium(
    family=SegmentModel,
    delay_ns=propagation_ns,
    max_frame_octets~,
  )
}

///|
fn ordered_medium(
  family~ : MediumFamily,
  delay_ns~ : Int64,
  max_frame_octets~ : Int,
) -> MediumModel raise SimulationError {
  if delay_ns < 0L {
    raise InvalidSubmission("medium delay must be non-negative")
  }
  let now = [0L]
  let pending : Array[MediumOutcome] = []
  MediumModel::new(
    capabilities=MediumCapabilities::new(
      family~,
      max_frame_octets~,
      deterministic=true,
    ),
    submit_fn=fn(submission) {
      pending.push({
        submission_id: submission.submission_id(),
        source: submission.source(),
        target: submission.target(),
        payload: submission.payload(),
        ready_at_ns: submission.submitted_at_ns() + delay_ns,
      })
    },
    advance_fn=target_ns => {
      if target_ns < now[0] {
        raise TimeRegression
      }
      now[0] = target_ns
    },
    next_outcome_fn=fn() {
      let mut best : Int? = None
      for index, outcome in pending {
        if outcome.ready_at_ns() <= now[0] {
          match best {
            None => best = Some(index)
            Some(current) =>
              if outcome.ready_at_ns() < pending[current].ready_at_ns() ||
                (
                  outcome.ready_at_ns() == pending[current].ready_at_ns() &&
                  outcome.submission_id() < pending[current].submission_id()
                ) {
                best = Some(index)
              }
          }
        }
      }
      match best {
        Some(index) => Some(pending.remove(index))
        None => None
      }
    },
    lookahead_fn=fn() {
      let mut next : Int64? = None
      for outcome in pending {
        match next {
          None => next = Some(outcome.ready_at_ns())
          Some(current) =>
            if outcome.ready_at_ns() < current {
              next = Some(outcome.ready_at_ns())
            }
        }
      }
      next
    },
  )
}

///|
/// Concrete deterministic fabric configuration.
pub fn fabric_medium(
  switching_ns~ : Int64,
  max_frame_octets? : Int = 1518,
) -> MediumModel raise SimulationError {
  ordered_medium(family=FabricModel, delay_ns=switching_ns, max_frame_octets~)
}

///|
/// Concrete deterministic arbitrated bus configuration.
pub fn arbitrated_bus_medium(
  arbitration_ns~ : Int64,
  max_frame_octets? : Int = 64,
) -> MediumModel raise SimulationError {
  ordered_medium(
    family=ArbitratedBusModel,
    delay_ns=arbitration_ns,
    max_frame_octets~,
  )
}
