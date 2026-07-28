///|
/// Closed, versioned capability vocabulary for Link Session epoch admission.

///|
pub struct CapabilitySchema {
  priv schema_id : String
  priv version : Int
}

///|
pub fn capability_schema_v1() -> CapabilitySchema {
  { schema_id: "lockwire.link-session-capability", version: 1 }
}

///|
pub fn CapabilitySchema::from_wire(
  schema_id~ : String,
  version~ : Int,
) -> CapabilitySchema {
  { schema_id, version }
}

///|
pub fn CapabilitySchema::schema_id(self : CapabilitySchema) -> String {
  self.schema_id
}

///|
pub fn CapabilitySchema::version(self : CapabilitySchema) -> Int {
  self.version
}

///|
pub struct LinkLimits {
  priv max_frame_octets : Int
  priv max_leases : Int
  priv max_in_flight : Int
  priv alignment_octets : Int
}

///|
pub fn LinkLimits::new(
  max_frame_octets~ : Int,
  max_leases~ : Int,
  max_in_flight~ : Int,
  alignment_octets? : Int = 1,
) -> LinkLimits raise SessionError {
  if max_frame_octets <= 0 ||
    max_leases <= 0 ||
    max_in_flight <= 0 ||
    max_in_flight > max_leases ||
    alignment_octets <= 0 {
    raise SessionError::InvalidLifecycle("invalid link limits")
  }
  { max_frame_octets, max_leases, max_in_flight, alignment_octets }
}

///|
pub fn LinkLimits::max_frame_octets(self : LinkLimits) -> Int {
  self.max_frame_octets
}

///|
pub fn LinkLimits::max_leases(self : LinkLimits) -> Int {
  self.max_leases
}

///|
pub fn LinkLimits::max_in_flight(self : LinkLimits) -> Int {
  self.max_in_flight
}

///|
pub fn LinkLimits::alignment_octets(self : LinkLimits) -> Int {
  self.alignment_octets
}

///|
pub struct TimingCapabilities {
  priv clock_domain : @clock.DomainId
  priv resolution_ns : Int64
  priv monotonic : Bool
  priv typed_deadline : Bool
}

///|
pub fn TimingCapabilities::new(
  clock_domain~ : @clock.DomainId,
  resolution_ns~ : Int64,
  monotonic~ : Bool,
  typed_deadline~ : Bool,
) -> TimingCapabilities raise SessionError {
  if clock_domain.name() == "" || resolution_ns <= 0L {
    raise SessionError::InvalidLifecycle("invalid timing capabilities")
  }
  { clock_domain, resolution_ns, monotonic, typed_deadline }
}

///|
pub fn TimingCapabilities::clock_domain(
  self : TimingCapabilities,
) -> @clock.DomainId {
  self.clock_domain
}

///|
pub fn TimingCapabilities::resolution_ns(self : TimingCapabilities) -> Int64 {
  self.resolution_ns
}

///|
pub fn TimingCapabilities::is_monotonic(self : TimingCapabilities) -> Bool {
  self.monotonic
}

///|
pub fn TimingCapabilities::has_typed_deadline(
  self : TimingCapabilities,
) -> Bool {
  self.typed_deadline
}

///|
pub(all) enum FaultMechanism {
  Delay
  Drop
  Corrupt
  Duplicate
  Reorder
} derive(Eq, Debug, Compare)

///|
pub struct DeterminismCapabilities {
  priv seeded_ordering : Bool
  priv strict_replay : Bool
  priv stable_digest : Bool
}

///|
pub fn DeterminismCapabilities::new(
  seeded_ordering~ : Bool,
  strict_replay~ : Bool,
  stable_digest~ : Bool,
) -> DeterminismCapabilities {
  { seeded_ordering, strict_replay, stable_digest }
}

///|
pub fn DeterminismCapabilities::has_seeded_ordering(
  self : DeterminismCapabilities,
) -> Bool {
  self.seeded_ordering
}

