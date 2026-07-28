///|
/// Canonical Link Session transcript, bounded recorder, and strict replay.

///|
pub(all) suberror SessionTraceError {
  InvalidConfig(String)
  InvalidArtifact(String)
  BudgetExhausted(String)
  SinkFailed(String)
  AbortRequired(String)
  TranscriptIncomplete(String)
  ReplayMismatch(String)
  ReplayExhausted
} derive(Eq, Debug)

///|
pub(all) enum TranscriptView {
  ProtocolView
  WireView
} derive(Eq, Debug, Compare)

///|
pub(all) enum TranscriptDirection {
  TranscriptTx
  TranscriptRx
} derive(Eq, Debug, Compare)

///|
pub(all) enum SessionTraceEventKind {
  PacketEvent
  FaultOutcomeFact
  LiveFaultFact
} derive(Eq, Debug, Compare)

///|
pub(all) enum RecordingFailurePolicy {
  AbortOnLoss
  ContinueIncomplete
} derive(Eq, Debug, Compare)

///|
pub(all) enum RecordOutcome {
  Recorded(event_sequence~ : Int64)
  DroppedIncomplete(first_loss_sequence~ : Int64, dropped_count~ : Int)
} derive(Eq, Debug)

///|
pub(all) enum TranscriptTerminalKind {
  TranscriptCommit
  TranscriptAbort
} derive(Eq, Debug, Compare)

///|
pub struct TraceBudget {
  priv max_events : Int
  priv max_payload_octets : Int
  priv chunk_event_count : Int
  priv chunk_octets : Int
  priv max_pending_chunks : Int
}

///|
pub fn TraceBudget::new(
  max_events~ : Int,
  max_payload_octets~ : Int,
  chunk_event_count~ : Int,
  chunk_octets~ : Int,
  max_pending_chunks~ : Int,
) -> TraceBudget raise SessionTraceError {
  if max_events <= 0 ||
    max_payload_octets < 0 ||
    chunk_event_count <= 0 ||
    chunk_octets <= 0 ||
    max_pending_chunks <= 0 {
    raise SessionTraceError::InvalidConfig("invalid TraceBudget")
  }
  {
    max_events,
    max_payload_octets,
    chunk_event_count,
    chunk_octets,
    max_pending_chunks,
  }
}

///|
pub fn TraceBudget::max_events(self : TraceBudget) -> Int {
  self.max_events
}

///|
pub fn TraceBudget::max_payload_octets(self : TraceBudget) -> Int {
  self.max_payload_octets
}

///|
pub fn TraceBudget::chunk_event_count(self : TraceBudget) -> Int {
  self.chunk_event_count
}

///|
pub fn TraceBudget::chunk_octets(self : TraceBudget) -> Int {
  self.chunk_octets
}

///|
pub fn TraceBudget::max_pending_chunks(self : TraceBudget) -> Int {
  self.max_pending_chunks
}

///|
pub struct SessionTraceHeader {
  priv schema_id : String
  priv schema_version : Int
  priv epoch_id : Int64
  priv epoch_generation : Int64
  priv run_config_digest : Int64
  priv negotiated_capabilities_digest : Int64
  priv decorator_pipeline_digest : Int64
  priv recording_policy : @session.RecordingPolicy
  priv replay_view : TranscriptView
  priv link_family : @session.LinkFamily
}

///|
pub fn SessionTraceHeader::new(
  epoch_id~ : Int64,
  epoch_generation~ : Int64,
  run_config_digest~ : Int64,
  negotiated_capabilities_digest~ : Int64,
  decorator_pipeline_digest~ : Int64,
  recording_policy~ : @session.RecordingPolicy,
  replay_view~ : TranscriptView,
  link_family~ : @session.LinkFamily,
) -> SessionTraceHeader raise SessionTraceError {
  if epoch_id <= 0L ||
    epoch_generation <= 0L ||
    run_config_digest <= 0L ||
    negotiated_capabilities_digest <= 0L ||
    decorator_pipeline_digest <= 0L {
    raise SessionTraceError::InvalidConfig(
      "Session trace header digests and epoch must be positive",
    )
  }
  {
    schema_id: "lockwire.link-session-transcript",
    schema_version: 2,
    epoch_id,
    epoch_generation,
    run_config_digest,
    negotiated_capabilities_digest,
    decorator_pipeline_digest,
    recording_policy,
    replay_view,
    link_family,
  }
}

///|
pub fn SessionTraceHeader::schema_id(self : SessionTraceHeader) -> String {
  self.schema_id
}

///|
pub fn SessionTraceHeader::schema_version(self : SessionTraceHeader) -> Int {
  self.schema_version
}

///|
pub fn SessionTraceHeader::epoch_id(self : SessionTraceHeader) -> Int64 {
  self.epoch_id
}

///|
pub fn SessionTraceHeader::epoch_generation(self : SessionTraceHeader) -> Int64 {
  self.epoch_generation
}

///|
pub fn SessionTraceHeader::run_config_digest(
  self : SessionTraceHeader,
) -> Int64 {
  self.run_config_digest
}

///|
pub fn SessionTraceHeader::negotiated_capabilities_digest(
  self : SessionTraceHeader,
) -> Int64 {
  self.negotiated_capabilities_digest
}

///|
pub fn SessionTraceHeader::decorator_pipeline_digest(
  self : SessionTraceHeader,
) -> Int64 {
  self.decorator_pipeline_digest
}

///|
pub fn SessionTraceHeader::recording_policy(
  self : SessionTraceHeader,
) -> @session.RecordingPolicy {
  self.recording_policy
}

///|
pub fn SessionTraceHeader::replay_view(
  self : SessionTraceHeader,
) -> TranscriptView {
  self.replay_view
}

///|
pub fn SessionTraceHeader::link_family(
  self : SessionTraceHeader,
) -> @session.LinkFamily {
  self.link_family
}

///|
pub struct SessionTraceEventInput {
  priv mut consumed : Bool
  priv event_kind : SessionTraceEventKind
  priv truth_point : @session.TruthPoint
  priv direction : TranscriptDirection
  priv logical_ns : Int64
  priv task_id : Int
  priv channel_id : Int
  priv local_sequence : Int64
  priv parent_event_id : Int64?
  priv payload : Bytes
  priv label : String
  priv fault_input_digest : Int64?
  priv fault_output_digest : Int64?
  priv fault_epoch_generation : Int64?
  priv fault_target : String?
  priv fault_plan_digest : Int64?
  priv fault_applied_at_ns : Int64?
  priv fault_completed_at_ns : Int64?
  priv fault_copied : Bool?
  priv fault_held : Bool?
  priv fault_dropped : Bool?
  priv live_fault_authorization_digest : Int64?
  priv live_fault_scope_digest : Int64?
  priv live_fault_mechanism : @session.FaultMechanism?
  priv live_fault_used_hits : Int64?
  priv live_fault_remaining_hits : Int64?
  priv live_fault_used_octets : Int64?
  priv live_fault_remaining_octets : Int64?
}

