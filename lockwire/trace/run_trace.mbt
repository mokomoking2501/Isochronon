///|
pub fn package_id() -> String {
  "lockwire/trace"
}

///|
/// Errors raised by the canonical runtime journal.
pub(all) suberror RunTraceError {
  InvalidHeader(String)
  InvalidEvent(String)
  DuplicateBlob(String)
  MissingBlob(String)
  AlreadyTerminal
  NotTerminal
  InvalidCanonicalArtifact(String)
} derive(Eq, Debug)

///|
/// Domain marker for a frozen run configuration.
pub(all) enum RunConfigurationDomain {
  RunConfigurationContent
}

///|
pub impl @isocontent.ContentDomain for RunConfigurationDomain with fn separator(
  _self,
) {
  "lockwire.run-configuration"
}

///|
/// Compute the typed identity of a frozen runtime configuration.
pub fn run_configuration_digest(
  canonical_payload : Bytes,
) -> @isocontent.ContentDigest[RunConfigurationDomain] {
  (try! @isocontent.CanonicalBytes::new(
    RunConfigurationContent,
    schema_version=1,
    canonical_payload,
  )).digest()
}

///|
/// Domain marker for one payload blob referenced by RunTrace.
pub(all) enum RunTraceBlobDomain {
  RunTraceBlobContent
}

///|
pub impl @isocontent.ContentDomain for RunTraceBlobDomain with fn separator(
  _self,
) {
  "lockwire.run-trace-blob"
}

///|
/// Domain marker for the complete RunTrace artifact.
pub(all) enum RunTraceArtifactDomain {
  RunTraceArtifactContent
}

///|
pub impl @isocontent.ContentDomain for RunTraceArtifactDomain with fn separator(
  _self,
) {
  "lockwire.run-trace-artifact"
}

///|
/// The fixed runtime composition order.
pub(all) enum TraceDecoratorStage {
  RecordingStage
  FaultStage
  BackendStage
} derive(Eq, Debug)

///|
pub fn TraceDecoratorStage::label(self : TraceDecoratorStage) -> String {
  match self {
    RecordingStage => "recording"
    FaultStage => "fault"
    BackendStage => "backend"
  }
}

///|
/// Return a fresh fixed composition order.
pub fn fixed_trace_decorator_order() -> Array[TraceDecoratorStage] {
  [RecordingStage, FaultStage, BackendStage]
}

///|
pub(all) enum RunEventKind {
  SessionOpen
  BackendOpen
  TxAcquired
  TxSubmitted
  TxAcceptedByBackend
  RxPolled
  RxReleased
  FaultDecision
  ClockMeasurement
  ScenarioTransition
  ResourceResult
  Loss
  BackendDrain
  BackendClose
  SessionTerminal
} derive(Eq, Debug)

///|
pub(all) enum RunDirection {
  TxDirection
  RxDirection
  FaultDirection
  MetaDirection
  ProbeDirection
} derive(Eq, Debug)

///|
pub fn RunDirection::label(self : RunDirection) -> String {
  match self {
    TxDirection => "tx"
    RxDirection => "rx"
    FaultDirection => "fault"
    MetaDirection => "meta"
    ProbeDirection => "probe"
  }
}

///|
pub fn RunEventKind::label(self : RunEventKind) -> String {
  match self {
    SessionOpen => "session-open"
    BackendOpen => "backend-open"
    TxAcquired => "tx-acquired"
    TxSubmitted => "tx-submitted"
    TxAcceptedByBackend => "tx-accepted-by-backend"
    RxPolled => "rx-polled"
    RxReleased => "rx-released"
    FaultDecision => "fault-decision"
    ClockMeasurement => "clock-measurement"
    ScenarioTransition => "scenario-transition"
    ResourceResult => "resource-result"
    Loss => "loss"
    BackendDrain => "backend-drain"
    BackendClose => "backend-close"
    SessionTerminal => "session-terminal"
  }
}

///|
/// Immutable header for one runtime journal.
pub struct RunTraceHeader {
  priv session_id : String
  priv session_generation : Int64
  priv configuration_digest : @isocontent.ContentDigest[RunConfigurationDomain]
  priv backend_id : String
  priv backend_mode : @core.BackendMode
  priv clock_domain : @clock.DomainId
  priv decorator_order : Array[TraceDecoratorStage]
}

///|
pub fn RunTraceHeader::new(
  session_id~ : String,
  session_generation~ : Int64,
  configuration_digest~ : @isocontent.ContentDigest[RunConfigurationDomain],
  backend_id~ : String,
  backend_mode~ : @core.BackendMode,
  clock_domain~ : @clock.DomainId,
  decorator_order~ : Array[TraceDecoratorStage],
) -> RunTraceHeader raise RunTraceError {
  if session_id == "" ||
    backend_id == "" ||
    clock_domain.name() == "" ||
    session_generation <= 0L {
    raise InvalidHeader(
      "identity/clock domain and generation must be non-empty and positive",
    )
  }
  if !is_fixed_decorator_order(decorator_order) {
    raise InvalidHeader("decorator order must be recording,fault,backend")
  }
  {
    session_id,
    session_generation,
    configuration_digest,
    backend_id,
    backend_mode,
    clock_domain,
    decorator_order: decorator_order.copy(),
  }
}

