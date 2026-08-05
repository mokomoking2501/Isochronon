///|
/// Incremental bounded parser used by the capture application to wait for a
/// complete SHB and exact target IDB before it starts a backend/provider.
pub struct PcapngStreamParser {
  priv policy : PcapngCapturePolicy
  priv buffer : Array[Byte]
  priv mut ready : Bool
  priv mut finished : Bool
}

///|
pub fn PcapngStreamParser::new(
  policy : PcapngCapturePolicy,
) -> PcapngStreamParser {
  { policy, buffer: [], ready: false, finished: false }
}

///|
pub fn PcapngStreamParser::push(
  self : PcapngStreamParser,
  chunk : Bytes,
) -> Unit raise PcapngError {
  if self.finished {
    raise InvalidCapture("pcapng parser is already finished")
  }
  if chunk.length() > self.policy.max_capture_bytes() - self.buffer.length() {
    raise CaptureLimitExceeded("pcapng stdout exceeds 16 MiB")
  }
  for byte in chunk {
    self.buffer.push(byte)
  }
  self.ready = scan_pcapng_prefix(Bytes::from_array(self.buffer), self.policy)
}

///|
pub fn PcapngStreamParser::is_ready(self : PcapngStreamParser) -> Bool {
  self.ready
}

///|
pub fn PcapngStreamParser::buffered_bytes(self : PcapngStreamParser) -> Int {
  self.buffer.length()
}

///|
pub fn PcapngStreamParser::finish(
  self : PcapngStreamParser,
) -> PcapngCaptureArtifact raise PcapngError {
  if self.finished {
    raise InvalidCapture("pcapng parser is already finished")
  }
  self.finished = true
  parse_pcapng_capture(Bytes::from_array(self.buffer), self.policy)
}

///|
pub fn parse_pcapng_capture(
  bytes : Bytes,
  policy : PcapngCapturePolicy,
) -> PcapngCaptureArtifact raise PcapngError {
  if bytes.length() > policy.max_capture_bytes() {
    raise CaptureLimitExceeded("pcapng blob exceeds 16 MiB")
  }
  let order = parse_section_header(bytes, 0, allow_partial=false)
  let mut offset = section_header_length(bytes, order)
  let mut block_count = 1
  let mut parsed_interface : ParsedInterface? = None
  let packets : Array[PcapngPacket] = []
  let mut statistics : ParsedStatistics? = None
  let mut previous_timestamp : PcapngU64? = None
  let mut first_timestamp : PcapngU64? = None
  let mut last_timestamp : PcapngU64? = None
  let mut packet_octets = 0
  while offset < bytes.length() {
    block_count += 1
    if block_count > policy.max_blocks() {
      raise CaptureLimitExceeded("pcapng block count exceeds policy")
    }
    let block = complete_block(bytes, offset, order, allow_partial=false)
    match block.block_type {
      0x0a0d0d0aL =>
        raise InvalidCapture("multiple pcapng sections are not accepted")
      1L => {
        if parsed_interface is Some(_) {
          raise InvalidCapture("multiple pcapng interfaces are not accepted")
        }
        parsed_interface = Some(
          parse_interface_block(bytes, block, order, policy),
        )
      }
      6L => {
        guard parsed_interface is Some(idb) else {
          raise InvalidCapture("EPB appears before the target IDB")
        }
        let packet = parse_packet_block(
          bytes,
          block,
          order,
          idb,
          packets.length(),
        )
        if packets.length() >= policy.max_packets() {
          raise CaptureLimitExceeded(
            "pcapng packet count exceeds \{policy.max_packets()}",
          )
        }
        if packet_octets > policy.max_capture_bytes() - packet.captured_length() {
          raise CaptureLimitExceeded("pcapng packet bytes overflow policy")
        }
        packet_octets += packet.captured_length()
        match previous_timestamp {
          Some(previous) if compare_u64(packet.timestamp(), previous) < 0 =>
            raise InvalidCapture("pcapng packet timestamps are not monotonic")
          _ => ()
        }
        if first_timestamp is None {
          first_timestamp = Some(packet.timestamp())
        }
        previous_timestamp = Some(packet.timestamp())
        last_timestamp = Some(packet.timestamp())
        packets.push(packet)
      }
      5L => {
        guard parsed_interface is Some(_idb) else {
          raise InvalidCapture("ISB appears before the target IDB")
        }
        if statistics is Some(_) {
          raise InvalidCapture("multiple ISB records are not accepted")
        }
        statistics = Some(parse_statistics_block(bytes, block, order))
      }
      3L => raise InvalidCapture("Simple Packet Block is not accepted")
      _ => raise InvalidCapture("unsupported pcapng block type")
    }
    offset = block.end
  }
  guard parsed_interface is Some(idb) else {
    raise IncompleteCapture("target IDB is missing")
  }
  guard statistics is Some(stats) else {
    raise IncompleteCapture("zero-drop ISB facts are missing")
  }
  let os_drop_nonzero = match stats.os_drop_count {
    Some(value) => !value.is_zero()
    None => false
  }
  if stats.interface_id != idb.interface.id() ||
    !stats.interface_drop_count.is_zero() ||
    os_drop_nonzero {
    raise IncompleteCapture("capture drop statistics are nonzero or mismatched")
  }
  match (first_timestamp, last_timestamp) {
    (Some(first), Some(last)) =>
      if !timestamp_span_within(
          first,
          last,
          idb.ticks_per_second,
          policy.max_duration_seconds(),
        ) {
        raise CaptureLimitExceeded(
          "pcapng timestamp span exceeds " +
          policy.max_duration_seconds().to_string() +
          " seconds",
        )
      }
    _ => ()
  }
  PcapngCaptureArtifact::new(
    byte_order=order,
    interface=idb.interface,
    packets~,
    raw_bytes=bytes,
    interface_drop_count=stats.interface_drop_count,
    os_drop_count=stats.os_drop_count,
  )
}

