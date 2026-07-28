///|
/// Session-scoped typed envelope codecs for recording, replay, and faults.

///|
pub struct EnvelopeCodec[E] {
  priv family : @session.LinkFamily
  priv encode_fn : (E) -> Bytes raise @session.SessionError
  priv decode_fn : (Bytes) -> E raise @session.SessionError
}

///|
pub fn[E] EnvelopeCodec::new(
  family~ : @session.LinkFamily,
  encode_fn~ : (E) -> Bytes raise @session.SessionError,
  decode_fn~ : (Bytes) -> E raise @session.SessionError,
) -> EnvelopeCodec[E] {
  { family, encode_fn, decode_fn }
}

///|
pub fn[E] EnvelopeCodec::family(self : EnvelopeCodec[E]) -> @session.LinkFamily {
  self.family
}

///|
pub fn[E] EnvelopeCodec::encode(
  self : EnvelopeCodec[E],
  envelope : E,
) -> Bytes raise @session.SessionError {
  copy_adapter_bytes((self.encode_fn)(envelope))
}

///|
pub fn[E] EnvelopeCodec::decode(
  self : EnvelopeCodec[E],
  bytes : Bytes,
) -> E raise @session.SessionError {
  (self.decode_fn)(copy_adapter_bytes(bytes))
}

///|
pub fn ethernet_envelope_codec() -> EnvelopeCodec[@session.EthernetEnvelope] {
  EnvelopeCodec::new(
    family=@session.Ethernet,
    encode_fn=encode_ethernet_envelope,
    decode_fn=decode_ethernet_envelope,
  )
}

///|
pub fn can_envelope_codec() -> EnvelopeCodec[@session.CanEnvelope] {
  EnvelopeCodec::new(
    family=@session.Can,
    encode_fn=encode_can_envelope,
    decode_fn=decode_can_envelope,
  )
}

///|
pub fn[D] serial_chunk_codec() -> EnvelopeCodec[@session.SerialChunk[D]] {
  EnvelopeCodec::new(
    family=@session.Serial,
    encode_fn=encode_serial_chunk,
    decode_fn=decode_serial_chunk,
  )
}

///|
fn encode_ethernet_envelope(
  envelope : @session.EthernetEnvelope,
) -> Bytes raise @session.SessionError {
  if envelope.source_mac().length() != 6 ||
    envelope.destination_mac().length() != 6 {
    raise @session.SessionError::InvalidEnvelope(
      "Ethernet codec received an invalid MAC length",
    )
  }
  let out : Array[Byte] = []
  adapter_append_bytes(out, envelope.destination_mac())
  adapter_append_bytes(out, envelope.source_mac())
  match envelope.vlan_tci() {
    Some(tci) => {
      adapter_append_u16_be(out, 0x8100)
      adapter_append_u16_be(out, tci)
    }
    None => ()
  }
  adapter_append_u16_be(out, envelope.ether_type())
  adapter_append_bytes(out, envelope.payload())
  Bytes::from_array(out)
}

///|
fn decode_ethernet_envelope(
  bytes : Bytes,
) -> @session.EthernetEnvelope raise @session.SessionError {
  if bytes.length() < 14 {
    raise @session.SessionError::InvalidEnvelope(
      "encoded Ethernet frame is shorter than 14 octets",
    )
  }
  let destination = adapter_slice(bytes, 0, 6)
  let source = adapter_slice(bytes, 6, 6)
  let type_or_vlan = adapter_read_u16_be(bytes, 12)
  if type_or_vlan == 0x8100 {
    if bytes.length() < 18 {
      raise @session.SessionError::InvalidEnvelope(
        "encoded VLAN Ethernet frame is truncated",
      )
    }
    @session.EthernetEnvelope::new(
      source_mac=source,
      destination_mac=destination,
      ether_type=adapter_read_u16_be(bytes, 16),
      vlan_tci=adapter_read_u16_be(bytes, 14),
      payload=adapter_slice(bytes, 18, bytes.length() - 18),
    )
  } else {
    @session.EthernetEnvelope::new(
      source_mac=source,
      destination_mac=destination,
      ether_type=type_or_vlan,
      payload=adapter_slice(bytes, 14, bytes.length() - 14),
    )
  }
}

