///|
/// Independent, one-shot authorization for live fault injection.

///|
pub(all) enum FaultDirection {
  FaultTx
  FaultRx
} derive(Eq, Debug, Compare)

///|
pub fn FaultDirection::matches_truth_point(
  self : FaultDirection,
  truth_point : TruthPoint,
) -> Bool {
  match self {
    FaultTx => truth_point is ProtocolTx || truth_point is WireTx
    FaultRx => truth_point is WireRx || truth_point is ProtocolRx
  }
}

///|
pub struct LiveFaultScope {
  priv truth_point : TruthPoint
  priv direction : FaultDirection
  priv target : String
  priv mechanisms : Array[FaultMechanism]
  priv max_hits : Int
  priv max_octets : Int
  priv max_hold_ns : Int64
  priv digest : Int64
}

///|
pub fn LiveFaultScope::new(
  truth_point~ : TruthPoint,
  direction~ : FaultDirection,
  target~ : String,
  mechanisms~ : Array[FaultMechanism],
  max_hits~ : Int,
  max_octets~ : Int,
  max_hold_ns~ : Int64,
) -> LiveFaultScope raise SessionError {
  if target == "" ||
    !direction.matches_truth_point(truth_point) ||
    mechanisms.is_empty() ||
    has_duplicate_fault_mechanisms(mechanisms) ||
    max_hits <= 0 ||
    max_octets <= 0 ||
    max_hold_ns < 0L {
    raise SessionError::PermissionDenied("invalid live fault scope")
  }
  let mechanisms = canonical_fault_mechanisms(mechanisms)
  {
    truth_point,
    direction,
    target,
    mechanisms,
    max_hits,
    max_octets,
    max_hold_ns,
    digest: live_fault_scope_digest(
      truth_point, direction, target, mechanisms, max_hits, max_octets, max_hold_ns,
    ),
  }
}

///|
pub fn LiveFaultScope::truth_point(self : LiveFaultScope) -> TruthPoint {
  self.truth_point
}

///|
pub fn LiveFaultScope::direction(self : LiveFaultScope) -> FaultDirection {
  self.direction
}

///|
pub fn LiveFaultScope::target(self : LiveFaultScope) -> String {
  self.target
}

///|
pub fn LiveFaultScope::max_hits(self : LiveFaultScope) -> Int {
  self.max_hits
}

///|
pub fn LiveFaultScope::max_octets(self : LiveFaultScope) -> Int {
  self.max_octets
}

///|
pub fn LiveFaultScope::max_hold_ns(self : LiveFaultScope) -> Int64 {
  self.max_hold_ns
}

///|
pub fn LiveFaultScope::mechanism_count(self : LiveFaultScope) -> Int {
  self.mechanisms.length()
}

///|
pub fn LiveFaultScope::mechanism_at(
  self : LiveFaultScope,
  index : Int,
) -> FaultMechanism? {
  if index < 0 || index >= self.mechanisms.length() {
    None
  } else {
    Some(self.mechanisms[index])
  }
}

///|
pub fn LiveFaultScope::digest(self : LiveFaultScope) -> Int64 {
  self.digest
}

///|
pub struct LiveFaultAuthorization {
  priv authorization_id : String
  priv epoch_id : EpochId
  priv run_config_digest : Int64
  priv backend_id : String
  priv endpoint : String
  priv fault_plan_digest : FaultPlanDigest
  priv scope_digest : Int64
  priv operator_identity : String
  priv authorization_source : String
  priv issued_at_ns : Int64
  priv expires_at_ns : Int64
  priv nonce : String
  priv digest : Int64
}