///|
pub fn SessionTraceEventInput::new(
  truth_point~ : @session.TruthPoint,
  direction~ : TranscriptDirection,
  logical_ns~ : Int64,
  task_id~ : Int,
  channel_id~ : Int,
  local_sequence~ : Int64,
  parent_event_id~ : Int64?,
  payload~ : Bytes,
  label? : String = "",
) -> SessionTraceEventInput raise SessionTraceError {
  if logical_ns < 0L || task_id <= 0 || channel_id < 0 || local_sequence <= 0L {
    raise SessionTraceError::InvalidConfig("invalid transcript event ordering")
  }
  if !session_truth_direction_valid(truth_point, direction) {
    raise SessionTraceError::InvalidConfig(
      "truth point and transcript direction do not match",
    )
  }
  match parent_event_id {
    Some(value) if value <= 0L =>
      raise SessionTraceError::InvalidConfig("parent event id must be positive")
    _ => ()
  }
  {
    consumed: false,
    event_kind: PacketEvent,
    truth_point,
    direction,
    logical_ns,
    task_id,
    channel_id,
    local_sequence,
    parent_event_id,
    payload,
    label,
    fault_input_digest: None,
    fault_output_digest: None,
    fault_epoch_generation: None,
    fault_target: None,
    fault_plan_digest: None,
    fault_applied_at_ns: None,
    fault_completed_at_ns: None,
    fault_copied: None,
    fault_held: None,
    fault_dropped: None,
    live_fault_authorization_digest: None,
    live_fault_scope_digest: None,
    live_fault_mechanism: None,
    live_fault_used_hits: None,
    live_fault_remaining_hits: None,
    live_fault_used_octets: None,
    live_fault_remaining_octets: None,
  }
}

///|
fn provider_fault_event_input(
  fact : ProviderFaultFact,
  task_id : Int,
  channel_id : Int,
  local_sequence : Int64,
  parent_event_id : Int64?,
) -> SessionTraceEventInput {
  let is_live = fact.is_live()
  let direction = match fact.direction() {
    @session.FaultTx => TranscriptTx
    @session.FaultRx => TranscriptRx
  }
  let output_digest = provider_fault_output_digest(fact)
  {
    consumed: false,
    event_kind: if is_live {
      LiveFaultFact
    } else {
      FaultOutcomeFact
    },
    truth_point: fact.truth_point(),
    direction,
    logical_ns: fact.completed_at_ns(),
    task_id,
    channel_id,
    local_sequence,
    parent_event_id,
    payload: b"",
    label: "provider-fault.v2",
    fault_input_digest: Some(fact.input_digest()),
    fault_output_digest: Some(output_digest),
    fault_epoch_generation: Some(fact.epoch_generation()),
    fault_target: Some(fact.target()),
    fault_plan_digest: Some(fact.plan_digest()),
    fault_applied_at_ns: Some(fact.applied_at_ns()),
    fault_completed_at_ns: Some(fact.completed_at_ns()),
    fault_copied: Some(fact.copied()),
    fault_held: Some(fact.is_held()),
    fault_dropped: Some(fact.is_dropped()),
    live_fault_authorization_digest: fact.live_authorization_digest(),
    live_fault_scope_digest: fact.live_scope_digest(),
    live_fault_mechanism: Some(fact.mechanism()),
    live_fault_used_hits: fact.live_used_hits().map(Int64::from_int),
    live_fault_remaining_hits: fact.live_remaining_hits().map(Int64::from_int),
    live_fault_used_octets: fact.live_used_octets().map(Int64::from_int),
    live_fault_remaining_octets: fact
    .live_remaining_octets()
    .map(Int64::from_int),
  }
}

///|
pub(all) struct SessionTraceEvent {
  event_kind : SessionTraceEventKind
  sequence : Int64
  truth_point : @session.TruthPoint
  direction : TranscriptDirection
  logical_ns : Int64
  task_id : Int
  channel_id : Int
  local_sequence : Int64
  parent_event_id : Int64?
  packet_ref : Int64?
  payload_length : Int
  payload_digest : Int64
  label : String
  fault_input_digest : Int64?
  fault_output_digest : Int64?
  fault_epoch_generation : Int64?
  fault_target : String?
  fault_plan_digest : Int64?
  fault_applied_at_ns : Int64?
  fault_completed_at_ns : Int64?
  fault_copied : Bool?
  fault_held : Bool?
  fault_dropped : Bool?
  live_fault_authorization_digest : Int64?
  live_fault_scope_digest : Int64?
  live_fault_mechanism : @session.FaultMechanism?
  live_fault_used_hits : Int64?
  live_fault_remaining_hits : Int64?
  live_fault_used_octets : Int64?
  live_fault_remaining_octets : Int64?
} derive(Eq, Debug)

///|
pub(all) struct SessionPacketRecord {
  packet_ref : Int64
  event_sequence : Int64
  truth_point : @session.TruthPoint
  direction : TranscriptDirection
  payload : Bytes
  payload_digest : Int64
} derive(Eq, Debug)

///|
pub(all) struct TranscriptLoss {
  first_loss_sequence : Int64
  reason : String
  dropped_count : Int
} derive(Eq, Debug)

///|
pub(all) struct SessionTraceTerminal {
  kind : TranscriptTerminalKind
  final_event_sequence : Int64
  event_count : Int
  packet_count : Int
  payload_octets : Int
  transcript_digest : Int64
  negotiated_capabilities_digest : Int64
  recording_policy : @session.RecordingPolicy
  complete : Bool
  reason : String
} derive(Eq, Debug)

///|
pub struct SessionTraceArtifact {
  priv header : SessionTraceHeader
  priv events : Array[SessionTraceEvent]
  priv packets : Array[SessionPacketRecord]
  priv terminal : SessionTraceTerminal
  priv loss : TranscriptLoss?
}

///|
pub fn SessionTraceArtifact::header(
  self : SessionTraceArtifact,
) -> SessionTraceHeader {
  self.header
}

///|
pub fn SessionTraceArtifact::event_count(self : SessionTraceArtifact) -> Int {
  self.events.length()
}

///|
pub fn SessionTraceArtifact::event_at(
  self : SessionTraceArtifact,
  index : Int,
) -> SessionTraceEvent? {
  if index < 0 || index >= self.events.length() {
    None
  } else {
    Some(self.events[index])
  }
}

///|
pub fn SessionTraceArtifact::packet_count(self : SessionTraceArtifact) -> Int {
  self.packets.length()
}