///|
fn encode_can_envelope(
  envelope : @session.CanEnvelope,
) -> Bytes raise @session.SessionError {
  if envelope.dlc() < 0 || envelope.dlc() > 15 {
    raise @session.SessionError::InvalidEnvelope(
      "CAN codec received an invalid DLC",
    )
  }
  let frame_octets = if envelope.is_fd() { 72 } else { 16 }
  let out : Array[Byte] = []
  let mut identifier = envelope.arbitration_id()
  if envelope.is_extended() {
    identifier = identifier | 0x80000000
  }
  if envelope.is_remote() {
    identifier = identifier | 0x40000000
  }
  adapter_append_u32_le(out, identifier)
  out.push(
    if envelope.is_fd() {
      envelope.payload().length().to_byte()
    } else {
      envelope.dlc().to_byte()
    },
  )
  out.push(b'\x00')
  out.push(b'\x00')
  out.push(b'\x00')
  adapter_append_bytes(out, envelope.payload())
  while out.length() < frame_octets {
    out.push(b'\x00')
  }
  Bytes::from_array(out)
}

///|
fn decode_can_envelope(
  bytes : Bytes,
) -> @session.CanEnvelope raise @session.SessionError {
  if bytes.length() != 16 && bytes.length() != 72 {
    raise @session.SessionError::InvalidEnvelope(
      "SocketCAN frame must be exactly 16 or 72 octets",
    )
  }
  let encoded_id = adapter_read_u32_le(bytes, 0)
  if (encoded_id & 0x20000000) != 0 {
    raise @session.SessionError::InvalidEnvelope(
      "SocketCAN error frame is not a CanEnvelope",
    )
  }
  let extended = (encoded_id & 0x80000000) != 0
  let remote = (encoded_id & 0x40000000) != 0
  let fd = bytes.length() == 72
  let identifier = encoded_id & 0x1fffffff
  let length_or_dlc = bytes[4].to_int()
  if bytes[5] != b'\x00' || bytes[6] != b'\x00' || bytes[7] != b'\x00' {
    raise @session.SessionError::InvalidEnvelope(
      "unsupported SocketCAN flags or reserved fields",
    )
  }
  let dlc = if fd {
    can_fd_length_to_dlc(length_or_dlc)
  } else {
    if length_or_dlc < 0 || length_or_dlc > 8 {
      raise @session.SessionError::InvalidEnvelope(
        "classic SocketCAN DLC exceeds 8",
      )
    }
    length_or_dlc
  }
  let payload_length = if remote { 0 } else { length_or_dlc }
  let payload_capacity = if fd { 64 } else { 8 }
  if payload_length > payload_capacity {
    raise @session.SessionError::InvalidEnvelope(
      "SocketCAN payload length exceeds frame capacity",
    )
  }
  @session.CanEnvelope::new(
    arbitration_id=identifier,
    extended~,
    remote~,
    fd~,
    dlc~,
    payload=adapter_slice(bytes, 8, payload_length),
  )
}

///|
fn can_fd_length_to_dlc(length : Int) -> Int raise @session.SessionError {
  match length {
    0..=8 => length
    12 => 9
    16 => 10
    20 => 11
    24 => 12
    32 => 13
    48 => 14
    64 => 15
    _ =>
      raise @session.SessionError::InvalidEnvelope(
        "SocketCAN FD length is not a canonical DLC size",
      )
  }
}

///|
fn[D] encode_serial_chunk(
  chunk : @session.SerialChunk[D],
) -> Bytes raise @session.SessionError {
  let domain = @utf8.encode(chunk.start().domain().name())
  if domain.length() > 65535 {
    raise @session.SessionError::InvalidEnvelope(
      "serial clock domain name is too long",
    )
  }
  let out : Array[Byte] = []
  out.push(
    match chunk.direction() {
      @session.Ingress => b'\x01'
      @session.Egress => b'\x02'
    },
  )
  adapter_append_u16_le(out, domain.length())
  adapter_append_i64_le(out, chunk.start().ns())
  adapter_append_i64_le(out, chunk.end().ns())
  adapter_append_bytes(out, domain)
  adapter_append_bytes(out, chunk.payload())
  Bytes::from_array(out)
}