///|
pub fn LiveFaultAuthorization::new(
  authorization_id~ : String,
  epoch_id~ : EpochId,
  run_config_digest~ : Int64,
  backend_id~ : String,
  endpoint~ : String,
  fault_plan_digest~ : FaultPlanDigest,
  scope~ : LiveFaultScope,
  operator_identity~ : String,
  authorization_source~ : String,
  issued_at_ns~ : Int64,
  expires_at_ns~ : Int64,
  nonce~ : String,
) -> LiveFaultAuthorization raise SessionError {
  if authorization_id == "" ||
    run_config_digest <= 0L ||
    backend_id == "" ||
    endpoint == "" ||
    operator_identity == "" ||
    authorization_source == "" ||
    nonce == "" ||
    issued_at_ns < 0L ||
    expires_at_ns <= issued_at_ns {
    raise SessionError::PermissionDenied("invalid live fault authorization")
  }
  {
    authorization_id,
    epoch_id,
    run_config_digest,
    backend_id,
    endpoint,
    fault_plan_digest,
    scope_digest: scope.digest,
    operator_identity,
    authorization_source,
    issued_at_ns,
    expires_at_ns,
    nonce,
    digest: live_fault_authorization_digest(
      authorization_id,
      epoch_id,
      run_config_digest,
      backend_id,
      endpoint,
      fault_plan_digest,
      scope.digest,
      operator_identity,
      authorization_source,
      issued_at_ns,
      expires_at_ns,
      nonce,
    ),
  }
}

///|
pub fn LiveFaultAuthorization::digest(self : LiveFaultAuthorization) -> Int64 {
  self.digest
}

///|
pub fn LiveFaultAuthorization::authorization_id(
  self : LiveFaultAuthorization,
) -> String {
  self.authorization_id
}

///|
pub fn LiveFaultAuthorization::operator_identity(
  self : LiveFaultAuthorization,
) -> String {
  self.operator_identity
}

///|
pub fn LiveFaultAuthorization::authorization_source(
  self : LiveFaultAuthorization,
) -> String {
  self.authorization_source
}

///|
pub struct LiveFaultGrant {
  priv epoch_id : EpochId
  priv epoch_generation : Int64
  priv authorization_digest : Int64
  priv scope_digest : Int64
  priv nonce : String
}

///|
pub fn LiveFaultGrant::authorization_digest(self : LiveFaultGrant) -> Int64 {
  self.authorization_digest
}

///|
pub fn LiveFaultGrant::scope_digest(self : LiveFaultGrant) -> Int64 {
  self.scope_digest
}

///|
priv struct LiveFaultGrantState {
  grant : LiveFaultGrant
  scope : LiveFaultScope
  mut revoked : Bool
  mut provider_claimed : Bool
  provider_seal : LiveFaultProviderSeal
}

///|
pub fn[E, D] LinkSession::authorize_live_fault(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  authorization : LiveFaultAuthorization,
  requested_scope : LiveFaultScope,
  now_ns~ : Int64,
) -> LiveFaultGrant raise SessionError {
  let active = self.require_active_epoch(epoch)
  if !(active.config.execution is LiveRun) {
    raise SessionError::PermissionDenied(
      "live fault authorization cannot be used for an offline epoch",
    )
  }
  if !(active.config.recording_policy is Forensic) ||
    !decorator_pipeline_contains(
      active.config.decorator_pipeline,
      RecordingDecorator,
    ) {
    raise SessionError::PermissionDenied(
      "live fault injection requires Forensic Recording",
    )
  }
  if !decorator_pipeline_contains(
      active.config.decorator_pipeline,
      FaultDecorator,
    ) {
    raise SessionError::PermissionDenied(
      "live fault injection requires Fault decorator",
    )
  }
  guard active.config.fault_plan is Some(binding) else {
    raise SessionError::PermissionDenied(
      "live fault injection requires FaultPlanBinding",
    )
  }
  if authorization.epoch_id != active.config.epoch_id ||
    authorization.run_config_digest != active.config.config_digest ||
    authorization.backend_id != active.config.backend_id ||
    authorization.endpoint != active.config.endpoint ||
    authorization.fault_plan_digest != binding.digest() ||
    authorization.scope_digest != requested_scope.digest ||
    authorization.issued_at_ns > now_ns ||
    authorization.expires_at_ns <= now_ns {
    raise SessionError::PermissionDenied(
      "live fault authorization binding or time does not match epoch",
    )
  }
  if self.consumed_live_fault_nonces.contains(authorization.nonce) {
    raise SessionError::PermissionDenied(
      "live fault authorization nonce was already consumed",
    )
  }
  if !active.negotiated.truth_points.contains(requested_scope.truth_point) {
    raise SessionError::Unsupported("live fault truth point was not negotiated")
  }
  for mechanism in requested_scope.mechanisms {
    if !active.negotiated.supports_fault_mechanism(mechanism) ||
      !fault_binding_contains(binding, mechanism) {
      raise SessionError::Unsupported(
        "live fault mechanism was not negotiated and bound",
      )
    }
  }
  if active.live_fault_grant is Some(_) {
    raise SessionError::PermissionDenied(
      "Run Epoch already consumed a live fault authorization",
    )
  }
  self.consumed_live_fault_nonces.push(authorization.nonce)
  let grant : LiveFaultGrant = {
    epoch_id: active.config.epoch_id,
    epoch_generation: active.generation,
    authorization_digest: authorization.digest,
    scope_digest: requested_scope.digest,
    nonce: authorization.nonce,
  }
  active.live_fault_grant = Some({
    grant,
    scope: requested_scope,
    revoked: false,
    provider_claimed: false,
    provider_seal: { revoked: false, executor_claimed: false },
  })
  grant
}

