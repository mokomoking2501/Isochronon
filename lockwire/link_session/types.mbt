///|
/// Protocol-neutral Link Session contract types.

///|
pub fn package_id() -> String {
  "lockwire/link_session"
}

///|
pub(all) enum LinkFamily {
  Ethernet
  Can
  Serial
} derive(Eq, Debug, Compare)

///|
pub(all) enum TruthPoint {
  ProtocolTx
  WireTx
  WireRx
  ProtocolRx
} derive(Eq, Debug, Compare)

///|
pub(all) enum RecordingPolicy {
  DigestOnly
  Replayable
  Forensic
} derive(Eq, Debug, Compare)

///|
pub(all) enum CopyPath {
  MaterializedBytes
  PooledCopy
  BorrowedBuffer
  DeviceOwnedBuffer
  DmaMappedBuffer
  RecordingCopy
} derive(Eq, Debug, Compare)

///|
pub(all) enum ExecutionClass {
  Offline
  LiveCapable
} derive(Eq, Debug, Compare)

///|
pub struct EpochId {
  priv value : Int64
} derive(Eq, Debug, Compare)

///|
pub fn EpochId::new(value : Int64) -> EpochId raise SessionError {
  if value <= 0L {
    raise SessionError::InvalidLifecycle("epoch id must be positive")
  }
  { value, }
}

///|
pub fn EpochId::value(self : EpochId) -> Int64 {
  self.value
}

///|
pub struct TaskId {
  priv value : Int
} derive(Eq, Debug, Compare)

///|
pub fn TaskId::new(value : Int) -> TaskId raise SessionError {
  if value <= 0 {
    raise SessionError::InvalidLifecycle("task id must be positive")
  }
  { value, }
}

///|
pub fn TaskId::value(self : TaskId) -> Int {
  self.value
}

///|
pub struct EventId {
  priv epoch_id : EpochId
  priv epoch_generation : Int64
  priv sequence : Int64
} derive(Eq, Debug, Compare)

///|
fn EventId::new(
  epoch_id : EpochId,
  epoch_generation : Int64,
  sequence : Int64,
) -> EventId raise SessionError {
  if epoch_generation <= 0L || sequence <= 0L {
    raise SessionError::InvalidLifecycle("event id must be positive")
  }
  { epoch_id, epoch_generation, sequence }
}

///|
pub fn EventId::value(self : EventId) -> Int64 {
  self.sequence
}

///|
pub fn EventId::epoch_id(self : EventId) -> EpochId {
  self.epoch_id
}

///|
pub(all) enum SerialDirection {
  Ingress
  Egress
} derive(Eq, Debug, Compare)

///|
pub trait LinkEnvelope {
  fn family(Self) -> LinkFamily
  fn octet_len(Self) -> Int
}

///|
pub struct EthernetEnvelope {
  priv source_mac : Bytes
  priv destination_mac : Bytes
  priv ether_type : Int
  priv vlan_tci : Int?
  priv payload : Bytes
}

///|
pub fn EthernetEnvelope::new(
  source_mac~ : Bytes,
  destination_mac~ : Bytes,
  ether_type~ : Int,
  vlan_tci? : Int,
  payload~ : Bytes,
) -> EthernetEnvelope raise SessionError {
  if source_mac.length() != 6 || destination_mac.length() != 6 {
    raise SessionError::InvalidEnvelope("Ethernet MAC must contain 6 octets")
  }
  if ether_type < 0 || ether_type > 0xffff {
    raise SessionError::InvalidEnvelope("EtherType must fit UInt16")
  }
  match vlan_tci {
    Some(value) if value < 0 || value > 0xffff =>
      raise SessionError::InvalidEnvelope("VLAN TCI must fit UInt16")
    _ => ()
  }
  { source_mac, destination_mac, ether_type, vlan_tci, payload }
}

///|
pub fn EthernetEnvelope::source_mac(self : EthernetEnvelope) -> Bytes {
  self.source_mac
}

///|
pub fn EthernetEnvelope::destination_mac(self : EthernetEnvelope) -> Bytes {
  self.destination_mac
}

///|
pub fn EthernetEnvelope::ether_type(self : EthernetEnvelope) -> Int {
  self.ether_type
}