///|
fn[D] decode_serial_chunk(
  bytes : Bytes,
) -> @session.SerialChunk[D] raise @session.SessionError {
  if bytes.length() < 19 {
    raise @session.SessionError::InvalidEnvelope(
      "encoded serial chunk is truncated",
    )
  }
  let direction = match bytes[0] {
    b'\x01' => @session.Ingress
    b'\x02' => @session.Egress
    _ =>
      raise @session.SessionError::InvalidEnvelope(
        "unknown serial chunk direction",
      )
  }
  let domain_len = adapter_read_u16_le(bytes, 1)
  if 19 + domain_len > bytes.length() {
    raise @session.SessionError::InvalidEnvelope(
      "encoded serial domain is truncated",
    )
  }
  let domain_name = @utf8.decode(adapter_slice(bytes, 19, domain_len)) catch {
    _ =>
      raise @session.SessionError::InvalidEnvelope(
        "encoded serial domain is not UTF-8",
      )
  }
  let domain = @clock.DomainId::new(name=domain_name)
  @session.SerialChunk::new(
    direction~,
    start=@clock.Instant::new(domain~, ns=adapter_read_i64_le(bytes, 3)),
    end=@clock.Instant::new(domain~, ns=adapter_read_i64_le(bytes, 11)),
    payload=adapter_slice(
      bytes,
      19 + domain_len,
      bytes.length() - 19 - domain_len,
    ),
  )
}

///|
fn adapter_append_bytes(out : Array[Byte], bytes : Bytes) -> Unit {
  for index in 0..<bytes.length() {
    out.push(bytes[index])
  }
}

///|
fn adapter_slice(bytes : Bytes, offset : Int, length : Int) -> Bytes {
  let out : Array[Byte] = []
  for index in 0..<length {
    out.push(bytes[offset + index])
  }
  Bytes::from_array(out)
}

///|
fn adapter_append_u16_be(out : Array[Byte], value : Int) -> Unit {
  out.push(((value >> 8) & 0xff).to_byte())
  out.push((value & 0xff).to_byte())
}

///|
fn adapter_read_u16_be(bytes : Bytes, offset : Int) -> Int {
  (bytes[offset].to_int() << 8) | bytes[offset + 1].to_int()
}

///|
fn adapter_append_u16_le(out : Array[Byte], value : Int) -> Unit {
  out.push((value & 0xff).to_byte())
  out.push(((value >> 8) & 0xff).to_byte())
}

///|
fn adapter_read_u16_le(bytes : Bytes, offset : Int) -> Int {
  bytes[offset].to_int() | (bytes[offset + 1].to_int() << 8)
}

///|
fn adapter_append_u32_le(out : Array[Byte], value : Int) -> Unit {
  out.push((value & 0xff).to_byte())
  out.push(((value >> 8) & 0xff).to_byte())
  out.push(((value >> 16) & 0xff).to_byte())
  out.push(((value >> 24) & 0xff).to_byte())
}

///|
fn adapter_read_u32_le(bytes : Bytes, offset : Int) -> Int {
  bytes[offset].to_int() |
  (bytes[offset + 1].to_int() << 8) |
  (bytes[offset + 2].to_int() << 16) |
  (bytes[offset + 3].to_int() << 24)
}

///|
fn adapter_append_i64_le(out : Array[Byte], value : Int64) -> Unit {
  let mut remaining = value
  for _ in 0..<8 {
    out.push((remaining & 0xffL).to_int().to_byte())
    remaining = remaining >> 8
  }
}

///|
fn adapter_read_i64_le(bytes : Bytes, offset : Int) -> Int64 {
  let mut value = 0L
  for index in 0..<8 {
    value = value |
      (Int64::from_int(bytes[offset + index].to_int()) << (index * 8))
  }
  value
}

///|
fn copy_adapter_bytes(bytes : Bytes) -> Bytes {
  adapter_slice(bytes, 0, bytes.length())
}
