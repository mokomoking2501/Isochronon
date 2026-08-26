///|
pub(all) suberror MoonEcatFullRunGuardError {
  InvalidMoonEcatFullRunGuard(String)
} derive(Eq, Debug)

///|
priv enum MoonEcatFullRunGuardContentDomain {
  MoonEcatFullRunSafetyManifestContent
  MoonEcatFullRunDryRunReportContent
  MoonEcatFullRunExecuteGuardContent
  MoonEcatFullRunExecuteReceiptContent
}

///|
impl @isocontent.ContentDomain for MoonEcatFullRunGuardContentDomain with fn separator(
  self,
) {
  match self {
    MoonEcatFullRunSafetyManifestContent =>
      "isochronon.moonecat-full-run-safety-manifest"
    MoonEcatFullRunDryRunReportContent =>
      "isochronon.moonecat-full-run-dry-run-report"
    MoonEcatFullRunExecuteGuardContent =>
      "isochronon.moonecat-full-run-execute-guard"
    MoonEcatFullRunExecuteReceiptContent =>
      "isochronon.moonecat-full-run-execute-receipt"
  }
}

///|
priv struct MoonEcatFullRunGuardTargetPin {
  target_identity : String
  preflight_digest : String
  preflight_observed_at_ns : Int64
  binding_digest : String
  catalog_digest : String
} derive(Eq)

///|
fn moonecat_full_run_guard_target_pin(
  preflight : @fixed_npcap_target.FixedNpcapPreflightArtifact,
  target : @fixed_npcap_target.FixedNpcapHostTarget,
) -> MoonEcatFullRunGuardTargetPin raise MoonEcatFullRunGuardError {
  if preflight.status() != FixedNpcapPreflightReady ||
    preflight.digest_hex() != target.preflight_digest() ||
    preflight.binding_digest() != Some(target.binding().digest().to_hex()) ||
    preflight.catalog_digest() != Some(target.catalog().digest().to_hex()) {
    raise InvalidMoonEcatFullRunGuard(
      "manifest requires the exact Ready preflight and derived target",
    )
  }
  MoonEcatFullRunGuardTargetPin::new(
    target_identity=@fixed_npcap_target.fixed_npcap_target_identity,
    preflight_digest=target.preflight_digest(),
    preflight_observed_at_ns=preflight.observed_at_ns(),
    binding_digest=target.binding().digest().to_hex(),
    catalog_digest=target.catalog().digest().to_hex(),
  )
}

///|
fn MoonEcatFullRunGuardTargetPin::new(
  target_identity~ : String,
  preflight_digest~ : String,
  preflight_observed_at_ns~ : Int64,
  binding_digest~ : String,
  catalog_digest~ : String,
) -> MoonEcatFullRunGuardTargetPin raise MoonEcatFullRunGuardError {
  moonecat_full_run_guard_validate_token(
    "target identity", target_identity, 128,
  )
  if target_identity != @fixed_npcap_target.fixed_npcap_target_identity {
    raise InvalidMoonEcatFullRunGuard(
      "target pin does not identify the fixed Npcap deployment",
    )
  }
  moonecat_full_run_guard_validate_digest("preflight", preflight_digest)
  if preflight_observed_at_ns < 0L {
    raise InvalidMoonEcatFullRunGuard("preflight observed instant is negative")
  }
  moonecat_full_run_guard_validate_digest("backend binding", binding_digest)
  moonecat_full_run_guard_validate_digest("backend catalog", catalog_digest)
  {
    target_identity,
    preflight_digest,
    preflight_observed_at_ns,
    binding_digest,
    catalog_digest,
  }
}

///|
fn MoonEcatFullRunGuardTargetPin::matches_actual_target(
  self : MoonEcatFullRunGuardTargetPin,
  target : @fixed_npcap_target.FixedNpcapHostTarget,
) -> Bool {
  self.target_identity == @fixed_npcap_target.fixed_npcap_target_identity &&
  self.preflight_digest == target.preflight_digest() &&
  self.binding_digest == target.binding().digest().to_hex() &&
  self.catalog_digest == target.catalog().digest().to_hex()
}

