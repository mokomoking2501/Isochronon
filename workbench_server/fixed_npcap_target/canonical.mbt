///|
priv struct FixedNpcapFieldCursor {
  mut value : Int
}

///|
fn fixed_npcap_parse_fields(
  bytes : Bytes,
) -> Array[String] raise FixedNpcapTargetError {
  if bytes.is_empty() || bytes.length() > 16_384 {
    raise InvalidFixedNpcapTarget("preflight canonical byte bound is invalid")
  }
  let fields : Array[String] = []
  let mut cursor = 0
  while cursor < bytes.length() {
    if fields.length() >= 80 {
      raise InvalidFixedNpcapTarget("preflight canonical field bound exceeded")
    }
    let length_start = cursor
    let mut length = 0
    while cursor < bytes.length() && bytes[cursor] != b':' {
      let byte = bytes[cursor]
      if byte < b'0' || byte > b'9' {
        raise InvalidFixedNpcapTarget("preflight field length is invalid")
      }
      if cursor > length_start && bytes[length_start] == b'0' {
        raise InvalidFixedNpcapTarget("preflight field length is non-canonical")
      }
      let digit = byte.to_int() - b'0'.to_int()
      if length > (8_192 - digit) / 10 {
        raise InvalidFixedNpcapTarget("preflight field is too large")
      }
      length = length * 10 + digit
      cursor = cursor + 1
    }
    if cursor == length_start ||
      cursor >= bytes.length() ||
      bytes[cursor] != b':' {
      raise InvalidFixedNpcapTarget("preflight field prefix is incomplete")
    }
    cursor = cursor + 1
    if cursor + length > bytes.length() {
      raise InvalidFixedNpcapTarget("preflight field payload is truncated")
    }
    let field = @utf8.decode(bytes[cursor:cursor + length]) catch {
      _ => raise InvalidFixedNpcapTarget("preflight field is not UTF-8")
    }
    fields.push(field)
    cursor = cursor + length
  }
  fields
}

///|
fn fixed_npcap_take_field(
  fields : Array[String],
  cursor : FixedNpcapFieldCursor,
  name : String,
) -> String raise FixedNpcapTargetError {
  if cursor.value >= fields.length() {
    raise InvalidFixedNpcapTarget("missing preflight field: " + name)
  }
  let value = fields[cursor.value]
  cursor.value = cursor.value + 1
  value
}

///|
fn fixed_npcap_parse_int64(
  text : String,
  name : String,
) -> Int64 raise FixedNpcapTargetError {
  let bytes = @utf8.encode(text)
  if bytes.is_empty() || bytes.length() > 19 {
    raise InvalidFixedNpcapTarget("invalid preflight integer: " + name)
  }
  let negative = bytes[0] == b'-'
  let start = if negative { 1 } else { 0 }
  if start == bytes.length() ||
    (bytes[start] == b'0' && bytes.length() > start + 1) {
    raise InvalidFixedNpcapTarget("non-canonical preflight integer: " + name)
  }
  let mut value = 0L
  for index in start..<bytes.length() {
    let byte = bytes[index]
    if byte < b'0' || byte > b'9' {
      raise InvalidFixedNpcapTarget("invalid preflight integer: " + name)
    }
    let digit = (byte.to_int() - b'0'.to_int()).to_int64()
    if value > (9_223_372_036_854_775_807L - digit) / 10L {
      raise InvalidFixedNpcapTarget("overflowing preflight integer: " + name)
    }
    value = value * 10L + digit
  }
  if negative {
    -value
  } else {
    value
  }
}

///|
fn fixed_npcap_parse_int(
  text : String,
  name : String,
) -> Int raise FixedNpcapTargetError {
  let value = fixed_npcap_parse_int64(text, name)
  if value < -2_147_483_648L || value > 2_147_483_647L {
    raise InvalidFixedNpcapTarget("out-of-range preflight integer: " + name)
  }
  value.to_int()
}

///|
fn fixed_npcap_parse_bool(
  text : String,
  name : String,
) -> Bool raise FixedNpcapTargetError {
  match text {
    "true" => true
    "false" => false
    _ => raise InvalidFixedNpcapTarget("invalid preflight boolean: " + name)
  }
}

