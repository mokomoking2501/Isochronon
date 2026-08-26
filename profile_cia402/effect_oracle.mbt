///|
pub(all) suberror Cia402EffectOracleError {
  InvalidCia402EffectOracle(String)
} derive(Eq, Debug)

///|
priv enum Cia402EffectOracleContentDomain {
  Cia402EffectOracleIdentityContent
  Cia402EffectOracleEvidenceContent
  Cia402SafeOutputEffectExpectationContent
  Cia402EffectOracleRequestContent
  Cia402EffectOracleObservationContent
}

///|
impl @isocontent.ContentDomain for Cia402EffectOracleContentDomain with fn separator(
  self,
) {
  match self {
    Cia402EffectOracleIdentityContent =>
      "isochronon.cia402-effect-oracle-identity"
    Cia402EffectOracleEvidenceContent =>
      "isochronon.cia402-effect-oracle-evidence"
    Cia402SafeOutputEffectExpectationContent =>
      "isochronon.cia402-safe-output-effect-expectation"
    Cia402EffectOracleRequestContent =>
      "isochronon.cia402-effect-oracle-request"
    Cia402EffectOracleObservationContent =>
      "isochronon.cia402-effect-oracle-observation"
  }
}

///|
pub(all) enum Cia402EffectOracleEvidenceClass {
  IndependentPhysicalSensor
  IndependentHardwiredFeedback
  TransportEvidenceOnly
} derive(Eq, Debug)

///|
pub fn Cia402EffectOracleEvidenceClass::label(
  self : Cia402EffectOracleEvidenceClass,
) -> String {
  match self {
    IndependentPhysicalSensor => "independent-physical-sensor"
    IndependentHardwiredFeedback => "independent-hardwired-feedback"
    TransportEvidenceOnly => "transport-evidence-only"
  }
}

///|
/// Transport/provider/capture evidence remains useful diagnostic input, but it
/// is never sufficient to pass the physical safe-output effect scope.
pub fn Cia402EffectOracleEvidenceClass::physical_effect_eligible(
  self : Cia402EffectOracleEvidenceClass,
) -> Bool {
  match self {
    IndependentPhysicalSensor | IndependentHardwiredFeedback => true
    TransportEvidenceOnly => false
  }
}

///|
pub(all) enum Cia402SafeOutputEffect {
  NoObservedMotion
  DriveDisabledFeedback
} derive(Eq, Debug)

///|
pub fn Cia402SafeOutputEffect::label(self : Cia402SafeOutputEffect) -> String {
  match self {
    NoObservedMotion => "no-observed-motion"
    DriveDisabledFeedback => "drive-disabled-feedback"
  }
}

///|
pub fn Cia402EffectOracleEvidenceClass::supports_effect(
  self : Cia402EffectOracleEvidenceClass,
  effect : Cia402SafeOutputEffect,
) -> Bool {
  match (self, effect) {
    (IndependentPhysicalSensor, NoObservedMotion) => true
    (IndependentHardwiredFeedback, DriveDisabledFeedback) => true
    _ => false
  }
}