///|
pub fn SessionTraceArtifact::packet_at(
  self : SessionTraceArtifact,
  index : Int,
) -> SessionPacketRecord? {
  if index < 0 || index >= self.packets.length() {
    None
  } else {
    Some(self.packets[index])
  }
}

///|
pub fn SessionTraceArtifact::terminal(
  self : SessionTraceArtifact,
) -> SessionTraceTerminal {
  self.terminal
}

///|
pub fn SessionTraceArtifact::loss(
  self : SessionTraceArtifact,
) -> TranscriptLoss? {
  self.loss
}

///|
pub fn SessionTraceArtifact::is_complete(self : SessionTraceArtifact) -> Bool {
  self.terminal.kind is TranscriptCommit &&
  self.terminal.complete &&
  self.loss is None
}

///|
pub struct MemoryTraceSink {
  priv fail_at_flush : Int?
  priv mut flush_count : Int
  priv mut accepted_chunk_count : Int
}

///|
pub fn MemoryTraceSink::new(
  fail_at_flush? : Int,
) -> MemoryTraceSink raise SessionTraceError {
  match fail_at_flush {
    Some(value) if value < 0 =>
      raise SessionTraceError::InvalidConfig(
        "sink failure index cannot be negative",
      )
    _ => ()
  }
  { fail_at_flush, flush_count: 0, accepted_chunk_count: 0 }
}

///|
pub fn MemoryTraceSink::accepted_chunk_count(self : MemoryTraceSink) -> Int {
  self.accepted_chunk_count
}

///|
fn MemoryTraceSink::flush_one(
  self : MemoryTraceSink,
) -> Unit raise SessionTraceError {
  match self.fail_at_flush {
    Some(index) if self.flush_count == index => {
      self.flush_count += 1
      raise SessionTraceError::SinkFailed("configured memory sink failure")
    }
    _ => {
      self.flush_count += 1
      self.accepted_chunk_count += 1
    }
  }
}

///|
pub struct SessionRecorder {
  priv header : SessionTraceHeader
  priv budget : TraceBudget
  priv failure_policy : RecordingFailurePolicy
  priv sink : MemoryTraceSink
  priv recording_instance_authority : @session.RecordingInstanceAuthority?
  priv events : Array[SessionTraceEvent]
  priv packets : Array[SessionPacketRecord]
  priv mut pending_chunks : Int
  priv mut current_chunk_events : Int
  priv mut current_chunk_octets : Int
  priv mut payload_octets : Int
  priv mut next_event_sequence : Int64
  priv mut next_packet_ref : Int64
  priv mut loss : TranscriptLoss?
  priv mut terminal : SessionTraceTerminal?
  priv ordering_cursors : Array[TranscriptOrderingCursor]
}

///|
priv struct TranscriptOrderingCursor {
  task_id : Int
  channel_id : Int
  mut local_sequence : Int64
  mut logical_ns : Int64
}

///|
pub fn SessionRecorder::new(
  header~ : SessionTraceHeader,
  budget~ : TraceBudget,
  failure_policy~ : RecordingFailurePolicy,
  sink~ : MemoryTraceSink,
  recording_instance_authority? : @session.RecordingInstanceAuthority,
) -> SessionRecorder raise SessionTraceError {
  if header.recording_policy is @session.DigestOnly &&
    header.replay_view is WireView {
    raise SessionTraceError::InvalidConfig(
      "DigestOnly recording cannot declare a strict replay view",
    )
  }
  match recording_instance_authority {
    Some(authority) =>
      authority.bind_recorder(
        header.epoch_id,
        header.epoch_generation,
        header.run_config_digest,
      ) catch {
        @session.SessionError::InvalidLifecycle(reason) =>
          raise SessionTraceError::InvalidConfig(reason)
        _ =>
          raise SessionTraceError::InvalidConfig(
            "recording instance authority was rejected",
          )
      }
    None => ()
  }
  {
    header,
    budget,
    failure_policy,
    sink,
    recording_instance_authority,
    events: [],
    packets: [],
    pending_chunks: 0,
    current_chunk_events: 0,
    current_chunk_octets: 0,
    payload_octets: 0,
    next_event_sequence: 1L,
    next_packet_ref: 1L,
    loss: None,
    terminal: None,
    ordering_cursors: [],
  }
}

///|
pub fn SessionRecorder::record(
  self : SessionRecorder,
  input : SessionTraceEventInput,
) -> RecordOutcome raise SessionTraceError {
  if self.terminal is Some(_) {
    raise SessionTraceError::InvalidConfig("transcript is already terminal")
  }
  if input.consumed {
    raise SessionTraceError::InvalidConfig("transcript event input is one-shot")
  }
  input.consumed = true
  let stores_packet = !(self.header.recording_policy is @session.DigestOnly) &&
    input.event_kind is PacketEvent
  let packet_octets = if stores_packet { input.payload.length() } else { 0 }
  let next_sequence = self.next_event_sequence
  if self.loss is Some(_) {
    return self.drop_incomplete(next_sequence, "transcript already incomplete")
  }
  if self.events.length() + 1 > self.budget.max_events {
    return self.handle_loss(next_sequence, "trace event budget exhausted")
  }
  if self.payload_octets + packet_octets > self.budget.max_payload_octets {
    return self.handle_loss(next_sequence, "trace payload budget exhausted")
  }
  if self.current_chunk_events > 0 &&
    (
      self.current_chunk_events + 1 > self.budget.chunk_event_count ||
      self.current_chunk_octets + packet_octets > self.budget.chunk_octets
    ) {
    match self.seal_current_chunk(next_sequence) {
      Some(outcome) => return outcome
      None => ()
    }
  }
  let packet_ref = if stores_packet { Some(self.next_packet_ref) } else { None }
  let payload_digest = session_payload_digest(input.payload)
  validate_transcript_ordering(
    self.ordering_cursors,
    input.task_id,
    input.channel_id,
    input.local_sequence,
    input.logical_ns,
    artifact=false,
  )
  let event : SessionTraceEvent = {
    event_kind: input.event_kind,
    sequence: next_sequence,
    truth_point: input.truth_point,
    direction: input.direction,
    logical_ns: input.logical_ns,
    task_id: input.task_id,
    channel_id: input.channel_id,
    local_sequence: input.local_sequence,
    parent_event_id: input.parent_event_id,
    packet_ref,
    payload_length: input.payload.length(),
    payload_digest,
    label: input.label,
    fault_input_digest: input.fault_input_digest,
    fault_output_digest: input.fault_output_digest,
    fault_epoch_generation: input.fault_epoch_generation,
    fault_target: input.fault_target,
    fault_plan_digest: input.fault_plan_digest,
    fault_applied_at_ns: input.fault_applied_at_ns,
    fault_completed_at_ns: input.fault_completed_at_ns,
    fault_copied: input.fault_copied,
    fault_held: input.fault_held,
    fault_dropped: input.fault_dropped,
    live_fault_authorization_digest: input.live_fault_authorization_digest,
    live_fault_scope_digest: input.live_fault_scope_digest,
    live_fault_mechanism: input.live_fault_mechanism,
    live_fault_used_hits: input.live_fault_used_hits,
    live_fault_remaining_hits: input.live_fault_remaining_hits,
    live_fault_used_octets: input.live_fault_used_octets,
    live_fault_remaining_octets: input.live_fault_remaining_octets,
  }
  self.events.push(event)
  match packet_ref {
    Some(reference) => {
      self.packets.push({
        packet_ref: reference,
        event_sequence: next_sequence,
        truth_point: input.truth_point,
        direction: input.direction,
        payload: copy_session_bytes(input.payload),
        payload_digest,
      })
      self.next_packet_ref += 1L
      self.payload_octets += packet_octets
    }
    None => ()
  }
  self.current_chunk_events += 1
  self.current_chunk_octets += packet_octets
  self.next_event_sequence += 1L
  Recorded(event_sequence=next_sequence)
}