///|
fn fixed_npcap_issue_from_label(
  label : String,
) -> FixedNpcapPreflightIssue raise FixedNpcapTargetError {
  match label {
    "unsupported-platform" => UnsupportedPlatform
    "loader-rejected" => LoaderRejected
    "inventory-rejected" => InventoryRejected
    "interface-not-listed" => InterfaceNotListed
    "observation-unavailable" => ObservationUnavailable
    "target-identity-mismatch" => TargetIdentityMismatch
    "link-offline" => LinkOffline
    "link-speed-mismatch" => LinkSpeedMismatch
    "dumpcap-identity-mismatch" => DumpcapIdentityMismatch
    "tshark-identity-mismatch" => TsharkIdentityMismatch
    "binding-rejected" => BindingRejected
    _ => raise InvalidFixedNpcapTarget("unknown preflight issue")
  }
}

///|
fn fixed_npcap_expect_field(
  fields : Array[String],
  cursor : FixedNpcapFieldCursor,
  name : String,
  expected : String,
) -> Unit raise FixedNpcapTargetError {
  if fixed_npcap_take_field(fields, cursor, name) != expected {
    raise InvalidFixedNpcapTarget("preflight field mismatch: " + name)
  }
}

///|
/// Reopen a persisted preflight artifact without consulting current host state.
/// The parser is bounded, consumes every byte and recomputes the complete issue,
/// binding, catalog and digest closure from the encoded facts.
pub fn FixedNpcapPreflightArtifact::from_canonical_bytes(
  canonical_bytes : Bytes,
) -> FixedNpcapPreflightArtifact raise FixedNpcapTargetError {
  let fields = fixed_npcap_parse_fields(canonical_bytes)
  let cursor : FixedNpcapFieldCursor = { value: 0 }
  fixed_npcap_expect_field(
    fields, cursor, "schema", "isochronon.fixed-npcap-preflight.v1",
  )
  fixed_npcap_expect_field(
    fields, cursor, "target", fixed_npcap_target_identity,
  )
  fixed_npcap_expect_field(fields, cursor, "clock-domain", "native-monotonic")
  let encoded_status = fixed_npcap_take_field(fields, cursor, "status")
  if encoded_status != "ready" && encoded_status != "rejected" {
    raise InvalidFixedNpcapTarget("invalid preflight status")
  }
  let observed_at_ns = fixed_npcap_parse_int64(
    fixed_npcap_take_field(fields, cursor, "observed-at"),
    "observed-at",
  )
  let loader_verified = fixed_npcap_parse_bool(
    fixed_npcap_take_field(fields, cursor, "loader-verified"),
    "loader-verified",
  )
  let interface_listed = fixed_npcap_parse_bool(
    fixed_npcap_take_field(fields, cursor, "interface-listed"),
    "interface-listed",
  )
  let interface_count = fixed_npcap_parse_int(
    fixed_npcap_take_field(fields, cursor, "interface-count"),
    "interface-count",
  )
  let listing_digest = fixed_npcap_parse_int(
    fixed_npcap_take_field(fields, cursor, "listing-digest"),
    "listing-digest",
  )
  let dumpcap_verified = fixed_npcap_parse_bool(
    fixed_npcap_take_field(fields, cursor, "dumpcap-verified"),
    "dumpcap-verified",
  )
  let tshark_verified = fixed_npcap_parse_bool(
    fixed_npcap_take_field(fields, cursor, "tshark-verified"),
    "tshark-verified",
  )
  ignore(fixed_npcap_take_field(fields, cursor, "binding-digest"))
  ignore(fixed_npcap_take_field(fields, cursor, "catalog-digest"))
  for
    name in [
      "adapter-opened", "capture-started", "frames-transmitted", "live-evidence",
    ] {
    fixed_npcap_expect_field(fields, cursor, name, "false")
  }
  let loader = fixed_npcap_loader_identity()
  for
    pair in [
      ("wpcap-path", loader.wpcap_path()),
      ("wpcap-digest", loader.wpcap_sha256()),
      ("packet-path", loader.packet_path()),
      ("packet-digest", loader.packet_sha256()),
    ] {
    fixed_npcap_expect_field(fields, cursor, pair.0, pair.1)
  }
  let dumpcap = fixed_npcap_dumpcap_identity()
  let tshark = fixed_npcap_tshark_identity()
  for
    pair in [
      ("dumpcap-path", dumpcap.absolute_path()),
      ("dumpcap-version", dumpcap.version()),
      ("dumpcap-digest", dumpcap.sha256()),
      ("tshark-path", tshark.absolute_path()),
      ("tshark-version", tshark.version()),
      ("tshark-digest", tshark.sha256()),
    ] {
    fixed_npcap_expect_field(fields, cursor, pair.0, pair.1)
  }
  let issue_count = fixed_npcap_parse_int(
    fixed_npcap_take_field(fields, cursor, "issue-count"),
    "issue-count",
  )
  if issue_count < 0 || issue_count > 11 {
    raise InvalidFixedNpcapTarget("preflight issue count is invalid")
  }
  let encoded_issues : Array[FixedNpcapPreflightIssue] = []
  for _ in 0..<issue_count {
    encoded_issues.push(
      fixed_npcap_issue_from_label(
        fixed_npcap_take_field(fields, cursor, "issue"),
      ),
    )
  }
  let config_values = fixed_npcap_config_values(fixed_npcap_link_config())
  for index, expected in config_values {
    fixed_npcap_expect_field(
      fields,
      cursor,
      "config-" + index.to_string(),
      expected,
    )
  }
  let observation = match
    fixed_npcap_take_field(fields, cursor, "observation") {
    "none" => None
    "some" => {
      let npf_interface_name = fixed_npcap_take_field(
        fields, cursor, "npf-name",
      )
      let interface_guid = fixed_npcap_take_field(fields, cursor, "guid")
      let interface_luid = fixed_npcap_take_field(fields, cursor, "luid")
      let interface_index = fixed_npcap_parse_int(
        fixed_npcap_take_field(fields, cursor, "index"),
        "index",
      )
      let current_mac = fixed_npcap_take_field(fields, cursor, "current-mac")
      let permanent_mac = fixed_npcap_take_field(
        fields, cursor, "permanent-mac",
      )
      let interface_type = fixed_npcap_parse_int(
        fixed_npcap_take_field(fields, cursor, "interface-type"),
        "interface-type",
      )
      let physical_medium = fixed_npcap_parse_int(
        fixed_npcap_take_field(fields, cursor, "physical-medium"),
        "physical-medium",
      )
      let media_connect_state = fixed_npcap_parse_int(
        fixed_npcap_take_field(fields, cursor, "connect-state"),
        "connect-state",
      )
      let link_up = fixed_npcap_parse_bool(
        fixed_npcap_take_field(fields, cursor, "link-up"),
        "link-up",
      )
      let transmit_speed_bps = fixed_npcap_parse_int64(
        fixed_npcap_take_field(fields, cursor, "tx-speed"),
        "tx-speed",
      )
      let receive_speed_bps = fixed_npcap_parse_int64(
        fixed_npcap_take_field(fields, cursor, "rx-speed"),
        "rx-speed",
      )
      fixed_npcap_expect_field(
        fields,
        cursor,
        "observed-wpcap-path",
        loader.wpcap_path(),
      )
      fixed_npcap_expect_field(
        fields,
        cursor,
        "observed-wpcap-digest",
        loader.wpcap_sha256(),
      )
      fixed_npcap_expect_field(
        fields,
        cursor,
        "observed-packet-path",
        loader.packet_path(),
      )
      fixed_npcap_expect_field(
        fields,
        cursor,
        "observed-packet-digest",
        loader.packet_sha256(),
      )
      Some(
        @native.NativeNpcapInterfaceObservation::new(
          npf_interface_name~,
          interface_guid~,
          interface_luid~,
          interface_index~,
          current_mac~,
          permanent_mac~,
          interface_type~,
          physical_medium~,
          media_connect_state~,
          link_up~,
          transmit_speed_bps~,
          receive_speed_bps~,
          loader,
        ) catch {
          error =>
            raise InvalidFixedNpcapTarget(
              "preflight observation: \{Repr(error)}",
            )
        },
      )
    }
    _ => raise InvalidFixedNpcapTarget("invalid observation marker")
  }
  if cursor.value != fields.length() {
    raise InvalidFixedNpcapTarget("preflight canonical has trailing fields")
  }
  let reopened = fixed_npcap_preflight_from_observation(
    observed_at_ns~,
    loader_verified~,
    interface_listed~,
    interface_count~,
    listing_digest~,
    observation~,
    dumpcap_verified~,
    tshark_verified~,
  ).artifact()
  if reopened.canonical_bytes() != canonical_bytes ||
    reopened.status().label() != encoded_status ||
    reopened.issues() != encoded_issues {
    raise InvalidFixedNpcapTarget("preflight canonical closure mismatch")
  }
  reopened
}