///|
pub fn RunTraceHeader::session_id(self : RunTraceHeader) -> String {
  self.session_id
}

///|
pub fn RunTraceHeader::session_generation(self : RunTraceHeader) -> Int64 {
  self.session_generation
}

///|
pub fn RunTraceHeader::configuration_digest(
  self : RunTraceHeader,
) -> @isocontent.ContentDigest[RunConfigurationDomain] {
  self.configuration_digest
}

///|
pub fn RunTraceHeader::backend_id(self : RunTraceHeader) -> String {
  self.backend_id
}

///|
pub fn RunTraceHeader::backend_mode(self : RunTraceHeader) -> @core.BackendMode {
  self.backend_mode
}

///|
pub fn RunTraceHeader::clock_domain(self : RunTraceHeader) -> @clock.DomainId {
  self.clock_domain
}

///|
pub fn RunTraceHeader::decorator_order(
  self : RunTraceHeader,
) -> Array[TraceDecoratorStage] {
  self.decorator_order.copy()
}

///|
pub struct RunEvent {
  priv event_id : Int64
  priv parent_id : Int64?
  priv at : @clock.DomainInstant
  priv kind : RunEventKind
  priv backend_mode : @core.BackendMode
  priv lease_id : Int64?
  priv blob_digest : @isocontent.ContentDigest[RunTraceBlobDomain]?
  priv source : String
  priv medium : String
  priv channel_id : @core.ChannelId?
  priv direction : RunDirection
  priv observed_ns : Int64?
  priv detail : String
}

///|
pub fn RunEvent::new(
  event_id~ : Int64,
  parent_id~ : Int64?,
  at~ : @clock.DomainInstant,
  kind~ : RunEventKind,
  backend_mode~ : @core.BackendMode,
  lease_id~ : Int64?,
  blob_digest~ : @isocontent.ContentDigest[RunTraceBlobDomain]?,
  source? : String = "",
  medium? : String = "",
  channel_id? : @core.ChannelId? = None,
  direction? : RunDirection = MetaDirection,
  observed_ns? : Int64? = None,
  detail~ : String,
) -> RunEvent raise RunTraceError {
  if event_id <= 0L {
    raise InvalidEvent("event_id must be positive")
  }
  match parent_id {
    Some(parent) if parent <= 0L || parent >= event_id =>
      raise InvalidEvent("parent_id must precede event_id")
    _ => ()
  }
  match lease_id {
    Some(id) if id <= 0L => raise InvalidEvent("lease_id must be positive")
    _ => ()
  }
  {
    event_id,
    parent_id,
    at,
    kind,
    backend_mode,
    lease_id,
    blob_digest,
    source,
    medium,
    channel_id,
    direction,
    observed_ns,
    detail,
  }
}

///|
pub fn RunEvent::event_id(self : RunEvent) -> Int64 {
  self.event_id
}

///|
pub fn RunEvent::parent_id(self : RunEvent) -> Int64? {
  self.parent_id
}

///|
pub fn RunEvent::at(self : RunEvent) -> @clock.DomainInstant {
  self.at
}

///|
pub fn RunEvent::kind(self : RunEvent) -> RunEventKind {
  self.kind
}

///|
pub fn RunEvent::backend_mode(self : RunEvent) -> @core.BackendMode {
  self.backend_mode
}

///|
pub fn RunEvent::lease_id(self : RunEvent) -> Int64? {
  self.lease_id
}

///|
pub fn RunEvent::blob_digest(
  self : RunEvent,
) -> @isocontent.ContentDigest[RunTraceBlobDomain]? {
  self.blob_digest
}

///|
pub fn RunEvent::source(self : RunEvent) -> String {
  self.source
}

///|
pub fn RunEvent::medium(self : RunEvent) -> String {
  self.medium
}

///|
pub fn RunEvent::channel_id(self : RunEvent) -> @core.ChannelId? {
  self.channel_id
}

///|
pub fn RunEvent::direction(self : RunEvent) -> RunDirection {
  self.direction
}

///|
pub fn RunEvent::observed_ns(self : RunEvent) -> Int64? {
  self.observed_ns
}

///|
pub fn RunEvent::detail(self : RunEvent) -> String {
  self.detail
}

///|
pub(all) enum RunTerminalKind {
  Committed
  Aborted
  Incomplete
} derive(Eq, Debug)

///|
pub fn RunTerminalKind::label(self : RunTerminalKind) -> String {
  match self {
    Committed => "committed"
    Aborted => "aborted"
    Incomplete => "incomplete"
  }
}

///|
pub struct RunTraceTerminal {
  priv kind : RunTerminalKind
  priv reason : String
  priv loss_count : Int
}

///|
pub fn RunTraceTerminal::new(
  kind~ : RunTerminalKind,
  reason~ : String,
  loss_count~ : Int,
) -> RunTraceTerminal raise RunTraceError {
  if loss_count < 0 {
    raise InvalidEvent("terminal loss_count must be non-negative")
  }
  { kind, reason, loss_count }
}