///|
pub fn SessionRecorder::record_provider_fault_fact(
  self : SessionRecorder,
  fact : ProviderFaultFact,
  task_id~ : Int,
  channel_id~ : Int,
  local_sequence~ : Int64,
  parent_event_id~ : Int64?,
) -> RecordOutcome raise Error {
  if fact.epoch_id() != self.header.epoch_id ||
    fact.epoch_generation() != self.header.epoch_generation ||
    fact.run_config_digest() != self.header.run_config_digest {
    raise SessionTraceError::InvalidConfig(
      "provider fault fact belongs to another Run Epoch",
    )
  }
  if fact.is_live() && !(self.header.recording_policy is @session.Forensic) {
    raise SessionTraceError::InvalidConfig(
      "live provider fault fact requires Forensic Recording",
    )
  }
  fact.claim_trace()
  self.record(
    provider_fault_event_input(
      fact, task_id, channel_id, local_sequence, parent_event_id,
    ),
  )
}

///|
pub fn SessionRecorder::flush_next(
  self : SessionRecorder,
) -> Unit raise SessionTraceError {
  if self.pending_chunks <= 0 {
    return
  }
  self.sink.flush_one() catch {
    SessionTraceError::SinkFailed(reason) => {
      ignore(self.handle_loss(self.next_event_sequence, reason))
      self.pending_chunks -= 1
      if self.failure_policy is AbortOnLoss {
        raise SessionTraceError::AbortRequired(reason)
      }
      return
    }
    error => raise error
  }
  self.pending_chunks -= 1
}

///|
/// Seal and durably flush every event accepted so far without terminating the
/// transcript. Used before releasing a live fault output.
pub fn SessionRecorder::flush_recorded(
  self : SessionRecorder,
) -> Unit raise SessionTraceError {
  match self.seal_current_chunk(self.next_event_sequence) {
    Some(DroppedIncomplete(..)) =>
      raise SessionTraceError::TranscriptIncomplete(
        "recording loss prevents fault output release",
      )
    Some(Recorded(_)) => ()
    None => ()
  }
  while self.pending_chunks > 0 {
    self.flush_next()
    if self.loss is Some(_) {
      raise SessionTraceError::TranscriptIncomplete(
        "sink failure prevents fault output release",
      )
    }
  }
  if self.loss is Some(_) {
    raise SessionTraceError::TranscriptIncomplete(
      "incomplete recording prevents fault output release",
    )
  }
}

///|
pub fn SessionRecorder::pending_chunk_count(self : SessionRecorder) -> Int {
  self.pending_chunks
}

///|
pub fn SessionRecorder::loss(self : SessionRecorder) -> TranscriptLoss? {
  self.loss
}

///|
pub fn SessionRecorder::terminal_artifact(
  self : SessionRecorder,
) -> SessionTraceArtifact raise SessionTraceError {
  guard self.terminal is Some(terminal) else {
    raise SessionTraceError::TranscriptIncomplete(
      "transcript has no terminal Commit/Abort",
    )
  }
  self.snapshot(terminal)
}

///|
pub fn SessionRecorder::commit_after_drain(
  self : SessionRecorder,
  completion : @session.DrainCompletion,
  authority : @session.RecordingCommitAuthority,
) -> SessionTraceArtifact raise SessionTraceError {
  let report = completion.report()
  if report.epoch_id().value() != self.header.epoch_id ||
    !(report.disposition() is @session.Drained) ||
    !report.all_resources_reclaimed() ||
    report.outstanding_after_close() != 0 ||
    report.in_flight_count() != 0 ||
    report.pending_rx_count() != 0 ||
    completion.run_config_digest() != self.header.run_config_digest ||
    completion.negotiated_capabilities_digest() !=
    self.header.negotiated_capabilities_digest ||
    completion.decorator_pipeline_digest() !=
    self.header.decorator_pipeline_digest ||
    completion.recording_policy() != self.header.recording_policy {
    raise SessionTraceError::TranscriptIncomplete(
      "Commit requires the exact Run Epoch orderly-drain completion",
    )
  }
  completion.claim_recording_commit(authority) catch {
    @session.SessionError::InvalidLifecycle(reason) =>
      raise SessionTraceError::TranscriptIncomplete(reason)
    _ =>
      raise SessionTraceError::TranscriptIncomplete(
        "recording Commit authority was rejected",
      )
  }
  self.commit()
}

///|
fn SessionRecorder::commit(
  self : SessionRecorder,
) -> SessionTraceArtifact raise SessionTraceError {
  if self.terminal is Some(_) {
    raise SessionTraceError::InvalidConfig("transcript is already terminal")
  }
  if self.loss is Some(_) {
    raise SessionTraceError::TranscriptIncomplete(
      "incomplete transcript cannot Commit",
    )
  }
  ignore(self.seal_current_chunk(self.next_event_sequence))
  while self.pending_chunks > 0 {
    self.flush_next()
  }
  if self.loss is Some(_) {
    raise SessionTraceError::TranscriptIncomplete(
      "sink failure prevents Commit",
    )
  }
  let digest = session_transcript_digest(self.header, self.events, self.packets)
  let terminal : SessionTraceTerminal = {
    kind: TranscriptCommit,
    final_event_sequence: self.next_event_sequence - 1L,
    event_count: self.events.length(),
    packet_count: self.packets.length(),
    payload_octets: self.payload_octets,
    transcript_digest: digest,
    negotiated_capabilities_digest: self.header.negotiated_capabilities_digest,
    recording_policy: self.header.recording_policy,
    complete: true,
    reason: "",
  }
  self.terminal = Some(terminal)
  self.snapshot(terminal)
}