///|
/// One-shot transfer of a live fault grant to the provider executor.
pub struct LiveFaultProviderGrant {
  priv epoch_id : EpochId
  priv epoch_generation : Int64
  priv run_config_digest : Int64
  priv fault_plan_digest : FaultPlanDigest
  priv authorization_digest : Int64
  priv scope_digest : Int64
  priv truth_point : TruthPoint
  priv direction : FaultDirection
  priv target : String
  priv mechanisms : Array[FaultMechanism]
  priv max_hits : Int
  priv max_octets : Int
  priv max_hold_ns : Int64
  priv seal : LiveFaultProviderSeal
  priv recording_instance_seal : RecordingInstanceSeal
}

///|
priv struct LiveFaultProviderSeal {
  mut revoked : Bool
  mut executor_claimed : Bool
}

///|
pub fn LiveFaultProviderGrant::epoch_id(
  self : LiveFaultProviderGrant,
) -> EpochId {
  self.epoch_id
}

///|
pub fn LiveFaultProviderGrant::epoch_generation(
  self : LiveFaultProviderGrant,
) -> Int64 {
  self.epoch_generation
}

///|
pub fn LiveFaultProviderGrant::run_config_digest(
  self : LiveFaultProviderGrant,
) -> Int64 {
  self.run_config_digest
}

///|
pub fn LiveFaultProviderGrant::fault_plan_digest(
  self : LiveFaultProviderGrant,
) -> FaultPlanDigest {
  self.fault_plan_digest
}

///|
pub fn LiveFaultProviderGrant::authorization_digest(
  self : LiveFaultProviderGrant,
) -> Int64 {
  self.authorization_digest
}

///|
pub fn LiveFaultProviderGrant::scope_digest(
  self : LiveFaultProviderGrant,
) -> Int64 {
  self.scope_digest
}

///|
pub fn LiveFaultProviderGrant::truth_point(
  self : LiveFaultProviderGrant,
) -> TruthPoint {
  self.truth_point
}

///|
pub fn LiveFaultProviderGrant::direction(
  self : LiveFaultProviderGrant,
) -> FaultDirection {
  self.direction
}

///|
pub fn LiveFaultProviderGrant::target(self : LiveFaultProviderGrant) -> String {
  self.target
}

///|
pub fn LiveFaultProviderGrant::mechanism_count(
  self : LiveFaultProviderGrant,
) -> Int {
  self.mechanisms.length()
}

///|
pub fn LiveFaultProviderGrant::mechanism_at(
  self : LiveFaultProviderGrant,
  index : Int,
) -> FaultMechanism? {
  if index < 0 || index >= self.mechanisms.length() {
    None
  } else {
    Some(self.mechanisms[index])
  }
}

///|
pub fn LiveFaultProviderGrant::max_hits(self : LiveFaultProviderGrant) -> Int {
  self.max_hits
}

///|
pub fn LiveFaultProviderGrant::max_octets(self : LiveFaultProviderGrant) -> Int {
  self.max_octets
}

///|
pub fn LiveFaultProviderGrant::max_hold_ns(
  self : LiveFaultProviderGrant,
) -> Int64 {
  self.max_hold_ns
}

///|
pub fn LiveFaultProviderGrant::is_revoked(
  self : LiveFaultProviderGrant,
) -> Bool {
  self.seal.revoked
}