///|
pub fn DeterminismCapabilities::has_strict_replay(
  self : DeterminismCapabilities,
) -> Bool {
  self.strict_replay
}

///|
pub fn DeterminismCapabilities::has_stable_digest(
  self : DeterminismCapabilities,
) -> Bool {
  self.stable_digest
}

///|
pub struct SessionCapabilities {
  priv schema : CapabilitySchema
  priv family : LinkFamily
  priv limits : LinkLimits
  priv timing : TimingCapabilities
  priv truth_points : Array[TruthPoint]
  priv recording_policies : Array[RecordingPolicy]
  priv fault_mechanisms : Array[FaultMechanism]
  priv copy_paths : Array[CopyPath]
  priv determinism : DeterminismCapabilities
  priv execution_class : ExecutionClass
  priv digest : Int64
}

///|
pub fn SessionCapabilities::new(
  schema~ : CapabilitySchema,
  family~ : LinkFamily,
  limits~ : LinkLimits,
  timing~ : TimingCapabilities,
  truth_points~ : Array[TruthPoint],
  recording_policies~ : Array[RecordingPolicy],
  fault_mechanisms? : Array[FaultMechanism] = [],
  copy_paths~ : Array[CopyPath],
  determinism~ : DeterminismCapabilities,
  execution_class? : ExecutionClass = Offline,
) -> SessionCapabilities raise SessionError {
  if truth_points.is_empty() ||
    recording_policies.is_empty() ||
    copy_paths.is_empty() {
    raise SessionError::InvalidLifecycle(
      "capability sets must be explicitly non-empty",
    )
  }
  if has_duplicate_truth_points(truth_points) ||
    has_duplicate_recording_policies(recording_policies) ||
    has_duplicate_fault_mechanisms(fault_mechanisms) ||
    has_duplicate_copy_paths(copy_paths) {
    raise SessionError::InvalidLifecycle("capability sets contain duplicates")
  }
  let truth_points = canonical_truth_points(truth_points)
  let recording_policies = canonical_recording_policies(recording_policies)
  let fault_mechanisms = canonical_fault_mechanisms(fault_mechanisms)
  let copy_paths = canonical_copy_paths(copy_paths)
  let digest = session_capability_digest(
    schema, family, limits, timing, truth_points, recording_policies, fault_mechanisms,
    copy_paths, determinism, execution_class,
  )
  {
    schema,
    family,
    limits,
    timing,
    truth_points,
    recording_policies,
    fault_mechanisms,
    copy_paths,
    determinism,
    execution_class,
    digest,
  }
}

///|
pub fn SessionCapabilities::digest(self : SessionCapabilities) -> Int64 {
  self.digest
}

///|
pub fn SessionCapabilities::family(self : SessionCapabilities) -> LinkFamily {
  self.family
}

///|
pub fn SessionCapabilities::limits(self : SessionCapabilities) -> LinkLimits {
  self.limits
}

///|
pub fn SessionCapabilities::timing(
  self : SessionCapabilities,
) -> TimingCapabilities {
  self.timing
}

///|
pub fn SessionCapabilities::execution_class(
  self : SessionCapabilities,
) -> ExecutionClass {
  self.execution_class
}

///|
pub struct CapabilityRequirements {
  priv schema : CapabilitySchema
  priv family : LinkFamily
  priv minimum_frame_octets : Int
  priv minimum_leases : Int
  priv minimum_in_flight : Int
  priv required_truth_points : Array[TruthPoint]
  priv allowed_recording_policies : Array[RecordingPolicy]
  priv required_fault_mechanisms : Array[FaultMechanism]
  priv required_copy_paths : Array[CopyPath]
  priv require_monotonic : Bool
  priv require_typed_deadline : Bool
  priv require_seeded_ordering : Bool
  priv require_strict_replay : Bool
  priv required_execution_class : ExecutionClass
}