///|
priv struct BlockView {
  block_type : Int64
  start : Int
  end : Int
  body_end : Int
}

///|
priv struct ParsedInterface {
  interface : PcapngInterface
  ticks_per_second : Int64
}

///|
priv struct ParsedStatistics {
  interface_id : Int
  interface_drop_count : PcapngU64
  os_drop_count : PcapngU64?
}

///|
priv struct ParsedIdbOptions {
  name : String?
  timestamp_resolution : Int
  timestamp_base_two : Bool
  timestamp_offset : PcapngU64
}

///|
priv struct ParsedEpbOptions {
  direction : PcapngDirection
  drop_count : PcapngU64?
}

///|
priv struct ParsedIsbOptions {
  interface_drop_count : PcapngU64?
  os_drop_count : PcapngU64?
}

///|
fn scan_pcapng_prefix(
  bytes : Bytes,
  policy : PcapngCapturePolicy,
) -> Bool raise PcapngError {
  if bytes.length() < 4 {
    return false
  }
  if !raw_section_type(bytes, 0) {
    raise InvalidCapture("pcapng stream does not begin with SHB")
  }
  if bytes.length() < 12 {
    return false
  }
  let order = section_byte_order(bytes, 0)
  let first = complete_block(bytes, 0, order, allow_partial=true) catch {
    IncompleteCapture(_) => return false
    error => raise error
  }
  validate_section_header(bytes, first, order)
  let mut offset = first.end
  let mut interface_seen = false
  let mut block_count = 1
  while offset < bytes.length() {
    if bytes.length() - offset < 8 {
      return interface_seen
    }
    let block = complete_block(bytes, offset, order, allow_partial=true) catch {
      IncompleteCapture(_) => return interface_seen
      error => raise error
    }
    block_count += 1
    if block_count > policy.max_blocks() {
      raise CaptureLimitExceeded("pcapng block count exceeds policy")
    }
    match block.block_type {
      1L => {
        if interface_seen {
          raise InvalidCapture("multiple pcapng interfaces are not accepted")
        }
        ignore(parse_interface_block(bytes, block, order, policy))
        interface_seen = true
      }
      0x0a0d0d0aL =>
        raise InvalidCapture("multiple pcapng sections are not accepted")
      6L | 5L if !interface_seen =>
        raise InvalidCapture(
          "packet/statistics block appears before target IDB",
        )
      3L => raise InvalidCapture("Simple Packet Block is not accepted")
      6L | 5L => ()
      _ => raise InvalidCapture("unsupported pcapng block type")
    }
    offset = block.end
  }
  interface_seen
}

///|
fn parse_section_header(
  bytes : Bytes,
  offset : Int,
  allow_partial~ : Bool,
) -> PcapngByteOrder raise PcapngError {
  if bytes.length() - offset < 12 {
    if allow_partial {
      raise IncompleteCapture("partial SHB")
    }
    raise InvalidCapture("pcapng SHB is truncated")
  }
  if !raw_section_type(bytes, offset) {
    raise InvalidCapture("pcapng stream does not begin with SHB")
  }
  let order = section_byte_order(bytes, offset)
  let block = complete_block(bytes, offset, order, allow_partial~)
  validate_section_header(bytes, block, order)
  order
}