///|
pub fn RecordingInstanceAuthority::matches_live_fault_provider(
  self : RecordingInstanceAuthority,
  grant : LiveFaultProviderGrant,
) -> Bool {
  if self.epoch_id != grant.epoch_id ||
    self.epoch_generation != grant.epoch_generation ||
    self.run_config_digest != grant.run_config_digest ||
    !(self.seal.state is RecordingInstanceBound) ||
    !(grant.recording_instance_seal.state is RecordingInstanceBound) {
    return false
  }
  self.seal.identity_probe = !self.seal.identity_probe
  if grant.recording_instance_seal.identity_probe != self.seal.identity_probe {
    return false
  }
  grant.recording_instance_seal.identity_probe = !grant.recording_instance_seal.identity_probe
  self.seal.identity_probe == grant.recording_instance_seal.identity_probe
}

///|
/// Consume this transferred grant for exactly one provider executor.
pub fn LiveFaultProviderGrant::claim_executor(
  self : LiveFaultProviderGrant,
) -> Unit raise SessionError {
  if self.seal.revoked {
    raise SessionError::PermissionDenied(
      "live fault provider grant was revoked",
    )
  }
  if self.seal.executor_claimed {
    raise SessionError::PermissionDenied(
      "live fault provider grant already owns an executor",
    )
  }
  self.seal.executor_claimed = true
}

///|
pub fn[E, D] LinkSession::claim_live_fault_provider(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  grant : LiveFaultGrant,
) -> LiveFaultProviderGrant raise SessionError {
  let state = self.require_live_fault_grant(epoch, grant)
  if state.provider_claimed {
    raise SessionError::PermissionDenied(
      "live fault grant was already transferred to a provider executor",
    )
  }
  guard epoch.fault_plan_digest() is Some(plan_digest) else {
    raise SessionError::PermissionDenied(
      "live fault provider requires a frozen FaultPlanDigest",
    )
  }
  if !(epoch.recording_instance_seal.state is RecordingInstanceBound) {
    raise SessionError::PermissionDenied(
      "live fault provider requires the unique Run Epoch recorder",
    )
  }
  state.provider_claimed = true
  {
    epoch_id: epoch.epoch_id(),
    epoch_generation: epoch.generation(),
    run_config_digest: epoch.config_digest(),
    fault_plan_digest: plan_digest,
    authorization_digest: state.grant.authorization_digest,
    scope_digest: state.grant.scope_digest,
    truth_point: state.scope.truth_point,
    direction: state.scope.direction,
    target: state.scope.target,
    mechanisms: state.scope.mechanisms.copy(),
    max_hits: state.scope.max_hits,
    max_octets: state.scope.max_octets,
    max_hold_ns: state.scope.max_hold_ns,
    seal: state.provider_seal,
    recording_instance_seal: epoch.recording_instance_seal,
  }
}

///|
/// Validate one proposed use against the frozen live-fault grant.
///
/// This remains a non-consuming preflight. B7 provider execution uses
/// `claim_live_fault_provider` so quota is consumed only by an actual bound
/// outcome; this method alone cannot produce a `LiveFaultFact`.
pub fn[E, D] LinkSession::validate_live_fault_use(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  grant : LiveFaultGrant,
  truth_point : TruthPoint,
  direction : FaultDirection,
  target : String,
  mechanism : FaultMechanism,
  frame_octets : Int,
  hold_ns : Int64,
) -> Unit raise SessionError {
  ignore(
    self.require_live_fault_use(
      epoch, grant, truth_point, direction, target, mechanism, frame_octets, hold_ns,
    ),
  )
}

///|
fn[E, D] LinkSession::require_live_fault_use(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  grant : LiveFaultGrant,
  truth_point : TruthPoint,
  direction : FaultDirection,
  target : String,
  mechanism : FaultMechanism,
  frame_octets : Int,
  hold_ns : Int64,
) -> LiveFaultGrantState raise SessionError {
  let state = self.require_live_fault_grant(epoch, grant)
  if truth_point != state.scope.truth_point ||
    direction != state.scope.direction ||
    target != state.scope.target ||
    !state.scope.mechanisms.contains(mechanism) ||
    frame_octets <= 0 ||
    hold_ns < 0L {
    raise SessionError::PermissionDenied(
      "live fault use exceeds exact authorized scope",
    )
  }
  if state.scope.max_hits < 1 ||
    frame_octets > state.scope.max_octets ||
    hold_ns > state.scope.max_hold_ns {
    raise SessionError::ResourceExhausted(
      "live fault authorization limit exhausted",
    )
  }
  state
}