///|
pub fn CapabilityRequirements::minimum(
  family : LinkFamily,
) -> CapabilityRequirements {
  {
    schema: capability_schema_v1(),
    family,
    minimum_frame_octets: 1,
    minimum_leases: 1,
    minimum_in_flight: 1,
    required_truth_points: [ProtocolTx, ProtocolRx],
    allowed_recording_policies: [DigestOnly, Replayable, Forensic],
    required_fault_mechanisms: [],
    required_copy_paths: [MaterializedBytes],
    require_monotonic: true,
    require_typed_deadline: true,
    require_seeded_ordering: true,
    require_strict_replay: false,
    required_execution_class: Offline,
  }
}

///|
pub fn CapabilityRequirements::new(
  schema~ : CapabilitySchema,
  family~ : LinkFamily,
  minimum_frame_octets~ : Int,
  minimum_leases~ : Int,
  minimum_in_flight~ : Int,
  required_truth_points~ : Array[TruthPoint],
  allowed_recording_policies~ : Array[RecordingPolicy],
  required_fault_mechanisms? : Array[FaultMechanism] = [],
  required_copy_paths~ : Array[CopyPath],
  require_monotonic~ : Bool,
  require_typed_deadline~ : Bool,
  require_seeded_ordering~ : Bool,
  require_strict_replay? : Bool = false,
  required_execution_class? : ExecutionClass = Offline,
) -> CapabilityRequirements raise SessionError {
  if minimum_frame_octets <= 0 ||
    minimum_leases <= 0 ||
    minimum_in_flight <= 0 ||
    allowed_recording_policies.is_empty() ||
    required_copy_paths.is_empty() {
    raise SessionError::InvalidLifecycle("invalid capability requirements")
  }
  if has_duplicate_truth_points(required_truth_points) ||
    has_duplicate_recording_policies(allowed_recording_policies) ||
    has_duplicate_fault_mechanisms(required_fault_mechanisms) ||
    has_duplicate_copy_paths(required_copy_paths) {
    raise SessionError::InvalidLifecycle("requirement sets contain duplicates")
  }
  let required_truth_points = canonical_truth_points(required_truth_points)
  let allowed_recording_policies = canonical_recording_policies(
    allowed_recording_policies,
  )
  let required_fault_mechanisms = canonical_fault_mechanisms(
    required_fault_mechanisms,
  )
  let required_copy_paths = canonical_copy_paths(required_copy_paths)
  {
    schema,
    family,
    minimum_frame_octets,
    minimum_leases,
    minimum_in_flight,
    required_truth_points,
    allowed_recording_policies,
    required_fault_mechanisms,
    required_copy_paths,
    require_monotonic,
    require_typed_deadline,
    require_seeded_ordering,
    require_strict_replay,
    required_execution_class,
  }
}

///|
pub(all) enum CapabilityMismatchKind {
  UnknownCapabilitySchema(String, Int)
  UnknownRequirementSchema(String, Int)
  FamilyMismatch(LinkFamily, LinkFamily)
  FrameLimitTooSmall(Int, Int)
  LeaseLimitTooSmall(Int, Int)
  InFlightLimitTooSmall(Int, Int)
  MissingTruthPoint(TruthPoint)
  RecordingPolicyUnavailable
  MissingFaultMechanism(FaultMechanism)
  MissingCopyPath(CopyPath)
  MonotonicClockRequired
  TypedDeadlineRequired
  SeededOrderingRequired
  StrictReplayRequired
  ExecutionClassMismatch(ExecutionClass, ExecutionClass)
} derive(Eq, Debug)

///|
pub(all) struct CapabilityMismatch {
  reasons : Array[CapabilityMismatchKind]
} derive(Eq, Debug)

