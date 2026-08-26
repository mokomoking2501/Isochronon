///|
priv enum MoonEcatFullRunVerifierDeploymentDomain {
  MoonEcatFullRunVerifierDeploymentContent
}

///|
impl @isocontent.ContentDomain for MoonEcatFullRunVerifierDeploymentDomain with fn separator(
  _,
) {
  "isochronon.moonecat-full-run-verifier-deployment"
}

///|
/// Immutable deployment truth frozen into every guarded full-run bundle. The
/// executable path is never searched and the signing public key is evidence,
/// not authority to execute the run.
pub struct MoonEcatFullRunVerifierDeployment {
  priv verifier_id : String
  priv tool : @pcapng.HostToolIdentity
  priv tshark : @pcapng.HostToolIdentity
  priv key_id : String
  priv public_key : Bytes
  priv assurance_plan_digest : String
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
/// Exact protocol projection consumed by the independent full-run verifier.
/// Lockwire remains unaware of all EtherCAT dissector field names.
pub fn moonecat_full_run_tshark_fields() -> Array[String] {
  [
    "frame.number", "frame.interface_id", "frame.cap_len", "frame.len", "frame.time_epoch",
    "eth.dst", "eth.src", "eth.type", "ecat.cmd", "ecat.idx", "ecat.adp", "ecat.ado",
    "ecat.lad", "ecat.subframe.length", "ecat.data", "ecat.cnt", "ecat_mailbox.type",
    "ecat_mailbox.coe.type", "ecat_mailbox.coe.sdoidx", "ecat_mailbox.coe.sdosub",
    "ecat.reg.alstatus.status",
  ]
}

///|
pub fn MoonEcatFullRunVerifierDeployment::new(
  tool : @pcapng.HostToolIdentity,
  tshark : @pcapng.HostToolIdentity,
  public_key~ : Bytes,
) -> MoonEcatFullRunVerifierDeployment raise MoonEcatFullRunGuardError {
  if tool.kind() != IndependentVerifierTool ||
    tshark.kind() != TsharkTool ||
    public_key.length() != 32 {
    raise InvalidMoonEcatFullRunGuard(
      "full-run verifier deployment tool or key is invalid",
    )
  }
  let plan = moonecat_full_run_live_assurance_plan() catch {
    error =>
      raise InvalidMoonEcatFullRunGuard(
        "full-run verifier assurance plan: \{Repr(error)}",
      )
  }
  let verifier_id = moonecat_full_run_verifier_id
  let key_id = @ar7v_contract.ar7v_verifier_key_id
  let key = Bytes::from_array(public_key.to_array())
  let builder = StringBuilder()
  for
    field in [
      "isochronon.moonecat-full-run-verifier-deployment.v1",
      verifier_id,
      tool.kind().label(),
      tool.absolute_path(),
      tool.version(),
      tool.sha256(),
      tool.digest_hex(),
      tshark.kind().label(),
      tshark.absolute_path(),
      tshark.version(),
      tshark.sha256(),
      tshark.digest_hex(),
      key_id,
      moonecat_full_run_verifier_hex(key),
      moonecat_full_run_guard_raw_sha256(key),
      plan.digest_hex(),
      plan.entries().length().to_string(),
    ] {
    write_moonecat_composition_field(builder, field)
  }
  for entry in plan.entries() {
    write_moonecat_composition_field(builder, entry.owner().label())
    write_moonecat_composition_field(builder, entry.owner_package_id())
    write_moonecat_composition_field(builder, entry.track().label())
    write_moonecat_composition_field(builder, entry.operation())
  }
  let tshark_fields = moonecat_full_run_tshark_fields()
  write_moonecat_composition_field(builder, tshark_fields.length().to_string())
  for field in tshark_fields {
    write_moonecat_composition_field(builder, field)
  }
  let canonical = @isocontent.CanonicalBytes::new(
    MoonEcatFullRunVerifierDeploymentContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunGuard(
        "full-run verifier deployment content: \{Repr(error)}",
      )
  }
  {
    verifier_id,
    tool,
    tshark,
    key_id,
    public_key: key,
    assurance_plan_digest: plan.digest_hex(),
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn MoonEcatFullRunVerifierDeployment::from_canonical_bytes(
  bytes : Bytes,
  expected_digest~ : String,
) -> MoonEcatFullRunVerifierDeployment raise MoonEcatFullRunGuardError {
  moonecat_full_run_guard_validate_digest(
    "verifier deployment", expected_digest,
  )
  let fields = moonecat_full_run_guard_parse_fields(bytes, 75)
  if fields[0] != "isochronon.moonecat-full-run-verifier-deployment.v1" ||
    fields[1] != moonecat_full_run_verifier_id ||
    fields[2] != "independent-verifier" ||
    fields[4] != "sha256-only" ||
    fields[7] != "tshark" ||
    fields[12] != @ar7v_contract.ar7v_verifier_key_id {
    raise InvalidMoonEcatFullRunGuard(
      "full-run verifier deployment identity is not exact",
    )
  }
  let tool = @pcapng.HostToolIdentity::windows_independent_verifier(
    absolute_path=fields[3],
    sha256=fields[5],
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunGuard(
        "full-run verifier tool reopen: \{Repr(error)}",
      )
  }
  let tshark = @pcapng.HostToolIdentity::windows_tshark(
    absolute_path=fields[8],
    version=fields[9],
    sha256=fields[10],
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunGuard(
        "full-run tshark tool reopen: \{Repr(error)}",
      )
  }
  if tool.digest_hex() != fields[6] || tshark.digest_hex() != fields[11] {
    raise InvalidMoonEcatFullRunGuard(
      "full-run verifier tool content identity mismatch",
    )
  }
  let public_key = moonecat_full_run_verifier_unhex(fields[13])
  if moonecat_full_run_guard_raw_sha256(public_key) != fields[14] {
    raise InvalidMoonEcatFullRunGuard(
      "full-run verifier public key digest mismatch",
    )
  }
  let reopened = MoonEcatFullRunVerifierDeployment::new(
    tool,
    tshark,
    public_key~,
  )
  if reopened.assurance_plan_digest() != fields[15] ||
    reopened.canonical_bytes() != bytes ||
    reopened.digest_hex() != expected_digest {
    raise InvalidMoonEcatFullRunGuard(
      "full-run verifier deployment is not byte exact",
    )
  }
  reopened
}

///|
pub fn MoonEcatFullRunVerifierDeployment::verifier_id(
  self : MoonEcatFullRunVerifierDeployment,
) -> String {
  self.verifier_id
}

///|
pub fn MoonEcatFullRunVerifierDeployment::tool(
  self : MoonEcatFullRunVerifierDeployment,
) -> @pcapng.HostToolIdentity {
  self.tool
}

///|
pub fn MoonEcatFullRunVerifierDeployment::tshark(
  self : MoonEcatFullRunVerifierDeployment,
) -> @pcapng.HostToolIdentity {
  self.tshark
}

///|
pub fn MoonEcatFullRunVerifierDeployment::key_id(
  self : MoonEcatFullRunVerifierDeployment,
) -> String {
  self.key_id
}

///|
pub fn MoonEcatFullRunVerifierDeployment::public_key(
  self : MoonEcatFullRunVerifierDeployment,
) -> Bytes {
  Bytes::from_array(self.public_key.to_array())
}

///|
pub fn MoonEcatFullRunVerifierDeployment::assurance_plan_digest(
  self : MoonEcatFullRunVerifierDeployment,
) -> String {
  self.assurance_plan_digest
}

///|
pub fn MoonEcatFullRunVerifierDeployment::canonical_bytes(
  self : MoonEcatFullRunVerifierDeployment,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn MoonEcatFullRunVerifierDeployment::digest_hex(
  self : MoonEcatFullRunVerifierDeployment,
) -> String {
  self.digest
}

///|
fn moonecat_full_run_verifier_hex(bytes : Bytes) -> String {
  let output = StringBuilder()
  for byte in bytes {
    output.write_string(byte.to_hex())
  }
  output.to_string()
}

///|
fn moonecat_full_run_verifier_unhex(
  value : String,
) -> Bytes raise MoonEcatFullRunGuardError {
  let bytes = @utf8.encode(value)
  if bytes.length() != 64 {
    raise InvalidMoonEcatFullRunGuard(
      "full-run verifier public key is not 32 octets",
    )
  }
  Bytes::makei(32, index => {
    (moonecat_full_run_verifier_nibble(bytes[index * 2]) * 16 +
    moonecat_full_run_verifier_nibble(bytes[index * 2 + 1])).to_byte()
  })
}

///|
fn moonecat_full_run_verifier_nibble(
  value : Byte,
) -> Int raise MoonEcatFullRunGuardError {
  if value >= b'0' && value <= b'9' {
    value.to_int() - b'0'.to_int()
  } else if value >= b'a' && value <= b'f' {
    value.to_int() - b'a'.to_int() + 10
  } else {
    raise InvalidMoonEcatFullRunGuard(
      "full-run verifier public key is not lowercase hex",
    )
  }
}
