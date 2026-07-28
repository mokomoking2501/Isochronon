///|
/// MoonECAT provider adapter over the Lockwire Link Session contract.

///|
let moonecat_ethercat_type : Int = 0x88A4

///|
enum MoonEcatProviderBackend {
  SimBackend(
    @adapters.SimAdapter[@session.EthernetEnvelope, @clock.SimTruth],
    @mock.VirtualBus,
    Bool
  )
  ReplayBackend(@adapters.ReplayAdapter[@session.EthernetEnvelope])
}

///|
pub(all) struct ProviderIoFact {
  epoch_id : Int64
  epoch_generation : Int64
  transaction_generation : Int64
  truth_point : @session.TruthPoint
  direction : @trace.TranscriptDirection
  backend_id : String
  endpoint : String
  backend_operation : String
  backend_raw_code : Int
  backend_detail : String
  backend_retryable : Bool
  copy_path : @session.CopyPath
  requested_relative_timeout_ns : Int64?
  absolute_deadline_ns : Int64?
  observed_wake_ns : Int64
  remaining_before_ns : Int64?
  remaining_after_ns : Int64?
} derive(Eq, Debug)

///|
pub(all) struct ProviderDeadlineReport {
  transaction_generation : Int64
  recv_call_count : Int
  conversion_count : Int
  requested_relative_timeout_ns : Int64
  absolute_deadline_ns : Int64
  first_now_ns : Int64
  last_observed_wake_ns : Int64
  minimum_remaining_ns : Int64
  maximum_remaining_ns : Int64
  renewed : Bool
  budget_expanded : Bool
} derive(Eq, Debug)

///|
pub fn ProviderDeadlineReport::passes(self : ProviderDeadlineReport) -> Bool {
  self.transaction_generation > 0L &&
  self.recv_call_count > 0 &&
  self.conversion_count == 1 &&
  self.requested_relative_timeout_ns >= 0L &&
  self.absolute_deadline_ns ==
  self.first_now_ns + self.requested_relative_timeout_ns &&
  self.last_observed_wake_ns <= self.absolute_deadline_ns &&
  self.minimum_remaining_ns >= 0L &&
  self.maximum_remaining_ns <= self.requested_relative_timeout_ns &&
  !self.renewed &&
  !self.budget_expanded
}

///|
pub struct LinkSessionNic {
  session : @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth]
  epoch : @session.RunEpoch[@clock.SimTruth]
  pump : @session.ReceivePump[@clock.SimTruth]
  clock : @clock.VirtualClock[@clock.SimTruth]
  composition : @adapters.AdapterComposition
  codec : @adapters.EnvelopeCodec[@session.EthernetEnvelope]
  backend : MoonEcatProviderBackend
  recording : @adapters.RecordingAdapter[@session.EthernetEnvelope]
  fault : @adapters.FaultAdapter[@session.EthernetEnvelope]?
  task_id : @session.TaskId
  session_channel_id : @core.ChannelId
  wire_channel_id : @core.ChannelId
  fault_channel_id : @core.ChannelId
  mut session_sequence : Int64
  mut wire_sequence : Int64
  mut fault_sequence : Int64
  mut transaction_generation : Int64
  mut active_deadline_ns : Int64?
  mut first_deadline_now_ns : Int64
  mut requested_relative_timeout_ns : Int64
  mut deadline_conversion_count : Int
  mut recv_call_count : Int
  mut minimum_remaining_ns : Int64
  mut maximum_remaining_ns : Int64
  mut last_observed_wake_ns : Int64
  mut deadline_renewed : Bool
  mut budget_expanded : Bool
  mut last_tx_event_id : @session.EventId?
  io_facts : Array[ProviderIoFact]
  fault_facts : Array[@fault_provider.ProviderFaultFact]
  mut terminal_artifact : @trace.SessionTraceArtifact?
  mut finished : Bool
  mut closed : Bool
}