///|
pub struct NegotiatedCapabilities {
  priv source_capability_digest : Int64
  priv digest : Int64
  priv family : LinkFamily
  priv limits : LinkLimits
  priv timing : TimingCapabilities
  priv truth_points : Array[TruthPoint]
  priv recording_policies : Array[RecordingPolicy]
  priv fault_mechanisms : Array[FaultMechanism]
  priv copy_paths : Array[CopyPath]
  priv determinism : DeterminismCapabilities
  priv execution_class : ExecutionClass
}

///|
pub fn NegotiatedCapabilities::digest(self : NegotiatedCapabilities) -> Int64 {
  self.digest
}

///|
pub fn NegotiatedCapabilities::source_capability_digest(
  self : NegotiatedCapabilities,
) -> Int64 {
  self.source_capability_digest
}

///|
pub fn NegotiatedCapabilities::family(
  self : NegotiatedCapabilities,
) -> LinkFamily {
  self.family
}

///|
pub fn NegotiatedCapabilities::limits(
  self : NegotiatedCapabilities,
) -> LinkLimits {
  self.limits
}

///|
pub fn NegotiatedCapabilities::timing(
  self : NegotiatedCapabilities,
) -> TimingCapabilities {
  self.timing
}

///|
pub fn NegotiatedCapabilities::truth_point_count(
  self : NegotiatedCapabilities,
) -> Int {
  self.truth_points.length()
}

///|
pub fn NegotiatedCapabilities::truth_point_at(
  self : NegotiatedCapabilities,
  index : Int,
) -> TruthPoint? {
  if index < 0 || index >= self.truth_points.length() {
    None
  } else {
    Some(self.truth_points[index])
  }
}

///|
pub fn NegotiatedCapabilities::supports_recording(
  self : NegotiatedCapabilities,
  policy : RecordingPolicy,
) -> Bool {
  self.recording_policies.any(fn(item) { item == policy })
}

///|
pub fn NegotiatedCapabilities::recording_policy_count(
  self : NegotiatedCapabilities,
) -> Int {
  self.recording_policies.length()
}

///|
pub fn NegotiatedCapabilities::recording_policy_at(
  self : NegotiatedCapabilities,
  index : Int,
) -> RecordingPolicy? {
  if index < 0 || index >= self.recording_policies.length() {
    None
  } else {
    Some(self.recording_policies[index])
  }
}

///|
pub fn NegotiatedCapabilities::fault_mechanism_count(
  self : NegotiatedCapabilities,
) -> Int {
  self.fault_mechanisms.length()
}

///|
pub fn NegotiatedCapabilities::fault_mechanism_at(
  self : NegotiatedCapabilities,
  index : Int,
) -> FaultMechanism? {
  if index < 0 || index >= self.fault_mechanisms.length() {
    None
  } else {
    Some(self.fault_mechanisms[index])
  }
}

///|
pub fn NegotiatedCapabilities::supports_fault_mechanism(
  self : NegotiatedCapabilities,
  mechanism : FaultMechanism,
) -> Bool {
  self.fault_mechanisms.any(fn(item) { item == mechanism })
}

///|
pub fn NegotiatedCapabilities::supports_copy_path(
  self : NegotiatedCapabilities,
  path : CopyPath,
) -> Bool {
  self.copy_paths.any(fn(item) { item == path })
}

///|
pub fn NegotiatedCapabilities::execution_class(
  self : NegotiatedCapabilities,
) -> ExecutionClass {
  self.execution_class
}

///|
pub fn NegotiatedCapabilities::determinism(
  self : NegotiatedCapabilities,
) -> DeterminismCapabilities {
  self.determinism
}