///|
/// Materialize the exact safe output bytes used by MainDevice: a zero-filled
/// total controller-output image with every compiled device slice copied into
/// its declared offset. This function does not execute the plan.
fn moonecat_full_run_compiled_safe_output(
  composition : MoonEcatFullRunProjectComposition,
) -> Bytes raise MoonEcatFullRunGuardError {
  let plan = composition.network_plan()
  let output_octets = plan.eni_plan().process_output_octets()
  if output_octets <= 0 || output_octets > 1_048_576 {
    raise InvalidMoonEcatFullRunGuard(
      "compiled safe output size is empty or out of range",
    )
  }
  if output_octets != plan.resource().output_octets() {
    raise InvalidMoonEcatFullRunGuard(
      "ENI and network resource output sizes do not match",
    )
  }
  let output = FixedArray::make(output_octets, b'\x00')
  let written = FixedArray::make(output_octets, false)
  for device in plan.devices() {
    let slice = device.output_slice()
    let safe = slice.safe_output()
    let offset = slice.byte_offset()
    if slice.direction() != ControllerToDevice ||
      offset < 0 ||
      safe.length() != slice.byte_length() ||
      offset + safe.length() > output_octets {
      raise InvalidMoonEcatFullRunGuard("compiled safe output slice is invalid")
    }
    for index, byte in safe {
      let image_index = offset + index
      if written[image_index] {
        raise InvalidMoonEcatFullRunGuard("compiled safe output slices overlap")
      }
      written[image_index] = true
      output[image_index] = byte
    }
  }
  Bytes::from_array(output)
}

///|
pub fn moonecat_full_run_compiled_safe_output_digest(
  composition : MoonEcatFullRunProjectComposition,
) -> String raise MoonEcatFullRunGuardError {
  moonecat_full_run_guard_raw_sha256(
    moonecat_full_run_compiled_safe_output(composition),
  )
}