///|
pub fn LinkSessionNic::sim_one_slave(
  fault_drop_rx? : Bool = false,
  invalid_rx_prefix? : Bool = false,
) -> LinkSessionNic raise Error {
  let composition = @adapters.AdapterComposition::sim(
    recording=true,
    fault=fault_drop_rx,
  )
  let fault_plan = if fault_drop_rx {
    Some(
      @fault.BoundedFaultPlan::new(
        seed=7,
        rules=[
          @fault.SessionFaultRule::new(kind=@fault.Drop, schedule=@fault.Once),
        ],
        budget=@fault.FaultBufferBudget::new(
          max_frames=2,
          max_octets=4096,
          max_hold_ns=0L,
        ),
      ),
    )
  } else {
    None
  }
  let (session, epoch, pump, clock) = moonecat_begin_session(
    if fault_drop_rx {
      2L
    } else {
      1L
    },
    composition,
    fault_plan_digest?=fault_plan.map(fn(plan) { plan.digest() }),
  )
  let codec = @adapters.ethernet_envelope_codec()
  let sim : @adapters.SimAdapter[@session.EthernetEnvelope, @clock.SimTruth] = @adapters.SimAdapter::new(
    composition~,
  )
  sim.validate_epoch(epoch)
  let recording = moonecat_recording_adapter(epoch, composition, codec)
  let fault = match fault_plan {
    Some(plan) =>
      Some(
        @adapters.FaultAdapter::new(
          epoch,
          composition,
          truth_point=@session.WireRx,
          direction=@session.FaultRx,
          target="provider://moonecat/count-slaves/wire-rx",
          codec~,
          plan~,
        ),
      )
    None => None
  }
  let identity : @hal.SlaveIdentity = {
    vendor_id: 0x02,
    product_code: 0x044C2C52,
    revision: 0x00120000,
    serial: 0x00000001,
  }
  let bus = @mock.VirtualBus::new([
    @mock.VirtualSlave::new(0, identity, Bytes::new(256)),
  ])
  LinkSessionNic::make(
    session,
    epoch,
    pump,
    clock,
    composition,
    codec,
    SimBackend(sim, bus, invalid_rx_prefix),
    recording,
    fault,
  )
}

///|
pub fn LinkSessionNic::strict_replay(
  artifact : @trace.SessionTraceArtifact,
) -> LinkSessionNic raise Error {
  let composition = @adapters.AdapterComposition::replay(recording=true)
  let (session, epoch, pump, clock) = moonecat_begin_session(3L, composition)
  let codec = @adapters.ethernet_envelope_codec()
  let replay = @adapters.ReplayAdapter::new(
    epoch,
    composition~,
    codec~,
    artifact~,
    view=@trace.ProtocolView,
  )
  let recording = moonecat_recording_adapter(epoch, composition, codec)
  LinkSessionNic::make(
    session,
    epoch,
    pump,
    clock,
    composition,
    codec,
    ReplayBackend(replay),
    recording,
    None,
  )
}

///|
fn LinkSessionNic::make(
  session : @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth],
  epoch : @session.RunEpoch[@clock.SimTruth],
  pump : @session.ReceivePump[@clock.SimTruth],
  clock : @clock.VirtualClock[@clock.SimTruth],
  composition : @adapters.AdapterComposition,
  codec : @adapters.EnvelopeCodec[@session.EthernetEnvelope],
  backend : MoonEcatProviderBackend,
  recording : @adapters.RecordingAdapter[@session.EthernetEnvelope],
  fault : @adapters.FaultAdapter[@session.EthernetEnvelope]?,
) -> LinkSessionNic raise @session.SessionError {
  {
    session,
    epoch,
    pump,
    clock,
    composition,
    codec,
    backend,
    recording,
    fault,
    task_id: @session.TaskId::new(1),
    session_channel_id: @core.ChannelId(1),
    wire_channel_id: @core.ChannelId(2),
    fault_channel_id: @core.ChannelId(3),
    session_sequence: 0L,
    wire_sequence: 0L,
    fault_sequence: 0L,
    transaction_generation: 0L,
    active_deadline_ns: None,
    first_deadline_now_ns: 0L,
    requested_relative_timeout_ns: 0L,
    deadline_conversion_count: 0,
    recv_call_count: 0,
    minimum_remaining_ns: 0L,
    maximum_remaining_ns: 0L,
    last_observed_wake_ns: 0L,
    deadline_renewed: false,
    budget_expanded: false,
    last_tx_event_id: None,
    io_facts: [],
    fault_facts: [],
    terminal_artifact: None,
    finished: false,
    closed: false,
  }
}