///|
pub fn negotiate_capabilities(
  capabilities : SessionCapabilities,
  requirements : CapabilityRequirements,
) -> Result[NegotiatedCapabilities, CapabilityMismatch] {
  let reasons : Array[CapabilityMismatchKind] = []
  if !is_capability_schema_v1(capabilities.schema) {
    reasons.push(
      UnknownCapabilitySchema(
        capabilities.schema.schema_id(),
        capabilities.schema.version(),
      ),
    )
  }
  if !is_capability_schema_v1(requirements.schema) {
    reasons.push(
      UnknownRequirementSchema(
        requirements.schema.schema_id(),
        requirements.schema.version(),
      ),
    )
  }
  if capabilities.family != requirements.family {
    reasons.push(FamilyMismatch(requirements.family, capabilities.family))
  }
  if capabilities.limits.max_frame_octets < requirements.minimum_frame_octets {
    reasons.push(
      FrameLimitTooSmall(
        requirements.minimum_frame_octets,
        capabilities.limits.max_frame_octets,
      ),
    )
  }
  if capabilities.limits.max_leases < requirements.minimum_leases {
    reasons.push(
      LeaseLimitTooSmall(
        requirements.minimum_leases,
        capabilities.limits.max_leases,
      ),
    )
  }
  if capabilities.limits.max_in_flight < requirements.minimum_in_flight {
    reasons.push(
      InFlightLimitTooSmall(
        requirements.minimum_in_flight,
        capabilities.limits.max_in_flight,
      ),
    )
  }
  for required in requirements.required_truth_points {
    if !capabilities.truth_points.any(fn(item) { item == required }) {
      reasons.push(MissingTruthPoint(required))
    }
  }
  let recording_policies = canonical_recording_intersection(
    capabilities.recording_policies,
    requirements.allowed_recording_policies,
  )
  if recording_policies.is_empty() {
    reasons.push(RecordingPolicyUnavailable)
  }
  for required in requirements.required_fault_mechanisms {
    if !capabilities.fault_mechanisms.any(fn(item) { item == required }) {
      reasons.push(MissingFaultMechanism(required))
    }
  }
  for required in requirements.required_copy_paths {
    if !capabilities.copy_paths.any(fn(item) { item == required }) {
      reasons.push(MissingCopyPath(required))
    }
  }
  if requirements.require_monotonic && !capabilities.timing.monotonic {
    reasons.push(MonotonicClockRequired)
  }
  if requirements.require_typed_deadline && !capabilities.timing.typed_deadline {
    reasons.push(TypedDeadlineRequired)
  }
  if requirements.require_seeded_ordering &&
    !capabilities.determinism.seeded_ordering {
    reasons.push(SeededOrderingRequired)
  }
  if requirements.require_strict_replay &&
    !capabilities.determinism.strict_replay {
    reasons.push(StrictReplayRequired)
  }
  if requirements.required_execution_class is LiveCapable &&
    capabilities.execution_class is Offline {
    reasons.push(
      ExecutionClassMismatch(
        requirements.required_execution_class,
        capabilities.execution_class,
      ),
    )
  }
  if !reasons.is_empty() {
    return Err({ reasons, })
  }
  let truth_points = canonical_truth_intersection(
    capabilities.truth_points,
    requirements.required_truth_points,
  )
  let fault_mechanisms = canonical_fault_intersection(
    capabilities.fault_mechanisms,
    requirements.required_fault_mechanisms,
  )
  let copy_paths = canonical_copy_intersection(
    capabilities.copy_paths,
    requirements.required_copy_paths,
  )
  let digest = negotiated_capability_digest(
    capabilities.digest,
    requirements,
    truth_points,
    recording_policies,
    fault_mechanisms,
    copy_paths,
  )
  Ok({
    source_capability_digest: capabilities.digest,
    digest,
    family: capabilities.family,
    limits: capabilities.limits,
    timing: capabilities.timing,
    truth_points,
    recording_policies,
    fault_mechanisms,
    copy_paths,
    determinism: capabilities.determinism,
    execution_class: capabilities.execution_class,
  })
}

///|
pub(all) enum EvidenceLevel {
  Declared
  Observed
  Verified
} derive(Eq, Debug, Compare)