///|
fn section_header_length(bytes : Bytes, order : PcapngByteOrder) -> Int {
  read_u32(bytes, 4, order).to_int()
}

///|
fn raw_section_type(bytes : Bytes, offset : Int) -> Bool {
  bytes.length() - offset >= 4 &&
  byte_at(bytes, offset) == 0x0a &&
  byte_at(bytes, offset + 1) == 0x0d &&
  byte_at(bytes, offset + 2) == 0x0d &&
  byte_at(bytes, offset + 3) == 0x0a
}

///|
fn section_byte_order(
  bytes : Bytes,
  offset : Int,
) -> PcapngByteOrder raise PcapngError {
  if bytes.length() - offset < 12 {
    raise IncompleteCapture("partial SHB byte-order magic")
  }
  if byte_at(bytes, offset + 8) == 0x4d &&
    byte_at(bytes, offset + 9) == 0x3c &&
    byte_at(bytes, offset + 10) == 0x2b &&
    byte_at(bytes, offset + 11) == 0x1a {
    LittleEndian
  } else if byte_at(bytes, offset + 8) == 0x1a &&
    byte_at(bytes, offset + 9) == 0x2b &&
    byte_at(bytes, offset + 10) == 0x3c &&
    byte_at(bytes, offset + 11) == 0x4d {
    BigEndian
  } else {
    raise InvalidCapture("pcapng byte-order magic is invalid")
  }
}

///|
fn complete_block(
  bytes : Bytes,
  offset : Int,
  order : PcapngByteOrder,
  allow_partial~ : Bool,
) -> BlockView raise PcapngError {
  if offset < 0 || offset > bytes.length() || bytes.length() - offset < 8 {
    if allow_partial {
      raise IncompleteCapture("partial pcapng block header")
    }
    raise InvalidCapture("pcapng block header is truncated")
  }
  let length64 = read_u32(bytes, offset + 4, order)
  if length64 < 12L || length64 % 4L != 0L || length64 > 16777216L {
    raise InvalidCapture("pcapng block length is invalid")
  }
  let length = length64.to_int()
  if length > bytes.length() - offset {
    if allow_partial {
      raise IncompleteCapture("partial pcapng block")
    }
    raise InvalidCapture("pcapng block is truncated")
  }
  let end = offset + length
  if read_u32(bytes, end - 4, order) != length64 {
    raise InvalidCapture("pcapng block trailer length mismatch")
  }
  {
    block_type: read_u32(bytes, offset, order),
    start: offset,
    end,
    body_end: end - 4,
  }
}

///|
fn validate_section_header(
  bytes : Bytes,
  block : BlockView,
  order : PcapngByteOrder,
) -> Unit raise PcapngError {
  if block.block_type != 0x0a0d0d0aL || block.end - block.start < 28 {
    raise InvalidCapture("pcapng SHB is invalid")
  }
  if read_u16(bytes, block.start + 12, order) != 1 ||
    read_u16(bytes, block.start + 14, order) != 0 {
    raise InvalidCapture("pcapng section version is not 1.0")
  }
  let section_length = read_u64(bytes, block.start + 16, order)
  if section_length.high_word() != 4294967295L ||
    section_length.low_word() != 4294967295L {
    raise InvalidCapture("pcapng bounded section length must be unknown")
  }
  validate_option_layout(bytes, block.start + 24, block.body_end, order)
}

///|
fn parse_interface_block(
  bytes : Bytes,
  block : BlockView,
  order : PcapngByteOrder,
  policy : PcapngCapturePolicy,
) -> ParsedInterface raise PcapngError {
  if block.end - block.start < 20 {
    raise InvalidCapture("pcapng IDB is too short")
  }
  let link_type = read_u16(bytes, block.start + 8, order)
  let reserved = read_u16(bytes, block.start + 10, order)
  let snaplen64 = read_u32(bytes, block.start + 12, order)
  if reserved != 0 ||
    link_type != policy.expected_link_type() ||
    snaplen64 != policy.full_snaplen().to_int64() {
    raise InvalidCapture("pcapng target IDB linktype/snaplen is invalid")
  }
  let options = parse_idb_options(
    bytes,
    block.start + 16,
    block.body_end,
    order,
  )
  guard options.name is Some(name) else {
    raise IncompleteCapture("pcapng target IDB if_name is missing")
  }
  if name != policy.target_interface_name() ||
    !options.timestamp_offset.is_zero() {
    raise InvalidCapture("pcapng target IDB identity/timestamp offset mismatch")
  }
  let ticks_per_second = timestamp_ticks_per_second(
    options.timestamp_resolution,
    options.timestamp_base_two,
  )
  {
    interface: {
      id: 0,
      name,
      link_type,
      snaplen: snaplen64.to_int(),
      timestamp_resolution: options.timestamp_resolution,
      timestamp_base_two: options.timestamp_base_two,
    },
    ticks_per_second,
  }
}

