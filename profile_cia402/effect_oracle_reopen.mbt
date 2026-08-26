///|
/// Reopen a persisted oracle deployment identity and require exact canonical
/// bytes plus its caller-pinned content digest.
pub fn Cia402EffectOracleIdentity::from_canonical_bytes(
  canonical_bytes : Bytes,
  expected_digest~ : String,
) -> Cia402EffectOracleIdentity raise Cia402EffectOracleError {
  cia402_oracle_validate_digest("expected oracle identity", expected_digest)
  let fields = cia402_oracle_parse_fields(canonical_bytes, 5)
  if fields[0] != "isochronon.cia402-effect-oracle-identity.v1" {
    raise InvalidCia402EffectOracle("oracle identity canonical schema")
  }
  let revision = cia402_oracle_parse_int("oracle revision", fields[2])
  let evidence_class = cia402_oracle_evidence_class_from_label(fields[3])
  let reopened = Cia402EffectOracleIdentity::new(
    oracle_id=fields[1],
    revision~,
    evidence_class~,
    binding_digest=fields[4],
  )
  if reopened.canonical_bytes() != canonical_bytes ||
    reopened.digest_hex() != expected_digest {
    raise InvalidCia402EffectOracle("oracle identity is not byte exact")
  }
  reopened
}

///|
pub fn Cia402SafeOutputEffectExpectation::from_canonical_bytes(
  canonical_bytes : Bytes,
  oracle~ : Cia402EffectOracleIdentity,
  expected_digest~ : String,
) -> Cia402SafeOutputEffectExpectation raise Cia402EffectOracleError {
  cia402_oracle_validate_digest("expected effect expectation", expected_digest)
  let fields = cia402_oracle_parse_fields(canonical_bytes, 6)
  if fields[0] != "isochronon.cia402-safe-output-effect-expectation.v1" ||
    fields[5] != oracle.digest_hex() {
    raise InvalidCia402EffectOracle("effect expectation canonical join")
  }
  let reopened = Cia402SafeOutputEffectExpectation::new(
    axis_id=fields[1],
    profile_manifest_digest=fields[2],
    safe_output_digest=fields[3],
    expected_effect=cia402_safe_output_effect_from_label(fields[4]),
    oracle~,
  )
  if reopened.canonical_bytes() != canonical_bytes ||
    reopened.digest_hex() != expected_digest {
    raise InvalidCia402EffectOracle("effect expectation is not byte exact")
  }
  reopened
}

///|
pub fn Cia402SafeOutputEffectOracleRequest::from_canonical_bytes(
  canonical_bytes : Bytes,
  expectation~ : Cia402SafeOutputEffectExpectation,
  expected_digest~ : String,
) -> Cia402SafeOutputEffectOracleRequest raise Cia402EffectOracleError {
  cia402_oracle_validate_digest("expected oracle request", expected_digest)
  let fields = cia402_oracle_parse_fields(canonical_bytes, 9)
  if fields[0] != "isochronon.cia402-effect-oracle-request.v1" ||
    fields[5] != expectation.digest_hex() {
    raise InvalidCia402EffectOracle("oracle request canonical join")
  }
  let reopened = Cia402SafeOutputEffectOracleRequest::new(
    session_id=fields[1],
    runnable_digest=fields[2],
    program_digest=fields[3],
    safety_manifest_digest=fields[4],
    expectation~,
    observation_clock_domain=fields[6],
    observation_not_before_ns=cia402_oracle_parse_int64(
      "observation not-before",
      fields[7],
    ),
    observation_deadline_ns=cia402_oracle_parse_int64(
      "observation deadline",
      fields[8],
    ),
  )
  if reopened.canonical_bytes() != canonical_bytes ||
    reopened.digest_hex() != expected_digest {
    raise InvalidCia402EffectOracle("oracle request is not byte exact")
  }
  reopened
}