///|
pub struct CapabilityEvidence {
  priv capability_digest : Int64
  priv level : EvidenceLevel
  priv provenance : String
}

///|
pub fn CapabilityEvidence::new(
  capability_digest~ : Int64,
  level~ : EvidenceLevel,
  provenance~ : String,
) -> CapabilityEvidence raise SessionError {
  if capability_digest <= 0L || provenance == "" {
    raise SessionError::InvalidLifecycle("invalid capability evidence")
  }
  { capability_digest, level, provenance }
}

///|
pub fn CapabilityEvidence::level(self : CapabilityEvidence) -> EvidenceLevel {
  self.level
}

///|
pub fn CapabilityEvidence::capability_digest(
  self : CapabilityEvidence,
) -> Int64 {
  self.capability_digest
}

///|
pub fn CapabilityEvidence::provenance(self : CapabilityEvidence) -> String {
  self.provenance
}

///|
pub(all) enum AuthorizationMode {
  OfflineOnly
  LiveIo
  ManualAction
} derive(Eq, Debug, Compare)

///|
pub struct RunAuthorization {
  priv mode : AuthorizationMode
  priv authorization_id : String
  priv endpoint : String
  priv issued_at_ns : Int64
  priv expires_at_ns : Int64
  priv nonce : String
}

///|
pub fn RunAuthorization::offline() -> RunAuthorization {
  {
    mode: OfflineOnly,
    authorization_id: "offline",
    endpoint: "",
    issued_at_ns: 0L,
    expires_at_ns: 0L,
    nonce: "",
  }
}

///|
pub fn RunAuthorization::live_io(
  authorization_id~ : String,
  endpoint~ : String,
  issued_at_ns~ : Int64,
  expires_at_ns~ : Int64,
  nonce~ : String,
) -> RunAuthorization raise SessionError {
  if authorization_id == "" ||
    endpoint == "" ||
    nonce == "" ||
    issued_at_ns < 0L ||
    expires_at_ns <= issued_at_ns {
    raise SessionError::PermissionDenied("invalid live I/O authorization")
  }
  {
    mode: LiveIo,
    authorization_id,
    endpoint,
    issued_at_ns,
    expires_at_ns,
    nonce,
  }
}

///|
pub fn RunAuthorization::mode(self : RunAuthorization) -> AuthorizationMode {
  self.mode
}

///|
pub fn RunAuthorization::authorization_id(self : RunAuthorization) -> String {
  self.authorization_id
}

///|
pub fn RunAuthorization::endpoint(self : RunAuthorization) -> String {
  self.endpoint
}

///|
pub fn RunAuthorization::issued_at_ns(self : RunAuthorization) -> Int64 {
  self.issued_at_ns
}

///|
pub fn RunAuthorization::expires_at_ns(self : RunAuthorization) -> Int64 {
  self.expires_at_ns
}

///|
pub fn RunAuthorization::nonce(self : RunAuthorization) -> String {
  self.nonce
}

///|
fn is_capability_schema_v1(schema : CapabilitySchema) -> Bool {
  schema.schema_id == "lockwire.link-session-capability" && schema.version == 1
}