///|
fn parse_packet_block(
  bytes : Bytes,
  block : BlockView,
  order : PcapngByteOrder,
  idb : ParsedInterface,
  ordinal : Int,
) -> PcapngPacket raise PcapngError {
  if block.end - block.start < 32 {
    raise InvalidCapture("pcapng EPB is too short")
  }
  let interface_id64 = read_u32(bytes, block.start + 8, order)
  let captured64 = read_u32(bytes, block.start + 20, order)
  let original64 = read_u32(bytes, block.start + 24, order)
  if interface_id64 != idb.interface.id().to_int64() ||
    captured64 <= 0L ||
    captured64 != original64 ||
    captured64 > idb.interface.snaplen().to_int64() {
    raise InvalidCapture("pcapng EPB interface or packet lengths are invalid")
  }
  let captured = captured64.to_int()
  let data_start = block.start + 28
  let options_start = aligned4(data_start + captured)
  if options_start > block.body_end {
    raise InvalidCapture("pcapng EPB packet data is truncated")
  }
  validate_zero_padding(bytes, data_start + captured, options_start)
  let options = parse_epb_options(bytes, options_start, block.body_end, order)
  match options.drop_count {
    Some(drop) if !drop.is_zero() =>
      raise IncompleteCapture("pcapng EPB reports packet loss")
    _ => ()
  }
  PcapngPacket::new(
    ordinal~,
    interface_id=interface_id64.to_int(),
    timestamp=read_u64_high_low_words(bytes, block.start + 12, order),
    direction=options.direction,
    captured_length=captured,
    original_length=original64.to_int(),
    frame=bytes.view(start=data_start, end=data_start + captured).to_owned(),
  )
}

///|
fn parse_statistics_block(
  bytes : Bytes,
  block : BlockView,
  order : PcapngByteOrder,
) -> ParsedStatistics raise PcapngError {
  if block.end - block.start < 24 {
    raise InvalidCapture("pcapng ISB is too short")
  }
  let interface_id64 = read_u32(bytes, block.start + 8, order)
  if interface_id64 > 2147483647L {
    raise InvalidCapture("pcapng ISB interface id is out of range")
  }
  let options = parse_isb_options(
    bytes,
    block.start + 20,
    block.body_end,
    order,
  )
  guard options.interface_drop_count is Some(interface_drop_count) else {
    raise IncompleteCapture("pcapng ISB ifdrop fact is missing")
  }
  {
    interface_id: interface_id64.to_int(),
    interface_drop_count,
    os_drop_count: options.os_drop_count,
  }
}

///|
fn parse_idb_options(
  bytes : Bytes,
  start : Int,
  end : Int,
  order : PcapngByteOrder,
) -> ParsedIdbOptions raise PcapngError {
  let mut cursor = start
  let mut name : String? = None
  let mut timestamp_resolution = 6
  let mut timestamp_base_two = false
  let mut resolution_seen = false
  let mut offset_seen = false
  let mut timestamp_offset = PcapngU64::from_words(0L, 0L)
  let mut ended = start == end
  while cursor < end {
    let option = next_option(bytes, cursor, end, order)
    cursor = option.next
    if option.code == 0 {
      if option.length != 0 || cursor != end {
        raise InvalidCapture("pcapng IDB end option is malformed")
      }
      ended = true
      break
    }
    match option.code {
      2 => {
        if name is Some(_) || option.length == 0 || option.length > 1024 {
          raise InvalidCapture("pcapng IDB if_name is duplicate or invalid")
        }
        let text = @utf8.decode(
          bytes
          .view(start=option.data_start, end=option.data_start + option.length)
          .to_owned(),
        ) catch {
          _ => raise InvalidCapture("pcapng IDB if_name is not UTF-8")
        }
        if contains_nul(text) {
          raise InvalidCapture("pcapng IDB if_name contains NUL")
        }
        name = Some(text)
      }
      9 => {
        if resolution_seen || option.length != 1 {
          raise InvalidCapture("pcapng IDB if_tsresol is duplicate or invalid")
        }
        let raw = byte_at(bytes, option.data_start)
        timestamp_base_two = (raw & 0x80) != 0
        timestamp_resolution = raw & 0x7f
        resolution_seen = true
      }
      14 => {
        if offset_seen || option.length != 8 {
          raise InvalidCapture("pcapng IDB if_tsoffset is duplicate or invalid")
        }
        timestamp_offset = read_u64(bytes, option.data_start, order)
        offset_seen = true
      }
      _ => ()
    }
  }
  if !ended {
    raise InvalidCapture("pcapng IDB options lack end marker")
  }
  { name, timestamp_resolution, timestamp_base_two, timestamp_offset }
}

