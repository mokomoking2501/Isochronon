///|
test "tshark fields policy accepts fields output with required ethertype" {
  let report = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n2|128|0800\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  assert_true(report.passes())
  assert_eq(report.schema, tshark_fields_policy_schema())
  assert_eq(report.line_count, 2)
  assert_eq(report.frame_count, 2)
  assert_eq(report.total_frame_bytes, 192)
  assert_eq(report.ether_type_matches, 1)
  assert_true(!report.replaces_tshark_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_pcap_bytes_policy)
  assert_true(!report.live_io_evidence)
}

///|
test "tshark checker stdout policy accepts summary aligned with fields oracle" {
  let fields = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n2|128|0800\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let report = tshark_checker_stdout_policy_report(
    checker_stdout(),
    fields,
    expected_pcap_sha256="pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  assert_true(report.passes())
  assert_eq(report.schema, tshark_checker_stdout_policy_schema())
  assert_eq(report.summary_line_count, 1)
  assert_eq(report.pass_marker_count, 1)
  assert_eq(report.frame_count, 2)
  assert_eq(report.total_frame_bytes, 192)
  assert_eq(report.ether_type_matches, 1)
  assert_eq(report.required_ether_type, 0x88b5)
  assert_eq(report.pcap_sha256, "pcap-sha")
  assert_eq(report.fields_sha256, "fields-sha")
  assert_true(!report.replaces_tshark_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_pcap_file_read)
  assert_true(!report.live_io_evidence)
}

///|
test "pcap tshark oracle policy accepts aligned pcap fields and checker summary" {
  let pcap = @pcap.pcap_artifact_policy_report_from_bytes(
    classic_pcap_le(ethernet_frame(0x88b5), linktype=1, snaplen=65535),
    requirement=@pcap.pcap_artifact_ethernet_requirement(0x88b5),
  )
  let fields = tshark_fields_policy_report_from_text(
    "1|16|0x88b5\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let checker = tshark_checker_stdout_policy_report(
    checker_stdout_one_frame(),
    fields,
    expected_pcap_sha256="pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  let report = pcap_tshark_oracle_policy_report(pcap, fields, checker)
  assert_true(report.passes())
  assert_eq(report.schema, pcap_tshark_oracle_policy_schema())
  assert_eq(report.pcap_packet_count, 1)
  assert_eq(report.tshark_frame_count, 1)
  assert_eq(report.pcap_captured_bytes, 16)
  assert_eq(report.pcap_original_bytes, 16)
  assert_eq(report.tshark_total_frame_bytes, 16)
  assert_eq(report.pcap_ether_type_matches, 1)
  assert_eq(report.tshark_ether_type_matches, 1)
  assert_eq(report.required_ether_type, 0x88b5)
  assert_true(!report.replaces_pcap_file_read)
  assert_true(!report.replaces_tshark_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "pcap tshark oracle policy rejects pcap packet count drift" {
  let pcap = @pcap.pcap_artifact_policy_report_from_bytes(
    classic_pcap_le(ethernet_frame(0x88b5), linktype=1, snaplen=65535),
    requirement=@pcap.pcap_artifact_ethernet_requirement(0x88b5),
  )
  let fields = tshark_fields_policy_report_from_text(
    "1|16|0x88b5\n2|16|0x88b5\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let checker = tshark_checker_stdout_policy_report(
    checker_stdout_two_short_frames(),
    fields,
    expected_pcap_sha256="pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  let report = pcap_tshark_oracle_policy_report(pcap, fields, checker)
  assert_true(!report.passes())
  assert_eq(report.count_alignment_failure_count, 1)
}

///|
test "pcap tshark oracle policy rejects pcap captured byte drift" {
  let pcap = @pcap.pcap_artifact_policy_report_from_bytes(
    classic_pcap_le(ethernet_frame(0x88b5), linktype=1, snaplen=65535),
    requirement=@pcap.pcap_artifact_ethernet_requirement(0x88b5),
  )
  let fields = tshark_fields_policy_report_from_text(
    "1|18|0x88b5\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let checker = tshark_checker_stdout_policy_report(
    checker_stdout_one_frame_bytes(18),
    fields,
    expected_pcap_sha256="pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  let report = pcap_tshark_oracle_policy_report(pcap, fields, checker)
  assert_true(!report.passes())
  assert_eq(report.byte_alignment_failure_count, 1)
}

///|
test "pcap tshark oracle policy rejects ethertype match drift" {
  let pcap = @pcap.pcap_artifact_policy_report_from_bytes(
    classic_pcap_le(ethernet_frame(0x0800), linktype=1, snaplen=65535),
    requirement=@pcap.pcap_artifact_default_requirement(),
  )
  let fields = tshark_fields_policy_report_from_text(
    "1|16|0x88b5\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let checker = tshark_checker_stdout_policy_report(
    checker_stdout_one_frame(),
    fields,
    expected_pcap_sha256="pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  let report = pcap_tshark_oracle_policy_report(pcap, fields, checker)
  assert_true(!report.passes())
  assert_eq(report.ether_type_alignment_failure_count, 1)
}

///|
test "pcap tshark oracle policy preserves child checker failure" {
  let pcap = @pcap.pcap_artifact_policy_report_from_bytes(
    classic_pcap_le(ethernet_frame(0x88b5), linktype=1, snaplen=65535),
    requirement=@pcap.pcap_artifact_ethernet_requirement(0x88b5),
  )
  let fields = tshark_fields_policy_report_from_text(
    "1|16|0x88b5\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let checker = tshark_checker_stdout_policy_report(
    checker_stdout_one_frame().replace(
      old="tshark_check=PASS path=sample.pcap",
      new="",
    ),
    fields,
    expected_pcap_sha256="pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  let report = pcap_tshark_oracle_policy_report(pcap, fields, checker)
  assert_true(!report.passes())
  assert_eq(report.checker_stdout_policy_failure_count, 1)
}

///|
test "tshark checker stdout policy rejects missing pass marker" {
  let fields = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n2|128|0800\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let report = tshark_checker_stdout_policy_report(
    checker_stdout().replace(old="tshark_check=PASS path=sample.pcap", new=""),
    fields,
    expected_pcap_sha256="pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  assert_true(!report.passes())
  assert_eq(report.pass_marker_count, 0)
  assert_eq(report.pass_marker_failure_count, 1)
}

///|
test "tshark checker stdout policy rejects pass marker prefix drift" {
  let fields = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n2|128|0800\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let report = tshark_checker_stdout_policy_report(
    checker_stdout().replace(
      old="tshark_check=PASS path=sample.pcap",
      new="tshark_check=PASS_BAD path=sample.pcap",
    ),
    fields,
    expected_pcap_sha256="pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  assert_true(!report.passes())
  assert_eq(report.pass_marker_count, 0)
  assert_eq(report.pass_marker_failure_count, 1)
}

///|
test "tshark checker stdout policy rejects hash fact drift" {
  let fields = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n2|128|0800\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let report = tshark_checker_stdout_policy_report(
    checker_stdout(),
    fields,
    expected_pcap_sha256="stale-pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  assert_true(!report.passes())
  assert_eq(report.hash_fact_mismatch_count, 1)
}

///|
test "tshark checker stdout policy rejects frame count drift from fields oracle" {
  let fields = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let report = tshark_checker_stdout_policy_report(
    checker_stdout(),
    fields,
    expected_pcap_sha256="pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  assert_true(!report.passes())
  assert_true(report.fields_report_mismatch_count > 0)
}

///|
test "tshark checker stdout policy rejects malformed summary" {
  let fields = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n2|128|0800\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  let report = tshark_checker_stdout_policy_report(
    checker_stdout().replace(old=" frames=2", new=" frames=abc"),
    fields,
    expected_pcap_sha256="pcap-sha",
    expected_fields_sha256="fields-sha",
  )
  assert_true(!report.passes())
  assert_true(report.summary_shape_failure_count > 0)
}

///|
test "tshark fields policy accepts decimal ethertype outside hex-short form" {
  let report = tshark_fields_policy_report_from_text(
    "1|60|35000\n",
    requirement=tshark_fields_ether_type_requirement(35000),
  )
  assert_true(report.passes())
  assert_eq(report.ether_type_matches, 1)
}

///|
fn checker_stdout() -> String {
  "native-pcap-tshark-check path=sample.pcap tshark=C:/Wireshark/tshark.exe version=\"TShark 4.2\" frames=2 frame_bytes=192 pcap_sha256=pcap-sha fields_sha256=fields-sha required_ether_type=0x88b5 ether_type_matches=1\n" +
  "tshark_check=PASS path=sample.pcap\n"
}

///|
fn checker_stdout_one_frame() -> String {
  checker_stdout_one_frame_bytes(16)
}

///|
fn checker_stdout_one_frame_bytes(frame_bytes : Int) -> String {
  "native-pcap-tshark-check path=sample.pcap tshark=C:/Wireshark/tshark.exe version=\"TShark 4.2\" frames=1 frame_bytes=\{frame_bytes} pcap_sha256=pcap-sha fields_sha256=fields-sha required_ether_type=0x88b5 ether_type_matches=1\n" +
  "tshark_check=PASS path=sample.pcap\n"
}

///|
fn checker_stdout_two_short_frames() -> String {
  "native-pcap-tshark-check path=sample.pcap tshark=C:/Wireshark/tshark.exe version=\"TShark 4.2\" frames=2 frame_bytes=32 pcap_sha256=pcap-sha fields_sha256=fields-sha required_ether_type=0x88b5 ether_type_matches=2\n" +
  "tshark_check=PASS path=sample.pcap\n"
}

///|
test "tshark fields policy rejects missing required ethertype" {
  let report = tshark_fields_policy_report_from_text(
    "1|64|0x0800\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  assert_true(!report.passes())
  assert_eq(report.ether_type_matches, 0)
  assert_eq(report.requirement_error_count, 1)
}

///|
fn classic_pcap_le(frame : Bytes, linktype~ : Int, snaplen~ : Int) -> Bytes {
  let bytes : Array[Byte] = []
  push_u32_le(bytes, 0xa1b2c3d4)
  push_u16_le(bytes, 2)
  push_u16_le(bytes, 4)
  push_u32_le(bytes, 0)
  push_u32_le(bytes, 0)
  push_u32_le(bytes, snaplen)
  push_u32_le(bytes, linktype)
  push_u32_le(bytes, 1)
  push_u32_le(bytes, 250)
  push_u32_le(bytes, frame.length())
  push_u32_le(bytes, frame.length())
  for byte in frame {
    bytes.push(byte)
  }
  Bytes::from_array(bytes)
}

///|
fn ethernet_frame(ether_type : Int) -> Bytes {
  let bytes : Array[Byte] = [
    0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0x02, 0x00, 0x00, 0x00, 0x00, 0x01,
  ]
  bytes.push(((ether_type >> 8) & 0xff).to_byte())
  bytes.push((ether_type & 0xff).to_byte())
  bytes.push(0x4c)
  bytes.push(0x57)
  Bytes::from_array(bytes)
}

///|
fn push_u16_le(bytes : Array[Byte], value : Int) -> Unit {
  bytes.push((value & 0xff).to_byte())
  bytes.push(((value >> 8) & 0xff).to_byte())
}

///|
fn push_u32_le(bytes : Array[Byte], value : Int) -> Unit {
  bytes.push((value & 0xff).to_byte())
  bytes.push(((value >> 8) & 0xff).to_byte())
  bytes.push(((value >> 16) & 0xff).to_byte())
  bytes.push(((value >> 24) & 0xff).to_byte())
}

///|
test "tshark fields policy rejects malformed field line" {
  let report = tshark_fields_policy_report_from_text("1\n")
  assert_true(!report.passes())
  assert_eq(report.parse_error_count, 1)
}

///|
test "tshark fields policy rejects invalid frame length" {
  let report = tshark_fields_policy_report_from_text("1|abc|0x88b5\n")
  assert_true(!report.passes())
  assert_eq(report.parse_error_count, 1)
}

///|
test "tshark fields policy rejects invalid ether type text" {
  let report = tshark_fields_policy_report_from_text(
    "1|64|not-hex\n",
    requirement=tshark_fields_ether_type_requirement(0x88b5),
  )
  assert_true(!report.passes())
  assert_eq(report.parse_error_count, 1)
}

///|
test "tshark fields policy rejects packet count below minimum" {
  let requirement : TSharkFieldsRequirement = {
    min_packets: 2,
    required_ether_type: -1,
    allow_empty: false,
  }
  let report = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n",
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.frame_count, 1)
  assert_eq(report.requirement_error_count, 1)
}

///|
test "tshark fields policy rejects negative min packet requirement" {
  let requirement : TSharkFieldsRequirement = {
    min_packets: -1,
    required_ether_type: -1,
    allow_empty: false,
  }
  let report = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n",
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.frame_count, 1)
  assert_eq(report.requirement_error_count, 1)
}

///|
test "tshark fields policy accepts empty output only when allowed" {
  let requirement : TSharkFieldsRequirement = {
    min_packets: 0,
    required_ether_type: -1,
    allow_empty: true,
  }
  let report = tshark_fields_policy_report_from_text("", requirement~)
  assert_true(report.passes())
  assert_eq(report.frame_count, 0)
}

///|
test "tshark fields policy rejects ethertype requirement below sentinel" {
  let requirement : TSharkFieldsRequirement = {
    min_packets: 1,
    required_ether_type: -2,
    allow_empty: false,
  }
  let report = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n",
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.requirement_error_count, 1)
}

///|
test "tshark fields policy rejects ethertype requirement outside u16" {
  let requirement : TSharkFieldsRequirement = {
    min_packets: 1,
    required_ether_type: 0x10000,
    allow_empty: false,
  }
  let report = tshark_fields_policy_report_from_text(
    "1|64|0x88b5\n",
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.requirement_error_count, 1)
}
