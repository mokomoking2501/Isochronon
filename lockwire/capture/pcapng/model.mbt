///|
pub fn package_id() -> String {
  "lockwire/capture/pcapng"
}

///|
pub(all) suberror PcapngError {
  InvalidPolicy(String)
  CaptureLimitExceeded(String)
  InvalidCapture(String)
  IncompleteCapture(String)
  InvalidCorrelation(String)
  InvalidProcessPlan(String)
} derive(Eq, Debug)

///|
pub(all) enum PcapngCaptureDomain {
  PcapngCaptureContent
}

///|
pub impl @isocontent.ContentDomain for PcapngCaptureDomain with fn separator(
  _self,
) {
  "lockwire.pcapng-capture"
}

///|
pub(all) enum PcapngPacketDomain {
  PcapngPacketContent
}

///|
pub impl @isocontent.ContentDomain for PcapngPacketDomain with fn separator(
  _self,
) {
  "lockwire.pcapng-packet"
}

///|
pub(all) enum CaptureMappingDomain {
  CaptureMappingContent
}

///|
pub impl @isocontent.ContentDomain for CaptureMappingDomain with fn separator(
  _self,
) {
  "lockwire.capture-trace-mapping"
}

///|
pub(all) enum CaptureReplayDomain {
  CaptureReplayContent
}

///|
pub impl @isocontent.ContentDomain for CaptureReplayDomain with fn separator(
  _self,
) {
  "lockwire.capture-replay-artifact"
}

///|
pub(all) enum ProviderCaptureFilterDomain {
  ProviderCaptureFilterContent
}

///|
pub impl @isocontent.ContentDomain for ProviderCaptureFilterDomain with fn separator(
  _self,
) {
  "lockwire.provider-capture-filter"
}

///|
pub(all) enum HostToolIdentityDomain {
  HostToolIdentityContent
}

///|
pub impl @isocontent.ContentDomain for HostToolIdentityDomain with fn separator(
  _self,
) {
  "lockwire.host-tool-identity"
}

///|
/// Closed first-target capture budget. The only variable is the exact IDB name
/// pinned by the resolved host composition.
pub struct PcapngCapturePolicy {
  priv target_interface_name : String
}

///|
pub fn PcapngCapturePolicy::verification_target(
  target_interface_name : String,
) -> PcapngCapturePolicy raise PcapngError {
  if target_interface_name.is_empty() ||
    target_interface_name.length() > 1024 ||
    contains_nul(target_interface_name) {
    raise InvalidPolicy("target interface name is invalid")
  }
  { target_interface_name, }
}

///|
pub fn PcapngCapturePolicy::target_interface_name(
  self : PcapngCapturePolicy,
) -> String {
  self.target_interface_name
}

///|
pub fn PcapngCapturePolicy::expected_link_type(
  _self : PcapngCapturePolicy,
) -> Int {
  1
}

///|
pub fn PcapngCapturePolicy::full_snaplen(_self : PcapngCapturePolicy) -> Int {
  262144
}

///|
pub fn PcapngCapturePolicy::max_duration_seconds(
  _self : PcapngCapturePolicy,
) -> Int {
  30
}

///|
pub fn PcapngCapturePolicy::max_packets(_self : PcapngCapturePolicy) -> Int {
  8192
}

///|
pub fn PcapngCapturePolicy::max_capture_bytes(
  _self : PcapngCapturePolicy,
) -> Int {
  16 * 1024 * 1024
}

///|
pub fn PcapngCapturePolicy::max_blocks(_self : PcapngCapturePolicy) -> Int {
  16_384
}

///|
pub fn PcapngCapturePolicy::requires_zero_drop_statistics(
  _self : PcapngCapturePolicy,
) -> Bool {
  true
}

///|
pub(all) enum PcapngByteOrder {
  LittleEndian
  BigEndian
} derive(Eq, Debug)

///|
pub fn PcapngByteOrder::label(self : PcapngByteOrder) -> String {
  match self {
    LittleEndian => "little-endian"
    BigEndian => "big-endian"
  }
}

///|
pub(all) enum PcapngDirection {
  DirectionUnknown
  DirectionInbound
  DirectionOutbound
} derive(Eq, Debug)

///|
pub fn PcapngDirection::label(self : PcapngDirection) -> String {
  match self {
    DirectionUnknown => "unknown"
    DirectionInbound => "inbound"
    DirectionOutbound => "outbound"
  }
}

///|
/// Unsigned 64-bit pcapng value kept as two non-negative 32-bit words so the
/// public parser has identical behavior on all MoonBit targets.
pub struct PcapngU64 {
  priv high : Int64
  priv low : Int64
}

///|
fn PcapngU64::from_words(high : Int64, low : Int64) -> PcapngU64 {
  { high, low }
}

///|
pub fn PcapngU64::high_word(self : PcapngU64) -> Int64 {
  self.high
}

///|
pub fn PcapngU64::low_word(self : PcapngU64) -> Int64 {
  self.low
}

///|
pub fn PcapngU64::is_zero(self : PcapngU64) -> Bool {
  self.high == 0L && self.low == 0L
}

///|
pub struct PcapngInterface {
  priv id : Int
  priv name : String
  priv link_type : Int
  priv snaplen : Int
  priv timestamp_resolution : Int
  priv timestamp_base_two : Bool
}

///|
pub fn PcapngInterface::id(self : PcapngInterface) -> Int {
  self.id
}

///|
pub fn PcapngInterface::name(self : PcapngInterface) -> String {
  self.name
}

///|
pub fn PcapngInterface::link_type(self : PcapngInterface) -> Int {
  self.link_type
}