///|
pub fn SessionRecorder::abort(
  self : SessionRecorder,
  reason : String,
) -> SessionTraceArtifact raise SessionTraceError {
  if self.terminal is Some(_) {
    raise SessionTraceError::InvalidConfig("transcript is already terminal")
  }
  if reason == "" {
    raise SessionTraceError::InvalidConfig("Abort reason cannot be empty")
  }
  let digest = session_transcript_digest(self.header, self.events, self.packets)
  let terminal : SessionTraceTerminal = {
    kind: TranscriptAbort,
    final_event_sequence: self.next_event_sequence - 1L,
    event_count: self.events.length(),
    packet_count: self.packets.length(),
    payload_octets: self.payload_octets,
    transcript_digest: digest,
    negotiated_capabilities_digest: self.header.negotiated_capabilities_digest,
    recording_policy: self.header.recording_policy,
    complete: false,
    reason,
  }
  self.terminal = Some(terminal)
  self.snapshot(terminal)
}

///|
fn SessionRecorder::snapshot(
  self : SessionRecorder,
  terminal : SessionTraceTerminal,
) -> SessionTraceArtifact {
  {
    header: self.header,
    events: self.events.copy(),
    packets: copy_session_packets(self.packets),
    terminal,
    loss: self.loss,
  }
}

///|
fn SessionRecorder::seal_current_chunk(
  self : SessionRecorder,
  loss_sequence : Int64,
) -> RecordOutcome? raise SessionTraceError {
  if self.current_chunk_events == 0 {
    return None
  }
  if self.pending_chunks >= self.budget.max_pending_chunks {
    return Some(
      self.handle_loss(loss_sequence, "trace pending chunk queue saturated"),
    )
  }
  self.pending_chunks += 1
  self.current_chunk_events = 0
  self.current_chunk_octets = 0
  None
}

///|
fn SessionRecorder::handle_loss(
  self : SessionRecorder,
  sequence : Int64,
  reason : String,
) -> RecordOutcome raise SessionTraceError {
  match self.failure_policy {
    AbortOnLoss => {
      if self.loss is None {
        self.loss = Some({
          first_loss_sequence: sequence,
          reason,
          dropped_count: 1,
        })
      }
      raise SessionTraceError::AbortRequired(reason)
    }
    ContinueIncomplete => self.drop_incomplete(sequence, reason)
  }
}

///|
fn SessionRecorder::drop_incomplete(
  self : SessionRecorder,
  sequence : Int64,
  reason : String,
) -> RecordOutcome {
  let loss = match self.loss {
    Some(existing) => {
      let updated = {
        first_loss_sequence: existing.first_loss_sequence,
        reason: existing.reason,
        dropped_count: existing.dropped_count + 1,
      }
      self.loss = Some(updated)
      updated
    }
    None => {
      let first = { first_loss_sequence: sequence, reason, dropped_count: 1 }
      self.loss = Some(first)
      first
    }
  }
  DroppedIncomplete(
    first_loss_sequence=loss.first_loss_sequence,
    dropped_count=loss.dropped_count,
  )
}

///|
pub struct StrictDuplexReplay {
  priv artifact : SessionTraceArtifact
  priv expected_capabilities_digest : Int64
  priv view : TranscriptView
  priv mut cursor : Int
}

///|
pub fn StrictDuplexReplay::open(
  artifact~ : SessionTraceArtifact,
  expected_capabilities_digest~ : Int64,
  expected_decorator_pipeline_digest~ : Int64,
  view~ : TranscriptView,
) -> StrictDuplexReplay raise SessionTraceError {
  validate_session_trace_artifact(artifact)
  if !artifact.is_complete() {
    raise SessionTraceError::TranscriptIncomplete(
      "strict replay requires a complete transcript",
    )
  }
  if artifact.header.recording_policy is @session.DigestOnly {
    raise SessionTraceError::TranscriptIncomplete(
      "DigestOnly transcript is not replayable",
    )
  }
  if artifact.header.negotiated_capabilities_digest !=
    expected_capabilities_digest ||
    artifact.terminal.negotiated_capabilities_digest !=
    expected_capabilities_digest {
    raise SessionTraceError::ReplayMismatch(
      "NegotiatedCapabilities digest mismatch",
    )
  }
  if artifact.header.replay_view != view {
    raise SessionTraceError::ReplayMismatch("replay view mismatch")
  }
  if artifact.header.decorator_pipeline_digest !=
    expected_decorator_pipeline_digest {
    raise SessionTraceError::ReplayMismatch(
      "decorator pipeline digest mismatch",
    )
  }
  { artifact, expected_capabilities_digest, view, cursor: 0 }
}

///|
pub fn StrictDuplexReplay::expect_tx(
  self : StrictDuplexReplay,
  truth_point : @session.TruthPoint,
  logical_ns : Int64,
  payload : Bytes,
) -> Unit raise SessionTraceError {
  let event = self.require_next_event()
  if !(event.direction is TranscriptTx) ||
    event.truth_point != truth_point ||
    event.logical_ns != logical_ns ||
    event.payload_length != payload.length() ||
    event.payload_digest != session_payload_digest(payload) {
    raise SessionTraceError::ReplayMismatch(
      "Tx truth point/order/time/length/digest mismatch",
    )
  }
  guard event.packet_ref is Some(packet_ref) else {
    raise SessionTraceError::ReplayMismatch("Tx event has no packet reference")
  }
  let packet = require_session_packet(self.artifact.packets, packet_ref)
  if packet.payload != payload {
    raise SessionTraceError::ReplayMismatch("Tx payload bytes mismatch")
  }
  self.cursor += 1
}

///|
pub fn StrictDuplexReplay::next_rx(
  self : StrictDuplexReplay,
  deadline_ns : Int64,
) -> SessionPacketRecord raise SessionTraceError {
  let event = self.require_next_event()
  if !(event.direction is TranscriptRx) {
    raise SessionTraceError::ReplayMismatch(
      "next strict replay event is not Rx",
    )
  }
  if event.logical_ns > deadline_ns {
    raise SessionTraceError::ReplayMismatch("Rx event exceeds deadline")
  }
  guard event.packet_ref is Some(packet_ref) else {
    raise SessionTraceError::ReplayMismatch("Rx event has no packet reference")
  }
  let packet = require_session_packet(self.artifact.packets, packet_ref)
  self.cursor += 1
  packet
}