///|
fn parse_epb_options(
  bytes : Bytes,
  start : Int,
  end : Int,
  order : PcapngByteOrder,
) -> ParsedEpbOptions raise PcapngError {
  let mut cursor = start
  let mut direction = DirectionUnknown
  let mut flags_seen = false
  let mut drop_count : PcapngU64? = None
  let mut ended = start == end
  while cursor < end {
    let option = next_option(bytes, cursor, end, order)
    cursor = option.next
    if option.code == 0 {
      if option.length != 0 || cursor != end {
        raise InvalidCapture("pcapng EPB end option is malformed")
      }
      ended = true
      break
    }
    match option.code {
      2 => {
        if flags_seen || option.length != 4 {
          raise InvalidCapture("pcapng EPB flags are duplicate or invalid")
        }
        let flags = read_u32(bytes, option.data_start, order)
        if (flags & 0xfffffe00L) != 0L || (flags & 3L) == 3L {
          raise InvalidCapture("pcapng EPB flags report reserved/error bits")
        }
        direction = match (flags & 3L).to_int() {
          1 => DirectionInbound
          2 => DirectionOutbound
          _ => DirectionUnknown
        }
        flags_seen = true
      }
      4 => {
        if drop_count is Some(_) || option.length != 8 {
          raise InvalidCapture("pcapng EPB drop count is duplicate or invalid")
        }
        drop_count = Some(read_u64(bytes, option.data_start, order))
      }
      _ => ()
    }
  }
  if !ended {
    raise InvalidCapture("pcapng EPB options lack end marker")
  }
  { direction, drop_count }
}

///|
fn parse_isb_options(
  bytes : Bytes,
  start : Int,
  end : Int,
  order : PcapngByteOrder,
) -> ParsedIsbOptions raise PcapngError {
  let mut cursor = start
  let mut interface_drop_count : PcapngU64? = None
  let mut os_drop_count : PcapngU64? = None
  let mut ended = start == end
  while cursor < end {
    let option = next_option(bytes, cursor, end, order)
    cursor = option.next
    if option.code == 0 {
      if option.length != 0 || cursor != end {
        raise InvalidCapture("pcapng ISB end option is malformed")
      }
      ended = true
      break
    }
    match option.code {
      5 => {
        if interface_drop_count is Some(_) || option.length != 8 {
          raise InvalidCapture("pcapng ISB ifdrop is duplicate or invalid")
        }
        interface_drop_count = Some(read_u64(bytes, option.data_start, order))
      }
      7 => {
        if os_drop_count is Some(_) || option.length != 8 {
          raise InvalidCapture("pcapng ISB osdrop is duplicate or invalid")
        }
        os_drop_count = Some(read_u64(bytes, option.data_start, order))
      }
      _ => ()
    }
  }
  if !ended {
    raise InvalidCapture("pcapng ISB options lack end marker")
  }
  { interface_drop_count, os_drop_count }
}

///|
priv struct OptionView {
  code : Int
  length : Int
  data_start : Int
  next : Int
}

///|
fn next_option(
  bytes : Bytes,
  cursor : Int,
  end : Int,
  order : PcapngByteOrder,
) -> OptionView raise PcapngError {
  if cursor < 0 || end < cursor || end - cursor < 4 {
    raise InvalidCapture("pcapng option header is truncated")
  }
  let code = read_u16(bytes, cursor, order)
  let length = read_u16(bytes, cursor + 2, order)
  let data_start = cursor + 4
  let unpadded_end = data_start + length
  let next = aligned4(unpadded_end)
  if unpadded_end < data_start || next < unpadded_end || next > end {
    raise InvalidCapture("pcapng option data is truncated")
  }
  validate_zero_padding(bytes, unpadded_end, next)
  { code, length, data_start, next }
}

