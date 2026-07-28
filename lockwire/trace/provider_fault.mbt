///|
/// Provider-bound fault execution and recording evidence.

///|
pub(all) suberror ProviderFaultError {
  InvalidProviderBinding(String)
  FaultFactAlreadyClaimed
  LiveFaultQuotaExhausted(String)
  LiveFaultGrantRevoked
} derive(Eq, Debug)

///|
priv struct LiveProviderQuota {
  grant : @session.LiveFaultProviderGrant
  mut used_hits : Int
  mut used_octets : Int
}

///|
pub struct ProviderFaultExecutor {
  priv epoch_id : @session.EpochId
  priv epoch_generation : Int64
  priv run_config_digest : Int64
  priv truth_point : @session.TruthPoint
  priv direction : @session.FaultDirection
  priv target : String
  priv plan_digest : @session.FaultPlanDigest
  priv plan : @fault.BoundedFaultPlan
  priv live : LiveProviderQuota?
}

///|
pub fn[D] ProviderFaultExecutor::offline(
  epoch : @session.RunEpoch[D],
  truth_point : @session.TruthPoint,
  direction : @session.FaultDirection,
  target : String,
  plan : @fault.BoundedFaultPlan,
) -> ProviderFaultExecutor raise ProviderFaultError {
  if epoch.execution() is @session.LiveRun {
    raise ProviderFaultError::InvalidProviderBinding(
      "live Run Epoch requires the recorded live provider path",
    )
  }
  if target == "" || !direction.matches_truth_point(truth_point) {
    raise ProviderFaultError::InvalidProviderBinding(
      "provider fault target and truth-point direction must be valid",
    )
  }
  guard epoch.fault_plan_digest() is Some(plan_digest) else {
    raise ProviderFaultError::InvalidProviderBinding(
      "provider fault executor requires a frozen FaultPlanDigest",
    )
  }
  if plan_digest.value() != plan.digest() {
    raise ProviderFaultError::InvalidProviderBinding(
      "provider fault plan does not match Run Epoch",
    )
  }
  {
    epoch_id: epoch.epoch_id(),
    epoch_generation: epoch.generation(),
    run_config_digest: epoch.config_digest(),
    truth_point,
    direction,
    target,
    plan_digest,
    plan,
    live: None,
  }
}

///|
pub fn[D] ProviderFaultExecutor::live(
  epoch : @session.RunEpoch[D],
  grant : @session.LiveFaultProviderGrant,
  plan : @fault.BoundedFaultPlan,
) -> ProviderFaultExecutor raise ProviderFaultError {
  if grant.is_revoked() {
    raise ProviderFaultError::LiveFaultGrantRevoked
  }
  if epoch.epoch_id() != grant.epoch_id() ||
    epoch.generation() != grant.epoch_generation() ||
    epoch.config_digest() != grant.run_config_digest() ||
    epoch.fault_plan_digest() != Some(grant.fault_plan_digest()) ||
    plan.digest() != grant.fault_plan_digest().value() {
    raise ProviderFaultError::InvalidProviderBinding(
      "live provider grant does not match Run Epoch and FaultPlan",
    )
  }
  if grant.target() == "" ||
    !grant.direction().matches_truth_point(grant.truth_point()) {
    raise ProviderFaultError::InvalidProviderBinding(
      "live provider grant has an invalid target or truth-point direction",
    )
  }
  for index in 0..<grant.mechanism_count() {
    match grant.mechanism_at(index) {
      Some(@session.Delay) | Some(@session.Reorder) =>
        raise ProviderFaultError::InvalidProviderBinding(
          "live held/reordered faults require measured hold timing support",
        )
      Some(_) => ()
      None =>
        raise ProviderFaultError::InvalidProviderBinding(
          "live provider grant mechanism index is invalid",
        )
    }
  }
  grant.claim_executor() catch {
    @session.SessionError::PermissionDenied(reason) =>
      raise ProviderFaultError::InvalidProviderBinding(reason)
    _ =>
      raise ProviderFaultError::InvalidProviderBinding(
        "live provider grant claim failed",
      )
  }
  {
    epoch_id: epoch.epoch_id(),
    epoch_generation: epoch.generation(),
    run_config_digest: epoch.config_digest(),
    truth_point: grant.truth_point(),
    direction: grant.direction(),
    target: grant.target(),
    plan_digest: grant.fault_plan_digest(),
    plan,
    live: Some({ grant, used_hits: 0, used_octets: 0 }),
  }
}

///|
pub fn ProviderFaultExecutor::apply(
  self : ProviderFaultExecutor,
  truth_point : @session.TruthPoint,
  direction : @session.FaultDirection,
  target : String,
  payload : Bytes,
  applied_at_ns : Int64,
) -> ProviderFaultOutcome raise Error {
  if self.live is Some(_) {
    raise ProviderFaultError::InvalidProviderBinding(
      "live provider output requires apply_recorded",
    )
  }
  self.apply_bound(truth_point, direction, target, payload, applied_at_ns)
}

