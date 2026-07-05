///|
/// MoonBit policy tests for classic pcap artifacts.
///
/// This package owns file-format correctness that used to live in
/// `check-native-pcap-artifact.ps1`. It validates bytes already collected by
/// an execution wrapper; it does not read paths, hash files, open NICs, or call
/// TShark.

///|
pub fn pcap_artifact_policy_schema() -> String {
  "lockwire.pcap-artifact-policy.v1"
}

///|
pub(all) struct PcapArtifactRequirement {
  min_packets : Int
  expected_link_type : Int
  required_ether_type : Int
  allow_empty : Bool
} derive(Eq, Debug)

///|
pub(all) struct PcapArtifactPolicyReport {
  schema : String
  magic_name : String
  timestamp_unit : String
  little_endian : Bool
  file_bytes : Int
  version_major : Int
  version_minor : Int
  snaplen : Int
  linktype : Int
  packet_count : Int
  captured_bytes : Int
  original_bytes : Int
  ether_type_matches : Int
  header_error_count : Int
  packet_error_count : Int
  requirement_error_count : Int
  replaces_file_sha256 : Bool
  replaces_shell_execution : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn pcap_artifact_default_requirement() -> PcapArtifactRequirement {
  {
    min_packets: 1,
    expected_link_type: 1,
    required_ether_type: -1,
    allow_empty: false,
  }
}

///|
pub fn pcap_artifact_policy_report_from_bytes(
  bytes : Bytes,
  requirement? : PcapArtifactRequirement = pcap_artifact_default_requirement(),
) -> PcapArtifactPolicyReport {
  let file_bytes = bytes.length()
  let magic = parse_pcap_magic(bytes)
  let initial_header_errors = count_initial_header_errors(
    bytes, magic, requirement,
  )
  let version_major = if initial_header_errors == 0 {
    read_u16(bytes, 4, magic.little_endian)
  } else {
    0
  }
  let version_minor = if initial_header_errors == 0 {
    read_u16(bytes, 6, magic.little_endian)
  } else {
    0
  }
  let snaplen = if initial_header_errors == 0 {
    read_u32(bytes, 16, magic.little_endian)
  } else {
    0
  }
  let linktype = if initial_header_errors == 0 {
    read_u32(bytes, 20, magic.little_endian)
  } else {
    0
  }
  let global_header_errors = if initial_header_errors == 0 {
    count_global_header_policy_errors(
      version_major, version_minor, snaplen, linktype, requirement,
    )
  } else {
    0
  }
  let header_error_count = initial_header_errors + global_header_errors
  let packets = if header_error_count == 0 {
    parse_packet_records(bytes, snaplen, magic.little_endian, requirement)
  } else {
    {
      packet_count: 0,
      captured_bytes: 0,
      original_bytes: 0,
      ether_type_matches: 0,
      packet_error_count: 0,
    }
  }
  let requirement_error_count = count_requirement_errors(
    header_error_count,
    packets.packet_error_count,
    packets.packet_count,
    packets.ether_type_matches,
    requirement,
  )
  {
    schema: pcap_artifact_policy_schema(),
    magic_name: magic.magic_name,
    timestamp_unit: magic.timestamp_unit,
    little_endian: magic.little_endian,
    file_bytes,
    version_major,
    version_minor,
    snaplen,
    linktype,
    packet_count: packets.packet_count,
    captured_bytes: packets.captured_bytes,
    original_bytes: packets.original_bytes,
    ether_type_matches: packets.ether_type_matches,
    header_error_count,
    packet_error_count: packets.packet_error_count,
    requirement_error_count,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn PcapArtifactPolicyReport::passes(
  self : PcapArtifactPolicyReport,
) -> Bool {
  self.schema == pcap_artifact_policy_schema() &&
  self.header_error_count == 0 &&
  self.packet_error_count == 0 &&
  self.requirement_error_count == 0 &&
  !self.replaces_file_sha256 &&
  !self.replaces_shell_execution &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
pub fn pcap_artifact_ethernet_requirement(
  ether_type : Int,
) -> PcapArtifactRequirement {
  {
    min_packets: 1,
    expected_link_type: 1,
    required_ether_type: ether_type,
    allow_empty: false,
  }
}

///|
priv struct PcapMagic {
  magic_name : String
  timestamp_unit : String
  little_endian : Bool
  valid : Bool
}

///|
priv struct PcapPacketParseReport {
  packet_count : Int
  captured_bytes : Int
  original_bytes : Int
  ether_type_matches : Int
  packet_error_count : Int
}

///|
fn parse_pcap_magic(bytes : Bytes) -> PcapMagic {
  if bytes.length() < 4 {
    return {
      magic_name: "unknown",
      timestamp_unit: "unknown",
      little_endian: true,
      valid: false,
    }
  }
  let b0 = byte_at(bytes, 0)
  let b1 = byte_at(bytes, 1)
  let b2 = byte_at(bytes, 2)
  let b3 = byte_at(bytes, 3)
  if b0 == 0xd4 && b1 == 0xc3 && b2 == 0xb2 && b3 == 0xa1 {
    {
      magic_name: "classic-pcap-le",
      timestamp_unit: "microsecond",
      little_endian: true,
      valid: true,
    }
  } else if b0 == 0xa1 && b1 == 0xb2 && b2 == 0xc3 && b3 == 0xd4 {
    {
      magic_name: "classic-pcap-be",
      timestamp_unit: "microsecond",
      little_endian: false,
      valid: true,
    }
  } else if b0 == 0x4d && b1 == 0x3c && b2 == 0xb2 && b3 == 0xa1 {
    {
      magic_name: "classic-pcap-ns-le",
      timestamp_unit: "nanosecond",
      little_endian: true,
      valid: true,
    }
  } else if b0 == 0xa1 && b1 == 0xb2 && b2 == 0x3c && b3 == 0x4d {
    {
      magic_name: "classic-pcap-ns-be",
      timestamp_unit: "nanosecond",
      little_endian: false,
      valid: true,
    }
  } else {
    {
      magic_name: "unknown",
      timestamp_unit: "unknown",
      little_endian: true,
      valid: false,
    }
  }
}

///|
fn count_initial_header_errors(
  bytes : Bytes,
  magic : PcapMagic,
  requirement : PcapArtifactRequirement,
) -> Int {
  let mut count = 0
  if requirement.min_packets < 0 {
    count += 1
  }
  if requirement.expected_link_type < -1 {
    count += 1
  }
  if requirement.required_ether_type > 0xffff {
    count += 1
  }
  if bytes.length() < 24 {
    count += 1
  }
  if !magic.valid {
    count += 1
  }
  count
}

///|
fn count_global_header_policy_errors(
  version_major : Int,
  version_minor : Int,
  snaplen : Int,
  linktype : Int,
  requirement : PcapArtifactRequirement,
) -> Int {
  let mut count = 0
  if version_major != 2 || version_minor != 4 {
    count += 1
  }
  if snaplen == 0 {
    count += 1
  }
  if requirement.expected_link_type >= 0 &&
    linktype != requirement.expected_link_type {
    count += 1
  }
  count
}

///|
fn parse_packet_records(
  bytes : Bytes,
  snaplen : Int,
  little_endian : Bool,
  requirement : PcapArtifactRequirement,
) -> PcapPacketParseReport {
  let mut offset = 24
  let mut packet_count = 0
  let mut captured_bytes = 0
  let mut original_bytes = 0
  let mut ether_type_matches = 0
  let mut packet_error_count = 0
  while packet_error_count == 0 && offset < bytes.length() {
    if offset + 16 > bytes.length() {
      packet_error_count += 1
      break
    }
    let included_length = read_u32(bytes, offset + 8, little_endian)
    let original_length = read_u32(bytes, offset + 12, little_endian)
    let packet_offset = offset + 16
    let next_offset = packet_offset + included_length
    if included_length > original_length ||
      (snaplen > 0 && included_length > snaplen) ||
      next_offset > bytes.length() {
      packet_error_count += 1
      break
    }
    if requirement.required_ether_type >= 0 && included_length >= 14 {
      let ether_type = (byte_at(bytes, packet_offset + 12) << 8) |
        byte_at(bytes, packet_offset + 13)
      if ether_type == requirement.required_ether_type {
        ether_type_matches += 1
      }
    }
    packet_count += 1
    captured_bytes += included_length
    original_bytes += original_length
    offset = next_offset
  }
  {
    packet_count,
    captured_bytes,
    original_bytes,
    ether_type_matches,
    packet_error_count,
  }
}

///|
fn count_requirement_errors(
  header_error_count : Int,
  packet_error_count : Int,
  packet_count : Int,
  ether_type_matches : Int,
  requirement : PcapArtifactRequirement,
) -> Int {
  if header_error_count != 0 || packet_error_count != 0 {
    return 0
  }
  let mut count = 0
  if !requirement.allow_empty && packet_count < requirement.min_packets {
    count += 1
  }
  if requirement.required_ether_type >= 0 && ether_type_matches == 0 {
    count += 1
  }
  count
}

///|
fn read_u16(bytes : Bytes, offset : Int, little_endian : Bool) -> Int {
  if little_endian {
    byte_at(bytes, offset) | (byte_at(bytes, offset + 1) << 8)
  } else {
    (byte_at(bytes, offset) << 8) | byte_at(bytes, offset + 1)
  }
}

///|
fn read_u32(bytes : Bytes, offset : Int, little_endian : Bool) -> Int {
  if little_endian {
    byte_at(bytes, offset) |
    (byte_at(bytes, offset + 1) << 8) |
    (byte_at(bytes, offset + 2) << 16) |
    (byte_at(bytes, offset + 3) << 24)
  } else {
    (byte_at(bytes, offset) << 24) |
    (byte_at(bytes, offset + 1) << 16) |
    (byte_at(bytes, offset + 2) << 8) |
    byte_at(bytes, offset + 3)
  }
}

///|
fn byte_at(bytes : Bytes, offset : Int) -> Int {
  bytes[offset].to_int()
}
