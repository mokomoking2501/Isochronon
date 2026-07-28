///|
/// Concrete typed Ethernet Link Session adapter over the native Npcap
/// substrate. Protocol semantics remain outside this package.

///|
pub(all) struct NativeNpcapLinkSessionAdapterDescriptor {
  id : String
  backend_id : String
  substrate : String
  envelope : String
  deadline : String
  default_live_open_allowed : Bool
  refuses_before_native_open : Bool
  live_evidence_present : Bool
} derive(Eq, Debug)

///|
pub fn native_npcap_link_session_adapter_descriptor() -> NativeNpcapLinkSessionAdapterDescriptor {
  {
    id: "native.link-session-adapter.npcap.ethernet",
    backend_id: "lockwire.native.npcap",
    substrate: "NativeNpcapLinkSession",
    envelope: "EthernetEnvelope",
    deadline: "Deadline[D]",
    default_live_open_allowed: false,
    refuses_before_native_open: true,
    live_evidence_present: false,
  }
}

///|
pub fn NativeNpcapLinkSessionAdapterDescriptor::passes_no_live(
  self : NativeNpcapLinkSessionAdapterDescriptor,
) -> Bool {
  self.id != "" &&
  self.backend_id == "lockwire.native.npcap" &&
  self.substrate == "NativeNpcapLinkSession" &&
  self.envelope == "EthernetEnvelope" &&
  self.deadline == "Deadline[D]" &&
  !self.default_live_open_allowed &&
  self.refuses_before_native_open &&
  !self.live_evidence_present
}

///|
pub(all) struct NativeNpcapOpenGateReport {
  interface_name : String
  allow_live : Bool
  permitted : Bool
  native_open_attempted : Bool
  reason : String
} derive(Eq, Debug)

///|
pub fn native_npcap_link_session_open_gate(
  interface_name : String,
  allow_live : Bool,
) -> NativeNpcapOpenGateReport {
  if interface_name == "" {
    return {
      interface_name,
      allow_live,
      permitted: false,
      native_open_attempted: false,
      reason: "manual interface required",
    }
  }
  if !allow_live {
    return {
      interface_name,
      allow_live,
      permitted: false,
      native_open_attempted: false,
      reason: "explicit live permission required before native open",
    }
  }
  {
    interface_name,
    allow_live,
    permitted: true,
    native_open_attempted: false,
    reason: "gate passed; native open has not executed",
  }
}

///|
pub(all) struct NativeNpcapIoFact {
  epoch_id : Int64
  epoch_generation : Int64
  backend_id : String
  endpoint : String
  operation : String
  truth_point : @session.TruthPoint
  copy_path : @session.CopyPath
  requested_deadline_ns : Int64?
  observed_wake_ns : Int64
  backend_raw_code : Int
  backend_detail : String
  backend_retryable : Bool
} derive(Eq, Debug)

///|
/// Opaque origin binding for the native monotonic high-resolution clock.
pub struct NativeHighresEpochClock {
  priv domain : @clock.DomainId
  priv started_at_ns : Int64
}

///|
pub fn native_highres_epoch_clock() -> NativeHighresEpochClock raise @session.SessionError {
  let started_at_ns = highres_micros() * 1_000L
  if started_at_ns <= 0L {
    raise @session.SessionError::Unsupported(
      "native high-resolution epoch clock is unavailable",
    )
  }
  {
    domain: @clock.DomainId::new(name="lockwire.native.highres"),
    started_at_ns,
  }
}

///|
pub fn NativeHighresEpochClock::domain(
  self : NativeHighresEpochClock,
) -> @clock.DomainId {
  self.domain
}

///|
pub fn NativeHighresEpochClock::started_at_ns(
  self : NativeHighresEpochClock,
) -> Int64 {
  self.started_at_ns
}

///|
pub fn NativeHighresEpochClock::now_ns(self : NativeHighresEpochClock) -> Int64 {
  ignore(self)
  highres_micros() * 1_000L
}

///|
pub struct NativeNpcapRxFrame[D] {
  priv envelope : @session.EthernetEnvelope
  priv fact : NativeNpcapIoFact
  priv observed_at : @clock.Instant[D]
}

