///|
pub let ar7v_target_identity : String = "windows-npcap.i226v-2"

///|
pub let ar7v_verifier_id : String = "verifier.moonecat.windows-npcap.v1"

///|
pub let ar7m7_safeop_verifier_id : String = "moonecat.safeop.verifier.v1"

///|
pub let ar7v_link_scope_operation : String = "lockwire.windows-npcap.link-io"

///|
pub let ar7v_identity_scope_operation : String = "moonecat.inspect-bus-identity"

///|
pub let ar7v_cas_root : String = "C:\\Users\\afate\\Repos\\Isochronon\\_build\\ar7v\\cas"

///|
pub let ar7v_verifier_path : String = "C:\\Users\\afate\\Repos\\Isochronon\\_build\\ar7v\\isochronon-ar7v-verifier.exe"

///|
/// Exact end-to-end deadline for the SafeOp verification operation. It covers
/// bounded PDO startup download/readback plus the fixed cyclic observation and
/// cleanup; the independent verifier has its own process deadline.
pub let ar7m7_safeop_run_deadline_ns : Int64 = 30_000_000_000L

///|
/// The one-time permit remains valid long enough to be consumed after bounded
/// admission/capture setup, but selection is frozen before the run starts.
pub let ar7m7_safeop_permit_ttl_ns : Int64 = 35_000_000_000L

///|
/// Exact pre-run resource bounds for the fixed SafeOp composition. These are
/// transport/evidence capacities, not EtherCAT protocol semantics.
pub let ar7m7_safeop_max_trace_events : Int = 32_768

///|
pub let ar7m7_safeop_max_frames : Int = 8192

///|
pub let ar7m7_safeop_max_evidence_events : Int = 12_288

///|
pub let ar7v_verifier_key_id : String = "ar7v-device-verifier-2026"

///|
pub let ar7m7_safeop_environment_schema_id : String = "isochronon.ar7m7.windows-npcap-safeop-environment.v1"

///|
pub fn ar7v_raw_sha256_hex(value : Bytes) -> String {
  let output = StringBuilder::new()
  for byte in @crypto.sha256(value) {
    output.write_string(byte.to_hex())
  }
  output.to_string()
}

///|
pub struct Ar7vEnvironmentEvidence {
  priv target_identity : String
  priv capture_interface : String
  priv interface_guid : String
  priv interface_index : Int
  priv current_mac : String
  priv permanent_mac : String
  priv link_up : Bool
  priv transmit_speed_bps : Int64
  priv receive_speed_bps : Int64
  priv verifier_sha256 : String
  priv expected_topology_digest : String
  priv expected_policy_digest : String
  priv reobserved_at_ns : Int64
}

///|
pub fn Ar7vEnvironmentEvidence::parse(
  bytes : Bytes,
) -> Ar7vEnvironmentEvidence raise @verification_run.VerificationRunError {
  let fields = ar7v_parse_fields(bytes)
  let interface_index = ar7v_validate_fixed_environment_fields(
    fields,
    expected_count=30,
    expected_schema="isochronon.ar7v.windows-npcap-environment.v1",
  )
  if !ar7v_valid_digest(fields[26]) ||
    !ar7v_valid_digest(fields[27]) ||
    !ar7v_valid_digest(fields[28]) {
    raise @verification_run.InvalidVerificationRequest(
      "AR7V environment evidence does not match the fixed target",
    )
  }
  let reobserved_at_ns = ar7v_parse_environment_utc(fields[29])
  {
    target_identity: fields[1],
    capture_interface: fields[2],
    interface_guid: fields[3],
    interface_index,
    current_mac: fields[6],
    permanent_mac: fields[7],
    link_up: true,
    transmit_speed_bps: 100_000_000L,
    receive_speed_bps: 100_000_000L,
    verifier_sha256: fields[25],
    expected_topology_digest: fields[27],
    expected_policy_digest: fields[28],
    reobserved_at_ns,
  }
}

