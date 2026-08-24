///|
pub fn package_id() -> String {
  "lockwire/runtime"
}

///|
pub(all) suberror BackendError {
  InvalidIdentity(String)
  InvalidCapabilities(String)
  DuplicateRegistration(String)
  MissingRegistration(String)
  BackendModeMismatch
  BackendNotOpen
  BackendAlreadyOpen
  BackendClosed
  InvalidLease(String)
  LeaseCapacityExceeded
  LeaseAlreadySubmitted
  LeaseAlreadyReleased
  TooManyLeases
  DrainIncomplete
  NativeExecutionDenied
  WaitDeadlineElapsed(Int64, Int64)
  DriverFailure(String)
  TraceFailure(String)
  FaultFailure(String)
} derive(Eq, Debug)

///|
pub struct BackendId {
  priv value : String
}

///|
pub fn BackendId::new(value : String) -> BackendId raise BackendError {
  if !valid_identity(value) {
    raise InvalidIdentity(value)
  }
  { value, }
}

///|
pub fn BackendId::value(self : BackendId) -> String {
  self.value
}

///|
pub fn BackendId::equals(self : BackendId, other : BackendId) -> Bool {
  self.value == other.value
}

///|
pub(all) enum BufferCopyCapability {
  Copied
  PoolBacked
  HardwareZeroCopy
} derive(Eq, Debug)

///|
pub fn BufferCopyCapability::label(self : BufferCopyCapability) -> String {
  match self {
    Copied => "copied"
    PoolBacked => "pool-backed"
    HardwareZeroCopy => "hardware-zero-copy"
  }
}

///|
pub struct BackendCapabilities {
  priv max_frame_octets : Int
  priv max_tx_leases : Int
  priv max_rx_leases : Int
  priv minimum_wire_octets : Int
  priv copy_capability : BufferCopyCapability
  priv deterministic : Bool
  priv live_io : Bool
}

///|
pub fn BackendCapabilities::new(
  max_frame_octets~ : Int,
  max_tx_leases~ : Int,
  max_rx_leases~ : Int,
  minimum_wire_octets~ : Int,
  copy_capability~ : BufferCopyCapability,
  deterministic~ : Bool,
  live_io~ : Bool,
) -> BackendCapabilities raise BackendError {
  if max_frame_octets <= 0 || max_tx_leases <= 0 || max_rx_leases <= 0 {
    raise InvalidCapabilities("frame and lease limits must be positive")
  }
  if minimum_wire_octets < 0 || minimum_wire_octets > max_frame_octets {
    raise InvalidCapabilities("minimum wire length is outside frame limits")
  }
  {
    max_frame_octets,
    max_tx_leases,
    max_rx_leases,
    minimum_wire_octets,
    copy_capability,
    deterministic,
    live_io,
  }
}

///|
pub fn BackendCapabilities::max_frame_octets(self : BackendCapabilities) -> Int {
  self.max_frame_octets
}

///|
pub fn BackendCapabilities::max_tx_leases(self : BackendCapabilities) -> Int {
  self.max_tx_leases
}

///|
pub fn BackendCapabilities::max_rx_leases(self : BackendCapabilities) -> Int {
  self.max_rx_leases
}

///|
pub fn BackendCapabilities::minimum_wire_octets(
  self : BackendCapabilities,
) -> Int {
  self.minimum_wire_octets
}

///|
pub fn BackendCapabilities::copy_capability(
  self : BackendCapabilities,
) -> BufferCopyCapability {
  self.copy_capability
}

///|
pub fn BackendCapabilities::is_deterministic(
  self : BackendCapabilities,
) -> Bool {
  self.deterministic
}

///|
pub fn BackendCapabilities::has_live_io(self : BackendCapabilities) -> Bool {
  self.live_io
}

///|
pub(all) enum RxDirection {
  Ingress
  Egress
  UnknownDirection
} derive(Eq, Debug)

///|
pub fn RxDirection::label(self : RxDirection) -> String {
  match self {
    Ingress => "ingress"
    Egress => "egress"
    UnknownDirection => "unknown"
  }
}

///|
pub(all) enum RxBufferProvenance {
  CopiedBuffer
  PoolBackedBuffer
  HardwareZeroCopyBuffer
} derive(Eq, Debug)

///|
pub fn RxBufferProvenance::label(self : RxBufferProvenance) -> String {
  match self {
    CopiedBuffer => "copied"
    PoolBackedBuffer => "pool-backed"
    HardwareZeroCopyBuffer => "hardware-zero-copy"
  }
}

///|
/// Transport-owned RX facts. The payload and every exported byte view are
/// defensive copies; protocol meaning remains outside Lockwire.
pub struct RxObservation {
  priv payload : Bytes
  priv captured_length : Int
  priv original_length : Int
  priv logical_length : Int
  priv timestamp : @clock.DomainInstant
  priv direction : RxDirection
  priv backend_sequence : Int64
  priv provenance : RxBufferProvenance
}

///|
pub fn RxObservation::new(
  payload~ : Bytes,
  captured_length~ : Int,
  original_length~ : Int,
  logical_length~ : Int,
  timestamp~ : @clock.DomainInstant,
  direction~ : RxDirection,
  backend_sequence~ : Int64,
  provenance~ : RxBufferProvenance,
) -> RxObservation raise BackendError {
  if payload.is_empty() ||
    captured_length != payload.length() ||
    logical_length <= 0 ||
    logical_length > captured_length ||
    original_length < captured_length ||
    backend_sequence <= 0L {
    raise InvalidLease("RX observation lengths/sequence are invalid")
  }
  {
    payload: runtime_copy_bytes(payload),
    captured_length,
    original_length,
    logical_length,
    timestamp,
    direction,
    backend_sequence,
    provenance,
  }
}

///|
pub fn RxObservation::payload(self : RxObservation) -> Bytes {
  runtime_copy_bytes(self.payload)
}

///|
pub fn RxObservation::captured_length(self : RxObservation) -> Int {
  self.captured_length
}

///|
pub fn RxObservation::original_length(self : RxObservation) -> Int {
  self.original_length
}

///|
pub fn RxObservation::logical_length(self : RxObservation) -> Int {
  self.logical_length
}

///|
pub fn RxObservation::timestamp(self : RxObservation) -> @clock.DomainInstant {
  self.timestamp
}

///|
pub fn RxObservation::direction(self : RxObservation) -> RxDirection {
  self.direction
}

///|
pub fn RxObservation::backend_sequence(self : RxObservation) -> Int64 {
  self.backend_sequence
}

///|
pub fn RxObservation::provenance(self : RxObservation) -> RxBufferProvenance {
  self.provenance
}

///|
pub fn RxObservation::with_copied_payload(
  self : RxObservation,
  payload : Bytes,
) -> RxObservation raise BackendError {
  RxObservation::new(
    payload~,
    captured_length=payload.length(),
    original_length=payload.length(),
    logical_length=payload.length(),
    timestamp=self.timestamp,
    direction=self.direction,
    backend_sequence=self.backend_sequence,
    provenance=CopiedBuffer,
  )
}

