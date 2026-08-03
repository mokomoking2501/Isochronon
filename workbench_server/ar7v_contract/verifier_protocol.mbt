///|
pub(all) suberror Ar7vVerifierProtocolError {
  InvalidAr7vVerifierResponse(String)
} derive(Eq, Debug)

///|
pub struct Ar7vSignResponse {
  priv key_id : String
  priv issued_at_ns : Int64
  priv expires_at_ns : Int64
  priv signature : Bytes
}

///|
pub fn ar7v_assess_response_text(
  assessments : Array[@isoassurance.AssuranceAssessment],
) -> String {
  let fields = [
    "isochronon.ar7v.verifier-response.v1",
    "assess",
    "ok",
    assessments.length().to_string(),
  ]
  for assessment in assessments {
    fields.push(ar7v_hex_encode(assessment.canonical_bytes()))
  }
  @utf8.decode(ar7v_fields(fields)) catch {
    _ => ""
  }
}

///|
pub fn ar7v_sign_response_text(
  key_id~ : String,
  issued_at_ns~ : Int64,
  expires_at_ns~ : Int64,
  signature~ : Bytes,
) -> String {
  @utf8.decode(
    ar7v_fields([
      "isochronon.ar7v.verifier-response.v1",
      "sign",
      "ok",
      key_id,
      issued_at_ns.to_string(),
      expires_at_ns.to_string(),
      ar7v_hex_encode(signature),
    ]),
  ) catch {
    _ => ""
  }
}

///|
pub fn ar7v_init_response_text(public_key : Bytes) -> String {
  @utf8.decode(
    ar7v_fields([
      "isochronon.ar7v.verifier-response.v1",
      "init-key",
      "ok",
      ar7v_verifier_key_id,
      ar7v_hex_encode(public_key),
    ]),
  ) catch {
    _ => ""
  }
}

///|
pub fn ar7v_error_response_text(action : String, detail : String) -> String {
  @utf8.decode(
    ar7v_fields([
      "isochronon.ar7v.verifier-response.v1", action, "error", detail,
    ]),
  ) catch {
    _ => ""
  }
}

///|
pub fn decode_ar7v_assess_response(
  bytes : Bytes,
) -> Array[@isoassurance.AssuranceAssessment] raise Ar7vVerifierProtocolError {
  let fields = parse_ar7v_response(bytes)
  if fields[1] != "assess" {
    raise InvalidAr7vVerifierResponse("assessment response shape")
  }
  require_ar7v_ok(fields)
  if fields.length() < 5 {
    raise InvalidAr7vVerifierResponse("assessment response shape")
  }
  let count = @string.parse_int(fields[3][:]) catch {
    _ => raise InvalidAr7vVerifierResponse("assessment count")
  }
  if count < 1 ||
    count > 16 ||
    fields.length() != 4 + count ||
    count.to_string() != fields[3] {
    raise InvalidAr7vVerifierResponse("assessment count bound")
  }
  let assessments : Array[@isoassurance.AssuranceAssessment] = []
  for index in 0..<count {
    assessments.push(
      @isoassurance.AssuranceAssessment::from_canonical_bytes(
        ar7v_hex_decode(fields[4 + index]),
      ) catch {
        error => raise InvalidAr7vVerifierResponse("assessment: \{Repr(error)}")
      },
    )
  }
  assessments
}

///|
pub fn decode_ar7v_sign_response(
  bytes : Bytes,
) -> Ar7vSignResponse raise Ar7vVerifierProtocolError {
  let fields = parse_ar7v_response(bytes)
  if fields[1] != "sign" {
    raise InvalidAr7vVerifierResponse("sign response shape")
  }
  require_ar7v_ok(fields)
  if fields.length() != 7 {
    raise InvalidAr7vVerifierResponse("sign response shape")
  }
  let issued_at_ns = @string.parse_int64(fields[4][:]) catch {
    _ => raise InvalidAr7vVerifierResponse("sign issued time")
  }
  let expires_at_ns = @string.parse_int64(fields[5][:]) catch {
    _ => raise InvalidAr7vVerifierResponse("sign expiry time")
  }
  let signature = ar7v_hex_decode(fields[6])
  if fields[3] != ar7v_verifier_key_id ||
    issued_at_ns < 0L ||
    expires_at_ns <= issued_at_ns ||
    issued_at_ns.to_string() != fields[4] ||
    expires_at_ns.to_string() != fields[5] ||
    signature.length() != 64 {
    raise InvalidAr7vVerifierResponse("sign response value")
  }
  { key_id: fields[3], issued_at_ns, expires_at_ns, signature }
}