///|
pub fn LinkSessionNic::finish(
  self : LinkSessionNic,
) -> @trace.SessionTraceArtifact raise Error {
  if self.finished {
    guard self.terminal_artifact is Some(artifact) else {
      raise @session.SessionError::InvalidLifecycle(
        "finished provider adapter has no terminal artifact",
      )
    }
    return artifact
  }
  match self.backend {
    ReplayBackend(replay) => replay.finish()
    SimBackend(_, _, _) => ()
  }
  match self.fault {
    Some(fault) => fault.finish()
    None => ()
  }
  let drain_at = @session.Deadline::at(
    @clock.Instant::new(
      domain=self.clock.domain(),
      ns=self.clock.now().ns() + 1L,
    ),
  )
  let completion = self.session.drain(self.epoch, drain_at)
  let artifact = self.recording.commit_after_drain(completion)
  self.terminal_artifact = Some(artifact)
  self.finished = true
  artifact
}

///|
pub fn LinkSessionNic::deadline_report(
  self : LinkSessionNic,
) -> ProviderDeadlineReport {
  {
    transaction_generation: self.transaction_generation,
    recv_call_count: self.recv_call_count,
    conversion_count: self.deadline_conversion_count,
    requested_relative_timeout_ns: self.requested_relative_timeout_ns,
    absolute_deadline_ns: self.active_deadline_ns.unwrap_or(0L),
    first_now_ns: self.first_deadline_now_ns,
    last_observed_wake_ns: self.last_observed_wake_ns,
    minimum_remaining_ns: self.minimum_remaining_ns,
    maximum_remaining_ns: self.maximum_remaining_ns,
    renewed: self.deadline_renewed,
    budget_expanded: self.budget_expanded,
  }
}

///|
pub fn LinkSessionNic::io_fact_count(self : LinkSessionNic) -> Int {
  self.io_facts.length()
}

///|
pub fn LinkSessionNic::io_fact_at(
  self : LinkSessionNic,
  index : Int,
) -> ProviderIoFact? {
  if index < 0 || index >= self.io_facts.length() {
    None
  } else {
    Some(self.io_facts[index])
  }
}

///|
pub fn LinkSessionNic::fault_fact_count(self : LinkSessionNic) -> Int {
  self.fault_facts.length()
}

///|
pub fn LinkSessionNic::fault_fact_at(
  self : LinkSessionNic,
  index : Int,
) -> @fault_provider.ProviderFaultFact? {
  if index < 0 || index >= self.fault_facts.length() {
    None
  } else {
    Some(self.fault_facts[index])
  }
}

///|
pub fn LinkSessionNic::live_fault_fact_count(self : LinkSessionNic) -> Int {
  self.fault_facts.filter(fn(fact) { fact.is_live() }).length()
}

///|
pub fn LinkSessionNic::backend_id(self : LinkSessionNic) -> String {
  self.composition.backend_id()
}

///|
pub fn LinkSessionNic::epoch_id(self : LinkSessionNic) -> Int64 {
  self.epoch.epoch_id().value()
}

///|
pub fn LinkSessionNic::protocol_send(
  self : LinkSessionNic,
  raw : Bytes,
) -> Int raise Error {
  if self.closed || self.finished {
    raise @hal.EcError::LinkDown
  }
  let envelope = self.codec.decode(raw)
  if envelope.ether_type() != moonecat_ethercat_type {
    raise @hal.EcError::SendFailed("LinkSessionNic requires EtherCAT frames")
  }
  self.transaction_generation += 1L
  self.active_deadline_ns = None
  self.deadline_conversion_count = 0
  self.recv_call_count = 0
  self.deadline_renewed = false
  self.budget_expanded = false
  let protocol_context = self.next_session_context(self.clock.now())
  let lease = self.session.acquire_tx(self.epoch, @session.MaterializedBytes)
  self.session.write_tx(self.epoch, lease, envelope)
  let submitted = self.session.submit_tx(self.epoch, lease, protocol_context)
  self.last_tx_event_id = Some(submitted.event_id())
  ignore(
    self.recording.observe(
      protocol_context,
      @session.ProtocolTx,
      @trace.TranscriptTx,
      envelope,
      label="moonecat.count-slaves.protocol-tx",
    ),
  )
  self.record_io_fact(
    protocol_context,
    @session.ProtocolTx,
    @trace.TranscriptTx,
    "protocol.send",
    @session.MaterializedBytes,
    None,
    None,
  )
  let wire_context = self.next_wire_context(self.clock.now())
  ignore(
    self.recording.observe(
      wire_context,
      @session.WireTx,
      @trace.TranscriptTx,
      envelope,
      label="moonecat.count-slaves.wire-tx",
    ),
  )
  self.record_io_fact(
    wire_context,
    @session.WireTx,
    @trace.TranscriptTx,
    "backend.send",
    @session.MaterializedBytes,
    None,
    None,
  )
  match self.backend {
    SimBackend(sim, bus, invalid_rx_prefix) => {
      sim.transmit(envelope)
      let response = self.codec.decode(bus.process_frame(raw))
      let ready = self.clock.advance(@core.Duration::from_ns(10L))
      if invalid_rx_prefix {
        sim.inject_rx(
          envelope=@session.EthernetEnvelope::new(
            source_mac=b"\x02\x00\x00\x00\x00\x02",
            destination_mac=b"\x02\x00\x00\x00\x00\x01",
            ether_type=0x0800,
            payload=b"\x00",
          ),
          context=self.next_session_context(ready),
          ready_at=ready,
          copy_path=@session.MaterializedBytes,
        )
      }
      sim.inject_rx(
        envelope=response,
        context=self.next_session_context(ready),
        ready_at=ready,
        copy_path=@session.MaterializedBytes,
      )
    }
    ReplayBackend(replay) =>
      replay.expect_tx(
        @session.ProtocolTx,
        protocol_context.logical_time().ns(),
        envelope,
      )
  }
  self.session.complete_tx(self.epoch, submitted)
  raw.length()
}