///|
pub fn Cia402SafeOutputEffectObservation::from_canonical_bytes(
  canonical_bytes : Bytes,
  request~ : Cia402SafeOutputEffectOracleRequest,
  oracle~ : Cia402EffectOracleIdentity,
  expected_digest~ : String,
) -> Cia402SafeOutputEffectObservation raise Cia402EffectOracleError {
  cia402_oracle_validate_digest("expected oracle observation", expected_digest)
  let fields = cia402_oracle_parse_fields(canonical_bytes, 7)
  if fields[0] != "isochronon.cia402-effect-oracle-observation.v1" ||
    fields[1] != request.digest_hex() ||
    fields[2] != oracle.digest_hex() {
    raise InvalidCia402EffectOracle("oracle observation canonical join")
  }
  let evidence_digest = if fields[5].is_empty() {
    None
  } else {
    Some(fields[5])
  }
  let reopened = Cia402SafeOutputEffectObservation::new(
    request~,
    oracle~,
    status=cia402_oracle_observation_status_from_label(fields[3]),
    observed_at_ns=cia402_oracle_parse_int64("observation instant", fields[4]),
    evidence_digest~,
    detail=fields[6],
  )
  if reopened.canonical_bytes() != canonical_bytes ||
    reopened.digest_hex() != expected_digest {
    raise InvalidCia402EffectOracle("oracle observation is not byte exact")
  }
  reopened
}

///|
fn cia402_oracle_evidence_class_from_label(
  value : String,
) -> Cia402EffectOracleEvidenceClass raise Cia402EffectOracleError {
  match value {
    "independent-physical-sensor" => IndependentPhysicalSensor
    "independent-hardwired-feedback" => IndependentHardwiredFeedback
    "transport-evidence-only" => TransportEvidenceOnly
    _ => raise InvalidCia402EffectOracle("unknown oracle evidence class")
  }
}

///|
fn cia402_safe_output_effect_from_label(
  value : String,
) -> Cia402SafeOutputEffect raise Cia402EffectOracleError {
  match value {
    "no-observed-motion" => NoObservedMotion
    "drive-disabled-feedback" => DriveDisabledFeedback
    _ => raise InvalidCia402EffectOracle("unknown safe output effect")
  }
}

///|
fn cia402_oracle_observation_status_from_label(
  value : String,
) -> Cia402SafeOutputEffectObservationStatus raise Cia402EffectOracleError {
  match value {
    "confirmed" => EffectConfirmed
    "contradicted" => EffectContradicted
    "not-observed" => EffectNotObserved
    _ => raise InvalidCia402EffectOracle("unknown oracle observation status")
  }
}

///|
fn cia402_oracle_parse_int(
  label : String,
  value : String,
) -> Int raise Cia402EffectOracleError {
  let parsed = @string.parse_int(value[:]) catch {
    _ => raise InvalidCia402EffectOracle("\{label} is not decimal")
  }
  if parsed.to_string() != value {
    raise InvalidCia402EffectOracle("\{label} is not canonical decimal")
  }
  parsed
}

///|
fn cia402_oracle_parse_int64(
  label : String,
  value : String,
) -> Int64 raise Cia402EffectOracleError {
  let parsed = @string.parse_int64(value[:]) catch {
    _ => raise InvalidCia402EffectOracle("\{label} is not decimal")
  }
  if parsed.to_string() != value {
    raise InvalidCia402EffectOracle("\{label} is not canonical decimal")
  }
  parsed
}

///|
fn cia402_oracle_parse_fields(
  bytes : Bytes,
  expected_count : Int,
) -> Array[String] raise Cia402EffectOracleError {
  if bytes.is_empty() || bytes.length() > 16 * 1_024 {
    raise InvalidCia402EffectOracle("canonical payload size is invalid")
  }
  let fields : Array[String] = []
  let mut cursor = 0
  while cursor < bytes.length() {
    if fields.length() >= expected_count {
      raise InvalidCia402EffectOracle("canonical payload has trailing fields")
    }
    let length_start = cursor
    let mut length = 0
    while cursor < bytes.length() && bytes[cursor] != b':' {
      let digit = bytes[cursor].to_int() - b'0'.to_int()
      if digit < 0 || digit > 9 || cursor - length_start > 6 {
        raise InvalidCia402EffectOracle("canonical field length is invalid")
      }
      length = length * 10 + digit
      cursor += 1
    }
    if cursor == length_start ||
      cursor >= bytes.length() ||
      (cursor - length_start > 1 && bytes[length_start] == b'0') {
      raise InvalidCia402EffectOracle("canonical field length is not minimal")
    }
    cursor += 1
    if length > 8 * 1_024 || cursor + length > bytes.length() {
      raise InvalidCia402EffectOracle(
        "canonical field is truncated or too large",
      )
    }
    let value = @utf8.decode(
      Bytes::makei(length, index => bytes[cursor + index]),
    ) catch {
      _ => raise InvalidCia402EffectOracle("canonical field is not UTF-8")
    }
    cursor += length
    fields.push(value)
  }
  if fields.length() != expected_count {
    raise InvalidCia402EffectOracle("canonical field count is invalid")
  }
  fields
}