///|
pub fn decode_ar7v_init_response(
  bytes : Bytes,
) -> Bytes raise Ar7vVerifierProtocolError {
  let fields = parse_ar7v_response(bytes)
  if fields[1] != "init-key" {
    raise InvalidAr7vVerifierResponse("init response shape")
  }
  require_ar7v_ok(fields)
  if fields.length() != 5 {
    raise InvalidAr7vVerifierResponse("init response shape")
  }
  let public_key = ar7v_hex_decode(fields[4])
  if fields[3] != ar7v_verifier_key_id || public_key.length() != 32 {
    raise InvalidAr7vVerifierResponse("init response value")
  }
  public_key
}

///|
pub fn ar7v_public_key_from_hex(
  value : String,
) -> Bytes raise Ar7vVerifierProtocolError {
  let key = ar7v_hex_decode(value)
  if key.length() != 32 {
    raise InvalidAr7vVerifierResponse("public key length")
  }
  key
}

///|
pub fn Ar7vSignResponse::key_id(self : Ar7vSignResponse) -> String {
  self.key_id
}

///|
pub fn Ar7vSignResponse::issued_at_ns(self : Ar7vSignResponse) -> Int64 {
  self.issued_at_ns
}

///|
pub fn Ar7vSignResponse::expires_at_ns(self : Ar7vSignResponse) -> Int64 {
  self.expires_at_ns
}

///|
pub fn Ar7vSignResponse::signature(self : Ar7vSignResponse) -> Bytes {
  Bytes::from_array(self.signature.to_array())
}

///|
fn parse_ar7v_response(
  bytes : Bytes,
) -> Array[String] raise Ar7vVerifierProtocolError {
  let trimmed = if bytes.has_suffix(b"\r\n") {
    bytes[:bytes.length() - 2]
  } else if bytes.has_suffix(b"\n") {
    bytes[:bytes.length() - 1]
  } else {
    bytes
  }
  let fields = ar7v_parse_fields(trimmed.to_owned()) catch {
    error => raise InvalidAr7vVerifierResponse("framing: \{Repr(error)}")
  }
  if fields.length() < 3 || fields[0] != "isochronon.ar7v.verifier-response.v1" {
    raise InvalidAr7vVerifierResponse("response schema")
  }
  fields
}

///|
fn require_ar7v_ok(
  fields : Array[String],
) -> Unit raise Ar7vVerifierProtocolError {
  if fields[2] != "ok" {
    let detail = if fields.length() > 3 {
      fields[3]
    } else {
      "missing error detail"
    }
    raise InvalidAr7vVerifierResponse("verifier rejected: " + detail)
  }
}

///|
fn ar7v_fields(fields : Array[String]) -> Bytes {
  let output : Array[Byte] = []
  for field in fields {
    let encoded = @utf8.encode(field)
    for byte in @utf8.encode(encoded.length().to_string()) {
      output.push(byte)
    }
    output.push(b':')
    for byte in encoded {
      output.push(byte)
    }
  }
  Bytes::from_array(output)
}

///|
fn ar7v_hex_encode(bytes : Bytes) -> String {
  let output = StringBuilder::new()
  for byte in bytes {
    output.write_string(byte.to_hex())
  }
  output.to_string()
}

///|
fn ar7v_hex_decode(value : String) -> Bytes raise Ar7vVerifierProtocolError {
  let encoded = @utf8.encode(value)
  if encoded.length() % 2 != 0 || encoded.length() > 2 * 1024 * 1024 {
    raise InvalidAr7vVerifierResponse("hex length")
  }
  Bytes::makei(encoded.length() / 2, index => {
    (ar7v_protocol_nibble(encoded[index * 2]) * 16 +
    ar7v_protocol_nibble(encoded[index * 2 + 1])).to_byte()
  })
}

///|
fn ar7v_protocol_nibble(value : Byte) -> Int raise Ar7vVerifierProtocolError {
  if value >= b'0' && value <= b'9' {
    value.to_int() - b'0'.to_int()
  } else if value >= b'a' && value <= b'f' {
    value.to_int() - b'a'.to_int() + 10
  } else {
    raise InvalidAr7vVerifierResponse("hex digit")
  }
}