///|
pub fn LinkSessionNic::protocol_recv(
  self : LinkSessionNic,
  timeout : @hal.Duration,
) -> Bytes raise Error {
  if self.closed || self.finished {
    raise @hal.EcError::LinkDown
  }
  if self.transaction_generation <= 0L {
    raise @hal.EcError::RecvFailed(
      "LinkSessionNic recv requires a preceding send",
    )
  }
  let relative_ns = moonecat_duration_ns(timeout)
  let deadline = self.freeze_deadline(relative_ns)
  self.recv_call_count += 1
  let before = moonecat_nonnegative_remaining(
    deadline.ns(),
    self.clock.now().ns(),
  )
  self.note_remaining(before)
  let backend_frame : Result[
    (
      @session.EthernetEnvelope,
      @session.OperationContext[@clock.SimTruth],
      @clock.Instant[@clock.SimTruth],
      @session.CopyPath,
    ),
    Error,
  ] = match self.backend {
    SimBackend(sim, _, _) =>
      try {
        let frame = sim.poll_rx(deadline)
        Ok(
          (
            frame.envelope(),
            frame.context(),
            frame.ready_at(),
            frame.copy_path(),
          ),
        )
      } catch {
        @session.SessionError::DeadlineExceeded =>
          Err(@session.SessionError::DeadlineExceeded)
        error => raise error
      }
    ReplayBackend(replay) => {
      let envelope = replay.next_rx(deadline.ns())
      let ready = self.clock.advance(@core.Duration::from_ns(10L))
      Ok(
        (
          envelope,
          self.next_session_context(ready),
          ready,
          @session.MaterializedBytes,
        ),
      )
    }
  }
  guard backend_frame is Ok((wire_envelope, rx_context, ready_at, copy_path)) else {
    self.clock.set(deadline.absolute())
    self.last_observed_wake_ns = deadline.ns()
    self.note_remaining(0L)
    self.record_timeout_fact(deadline, relative_ns, before)
    raise @hal.EcError::RecvTimeout
  }
  if ready_at.ns() > self.clock.now().ns() {
    self.clock.set(ready_at)
  }
  self.last_observed_wake_ns = self.clock.now().ns()
  let after_backend = moonecat_nonnegative_remaining(
    deadline.ns(),
    self.last_observed_wake_ns,
  )
  self.note_remaining(after_backend)
  let wire_context = self.next_wire_context(self.clock.now())
  ignore(
    self.recording.observe(
      wire_context,
      @session.WireRx,
      @trace.TranscriptRx,
      wire_envelope,
      label="moonecat.count-slaves.wire-rx",
    ),
  )
  self.record_io_fact(
    wire_context,
    @session.WireRx,
    @trace.TranscriptRx,
    "backend.recv",
    copy_path,
    Some(before),
    Some(after_backend),
  )
  let protocol_envelope = match self.fault {
    Some(fault) => {
      let fault_context = self.next_fault_context(self.clock.now())
      let outcome = fault.apply_recorded(
        self.recording,
        fault_context,
        @session.WireRx,
        @session.FaultRx,
        wire_envelope,
        self.clock.now().ns(),
      )
      guard outcome.provider_fact() is Some(fact) else {
        raise @hal.EcError::RecvFailed(
          "fault hit must produce a recorded provider fact",
        )
      }
      self.fault_facts.push(fact)
      if outcome.is_dropped() {
        self.clock.set(deadline.absolute())
        self.last_observed_wake_ns = deadline.ns()
        self.note_remaining(0L)
        self.record_timeout_fact(deadline, relative_ns, after_backend)
        raise @hal.EcError::RecvTimeout
      }
      guard outcome.frame_count() == 1 && outcome.frame_at(0) is Some(frame) else {
        raise @hal.EcError::RecvFailed(
          "count_slaves provider expects one fault output frame",
        )
      }
      frame
    }
    None => wire_envelope
  }
  self.session.stage_rx(
    self.epoch,
    protocol_envelope,
    copy_path,
    rx_context,
    ready_at,
  )
  let lease = self.session.poll_rx(
    self.epoch,
    self.pump,
    self.task_id,
    deadline,
  )
  let received = self.session.read_rx(self.epoch, lease)
  self.session.release_rx(self.epoch, lease)
  ignore(
    self.recording.observe(
      rx_context,
      @session.ProtocolRx,
      @trace.TranscriptRx,
      received,
      label="moonecat.count-slaves.protocol-rx",
    ),
  )
  self.record_io_fact(
    rx_context,
    @session.ProtocolRx,
    @trace.TranscriptRx,
    "protocol.recv",
    copy_path,
    Some(after_backend),
    Some(after_backend),
  )
  self.codec.encode(received)
}

