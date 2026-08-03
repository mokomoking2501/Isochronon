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
  priv blobs : Array[RunTraceBlob]
  priv mut terminal : RunTraceTerminal?
}

///|
pub fn RunTrace::new(header : RunTraceHeader) -> RunTrace {
  { header, events: [], blobs: [], terminal: None }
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
  for blob in self.blobs {
    if blob.digest.to_hex() == digest.to_hex() {
      if blob.bytes != payload {
        raise DuplicateBlob(digest.to_hex())
      }
      return digest
    }
  }
  self.blobs.push({ digest, bytes: copy_trace_bytes(payload) })
  digest
}

///|
pub fn RunTrace::blob(
  self : RunTrace,
  digest : @isocontent.ContentDigest[RunTraceBlobDomain],
) -> Bytes? {
  for blob in self.blobs {
    if blob.digest.to_hex() == digest.to_hex() {
      return Some(copy_trace_bytes(blob.bytes))
    }
  }
  None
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
  self.events.any(fn(event) { event.event_id() == event_id })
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
    schema_version=1,
    canonical_bytes,
  )
  {
    header: self.header,
    events: self.events.copy(),
    blobs: self.blobs.map(blob => {
      digest: blob.digest,
      bytes: copy_trace_bytes(blob.bytes),
    }),
    terminal,
    canonical_bytes: copy_trace_bytes(canonical_bytes),
    digest: canonical.digest(),
  }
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
  for blob in self.blobs {
    if blob.digest.to_hex() == digest.to_hex() {
      return Some(copy_trace_bytes(blob.bytes))
    }
  }
  None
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
  let prior_ids : Array[Int64] = []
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
    prior_ids.push(event.event_id())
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