///|
fn ProviderFaultExecutor::apply_bound(
  self : ProviderFaultExecutor,
  truth_point : @session.TruthPoint,
  direction : @session.FaultDirection,
  target : String,
  payload : Bytes,
  applied_at_ns : Int64,
) -> ProviderFaultOutcome raise Error {
  if truth_point != self.truth_point ||
    direction != self.direction ||
    target != self.target ||
    applied_at_ns < 0L ||
    !self.direction.matches_truth_point(self.truth_point) {
    raise ProviderFaultError::InvalidProviderBinding(
      "fault invocation does not match frozen provider binding",
    )
  }
  match self.live {
    Some(quota) => {
      if quota.grant.is_revoked() {
        raise ProviderFaultError::LiveFaultGrantRevoked
      }
      if quota.used_hits + 1 > quota.grant.max_hits() ||
        quota.used_octets + payload.length() > quota.grant.max_octets() {
        raise ProviderFaultError::LiveFaultQuotaExhausted(
          "provider input exceeds remaining live fault quota",
        )
      }
    }
    _ => ()
  }
  let outcome = self.plan.apply(payload, applied_at_ns)
  let frames : Array[Bytes] = []
  for index in 0..<outcome.frame_count() {
    guard outcome.frame_at(index) is Some(frame) else {
      raise ProviderFaultError::InvalidProviderBinding(
        "fault engine returned an invalid frame index",
      )
    }
    frames.push(frame)
  }
  let lineage = outcome.lineage()
  let (
    live_authorization_digest,
    live_scope_digest,
    live_used_hits,
    live_remaining_hits,
    live_used_octets,
    live_remaining_octets,
  ) = match (self.live, lineage) {
    (Some(quota), Some(actual_lineage)) => {
      let mechanism = actual_lineage.mechanism()
      if !provider_grant_contains_mechanism(quota.grant, mechanism) {
        raise ProviderFaultError::InvalidProviderBinding(
          "actual mechanism is outside live provider grant",
        )
      }
      if outcome.is_held() {
        raise ProviderFaultError::InvalidProviderBinding(
          "live held outcome requires measured hold timing support",
        )
      }
      quota.used_hits += 1
      quota.used_octets += payload.length()
      (
        Some(quota.grant.authorization_digest()),
        Some(quota.grant.scope_digest()),
        Some(quota.used_hits),
        Some(quota.grant.max_hits() - quota.used_hits),
        Some(quota.used_octets),
        Some(quota.grant.max_octets() - quota.used_octets),
      )
    }
    _ => (None, None, None, None, None, None)
  }
  {
    epoch_id: self.epoch_id,
    epoch_generation: self.epoch_generation,
    run_config_digest: self.run_config_digest,
    truth_point: self.truth_point,
    direction: self.direction,
    target: self.target,
    plan_digest: self.plan_digest,
    frames,
    lineage,
    held: outcome.is_held(),
    dropped: outcome.is_dropped(),
    applied_at_ns,
    completed_at_ns: applied_at_ns,
    live_authorization_digest,
    live_scope_digest,
    live_used_hits,
    live_remaining_hits,
    live_used_octets,
    live_remaining_octets,
    fact_claimed: false,
    recorded_fact: None,
  }
}

///|
/// Execute a live provider fault and return its output only after the exact
/// provider fact has been accepted and durably flushed by the recorder.
pub fn ProviderFaultExecutor::apply_recorded(
  self : ProviderFaultExecutor,
  recorder : SessionRecorder,
  truth_point : @session.TruthPoint,
  direction : @session.FaultDirection,
  target : String,
  payload : Bytes,
  applied_at_ns : Int64,
  task_id~ : Int,
  channel_id~ : Int,
  local_sequence~ : Int64,
  parent_event_id~ : Int64?,
) -> ProviderFaultOutcome raise Error {
  guard self.live is Some(live) else {
    raise ProviderFaultError::InvalidProviderBinding(
      "apply_recorded is reserved for live provider execution",
    )
  }
  guard recorder.recording_instance_authority is Some(authority) &&
    authority.matches_live_fault_provider(live.grant) else {
    raise ProviderFaultError::InvalidProviderBinding(
      "live provider output requires the unique Run Epoch recorder",
    )
  }
  let outcome = self.apply_bound(
    truth_point, direction, target, payload, applied_at_ns,
  )
  guard outcome.lineage is Some(_) else {
    raise ProviderFaultError::InvalidProviderBinding(
      "live provider execution must produce an actual fault outcome",
    )
  }
  let fact = outcome.claim_fact()
  match
    recorder.record_provider_fault_fact(
      fact,
      task_id~,
      channel_id~,
      local_sequence~,
      parent_event_id~,
    ) {
    Recorded(_) => recorder.flush_recorded()
    DroppedIncomplete(..) =>
      raise ProviderFaultError::InvalidProviderBinding(
        "fault output cannot be released after incomplete recording",
      )
  }
  outcome.recorded_fact = Some(fact)
  outcome
}