///|
pub struct Ar7vSafeOpEnvironmentEvidence {
  priv target_identity : String
  priv capture_interface : String
  priv interface_index : Int
  priv current_mac : String
  priv verifier_sha256 : String
  priv composition_digest : String
  priv verification_target_digest : String
  priv identity_policy_digest : String
  priv binding_digest : String
  priv profile_digest : String
  priv operation_policy_digest : String
  priv mapping_digest : String
  priv reobserved_at_ns : Int64
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::parse(
  bytes : Bytes,
) -> Ar7vSafeOpEnvironmentEvidence raise @verification_run.VerificationRunError {
  let fields = ar7v_parse_fields(bytes)
  let interface_index = ar7v_validate_fixed_environment_fields(
    fields,
    expected_count=34,
    expected_schema=ar7m7_safeop_environment_schema_id,
  )
  for index in 26..<33 {
    if !ar7v_valid_digest(fields[index]) {
      raise @verification_run.InvalidVerificationRequest(
        "AR7M7 SafeOp environment digest mismatch",
      )
    }
  }
  {
    target_identity: fields[1],
    capture_interface: fields[2],
    interface_index,
    current_mac: fields[6],
    verifier_sha256: fields[25],
    composition_digest: fields[26],
    verification_target_digest: fields[27],
    identity_policy_digest: fields[28],
    binding_digest: fields[29],
    profile_digest: fields[30],
    operation_policy_digest: fields[31],
    mapping_digest: fields[32],
    reobserved_at_ns: ar7v_parse_environment_utc(fields[33]),
  }
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::target_identity(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.target_identity
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::capture_interface(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.capture_interface
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::interface_index(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> Int {
  self.interface_index
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::current_mac(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.current_mac
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::verifier_sha256(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.verifier_sha256
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::composition_digest(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.composition_digest
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::verification_target_digest(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.verification_target_digest
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::identity_policy_digest(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.identity_policy_digest
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::binding_digest(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.binding_digest
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::profile_digest(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.profile_digest
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::operation_policy_digest(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.operation_policy_digest
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::mapping_digest(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> String {
  self.mapping_digest
}

///|
pub fn Ar7vSafeOpEnvironmentEvidence::reobserved_at_ns(
  self : Ar7vSafeOpEnvironmentEvidence,
) -> Int64 {
  self.reobserved_at_ns
}

///|
pub fn Ar7vEnvironmentEvidence::target_identity(
  self : Ar7vEnvironmentEvidence,
) -> String {
  self.target_identity
}

///|
pub fn Ar7vEnvironmentEvidence::capture_interface(
  self : Ar7vEnvironmentEvidence,
) -> String {
  self.capture_interface
}

///|
pub fn Ar7vEnvironmentEvidence::interface_guid(
  self : Ar7vEnvironmentEvidence,
) -> String {
  self.interface_guid
}

///|
pub fn Ar7vEnvironmentEvidence::interface_index(
  self : Ar7vEnvironmentEvidence,
) -> Int {
  self.interface_index
}

///|
pub fn Ar7vEnvironmentEvidence::current_mac(
  self : Ar7vEnvironmentEvidence,
) -> String {
  self.current_mac
}

///|
pub fn Ar7vEnvironmentEvidence::permanent_mac(
  self : Ar7vEnvironmentEvidence,
) -> String {
  self.permanent_mac
}

///|
pub fn Ar7vEnvironmentEvidence::link_up(self : Ar7vEnvironmentEvidence) -> Bool {
  self.link_up
}

///|
pub fn Ar7vEnvironmentEvidence::transmit_speed_bps(
  self : Ar7vEnvironmentEvidence,
) -> Int64 {
  self.transmit_speed_bps
}

///|
pub fn Ar7vEnvironmentEvidence::receive_speed_bps(
  self : Ar7vEnvironmentEvidence,
) -> Int64 {
  self.receive_speed_bps
}

///|
pub fn Ar7vEnvironmentEvidence::verifier_sha256(
  self : Ar7vEnvironmentEvidence,
) -> String {
  self.verifier_sha256
}

///|
pub fn Ar7vEnvironmentEvidence::expected_topology_digest(
  self : Ar7vEnvironmentEvidence,
) -> String {
  self.expected_topology_digest
}

///|
pub fn Ar7vEnvironmentEvidence::expected_policy_digest(
  self : Ar7vEnvironmentEvidence,
) -> String {
  self.expected_policy_digest
}

///|
pub fn Ar7vEnvironmentEvidence::reobserved_at_ns(
  self : Ar7vEnvironmentEvidence,
) -> Int64 {
  self.reobserved_at_ns
}

///|
fn ar7v_parse_fields(
  bytes : Bytes,
) -> Array[String] raise @verification_run.VerificationRunError {
  if bytes.is_empty() || bytes.length() > 64 * 1024 {
    raise @verification_run.InvalidVerificationRequest("AR7V environment size")
  }
  let fields : Array[String] = []
  let mut cursor = 0
  while cursor < bytes.length() {
    let start = cursor
    let mut length = 0
    while cursor < bytes.length() && bytes[cursor] != b':' {
      let digit = bytes[cursor].to_int() - b'0'.to_int()
      if digit < 0 || digit > 9 || cursor - start >= 6 {
        raise @verification_run.InvalidVerificationRequest("AR7V field length")
      }
      length = length * 10 + digit
      cursor += 1
    }
    if cursor == start ||
      cursor >= bytes.length() ||
      (cursor - start > 1 && bytes[start] == b'0') {
      raise @verification_run.InvalidVerificationRequest(
        "AR7V canonical field length",
      )
    }
    cursor += 1
    if length > bytes.length() - cursor {
      raise @verification_run.InvalidVerificationRequest("AR7V truncated field")
    }
    fields.push(
      @utf8.decode(Bytes::makei(length, index => bytes[cursor + index])) catch {
        _ =>
          raise @verification_run.InvalidVerificationRequest("AR7V field UTF-8")
      },
    )
    cursor += length
  }
  fields
}

///|
fn ar7v_valid_digest(value : String) -> Bool {
  if value.length() != 64 {
    return false
  }
  value.all(char => (char >= '0' && char <= '9') || (char >= 'a' && char <= 'f'))
}

///|
fn ar7v_validate_fixed_environment_fields(
  fields : Array[String],
  expected_count~ : Int,
  expected_schema~ : String,
) -> Int raise @verification_run.VerificationRunError {
  if fields.length() != expected_count {
    raise @verification_run.InvalidVerificationRequest(
      "AR7 environment evidence does not match the fixed target",
    )
  }
  let interface_index = @string.parse_int(fields[5][:]) catch {
    _ =>
      raise @verification_run.InvalidVerificationRequest(
        "AR7 environment interface index",
      )
  }
  if fields[0] != expected_schema ||
    fields[1] != ar7v_target_identity ||
    fields[2] != "\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}" ||
    fields[3] != "{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}" ||
    fields[4] != "1689399716741120" ||
    interface_index <= 0 ||
    interface_index.to_string() != fields[5] ||
    fields[6] != "c8:ff:bf:03:53:af" ||
    fields[7] != "c8:ff:bf:03:53:af" ||
    fields[8] != "6" ||
    fields[9] != "14" ||
    fields[10] != "1" ||
    fields[11] != "true" ||
    fields[12] != "100000000" ||
    fields[13] != "100000000" ||
    fields[14] != "C:\\Windows\\System32\\Npcap\\wpcap.dll" ||
    fields[15] !=
    "cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678" ||
    fields[16] != "C:\\Windows\\System32\\Npcap\\Packet.dll" ||
    fields[17] !=
    "6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb" ||
    fields[18] != "C:\\Program Files\\Wireshark\\dumpcap.exe" ||
    fields[19] != "4.6.3" ||
    fields[20] !=
    "1e5addf93478d0009d15c30c0603cf25cec507d07211f69907e00b54b202ecc5" ||
    fields[21] != "C:\\Program Files\\Wireshark\\tshark.exe" ||
    fields[22] != "4.6.3" ||
    fields[23] !=
    "c578828b63b0c37d9bf56d59351fff86b00aa61d8d54170ca881138f25ac8703" ||
    fields[24] != ar7v_verifier_path ||
    !ar7v_valid_digest(fields[25]) {
    raise @verification_run.InvalidVerificationRequest(
      "AR7 environment evidence does not match the fixed target",
    )
  }
  interface_index
}

///|
fn ar7v_parse_environment_utc(
  value : String,
) -> Int64 raise @verification_run.VerificationRunError {
  let reobserved_at_ns = @string.parse_int64(value[:]) catch {
    _ =>
      raise @verification_run.InvalidVerificationRequest("AR7 environment time")
  }
  if reobserved_at_ns < 1_577_836_800_000_000_000L ||
    reobserved_at_ns.to_string() != value {
    raise @verification_run.InvalidVerificationRequest(
      "AR7 environment UTC time is invalid",
    )
  }
  reobserved_at_ns
}