///|
fn validate_zero_padding(
  bytes : Bytes,
  start : Int,
  end : Int,
) -> Unit raise PcapngError {
  for index in start..<end {
    if byte_at(bytes, index) != 0 {
      raise InvalidCapture("pcapng padding is not zero")
    }
  }
}

///|
fn validate_option_layout(
  bytes : Bytes,
  start : Int,
  end : Int,
  order : PcapngByteOrder,
) -> Unit raise PcapngError {
  if start == end {
    return
  }
  let mut cursor = start
  while cursor < end {
    let option = next_option(bytes, cursor, end, order)
    cursor = option.next
    if option.code == 0 {
      if option.length != 0 || cursor != end {
        raise InvalidCapture("pcapng option end marker is malformed")
      }
      return
    }
  }
  raise InvalidCapture("pcapng options lack end marker")
}

///|
fn timestamp_ticks_per_second(
  resolution : Int,
  base_two : Bool,
) -> Int64 raise PcapngError {
  if resolution < 0 ||
    (!base_two && resolution > 9) ||
    (base_two && resolution > 30) {
    raise InvalidCapture("pcapng timestamp resolution exceeds bounded policy")
  }
  let base = if base_two { 2L } else { 10L }
  let mut value = 1L
  for _index in 0..<resolution {
    value *= base
  }
  value
}

///|
fn timestamp_span_within(
  first : PcapngU64,
  last : PcapngU64,
  ticks_per_second : Int64,
  max_seconds : Int,
) -> Bool {
  if compare_u64(last, first) < 0 {
    return false
  }
  let high_delta = last.high_word() - first.high_word()
  if high_delta < 0L || high_delta > 4L {
    return false
  }
  let delta = high_delta * 4294967296L + last.low_word() - first.low_word()
  delta >= 0L && delta <= ticks_per_second * max_seconds.to_int64()
}

///|
fn compare_u64(left : PcapngU64, right : PcapngU64) -> Int {
  if left.high_word() < right.high_word() {
    -1
  } else if left.high_word() > right.high_word() {
    1
  } else if left.low_word() < right.low_word() {
    -1
  } else if left.low_word() > right.low_word() {
    1
  } else {
    0
  }
}

///|
fn aligned4(value : Int) -> Int {
  (value + 3) & -4
}

///|
fn read_u16(bytes : Bytes, offset : Int, order : PcapngByteOrder) -> Int {
  if order == LittleEndian {
    byte_at(bytes, offset) | (byte_at(bytes, offset + 1) << 8)
  } else {
    (byte_at(bytes, offset) << 8) | byte_at(bytes, offset + 1)
  }
}

///|
fn read_u32(bytes : Bytes, offset : Int, order : PcapngByteOrder) -> Int64 {
  let b0 = byte_at(bytes, offset).to_int64()
  let b1 = byte_at(bytes, offset + 1).to_int64()
  let b2 = byte_at(bytes, offset + 2).to_int64()
  let b3 = byte_at(bytes, offset + 3).to_int64()
  if order == LittleEndian {
    b0 | (b1 << 8) | (b2 << 16) | (b3 << 24)
  } else {
    (b0 << 24) | (b1 << 16) | (b2 << 8) | b3
  }
}

///|
fn read_u64(bytes : Bytes, offset : Int, order : PcapngByteOrder) -> PcapngU64 {
  if order == LittleEndian {
    PcapngU64::from_words(
      read_u32(bytes, offset + 4, order),
      read_u32(bytes, offset, order),
    )
  } else {
    PcapngU64::from_words(
      read_u32(bytes, offset, order),
      read_u32(bytes, offset + 4, order),
    )
  }
}

///|
/// pcapng EPB/ISB timestamps are two ordered 32-bit fields, not one scalar
/// 64-bit integer. Section byte order applies inside each word only.
fn read_u64_high_low_words(
  bytes : Bytes,
  offset : Int,
  order : PcapngByteOrder,
) -> PcapngU64 {
  PcapngU64::from_words(
    read_u32(bytes, offset, order),
    read_u32(bytes, offset + 4, order),
  )
}

///|
fn byte_at(bytes : Bytes, offset : Int) -> Int {
  bytes[offset].to_int()
}
