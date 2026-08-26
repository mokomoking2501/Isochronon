///|
pub struct MoonEcatFullRunExecuteGuard {
  priv composition_digest : String
  priv program_digest : String
  priv session_id : String
  priv target : MoonEcatFullRunGuardTargetPin
  priv manifest : MoonEcatFullRunSafetyManifest
  priv oracle_identity_digest : String
  priv execute_nonce : String
  priv armed_at_ns : Int64
  priv mut consumed : Bool
  priv digest : String
}

///|
pub fn MoonEcatFullRunExecuteGuard::new(
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  target : @fixed_npcap_target.FixedNpcapHostTarget,
  manifest~ : MoonEcatFullRunSafetyManifest,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity,
  execute_nonce~ : String,
  armed_at_ns~ : Int64,
) -> MoonEcatFullRunExecuteGuard raise MoonEcatFullRunGuardError {
  if !manifest.target.matches_actual_target(target) {
    raise InvalidMoonEcatFullRunGuard(
      "execute guard target does not match the safety manifest",
    )
  }
  MoonEcatFullRunExecuteGuard::make(
    composition,
    program,
    manifest.target,
    manifest~,
    oracle~,
    execute_nonce~,
    armed_at_ns~,
  )
}

///|
fn MoonEcatFullRunExecuteGuard::make(
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  target : MoonEcatFullRunGuardTargetPin,
  manifest~ : MoonEcatFullRunSafetyManifest,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity,
  execute_nonce~ : String,
  armed_at_ns~ : Int64,
) -> MoonEcatFullRunExecuteGuard raise MoonEcatFullRunGuardError {
  moonecat_full_run_guard_validate_token("execute nonce", execute_nonce, 256)
  if !manifest.matches(composition, program, target, oracle) {
    raise InvalidMoonEcatFullRunGuard(
      "execute guard does not match manifest/program/target/oracle",
    )
  }
  if armed_at_ns < manifest.confirmed_at_ns() ||
    armed_at_ns >= manifest.expires_at_ns() {
    raise InvalidMoonEcatFullRunGuard(
      "execute guard arm time is outside the safety window",
    )
  }
  let composition_digest = composition.digest_hex()
  let program_digest = program.digest_hex()
  let session_id = program.session_id()
  let oracle_identity_digest = oracle.digest_hex()
  let builder = StringBuilder()
  for
    field in [
      "isochronon.moonecat-full-run-execute-guard.v1",
      composition_digest,
      program_digest,
      session_id,
      target.target_identity,
      target.preflight_digest,
      target.preflight_observed_at_ns.to_string(),
      target.binding_digest,
      target.catalog_digest,
      manifest.digest_hex(),
      oracle_identity_digest,
      execute_nonce,
      armed_at_ns.to_string(),
      manifest.expires_at_ns().to_string(),
    ] {
    moonecat_full_run_guard_write_field(builder, field)
  }
  let canonical = moonecat_full_run_guard_canonical(
    MoonEcatFullRunExecuteGuardContent,
    builder,
  )
  {
    composition_digest,
    program_digest,
    session_id,
    target,
    manifest,
    oracle_identity_digest,
    execute_nonce,
    armed_at_ns,
    consumed: false,
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn MoonEcatFullRunExecuteGuard::consume_once(
  self : MoonEcatFullRunExecuteGuard,
  explicit_execute_once~ : Bool,
  now_ns~ : Int64,
) -> MoonEcatFullRunExecuteReceipt raise MoonEcatFullRunGuardError {
  if !explicit_execute_once {
    raise InvalidMoonEcatFullRunGuard(
      "explicit server execute-once confirmation is required",
    )
  }
  if self.consumed {
    raise InvalidMoonEcatFullRunGuard("execute guard was already consumed")
  }
  if now_ns < self.armed_at_ns || now_ns >= self.manifest.expires_at_ns() {
    raise InvalidMoonEcatFullRunGuard(
      "execute guard consume time is outside the safety window",
    )
  }
  let receipt = MoonEcatFullRunExecuteReceipt::make(
    guard_digest=self.digest,
    composition_digest=self.composition_digest,
    program_digest=self.program_digest,
    session_id=self.session_id,
    target=self.target,
    manifest_digest=self.manifest.digest_hex(),
    oracle_identity_digest=self.oracle_identity_digest,
    execute_nonce=self.execute_nonce,
    consumed_at_ns=now_ns,
  )
  self.consumed = true
  receipt
}

///|
pub fn MoonEcatFullRunExecuteGuard::is_consumed(
  self : MoonEcatFullRunExecuteGuard,
) -> Bool {
  self.consumed
}

///|
pub fn MoonEcatFullRunExecuteGuard::digest_hex(
  self : MoonEcatFullRunExecuteGuard,
) -> String {
  self.digest
}

///|
pub struct MoonEcatFullRunExecuteReceipt {
  priv guard_digest : String
  priv composition_digest : String
  priv program_digest : String
  priv session_id : String
  priv target : MoonEcatFullRunGuardTargetPin
  priv manifest_digest : String
  priv oracle_identity_digest : String
  priv execute_nonce : String
  priv consumed_at_ns : Int64
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
fn MoonEcatFullRunExecuteReceipt::make(
  guard_digest~ : String,
  composition_digest~ : String,
  program_digest~ : String,
  session_id~ : String,
  target~ : MoonEcatFullRunGuardTargetPin,
  manifest_digest~ : String,
  oracle_identity_digest~ : String,
  execute_nonce~ : String,
  consumed_at_ns~ : Int64,
) -> MoonEcatFullRunExecuteReceipt raise MoonEcatFullRunGuardError {
  for
    pair in [
      ("guard", guard_digest),
      ("composition", composition_digest),
      ("program", program_digest),
      ("manifest", manifest_digest),
      ("oracle identity", oracle_identity_digest),
    ] {
    let (label, digest) = pair
    moonecat_full_run_guard_validate_digest(label, digest)
  }
  moonecat_full_run_guard_validate_token("session id", session_id, 256)
  moonecat_full_run_guard_validate_token("execute nonce", execute_nonce, 256)
  if consumed_at_ns < target.preflight_observed_at_ns {
    raise InvalidMoonEcatFullRunGuard(
      "receipt consume time predates the pinned preflight",
    )
  }
  let builder = StringBuilder()
  for
    field in [
      "isochronon.moonecat-full-run-execute-receipt.v1",
      guard_digest,
      composition_digest,
      program_digest,
      session_id,
      target.target_identity,
      target.preflight_digest,
      target.preflight_observed_at_ns.to_string(),
      target.binding_digest,
      target.catalog_digest,
      manifest_digest,
      oracle_identity_digest,
      execute_nonce,
      consumed_at_ns.to_string(),
      "true",
      "false",
    ] {
    moonecat_full_run_guard_write_field(builder, field)
  }
  let canonical = moonecat_full_run_guard_canonical(
    MoonEcatFullRunExecuteReceiptContent,
    builder,
  )
  {
    guard_digest,
    composition_digest,
    program_digest,
    session_id,
    target,
    manifest_digest,
    oracle_identity_digest,
    execute_nonce,
    consumed_at_ns,
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn MoonEcatFullRunExecuteReceipt::guard_digest(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.guard_digest
}

///|
pub fn MoonEcatFullRunExecuteReceipt::composition_digest(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.composition_digest
}

///|
pub fn MoonEcatFullRunExecuteReceipt::program_digest(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.program_digest
}

///|
pub fn MoonEcatFullRunExecuteReceipt::session_id(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.session_id
}

///|
pub fn MoonEcatFullRunExecuteReceipt::target_identity(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.target.target_identity
}

///|
pub fn MoonEcatFullRunExecuteReceipt::preflight_digest(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.target.preflight_digest
}

///|
pub fn MoonEcatFullRunExecuteReceipt::preflight_observed_at_ns(
  self : MoonEcatFullRunExecuteReceipt,
) -> Int64 {
  self.target.preflight_observed_at_ns
}

///|
pub fn MoonEcatFullRunExecuteReceipt::resolved_backend_binding_digest(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.target.binding_digest
}

///|
pub fn MoonEcatFullRunExecuteReceipt::backend_catalog_digest(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.target.catalog_digest
}

///|
pub fn MoonEcatFullRunExecuteReceipt::manifest_digest(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.manifest_digest
}

///|
pub fn MoonEcatFullRunExecuteReceipt::oracle_identity_digest(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.oracle_identity_digest
}

///|
pub fn MoonEcatFullRunExecuteReceipt::execute_nonce(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.execute_nonce
}

///|
pub fn MoonEcatFullRunExecuteReceipt::consumed_at_ns(
  self : MoonEcatFullRunExecuteReceipt,
) -> Int64 {
  self.consumed_at_ns
}

///|
pub fn MoonEcatFullRunExecuteReceipt::canonical_bytes(
  self : MoonEcatFullRunExecuteReceipt,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn MoonEcatFullRunExecuteReceipt::digest_hex(
  self : MoonEcatFullRunExecuteReceipt,
) -> String {
  self.digest
}
