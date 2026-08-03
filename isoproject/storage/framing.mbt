///|
const STORAGE_FRAME_MAGIC : Bytes = b"ISOFS001"

///|
const STORAGE_FRAME_HEADER_LENGTH : Int = 80

///|
const STORAGE_FRAME_MAX_PAYLOAD : Int = 32 * 1024 * 1024

///|
priv enum StorageFrameContentDomain {
  StorageFrameContent
}

///|
impl @isocontent.ContentDomain for StorageFrameContentDomain with fn separator(
  _self,
) {
  "isochronon.storage-frame-payload"
}

///|
fn storage_checksum_hex(payload : Bytes) -> String {
  let canonical = try! @isocontent.CanonicalBytes::new(
    StorageFrameContent,
    schema_version=1,
    payload,
  )
  canonical.digest().to_hex()
}

///|
fn encode_checksum_frame(payload : Bytes) -> Bytes raise ProjectStorageError {
  if payload.length() == 0 || payload.length() > STORAGE_FRAME_MAX_PAYLOAD {
    raise InvalidStorageRecord("storage frame payload length is invalid")
  }
  let output : Array[Byte] = []
  append_storage_bytes(output, STORAGE_FRAME_MAGIC)
  append_storage_u64(output, payload.length().to_int64())
  append_storage_bytes(output, @utf8.encode(storage_checksum_hex(payload)))
  append_storage_bytes(output, payload)
  Bytes::from_array(output)
}

///|
fn decode_checksum_frame(frame : Bytes) -> Bytes raise ProjectStorageError {
  if frame.length() < STORAGE_FRAME_HEADER_LENGTH ||
    storage_bytes_slice(frame, 0, 8) != STORAGE_FRAME_MAGIC {
    raise InvalidStorageRecord("storage frame magic or header is invalid")
  }
  let payload_length64 = read_storage_u64(frame, 8)
  if payload_length64 <= 0L ||
    payload_length64 > STORAGE_FRAME_MAX_PAYLOAD.to_int64() {
    raise InvalidStorageRecord("storage frame payload length is invalid")
  }
  let payload_length = payload_length64.to_int()
  if frame.length() != STORAGE_FRAME_HEADER_LENGTH + payload_length {
    raise InvalidStorageRecord("storage frame is partial or has trailing bytes")
  }
  let checksum = @utf8.decode(storage_bytes_slice(frame, 16, 80)) catch {
    _ => raise InvalidStorageRecord("storage frame checksum is not UTF-8")
  }
  if !valid_storage_digest(checksum) {
    raise InvalidStorageRecord("storage frame checksum text is invalid")
  }
  let payload = storage_bytes_slice(
    frame,
    STORAGE_FRAME_HEADER_LENGTH,
    frame.length(),
  )
  if storage_checksum_hex(payload) != checksum {
    raise InvalidStorageRecord("storage frame checksum mismatch")
  }
  payload
}

///|
fn append_storage_bytes(output : Array[Byte], bytes : Bytes) -> Unit {
  for byte in bytes {
    output.push(byte)
  }
}

///|
fn append_storage_u32(output : Array[Byte], value : Int) -> Unit {
  output.push((value >> 24).to_byte())
  output.push((value >> 16).to_byte())
  output.push((value >> 8).to_byte())
  output.push(value.to_byte())
}

///|
fn append_storage_u64(output : Array[Byte], value : Int64) -> Unit {
  output.push((value >> 56).to_byte())
  output.push((value >> 48).to_byte())
  output.push((value >> 40).to_byte())
  output.push((value >> 32).to_byte())
  output.push((value >> 24).to_byte())
  output.push((value >> 16).to_byte())
  output.push((value >> 8).to_byte())
  output.push(value.to_byte())
}

///|
fn read_storage_u32(
  bytes : Bytes,
  offset : Int,
) -> Int raise ProjectStorageError {
  if offset < 0 || offset + 4 > bytes.length() {
    raise InvalidStorageRecord("storage u32 is truncated")
  }
  (bytes[offset].to_int() << 24) |
  (bytes[offset + 1].to_int() << 16) |
  (bytes[offset + 2].to_int() << 8) |
  bytes[offset + 3].to_int()
}

///|
fn read_storage_u64(
  bytes : Bytes,
  offset : Int,
) -> Int64 raise ProjectStorageError {
  if offset < 0 || offset + 8 > bytes.length() {
    raise InvalidStorageRecord("storage u64 is truncated")
  }
  let mut value = 0L
  for index in 0..<8 {
    value = (value << 8) | bytes[offset + index].to_int().to_int64()
  }
  value
}

///|
fn storage_bytes_slice(bytes : Bytes, start : Int, end : Int) -> Bytes {
  let output : Array[Byte] = []
  for index in start..<end {
    output.push(bytes[index])
  }
  Bytes::from_array(output)
}

///|
fn append_storage_sized_bytes(
  output : Array[Byte],
  bytes : Bytes,
) -> Unit raise ProjectStorageError {
  if bytes.length() > 16 * 1024 * 1024 {
    raise InvalidStorageRecord("storage field exceeds bounded length")
  }
  append_storage_u32(output, bytes.length())
  append_storage_bytes(output, bytes)
}

///|
fn append_storage_sized_text(
  output : Array[Byte],
  text : String,
) -> Unit raise ProjectStorageError {
  append_storage_sized_bytes(output, @utf8.encode(text))
}

///|
priv struct StorageBinaryCursor {
  bytes : Bytes
  mut offset : Int
}

///|
fn StorageBinaryCursor::new(bytes : Bytes) -> StorageBinaryCursor {
  { bytes, offset: 0 }
}

///|
fn StorageBinaryCursor::read_byte(
  self : StorageBinaryCursor,
) -> Byte raise ProjectStorageError {
  if self.offset >= self.bytes.length() {
    raise InvalidStorageRecord("storage record is truncated")
  }
  let value = self.bytes[self.offset]
  self.offset = self.offset + 1
  value
}

///|
fn StorageBinaryCursor::read_u32(
  self : StorageBinaryCursor,
) -> Int raise ProjectStorageError {
  let value = read_storage_u32(self.bytes, self.offset)
  self.offset = self.offset + 4
  if value < 0 {
    raise InvalidStorageRecord("storage record length is negative")
  }
  value
}

///|
fn StorageBinaryCursor::read_u64(
  self : StorageBinaryCursor,
) -> Int64 raise ProjectStorageError {
  let value = read_storage_u64(self.bytes, self.offset)
  self.offset = self.offset + 8
  value
}

///|
fn StorageBinaryCursor::read_bytes(
  self : StorageBinaryCursor,
) -> Bytes raise ProjectStorageError {
  let length = self.read_u32()
  if length > 16 * 1024 * 1024 || self.offset + length > self.bytes.length() {
    raise InvalidStorageRecord("storage field is truncated or oversized")
  }
  let value = storage_bytes_slice(self.bytes, self.offset, self.offset + length)
  self.offset = self.offset + length
  value
}

///|
fn StorageBinaryCursor::read_text(
  self : StorageBinaryCursor,
) -> String raise ProjectStorageError {
  @utf8.decode(self.read_bytes()) catch {
    _ => raise InvalidStorageRecord("storage text field is not UTF-8")
  }
}

///|
fn StorageBinaryCursor::finish(
  self : StorageBinaryCursor,
) -> Unit raise ProjectStorageError {
  if self.offset != self.bytes.length() {
    raise InvalidStorageRecord("storage record has trailing bytes")
  }
}