///|
fn[E, D] LinkSession::require_live_fault_grant(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  grant : LiveFaultGrant,
) -> LiveFaultGrantState raise SessionError {
  let active = self.require_active_epoch(epoch)
  guard active.live_fault_grant is Some(state) else {
    raise SessionError::PermissionDenied(
      "live I/O grant cannot substitute live fault authorization",
    )
  }
  if grant.epoch_id != active.config.epoch_id ||
    grant.epoch_generation != active.generation ||
    grant.authorization_digest != state.grant.authorization_digest ||
    grant.scope_digest != state.grant.scope_digest ||
    grant.nonce != state.grant.nonce ||
    state.revoked {
    raise SessionError::PermissionDenied(
      "stale, foreign, or revoked live fault grant",
    )
  }
  state
}

///|
pub fn[E, D] LinkSession::revoke_live_fault_grant(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  grant : LiveFaultGrant,
) -> Unit raise SessionError {
  let active = self.require_active_epoch(epoch)
  guard active.live_fault_grant is Some(state) else {
    raise SessionError::PermissionDenied("no live fault grant to revoke")
  }
  if grant.epoch_id != active.config.epoch_id ||
    grant.epoch_generation != active.generation ||
    grant.authorization_digest != state.grant.authorization_digest ||
    grant.scope_digest != state.grant.scope_digest ||
    grant.nonce != state.grant.nonce {
    raise SessionError::PermissionDenied(
      "foreign live fault grant cannot be revoked",
    )
  }
  state.revoked = true
  state.provider_seal.revoked = true
}

///|
fn fault_binding_contains(
  binding : FaultPlanBinding,
  mechanism : FaultMechanism,
) -> Bool {
  for index in 0..<binding.required_mechanism_count() {
    if binding.required_mechanism_at(index) == Some(mechanism) {
      return true
    }
  }
  false
}

///|
fn live_fault_scope_digest(
  truth_point : TruthPoint,
  direction : FaultDirection,
  target : String,
  mechanisms : Array[FaultMechanism],
  max_hits : Int,
  max_octets : Int,
  max_hold_ns : Int64,
) -> Int64 {
  let mut digest = epoch_digest_mix(
    307L,
    Int64::from_int(truth_point_code(truth_point)),
  )
  digest = epoch_digest_mix(digest, if direction is FaultTx { 1L } else { 2L })
  digest = epoch_digest_string(digest, target)
  for mechanism in mechanisms {
    digest = epoch_digest_mix(
      digest,
      Int64::from_int(fault_mechanism_code(mechanism)),
    )
  }
  digest = epoch_digest_mix(digest, Int64::from_int(max_hits))
  digest = epoch_digest_mix(digest, Int64::from_int(max_octets))
  epoch_digest_mix(digest, max_hold_ns)
}

///|
fn live_fault_authorization_digest(
  authorization_id : String,
  epoch_id : EpochId,
  run_config_digest : Int64,
  backend_id : String,
  endpoint : String,
  fault_plan_digest : FaultPlanDigest,
  scope_digest : Int64,
  operator_identity : String,
  authorization_source : String,
  issued_at_ns : Int64,
  expires_at_ns : Int64,
  nonce : String,
) -> Int64 {
  let mut digest = epoch_digest_string(311L, authorization_id)
  digest = epoch_digest_mix(digest, epoch_id.value())
  digest = epoch_digest_mix(digest, run_config_digest)
  digest = epoch_digest_string(digest, backend_id)
  digest = epoch_digest_string(digest, endpoint)
  digest = epoch_digest_mix(digest, fault_plan_digest.value())
  digest = epoch_digest_mix(digest, scope_digest)
  digest = epoch_digest_string(digest, operator_identity)
  digest = epoch_digest_string(digest, authorization_source)
  digest = epoch_digest_mix(digest, issued_at_ns)
  digest = epoch_digest_mix(digest, expires_at_ns)
  epoch_digest_string(digest, nonce)
}