///|
pub fn ProviderFaultExecutor::release_ready(
  self : ProviderFaultExecutor,
  now_ns : Int64,
) -> Array[Bytes] raise Error {
  if self.live is Some(_) {
    raise ProviderFaultError::InvalidProviderBinding(
      "live held output cannot bypass recorded provider execution",
    )
  }
  self.plan.release_ready(now_ns)
}

///|
pub fn ProviderFaultExecutor::finish(
  self : ProviderFaultExecutor,
) -> Unit raise @fault.SessionFaultError {
  self.plan.finish()
}

///|
pub struct ProviderFaultOutcome {
  priv epoch_id : @session.EpochId
  priv epoch_generation : Int64
  priv run_config_digest : Int64
  priv truth_point : @session.TruthPoint
  priv direction : @session.FaultDirection
  priv target : String
  priv plan_digest : @session.FaultPlanDigest
  priv frames : Array[Bytes]
  priv lineage : @fault.FaultLineage?
  priv held : Bool
  priv dropped : Bool
  priv applied_at_ns : Int64
  priv completed_at_ns : Int64
  priv live_authorization_digest : Int64?
  priv live_scope_digest : Int64?
  priv live_used_hits : Int?
  priv live_remaining_hits : Int?
  priv live_used_octets : Int?
  priv live_remaining_octets : Int?
  priv mut fact_claimed : Bool
  priv mut recorded_fact : ProviderFaultFact?
}

///|
pub fn ProviderFaultOutcome::frame_count(self : ProviderFaultOutcome) -> Int {
  self.frames.length()
}

///|
pub fn ProviderFaultOutcome::frame_at(
  self : ProviderFaultOutcome,
  index : Int,
) -> Bytes? {
  if index < 0 || index >= self.frames.length() {
    None
  } else {
    Some(self.frames[index])
  }
}

///|
pub fn ProviderFaultOutcome::lineage(
  self : ProviderFaultOutcome,
) -> @fault.FaultLineage? {
  self.lineage
}

///|
pub fn ProviderFaultOutcome::is_held(self : ProviderFaultOutcome) -> Bool {
  self.held
}

///|
pub fn ProviderFaultOutcome::is_dropped(self : ProviderFaultOutcome) -> Bool {
  self.dropped
}

///|
pub fn ProviderFaultOutcome::recorded_fact(
  self : ProviderFaultOutcome,
) -> ProviderFaultFact? {
  self.recorded_fact
}

///|
pub fn ProviderFaultOutcome::claim_fact(
  self : ProviderFaultOutcome,
) -> ProviderFaultFact raise ProviderFaultError {
  if self.fact_claimed {
    raise ProviderFaultError::FaultFactAlreadyClaimed
  }
  guard self.lineage is Some(lineage) else {
    raise ProviderFaultError::InvalidProviderBinding(
      "unchanged forwarding cannot claim a fault fact",
    )
  }
  self.fact_claimed = true
  let output_digests : Array[Int64] = []
  for index in 0..<lineage.output_frame_digest_count() {
    guard lineage.output_frame_digest_at(index) is Some(digest) else {
      raise ProviderFaultError::InvalidProviderBinding(
        "fault lineage output digest index is invalid",
      )
    }
    output_digests.push(digest)
  }
  {
    epoch_id: self.epoch_id,
    epoch_generation: self.epoch_generation,
    run_config_digest: self.run_config_digest,
    truth_point: self.truth_point,
    direction: self.direction,
    target: self.target,
    plan_digest: self.plan_digest,
    input_digest: lineage.input_frame_digest(),
    output_digests,
    mechanism: lineage.mechanism(),
    step: lineage.step(),
    copied: lineage.copied(),
    held: self.held,
    dropped: self.dropped,
    applied_at_ns: self.applied_at_ns,
    completed_at_ns: self.completed_at_ns,
    live_authorization_digest: self.live_authorization_digest,
    live_scope_digest: self.live_scope_digest,
    live_used_hits: self.live_used_hits,
    live_remaining_hits: self.live_remaining_hits,
    live_used_octets: self.live_used_octets,
    live_remaining_octets: self.live_remaining_octets,
    trace_claimed: false,
  }
}