///|
pub fn LinkSessionNic::close_provider(self : LinkSessionNic) -> Unit {
  if self.closed {
    return
  }
  if !self.finished {
    ignore(self.finish()) catch {
      _ => ()
    }
  }
  self.session.close() catch {
    _ => ()
  }
  self.closed = true
}

///|
pub impl @hal.Nic for LinkSessionNic with fn open_(_name) {
  raise @hal.EcError::ConfigMismatch(
    "LinkSessionNic requires an explicit provider composition",
  )
}

///|
pub impl @hal.Nic for LinkSessionNic with fn send(self, raw) {
  self.protocol_send(raw) catch {
    error =>
      raise @hal.EcError::SendFailed(
        "LinkSessionNic send failed: " + @debug.to_string(error),
      )
  }
}

///|
pub impl @hal.Nic for LinkSessionNic with fn recv(self, timeout~) {
  self.protocol_recv(timeout) catch {
    @hal.EcError::RecvTimeout => raise @hal.EcError::RecvTimeout
    @hal.EcError::LinkDown => raise @hal.EcError::LinkDown
    error =>
      raise @hal.EcError::RecvFailed(
        "LinkSessionNic recv failed: " + @debug.to_string(error),
      )
  }
}

///|
pub impl @hal.Nic for LinkSessionNic with fn close(self) {
  self.close_provider()
}

///|
fn LinkSessionNic::next_session_context(
  self : LinkSessionNic,
  logical_time : @clock.Instant[@clock.SimTruth],
) -> @session.OperationContext[@clock.SimTruth] raise @session.SessionError {
  self.session_sequence += 1L
  @session.OperationContext::new(
    epoch_id=self.epoch.epoch_id(),
    task_id=self.task_id,
    channel_id=self.session_channel_id,
    logical_time~,
    local_sequence=self.session_sequence,
    parent_event_id?=self.last_tx_event_id,
  )
}

///|
fn LinkSessionNic::next_wire_context(
  self : LinkSessionNic,
  logical_time : @clock.Instant[@clock.SimTruth],
) -> @session.OperationContext[@clock.SimTruth] raise @session.SessionError {
  self.wire_sequence += 1L
  @session.OperationContext::new(
    epoch_id=self.epoch.epoch_id(),
    task_id=self.task_id,
    channel_id=self.wire_channel_id,
    logical_time~,
    local_sequence=self.wire_sequence,
    parent_event_id?=self.last_tx_event_id,
  )
}

///|
fn LinkSessionNic::next_fault_context(
  self : LinkSessionNic,
  logical_time : @clock.Instant[@clock.SimTruth],
) -> @session.OperationContext[@clock.SimTruth] raise @session.SessionError {
  self.fault_sequence += 1L
  @session.OperationContext::new(
    epoch_id=self.epoch.epoch_id(),
    task_id=self.task_id,
    channel_id=self.fault_channel_id,
    logical_time~,
    local_sequence=self.fault_sequence,
    parent_event_id?=self.last_tx_event_id,
  )
}