///|
pub fn StrictDuplexReplay::finish(
  self : StrictDuplexReplay,
) -> Unit raise SessionTraceError {
  ignore(self.expected_capabilities_digest)
  while self.cursor < self.artifact.events.length() {
    if replay_event_in_view(self.artifact.events[self.cursor], self.view) {
      raise SessionTraceError::ReplayMismatch(
        "strict replay transcript was not exhausted",
      )
    }
    self.cursor += 1
  }
}

///|
fn StrictDuplexReplay::require_next_event(
  self : StrictDuplexReplay,
) -> SessionTraceEvent raise SessionTraceError {
  while self.cursor < self.artifact.events.length() {
    let event = self.artifact.events[self.cursor]
    if replay_event_in_view(event, self.view) {
      return event
    }
    self.cursor += 1
  }
  raise SessionTraceError::ReplayExhausted
}

///|
fn replay_event_in_view(
  event : SessionTraceEvent,
  view : TranscriptView,
) -> Bool {
  if event.event_kind is LiveFaultFact {
    return false
  }
  match view {
    ProtocolView =>
      event.truth_point is @session.ProtocolTx ||
      event.truth_point is @session.ProtocolRx
    WireView =>
      event.truth_point is @session.WireTx ||
      event.truth_point is @session.WireRx
  }
}

///|
pub fn validate_session_trace_artifact(
  artifact : SessionTraceArtifact,
) -> Unit raise SessionTraceError {
  if artifact.header.schema_id != "lockwire.link-session-transcript" ||
    artifact.header.schema_version != 2 {
    raise SessionTraceError::InvalidArtifact(
      "unknown Session transcript schema",
    )
  }
  let mut expected_sequence = 1L
  let packet_refs : Array[Int64] = []
  let ordering_cursors : Array[TranscriptOrderingCursor] = []
  let mut payload_octets = 0
  for event in artifact.events {
    if event.sequence != expected_sequence {
      raise SessionTraceError::InvalidArtifact(
        "transcript event sequence is not contiguous",
      )
    }
    if event.logical_ns < 0L ||
      event.task_id <= 0 ||
      event.channel_id < 0 ||
      event.local_sequence <= 0L ||
      event.payload_length < 0 ||
      event.payload_digest <= 0L {
      raise SessionTraceError::InvalidArtifact(
        "transcript event contains invalid ordering or payload fields",
      )
    }
    match event.parent_event_id {
      Some(value) if value <= 0L =>
        raise SessionTraceError::InvalidArtifact(
          "parent event id must be positive",
        )
      _ => ()
    }
    let is_fault_fact = !(event.event_kind is PacketEvent)
    let has_complete_fault_binding = event.fault_epoch_generation is Some(_) &&
      event.fault_target is Some(_) &&
      event.fault_plan_digest is Some(_) &&
      event.fault_applied_at_ns is Some(_) &&
      event.fault_completed_at_ns is Some(_) &&
      event.fault_copied is Some(_) &&
      event.fault_held is Some(_) &&
      event.fault_dropped is Some(_)
    let has_any_fault_binding = event.fault_epoch_generation is Some(_) ||
      event.fault_target is Some(_) ||
      event.fault_plan_digest is Some(_) ||
      event.fault_applied_at_ns is Some(_) ||
      event.fault_completed_at_ns is Some(_) ||
      event.fault_copied is Some(_) ||
      event.fault_held is Some(_) ||
      event.fault_dropped is Some(_)
    if (
        is_fault_fact &&
        (
          event.fault_input_digest is None ||
          event.fault_output_digest is None ||
          !has_complete_fault_binding
        )
      ) ||
      (
        !is_fault_fact &&
        (
          event.fault_input_digest is Some(_) ||
          event.fault_output_digest is Some(_) ||
          has_any_fault_binding
        )
      ) {
      raise SessionTraceError::InvalidArtifact(
        "provider fault fact requires complete structured binding and lineage",
      )
    }
    if is_fault_fact {
      guard event.fault_epoch_generation is Some(generation) &&
        event.fault_target is Some(target) &&
        event.fault_plan_digest is Some(plan_digest) &&
        event.fault_applied_at_ns is Some(applied_at_ns) &&
        event.fault_completed_at_ns is Some(completed_at_ns) &&
        event.fault_held is Some(held) &&
        event.fault_dropped is Some(dropped) else {
        raise SessionTraceError::InvalidArtifact(
          "provider fault binding is incomplete",
        )
      }
      if generation != artifact.header.epoch_generation ||
        target == "" ||
        plan_digest <= 0L ||
        applied_at_ns < 0L ||
        completed_at_ns < applied_at_ns ||
        event.logical_ns != completed_at_ns ||
        (held && dropped) {
        raise SessionTraceError::InvalidArtifact(
          "provider fault binding is invalid",
        )
      }
    }
    validate_live_fault_event_fields(
      event.event_kind,
      event.live_fault_authorization_digest,
      event.live_fault_scope_digest,
      event.live_fault_mechanism,
      event.live_fault_used_hits,
      event.live_fault_remaining_hits,
      event.live_fault_used_octets,
      event.live_fault_remaining_octets,
    ) catch {
      SessionTraceError::InvalidConfig(reason) =>
        raise SessionTraceError::InvalidArtifact(reason)
      error => raise error
    }
    if !session_truth_direction_valid(event.truth_point, event.direction) {
      raise SessionTraceError::InvalidArtifact(
        "truth point and transcript direction do not match",
      )
    }
    validate_transcript_ordering(
      ordering_cursors,
      event.task_id,
      event.channel_id,
      event.local_sequence,
      event.logical_ns,
      artifact=true,
    )
    if is_fault_fact &&
      (
        event.payload_length != 0 ||
        event.payload_digest != session_payload_digest(b"")
      ) {
      raise SessionTraceError::InvalidArtifact(
        "provider fault fact must not contain a packet payload",
      )
    }
    if event.event_kind is LiveFaultFact &&
      !(artifact.header.recording_policy is @session.Forensic) {
      raise SessionTraceError::InvalidArtifact(
        "live fault facts require Forensic Recording",
      )
    }
    expected_sequence += 1L
    match event.packet_ref {
      Some(reference) => {
        if is_fault_fact {
          raise SessionTraceError::InvalidArtifact(
            "live fault authority fact cannot masquerade as a packet",
          )
        }
        if reference <= 0L {
          raise SessionTraceError::InvalidArtifact(
            "packet reference must be positive",
          )
        }
        if packet_refs.contains(reference) {
          raise SessionTraceError::InvalidArtifact(
            "duplicate transcript packet reference",
          )
        }
        let packet = require_session_packet(artifact.packets, reference)
        if packet.event_sequence != event.sequence ||
          packet.truth_point != event.truth_point ||
          packet.direction != event.direction ||
          packet.payload.length() != event.payload_length ||
          packet.payload_digest != event.payload_digest ||
          session_payload_digest(packet.payload) != event.payload_digest {
          raise SessionTraceError::InvalidArtifact(
            "packet/event reference, length, or digest mismatch",
          )
        }
        packet_refs.push(reference)
        payload_octets += packet.payload.length()
      }
      None =>
        if event.event_kind is PacketEvent &&
          !(artifact.header.recording_policy is @session.DigestOnly) {
          raise SessionTraceError::InvalidArtifact(
            "replayable transcript event lacks packet reference",
          )
        }
    }
  }
  if packet_refs.length() != artifact.packets.length() {
    raise SessionTraceError::InvalidArtifact(
      "unreferenced or duplicate packet block",
    )
  }
  match artifact.loss {
    Some(value) =>
      if value.first_loss_sequence <= 0L ||
        value.reason == "" ||
        value.dropped_count <= 0 {
        raise SessionTraceError::InvalidArtifact(
          "invalid transcript loss metadata",
        )
      }
    _ => ()
  }
  let terminal = artifact.terminal
  if terminal.final_event_sequence < 0L ||
    terminal.event_count < 0 ||
    terminal.packet_count < 0 ||
    terminal.payload_octets < 0 ||
    terminal.transcript_digest <= 0L ||
    terminal.final_event_sequence != expected_sequence - 1L ||
    terminal.event_count != artifact.events.length() ||
    terminal.packet_count != artifact.packets.length() ||
    terminal.payload_octets != payload_octets ||
    terminal.negotiated_capabilities_digest !=
    artifact.header.negotiated_capabilities_digest ||
    terminal.recording_policy != artifact.header.recording_policy ||
    terminal.transcript_digest !=
    session_transcript_digest(
      artifact.header,
      artifact.events,
      artifact.packets,
    ) {
    raise SessionTraceError::InvalidArtifact(
      "terminal Commit/Abort count or digest mismatch",
    )
  }
  match terminal.kind {
    TranscriptCommit =>
      if !terminal.complete || artifact.loss is Some(_) || terminal.reason != "" {
        raise SessionTraceError::InvalidArtifact(
          "Commit cannot claim an incomplete transcript",
        )
      }
    TranscriptAbort =>
      if terminal.complete || terminal.reason == "" {
        raise SessionTraceError::InvalidArtifact(
          "Abort cannot claim transcript complete",
        )
      }
  }
}