///|
pub struct ProviderFaultFact {
  priv epoch_id : @session.EpochId
  priv epoch_generation : Int64
  priv run_config_digest : Int64
  priv truth_point : @session.TruthPoint
  priv direction : @session.FaultDirection
  priv target : String
  priv plan_digest : @session.FaultPlanDigest
  priv input_digest : Int64
  priv output_digests : Array[Int64]
  priv mechanism : @session.FaultMechanism
  priv step : Int
  priv copied : Bool
  priv held : Bool
  priv dropped : Bool
  priv applied_at_ns : Int64
  priv completed_at_ns : Int64
  priv live_authorization_digest : Int64?
  priv live_scope_digest : Int64?
  priv live_used_hits : Int?
  priv live_remaining_hits : Int?
  priv live_used_octets : Int?
  priv live_remaining_octets : Int?
  priv mut trace_claimed : Bool
}

///|
pub fn ProviderFaultFact::epoch_id(self : ProviderFaultFact) -> Int64 {
  self.epoch_id.value()
}

///|
pub fn ProviderFaultFact::epoch_generation(self : ProviderFaultFact) -> Int64 {
  self.epoch_generation
}

///|
pub fn ProviderFaultFact::run_config_digest(self : ProviderFaultFact) -> Int64 {
  self.run_config_digest
}

///|
pub fn ProviderFaultFact::truth_point(
  self : ProviderFaultFact,
) -> @session.TruthPoint {
  self.truth_point
}

///|
pub fn ProviderFaultFact::direction(
  self : ProviderFaultFact,
) -> @session.FaultDirection {
  self.direction
}

///|
pub fn ProviderFaultFact::target(self : ProviderFaultFact) -> String {
  self.target
}

///|
pub fn ProviderFaultFact::plan_digest(self : ProviderFaultFact) -> Int64 {
  self.plan_digest.value()
}

///|
pub fn ProviderFaultFact::input_digest(self : ProviderFaultFact) -> Int64 {
  self.input_digest
}

///|
pub fn ProviderFaultFact::output_digest_count(self : ProviderFaultFact) -> Int {
  self.output_digests.length()
}

///|
pub fn ProviderFaultFact::output_digest_at(
  self : ProviderFaultFact,
  index : Int,
) -> Int64? {
  if index < 0 || index >= self.output_digests.length() {
    None
  } else {
    Some(self.output_digests[index])
  }
}

///|
pub fn ProviderFaultFact::mechanism(
  self : ProviderFaultFact,
) -> @session.FaultMechanism {
  self.mechanism
}

///|
pub fn ProviderFaultFact::step(self : ProviderFaultFact) -> Int {
  self.step
}

///|
pub fn ProviderFaultFact::copied(self : ProviderFaultFact) -> Bool {
  self.copied
}

///|
pub fn ProviderFaultFact::is_held(self : ProviderFaultFact) -> Bool {
  self.held
}

///|
pub fn ProviderFaultFact::is_dropped(self : ProviderFaultFact) -> Bool {
  self.dropped
}

///|
pub fn ProviderFaultFact::applied_at_ns(self : ProviderFaultFact) -> Int64 {
  self.applied_at_ns
}

///|
pub fn ProviderFaultFact::completed_at_ns(self : ProviderFaultFact) -> Int64 {
  self.completed_at_ns
}

///|
pub fn ProviderFaultFact::is_live(self : ProviderFaultFact) -> Bool {
  self.live_authorization_digest is Some(_)
}

///|
pub fn ProviderFaultFact::live_authorization_digest(
  self : ProviderFaultFact,
) -> Int64? {
  self.live_authorization_digest
}

///|
pub fn ProviderFaultFact::live_scope_digest(self : ProviderFaultFact) -> Int64? {
  self.live_scope_digest
}

///|
pub fn ProviderFaultFact::live_used_hits(self : ProviderFaultFact) -> Int? {
  self.live_used_hits
}

///|
pub fn ProviderFaultFact::live_remaining_hits(self : ProviderFaultFact) -> Int? {
  self.live_remaining_hits
}

///|
pub fn ProviderFaultFact::live_used_octets(self : ProviderFaultFact) -> Int? {
  self.live_used_octets
}

///|
pub fn ProviderFaultFact::live_remaining_octets(
  self : ProviderFaultFact,
) -> Int? {
  self.live_remaining_octets
}

///|
fn ProviderFaultFact::claim_trace(
  self : ProviderFaultFact,
) -> Unit raise ProviderFaultError {
  if self.trace_claimed {
    raise ProviderFaultError::FaultFactAlreadyClaimed
  }
  self.trace_claimed = true
}

///|
fn provider_grant_contains_mechanism(
  grant : @session.LiveFaultProviderGrant,
  mechanism : @session.FaultMechanism,
) -> Bool {
  for index in 0..<grant.mechanism_count() {
    if grant.mechanism_at(index) == Some(mechanism) {
      return true
    }
  }
  false
}