///|
pub fn RunTraceTerminal::kind(self : RunTraceTerminal) -> RunTerminalKind {
  self.kind
}

///|
pub fn RunTraceTerminal::reason(self : RunTraceTerminal) -> String {
  self.reason
}

///|
pub fn RunTraceTerminal::loss_count(self : RunTraceTerminal) -> Int {
  self.loss_count
}

///|
struct RunTraceBlob {
  digest : @isocontent.ContentDigest[RunTraceBlobDomain]
  bytes : Bytes
}

///|
/// Immutable defensive projection of one blob in a persistent RunTrace.
pub struct RunTraceBlobEntry {
  priv digest : @isocontent.ContentDigest[RunTraceBlobDomain]
  priv bytes : Bytes
}

///|
pub fn RunTraceBlobEntry::digest(
  self : RunTraceBlobEntry,
) -> @isocontent.ContentDigest[RunTraceBlobDomain] {
  self.digest
}

///|
pub fn RunTraceBlobEntry::digest_hex(self : RunTraceBlobEntry) -> String {
  self.digest.to_hex()
}

///|
pub fn RunTraceBlobEntry::bytes(self : RunTraceBlobEntry) -> Bytes {
  copy_trace_bytes(self.bytes)
}

///|
/// The only mutable runtime fact journal.
pub struct RunTrace {
  priv header : RunTraceHeader
  priv events : Array[RunEvent]
  priv event_ids : @hashset.HashSet[Int64]
  priv blobs : Array[RunTraceBlob]
  priv blob_indices : @hashmap.HashMap[String, Int]
  priv mut terminal : RunTraceTerminal?
}

///|
pub fn RunTrace::new(header : RunTraceHeader) -> RunTrace {
  {
    header,
    events: [],
    event_ids: @hashset.HashSet([]),
    blobs: [],
    blob_indices: @hashmap.HashMap([]),
    terminal: None,
  }
}

///|
pub fn RunTrace::header(self : RunTrace) -> RunTraceHeader {
  self.header
}

///|
pub fn RunTrace::event_count(self : RunTrace) -> Int {
  self.events.length()
}

///|
pub fn RunTrace::event_at(self : RunTrace, index : Int) -> RunEvent? {
  self.events.get(index)
}

///|
pub fn RunTrace::terminal(self : RunTrace) -> RunTraceTerminal? {
  self.terminal
}

///|
pub fn RunTrace::record_blob(
  self : RunTrace,
  payload : Bytes,
) -> @isocontent.ContentDigest[RunTraceBlobDomain] raise RunTraceError {
  if self.terminal is Some(_) {
    raise AlreadyTerminal
  }
  let canonical = try! @isocontent.CanonicalBytes::new(
    RunTraceBlobContent,
    schema_version=1,
    payload,
  )
  let digest = canonical.digest()
  let digest_hex = digest.to_hex()
  match self.blob_indices.get(digest_hex) {
    Some(index) => {
      if self.blobs[index].bytes != payload {
        raise DuplicateBlob(digest_hex)
      }
      return digest
    }
    None => ()
  }
  let index = self.blobs.length()
  self.blobs.push({ digest, bytes: copy_trace_bytes(payload) })
  self.blob_indices.set(digest_hex, index)
  digest
}

///|
pub fn RunTrace::blob(
  self : RunTrace,
  digest : @isocontent.ContentDigest[RunTraceBlobDomain],
) -> Bytes? {
  match self.blob_indices.get(digest.to_hex()) {
    Some(index) => Some(copy_trace_bytes(self.blobs[index].bytes))
    None => None
  }
}

///|
pub fn RunTrace::append(
  self : RunTrace,
  event : RunEvent,
) -> Unit raise RunTraceError {
  if self.terminal is Some(_) {
    raise AlreadyTerminal
  }
  if event.at().domain() != self.header.clock_domain() {
    raise InvalidEvent("event clock domain differs from run header")
  }
  if event.backend_mode() != self.header.backend_mode() {
    raise InvalidEvent("event backend mode differs from run header")
  }
  match event.parent_id() {
    Some(parent) if !self.contains_event_id(parent) =>
      raise InvalidEvent("parent_id does not reference an earlier event")
    _ => ()
  }
  if self.events.length() > 0 {
    let previous = self.events[self.events.length() - 1]
    if event.event_id() <= previous.event_id() {
      raise InvalidEvent("event_id must be strictly increasing")
    }
    if event.at().ns() < previous.at().ns() {
      raise InvalidEvent("event time must be monotonic")
    }
  }
  match event.blob_digest() {
    Some(digest) if self.blob(digest) is None =>
      raise MissingBlob(digest.to_hex())
    _ => ()
  }
  self.events.push(event)
  self.event_ids.add(event.event_id())
}

///|
pub fn RunTrace::finish(
  self : RunTrace,
  terminal : RunTraceTerminal,
) -> Unit raise RunTraceError {
  if self.terminal is Some(_) {
    raise AlreadyTerminal
  }
  if terminal.loss_count() != self.loss_event_count() {
    raise InvalidEvent("terminal loss_count differs from recorded Loss events")
  }
  self.terminal = Some(terminal)
}

