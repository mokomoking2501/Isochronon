///|
pub(all) suberror MoonEcatFullRunNativeArtifactError {
  InvalidMoonEcatFullRunNative(String)
} derive(Eq, Debug)

///|
pub struct MoonEcatFullRunNativeReobservation {
  priv target_identity : String
  priv preflight_digest : String
  priv configuration_digest : String
  priv binding_digest : String
  priv catalog_digest : String
  priv receipt_digest : String
  priv observed_at_ns : Int64
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn MoonEcatFullRunNativeReobservation::from_canonical_bytes(
  bytes : Bytes,
  target : @fixed_target.FixedNpcapHostTarget,
  configuration : @runtime.RunConfiguration,
  receipt : @composition.MoonEcatFullRunExecuteReceipt,
  expected_digest~ : String,
) -> MoonEcatFullRunNativeReobservation raise MoonEcatFullRunNativeArtifactError {
  let fields = moonecat_full_run_native_parse_fields(bytes, 24)
  let facts = target.facts()
  let observed_at_ns = moonecat_full_run_native_parse_int64(
    "re-observation instant",
    fields[23],
  )
  let expected = [
    "isochronon.moonecat-full-run-target-reobservation.v1",
    @fixed_target.fixed_npcap_target_identity,
    target.preflight_digest(),
    configuration.digest().to_hex(),
    configuration.backend_binding().digest().to_hex(),
    configuration.backend_catalog_digest().to_hex(),
    receipt.digest_hex(),
    facts.npf_interface_name,
    facts.interface_guid,
    facts.interface_luid,
    facts.interface_index.to_string(),
    facts.current_mac,
    facts.permanent_mac,
    facts.interface_type.to_string(),
    facts.physical_medium.to_string(),
    facts.media_connect_state.to_string(),
    facts.link_up.to_string(),
    facts.transmit_speed_bps.to_string(),
    facts.receive_speed_bps.to_string(),
    facts.wpcap_path,
    facts.wpcap_sha256,
    facts.packet_path,
    facts.packet_sha256,
    observed_at_ns.to_string(),
  ]
  if fields != expected || observed_at_ns < 0L {
    raise InvalidMoonEcatFullRunNative(
      "target re-observation does not match the fixed target",
    )
  }
  let wrapped = @verification_run.VerificationEvidenceArtifact::new(
    owner="mokomoking2501/workbench_server/moonecat_full_run_native",
    schema_id="isochronon.moonecat-full-run-target-reobservation.v1",
    canonical_bytes=bytes,
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "target re-observation content address: \{Repr(error)}",
      )
  }
  if wrapped.digest_hex() != expected_digest {
    raise InvalidMoonEcatFullRunNative("target re-observation digest mismatch")
  }
  {
    target_identity: fields[1],
    preflight_digest: fields[2],
    configuration_digest: fields[3],
    binding_digest: fields[4],
    catalog_digest: fields[5],
    receipt_digest: fields[6],
    observed_at_ns,
    canonical_bytes: Bytes::from_array(bytes.to_array()),
    digest: expected_digest,
  }
}

///|
pub fn MoonEcatFullRunNativeReobservation::target_identity(
  self : MoonEcatFullRunNativeReobservation,
) -> String {
  self.target_identity
}

///|
pub fn MoonEcatFullRunNativeReobservation::preflight_digest(
  self : MoonEcatFullRunNativeReobservation,
) -> String {
  self.preflight_digest
}

///|
pub fn MoonEcatFullRunNativeReobservation::configuration_digest(
  self : MoonEcatFullRunNativeReobservation,
) -> String {
  self.configuration_digest
}

///|
pub fn MoonEcatFullRunNativeReobservation::binding_digest(
  self : MoonEcatFullRunNativeReobservation,
) -> String {
  self.binding_digest
}

///|
pub fn MoonEcatFullRunNativeReobservation::catalog_digest(
  self : MoonEcatFullRunNativeReobservation,
) -> String {
  self.catalog_digest
}

///|
pub fn MoonEcatFullRunNativeReobservation::receipt_digest(
  self : MoonEcatFullRunNativeReobservation,
) -> String {
  self.receipt_digest
}

///|
pub fn MoonEcatFullRunNativeReobservation::observed_at_ns(
  self : MoonEcatFullRunNativeReobservation,
) -> Int64 {
  self.observed_at_ns
}

///|
pub fn MoonEcatFullRunNativeReobservation::canonical_bytes(
  self : MoonEcatFullRunNativeReobservation,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn MoonEcatFullRunNativeReobservation::digest_hex(
  self : MoonEcatFullRunNativeReobservation,
) -> String {
  self.digest
}

///|
fn moonecat_full_run_native_parse_fields(
  bytes : Bytes,
  expected_count : Int,
) -> Array[String] raise MoonEcatFullRunNativeArtifactError {
  if bytes.is_empty() || bytes.length() > 64 * 1024 {
    raise InvalidMoonEcatFullRunNative("canonical re-observation size")
  }
  let fields : Array[String] = []
  let mut cursor = 0
  while cursor < bytes.length() {
    if fields.length() >= expected_count {
      raise InvalidMoonEcatFullRunNative(
        "canonical re-observation has trailing fields",
      )
    }
    let start = cursor
    let mut length = 0
    while cursor < bytes.length() && bytes[cursor] != b':' {
      let digit = bytes[cursor].to_int() - b'0'.to_int()
      if digit < 0 || digit > 9 || cursor - start > 6 {
        raise InvalidMoonEcatFullRunNative(
          "canonical re-observation field length",
        )
      }
      length = length * 10 + digit
      cursor += 1
    }
    if cursor == start ||
      cursor >= bytes.length() ||
      (cursor - start > 1 && bytes[start] == b'0') {
      raise InvalidMoonEcatFullRunNative(
        "canonical re-observation field length is not minimal",
      )
    }
    cursor += 1
    if length > 16 * 1024 || cursor + length > bytes.length() {
      raise InvalidMoonEcatFullRunNative(
        "canonical re-observation field is truncated",
      )
    }
    fields.push(
      @utf8.decode(Bytes::makei(length, index => bytes[cursor + index])) catch {
        _ =>
          raise InvalidMoonEcatFullRunNative(
            "canonical re-observation field is not UTF-8",
          )
      },
    )
    cursor += length
  }
  if fields.length() != expected_count {
    raise InvalidMoonEcatFullRunNative("canonical re-observation field count")
  }
  fields
}

///|
fn moonecat_full_run_native_parse_int64(
  label : String,
  value : String,
) -> Int64 raise MoonEcatFullRunNativeArtifactError {
  let parsed = @string.parse_int64(value[:]) catch {
    _ => raise InvalidMoonEcatFullRunNative(label + " is not an integer")
  }
  if parsed.to_string() != value {
    raise InvalidMoonEcatFullRunNative(label + " is not canonical")
  }
  parsed
}