///|
fn LinkSessionNic::freeze_deadline(
  self : LinkSessionNic,
  relative_ns : Int64,
) -> @session.Deadline[@clock.SimTruth] raise @session.SessionError {
  let now = self.clock.now()
  match self.active_deadline_ns {
    Some(frozen) => {
      if frozen !=
        self.first_deadline_now_ns + self.requested_relative_timeout_ns {
        self.deadline_renewed = true
      }
      @session.Deadline::at(@clock.Instant::new(domain=now.domain(), ns=frozen))
    }
    None => {
      let deadline = @session.Deadline::after(
        now,
        @core.Duration::from_ns(relative_ns),
      )
      self.active_deadline_ns = Some(deadline.ns())
      self.first_deadline_now_ns = now.ns()
      self.requested_relative_timeout_ns = relative_ns
      self.deadline_conversion_count += 1
      self.minimum_remaining_ns = relative_ns
      self.maximum_remaining_ns = relative_ns
      deadline
    }
  }
}

///|
fn LinkSessionNic::note_remaining(
  self : LinkSessionNic,
  remaining : Int64,
) -> Unit {
  if remaining > self.requested_relative_timeout_ns {
    self.budget_expanded = true
  }
  if remaining < self.minimum_remaining_ns {
    self.minimum_remaining_ns = remaining
  }
  if remaining > self.maximum_remaining_ns {
    self.maximum_remaining_ns = remaining
  }
}

///|
fn LinkSessionNic::record_io_fact(
  self : LinkSessionNic,
  context : @session.OperationContext[@clock.SimTruth],
  truth_point : @session.TruthPoint,
  direction : @trace.TranscriptDirection,
  operation : String,
  copy_path : @session.CopyPath,
  remaining_before_ns : Int64?,
  remaining_after_ns : Int64?,
) -> Unit {
  let observed_wake_ns = context.logical_time().ns()
  let deadline = self.active_deadline_ns
  self.io_facts.push({
    epoch_id: self.epoch.epoch_id().value(),
    epoch_generation: self.epoch.generation(),
    transaction_generation: self.transaction_generation,
    truth_point,
    direction,
    backend_id: self.epoch.backend_id(),
    endpoint: self.epoch.endpoint(),
    backend_operation: operation,
    backend_raw_code: 0,
    backend_detail: "provider operation completed",
    backend_retryable: false,
    copy_path,
    requested_relative_timeout_ns: if deadline is Some(_) {
      Some(self.requested_relative_timeout_ns)
    } else {
      None
    },
    absolute_deadline_ns: deadline,
    observed_wake_ns,
    remaining_before_ns,
    remaining_after_ns,
  })
}

///|
fn LinkSessionNic::record_timeout_fact(
  self : LinkSessionNic,
  deadline : @session.Deadline[@clock.SimTruth],
  relative_ns : Int64,
  remaining_before_ns : Int64,
) -> Unit {
  self.io_facts.push({
    epoch_id: self.epoch.epoch_id().value(),
    epoch_generation: self.epoch.generation(),
    transaction_generation: self.transaction_generation,
    truth_point: @session.WireRx,
    direction: @trace.TranscriptRx,
    backend_id: self.epoch.backend_id(),
    endpoint: self.epoch.endpoint(),
    backend_operation: "backend.recv.timeout",
    backend_raw_code: -2,
    backend_detail: "absolute Link Session deadline exhausted",
    backend_retryable: false,
    copy_path: @session.MaterializedBytes,
    requested_relative_timeout_ns: Some(relative_ns),
    absolute_deadline_ns: Some(deadline.ns()),
    observed_wake_ns: self.clock.now().ns(),
    remaining_before_ns: Some(remaining_before_ns),
    remaining_after_ns: Some(0L),
  })
}