///|
fn RunTrace::contains_event_id(self : RunTrace, event_id : Int64) -> Bool {
  self.event_ids.contains(event_id)
}

///|
fn RunTrace::loss_event_count(self : RunTrace) -> Int {
  let mut count = 0
  for event in self.events {
    if event.kind() == Loss {
      count += 1
    }
  }
  count
}

///|
/// Immutable persistent form of RunTrace.
pub struct RunTraceArtifact {
  priv header : RunTraceHeader
  priv events : Array[RunEvent]
  priv blobs : Array[RunTraceBlob]
  priv blob_indices : @hashmap.HashMap[String, Int]
  priv terminal : RunTraceTerminal
  priv canonical_bytes : Bytes
  priv digest : @isocontent.ContentDigest[RunTraceArtifactDomain]
}

///|
pub fn RunTrace::artifact(
  self : RunTrace,
) -> RunTraceArtifact raise RunTraceError {
  guard self.terminal is Some(terminal) else { raise NotTerminal }
  let canonical_bytes = canonical_run_trace(
    self.header,
    self.events,
    self.blobs,
    terminal,
  )
  let canonical = try! @isocontent.CanonicalBytes::new(
    RunTraceArtifactContent,
    schema_version=2,
    canonical_bytes,
  )
  {
    header: self.header,
    events: self.events.copy(),
    blobs: self.blobs.map(blob => {
      digest: blob.digest,
      bytes: copy_trace_bytes(blob.bytes),
    }),
    blob_indices: self.blob_indices.copy(),
    terminal,
    canonical_bytes: copy_trace_bytes(canonical_bytes),
    digest: canonical.digest(),
  }
}

///|
/// Rebuild a complete immutable trace from its canonical payload. Canonical v2
/// carries every blob byte so a verifier in another process can correlate the
/// persisted trace with capture packets without trusting the producing process.
pub fn RunTraceArtifact::from_canonical_bytes(
  canonical_bytes : Bytes,
) -> RunTraceArtifact raise RunTraceError {
  let fields = parse_trace_canonical_fields(canonical_bytes)
  let cursor : TraceFieldCursor = { value: 0 }
  let session_id = take_trace_field(fields, cursor, "session")
  let generation = parse_trace_int64(
    take_trace_field(fields, cursor, "generation"),
    "generation",
  )
  let configuration_digest = @isocontent.ContentDigest::parse_hex(
    RunConfigurationContent,
    take_trace_field(fields, cursor, "config"),
  ) catch {
    _ => raise InvalidCanonicalArtifact("invalid configuration digest")
  }
  let backend_id = take_trace_field(fields, cursor, "backend")
  let backend_mode = parse_trace_backend_mode(
    take_trace_field(fields, cursor, "mode"),
  )
  let clock_domain = @clock.DomainId::new(
    name=take_trace_field(fields, cursor, "clock"),
  )
  let decorators : Array[TraceDecoratorStage] = []
  while cursor.value < fields.length() &&
        fields[cursor.value].name == "decorator" {
    decorators.push(parse_trace_decorator(fields[cursor.value].value))
    cursor.value += 1
  }
  let header = RunTraceHeader::new(
    session_id~,
    session_generation=generation,
    configuration_digest~,
    backend_id~,
    backend_mode~,
    clock_domain~,
    decorator_order=decorators,
  )
  let trace = RunTrace::new(header)
  while cursor.value < fields.length() &&
        fields[cursor.value].name == "blob-digest" {
    let expected_digest = take_trace_field(fields, cursor, "blob-digest")
    let expected_length = parse_trace_int(
      take_trace_field(fields, cursor, "blob-length"),
      "blob-length",
    )
    let payload = parse_trace_hex(
      take_trace_field(fields, cursor, "blob-hex"),
      expected_length,
    )
    let actual = trace.record_blob(payload)
    if actual.to_hex() != expected_digest {
      raise InvalidCanonicalArtifact("trace blob digest mismatch")
    }
  }
  while cursor.value < fields.length() &&
        fields[cursor.value].name == "event-id" {
    let event_id = parse_trace_int64(
      take_trace_field(fields, cursor, "event-id"),
      "event-id",
    )
    let parent_id = parse_trace_optional_int64(
      take_trace_field(fields, cursor, "event-parent"),
      "event-parent",
    )
    let event_domain = @clock.DomainId::new(
      name=take_trace_field(fields, cursor, "event-domain"),
    )
    let event_ns = parse_trace_int64(
      take_trace_field(fields, cursor, "event-ns"),
      "event-ns",
    )
    let kind = parse_trace_event_kind(
      take_trace_field(fields, cursor, "event-kind"),
    )
    let event_mode = parse_trace_backend_mode(
      take_trace_field(fields, cursor, "event-mode"),
    )
    let lease_id = parse_trace_optional_int64(
      take_trace_field(fields, cursor, "event-lease"),
      "event-lease",
    )
    let source = take_trace_field(fields, cursor, "event-source")
    let medium = take_trace_field(fields, cursor, "event-medium")
    let channel_text = take_trace_field(fields, cursor, "event-channel")
    let channel_id = if channel_text == "-" {
      None
    } else {
      Some(@core.ChannelId(parse_trace_int(channel_text, "event-channel")))
    }
    let direction = parse_trace_direction(
      take_trace_field(fields, cursor, "event-direction"),
    )
    let observed_ns = parse_trace_optional_int64(
      take_trace_field(fields, cursor, "event-observed-ns"),
      "event-observed-ns",
    )
    let blob_text = take_trace_field(fields, cursor, "event-blob")
    let blob_digest = if blob_text == "-" {
      None
    } else {
      Some(
        @isocontent.ContentDigest::parse_hex(RunTraceBlobContent, blob_text) catch {
          _ => raise InvalidCanonicalArtifact("invalid event blob digest")
        },
      )
    }
    let detail = take_trace_field(fields, cursor, "event-detail")
    trace.append(
      RunEvent::new(
        event_id~,
        parent_id~,
        at=@clock.DomainInstant::new(domain=event_domain, ns=event_ns),
        kind~,
        backend_mode=event_mode,
        lease_id~,
        blob_digest~,
        source~,
        medium~,
        channel_id~,
        direction~,
        observed_ns~,
        detail~,
      ),
    )
  }
  let terminal_kind = parse_trace_terminal_kind(
    take_trace_field(fields, cursor, "terminal"),
  )
  let reason = take_trace_field(fields, cursor, "reason")
  let loss_count = parse_trace_int(
    take_trace_field(fields, cursor, "loss"),
    "loss",
  )
  if cursor.value != fields.length() {
    raise InvalidCanonicalArtifact("trailing canonical trace fields")
  }
  trace.finish(RunTraceTerminal::new(kind=terminal_kind, reason~, loss_count~))
  let artifact = trace.artifact()
  if artifact.canonical_bytes() != canonical_bytes {
    raise InvalidCanonicalArtifact("trace payload is non-canonical")
  }
  artifact
}

