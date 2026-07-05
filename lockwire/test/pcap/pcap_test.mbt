///|
test "pcap artifact policy accepts classic little endian ethernet packet" {
  let frame = ethernet_frame(0x88b5)
  let pcap = classic_pcap_le(frame, linktype=1, snaplen=65535)
  let report = pcap_artifact_policy_report_from_bytes(
    pcap,
    requirement=pcap_artifact_ethernet_requirement(0x88b5),
  )
  assert_true(report.passes())
  assert_eq(report.magic_name, "classic-pcap-le")
  assert_eq(report.timestamp_unit, "microsecond")
  assert_eq(report.version_major, 2)
  assert_eq(report.version_minor, 4)
  assert_eq(report.linktype, 1)
  assert_eq(report.packet_count, 1)
  assert_eq(report.captured_bytes, frame.length())
  assert_eq(report.original_bytes, frame.length())
  assert_eq(report.ether_type_matches, 1)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "pcap artifact policy rejects missing required ethertype" {
  let pcap = classic_pcap_le(ethernet_frame(0x0800), linktype=1, snaplen=65535)
  let report = pcap_artifact_policy_report_from_bytes(
    pcap,
    requirement=pcap_artifact_ethernet_requirement(0x88b5),
  )
  assert_true(!report.passes())
  assert_eq(report.packet_count, 1)
  assert_eq(report.ether_type_matches, 0)
  assert_eq(report.requirement_error_count, 1)
}

///|
test "pcap artifact policy rejects truncated packet payload" {
  let pcap = classic_pcap_le(ethernet_frame(0x88b5), linktype=1, snaplen=65535)
  let truncated = pcap.view(end=pcap.length() - 2).to_owned()
  let report = pcap_artifact_policy_report_from_bytes(
    truncated,
    requirement=pcap_artifact_ethernet_requirement(0x88b5),
  )
  assert_true(!report.passes())
  assert_eq(report.packet_error_count, 1)
}

///|
test "pcap artifact policy rejects linktype mismatch" {
  let pcap = classic_pcap_le(
    ethernet_frame(0x88b5),
    linktype=147,
    snaplen=65535,
  )
  let report = pcap_artifact_policy_report_from_bytes(
    pcap,
    requirement=pcap_artifact_default_requirement(),
  )
  assert_true(!report.passes())
  assert_eq(report.linktype, 147)
  assert_eq(report.header_error_count, 1)
}

///|
test "pcap artifact policy rejects negative min packet requirement" {
  let pcap = classic_pcap_le(ethernet_frame(0x88b5), linktype=1, snaplen=65535)
  let requirement : PcapArtifactRequirement = {
    min_packets: -1,
    expected_link_type: 1,
    required_ether_type: -1,
    allow_empty: false,
  }
  let report = pcap_artifact_policy_report_from_bytes(pcap, requirement~)
  assert_true(!report.passes())
  assert_eq(report.header_error_count, 1)
  assert_eq(report.packet_count, 0)
}

///|
test "pcap artifact policy rejects expected link type below sentinel" {
  let pcap = classic_pcap_le(ethernet_frame(0x88b5), linktype=1, snaplen=65535)
  let requirement : PcapArtifactRequirement = {
    min_packets: 1,
    expected_link_type: -2,
    required_ether_type: -1,
    allow_empty: false,
  }
  let report = pcap_artifact_policy_report_from_bytes(pcap, requirement~)
  assert_true(!report.passes())
  assert_eq(report.header_error_count, 1)
  assert_eq(report.packet_count, 0)
}

///|
test "pcap artifact policy rejects ethertype outside u16 range" {
  let pcap = classic_pcap_le(ethernet_frame(0x88b5), linktype=1, snaplen=65535)
  let report = pcap_artifact_policy_report_from_bytes(
    pcap,
    requirement=pcap_artifact_ethernet_requirement(0x10000),
  )
  assert_true(!report.passes())
  assert_eq(report.header_error_count, 1)
  assert_eq(report.packet_count, 0)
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