///|
pub fn[D] NativeNpcapRxFrame::envelope(
  self : NativeNpcapRxFrame[D],
) -> @session.EthernetEnvelope {
  self.envelope
}

///|
pub fn[D] NativeNpcapRxFrame::fact(
  self : NativeNpcapRxFrame[D],
) -> NativeNpcapIoFact {
  self.fact
}

///|
pub fn[D] NativeNpcapRxFrame::observed_at(
  self : NativeNpcapRxFrame[D],
) -> @clock.Instant[D] {
  self.observed_at
}

///|
pub struct NativeNpcapLinkSessionAdapter[D] {
  priv substrate : NativeNpcapLinkSession
  priv epoch_id : @session.EpochId
  priv epoch_generation : Int64
  priv epoch_clock : NativeHighresEpochClock
  priv clock_domain : @clock.DomainId
  priv backend_id : String
  priv endpoint : String
  priv codec : @session_adapters.EnvelopeCodec[@session.EthernetEnvelope]
  priv mut closed : Bool
  priv phantom : D?
}

///|
pub fn[D] NativeNpcapLinkSessionAdapter::open(
  epoch : @session.RunEpoch[D],
  composition : @session_adapters.AdapterComposition,
  epoch_clock~ : NativeHighresEpochClock,
  interface_name : String,
  allow_live? : Bool = false,
) -> NativeNpcapLinkSessionAdapter[D] raise @session.SessionError {
  composition.validate_epoch(epoch)
  if composition.backend_id() != "lockwire.native.npcap" ||
    !(epoch.execution() is @session.LiveRun) {
    raise @session.SessionError::PermissionDenied(
      "Npcap Link Session Adapter requires an exact live Run Epoch",
    )
  }
  if epoch.started_at().domain() != epoch_clock.domain() ||
    epoch.started_at().ns() != epoch_clock.started_at_ns() {
    raise @session.SessionError::InvalidLifecycle(
      "Npcap Link Session Adapter requires the exact opaque native high-resolution epoch origin",
    )
  }
  let gate = native_npcap_link_session_open_gate(interface_name, allow_live)
  if !gate.permitted {
    raise @session.SessionError::PermissionDenied(gate.reason)
  }
  let base_config = native_link_session_config(NativeSessionNpcap)
  let config : NativeLinkSessionConfig = {
    ..base_config,
    interface_name,
    ethertype: 0,
    filter_expression: "",
    allow_live_open: true,
  }
  let substrate = NativeNpcapLinkSession::open(config) catch {
    error => raise native_npcap_session_error(epoch, "open", error, false)
  }
  {
    substrate,
    epoch_id: epoch.epoch_id(),
    epoch_generation: epoch.generation(),
    epoch_clock,
    clock_domain: epoch.clock_domain(),
    backend_id: epoch.backend_id(),
    endpoint: epoch.endpoint(),
    codec: @session_adapters.ethernet_envelope_codec(),
    closed: false,
    phantom: None,
  }
}

///|
pub fn[D] NativeNpcapLinkSessionAdapter::transmit(
  self : NativeNpcapLinkSessionAdapter[D],
  envelope : @session.EthernetEnvelope,
) -> NativeNpcapIoFact raise @session.SessionError {
  if self.closed {
    raise @session.SessionError::Closed
  }
  let raw = self.codec.encode(envelope)
  let sent = self.substrate.send_frame(raw) catch {
    error =>
      raise native_npcap_adapter_error(
        self,
        "send",
        @session.WireTx,
        error,
        true,
      )
  }
  if sent != raw.length() {
    raise @session.SessionError::BackendFailure({
      operation: "send",
      truth_point: @session.WireTx,
      backend_id: self.backend_id,
      raw_code: sent,
      detail: "Npcap reported a partial Ethernet frame send",
      retryable: false,
      trace_event_id: None,
    })
  }
  {
    epoch_id: self.epoch_id.value(),
    epoch_generation: self.epoch_generation,
    backend_id: self.backend_id,
    endpoint: self.endpoint,
    operation: "send",
    truth_point: @session.WireTx,
    copy_path: @session.MaterializedBytes,
    requested_deadline_ns: None,
    observed_wake_ns: self.epoch_clock.now_ns(),
    backend_raw_code: sent,
    backend_detail: "Npcap Ethernet frame sent",
    backend_retryable: false,
  }
}