///|
fn session_capability_digest(
  schema : CapabilitySchema,
  family : LinkFamily,
  limits : LinkLimits,
  timing : TimingCapabilities,
  truth_points : Array[TruthPoint],
  recording_policies : Array[RecordingPolicy],
  fault_mechanisms : Array[FaultMechanism],
  copy_paths : Array[CopyPath],
  determinism : DeterminismCapabilities,
  execution_class : ExecutionClass,
) -> Int64 {
  let mut digest = digest_string(17L, schema.schema_id)
  digest = digest_mix(digest, Int64::from_int(schema.version))
  digest = digest_mix(digest, Int64::from_int(link_family_code(family)))
  digest = digest_mix(digest, Int64::from_int(limits.max_frame_octets))
  digest = digest_mix(digest, Int64::from_int(limits.max_leases))
  digest = digest_mix(digest, Int64::from_int(limits.max_in_flight))
  digest = digest_mix(digest, Int64::from_int(limits.alignment_octets))
  digest = digest_string(digest, timing.clock_domain.name())
  digest = digest_mix(digest, timing.resolution_ns)
  digest = digest_mix(digest, bool_code(timing.monotonic))
  digest = digest_mix(digest, bool_code(timing.typed_deadline))
  for point in canonical_truth_points(truth_points) {
    digest = digest_mix(digest, Int64::from_int(truth_point_code(point)))
  }
  for policy in canonical_recording_policies(recording_policies) {
    digest = digest_mix(digest, Int64::from_int(recording_policy_code(policy)))
  }
  for mechanism in canonical_fault_mechanisms(fault_mechanisms) {
    digest = digest_mix(
      digest,
      Int64::from_int(fault_mechanism_code(mechanism)),
    )
  }
  for path in canonical_copy_paths(copy_paths) {
    digest = digest_mix(digest, Int64::from_int(copy_path_code(path)))
  }
  digest = digest_mix(digest, bool_code(determinism.seeded_ordering))
  digest = digest_mix(digest, bool_code(determinism.strict_replay))
  digest = digest_mix(digest, bool_code(determinism.stable_digest))
  digest_mix(digest, Int64::from_int(execution_class_code(execution_class)))
}

///|
fn negotiated_capability_digest(
  capability_digest : Int64,
  requirements : CapabilityRequirements,
  truth_points : Array[TruthPoint],
  recording_policies : Array[RecordingPolicy],
  fault_mechanisms : Array[FaultMechanism],
  copy_paths : Array[CopyPath],
) -> Int64 {
  let mut digest = digest_mix(29L, capability_digest)
  digest = digest_mix(
    digest,
    Int64::from_int(requirements.minimum_frame_octets),
  )
  digest = digest_mix(digest, Int64::from_int(requirements.minimum_leases))
  digest = digest_mix(digest, Int64::from_int(requirements.minimum_in_flight))
  for point in truth_points {
    digest = digest_mix(digest, Int64::from_int(truth_point_code(point)))
  }
  for policy in recording_policies {
    digest = digest_mix(digest, Int64::from_int(recording_policy_code(policy)))
  }
  for mechanism in fault_mechanisms {
    digest = digest_mix(
      digest,
      Int64::from_int(fault_mechanism_code(mechanism)),
    )
  }
  for path in copy_paths {
    digest = digest_mix(digest, Int64::from_int(copy_path_code(path)))
  }
  digest = digest_mix(digest, bool_code(requirements.require_monotonic))
  digest = digest_mix(digest, bool_code(requirements.require_typed_deadline))
  digest = digest_mix(digest, bool_code(requirements.require_seeded_ordering))
  digest = digest_mix(digest, bool_code(requirements.require_strict_replay))
  digest_mix(
    digest,
    Int64::from_int(execution_class_code(requirements.required_execution_class)),
  )
}

///|
fn digest_string(initial : Int64, value : String) -> Int64 {
  let mut digest = initial
  let bytes = @utf8.encode(value)
  for index in 0..<bytes.length() {
    digest = digest_mix(digest, Int64::from_int(bytes[index].to_int()))
  }
  digest
}

///|
fn digest_mix(state : Int64, value : Int64) -> Int64 {
  let modulus = 1_000_000_007L
  let normalized = (value % modulus + modulus) % modulus
  (state * 131L + normalized + 1L) % modulus
}

///|
fn bool_code(value : Bool) -> Int64 {
  if value {
    1L
  } else {
    0L
  }
}

///|
fn canonical_truth_points(values : Array[TruthPoint]) -> Array[TruthPoint] {
  [ProtocolTx, WireTx, WireRx, ProtocolRx].filter(fn(item) {
    values.any(fn(value) { value == item })
  })
}

