///|
/// MoonBit policy tests for TShark field-output oracles.
///
/// This package owns the text oracle that used to live inside
/// `check-native-pcap-tshark.ps1`: parsing `frame.number|frame.len|eth.type`,
/// packet-count policy, frame-byte accounting, and EtherType matching. It does
/// not locate or execute TShark, read pcap files, hash files, or prove live I/O.

///|
pub fn tshark_fields_policy_schema() -> String {
  "lockwire.tshark-fields-policy.v1"
}

///|
pub(all) struct TSharkFieldsRequirement {
  min_packets : Int
  required_ether_type : Int
  allow_empty : Bool
} derive(Eq, Debug)

///|
pub(all) struct TSharkFieldsPolicyReport {
  schema : String
  fields_text_bytes : Int
  line_count : Int
  frame_count : Int
  total_frame_bytes : Int
  ether_type_matches : Int
  min_packets : Int
  required_ether_type : Int
  allow_empty : Bool
  parse_error_count : Int
  requirement_error_count : Int
  replaces_tshark_execution : Bool
  replaces_file_sha256 : Bool
  replaces_pcap_bytes_policy : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn tshark_fields_default_requirement() -> TSharkFieldsRequirement {
  { min_packets: 1, required_ether_type: -1, allow_empty: false }
}

///|
pub fn tshark_fields_ether_type_requirement(
  ether_type : Int,
) -> TSharkFieldsRequirement {
  { min_packets: 1, required_ether_type: ether_type, allow_empty: false }
}

///|
pub fn tshark_fields_policy_report_from_text(
  text : String,
  requirement? : TSharkFieldsRequirement = tshark_fields_default_requirement(),
) -> TSharkFieldsPolicyReport {
  let parse = parse_tshark_fields_text(text, requirement)
  let requirement_errors = count_requirement_errors(parse, requirement)
  {
    schema: tshark_fields_policy_schema(),
    fields_text_bytes: text.length(),
    line_count: parse.line_count,
    frame_count: parse.frame_count,
    total_frame_bytes: parse.total_frame_bytes,
    ether_type_matches: parse.ether_type_matches,
    min_packets: requirement.min_packets,
    required_ether_type: requirement.required_ether_type,
    allow_empty: requirement.allow_empty,
    parse_error_count: parse.parse_error_count,
    requirement_error_count: requirement_errors,
    replaces_tshark_execution: false,
    replaces_file_sha256: false,
    replaces_pcap_bytes_policy: false,
    live_io_evidence: false,
  }
}

///|
pub fn TSharkFieldsPolicyReport::passes(
  self : TSharkFieldsPolicyReport,
) -> Bool {
  self.schema == tshark_fields_policy_schema() &&
  self.parse_error_count == 0 &&
  self.requirement_error_count == 0 &&
  !self.replaces_tshark_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_pcap_bytes_policy &&
  !self.live_io_evidence
}

///|
priv struct TSharkFieldsParseState {
  line_count : Int
  frame_count : Int
  total_frame_bytes : Int
  ether_type_matches : Int
  parse_error_count : Int
}

///|
fn parse_tshark_fields_text(
  text : String,
  requirement : TSharkFieldsRequirement,
) -> TSharkFieldsParseState {
  let mut line_count = 0
  let mut frame_count = 0
  let mut total_frame_bytes = 0
  let mut ether_type_matches = 0
  let mut parse_error_count = 0
  for raw_line in text.split("\n") {
    let line = raw_line.trim().to_owned()
    if line != "" {
      line_count += 1
      let columns = line.split("|").to_array()
      if columns.length() < 2 {
        parse_error_count += 1
      } else {
        let frame_number = parse_positive_int(columns[0].trim().to_owned())
        let frame_len = parse_positive_int(columns[1].trim().to_owned())
        if frame_number <= 0 || frame_len <= 0 {
          parse_error_count += 1
        } else {
          frame_count += 1
          total_frame_bytes += frame_len
          if requirement.required_ether_type >= 0 {
            if columns.length() >= 3 {
              let observed = parse_ether_type_text(columns[2].trim().to_owned())
              if observed < 0 {
                parse_error_count += 1
              } else if observed == requirement.required_ether_type {
                ether_type_matches += 1
              }
            }
          }
        }
      }
    }
  }
  {
    line_count,
    frame_count,
    total_frame_bytes,
    ether_type_matches,
    parse_error_count,
  }
}

///|
fn count_requirement_errors(
  parse : TSharkFieldsParseState,
  requirement : TSharkFieldsRequirement,
) -> Int {
  let mut count = 0
  if requirement.min_packets < 0 {
    count += 1
  }
  if requirement.required_ether_type < -1 ||
    requirement.required_ether_type > 0xffff {
    count += 1
  }
  let valid_ether_type_requirement = requirement.required_ether_type >= -1 &&
    requirement.required_ether_type <= 0xffff
  if parse.parse_error_count == 0 && valid_ether_type_requirement {
    if !requirement.allow_empty && parse.frame_count < requirement.min_packets {
      count += 1
    }
    if requirement.required_ether_type >= 0 && parse.ether_type_matches == 0 {
      count += 1
    }
  }
  count
}

///|
fn parse_positive_int(text : String) -> Int {
  @string.parse_int(text[:]) catch {
    _ => -1
  }
}

///|
fn parse_ether_type_text(text : String) -> Int {
  let trimmed = text[:].trim().to_owned()
  if trimmed == "" {
    return -1
  }
  let bytes = @utf8.encode(trimmed)
  if bytes.length() >= 3 &&
    bytes[0].to_int() == b'0'.to_int() &&
    (bytes[1].to_int() == b'x'.to_int() || bytes[1].to_int() == b'X'.to_int()) {
    return parse_hex_digits(bytes, start=2)
  }
  if bytes.length() >= 1 && bytes.length() <= 4 && all_hex_digits(bytes) {
    return parse_hex_digits(bytes, start=0)
  }
  let decimal = @string.parse_int(trimmed[:]) catch { _ => -1 }
  if decimal < 0 || decimal > 0xffff {
    -1
  } else {
    decimal
  }
}

///|
fn parse_hex_digits(bytes : Bytes, start~ : Int) -> Int {
  if start >= bytes.length() {
    return -1
  }
  let mut value = 0
  for index in start..<bytes.length() {
    let digit = hex_digit_value(bytes[index])
    if digit < 0 {
      return -1
    }
    value = value * 16 + digit
    if value > 0xffff {
      return -1
    }
  }
  value
}

///|
fn all_hex_digits(bytes : Bytes) -> Bool {
  for byte in bytes {
    if hex_digit_value(byte) < 0 {
      return false
    }
  }
  true
}

///|
fn hex_digit_value(byte : Byte) -> Int {
  let value = byte.to_int()
  if value >= b'0'.to_int() && value <= b'9'.to_int() {
    value - b'0'.to_int()
  } else if value >= b'a'.to_int() && value <= b'f'.to_int() {
    value - b'a'.to_int() + 10
  } else if value >= b'A'.to_int() && value <= b'F'.to_int() {
    value - b'A'.to_int() + 10
  } else {
    -1
  }
}