///|
pub fn EthernetEnvelope::vlan_tci(self : EthernetEnvelope) -> Int? {
  self.vlan_tci
}

///|
pub fn EthernetEnvelope::payload(self : EthernetEnvelope) -> Bytes {
  self.payload
}

///|
pub impl LinkEnvelope for EthernetEnvelope with fn octet_len(self) {
  14 + (if self.vlan_tci is Some(_) { 4 } else { 0 }) + self.payload.length()
}

///|
pub impl LinkEnvelope for EthernetEnvelope with fn family(_self) {
  Ethernet
}

///|
pub struct CanEnvelope {
  priv arbitration_id : Int
  priv extended : Bool
  priv remote : Bool
  priv fd : Bool
  priv dlc : Int
  priv payload : Bytes
}

///|
pub fn CanEnvelope::new(
  arbitration_id~ : Int,
  extended~ : Bool,
  remote? : Bool = false,
  fd? : Bool = false,
  dlc~ : Int,
  payload~ : Bytes,
) -> CanEnvelope raise SessionError {
  let max_id = if extended { 0x1fff_ffff } else { 0x7ff }
  if arbitration_id < 0 || arbitration_id > max_id {
    raise SessionError::InvalidEnvelope("CAN arbitration id out of range")
  }
  if dlc < 0 || dlc > 15 {
    raise SessionError::InvalidEnvelope("CAN DLC out of range")
  }
  if remote && fd {
    raise SessionError::InvalidEnvelope("remote CAN frame cannot use CAN FD")
  }
  if remote && !payload.is_empty() {
    raise SessionError::InvalidEnvelope("remote CAN frame cannot carry payload")
  }
  if !fd && dlc > 8 {
    raise SessionError::InvalidEnvelope("classic CAN DLC exceeds 8")
  }
  if !remote && payload.length() != can_dlc_octets(dlc) {
    raise SessionError::InvalidEnvelope(
      "CAN payload length does not match encoded DLC",
    )
  }
  { arbitration_id, extended, remote, fd, dlc, payload }
}

///|
pub fn CanEnvelope::arbitration_id(self : CanEnvelope) -> Int {
  self.arbitration_id
}

///|
pub fn CanEnvelope::payload(self : CanEnvelope) -> Bytes {
  self.payload
}

///|
pub fn CanEnvelope::is_extended(self : CanEnvelope) -> Bool {
  self.extended
}

///|
pub fn CanEnvelope::is_remote(self : CanEnvelope) -> Bool {
  self.remote
}

///|
pub fn CanEnvelope::is_fd(self : CanEnvelope) -> Bool {
  self.fd
}

///|
pub fn CanEnvelope::dlc(self : CanEnvelope) -> Int {
  self.dlc
}

///|
pub impl LinkEnvelope for CanEnvelope with fn octet_len(self) {
  self.payload.length()
}

///|
pub impl LinkEnvelope for CanEnvelope with fn family(_self) {
  Can
}

///|
pub struct SerialChunk[D] {
  priv direction : SerialDirection
  priv start : @clock.Instant[D]
  priv end : @clock.Instant[D]
  priv payload : Bytes
}

///|
pub fn[D] SerialChunk::new(
  direction~ : SerialDirection,
  start~ : @clock.Instant[D],
  end~ : @clock.Instant[D],
  payload~ : Bytes,
) -> SerialChunk[D] raise SessionError {
  if start.domain() != end.domain() {
    raise SessionError::ClockDomainMismatch(start.domain(), end.domain())
  }
  if end.ns() < start.ns() {
    raise SessionError::InvalidEnvelope("serial chunk end precedes start")
  }
  { direction, start, end, payload }
}

///|
pub fn[D] SerialChunk::payload(self : SerialChunk[D]) -> Bytes {
  self.payload
}

///|
pub fn[D] SerialChunk::direction(self : SerialChunk[D]) -> SerialDirection {
  self.direction
}

///|
pub fn[D] SerialChunk::start(self : SerialChunk[D]) -> @clock.Instant[D] {
  self.start
}

///|
pub fn[D] SerialChunk::end(self : SerialChunk[D]) -> @clock.Instant[D] {
  self.end
}