///|
pub fn RunTraceArtifact::header(self : RunTraceArtifact) -> RunTraceHeader {
  self.header
}

///|
pub fn RunTraceArtifact::event_count(self : RunTraceArtifact) -> Int {
  self.events.length()
}

///|
pub fn RunTraceArtifact::event_at(
  self : RunTraceArtifact,
  index : Int,
) -> RunEvent? {
  self.events.get(index)
}

///|
pub fn RunTraceArtifact::events(self : RunTraceArtifact) -> Array[RunEvent] {
  self.events.copy()
}

///|
pub fn RunTraceArtifact::blob(
  self : RunTraceArtifact,
  digest : @isocontent.ContentDigest[RunTraceBlobDomain],
) -> Bytes? {
  match self.blob_indices.get(digest.to_hex()) {
    Some(index) => Some(copy_trace_bytes(self.blobs[index].bytes))
    None => None
  }
}

///|
/// Return the complete blob table, including blobs not referenced by events.
pub fn RunTraceArtifact::blobs(
  self : RunTraceArtifact,
) -> Array[RunTraceBlobEntry] {
  self.blobs.map(blob => {
    digest: blob.digest,
    bytes: copy_trace_bytes(blob.bytes),
  })
}

///|
pub fn RunTraceArtifact::terminal(self : RunTraceArtifact) -> RunTraceTerminal {
  self.terminal
}

///|
pub fn RunTraceArtifact::digest(
  self : RunTraceArtifact,
) -> @isocontent.ContentDigest[RunTraceArtifactDomain] {
  self.digest
}

///|
/// Returns the canonical artifact digest without exposing the content module to
/// trace consumers that only need stable provenance text.
pub fn RunTraceArtifact::digest_hex(self : RunTraceArtifact) -> String {
  self.digest.to_hex()
}

///|
/// Return the Lockwire-owned canonical payload used to derive this artifact's
/// typed digest. Consumers may project it, but must not redefine its encoding.
pub fn RunTraceArtifact::canonical_bytes(self : RunTraceArtifact) -> Bytes {
  copy_trace_bytes(self.canonical_bytes)
}

///|
pub fn RunTraceArtifact::event_blob(
  self : RunTraceArtifact,
  event : RunEvent,
) -> Bytes? {
  match event.blob_digest() {
    Some(digest) => self.blob(digest)
    None => None
  }
}

///|
pub fn RunTraceArtifact::event_blob_text(
  self : RunTraceArtifact,
  event : RunEvent,
) -> String? {
  match self.event_blob(event) {
    Some(bytes) => {
      let decoded : Result[String, Error] = Result::Ok(@utf8.decode(bytes)) catch {
        error => Result::Err(error)
      }
      match decoded {
        Ok(text) => Some(text)
        Err(_) => None
      }
    }
    None => None
  }
}

///|
pub fn RunTraceArtifact::event_blob_int(
  self : RunTraceArtifact,
  event : RunEvent,
) -> Int? {
  match self.event_blob_text(event) {
    Some(text) => parse_decimal_int(text)
    None => None
  }
}

///|
fn copy_trace_bytes(value : Bytes) -> Bytes {
  Bytes::from_array(value.to_array())
}

///|
/// The only runtime writer role.
pub struct TraceRecorder {
  priv trace : RunTrace
  priv mut next_event_id : Int64
}

///|
pub fn TraceRecorder::new(header : RunTraceHeader) -> TraceRecorder {
  { trace: RunTrace::new(header), next_event_id: 1L }
}

