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
test "tshark fields policy accepts decimal ethertype outside hex-short form" {
  let report = tshark_fields_policy_report_from_text(
    "1|60|35000\n",
    requirement=tshark_fields_ether_type_requirement(35000),
  )
  assert_true(report.passes())
  assert_eq(report.ether_type_matches, 1)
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