///|
/// Target-owned driver operations captured by one explicit registration.
///
/// Bytes are deliberately below the public lease seam. Protocol consumers only
/// acquire/write/submit and poll/read/release leases through LinkBackend.
pub struct BackendDriver {
  priv open_fn : () -> Unit raise BackendError
  priv delay_fn : (@core.Duration) -> Unit raise BackendError
  priv submit_fn : (Bytes) -> Unit raise BackendError
  priv poll_fn : (@clock.DomainInstant) -> RxObservation? raise BackendError
  priv drain_fn : () -> Unit raise BackendError
  priv close_fn : () -> Unit raise BackendError
  priv now_fn : () -> @clock.DomainInstant
}

///|
pub fn BackendDriver::new(
  open_fn~ : () -> Unit raise BackendError,
  delay_fn~ : (@core.Duration) -> Unit raise BackendError,
  submit_fn~ : (Bytes) -> Unit raise BackendError,
  poll_fn~ : (@clock.DomainInstant) -> RxObservation? raise BackendError,
  drain_fn~ : () -> Unit raise BackendError,
  close_fn~ : () -> Unit raise BackendError,
  now_fn~ : () -> @clock.DomainInstant,
) -> BackendDriver {
  { open_fn, delay_fn, submit_fn, poll_fn, drain_fn, close_fn, now_fn }
}

///|
pub(all) enum ResolvedBackendBindingDomain {
  ResolvedBackendBindingContent
}

///|
impl @isocontent.ContentDomain for ResolvedBackendBindingDomain with fn separator(
  _self,
) {
  "lockwire.resolved-backend-binding"
}

///|
/// Immutable run-before-start backend selection. Backends own the canonical
/// configuration schema, while runtime owns identity/version pinning.
pub struct ResolvedBackendBinding {
  priv backend_id : BackendId
  priv interface_version : Int
  priv schema_id : String
  priv canonical_config : Bytes
  priv digest : @isocontent.ContentDigest[ResolvedBackendBindingDomain]
}

///|
pub fn ResolvedBackendBinding::new(
  backend_id~ : BackendId,
  interface_version~ : Int,
  schema_id~ : String,
  canonical_config~ : Bytes,
) -> ResolvedBackendBinding raise BackendError {
  if interface_version <= 0 ||
    !valid_identity(schema_id) ||
    canonical_config.length() > 1024 * 1024 {
    raise InvalidIdentity("resolved backend binding identity is invalid")
  }
  let config = runtime_copy_bytes(canonical_config)
  let builder = StringBuilder::new()
  runtime_canonical_field(builder, "backend", backend_id.value())
  runtime_canonical_field(
    builder,
    "interface-version",
    interface_version.to_string(),
  )
  runtime_canonical_field(builder, "schema", schema_id)
  let prefix = @utf8.encode(builder.to_string())
  let bytes : Array[Byte] = []
  for byte in prefix {
    bytes.push(byte)
  }
  for byte in config {
    bytes.push(byte)
  }
  let canonical = try! @isocontent.CanonicalBytes::new(
    ResolvedBackendBindingContent,
    schema_version=1,
    Bytes::from_array(bytes),
  )
  {
    backend_id,
    interface_version,
    schema_id,
    canonical_config: config,
    digest: canonical.digest(),
  }
}

///|
pub fn ResolvedBackendBinding::for_static_registration(
  backend_id~ : BackendId,
  interface_version~ : Int,
) -> ResolvedBackendBinding raise BackendError {
  ResolvedBackendBinding::new(
    backend_id~,
    interface_version~,
    schema_id="lockwire.static-binding.v1",
    canonical_config=b"",
  )
}

///|
pub fn ResolvedBackendBinding::backend_id(
  self : ResolvedBackendBinding,
) -> BackendId {
  self.backend_id
}

///|
pub fn ResolvedBackendBinding::interface_version(
  self : ResolvedBackendBinding,
) -> Int {
  self.interface_version
}

///|
pub fn ResolvedBackendBinding::schema_id(
  self : ResolvedBackendBinding,
) -> String {
  self.schema_id
}

///|
pub fn ResolvedBackendBinding::canonical_config(
  self : ResolvedBackendBinding,
) -> Bytes {
  runtime_copy_bytes(self.canonical_config)
}

///|
pub fn ResolvedBackendBinding::digest(
  self : ResolvedBackendBinding,
) -> @isocontent.ContentDigest[ResolvedBackendBindingDomain] {
  self.digest
}

///|
pub struct BackendRegistration {
  priv id : BackendId
  priv interface_version : Int
  priv mode : @core.BackendMode
  priv clock_domain : @clock.DomainId
  priv capabilities : BackendCapabilities
  priv construct_fn : (Int64, ResolvedBackendBinding) -> BackendDriver raise BackendError
}

///|
pub fn BackendRegistration::new(
  id~ : BackendId,
  interface_version~ : Int,
  mode~ : @core.BackendMode,
  clock_domain~ : @clock.DomainId,
  capabilities~ : BackendCapabilities,
  construct_fn~ : (Int64, ResolvedBackendBinding) -> BackendDriver raise BackendError,
) -> BackendRegistration raise BackendError {
  if interface_version <= 0 {
    raise InvalidCapabilities("backend interface version must be positive")
  }
  if clock_domain.name() == "" {
    raise InvalidCapabilities("backend clock domain must not be empty")
  }
  if mode != @core.NativeMode && capabilities.has_live_io() {
    raise InvalidCapabilities("only native mode may declare live I/O")
  }
  { id, interface_version, mode, clock_domain, capabilities, construct_fn }
}

///|
fn BackendRegistration::validate_binding(
  self : BackendRegistration,
  binding : ResolvedBackendBinding,
) -> Unit raise BackendError {
  if !self.id.equals(binding.backend_id()) ||
    self.interface_version != binding.interface_version() {
    raise InvalidIdentity(
      "resolved backend binding does not match registration",
    )
  }
}

///|
pub fn BackendRegistration::id(self : BackendRegistration) -> BackendId {
  self.id
}

///|
pub fn BackendRegistration::interface_version(
  self : BackendRegistration,
) -> Int {
  self.interface_version
}

///|
pub fn BackendRegistration::mode(
  self : BackendRegistration,
) -> @core.BackendMode {
  self.mode
}

///|
pub fn BackendRegistration::clock_domain(
  self : BackendRegistration,
) -> @clock.DomainId {
  self.clock_domain
}

///|
pub fn BackendRegistration::capabilities(
  self : BackendRegistration,
) -> BackendCapabilities {
  self.capabilities
}

///|
pub(all) enum BackendCatalogDomain {
  BackendCatalogContent
}