///|
pub impl[D] LinkEnvelope for SerialChunk[D] with fn octet_len(self) {
  self.payload.length()
}

///|
pub impl[D] LinkEnvelope for SerialChunk[D] with fn family(_self) {
  Serial
}

///|
pub struct Deadline[D] {
  priv absolute : @clock.Instant[D]
}

///|
pub fn[D] Deadline::at(absolute : @clock.Instant[D]) -> Deadline[D] {
  { absolute, }
}

///|
pub fn[D] Deadline::after(
  now : @clock.Instant[D],
  duration : @core.Duration,
) -> Deadline[D] raise SessionError {
  let delta = duration.ns()
  if delta < 0L {
    raise SessionError::InvalidDeadline(
      "relative duration must be non-negative",
    )
  }
  if now.ns() > 9_223_372_036_854_775_807L - delta {
    raise SessionError::InvalidDeadline("absolute deadline overflow")
  }
  { absolute: @clock.Instant::new(domain=now.domain(), ns=now.ns() + delta) }
}

///|
pub fn[D] Deadline::absolute(self : Deadline[D]) -> @clock.Instant[D] {
  self.absolute
}

///|
pub fn[D] Deadline::domain(self : Deadline[D]) -> @clock.DomainId {
  self.absolute.domain()
}

///|
pub fn[D] Deadline::ns(self : Deadline[D]) -> Int64 {
  self.absolute.ns()
}

///|
pub struct OperationContext[D] {
  priv epoch_id : EpochId
  priv task_id : TaskId
  priv channel_id : @core.ChannelId
  priv logical_time : @clock.Instant[D]
  priv local_sequence : Int64
  priv parent_event_id : EventId?
}

///|
pub fn[D] OperationContext::new(
  epoch_id~ : EpochId,
  task_id~ : TaskId,
  channel_id~ : @core.ChannelId,
  logical_time~ : @clock.Instant[D],
  local_sequence~ : Int64,
  parent_event_id? : EventId,
) -> OperationContext[D] raise SessionError {
  if local_sequence <= 0L {
    raise SessionError::InvalidOrdering("local sequence must be positive")
  }
  if channel_id.value() < 0 {
    raise SessionError::InvalidOrdering("channel id must be non-negative")
  }
  {
    epoch_id,
    task_id,
    channel_id,
    logical_time,
    local_sequence,
    parent_event_id,
  }
}

///|
pub fn[D] OperationContext::epoch_id(self : OperationContext[D]) -> EpochId {
  self.epoch_id
}

///|
pub fn[D] OperationContext::task_id(self : OperationContext[D]) -> TaskId {
  self.task_id
}

///|
pub fn[D] OperationContext::channel_id(
  self : OperationContext[D],
) -> @core.ChannelId {
  self.channel_id
}

///|
pub fn[D] OperationContext::logical_time(
  self : OperationContext[D],
) -> @clock.Instant[D] {
  self.logical_time
}

///|
pub fn[D] OperationContext::local_sequence(self : OperationContext[D]) -> Int64 {
  self.local_sequence
}

///|
pub fn[D] OperationContext::parent_event_id(
  self : OperationContext[D],
) -> EventId? {
  self.parent_event_id
}

///|
pub(all) struct BackendDetail {
  operation : String
  truth_point : TruthPoint
  backend_id : String
  raw_code : Int
  detail : String
  retryable : Bool
  trace_event_id : EventId?
} derive(Eq, Debug)

///|
pub(all) suberror SessionError {
  Closed
  DeadlineExceeded
  ReplayExhausted
  TranscriptMismatch
  PermissionDenied(String)
  Unsupported(String)
  ResourceExhausted(String)
  BackendFailure(BackendDetail)
  InvalidEnvelope(String)
  InvalidDeadline(String)
  InvalidOrdering(String)
  InvalidLifecycle(String)
  ClockDomainMismatch(@clock.DomainId, @clock.DomainId)
  CapabilityMismatch(CapabilityMismatch)
}

///|
fn can_dlc_octets(dlc : Int) -> Int {
  match dlc {
    0..=8 => dlc
    9 => 12
    10 => 16
    11 => 20
    12 => 24
    13 => 32
    14 => 48
    15 => 64
    _ => 0
  }
}