///|
pub fn session_payload_digest(payload : Bytes) -> Int64 {
  @core.stable_bytes_digest(payload)
}

///|
fn session_transcript_digest(
  header : SessionTraceHeader,
  events : Array[SessionTraceEvent],
  packets : Array[SessionPacketRecord],
) -> Int64 {
  let mut digest = session_trace_string(131L, header.schema_id)
  digest = session_trace_mix(digest, Int64::from_int(header.schema_version))
  digest = session_trace_mix(digest, header.epoch_id)
  digest = session_trace_mix(digest, header.epoch_generation)
  digest = session_trace_mix(digest, header.run_config_digest)
  digest = session_trace_mix(digest, header.negotiated_capabilities_digest)
  digest = session_trace_mix(digest, header.decorator_pipeline_digest)
  digest = session_trace_mix(
    digest,
    Int64::from_int(session_recording_policy_code(header.recording_policy)),
  )
  digest = session_trace_mix(
    digest,
    Int64::from_int(session_view_code(header.replay_view)),
  )
  digest = session_trace_mix(
    digest,
    Int64::from_int(session_family_code(header.link_family)),
  )
  for event in events {
    digest = session_trace_mix(
      digest,
      match event.event_kind {
        PacketEvent => 1L
        LiveFaultFact => 2L
        FaultOutcomeFact => 3L
      },
    )
    digest = session_trace_mix(digest, event.sequence)
    digest = session_trace_mix(
      digest,
      Int64::from_int(session_truth_point_code(event.truth_point)),
    )
    digest = session_trace_mix(
      digest,
      Int64::from_int(session_direction_code(event.direction)),
    )
    digest = session_trace_mix(digest, event.logical_ns)
    digest = session_trace_mix(digest, Int64::from_int(event.task_id))
    digest = session_trace_mix(digest, Int64::from_int(event.channel_id))
    digest = session_trace_mix(digest, event.local_sequence)
    digest = session_trace_mix(digest, event.parent_event_id.unwrap_or(-1L))
    digest = session_trace_mix(digest, event.packet_ref.unwrap_or(-1L))
    digest = session_trace_mix(digest, Int64::from_int(event.payload_length))
    digest = session_trace_mix(digest, event.payload_digest)
    digest = session_trace_string(digest, event.label)
    digest = session_trace_mix(digest, event.fault_input_digest.unwrap_or(-1L))
    digest = session_trace_mix(digest, event.fault_output_digest.unwrap_or(-1L))
    digest = session_trace_mix(
      digest,
      event.fault_epoch_generation.unwrap_or(-1L),
    )
    digest = session_trace_string(digest, event.fault_target.unwrap_or(""))
    digest = session_trace_mix(digest, event.fault_plan_digest.unwrap_or(-1L))
    digest = session_trace_mix(digest, event.fault_applied_at_ns.unwrap_or(-1L))
    digest = session_trace_mix(
      digest,
      event.fault_completed_at_ns.unwrap_or(-1L),
    )
    digest = session_trace_mix(
      digest,
      session_bool_option_digest(event.fault_copied),
    )
    digest = session_trace_mix(
      digest,
      session_bool_option_digest(event.fault_held),
    )
    digest = session_trace_mix(
      digest,
      session_bool_option_digest(event.fault_dropped),
    )
    digest = session_trace_mix(
      digest,
      event.live_fault_authorization_digest.unwrap_or(-1L),
    )
    digest = session_trace_mix(
      digest,
      event.live_fault_scope_digest.unwrap_or(-1L),
    )
    digest = session_trace_mix(
      digest,
      match event.live_fault_mechanism {
        Some(mechanism) =>
          Int64::from_int(session_fault_mechanism_code(mechanism))
        None => -1L
      },
    )
    digest = session_trace_mix(
      digest,
      event.live_fault_used_hits.unwrap_or(-1L),
    )
    digest = session_trace_mix(
      digest,
      event.live_fault_remaining_hits.unwrap_or(-1L),
    )
    digest = session_trace_mix(
      digest,
      event.live_fault_used_octets.unwrap_or(-1L),
    )
    digest = session_trace_mix(
      digest,
      event.live_fault_remaining_octets.unwrap_or(-1L),
    )
  }
  for packet in packets {
    digest = session_trace_mix(digest, packet.packet_ref)
    digest = session_trace_mix(digest, packet.event_sequence)
    digest = session_trace_mix(digest, packet.payload_digest)
    digest = session_trace_mix(digest, Int64::from_int(packet.payload.length()))
  }
  digest
}