///|
pub fn TraceRecorder::fixture(
  seed~ : Int,
  backend_mode? : @core.BackendMode = @core.SimulationMode,
  source? : String = "offline-fixture",
) -> TraceRecorder {
  TraceRecorder::new(
    try! RunTraceHeader::new(
      session_id=source + "-" + seed.to_string(),
      session_generation=1L,
      configuration_digest=run_configuration_digest(
        @utf8.encode("seed=" + seed.to_string() + "|source=" + source),
      ),
      backend_id=source,
      backend_mode~,
      clock_domain=@clock.DomainId::new(name="simulation"),
      decorator_order=fixed_trace_decorator_order(),
    ),
  )
}

///|
pub fn TraceRecorder::record(
  self : TraceRecorder,
  parent_id~ : Int64?,
  at~ : @clock.DomainInstant,
  kind~ : RunEventKind,
  backend_mode~ : @core.BackendMode,
  lease_id~ : Int64?,
  blob_digest~ : @isocontent.ContentDigest[RunTraceBlobDomain]?,
  source? : String = "",
  medium? : String = "",
  channel_id? : @core.ChannelId? = None,
  direction? : RunDirection = MetaDirection,
  observed_ns? : Int64? = None,
  detail~ : String,
) -> Int64 raise RunTraceError {
  let event_id = self.next_event_id
  self.trace.append(
    RunEvent::new(
      event_id~,
      parent_id~,
      at~,
      kind~,
      backend_mode~,
      lease_id~,
      blob_digest~,
      source~,
      medium~,
      channel_id~,
      direction~,
      observed_ns~,
      detail~,
    ),
  )
  self.next_event_id += 1L
  event_id
}

///|
pub fn TraceRecorder::record_blob(
  self : TraceRecorder,
  payload : Bytes,
) -> @isocontent.ContentDigest[RunTraceBlobDomain] raise RunTraceError {
  self.trace.record_blob(payload)
}

///|
pub fn TraceRecorder::record_text_blob(
  self : TraceRecorder,
  text : String,
) -> @isocontent.ContentDigest[RunTraceBlobDomain] raise RunTraceError {
  self.record_blob(@utf8.encode(text))
}

///|
pub fn TraceRecorder::finish(
  self : TraceRecorder,
  terminal : RunTraceTerminal,
) -> RunTraceArtifact raise RunTraceError {
  self.trace.finish(terminal)
  self.trace.artifact()
}

///|
pub fn TraceRecorder::finish_committed(
  self : TraceRecorder,
) -> RunTraceArtifact raise RunTraceError {
  self.finish(RunTraceTerminal::new(kind=Committed, reason="", loss_count=0))
}

///|
/// Read-only invariant checker.
pub struct TraceChecker {
  priv artifact : RunTraceArtifact
}

///|
pub fn TraceChecker::new(artifact : RunTraceArtifact) -> TraceChecker {
  { artifact, }
}

///|
pub fn TraceChecker::passes(self : TraceChecker) -> Bool {
  let mut previous_id = 0L
  let mut previous_ns = -9223372036854775807L
  let prior_ids : @hashset.HashSet[Int64] = @hashset.HashSet([])
  let mut loss_count = 0
  for event in self.artifact.events {
    if event.event_id() <= previous_id ||
      event.at().ns() < previous_ns ||
      event.at().domain() != self.artifact.header.clock_domain() ||
      event.backend_mode() != self.artifact.header.backend_mode() {
      return false
    }
    match event.parent_id() {
      Some(parent) if !prior_ids.contains(parent) => return false
      _ => ()
    }
    match event.blob_digest() {
      Some(digest) if self.artifact.blob(digest) is None => return false
      _ => ()
    }
    if event.kind() == Loss {
      loss_count += 1
    }
    prior_ids.add(event.event_id())
    previous_id = event.event_id()
    previous_ns = event.at().ns()
  }
  loss_count == self.artifact.terminal.loss_count()
}

///|
/// Read-only journal projection.
pub struct JournalProjection {
  priv artifact : RunTraceArtifact
}

///|
pub fn JournalProjection::new(artifact : RunTraceArtifact) -> JournalProjection {
  { artifact, }
}

///|
pub fn JournalProjection::events_of_kind(
  self : JournalProjection,
  kind : RunEventKind,
) -> Array[RunEvent] {
  let output : Array[RunEvent] = []
  for event in self.artifact.events {
    if event.kind() == kind {
      output.push(event)
    }
  }
  output
}

///|
/// Read-only metric projection.
pub struct MetricProjection {
  priv artifact : RunTraceArtifact
}

///|
pub fn MetricProjection::new(artifact : RunTraceArtifact) -> MetricProjection {
  { artifact, }
}

///|
pub fn MetricProjection::count(
  self : MetricProjection,
  kind : RunEventKind,
) -> Int {
  let mut count = 0
  for event in self.artifact.events {
    if event.kind() == kind {
      count += 1
    }
  }
  count
}

///|
fn is_fixed_decorator_order(order : Array[TraceDecoratorStage]) -> Bool {
  order.length() == 3 &&
  order[0] == RecordingStage &&
  order[1] == FaultStage &&
  order[2] == BackendStage
}