///|
pub struct Cia402EffectOracleIdentity {
  priv oracle_id : String
  priv revision : Int
  priv evidence_class : Cia402EffectOracleEvidenceClass
  priv binding_digest : String
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn Cia402EffectOracleIdentity::new(
  oracle_id~ : String,
  revision~ : Int,
  evidence_class~ : Cia402EffectOracleEvidenceClass,
  binding_digest~ : String,
) -> Cia402EffectOracleIdentity raise Cia402EffectOracleError {
  cia402_oracle_validate_token("oracle id", oracle_id, 128)
  if revision <= 0 || revision > 1_000_000 {
    raise InvalidCia402EffectOracle("oracle revision is out of range")
  }
  cia402_oracle_validate_digest("oracle binding", binding_digest)
  let builder = StringBuilder()
  for
    field in [
      "isochronon.cia402-effect-oracle-identity.v1",
      oracle_id,
      revision.to_string(),
      evidence_class.label(),
      binding_digest,
    ] {
    cia402_oracle_write_field(builder, field)
  }
  let canonical = @isocontent.CanonicalBytes::new(
    Cia402EffectOracleIdentityContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  ) catch {
    error => raise InvalidCia402EffectOracle("oracle identity: \{Repr(error)}")
  }
  {
    oracle_id,
    revision,
    evidence_class,
    binding_digest,
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn Cia402EffectOracleIdentity::oracle_id(
  self : Cia402EffectOracleIdentity,
) -> String {
  self.oracle_id
}

///|
pub fn Cia402EffectOracleIdentity::revision(
  self : Cia402EffectOracleIdentity,
) -> Int {
  self.revision
}

///|
pub fn Cia402EffectOracleIdentity::evidence_class(
  self : Cia402EffectOracleIdentity,
) -> Cia402EffectOracleEvidenceClass {
  self.evidence_class
}

///|
pub fn Cia402EffectOracleIdentity::binding_digest(
  self : Cia402EffectOracleIdentity,
) -> String {
  self.binding_digest
}

///|
pub fn Cia402EffectOracleIdentity::canonical_bytes(
  self : Cia402EffectOracleIdentity,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn Cia402EffectOracleIdentity::digest_hex(
  self : Cia402EffectOracleIdentity,
) -> String {
  self.digest
}

///|
/// Bounded opaque evidence emitted by the oracle deployment. The profile does
/// not interpret device transport bytes; it only makes the owner/schema/payload
/// join content-addressed so V1C can persist it beside the observation.
pub struct Cia402EffectOracleEvidence {
  priv owner : String
  priv schema_id : String
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn Cia402EffectOracleEvidence::new(
  owner~ : String,
  schema_id~ : String,
  canonical_bytes~ : Bytes,
) -> Cia402EffectOracleEvidence raise Cia402EffectOracleError {
  cia402_oracle_validate_token("oracle evidence owner", owner, 128)
  cia402_oracle_validate_token("oracle evidence schema", schema_id, 128)
  if canonical_bytes.is_empty() || canonical_bytes.length() > 64 * 1_024 {
    raise InvalidCia402EffectOracle(
      "oracle evidence payload is empty or exceeds 65536 octets",
    )
  }
  let owned = Bytes::from_array(canonical_bytes.to_array())
  let digest = cia402_oracle_evidence_digest(owner, schema_id, owned)
  { owner, schema_id, canonical_bytes: owned, digest }
}

///|
pub fn Cia402EffectOracleEvidence::from_canonical_bytes(
  owner~ : String,
  schema_id~ : String,
  canonical_bytes~ : Bytes,
  expected_digest~ : String,
) -> Cia402EffectOracleEvidence raise Cia402EffectOracleError {
  cia402_oracle_validate_digest("expected oracle evidence", expected_digest)
  let reopened = Cia402EffectOracleEvidence::new(
    owner~,
    schema_id~,
    canonical_bytes~,
  )
  if reopened.digest_hex() != expected_digest {
    raise InvalidCia402EffectOracle("oracle evidence digest mismatch")
  }
  reopened
}

///|
pub fn Cia402EffectOracleEvidence::owner(
  self : Cia402EffectOracleEvidence,
) -> String {
  self.owner
}

///|
pub fn Cia402EffectOracleEvidence::schema_id(
  self : Cia402EffectOracleEvidence,
) -> String {
  self.schema_id
}

///|
pub fn Cia402EffectOracleEvidence::canonical_bytes(
  self : Cia402EffectOracleEvidence,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn Cia402EffectOracleEvidence::digest_hex(
  self : Cia402EffectOracleEvidence,
) -> String {
  self.digest
}

///|
pub struct Cia402SafeOutputEffectExpectation {
  priv axis_id : String
  priv profile_manifest_digest : String
  priv safe_output_digest : String
  priv expected_effect : Cia402SafeOutputEffect
  priv oracle_identity_digest : String
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn Cia402SafeOutputEffectExpectation::new(
  axis_id~ : String,
  profile_manifest_digest~ : String,
  safe_output_digest~ : String,
  expected_effect~ : Cia402SafeOutputEffect,
  oracle~ : Cia402EffectOracleIdentity,
) -> Cia402SafeOutputEffectExpectation raise Cia402EffectOracleError {
  cia402_oracle_validate_token("axis id", axis_id, 128)
  cia402_oracle_validate_digest(
    "profile manifest digest", profile_manifest_digest,
  )
  cia402_oracle_validate_digest("safe output digest", safe_output_digest)
  if oracle.evidence_class().physical_effect_eligible() &&
    !oracle.evidence_class().supports_effect(expected_effect) {
    raise InvalidCia402EffectOracle(
      "oracle evidence class cannot observe the expected physical effect",
    )
  }
  let oracle_identity_digest = oracle.digest_hex()
  let builder = StringBuilder()
  for
    field in [
      "isochronon.cia402-safe-output-effect-expectation.v1",
      axis_id,
      profile_manifest_digest,
      safe_output_digest,
      expected_effect.label(),
      oracle_identity_digest,
    ] {
    cia402_oracle_write_field(builder, field)
  }
  let canonical = @isocontent.CanonicalBytes::new(
    Cia402SafeOutputEffectExpectationContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  ) catch {
    error =>
      raise InvalidCia402EffectOracle("effect expectation: \{Repr(error)}")
  }
  {
    axis_id,
    profile_manifest_digest,
    safe_output_digest,
    expected_effect,
    oracle_identity_digest,
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn Cia402SafeOutputEffectExpectation::axis_id(
  self : Cia402SafeOutputEffectExpectation,
) -> String {
  self.axis_id
}

///|
pub fn Cia402SafeOutputEffectExpectation::profile_manifest_digest(
  self : Cia402SafeOutputEffectExpectation,
) -> String {
  self.profile_manifest_digest
}

///|
pub fn Cia402SafeOutputEffectExpectation::safe_output_digest(
  self : Cia402SafeOutputEffectExpectation,
) -> String {
  self.safe_output_digest
}

///|
pub fn Cia402SafeOutputEffectExpectation::expected_effect(
  self : Cia402SafeOutputEffectExpectation,
) -> Cia402SafeOutputEffect {
  self.expected_effect
}

///|
pub fn Cia402SafeOutputEffectExpectation::oracle_identity_digest(
  self : Cia402SafeOutputEffectExpectation,
) -> String {
  self.oracle_identity_digest
}

///|
pub fn Cia402SafeOutputEffectExpectation::canonical_bytes(
  self : Cia402SafeOutputEffectExpectation,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn Cia402SafeOutputEffectExpectation::digest_hex(
  self : Cia402SafeOutputEffectExpectation,
) -> String {
  self.digest
}

///|
pub struct Cia402SafeOutputEffectOracleRequest {
  priv session_id : String
  priv runnable_digest : String
  priv program_digest : String
  priv safety_manifest_digest : String
  priv expectation : Cia402SafeOutputEffectExpectation
  priv observation_clock_domain : String
  priv observation_not_before_ns : Int64
  priv observation_deadline_ns : Int64
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::new(
  session_id~ : String,
  runnable_digest~ : String,
  program_digest~ : String,
  safety_manifest_digest~ : String,
  expectation~ : Cia402SafeOutputEffectExpectation,
  observation_clock_domain~ : String,
  observation_not_before_ns~ : Int64,
  observation_deadline_ns~ : Int64,
) -> Cia402SafeOutputEffectOracleRequest raise Cia402EffectOracleError {
  cia402_oracle_validate_token("session id", session_id, 256)
  cia402_oracle_validate_digest("runnable digest", runnable_digest)
  cia402_oracle_validate_digest("program digest", program_digest)
  cia402_oracle_validate_digest(
    "safety manifest digest", safety_manifest_digest,
  )
  cia402_oracle_validate_token(
    "observation clock domain", observation_clock_domain, 128,
  )
  if observation_not_before_ns < 0L ||
    observation_deadline_ns <= observation_not_before_ns {
    raise InvalidCia402EffectOracle("observation window is empty or invalid")
  }
  let builder = StringBuilder()
  for
    field in [
      "isochronon.cia402-effect-oracle-request.v1",
      session_id,
      runnable_digest,
      program_digest,
      safety_manifest_digest,
      expectation.digest_hex(),
      observation_clock_domain,
      observation_not_before_ns.to_string(),
      observation_deadline_ns.to_string(),
    ] {
    cia402_oracle_write_field(builder, field)
  }
  let canonical = @isocontent.CanonicalBytes::new(
    Cia402EffectOracleRequestContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  ) catch {
    error => raise InvalidCia402EffectOracle("oracle request: \{Repr(error)}")
  }
  {
    session_id,
    runnable_digest,
    program_digest,
    safety_manifest_digest,
    expectation,
    observation_clock_domain,
    observation_not_before_ns,
    observation_deadline_ns,
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::session_id(
  self : Cia402SafeOutputEffectOracleRequest,
) -> String {
  self.session_id
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::runnable_digest(
  self : Cia402SafeOutputEffectOracleRequest,
) -> String {
  self.runnable_digest
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::program_digest(
  self : Cia402SafeOutputEffectOracleRequest,
) -> String {
  self.program_digest
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::safety_manifest_digest(
  self : Cia402SafeOutputEffectOracleRequest,
) -> String {
  self.safety_manifest_digest
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::expectation(
  self : Cia402SafeOutputEffectOracleRequest,
) -> Cia402SafeOutputEffectExpectation {
  self.expectation
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::observation_clock_domain(
  self : Cia402SafeOutputEffectOracleRequest,
) -> String {
  self.observation_clock_domain
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::observation_not_before_ns(
  self : Cia402SafeOutputEffectOracleRequest,
) -> Int64 {
  self.observation_not_before_ns
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::observation_deadline_ns(
  self : Cia402SafeOutputEffectOracleRequest,
) -> Int64 {
  self.observation_deadline_ns
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::canonical_bytes(
  self : Cia402SafeOutputEffectOracleRequest,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::digest_hex(
  self : Cia402SafeOutputEffectOracleRequest,
) -> String {
  self.digest
}

///|
pub(all) enum Cia402SafeOutputEffectObservationStatus {
  EffectConfirmed
  EffectContradicted
  EffectNotObserved
} derive(Eq, Debug)

///|
pub fn Cia402SafeOutputEffectObservationStatus::label(
  self : Cia402SafeOutputEffectObservationStatus,
) -> String {
  match self {
    EffectConfirmed => "confirmed"
    EffectContradicted => "contradicted"
    EffectNotObserved => "not-observed"
  }
}

///|
pub struct Cia402SafeOutputEffectObservation {
  priv request_digest : String
  priv oracle_identity_digest : String
  priv status : Cia402SafeOutputEffectObservationStatus
  priv observed_at_ns : Int64
  priv evidence_digest : String?
  priv detail : String
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn Cia402SafeOutputEffectObservation::new(
  request~ : Cia402SafeOutputEffectOracleRequest,
  oracle~ : Cia402EffectOracleIdentity,
  status~ : Cia402SafeOutputEffectObservationStatus,
  observed_at_ns~ : Int64,
  evidence_digest~ : String?,
  detail~ : String,
) -> Cia402SafeOutputEffectObservation raise Cia402EffectOracleError {
  if request.expectation().oracle_identity_digest() != oracle.digest_hex() {
    raise InvalidCia402EffectOracle(
      "observation oracle does not match the requested expectation",
    )
  }
  if observed_at_ns < request.observation_not_before_ns() ||
    observed_at_ns > request.observation_deadline_ns() {
    raise InvalidCia402EffectOracle(
      "observation instant is outside the request",
    )
  }
  let detail_bytes = @utf8.encode(detail)
  if detail_bytes.is_empty() || detail_bytes.length() > 1_024 {
    raise InvalidCia402EffectOracle("observation detail is empty or too large")
  }
  match (status, evidence_digest) {
    (EffectConfirmed | EffectContradicted, Some(value)) =>
      cia402_oracle_validate_digest("external evidence digest", value)
    (EffectConfirmed | EffectContradicted, None) =>
      raise InvalidCia402EffectOracle(
        "confirmed or contradicted observation requires external evidence",
      )
    (EffectNotObserved, Some(value)) =>
      cia402_oracle_validate_digest("diagnostic evidence digest", value)
    (EffectNotObserved, None) => ()
  }
  let request_digest = request.digest_hex()
  let oracle_identity_digest = oracle.digest_hex()
  let builder = StringBuilder()
  for
    field in [
      "isochronon.cia402-effect-oracle-observation.v1",
      request_digest,
      oracle_identity_digest,
      status.label(),
      observed_at_ns.to_string(),
      evidence_digest.unwrap_or(""),
      detail,
    ] {
    cia402_oracle_write_field(builder, field)
  }
  let canonical = @isocontent.CanonicalBytes::new(
    Cia402EffectOracleObservationContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  ) catch {
    error =>
      raise InvalidCia402EffectOracle("oracle observation: \{Repr(error)}")
  }
  {
    request_digest,
    oracle_identity_digest,
    status,
    observed_at_ns,
    evidence_digest,
    detail,
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn Cia402SafeOutputEffectObservation::request_digest(
  self : Cia402SafeOutputEffectObservation,
) -> String {
  self.request_digest
}

///|
pub fn Cia402SafeOutputEffectObservation::oracle_identity_digest(
  self : Cia402SafeOutputEffectObservation,
) -> String {
  self.oracle_identity_digest
}

///|
pub fn Cia402SafeOutputEffectObservation::status(
  self : Cia402SafeOutputEffectObservation,
) -> Cia402SafeOutputEffectObservationStatus {
  self.status
}

///|
pub fn Cia402SafeOutputEffectObservation::observed_at_ns(
  self : Cia402SafeOutputEffectObservation,
) -> Int64 {
  self.observed_at_ns
}

///|
pub fn Cia402SafeOutputEffectObservation::evidence_digest(
  self : Cia402SafeOutputEffectObservation,
) -> String? {
  self.evidence_digest
}

///|
pub fn Cia402SafeOutputEffectObservation::detail(
  self : Cia402SafeOutputEffectObservation,
) -> String {
  self.detail
}

///|
pub fn Cia402SafeOutputEffectObservation::canonical_bytes(
  self : Cia402SafeOutputEffectObservation,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn Cia402SafeOutputEffectObservation::digest_hex(
  self : Cia402SafeOutputEffectObservation,
) -> String {
  self.digest
}

///|
fn Cia402SafeOutputEffectObservation::matches(
  self : Cia402SafeOutputEffectObservation,
  request : Cia402SafeOutputEffectOracleRequest,
  oracle : Cia402EffectOracleIdentity,
) -> Bool {
  self.status == EffectConfirmed &&
  self.request_digest == request.digest_hex() &&
  self.oracle_identity_digest == oracle.digest_hex() &&
  request.expectation().oracle_identity_digest() == oracle.digest_hex() &&
  oracle
  .evidence_class()
  .supports_effect(request.expectation().expected_effect()) &&
  self.evidence_digest is Some(_)
}

///|
pub struct Cia402SafeOutputEffectOracleResult {
  priv observation : Cia402SafeOutputEffectObservation
  priv evidence : Cia402EffectOracleEvidence?
}

///|
pub fn Cia402SafeOutputEffectOracleResult::new(
  observation~ : Cia402SafeOutputEffectObservation,
  evidence~ : Cia402EffectOracleEvidence?,
) -> Cia402SafeOutputEffectOracleResult raise Cia402EffectOracleError {
  match (observation.status(), observation.evidence_digest(), evidence) {
    (EffectConfirmed | EffectContradicted, Some(digest), Some(artifact)) =>
      if artifact.digest_hex() != digest {
        raise InvalidCia402EffectOracle(
          "oracle observation does not match its evidence artifact",
        )
      }
    (EffectConfirmed | EffectContradicted, _, _) =>
      raise InvalidCia402EffectOracle(
        "confirmed or contradicted result requires exact evidence",
      )
    (EffectNotObserved, None, None) => ()
    (EffectNotObserved, Some(digest), Some(artifact)) =>
      if artifact.digest_hex() != digest {
        raise InvalidCia402EffectOracle(
          "not-observed diagnostic evidence does not match",
        )
      }
    (EffectNotObserved, _, _) =>
      raise InvalidCia402EffectOracle(
        "not-observed result has an incomplete evidence join",
      )
  }
  { observation, evidence }
}

///|
pub fn Cia402SafeOutputEffectOracleResult::observation(
  self : Cia402SafeOutputEffectOracleResult,
) -> Cia402SafeOutputEffectObservation {
  self.observation
}

///|
pub fn Cia402SafeOutputEffectOracleResult::evidence(
  self : Cia402SafeOutputEffectOracleResult,
) -> Cia402EffectOracleEvidence? {
  self.evidence
}

///|
pub fn Cia402SafeOutputEffectOracleResult::physical_effect_pass_eligible(
  self : Cia402SafeOutputEffectOracleResult,
  request : Cia402SafeOutputEffectOracleRequest,
  oracle : Cia402EffectOracleIdentity,
) -> Bool {
  self.observation.matches(request, oracle) &&
  self.evidence is Some(artifact) &&
  self.observation.evidence_digest() == Some(artifact.digest_hex())
}

///|
pub(open) trait Cia402SafeOutputEffectOraclePort {
  fn observe(Self, Cia402SafeOutputEffectOracleRequest) -> Cia402SafeOutputEffectOracleResult raise Cia402EffectOracleError
}

///|
fn cia402_oracle_validate_token(
  label : String,
  value : String,
  max_octets : Int,
) -> Unit raise Cia402EffectOracleError {
  let bytes = @utf8.encode(value)
  if bytes.is_empty() || bytes.length() > max_octets {
    raise InvalidCia402EffectOracle("\{label} is empty or too large")
  }
  for byte in bytes {
    let value = byte.to_int()
    if value < 0x21 || value > 0x7e {
      raise InvalidCia402EffectOracle("\{label} is not a bounded ASCII token")
    }
  }
}

///|
fn cia402_oracle_validate_digest(
  label : String,
  value : String,
) -> Unit raise Cia402EffectOracleError {
  let bytes = @utf8.encode(value)
  if bytes.length() != 64 {
    raise InvalidCia402EffectOracle("\{label} is not a SHA-256 hex digest")
  }
  for byte in bytes {
    let value = byte.to_int()
    if !((value >= 0x30 && value <= 0x39) || (value >= 0x61 && value <= 0x66)) {
      raise InvalidCia402EffectOracle("\{label} is not lowercase SHA-256 hex")
    }
  }
}

///|
fn cia402_oracle_write_field(builder : StringBuilder, value : String) -> Unit {
  builder.write_string(@utf8.encode(value).length().to_string())
  builder.write_char(':')
  builder.write_string(value)
}

///|
fn cia402_oracle_evidence_digest(
  owner : String,
  schema_id : String,
  payload : Bytes,
) -> String {
  let bytes : Array[Byte] = []
  cia402_oracle_append_u32(bytes, @utf8.encode(owner).length())
  bytes.push_iter(@utf8.encode(owner).iter())
  cia402_oracle_append_u32(bytes, @utf8.encode(schema_id).length())
  bytes.push_iter(@utf8.encode(schema_id).iter())
  cia402_oracle_append_u32(bytes, payload.length())
  bytes.push_iter(payload.iter())
  try! @isocontent.CanonicalBytes::new(
    Cia402EffectOracleEvidenceContent,
    schema_version=1,
    Bytes::from_array(bytes),
  )
  .digest()
  .to_hex()
}

///|
fn cia402_oracle_append_u32(output : Array[Byte], value : Int) -> Unit {
  output.push((value >> 24).to_byte())
  output.push((value >> 16).to_byte())
  output.push((value >> 8).to_byte())
  output.push(value.to_byte())
}