///|
pub struct MoonEcatFullRunSafetyManifest {
  priv manifest_id : String
  priv revision : Int
  priv composition_digest : String
  priv project_revision_digest : String
  priv runnable_digest : String
  priv network_plan_digest : String
  priv program_digest : String
  priv session_id : String
  priv target : MoonEcatFullRunGuardTargetPin
  priv safe_output_digest : String
  priv expectation : @profile_cia402.Cia402SafeOutputEffectExpectation
  priv oracle_identity_digest : String
  priv procedure_digest : String
  priv confirmation_evidence_digest : String
  priv operator_id : String
  priv emergency_stop_verified : Bool
  priv axis_mechanically_secured : Bool
  priv load_path_safe : Bool
  priv personnel_clear : Bool
  priv confirmed_at_ns : Int64
  priv expires_at_ns : Int64
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn MoonEcatFullRunSafetyManifest::new(
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  preflight : @fixed_npcap_target.FixedNpcapPreflightArtifact,
  target : @fixed_npcap_target.FixedNpcapHostTarget,
  expectation~ : @profile_cia402.Cia402SafeOutputEffectExpectation,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity,
  manifest_id~ : String,
  revision~ : Int,
  procedure_digest~ : String,
  confirmation_evidence_digest~ : String,
  operator_id~ : String,
  emergency_stop_verified~ : Bool,
  axis_mechanically_secured~ : Bool,
  load_path_safe~ : Bool,
  personnel_clear~ : Bool,
  confirmed_at_ns~ : Int64,
  expires_at_ns~ : Int64,
) -> MoonEcatFullRunSafetyManifest raise MoonEcatFullRunGuardError {
  MoonEcatFullRunSafetyManifest::make(
    composition,
    program,
    moonecat_full_run_guard_target_pin(preflight, target),
    expectation~,
    oracle~,
    manifest_id~,
    revision~,
    procedure_digest~,
    confirmation_evidence_digest~,
    operator_id~,
    emergency_stop_verified~,
    axis_mechanically_secured~,
    load_path_safe~,
    personnel_clear~,
    confirmed_at_ns~,
    expires_at_ns~,
  )
}

///|
fn MoonEcatFullRunSafetyManifest::make(
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  target : MoonEcatFullRunGuardTargetPin,
  expectation~ : @profile_cia402.Cia402SafeOutputEffectExpectation,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity,
  manifest_id~ : String,
  revision~ : Int,
  procedure_digest~ : String,
  confirmation_evidence_digest~ : String,
  operator_id~ : String,
  emergency_stop_verified~ : Bool,
  axis_mechanically_secured~ : Bool,
  load_path_safe~ : Bool,
  personnel_clear~ : Bool,
  confirmed_at_ns~ : Int64,
  expires_at_ns~ : Int64,
) -> MoonEcatFullRunSafetyManifest raise MoonEcatFullRunGuardError {
  moonecat_full_run_guard_validate_token("manifest id", manifest_id, 128)
  moonecat_full_run_guard_validate_token("operator id", operator_id, 128)
  if revision <= 0 || revision > 1_000_000 {
    raise InvalidMoonEcatFullRunGuard("safety manifest revision is invalid")
  }
  moonecat_full_run_guard_validate_digest("procedure", procedure_digest)
  moonecat_full_run_guard_validate_digest(
    "confirmation evidence", confirmation_evidence_digest,
  )
  if composition.selected_mode() != Native || !program.matches(composition) {
    raise InvalidMoonEcatFullRunGuard(
      "safety manifest requires the exact Native composition and program",
    )
  }
  if target.target_identity != composition.target_identity() ||
    target.target_identity != @fixed_npcap_target.fixed_npcap_target_identity {
    raise InvalidMoonEcatFullRunGuard("safety manifest target mismatch")
  }
  let safe_output_digest = moonecat_full_run_compiled_safe_output_digest(
    composition,
  )
  if expectation.profile_manifest_digest() !=
    @profile_cia402.cia402_profile_manifest().digest_hex() ||
    expectation.safe_output_digest() != safe_output_digest ||
    expectation.oracle_identity_digest() != oracle.digest_hex() ||
    !oracle.evidence_class().physical_effect_eligible() ||
    !oracle.evidence_class().supports_effect(expectation.expected_effect()) {
    raise InvalidMoonEcatFullRunGuard(
      "safety manifest profile expectation or oracle mismatch",
    )
  }
  if !emergency_stop_verified ||
    !axis_mechanically_secured ||
    !load_path_safe ||
    !personnel_clear {
    raise InvalidMoonEcatFullRunGuard(
      "all mechanical safety confirmations must be explicit true",
    )
  }
  if confirmed_at_ns < 0L ||
    confirmed_at_ns < target.preflight_observed_at_ns ||
    expires_at_ns <= confirmed_at_ns ||
    expires_at_ns - confirmed_at_ns > 900_000_000_000L {
    raise InvalidMoonEcatFullRunGuard(
      "safety manifest validity window is invalid or exceeds 15 minutes",
    )
  }
  let composition_digest = composition.digest_hex()
  let project_revision_digest = composition.revision_record().digest_hex()
  let runnable_digest = composition.runnable().pin().digest_hex()
  let network_plan_digest = composition.network_plan().digest()
  let program_digest = program.digest_hex()
  let session_id = program.session_id()
  let oracle_identity_digest = oracle.digest_hex()
  let builder = StringBuilder()
  for
    field in [
      "isochronon.moonecat-full-run-safety-manifest.v1",
      manifest_id,
      revision.to_string(),
      composition_digest,
      project_revision_digest,
      runnable_digest,
      network_plan_digest,
      program_digest,
      session_id,
      target.target_identity,
      target.preflight_digest,
      target.preflight_observed_at_ns.to_string(),
      target.binding_digest,
      target.catalog_digest,
      safe_output_digest,
      expectation.profile_manifest_digest(),
      expectation.digest_hex(),
      oracle_identity_digest,
      procedure_digest,
      confirmation_evidence_digest,
      operator_id,
      emergency_stop_verified.to_string(),
      axis_mechanically_secured.to_string(),
      load_path_safe.to_string(),
      personnel_clear.to_string(),
      confirmed_at_ns.to_string(),
      expires_at_ns.to_string(),
    ] {
    moonecat_full_run_guard_write_field(builder, field)
  }
  let canonical = moonecat_full_run_guard_canonical(
    MoonEcatFullRunSafetyManifestContent,
    builder,
  )
  {
    manifest_id,
    revision,
    composition_digest,
    project_revision_digest,
    runnable_digest,
    network_plan_digest,
    program_digest,
    session_id,
    target,
    safe_output_digest,
    expectation,
    oracle_identity_digest,
    procedure_digest,
    confirmation_evidence_digest,
    operator_id,
    emergency_stop_verified,
    axis_mechanically_secured,
    load_path_safe,
    personnel_clear,
    confirmed_at_ns,
    expires_at_ns,
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest: canonical.digest().to_hex(),
  }
}

///|
fn MoonEcatFullRunSafetyManifest::matches(
  self : MoonEcatFullRunSafetyManifest,
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  target : MoonEcatFullRunGuardTargetPin,
  oracle : @profile_cia402.Cia402EffectOracleIdentity,
) -> Bool {
  self.composition_digest == composition.digest_hex() &&
  self.project_revision_digest == composition.revision_record().digest_hex() &&
  self.runnable_digest == composition.runnable().pin().digest_hex() &&
  self.network_plan_digest == composition.network_plan().digest() &&
  self.program_digest == program.digest_hex() &&
  self.session_id == program.session_id() &&
  self.target == target &&
  self.safe_output_digest ==
  (moonecat_full_run_compiled_safe_output_digest(composition) catch { _ => "" }) &&
  self.expectation.oracle_identity_digest() == oracle.digest_hex() &&
  self.oracle_identity_digest == oracle.digest_hex() &&
  oracle.evidence_class().supports_effect(self.expectation.expected_effect())
}

///|
pub fn MoonEcatFullRunSafetyManifest::manifest_id(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.manifest_id
}

///|
pub fn MoonEcatFullRunSafetyManifest::revision(
  self : MoonEcatFullRunSafetyManifest,
) -> Int {
  self.revision
}

///|
pub fn MoonEcatFullRunSafetyManifest::composition_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.composition_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::project_revision_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.project_revision_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::runnable_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.runnable_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::network_plan_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.network_plan_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::program_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.program_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::session_id(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.session_id
}

///|
pub fn MoonEcatFullRunSafetyManifest::target_identity(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.target.target_identity
}

///|
pub fn MoonEcatFullRunSafetyManifest::preflight_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.target.preflight_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::preflight_observed_at_ns(
  self : MoonEcatFullRunSafetyManifest,
) -> Int64 {
  self.target.preflight_observed_at_ns
}

///|
pub fn MoonEcatFullRunSafetyManifest::resolved_backend_binding_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.target.binding_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::backend_catalog_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.target.catalog_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::safe_output_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.safe_output_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::expectation(
  self : MoonEcatFullRunSafetyManifest,
) -> @profile_cia402.Cia402SafeOutputEffectExpectation {
  self.expectation
}

///|
pub fn MoonEcatFullRunSafetyManifest::oracle_identity_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.oracle_identity_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::procedure_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.procedure_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::confirmation_evidence_digest(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.confirmation_evidence_digest
}

///|
pub fn MoonEcatFullRunSafetyManifest::operator_id(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.operator_id
}

///|
pub fn MoonEcatFullRunSafetyManifest::emergency_stop_verified(
  self : MoonEcatFullRunSafetyManifest,
) -> Bool {
  self.emergency_stop_verified
}

///|
pub fn MoonEcatFullRunSafetyManifest::axis_mechanically_secured(
  self : MoonEcatFullRunSafetyManifest,
) -> Bool {
  self.axis_mechanically_secured
}

///|
pub fn MoonEcatFullRunSafetyManifest::load_path_safe(
  self : MoonEcatFullRunSafetyManifest,
) -> Bool {
  self.load_path_safe
}

///|
pub fn MoonEcatFullRunSafetyManifest::personnel_clear(
  self : MoonEcatFullRunSafetyManifest,
) -> Bool {
  self.personnel_clear
}

///|
pub fn MoonEcatFullRunSafetyManifest::confirmed_at_ns(
  self : MoonEcatFullRunSafetyManifest,
) -> Int64 {
  self.confirmed_at_ns
}

///|
pub fn MoonEcatFullRunSafetyManifest::expires_at_ns(
  self : MoonEcatFullRunSafetyManifest,
) -> Int64 {
  self.expires_at_ns
}

///|
pub fn MoonEcatFullRunSafetyManifest::canonical_bytes(
  self : MoonEcatFullRunSafetyManifest,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn MoonEcatFullRunSafetyManifest::digest_hex(
  self : MoonEcatFullRunSafetyManifest,
) -> String {
  self.digest
}

///|
fn moonecat_full_run_guard_canonical(
  domain : MoonEcatFullRunGuardContentDomain,
  builder : StringBuilder,
) -> @isocontent.CanonicalBytes[MoonEcatFullRunGuardContentDomain] raise MoonEcatFullRunGuardError {
  @isocontent.CanonicalBytes::new(
    domain,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunGuard("canonical content: \{Repr(error)}")
  }
}

///|
fn moonecat_full_run_guard_write_field(
  builder : StringBuilder,
  value : String,
) -> Unit {
  builder.write_string(@utf8.encode(value).length().to_string())
  builder.write_char(':')
  builder.write_string(value)
}

///|
fn moonecat_full_run_guard_validate_token(
  label : String,
  value : String,
  max_octets : Int,
) -> Unit raise MoonEcatFullRunGuardError {
  let bytes = @utf8.encode(value)
  if bytes.is_empty() || bytes.length() > max_octets {
    raise InvalidMoonEcatFullRunGuard("\{label} is empty or too large")
  }
  for byte in bytes {
    let value = byte.to_int()
    if value < 0x21 || value > 0x7e {
      raise InvalidMoonEcatFullRunGuard("\{label} is not bounded ASCII")
    }
  }
}

///|
fn moonecat_full_run_guard_validate_digest(
  label : String,
  digest : String,
) -> Unit raise MoonEcatFullRunGuardError {
  let bytes = @utf8.encode(digest)
  if bytes.length() != 64 {
    raise InvalidMoonEcatFullRunGuard("\{label} is not a SHA-256 digest")
  }
  for byte in bytes {
    let value = byte.to_int()
    if !((value >= 0x30 && value <= 0x39) || (value >= 0x61 && value <= 0x66)) {
      raise InvalidMoonEcatFullRunGuard("\{label} is not lowercase SHA-256")
    }
  }
}

///|
fn moonecat_full_run_guard_raw_sha256(bytes : Bytes) -> String {
  let output = StringBuilder()
  for byte in @crypto.sha256(bytes) {
    output.write_string(byte.to_hex())
  }
  output.to_string()
}