///|
pub fn PcapngInterface::snaplen(self : PcapngInterface) -> Int {
  self.snaplen
}

///|
pub fn PcapngInterface::timestamp_resolution(self : PcapngInterface) -> Int {
  self.timestamp_resolution
}

///|
pub fn PcapngInterface::timestamp_base_two(self : PcapngInterface) -> Bool {
  self.timestamp_base_two
}

///|
pub struct PcapngPacket {
  priv ordinal : Int
  priv interface_id : Int
  priv timestamp : PcapngU64
  priv direction : PcapngDirection
  priv captured_length : Int
  priv original_length : Int
  priv frame : Bytes
  priv digest : @isocontent.ContentDigest[PcapngPacketDomain]
}

///|
fn PcapngPacket::new(
  ordinal~ : Int,
  interface_id~ : Int,
  timestamp~ : PcapngU64,
  direction~ : PcapngDirection,
  captured_length~ : Int,
  original_length~ : Int,
  frame~ : Bytes,
) -> PcapngPacket {
  let copied = copy_capture_bytes(frame)
  let canonical = try! @isocontent.CanonicalBytes::new(
    PcapngPacketContent,
    schema_version=1,
    copied,
  )
  {
    ordinal,
    interface_id,
    timestamp,
    direction,
    captured_length,
    original_length,
    frame: copied,
    digest: canonical.digest(),
  }
}

///|
pub fn PcapngPacket::ordinal(self : PcapngPacket) -> Int {
  self.ordinal
}

///|
pub fn PcapngPacket::interface_id(self : PcapngPacket) -> Int {
  self.interface_id
}

///|
pub fn PcapngPacket::timestamp(self : PcapngPacket) -> PcapngU64 {
  self.timestamp
}

///|
pub fn PcapngPacket::direction(self : PcapngPacket) -> PcapngDirection {
  self.direction
}

///|
pub fn PcapngPacket::captured_length(self : PcapngPacket) -> Int {
  self.captured_length
}

///|
pub fn PcapngPacket::original_length(self : PcapngPacket) -> Int {
  self.original_length
}

///|
pub fn PcapngPacket::frame(self : PcapngPacket) -> Bytes {
  copy_capture_bytes(self.frame)
}

///|
pub fn PcapngPacket::digest_hex(self : PcapngPacket) -> String {
  self.digest.to_hex()
}

///|
pub struct PcapngCaptureArtifact {
  priv byte_order : PcapngByteOrder
  priv interface : PcapngInterface
  priv packets : Array[PcapngPacket]
  priv raw_bytes : Bytes
  priv digest : @isocontent.ContentDigest[PcapngCaptureDomain]
  priv interface_drop_count : PcapngU64
  priv os_drop_count : PcapngU64?
  priv all_bytes_consumed : Bool
}

///|
fn PcapngCaptureArtifact::new(
  byte_order~ : PcapngByteOrder,
  interface~ : PcapngInterface,
  packets~ : Array[PcapngPacket],
  raw_bytes~ : Bytes,
  interface_drop_count~ : PcapngU64,
  os_drop_count~ : PcapngU64?,
) -> PcapngCaptureArtifact {
  let copied = copy_capture_bytes(raw_bytes)
  let canonical = try! @isocontent.CanonicalBytes::new(
    PcapngCaptureContent,
    schema_version=1,
    copied,
  )
  {
    byte_order,
    interface,
    packets: packets.copy(),
    raw_bytes: copied,
    digest: canonical.digest(),
    interface_drop_count,
    os_drop_count,
    all_bytes_consumed: true,
  }
}

///|
pub fn PcapngCaptureArtifact::byte_order(
  self : PcapngCaptureArtifact,
) -> PcapngByteOrder {
  self.byte_order
}

///|
pub fn PcapngCaptureArtifact::interface(
  self : PcapngCaptureArtifact,
) -> PcapngInterface {
  self.interface
}

///|
pub fn PcapngCaptureArtifact::packet_count(self : PcapngCaptureArtifact) -> Int {
  self.packets.length()
}

///|
pub fn PcapngCaptureArtifact::packet_at(
  self : PcapngCaptureArtifact,
  index : Int,
) -> PcapngPacket? {
  self.packets.get(index)
}

///|
pub fn PcapngCaptureArtifact::packets(
  self : PcapngCaptureArtifact,
) -> Array[PcapngPacket] {
  self.packets.copy()
}

///|
pub fn PcapngCaptureArtifact::raw_bytes(self : PcapngCaptureArtifact) -> Bytes {
  copy_capture_bytes(self.raw_bytes)
}

///|
pub fn PcapngCaptureArtifact::digest_hex(
  self : PcapngCaptureArtifact,
) -> String {
  self.digest.to_hex()
}

///|
pub fn PcapngCaptureArtifact::interface_drop_count(
  self : PcapngCaptureArtifact,
) -> PcapngU64 {
  self.interface_drop_count
}

///|
pub fn PcapngCaptureArtifact::os_drop_count(
  self : PcapngCaptureArtifact,
) -> PcapngU64? {
  self.os_drop_count
}

///|
pub fn PcapngCaptureArtifact::all_bytes_consumed(
  self : PcapngCaptureArtifact,
) -> Bool {
  self.all_bytes_consumed
}

///|
fn copy_capture_bytes(value : Bytes) -> Bytes {
  Bytes::from_array(value.to_array())
}

///|
fn contains_nul(value : String) -> Bool {
  for char in value {
    if char == '\u0000' {
      return true
    }
  }
  false
}