///|
fn canonical_recording_policies(
  values : Array[RecordingPolicy],
) -> Array[RecordingPolicy] {
  [DigestOnly, Replayable, Forensic].filter(fn(item) {
    values.any(fn(value) { value == item })
  })
}

///|
fn canonical_fault_mechanisms(
  values : Array[FaultMechanism],
) -> Array[FaultMechanism] {
  [Delay, Drop, Corrupt, Duplicate, Reorder].filter(fn(item) {
    values.any(fn(value) { value == item })
  })
}

///|
fn canonical_copy_paths(values : Array[CopyPath]) -> Array[CopyPath] {
  [
    MaterializedBytes,
    PooledCopy,
    BorrowedBuffer,
    DeviceOwnedBuffer,
    DmaMappedBuffer,
    RecordingCopy,
  ].filter(fn(item) { values.any(fn(value) { value == item }) })
}

///|
fn canonical_truth_intersection(
  available : Array[TruthPoint],
  required : Array[TruthPoint],
) -> Array[TruthPoint] {
  canonical_truth_points(required).filter(fn(item) {
    available.any(fn(value) { value == item })
  })
}

///|
fn canonical_recording_intersection(
  available : Array[RecordingPolicy],
  allowed : Array[RecordingPolicy],
) -> Array[RecordingPolicy] {
  canonical_recording_policies(allowed).filter(fn(item) {
    available.any(fn(value) { value == item })
  })
}

///|
fn canonical_fault_intersection(
  available : Array[FaultMechanism],
  required : Array[FaultMechanism],
) -> Array[FaultMechanism] {
  canonical_fault_mechanisms(required).filter(fn(item) {
    available.any(fn(value) { value == item })
  })
}

///|
fn canonical_copy_intersection(
  available : Array[CopyPath],
  required : Array[CopyPath],
) -> Array[CopyPath] {
  canonical_copy_paths(required).filter(fn(item) {
    available.any(fn(value) { value == item })
  })
}

///|
fn has_duplicate_truth_points(values : Array[TruthPoint]) -> Bool {
  canonical_truth_points(values).length() != values.length()
}

///|
fn has_duplicate_recording_policies(values : Array[RecordingPolicy]) -> Bool {
  canonical_recording_policies(values).length() != values.length()
}

///|
fn has_duplicate_fault_mechanisms(values : Array[FaultMechanism]) -> Bool {
  canonical_fault_mechanisms(values).length() != values.length()
}

///|
fn has_duplicate_copy_paths(values : Array[CopyPath]) -> Bool {
  canonical_copy_paths(values).length() != values.length()
}

///|
fn link_family_code(value : LinkFamily) -> Int {
  match value {
    Ethernet => 1
    Can => 2
    Serial => 3
  }
}

///|
fn truth_point_code(value : TruthPoint) -> Int {
  match value {
    ProtocolTx => 1
    WireTx => 2
    WireRx => 3
    ProtocolRx => 4
  }
}

///|
fn recording_policy_code(value : RecordingPolicy) -> Int {
  match value {
    DigestOnly => 1
    Replayable => 2
    Forensic => 3
  }
}

///|
fn fault_mechanism_code(value : FaultMechanism) -> Int {
  match value {
    Delay => 1
    Drop => 2
    Corrupt => 3
    Duplicate => 4
    Reorder => 5
  }
}

///|
fn copy_path_code(value : CopyPath) -> Int {
  match value {
    MaterializedBytes => 1
    PooledCopy => 2
    BorrowedBuffer => 3
    DeviceOwnedBuffer => 4
    DmaMappedBuffer => 5
    RecordingCopy => 6
  }
}

///|
fn execution_class_code(value : ExecutionClass) -> Int {
  match value {
    Offline => 1
    LiveCapable => 2
  }
}
