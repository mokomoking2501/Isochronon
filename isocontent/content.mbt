///|
/// A compile-time content identity domain.
///
/// Implementations return a stable lowercase ASCII separator. Callers pass a
/// domain marker value, never an arbitrary domain string, when constructing
/// canonical content or parsing a digest.
pub(open) trait ContentDomain {
  fn separator(Self) -> String
}

///|
/// Rejection from canonical content or digest validation.
pub(all) suberror ContentError {
  InvalidDomainSeparator(String)
  InvalidSchemaVersion(Int)
  InvalidDigestText(String)
} derive(Eq, Debug)

///|
/// Versioned canonical bytes owned by one content domain.
pub struct CanonicalBytes[D] {
  priv domain : D
  priv schema_version : Int
  priv payload : Bytes
}

///|
/// Construct versioned canonical bytes.
///
/// The domain owner is responsible for producing the canonical payload. This
/// module validates only the typed domain separator and positive schema
/// version.
pub fn[D : ContentDomain] CanonicalBytes::new(
  domain : D,
  schema_version~ : Int,
  payload : Bytes,
) -> CanonicalBytes[D] raise ContentError {
  ignore(validated_domain_separator(domain))
  if schema_version <= 0 {
    raise InvalidSchemaVersion(schema_version)
  }
  { domain, schema_version, payload }
}

///|
/// Return the domain schema version carried by these canonical bytes.
pub fn[D] CanonicalBytes::schema_version(self : CanonicalBytes[D]) -> Int {
  self.schema_version
}

///|
/// Return the canonical payload length in bytes.
pub fn[D] CanonicalBytes::length(self : CanonicalBytes[D]) -> Int {
  self.payload.length()
}

///|
/// Return the immutable canonical payload.
pub fn[D] CanonicalBytes::bytes(self : CanonicalBytes[D]) -> Bytes {
  self.payload
}

///|
/// A SHA-256 content identity whose domain is carried by the type parameter.
pub struct ContentDigest[D] {
  priv domain : D
  priv value : FixedArray[Byte]
}

///|
/// Compute the domain-separated SHA-256 content identity.
pub fn[D : ContentDomain] CanonicalBytes::digest(
  self : CanonicalBytes[D],
) -> ContentDigest[D] {
  let separator = self.domain.separator()
  let preimage = content_digest_preimage(
    separator,
    self.schema_version,
    self.payload,
  )
  { domain: self.domain, value: @crypto.sha256(preimage) }
}

///|
/// Parse a canonical lowercase SHA-256 hex value for a typed domain.
pub fn[D : ContentDomain] ContentDigest::parse_hex(
  domain : D,
  text : String,
) -> ContentDigest[D] raise ContentError {
  ignore(validated_domain_separator(domain))
  let encoded = @utf8.encode(text)
  if encoded.length() != 64 {
    raise InvalidDigestText(text)
  }
  let value : FixedArray[Byte] = FixedArray::make(32, b'\x00')
  for index in 0..<32 {
    guard hex_nibble(encoded[index * 2]) is Some(high) else {
      raise InvalidDigestText(text)
    }
    guard hex_nibble(encoded[index * 2 + 1]) is Some(low) else {
      raise InvalidDigestText(text)
    }
    value[index] = (high * 16 + low).to_byte()
  }
  { domain, value }
}

///|
/// Return the canonical lowercase 64-character SHA-256 representation.
pub fn[D] ContentDigest::to_hex(self : ContentDigest[D]) -> String {
  ignore(self.domain)
  let builder = StringBuilder::new()
  for byte in self.value {
    builder.write_string(byte.to_hex())
  }
  builder.to_string()
}

///|
/// Return the immutable 32-byte SHA-256 value.
pub fn[D] ContentDigest::bytes(self : ContentDigest[D]) -> Bytes {
  Bytes::from_array(self.value)
}

///|
/// Check a typed digest against canonical bytes from the same domain.
pub fn[D : ContentDomain] ContentDigest::matches(
  self : ContentDigest[D],
  canonical : CanonicalBytes[D],
) -> Bool {
  self.value == canonical.digest().value
}

///|
fn[D : ContentDomain] validated_domain_separator(
  domain : D,
) -> String raise ContentError {
  let separator = domain.separator()
  let bytes = @utf8.encode(separator)
  if bytes.length() == 0 || bytes.length() > 255 {
    raise InvalidDomainSeparator(separator)
  }
  for byte in bytes {
    if !valid_domain_separator_byte(byte) {
      raise InvalidDomainSeparator(separator)
    }
  }
  separator
}

///|
fn valid_domain_separator_byte(byte : Byte) -> Bool {
  let code = byte.to_int()
  (code >= b'a'.to_int() && code <= b'z'.to_int()) ||
  (code >= b'0'.to_int() && code <= b'9'.to_int()) ||
  code == b'.'.to_int() ||
  code == b'-'.to_int() ||
  code == b'/'.to_int()
}

///|
fn content_digest_preimage(
  separator : String,
  schema_version : Int,
  payload : Bytes,
) -> Bytes {
  let output : Array[Byte] = []
  append_bytes(output, @utf8.encode("isochronon.content.sha256.v1"))
  output.push(b'\x00')
  let separator_bytes = @utf8.encode(separator)
  append_u16_be(output, separator_bytes.length())
  append_bytes(output, separator_bytes)
  append_u32_be(output, schema_version)
  append_u64_be(output, payload.length().to_int64())
  append_bytes(output, payload)
  Bytes::from_array(output)
}

///|
fn append_bytes(output : Array[Byte], bytes : Bytes) -> Unit {
  for byte in bytes {
    output.push(byte)
  }
}

///|
fn append_u16_be(output : Array[Byte], value : Int) -> Unit {
  output.push((value >> 8).to_byte())
  output.push(value.to_byte())
}

///|
fn append_u32_be(output : Array[Byte], value : Int) -> Unit {
  output.push((value >> 24).to_byte())
  output.push((value >> 16).to_byte())
  output.push((value >> 8).to_byte())
  output.push(value.to_byte())
}

///|
fn append_u64_be(output : Array[Byte], value : Int64) -> Unit {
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
fn hex_nibble(byte : Byte) -> Int? {
  let code = byte.to_int()
  if code >= b'0'.to_int() && code <= b'9'.to_int() {
    Some(code - b'0'.to_int())
  } else if code >= b'a'.to_int() && code <= b'f'.to_int() {
    Some(code - b'a'.to_int() + 10)
  } else {
    None
  }
}