///|
fn moonecat_begin_session(
  epoch_id : Int64,
  composition : @adapters.AdapterComposition,
  fault_plan_digest? : Int64,
) -> (
  @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth],
  @session.RunEpoch[@clock.SimTruth],
  @session.ReceivePump[@clock.SimTruth],
  @clock.VirtualClock[@clock.SimTruth],
) raise @session.SessionError {
  let domain = @clock.DomainId::new(name="moonecat-link-session")
  let clock : @clock.VirtualClock[@clock.SimTruth] = @clock.VirtualClock::new(
    domain~,
    seed=17,
  )
  clock.set(@clock.Instant::new(domain~, ns=100L))
  let capabilities = @session.SessionCapabilities::new(
    schema=@session.capability_schema_v1(),
    family=@session.Ethernet,
    limits=@session.LinkLimits::new(
      max_frame_octets=1518,
      max_leases=16,
      max_in_flight=4,
    ),
    timing=@session.TimingCapabilities::new(
      clock_domain=domain,
      resolution_ns=1L,
      monotonic=true,
      typed_deadline=true,
    ),
    truth_points=[
      @session.ProtocolTx,
      @session.WireTx,
      @session.WireRx,
      @session.ProtocolRx,
    ],
    recording_policies=[@session.Replayable, @session.Forensic],
    fault_mechanisms=[@session.Drop],
    copy_paths=[@session.MaterializedBytes, @session.RecordingCopy],
    determinism=@session.DeterminismCapabilities::new(
      seeded_ordering=true,
      strict_replay=true,
      stable_digest=true,
    ),
  )
  let fault_binding = match fault_plan_digest {
    Some(digest) =>
      Some(
        @session.FaultPlanBinding::new(
          digest=@session.FaultPlanDigest::new(digest),
          required_mechanisms=[@session.Drop],
        ),
      )
    None => None
  }
  let config = @session.RunEpochConfig::new(
    epoch_id=@session.EpochId::new(epoch_id),
    seed=17,
    started_at=clock.now(),
    decorator_pipeline=composition.pipeline(),
    fault_plan?=fault_binding,
    recording_policy=@session.Replayable,
    resource_budget=@session.RunResourceBudget::new(
      max_leases=8,
      max_in_flight=2,
    ),
    backend_id=composition.backend_id(),
    endpoint="provider://moonecat/count-slaves",
  )
  let session : @session.LinkSession[@session.EthernetEnvelope, @clock.SimTruth] = @session.LinkSession::new(
    capabilities,
  )
  let requirements = @session.CapabilityRequirements::new(
    schema=@session.capability_schema_v1(),
    family=@session.Ethernet,
    minimum_frame_octets=64,
    minimum_leases=4,
    minimum_in_flight=1,
    required_truth_points=[
      @session.ProtocolTx,
      @session.WireTx,
      @session.WireRx,
      @session.ProtocolRx,
    ],
    allowed_recording_policies=[@session.Replayable],
    required_fault_mechanisms=if fault_binding is Some(_) {
      [@session.Drop]
    } else {
      []
    },
    required_copy_paths=[@session.MaterializedBytes],
    require_monotonic=true,
    require_typed_deadline=true,
    require_seeded_ordering=true,
    require_strict_replay=true,
  )
  let epoch = session.begin_epoch(
    config,
    requirements,
    @session.CapabilityEvidence::new(
      capability_digest=capabilities.digest(),
      level=@session.Observed,
      provenance="provider-owned MoonECAT LinkSessionNic",
    ),
    @session.RunAuthorization::offline(),
  )
  let pump = session.open_receive_pump(epoch, @session.TaskId::new(1))
  (session, epoch, pump, clock)
}

///|
fn moonecat_recording_adapter(
  epoch : @session.RunEpoch[@clock.SimTruth],
  composition : @adapters.AdapterComposition,
  codec : @adapters.EnvelopeCodec[@session.EthernetEnvelope],
) -> @adapters.RecordingAdapter[@session.EthernetEnvelope] raise Error {
  @adapters.RecordingAdapter::new(
    epoch,
    composition,
    codec~,
    view=@trace.ProtocolView,
    budget=@trace.TraceBudget::new(
      max_events=32,
      max_payload_octets=64 * 1024,
      chunk_event_count=8,
      chunk_octets=16 * 1024,
      max_pending_chunks=8,
    ),
    failure_policy=@trace.AbortOnLoss,
    sink=@trace.MemoryTraceSink::new(),
  )
}

///|
fn moonecat_duration_ns(duration : @hal.Duration) -> Int64 {
  match duration {
    @hal.Duration(ns) => if ns < 0L { 0L } else { ns }
  }
}

///|
fn moonecat_nonnegative_remaining(deadline_ns : Int64, now_ns : Int64) -> Int64 {
  if now_ns >= deadline_ns {
    0L
  } else {
    deadline_ns - now_ns
  }
}