///|
pub fn[D] NativeNpcapLinkSessionAdapter::receive(
  self : NativeNpcapLinkSessionAdapter[D],
  deadline : @session.Deadline[D],
) -> NativeNpcapRxFrame[D] raise @session.SessionError {
  ignore(self.phantom)
  if self.closed {
    raise @session.SessionError::Closed
  }
  if deadline.domain() != self.clock_domain {
    raise @session.SessionError::ClockDomainMismatch(
      self.clock_domain,
      deadline.domain(),
    )
  }
  let now_ns = self.epoch_clock.now_ns()
  if now_ns >= deadline.ns() {
    raise @session.SessionError::DeadlineExceeded
  }
  let timeout_ms = native_deadline_timeout_ms(deadline.ns(), now_ns)
  let raw = self.substrate.receive_frame(timeout_ms~) catch {
    error =>
      raise native_npcap_adapter_error(
        self,
        "receive",
        @session.WireRx,
        error,
        true,
      )
  }
  // Capture timestamps and the high-resolution Run Epoch clock are distinct
  // domains. Deadline evidence must stay in the epoch's monotonic domain.
  let observed_ns = self.epoch_clock.now_ns()
  if observed_ns > deadline.ns() {
    raise @session.SessionError::DeadlineExceeded
  }
  let envelope = self.codec.decode(raw)
  let fact : NativeNpcapIoFact = {
    epoch_id: self.epoch_id.value(),
    epoch_generation: self.epoch_generation,
    backend_id: self.backend_id,
    endpoint: self.endpoint,
    operation: "receive",
    truth_point: @session.WireRx,
    copy_path: @session.MaterializedBytes,
    requested_deadline_ns: Some(deadline.ns()),
    observed_wake_ns: observed_ns,
    backend_raw_code: raw.length(),
    backend_detail: "Npcap Ethernet frame captured",
    backend_retryable: false,
  }
  {
    envelope,
    fact,
    observed_at: @clock.Instant::new(domain=self.clock_domain, ns=observed_ns),
  }
}

///|
pub fn[D] NativeNpcapLinkSessionAdapter::close(
  self : NativeNpcapLinkSessionAdapter[D],
) -> Unit raise @session.SessionError {
  if self.closed {
    return
  }
  self.substrate.close() catch {
    error =>
      raise native_npcap_adapter_error(
        self,
        "close",
        @session.WireRx,
        error,
        false,
      )
  }
  self.closed = true
}

///|
fn native_deadline_timeout_ms(deadline_ns : Int64, now_ns : Int64) -> Int {
  let remaining_ns = deadline_ns - now_ns
  let rounded = (remaining_ns + 999_999L) / 1_000_000L
  if rounded <= 0L {
    1
  } else if rounded > 2_147_483_647L {
    2_147_483_647
  } else {
    rounded.to_int()
  }
}

///|
fn[D] native_npcap_session_error(
  epoch : @session.RunEpoch[D],
  operation : String,
  error : NativeLinkError,
  retryable : Bool,
) -> @session.SessionError {
  let (raw_code, detail) = match error {
    SystemError(_, code, message) => (code, message)
  }
  @session.SessionError::BackendFailure({
    operation,
    truth_point: if operation == "send" {
      @session.WireTx
    } else {
      @session.WireRx
    },
    backend_id: epoch.backend_id(),
    raw_code,
    detail,
    retryable,
    trace_event_id: None,
  })
}

///|
fn[D] native_npcap_adapter_error(
  adapter : NativeNpcapLinkSessionAdapter[D],
  operation : String,
  truth_point : @session.TruthPoint,
  error : NativeLinkError,
  retryable : Bool,
) -> @session.SessionError {
  let (raw_code, detail) = match error {
    SystemError(_, code, message) => (code, message)
  }
  @session.SessionError::BackendFailure({
    operation,
    truth_point,
    backend_id: adapter.backend_id,
    raw_code,
    detail,
    retryable,
    trace_event_id: None,
  })
}