///|
fn canonical_run_trace(
  header : RunTraceHeader,
  events : Array[RunEvent],
  blobs : Array[RunTraceBlob],
  terminal : RunTraceTerminal,
) -> Bytes {
  let builder = StringBuilder::new()
  canonical_field(builder, "session", header.session_id())
  canonical_field(
    builder,
    "generation",
    header.session_generation().to_string(),
  )
  canonical_field(builder, "config", header.configuration_digest().to_hex())
  canonical_field(builder, "backend", header.backend_id())
  canonical_field(builder, "mode", header.backend_mode().label())
  canonical_field(builder, "clock", header.clock_domain().name())
  for stage in header.decorator_order() {
    canonical_field(builder, "decorator", stage.label())
  }
  for blob in blobs {
    canonical_field(builder, "blob-digest", blob.digest.to_hex())
    canonical_field(builder, "blob-length", blob.bytes.length().to_string())
    canonical_field(builder, "blob-hex", trace_hex(blob.bytes))
  }
  for event in events {
    canonical_field(builder, "event-id", event.event_id().to_string())
    canonical_field(
      builder,
      "event-parent",
      int64_option_text(event.parent_id()),
    )
    canonical_field(builder, "event-domain", event.at().domain().name())
    canonical_field(builder, "event-ns", event.at().ns().to_string())
    canonical_field(builder, "event-kind", event.kind().label())
    canonical_field(builder, "event-mode", event.backend_mode().label())
    canonical_field(builder, "event-lease", int64_option_text(event.lease_id()))
    canonical_field(builder, "event-source", event.source())
    canonical_field(builder, "event-medium", event.medium())
    canonical_field(
      builder,
      "event-channel",
      match event.channel_id() {
        Some(channel) => channel.value().to_string()
        None => "-"
      },
    )
    canonical_field(builder, "event-direction", event.direction().label())
    canonical_field(
      builder,
      "event-observed-ns",
      match event.observed_ns() {
        Some(value) => value.to_string()
        None => "-"
      },
    )
    canonical_field(
      builder,
      "event-blob",
      match event.blob_digest() {
        Some(digest) => digest.to_hex()
        None => "-"
      },
    )
    canonical_field(builder, "event-detail", event.detail())
  }
  canonical_field(builder, "terminal", terminal.kind().label())
  canonical_field(builder, "reason", terminal.reason())
  canonical_field(builder, "loss", terminal.loss_count().to_string())
  @utf8.encode(builder.to_string())
}

///|
priv struct TraceCanonicalField {
  name : String
  value : String
}

///|
priv struct TraceFieldCursor {
  mut value : Int
}

///|
fn parse_trace_canonical_fields(
  bytes : Bytes,
) -> Array[TraceCanonicalField] raise RunTraceError {
  if bytes.is_empty() || bytes.length() > 32 * 1024 * 1024 {
    raise InvalidCanonicalArtifact("canonical trace size is invalid")
  }
  let fields : Array[TraceCanonicalField] = []
  let mut cursor = 0
  while cursor < bytes.length() {
    let name_start = cursor
    while cursor < bytes.length() && bytes[cursor] != b':' {
      let byte = bytes[cursor]
      if !((byte >= b'a' && byte <= b'z') || byte == b'-') {
        raise InvalidCanonicalArtifact("canonical trace field name is invalid")
      }
      cursor += 1
    }
    if cursor == name_start || cursor >= bytes.length() {
      raise InvalidCanonicalArtifact("canonical trace field name is truncated")
    }
    let name = @utf8.decode(
      Bytes::makei(cursor - name_start, fn(index) { bytes[name_start + index] }),
    ) catch {
      _ =>
        raise InvalidCanonicalArtifact(
          "canonical trace field name is not UTF-8",
        )
    }
    cursor += 1
    let length_start = cursor
    let mut length = 0
    while cursor < bytes.length() && bytes[cursor] != b':' {
      let digit = bytes[cursor].to_int() - b'0'.to_int()
      if digit < 0 || digit > 9 || cursor - length_start >= 8 {
        raise InvalidCanonicalArtifact("canonical trace length is invalid")
      }
      length = length * 10 + digit
      cursor += 1
    }
    if cursor == length_start || cursor >= bytes.length() {
      raise InvalidCanonicalArtifact("canonical trace length is truncated")
    }
    if length > 0 && bytes[length_start] == b'0' {
      raise InvalidCanonicalArtifact("canonical trace length has leading zero")
    }
    cursor += 1
    if length < 0 || cursor + length >= bytes.length() {
      raise InvalidCanonicalArtifact("canonical trace value exceeds payload")
    }
    let value = @utf8.decode(
      Bytes::makei(length, fn(index) { bytes[cursor + index] }),
    ) catch {
      _ => raise InvalidCanonicalArtifact("canonical trace value is not UTF-8")
    }
    cursor += length
    if bytes[cursor] != b'\n' {
      raise InvalidCanonicalArtifact("canonical trace field lacks newline")
    }
    cursor += 1
    fields.push({ name, value })
  }
  fields
}