///|
impl @isocontent.ContentDomain for BackendCatalogDomain with fn separator(_self) {
  "lockwire.backend-catalog"
}

///|
pub struct BackendCatalog {
  priv registrations : Array[BackendRegistration]
  priv digest : @isocontent.ContentDigest[BackendCatalogDomain]
}

///|
pub fn BackendCatalog::new(
  registrations : Array[BackendRegistration],
) -> BackendCatalog raise BackendError {
  if registrations.is_empty() {
    raise InvalidCapabilities("backend catalog must not be empty")
  }
  let copy = registrations.copy()
  for index, registration in copy {
    for other_index in (index + 1)..<copy.length() {
      if registration.id().equals(copy[other_index].id()) {
        raise DuplicateRegistration(registration.id().value())
      }
    }
  }
  let entries : Array[String] = []
  for registration in copy {
    entries.push(registration_canonical_entry(registration))
  }
  sort_strings(entries)
  let builder = StringBuilder::new()
  for entry in entries {
    runtime_canonical_field(builder, "registration", entry)
  }
  let canonical = try! @isocontent.CanonicalBytes::new(
    BackendCatalogContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  { registrations: copy, digest: canonical.digest() }
}

///|
pub fn BackendCatalog::count(self : BackendCatalog) -> Int {
  self.registrations.length()
}

///|
pub fn BackendCatalog::digest(
  self : BackendCatalog,
) -> @isocontent.ContentDigest[BackendCatalogDomain] {
  self.digest
}

///|
pub fn BackendCatalog::resolve(
  self : BackendCatalog,
  id : BackendId,
) -> BackendRegistration raise BackendError {
  for registration in self.registrations {
    if registration.id().equals(id) {
      return registration
    }
  }
  raise MissingRegistration(id.value())
}

///|
pub struct RunConfiguration {
  priv session_id : String
  priv generation : Int64
  priv backend_id : BackendId
  priv backend_mode : @core.BackendMode
  priv backend_catalog_digest : @isocontent.ContentDigest[BackendCatalogDomain]
  priv backend_binding : ResolvedBackendBinding
  priv clock_domain : @clock.DomainId
  priv fault_program : @fault.FaultProgram
  priv fault_permit : @fault.FaultPermit?
  priv allow_native_execution : Bool
  priv decorator_order : Array[@trace.TraceDecoratorStage]
  priv digest : @isocontent.ContentDigest[@trace.RunConfigurationDomain]
}

///|
pub fn RunConfiguration::new(
  session_id~ : String,
  generation~ : Int64,
  backend_id~ : BackendId,
  catalog~ : BackendCatalog,
  fault_program~ : @fault.FaultProgram,
  fault_permit~ : @fault.FaultPermit?,
  allow_native_execution~ : Bool,
  backend_binding? : ResolvedBackendBinding? = None,
) -> RunConfiguration raise BackendError {
  if session_id == "" || generation <= 0L {
    raise InvalidIdentity("run session/generation is invalid")
  }
  let registration = catalog.resolve(backend_id)
  let resolved_binding = match backend_binding {
    Some(binding) => binding
    None => {
      if registration.capabilities().has_live_io() {
        raise InvalidIdentity(
          "live backend requires an explicit resolved binding",
        )
      }
      ResolvedBackendBinding::for_static_registration(
        backend_id=registration.id(),
        interface_version=registration.interface_version(),
      )
    }
  }
  registration.validate_binding(resolved_binding)
  let backend_catalog_digest = catalog.digest()
  if registration.mode() != @core.NativeMode && allow_native_execution {
    raise BackendModeMismatch
  }
  match fault_permit {
    Some(permit) => {
      if registration.mode() != @core.NativeMode ||
        !registration.capabilities().has_live_io() ||
        fault_program.rule_count() == 0 {
        raise FaultFailure(
          "fault permit is only valid for a live fault program",
        )
      }
      if permit.backend_id() != registration.id().value() ||
        permit.session_id() != session_id ||
        permit.generation() != generation ||
        permit.program_digest().to_hex() != fault_program.digest().to_hex() {
        raise FaultFailure("fault permit does not match run configuration")
      }
    }
    None => ()
  }
  let decorator_order = @trace.fixed_trace_decorator_order()
  let clock_domain = registration.clock_domain()
  let canonical = canonical_run_configuration(
    session_id, generation, registration, backend_catalog_digest, fault_program,
    fault_permit, allow_native_execution, decorator_order, resolved_binding,
  )
  {
    session_id,
    generation,
    backend_id,
    backend_mode: registration.mode(),
    backend_catalog_digest,
    backend_binding: resolved_binding,
    clock_domain,
    fault_program,
    fault_permit,
    allow_native_execution,
    decorator_order,
    digest: @trace.run_configuration_digest(canonical),
  }
}

///|
pub fn RunConfiguration::session_id(self : RunConfiguration) -> String {
  self.session_id
}

///|
pub fn RunConfiguration::generation(self : RunConfiguration) -> Int64 {
  self.generation
}

///|
pub fn RunConfiguration::backend_id(self : RunConfiguration) -> BackendId {
  self.backend_id
}

///|
pub fn RunConfiguration::backend_mode(
  self : RunConfiguration,
) -> @core.BackendMode {
  self.backend_mode
}

///|
pub fn RunConfiguration::backend_catalog_digest(
  self : RunConfiguration,
) -> @isocontent.ContentDigest[BackendCatalogDomain] {
  self.backend_catalog_digest
}

///|
pub fn RunConfiguration::backend_binding(
  self : RunConfiguration,
) -> ResolvedBackendBinding {
  self.backend_binding
}

///|
pub fn RunConfiguration::clock_domain(
  self : RunConfiguration,
) -> @clock.DomainId {
  self.clock_domain
}

///|
pub fn RunConfiguration::decorator_order(
  self : RunConfiguration,
) -> Array[@trace.TraceDecoratorStage] {
  self.decorator_order.copy()
}

///|
pub fn RunConfiguration::fault_enabled(self : RunConfiguration) -> Bool {
  self.fault_program.rule_count() > 0
}

///|
pub fn RunConfiguration::digest(
  self : RunConfiguration,
) -> @isocontent.ContentDigest[@trace.RunConfigurationDomain] {
  self.digest
}

///|
pub(all) enum LeaseState {
  LeaseAcquired
  LeaseSubmitted
  LeaseReleased
} derive(Eq, Debug)

///|
struct TxLeaseRecord {
  id : Int64
  mut state : LeaseState
}

///|
struct RxLeaseRecord {
  id : Int64
  mut state : LeaseState
}

///|
pub struct TxLease {
  priv lease_owner : Array[Unit]
  priv backend_generation : Int64
  priv id : Int64
  priv capacity : Int
  priv buffer : Array[Byte]
  priv mut logical_length : Int
  priv mut wire_length : Int
  priv mut trace_parent_id : Int64?
  priv mut state : LeaseState
}

///|
pub fn TxLease::id(self : TxLease) -> Int64 {
  self.id
}

///|
pub fn TxLease::capacity(self : TxLease) -> Int {
  self.capacity
}

///|
pub fn TxLease::used_octets(self : TxLease) -> Int {
  self.logical_length
}

///|
pub fn TxLease::logical_length(self : TxLease) -> Int {
  self.logical_length
}

///|
pub fn TxLease::wire_length(self : TxLease) -> Int {
  self.wire_length
}

///|
pub fn TxLease::tailroom(self : TxLease) -> Int {
  self.capacity - self.wire_length
}

///|
pub fn TxLease::state(self : TxLease) -> LeaseState {
  self.state
}

///|
pub fn TxLease::write(
  self : TxLease,
  payload : Bytes,
) -> Unit raise BackendError {
  if self.state != LeaseAcquired {
    raise InvalidLease("TX lease is not writable")
  }
  if self.buffer.length() + payload.length() > self.capacity {
    raise LeaseCapacityExceeded
  }
  for byte in payload {
    self.buffer.push(byte)
  }
  self.logical_length = self.buffer.length()
  self.wire_length = self.logical_length
}

///|
pub struct RxLease {
  priv lease_owner : Array[Unit]
  priv backend_generation : Int64
  priv id : Int64
  priv mut observation : RxObservation
  priv mut trace_parent_id : Int64?
  priv mut state : LeaseState
}

///|
pub fn RxLease::id(self : RxLease) -> Int64 {
  self.id
}

///|
pub fn RxLease::octet_count(self : RxLease) -> Int {
  self.observation.logical_length()
}

///|
pub fn RxLease::read(self : RxLease) -> Bytes raise BackendError {
  if self.state != LeaseAcquired {
    raise InvalidLease("RX lease is no longer readable")
  }
  self.observation.payload()
}

///|
pub fn RxLease::observation(self : RxLease) -> RxObservation raise BackendError {
  if self.state != LeaseAcquired {
    raise InvalidLease("RX lease is no longer observable")
  }
  self.observation
}

///|
pub fn RxLease::state(self : RxLease) -> LeaseState {
  self.state
}

///|
pub(all) enum LinkBackendState {
  BackendPrepared
  BackendOpened
  BackendDraining
  BackendClosedState
} derive(Eq, Debug)

///|
pub struct LinkBackend {
  priv id : BackendId
  priv generation : Int64
  priv mode : @core.BackendMode
  priv clock_domain : @clock.DomainId
  priv capabilities : BackendCapabilities
  priv driver : BackendDriver
  priv lease_owner : Array[Unit]
  priv tx_records : Array[TxLeaseRecord]
  priv rx_records : Array[RxLeaseRecord]
  priv mut next_lease_id : Int64
  priv mut state : LinkBackendState
}

///|
fn BackendRegistration::construct(
  self : BackendRegistration,
  generation : Int64,
  binding : ResolvedBackendBinding,
) -> LinkBackend raise BackendError {
  self.validate_binding(binding)
  {
    id: self.id,
    generation,
    mode: self.mode,
    clock_domain: self.clock_domain,
    capabilities: self.capabilities,
    driver: (self.construct_fn)(generation, binding),
    lease_owner: [],
    tx_records: [],
    rx_records: [],
    next_lease_id: 1L,
    state: BackendPrepared,
  }
}

///|
pub fn LinkBackend::id(self : LinkBackend) -> BackendId {
  self.id
}

///|
pub fn LinkBackend::mode(self : LinkBackend) -> @core.BackendMode {
  self.mode
}

///|
pub fn LinkBackend::capabilities(self : LinkBackend) -> BackendCapabilities {
  self.capabilities
}

///|
pub fn LinkBackend::state(self : LinkBackend) -> LinkBackendState {
  self.state
}

///|
pub fn LinkBackend::now(self : LinkBackend) -> @clock.DomainInstant {
  (self.driver.now_fn)()
}

///|
fn LinkBackend::delay(
  self : LinkBackend,
  duration : @core.Duration,
) -> Unit raise BackendError {
  self.require_open()
  if duration.ns() < 0L {
    raise InvalidCapabilities("backend delay must not be negative")
  }
  (self.driver.delay_fn)(duration)
}

///|
pub fn LinkBackend::open(self : LinkBackend) -> Unit raise BackendError {
  match self.state {
    BackendPrepared => {
      (self.driver.open_fn)()
      if (self.driver.now_fn)().domain() != self.clock_domain {
        (self.driver.close_fn)()
        self.state = BackendClosedState
        raise InvalidCapabilities(
          "backend clock domain differs from its registration",
        )
      }
      self.state = BackendOpened
    }
    BackendOpened => raise BackendAlreadyOpen
    BackendDraining | BackendClosedState => raise BackendClosed
  }
}

///|
pub fn LinkBackend::acquire_tx(
  self : LinkBackend,
  capacity : Int,
) -> TxLease raise BackendError {
  self.require_open()
  if capacity <= 0 || capacity > self.capabilities.max_frame_octets() {
    raise InvalidLease("TX capacity is outside backend limits")
  }
  if self.outstanding_tx_count() >= self.capabilities.max_tx_leases() {
    raise TooManyLeases
  }
  let id = self.next_lease_id
  self.next_lease_id += 1L
  self.tx_records.push({ id, state: LeaseAcquired })
  {
    lease_owner: self.lease_owner,
    backend_generation: self.generation,
    id,
    capacity,
    buffer: [],
    logical_length: 0,
    wire_length: 0,
    trace_parent_id: None,
    state: LeaseAcquired,
  }
}

///|
pub fn LinkBackend::submit_tx(
  self : LinkBackend,
  lease : TxLease,
) -> Unit raise BackendError {
  self.require_open()
  if !physical_equal(lease.lease_owner, self.lease_owner) ||
    lease.backend_generation != self.generation ||
    lease.state != LeaseAcquired {
    raise InvalidLease("TX lease generation/state mismatch")
  }
  guard self.tx_record_index(lease.id) is Some(index) else {
    raise InvalidLease("TX lease is not owned by this backend")
  }
  if self.tx_records[index].state != LeaseAcquired {
    raise LeaseAlreadySubmitted
  }
  if lease.buffer.is_empty() {
    raise InvalidLease("empty TX lease cannot be submitted")
  }
  let minimum_wire_octets = self.capabilities.minimum_wire_octets()
  if lease.buffer.length() < minimum_wire_octets {
    if lease.capacity < minimum_wire_octets {
      raise LeaseCapacityExceeded
    }
    while lease.buffer.length() < minimum_wire_octets {
      lease.buffer.push(b'\x00')
    }
  }
  lease.wire_length = lease.buffer.length()
  self.tx_records[index].state = LeaseSubmitted
  lease.state = LeaseSubmitted
  (self.driver.submit_fn)(Bytes::from_array(lease.buffer))
}

///|
fn LinkBackend::consume_tx(
  self : LinkBackend,
  lease : TxLease,
) -> Bytes raise BackendError {
  self.require_open()
  if !physical_equal(lease.lease_owner, self.lease_owner) ||
    lease.backend_generation != self.generation ||
    lease.state != LeaseAcquired {
    raise InvalidLease("TX lease owner/generation/state mismatch")
  }
  guard self.tx_record_index(lease.id) is Some(index) else {
    raise InvalidLease("TX lease is not owned by this backend")
  }
  if self.tx_records[index].state != LeaseAcquired {
    raise LeaseAlreadySubmitted
  }
  if lease.buffer.is_empty() {
    raise InvalidLease("empty TX lease cannot be consumed")
  }
  let payload = Bytes::from_array(lease.buffer)
  let minimum_wire_octets = self.capabilities.minimum_wire_octets()
  lease.wire_length = if lease.logical_length < minimum_wire_octets {
    minimum_wire_octets
  } else {
    lease.logical_length
  }
  self.tx_records[index].state = LeaseSubmitted
  lease.state = LeaseSubmitted
  payload
}

///|
pub fn LinkBackend::poll_rx(
  self : LinkBackend,
  deadline~ : @clock.DomainInstant,
) -> RxLease? raise BackendError {
  self.require_open()
  let now = self.now()
  if deadline.domain() != self.clock_domain {
    raise InvalidCapabilities("RX deadline uses a different clock domain")
  }
  if deadline.ns() < now.ns() {
    return None
  }
  if self.outstanding_rx_count() >= self.capabilities.max_rx_leases() {
    raise TooManyLeases
  }
  match (self.driver.poll_fn)(deadline) {
    None => None
    Some(observation) => {
      if observation.timestamp().domain() != self.clock_domain ||
        observation.timestamp().ns() > deadline.ns() ||
        observation.captured_length() > self.capabilities.max_frame_octets() {
        raise InvalidLease("driver returned an empty or oversized RX frame")
      }
      Some(self.adopt_rx(observation))
    }
  }
}

///|
fn LinkBackend::adopt_rx(
  self : LinkBackend,
  observation : RxObservation,
) -> RxLease raise BackendError {
  self.require_open()
  if observation.timestamp().domain() != self.clock_domain ||
    observation.captured_length() > self.capabilities.max_frame_octets() {
    raise InvalidLease("RX payload is outside backend limits")
  }
  if self.outstanding_rx_count() >= self.capabilities.max_rx_leases() {
    raise TooManyLeases
  }
  let id = self.next_lease_id
  self.next_lease_id += 1L
  self.rx_records.push({ id, state: LeaseAcquired })
  {
    lease_owner: self.lease_owner,
    backend_generation: self.generation,
    id,
    observation,
    trace_parent_id: None,
    state: LeaseAcquired,
  }
}

///|
pub fn LinkBackend::release_rx(
  self : LinkBackend,
  lease : RxLease,
) -> Unit raise BackendError {
  if !physical_equal(lease.lease_owner, self.lease_owner) ||
    lease.backend_generation != self.generation ||
    lease.state != LeaseAcquired {
    raise InvalidLease("RX lease generation/state mismatch")
  }
  guard self.rx_record_index(lease.id) is Some(index) else {
    raise InvalidLease("RX lease is not owned by this backend")
  }
  if self.rx_records[index].state != LeaseAcquired {
    raise LeaseAlreadyReleased
  }
  self.rx_records[index].state = LeaseReleased
  lease.state = LeaseReleased
}

///|
pub fn LinkBackend::drain(self : LinkBackend) -> Unit raise BackendError {
  self.require_open()
  if self.outstanding_tx_count() > 0 || self.outstanding_rx_count() > 0 {
    raise DrainIncomplete
  }
  (self.driver.drain_fn)()
  self.state = BackendDraining
}

///|
pub fn LinkBackend::close(self : LinkBackend) -> Unit raise BackendError {
  match self.state {
    BackendClosedState => ()
    BackendPrepared => {
      (self.driver.close_fn)()
      self.state = BackendClosedState
    }
    BackendOpened | BackendDraining => {
      if self.outstanding_tx_count() > 0 || self.outstanding_rx_count() > 0 {
        raise DrainIncomplete
      }
      (self.driver.close_fn)()
      self.state = BackendClosedState
    }
  }
}

///|
fn LinkBackend::abort_close(self : LinkBackend) -> Int raise BackendError {
  if self.state == BackendClosedState {
    return 0
  }
  let revoked = self.outstanding_tx_count() + self.outstanding_rx_count()
  (self.driver.close_fn)()
  for record in self.tx_records {
    if record.state == LeaseAcquired {
      record.state = LeaseReleased
    }
  }
  for record in self.rx_records {
    if record.state == LeaseAcquired {
      record.state = LeaseReleased
    }
  }
  self.state = BackendClosedState
  revoked
}

///|
fn LinkBackend::require_open(self : LinkBackend) -> Unit raise BackendError {
  match self.state {
    BackendOpened => ()
    BackendPrepared => raise BackendNotOpen
    BackendDraining | BackendClosedState => raise BackendClosed
  }
}

///|
fn LinkBackend::tx_record_index(self : LinkBackend, id : Int64) -> Int? {
  for index, record in self.tx_records {
    if record.id == id {
      return Some(index)
    }
  }
  None
}

///|
fn LinkBackend::rx_record_index(self : LinkBackend, id : Int64) -> Int? {
  for index, record in self.rx_records {
    if record.id == id {
      return Some(index)
    }
  }
  None
}

///|
fn LinkBackend::outstanding_tx_count(self : LinkBackend) -> Int {
  let mut count = 0
  for record in self.tx_records {
    if record.state == LeaseAcquired {
      count += 1
    }
  }
  count
}

///|
fn LinkBackend::outstanding_rx_count(self : LinkBackend) -> Int {
  let mut count = 0
  for record in self.rx_records {
    if record.state == LeaseAcquired {
      count += 1
    }
  }
  count
}

///|
pub(all) enum LinkSessionState {
  SessionPrepared
  SessionRunning
  SessionDraining
  SessionTerminal
} derive(Eq, Debug)

///|
struct PendingRx {
  observation : RxObservation
  parent_event_id : Int64
}

///|
pub struct LinkSession {
  priv configuration : RunConfiguration
  priv backend : LinkBackend
  priv fault_engine : @fault.FaultEngine
  priv recorder : @trace.TraceRecorder
  priv pending_rx : Array[PendingRx]
  priv mut last_trace_at : @clock.DomainInstant
  priv mut state : LinkSessionState
}

///|
pub fn LinkSession::prepare(
  configuration : RunConfiguration,
  catalog : BackendCatalog,
) -> LinkSession raise BackendError {
  if configuration.backend_catalog_digest().to_hex() !=
    catalog.digest().to_hex() {
    raise MissingRegistration("catalog digest changed before prepare")
  }
  let registration = catalog.resolve(configuration.backend_id())
  if registration.mode() != configuration.backend_mode() {
    raise BackendModeMismatch
  }
  if registration.mode() == @core.NativeMode &&
    !configuration.allow_native_execution {
    if registration.capabilities().has_live_io() {
      raise NativeExecutionDenied
    }
  }
  let backend = registration.construct(
    configuration.generation(),
    configuration.backend_binding(),
  )
  let fault_engine = if registration.mode() == @core.NativeMode &&
    registration.capabilities().has_live_io() &&
    configuration.fault_program.rule_count() > 0 {
    @fault.FaultEngine::live(
      configuration.fault_program,
      backend_id=registration.id().value(),
      session_id=configuration.session_id(),
      generation=configuration.generation(),
      permit=configuration.fault_permit,
    ) catch {
      _ => raise FaultFailure("native fault permit rejected")
    }
  } else {
    @fault.FaultEngine::offline(configuration.fault_program)
  }
  let header = @trace.RunTraceHeader::new(
    session_id=configuration.session_id(),
    session_generation=configuration.generation(),
    configuration_digest=configuration.digest(),
    backend_id=registration.id().value(),
    backend_mode=registration.mode(),
    clock_domain=configuration.clock_domain(),
    decorator_order=configuration.decorator_order(),
  ) catch {
    _ => raise TraceFailure("run trace header rejected")
  }
  {
    configuration,
    backend,
    fault_engine,
    recorder: @trace.TraceRecorder::new(header),
    pending_rx: [],
    last_trace_at: @clock.DomainInstant::new(
      domain=configuration.clock_domain(),
      ns=0L,
    ),
    state: SessionPrepared,
  }
}

///|
pub fn LinkSession::state(self : LinkSession) -> LinkSessionState {
  self.state
}

///|
pub fn LinkSession::configuration(self : LinkSession) -> RunConfiguration {
  self.configuration
}

///|
pub fn LinkSession::capabilities(self : LinkSession) -> BackendCapabilities {
  self.backend.capabilities()
}

///|
pub fn LinkSession::now(self : LinkSession) -> @clock.DomainInstant {
  self.backend.now()
}

///|
/// Advances the selected backend to an absolute instant in the run clock.
///
/// The backend remains the sole owner of real or virtual time advancement.
/// Returning before the requested instant is a driver contract failure.
pub fn LinkSession::wait_until(
  self : LinkSession,
  deadline : @clock.DomainInstant,
) -> @clock.DomainInstant raise BackendError {
  self.require_running()
  let expected_domain = self.configuration.clock_domain()
  if deadline.domain() != expected_domain {
    raise InvalidCapabilities("wait deadline uses another clock domain")
  }
  let before = self.backend.now()
  if before.domain() != expected_domain {
    raise DriverFailure("backend clock domain changed during the run")
  }
  if deadline.ns() < before.ns() {
    raise WaitDeadlineElapsed(deadline.ns(), before.ns())
  }
  if deadline.ns() > before.ns() {
    self.backend.delay(@core.Duration::from_ns(deadline.ns() - before.ns()))
  }
  let observed = self.backend.now()
  if observed.domain() != expected_domain {
    raise DriverFailure("backend clock domain changed after delay")
  }
  if observed.ns() < deadline.ns() {
    raise DriverFailure("backend delay returned before absolute deadline")
  }
  ignore(
    self.record(
      parent_id=None,
      kind=@trace.ClockMeasurement,
      direction=@trace.MetaDirection,
      lease_id=None,
      blob_digest=None,
      observed_ns=Some(observed.ns()),
      at_override=Some(observed),
      detail="wait-until|scheduled-ns=" +
        deadline.ns().to_string() +
        "|observed-ns=" +
        observed.ns().to_string(),
    ),
  )
  observed
}

///|
pub fn LinkSession::open(self : LinkSession) -> Unit raise BackendError {
  if self.state != SessionPrepared {
    raise BackendAlreadyOpen
  }
  self.backend.open()
  let session_event = self.record(
    parent_id=None,
    kind=@trace.SessionOpen,
    direction=@trace.MetaDirection,
    lease_id=None,
    blob_digest=None,
    detail="recording>fault>backend",
  )
  ignore(
    self.record(
      parent_id=Some(session_event),
      kind=@trace.BackendOpen,
      direction=@trace.MetaDirection,
      lease_id=None,
      blob_digest=None,
      detail=self.backend.id().value(),
    ),
  )
  self.state = SessionRunning
}

///|
pub fn LinkSession::acquire_tx(
  self : LinkSession,
  capacity : Int,
) -> TxLease raise BackendError {
  self.require_running()
  let backend_capacity = if capacity <
    self.backend.capabilities().minimum_wire_octets() {
    self.backend.capabilities().minimum_wire_octets()
  } else {
    capacity
  }
  let lease = self.backend.acquire_tx(backend_capacity)
  let acquired = self.record(
    parent_id=None,
    kind=@trace.TxAcquired,
    direction=@trace.TxDirection,
    lease_id=Some(lease.id()),
    blob_digest=None,
    detail=capacity.to_string(),
  )
  lease.trace_parent_id = Some(acquired)
  lease
}

///|
pub fn LinkSession::submit_tx(
  self : LinkSession,
  lease : TxLease,
) -> Unit raise BackendError {
  self.require_running()
  let original = self.backend.consume_tx(lease)
  let original_digest = self.record_blob(original)
  let submitted = self.record(
    parent_id=lease.trace_parent_id,
    kind=@trace.TxSubmitted,
    direction=@trace.TxDirection,
    lease_id=Some(lease.id()),
    blob_digest=Some(original_digest),
    detail="recording-input",
  )
  let outcome = self.fault_engine.apply(@fault.TxFaultLane, original) catch {
    _ => raise FaultFailure("fault engine rejected TX")
  }
  self.apply_fault_delay(outcome)
  let fault_decision = self.record(
    parent_id=Some(submitted),
    kind=@trace.FaultDecision,
    direction=@trace.FaultDirection,
    lease_id=Some(lease.id()),
    blob_digest=None,
    detail=fault_outcome_detail(outcome),
  )
  for frame in outcome.frames {
    let backend_capacity = if frame.length() <
      self.backend.capabilities().minimum_wire_octets() {
      self.backend.capabilities().minimum_wire_octets()
    } else {
      frame.length()
    }
    let backend_lease = self.backend.acquire_tx(backend_capacity)
    backend_lease.write(frame)
    self.backend.submit_tx(backend_lease)
    let wire_payload = Bytes::from_array(backend_lease.buffer)
    let frame_digest = self.record_blob(wire_payload)
    ignore(
      self.record(
        parent_id=Some(fault_decision),
        kind=@trace.TxAcceptedByBackend,
        direction=@trace.TxDirection,
        lease_id=Some(lease.id()),
        blob_digest=Some(frame_digest),
        detail="logical=" +
          backend_lease.logical_length().to_string() +
          ";wire=" +
          backend_lease.wire_length().to_string(),
      ),
    )
  }
}

///|
pub fn LinkSession::poll_rx(
  self : LinkSession,
  deadline~ : @clock.DomainInstant,
) -> RxLease? raise BackendError {
  self.require_running()
  let now = self.backend.now()
  if deadline.domain() != self.configuration.clock_domain() {
    raise InvalidCapabilities("RX deadline uses a different clock domain")
  }
  if deadline.ns() < now.ns() {
    return None
  }
  if !self.pending_rx.is_empty() {
    let queued = self.pending_rx.remove(0)
    let pending = self.backend.adopt_rx(queued.observation)
    let payload = queued.observation.payload()
    let digest = self.record_blob(payload)
    let polled = self.record(
      parent_id=Some(queued.parent_event_id),
      kind=@trace.RxPolled,
      direction=@trace.RxDirection,
      lease_id=Some(pending.id()),
      blob_digest=Some(digest),
      detail=pending.octet_count().to_string(),
    )
    pending.trace_parent_id = Some(polled)
    return Some(pending)
  }
  match self.backend.poll_rx(deadline~) {
    None => None
    Some(raw) => {
      let raw_payload = raw.read()
      let outcome = self.fault_engine.apply(@fault.RxFaultLane, raw_payload) catch {
        _ => raise FaultFailure("fault engine rejected RX")
      }
      self.apply_fault_delay(outcome)
      let fault_decision = self.record(
        parent_id=None,
        kind=@trace.FaultDecision,
        direction=@trace.FaultDirection,
        lease_id=Some(raw.id()),
        blob_digest=None,
        detail=fault_outcome_detail(outcome),
      )
      if outcome.frames.is_empty() {
        self.backend.release_rx(raw)
        None
      } else {
        let payload = outcome.frames[0]
        raw.observation = raw.observation.with_copied_payload(payload)
        for index in 1..<outcome.frames.length() {
          self.pending_rx.push({
            observation: raw.observation.with_copied_payload(
              outcome.frames[index],
            ),
            parent_event_id: fault_decision,
          })
        }
        let digest = self.record_blob(payload)
        let id = raw.id()
        let polled = self.record(
          parent_id=Some(fault_decision),
          kind=@trace.RxPolled,
          direction=@trace.RxDirection,
          lease_id=Some(id),
          blob_digest=Some(digest),
          detail=payload.length().to_string(),
        )
        raw.trace_parent_id = Some(polled)
        Some(raw)
      }
    }
  }
}

///|
pub fn LinkSession::release_rx(
  self : LinkSession,
  lease : RxLease,
) -> Unit raise BackendError {
  self.require_running()
  self.backend.release_rx(lease)
  ignore(
    self.record(
      parent_id=lease.trace_parent_id,
      kind=@trace.RxReleased,
      direction=@trace.RxDirection,
      lease_id=Some(lease.id()),
      blob_digest=None,
      detail="released",
    ),
  )
}

///|
pub fn LinkSession::finish(
  self : LinkSession,
) -> @trace.RunTraceArtifact raise BackendError {
  self.require_running()
  if !self.pending_rx.is_empty() || self.fault_engine.pending_count() > 0 {
    raise DrainIncomplete
  }
  self.backend.drain()
  self.state = SessionDraining
  let drained = self.record(
    parent_id=None,
    kind=@trace.BackendDrain,
    direction=@trace.MetaDirection,
    lease_id=None,
    blob_digest=None,
    detail="drained",
  )
  self.backend.close()
  let closed = self.record(
    parent_id=Some(drained),
    kind=@trace.BackendClose,
    direction=@trace.MetaDirection,
    lease_id=None,
    blob_digest=None,
    detail="closed",
  )
  ignore(
    self.record(
      parent_id=Some(closed),
      kind=@trace.SessionTerminal,
      direction=@trace.MetaDirection,
      lease_id=None,
      blob_digest=None,
      detail="committed",
    ),
  )
  self.state = SessionTerminal
  self.recorder.finish(
    try! @trace.RunTraceTerminal::new(
      kind=@trace.Committed,
      reason="completed",
      loss_count=0,
    ),
  ) catch {
    _ => raise TraceFailure("run trace terminal rejected")
  }
}

///|
pub fn LinkSession::abort(
  self : LinkSession,
  reason : String,
) -> @trace.RunTraceArtifact raise BackendError {
  if self.state == SessionTerminal {
    raise BackendClosed
  }
  let abort_at = self.abort_trace_instant()
  let revoked_lease_count = self.backend.abort_close()
  let closed = self.record(
    parent_id=None,
    kind=@trace.BackendClose,
    direction=@trace.MetaDirection,
    lease_id=None,
    blob_digest=None,
    at_override=Some(abort_at),
    detail="aborted-close",
  )
  let mut parent = closed
  for _ in 0..<revoked_lease_count {
    parent = self.record(
      parent_id=Some(parent),
      kind=@trace.Loss,
      direction=@trace.MetaDirection,
      lease_id=None,
      blob_digest=None,
      at_override=Some(abort_at),
      detail="aborted-revoked-lease",
    )
  }
  let pending_fault_count = self.pending_rx.length() +
    self.fault_engine.pending_count()
  for _ in 0..<pending_fault_count {
    parent = self.record(
      parent_id=Some(parent),
      kind=@trace.Loss,
      direction=@trace.MetaDirection,
      lease_id=None,
      blob_digest=None,
      at_override=Some(abort_at),
      detail="aborted-pending-fault-output",
    )
  }
  let loss_count = revoked_lease_count + pending_fault_count
  ignore(
    self.record(
      parent_id=Some(parent),
      kind=@trace.SessionTerminal,
      direction=@trace.MetaDirection,
      lease_id=None,
      blob_digest=None,
      at_override=Some(abort_at),
      detail="aborted:" + reason,
    ),
  )
  self.state = SessionTerminal
  self.recorder.finish(
    try! @trace.RunTraceTerminal::new(kind=@trace.Aborted, reason~, loss_count~),
  ) catch {
    _ => raise TraceFailure("run trace abort rejected")
  }
}

///|
fn LinkSession::require_running(self : LinkSession) -> Unit raise BackendError {
  if self.state != SessionRunning {
    raise BackendNotOpen
  }
}

///|
fn LinkSession::record(
  self : LinkSession,
  parent_id~ : Int64?,
  kind~ : @trace.RunEventKind,
  direction~ : @trace.RunDirection,
  lease_id~ : Int64?,
  blob_digest~ : @isocontent.ContentDigest[@trace.RunTraceBlobDomain]?,
  observed_ns? : Int64? = None,
  at_override? : @clock.DomainInstant? = None,
  detail~ : String,
) -> Int64 raise BackendError {
  let at = match at_override {
    Some(value) => value
    None => {
      let value = self.backend.now()
      if value.domain() != self.configuration.clock_domain() {
        raise DriverFailure("backend clock domain changed while recording")
      }
      value
    }
  }
  let event_id = self.recorder.record(
    parent_id~,
    at~,
    kind~,
    backend_mode=self.configuration.backend_mode(),
    lease_id~,
    blob_digest~,
    direction~,
    observed_ns~,
    detail~,
  ) catch {
    _ => raise TraceFailure("run trace append rejected")
  }
  self.last_trace_at = at
  event_id
}

///|
fn LinkSession::abort_trace_instant(self : LinkSession) -> @clock.DomainInstant {
  let candidate = self.backend.now()
  if candidate.domain() == self.configuration.clock_domain() &&
    candidate.ns() >= self.last_trace_at.ns() {
    candidate
  } else {
    self.last_trace_at
  }
}

///|
fn LinkSession::apply_fault_delay(
  self : LinkSession,
  outcome : @fault.FaultOutcome,
) -> Unit raise BackendError {
  match outcome.delayed_by {
    Some(duration) => self.backend.delay(duration)
    None => ()
  }
}

///|
fn fault_outcome_detail(outcome : @fault.FaultOutcome) -> String {
  let label = match outcome.hit {
    Some(hit) => hit.label
    None => "forward"
  }
  let delay = match outcome.delayed_by {
    Some(duration) => duration.ns().to_string()
    None => "0"
  }
  label +
  "|frames=" +
  outcome.frames.length().to_string() +
  "|delay-ns=" +
  delay +
  "|dropped=" +
  (if outcome.dropped { "true" } else { "false" })
}

///|
fn LinkSession::record_blob(
  self : LinkSession,
  payload : Bytes,
) -> @isocontent.ContentDigest[@trace.RunTraceBlobDomain] raise BackendError {
  self.recorder.record_blob(payload) catch {
    _ => raise TraceFailure("run trace blob rejected")
  }
}

///|
fn canonical_run_configuration(
  session_id : String,
  generation : Int64,
  registration : BackendRegistration,
  catalog_digest : @isocontent.ContentDigest[BackendCatalogDomain],
  fault_program : @fault.FaultProgram,
  fault_permit : @fault.FaultPermit?,
  allow_native_execution : Bool,
  decorator_order : Array[@trace.TraceDecoratorStage],
  backend_binding : ResolvedBackendBinding,
) -> Bytes {
  let builder = StringBuilder::new()
  runtime_canonical_field(builder, "session", session_id)
  runtime_canonical_field(builder, "generation", generation.to_string())
  runtime_canonical_field(builder, "backend", registration.id().value())
  runtime_canonical_field(builder, "mode", registration.mode().label())
  runtime_canonical_field(builder, "catalog", catalog_digest.to_hex())
  runtime_canonical_field(
    builder,
    "backend-binding-schema",
    backend_binding.schema_id(),
  )
  runtime_canonical_field(
    builder,
    "backend-binding",
    backend_binding.digest().to_hex(),
  )
  runtime_canonical_field(builder, "clock", registration.clock_domain().name())
  runtime_canonical_field(builder, "fault", fault_program.digest().to_hex())
  match fault_permit {
    None => runtime_canonical_field(builder, "fault-permit", "none")
    Some(permit) => {
      runtime_canonical_field(builder, "fault-permit", "some")
      runtime_canonical_field(
        builder,
        "fault-permit-backend",
        permit.backend_id(),
      )
      runtime_canonical_field(
        builder,
        "fault-permit-session",
        permit.session_id(),
      )
      runtime_canonical_field(
        builder,
        "fault-permit-generation",
        permit.generation().to_string(),
      )
      runtime_canonical_field(
        builder,
        "fault-permit-program",
        permit.program_digest().to_hex(),
      )
      runtime_canonical_field(
        builder,
        "fault-permit-max-hits",
        permit.max_hits().to_string(),
      )
    }
  }
  runtime_canonical_field(
    builder,
    "native",
    if allow_native_execution {
      "true"
    } else {
      "false"
    },
  )
  for stage in decorator_order {
    runtime_canonical_field(builder, "decorator", stage.label())
  }
  @utf8.encode(builder.to_string())
}

///|
fn registration_canonical_entry(registration : BackendRegistration) -> String {
  let builder = StringBuilder::new()
  runtime_canonical_field(builder, "id", registration.id().value())
  runtime_canonical_field(
    builder,
    "interface-version",
    registration.interface_version().to_string(),
  )
  runtime_canonical_field(builder, "mode", registration.mode().label())
  runtime_canonical_field(builder, "clock", registration.clock_domain().name())
  runtime_canonical_field(
    builder,
    "max-frame-octets",
    registration.capabilities().max_frame_octets().to_string(),
  )
  runtime_canonical_field(
    builder,
    "max-tx-leases",
    registration.capabilities().max_tx_leases().to_string(),
  )
  runtime_canonical_field(
    builder,
    "max-rx-leases",
    registration.capabilities().max_rx_leases().to_string(),
  )
  runtime_canonical_field(
    builder,
    "minimum-wire-octets",
    registration.capabilities().minimum_wire_octets().to_string(),
  )
  runtime_canonical_field(
    builder,
    "copy-capability",
    registration.capabilities().copy_capability().label(),
  )
  runtime_canonical_field(
    builder,
    "determinism",
    if registration.capabilities().is_deterministic() {
      "deterministic"
    } else {
      "nondeterministic"
    },
  )
  runtime_canonical_field(
    builder,
    "io",
    if registration.capabilities().has_live_io() {
      "live"
    } else {
      "offline"
    },
  )
  builder.to_string()
}

///|
fn runtime_copy_bytes(source : Bytes) -> Bytes {
  let copy : Array[Byte] = []
  for byte in source {
    copy.push(byte)
  }
  Bytes::from_array(copy)
}

///|
fn runtime_canonical_field(
  builder : StringBuilder,
  name : String,
  value : String,
) -> Unit {
  builder.write_string(name)
  builder.write_char(':')
  builder.write_string(value.length().to_string())
  builder.write_char(':')
  builder.write_string(value)
  builder.write_char('\n')
}

///|
fn sort_strings(values : Array[String]) -> Unit {
  for index in 1..<values.length() {
    let value = values[index]
    let mut cursor = index
    while cursor > 0 && value < values[cursor - 1] {
      values[cursor] = values[cursor - 1]
      cursor -= 1
    }
    values[cursor] = value
  }
}

///|
fn valid_identity(value : String) -> Bool {
  if value == "" {
    return false
  }
  let bytes = @utf8.encode(value)
  for byte in bytes {
    let code = byte.to_int()
    if !((code >= b'a'.to_int() && code <= b'z'.to_int()) ||
      (code >= b'0'.to_int() && code <= b'9'.to_int()) ||
      code == b'.'.to_int() ||
      code == b'-'.to_int()) {
      return false
    }
  }
  true
}
