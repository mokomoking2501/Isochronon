///|
/// MoonBit policy tests for TShark field-output oracles.
///
/// This package owns the text oracle that used to live inside
/// `check-native-pcap-tshark.ps1`: parsing `frame.number|frame.len|eth.type`,
/// packet-count policy, frame-byte accounting, EtherType matching, and the
/// checker stdout summary oracle. It does not locate or execute TShark, read
/// pcap files, hash files, or prove live I/O.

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
pub(all) struct TSharkCheckerStdoutPolicyReport {
  schema : String
  summary_line_count : Int
  pass_marker_count : Int
  frame_count : Int
  total_frame_bytes : Int
  ether_type_matches : Int
  required_ether_type : Int
  pcap_sha256 : String
  fields_sha256 : String
  summary_shape_failure_count : Int
  fields_report_mismatch_count : Int
  hash_fact_mismatch_count : Int
  pass_marker_failure_count : Int
  replaces_tshark_execution : Bool
  replaces_file_sha256 : Bool
  replaces_pcap_file_read : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct PcapTSharkOraclePolicyReport {
  schema : String
  pcap_schema : String
  fields_schema : String
  checker_schema : String
  pcap_packet_count : Int
  tshark_frame_count : Int
  pcap_captured_bytes : Int
  pcap_original_bytes : Int
  tshark_total_frame_bytes : Int
  pcap_ether_type_matches : Int
  tshark_ether_type_matches : Int
  required_ether_type : Int
  pcap_policy_failure_count : Int
  fields_policy_failure_count : Int
  checker_stdout_policy_failure_count : Int
  count_alignment_failure_count : Int
  byte_alignment_failure_count : Int
  ether_type_alignment_failure_count : Int
  replaces_pcap_file_read : Bool
  replaces_tshark_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn tshark_fields_default_requirement() -> TSharkFieldsRequirement {
  { min_packets: 1, required_ether_type: -1, allow_empty: false }
}

///|
pub fn pcap_tshark_oracle_policy_schema() -> String {
  "lockwire.pcap-tshark-oracle-policy.v1"
}

///|
pub fn tshark_checker_stdout_policy_schema() -> String {
  "lockwire.tshark-checker-stdout-policy.v1"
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
pub fn tshark_checker_stdout_policy_report(
  stdout : String,
  fields_report : TSharkFieldsPolicyReport,
  expected_pcap_sha256? : String = "",
  expected_fields_sha256? : String = "",
) -> TSharkCheckerStdoutPolicyReport {
  let summary = parse_tshark_checker_stdout(stdout)
  {
    schema: tshark_checker_stdout_policy_schema(),
    summary_line_count: summary.summary_line_count,
    pass_marker_count: summary.pass_marker_count,
    frame_count: summary.frame_count,
    total_frame_bytes: summary.total_frame_bytes,
    ether_type_matches: summary.ether_type_matches,
    required_ether_type: summary.required_ether_type,
    pcap_sha256: summary.pcap_sha256,
    fields_sha256: summary.fields_sha256,
    summary_shape_failure_count: summary.summary_shape_failure_count,
    fields_report_mismatch_count: count_fields_report_mismatches(
      summary, fields_report,
    ),
    hash_fact_mismatch_count: count_hash_fact_mismatches(
      summary, expected_pcap_sha256, expected_fields_sha256,
    ),
    pass_marker_failure_count: bool_count(summary.pass_marker_count != 1),
    replaces_tshark_execution: false,
    replaces_file_sha256: false,
    replaces_pcap_file_read: false,
    live_io_evidence: false,
  }
}

///|
pub fn pcap_tshark_oracle_policy_report(
  pcap_report : @pcap.PcapArtifactPolicyReport,
  fields_report : TSharkFieldsPolicyReport,
  checker_report : TSharkCheckerStdoutPolicyReport,
) -> PcapTSharkOraclePolicyReport {
  {
    schema: pcap_tshark_oracle_policy_schema(),
    pcap_schema: pcap_report.schema,
    fields_schema: fields_report.schema,
    checker_schema: checker_report.schema,
    pcap_packet_count: pcap_report.packet_count,
    tshark_frame_count: fields_report.frame_count,
    pcap_captured_bytes: pcap_report.captured_bytes,
    pcap_original_bytes: pcap_report.original_bytes,
    tshark_total_frame_bytes: fields_report.total_frame_bytes,
    pcap_ether_type_matches: pcap_report.ether_type_matches,
    tshark_ether_type_matches: fields_report.ether_type_matches,
    required_ether_type: fields_report.required_ether_type,
    pcap_policy_failure_count: bool_count(!pcap_report.passes()),
    fields_policy_failure_count: bool_count(!fields_report.passes()),
    checker_stdout_policy_failure_count: bool_count(!checker_report.passes()),
    count_alignment_failure_count: bool_count(
      pcap_report.packet_count != fields_report.frame_count,
    ),
    byte_alignment_failure_count: bool_count(
      pcap_report.original_bytes != fields_report.total_frame_bytes,
    ),
    ether_type_alignment_failure_count: count_pcap_tshark_ether_type_alignment_failures(
      pcap_report, fields_report, checker_report,
    ),
    replaces_pcap_file_read: false,
    replaces_tshark_execution: false,
    replaces_file_sha256: false,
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
pub fn PcapTSharkOraclePolicyReport::passes(
  self : PcapTSharkOraclePolicyReport,
) -> Bool {
  self.schema == pcap_tshark_oracle_policy_schema() &&
  self.pcap_schema == @pcap.pcap_artifact_policy_schema() &&
  self.fields_schema == tshark_fields_policy_schema() &&
  self.checker_schema == tshark_checker_stdout_policy_schema() &&
  self.pcap_policy_failure_count == 0 &&
  self.fields_policy_failure_count == 0 &&
  self.checker_stdout_policy_failure_count == 0 &&
  self.count_alignment_failure_count == 0 &&
  self.byte_alignment_failure_count == 0 &&
  self.ether_type_alignment_failure_count == 0 &&
  !self.replaces_pcap_file_read &&
  !self.replaces_tshark_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn TSharkCheckerStdoutPolicyReport::passes(
  self : TSharkCheckerStdoutPolicyReport,
) -> Bool {
  self.schema == tshark_checker_stdout_policy_schema() &&
  self.summary_shape_failure_count == 0 &&
  self.fields_report_mismatch_count == 0 &&
  self.hash_fact_mismatch_count == 0 &&
  self.pass_marker_failure_count == 0 &&
  !self.replaces_tshark_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_pcap_file_read &&
  !self.live_io_evidence
}

///|
fn count_pcap_tshark_ether_type_alignment_failures(
  pcap_report : @pcap.PcapArtifactPolicyReport,
  fields_report : TSharkFieldsPolicyReport,
  checker_report : TSharkCheckerStdoutPolicyReport,
) -> Int {
  let mut count = 0
  if fields_report.required_ether_type != checker_report.required_ether_type {
    count += 1
  }
  if fields_report.required_ether_type >= 0 &&
    pcap_report.ether_type_matches != fields_report.ether_type_matches {
    count += 1
  }
  if fields_report.required_ether_type >= 0 &&
    fields_report.ether_type_matches != checker_report.ether_type_matches {
    count += 1
  }
  count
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
priv struct TSharkCheckerStdoutParseState {
  summary_line_count : Int
  pass_marker_count : Int
  frame_count : Int
  total_frame_bytes : Int
  ether_type_matches : Int
  required_ether_type : Int
  pcap_sha256 : String
  fields_sha256 : String
  summary_shape_failure_count : Int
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
fn parse_tshark_checker_stdout(
  stdout : String,
) -> TSharkCheckerStdoutParseState {
  let mut summary_line_count = 0
  let mut pass_marker_count = 0
  let mut frame_count = -1
  let mut total_frame_bytes = -1
  let mut ether_type_matches = -1
  let mut required_ether_type = -1
  let mut pcap_sha256 = ""
  let mut fields_sha256 = ""
  let mut shape_failures = 0
  for raw_line in stdout.split("\n") {
    let line = raw_line.trim().to_owned()
    if line.has_prefix("native-pcap-tshark-check ") {
      summary_line_count += 1
      frame_count = summary_int_value(line, "frames")
      total_frame_bytes = summary_int_value(line, "frame_bytes")
      ether_type_matches = summary_int_value(line, "ether_type_matches")
      required_ether_type = parse_summary_ether_type(
        summary_string_value(line, "required_ether_type"),
      )
      pcap_sha256 = summary_string_value(line, "pcap_sha256")
      fields_sha256 = summary_string_value(line, "fields_sha256")
      shape_failures += bool_count(!line.contains(" path="))
      shape_failures += bool_count(!line.contains(" tshark="))
      shape_failures += bool_count(!line.contains(" version=\""))
    } else if line == "tshark_check=PASS" ||
      line.has_prefix("tshark_check=PASS ") {
      pass_marker_count += 1
    }
  }
  shape_failures += bool_count(summary_line_count != 1)
  shape_failures += bool_count(frame_count < 0)
  shape_failures += bool_count(total_frame_bytes < 0)
  shape_failures += bool_count(pcap_sha256 == "")
  shape_failures += bool_count(fields_sha256 == "")
  {
    summary_line_count,
    pass_marker_count,
    frame_count,
    total_frame_bytes,
    ether_type_matches,
    required_ether_type,
    pcap_sha256,
    fields_sha256,
    summary_shape_failure_count: shape_failures,
  }
}

///|
fn count_fields_report_mismatches(
  summary : TSharkCheckerStdoutParseState,
  fields_report : TSharkFieldsPolicyReport,
) -> Int {
  let mut count = 0
  if !fields_report.passes() {
    count += 1
  }
  if summary.frame_count != fields_report.frame_count {
    count += 1
  }
  if summary.total_frame_bytes != fields_report.total_frame_bytes {
    count += 1
  }
  if summary.required_ether_type != fields_report.required_ether_type {
    count += 1
  }
  if fields_report.required_ether_type >= 0 &&
    summary.ether_type_matches != fields_report.ether_type_matches {
    count += 1
  }
  count
}

///|
fn count_hash_fact_mismatches(
  summary : TSharkCheckerStdoutParseState,
  expected_pcap_sha256 : String,
  expected_fields_sha256 : String,
) -> Int {
  let mut count = 0
  if expected_pcap_sha256 != "" && summary.pcap_sha256 != expected_pcap_sha256 {
    count += 1
  }
  if expected_fields_sha256 != "" &&
    summary.fields_sha256 != expected_fields_sha256 {
    count += 1
  }
  count
}

///|
fn summary_int_value(line : String, key : String) -> Int {
  @string.parse_int(summary_string_value(line, key)[:]) catch {
    _ => -1
  }
}

///|
fn summary_string_value(line : String, key : String) -> String {
  let prefix = key + "="
  for token in line.split(" ") {
    let trimmed = token.trim().to_owned()
    if trimmed.has_prefix(prefix) {
      let value = trimmed[prefix.length():].to_owned()
      return strip_summary_quotes(value)
    }
  }
  ""
}

///|
fn strip_summary_quotes(value : String) -> String {
  if value.length() >= 2 && value[0] == '"' && value[value.length() - 1] == '"' {
    value[1:value.length() - 1].to_owned()
  } else {
    value
  }
}

///|
fn parse_summary_ether_type(text : String) -> Int {
  if text == "" {
    -1
  } else {
    parse_ether_type_text(text)
  }
}

///|
fn parse_positive_int(text : String) -> Int {
  @string.parse_int(text[:]) catch {
    _ => -1
  }
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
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