///|
fn take_trace_field(
  fields : Array[TraceCanonicalField],
  cursor : TraceFieldCursor,
  expected : String,
) -> String raise RunTraceError {
  if cursor.value >= fields.length() || fields[cursor.value].name != expected {
    raise InvalidCanonicalArtifact("missing or reordered " + expected)
  }
  let value = fields[cursor.value].value
  cursor.value += 1
  value
}

///|
fn parse_trace_int64(
  value : String,
  label : String,
) -> Int64 raise RunTraceError {
  let parsed = @string.parse_int64(value[:]) catch {
    _ => raise InvalidCanonicalArtifact(label + " is not Int64")
  }
  if parsed.to_string() != value {
    raise InvalidCanonicalArtifact(label + " is not canonical decimal")
  }
  parsed
}

///|
fn parse_trace_int(value : String, label : String) -> Int raise RunTraceError {
  let parsed = @string.parse_int(value[:]) catch {
    _ => raise InvalidCanonicalArtifact(label + " is not Int")
  }
  if parsed.to_string() != value {
    raise InvalidCanonicalArtifact(label + " is not canonical decimal")
  }
  parsed
}

///|
fn parse_trace_optional_int64(
  value : String,
  label : String,
) -> Int64? raise RunTraceError {
  if value == "-" {
    None
  } else {
    Some(parse_trace_int64(value, label))
  }
}

///|
fn parse_trace_backend_mode(
  value : String,
) -> @core.BackendMode raise RunTraceError {
  match value {
    "simulation" => @core.SimulationMode
    "replay" => @core.ReplayMode
    "native" => @core.NativeMode
    _ => raise InvalidCanonicalArtifact("unknown backend mode")
  }
}

///|
fn parse_trace_decorator(
  value : String,
) -> TraceDecoratorStage raise RunTraceError {
  match value {
    "recording" => RecordingStage
    "fault" => FaultStage
    "backend" => BackendStage
    _ => raise InvalidCanonicalArtifact("unknown decorator stage")
  }
}

///|
fn parse_trace_event_kind(value : String) -> RunEventKind raise RunTraceError {
  match value {
    "session-open" => SessionOpen
    "backend-open" => BackendOpen
    "tx-acquired" => TxAcquired
    "tx-submitted" => TxSubmitted
    "tx-accepted-by-backend" => TxAcceptedByBackend
    "rx-polled" => RxPolled
    "rx-released" => RxReleased
    "fault-decision" => FaultDecision
    "clock-measurement" => ClockMeasurement
    "scenario-transition" => ScenarioTransition
    "resource-result" => ResourceResult
    "loss" => Loss
    "backend-drain" => BackendDrain
    "backend-close" => BackendClose
    "session-terminal" => SessionTerminal
    _ => raise InvalidCanonicalArtifact("unknown event kind")
  }
}

///|
fn parse_trace_direction(value : String) -> RunDirection raise RunTraceError {
  match value {
    "tx" => TxDirection
    "rx" => RxDirection
    "fault" => FaultDirection
    "meta" => MetaDirection
    "probe" => ProbeDirection
    _ => raise InvalidCanonicalArtifact("unknown event direction")
  }
}

///|
fn parse_trace_terminal_kind(
  value : String,
) -> RunTerminalKind raise RunTraceError {
  match value {
    "committed" => Committed
    "aborted" => Aborted
    "incomplete" => Incomplete
    _ => raise InvalidCanonicalArtifact("unknown terminal kind")
  }
}

///|
fn trace_hex(bytes : Bytes) -> String {
  let output = StringBuilder::new()
  for byte in bytes {
    output.write_string(byte.to_hex())
  }
  output.to_string()
}

///|
fn parse_trace_hex(
  value : String,
  expected_length : Int,
) -> Bytes raise RunTraceError {
  let input = @utf8.encode(value)
  if expected_length < 0 || input.length() != expected_length * 2 {
    raise InvalidCanonicalArtifact("trace blob hex length mismatch")
  }
  Bytes::makei(expected_length, fn(index) raise RunTraceError {
    let high = trace_hex_digit(input[index * 2])
    let low = trace_hex_digit(input[index * 2 + 1])
    if high < 0 || low < 0 {
      raise InvalidCanonicalArtifact("trace blob hex is invalid")
    }
    (high * 16 + low).to_byte()
  })
}

///|
fn trace_hex_digit(value : Byte) -> Int {
  if value >= b'0' && value <= b'9' {
    value.to_int() - b'0'.to_int()
  } else if value >= b'a' && value <= b'f' {
    value.to_int() - b'a'.to_int() + 10
  } else {
    -1
  }
}

///|
fn canonical_field(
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
fn int64_option_text(value : Int64?) -> String {
  match value {
    Some(value) => value.to_string()
    None => "-"
  }
}

///|
fn parse_decimal_int(text : String) -> Int? {
  if text == "" {
    return None
  }
  let mut value = 0
  let mut negative = false
  for index, char in text {
    if index == 0 && char == '-' {
      negative = true
      continue
    }
    if char < '0' || char > '9' {
      return None
    }
    value = value * 10 + char.to_int() - '0'.to_int()
  }
  Some(if negative { -value } else { value })
}