///|
fn require_session_packet(
  packets : Array[SessionPacketRecord],
  packet_ref : Int64,
) -> SessionPacketRecord raise SessionTraceError {
  for packet in packets {
    if packet.packet_ref == packet_ref {
      return packet
    }
  }
  raise SessionTraceError::InvalidArtifact("missing packet reference")
}

///|
fn copy_session_packets(
  packets : Array[SessionPacketRecord],
) -> Array[SessionPacketRecord] {
  packets.map(fn(packet) {
    {
      packet_ref: packet.packet_ref,
      event_sequence: packet.event_sequence,
      truth_point: packet.truth_point,
      direction: packet.direction,
      payload: copy_session_bytes(packet.payload),
      payload_digest: packet.payload_digest,
    }
  })
}

///|
fn copy_session_bytes(bytes : Bytes) -> Bytes {
  let out : Array[Byte] = []
  for index in 0..<bytes.length() {
    out.push(bytes[index])
  }
  Bytes::from_array(out)
}

///|
fn session_trace_string(initial : Int64, value : String) -> Int64 {
  let mut digest = initial
  let bytes = @utf8.encode(value)
  for index in 0..<bytes.length() {
    digest = session_trace_mix(digest, Int64::from_int(bytes[index].to_int()))
  }
  session_trace_mix(digest, Int64::from_int(bytes.length()))
}

///|
fn session_trace_mix(state : Int64, value : Int64) -> Int64 {
  let modulus = 1_000_000_007L
  let normalized = (value % modulus + modulus) % modulus
  (state * 257L + normalized + 1L) % modulus
}

///|
fn session_recording_policy_code(value : @session.RecordingPolicy) -> Int {
  match value {
    @session.DigestOnly => 1
    @session.Replayable => 2
    @session.Forensic => 3
  }
}

///|
fn session_view_code(value : TranscriptView) -> Int {
  match value {
    ProtocolView => 1
    WireView => 2
  }
}

///|
fn session_family_code(value : @session.LinkFamily) -> Int {
  match value {
    @session.Ethernet => 1
    @session.Can => 2
    @session.Serial => 3
  }
}

///|
fn session_truth_point_code(value : @session.TruthPoint) -> Int {
  match value {
    @session.ProtocolTx => 1
    @session.WireTx => 2
    @session.WireRx => 3
    @session.ProtocolRx => 4
  }
}

///|
fn session_truth_direction_valid(
  point : @session.TruthPoint,
  direction : TranscriptDirection,
) -> Bool {
  match point {
    @session.ProtocolTx | @session.WireTx => direction is TranscriptTx
    @session.WireRx | @session.ProtocolRx => direction is TranscriptRx
  }
}

///|
fn validate_transcript_ordering(
  cursors : Array[TranscriptOrderingCursor],
  task_id : Int,
  channel_id : Int,
  local_sequence : Int64,
  logical_ns : Int64,
  artifact~ : Bool,
) -> Unit raise SessionTraceError {
  for cursor in cursors {
    if cursor.task_id == task_id && cursor.channel_id == channel_id {
      if local_sequence <= cursor.local_sequence ||
        logical_ns < cursor.logical_ns {
        if artifact {
          raise SessionTraceError::InvalidArtifact(
            "operation context is not monotonic within task/channel",
          )
        }
        raise SessionTraceError::InvalidConfig(
          "operation context is not monotonic within task/channel",
        )
      }
      cursor.local_sequence = local_sequence
      cursor.logical_ns = logical_ns
      return
    }
  }
  cursors.push({ task_id, channel_id, local_sequence, logical_ns })
}

///|
fn session_direction_code(value : TranscriptDirection) -> Int {
  match value {
    TranscriptTx => 1
    TranscriptRx => 2
  }
}

///|
fn session_fault_mechanism_code(value : @session.FaultMechanism) -> Int {
  match value {
    @session.Delay => 1
    @session.Drop => 2
    @session.Corrupt => 3
    @session.Duplicate => 4
    @session.Reorder => 5
  }
}

///|
fn validate_live_fault_event_fields(
  event_kind : SessionTraceEventKind,
  authorization_digest : Int64?,
  scope_digest : Int64?,
  mechanism : @session.FaultMechanism?,
  used_hits : Int64?,
  remaining_hits : Int64?,
  used_octets : Int64?,
  remaining_octets : Int64?,
) -> Unit raise SessionTraceError {
  match event_kind {
    PacketEvent =>
      if authorization_digest is Some(_) ||
        scope_digest is Some(_) ||
        mechanism is Some(_) ||
        used_hits is Some(_) ||
        remaining_hits is Some(_) ||
        used_octets is Some(_) ||
        remaining_octets is Some(_) {
        raise SessionTraceError::InvalidConfig(
          "non-live event cannot carry live fault authorization fields",
        )
      }
    FaultOutcomeFact =>
      if authorization_digest is Some(_) ||
        scope_digest is Some(_) ||
        used_hits is Some(_) ||
        remaining_hits is Some(_) ||
        used_octets is Some(_) ||
        remaining_octets is Some(_) ||
        mechanism is None {
        raise SessionTraceError::InvalidConfig(
          "offline provider fault fact requires only an actual mechanism",
        )
      }
    LiveFaultFact => {
      guard authorization_digest is Some(authorization) &&
        scope_digest is Some(scope) &&
        mechanism is Some(_) &&
        used_hits is Some(used_hit_count) &&
        remaining_hits is Some(remaining_hit_count) &&
        used_octets is Some(used_octet_count) &&
        remaining_octets is Some(remaining_octet_count) else {
        raise SessionTraceError::InvalidConfig(
          "live fault fact requires complete authorization and usage fields",
        )
      }
      if authorization <= 0L ||
        scope <= 0L ||
        used_hit_count <= 0L ||
        remaining_hit_count < 0L ||
        used_octet_count <= 0L ||
        remaining_octet_count < 0L {
        raise SessionTraceError::InvalidConfig(
          "live fault authorization and usage fields are invalid",
        )
      }
    }
  }
}

///|
fn provider_fault_output_digest(fact : ProviderFaultFact) -> Int64 {
  let bytes : Array[Byte] = []
  for index in 0..<fact.output_digest_count() {
    guard fact.output_digest_at(index) is Some(value) else { continue }
    for shift in [0, 8, 16, 24, 32, 40, 48, 56] {
      bytes.push(((value >> shift) & 0xffL).to_int().to_byte())
    }
  }
  @core.stable_bytes_digest(Bytes::from_array(bytes))
}

///|
fn session_bool_option_digest(value : Bool?) -> Int64 {
  match value {
    Some(true) => 1L
    Some(false) => 0L
    None => -1L
  }
}
