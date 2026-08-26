///|
pub(all) enum MoonEcatFullRunGuardIssue {
  GuardNonNativeComposition
  GuardProgramMismatch
  GuardPreflightNotReady
  GuardSafetyManifestMissing
  GuardSafetyManifestMismatch
  GuardEffectOracleMissing
  GuardEffectOracleNotEligible
  GuardManifestOutsideWindow
} derive(Eq, Debug)

///|
pub fn MoonEcatFullRunGuardIssue::label(
  self : MoonEcatFullRunGuardIssue,
) -> String {
  match self {
    GuardNonNativeComposition => "non-native-composition"
    GuardProgramMismatch => "program-mismatch"
    GuardPreflightNotReady => "preflight-not-ready"
    GuardSafetyManifestMissing => "safety-manifest-missing"
    GuardSafetyManifestMismatch => "safety-manifest-mismatch"
    GuardEffectOracleMissing => "effect-oracle-missing"
    GuardEffectOracleNotEligible => "effect-oracle-not-eligible"
    GuardManifestOutsideWindow => "manifest-outside-window"
  }
}

///|
priv struct MoonEcatFullRunPreflightPin {
  ready : Bool
  target_identity : String
  preflight_digest : String
  binding_digest : String
  catalog_digest : String
  observed_at_ns : Int64
  upstream_issues : Array[String]
}

///|
fn MoonEcatFullRunPreflightPin::from_artifact(
  artifact : @fixed_npcap_target.FixedNpcapPreflightArtifact,
) -> MoonEcatFullRunPreflightPin raise MoonEcatFullRunGuardError {
  let ready = artifact.status() == FixedNpcapPreflightReady
  let upstream_issues = artifact.issues().map(issue => issue.label())
  MoonEcatFullRunPreflightPin::new(
    ready~,
    target_identity=@fixed_npcap_target.fixed_npcap_target_identity,
    preflight_digest=artifact.digest_hex(),
    binding_digest=artifact.binding_digest().unwrap_or(""),
    catalog_digest=artifact.catalog_digest().unwrap_or(""),
    observed_at_ns=artifact.observed_at_ns(),
    upstream_issues~,
  )
}

///|
fn MoonEcatFullRunPreflightPin::new(
  ready~ : Bool,
  target_identity~ : String,
  preflight_digest~ : String,
  binding_digest~ : String,
  catalog_digest~ : String,
  observed_at_ns~ : Int64,
  upstream_issues~ : Array[String],
) -> MoonEcatFullRunPreflightPin raise MoonEcatFullRunGuardError {
  moonecat_full_run_guard_validate_token(
    "preflight target identity", target_identity, 128,
  )
  if target_identity != @fixed_npcap_target.fixed_npcap_target_identity {
    raise InvalidMoonEcatFullRunGuard(
      "preflight pin does not identify the fixed Npcap deployment",
    )
  }
  moonecat_full_run_guard_validate_digest("preflight", preflight_digest)
  if observed_at_ns < 0L || upstream_issues.length() > 16 {
    raise InvalidMoonEcatFullRunGuard("preflight pin shape is invalid")
  }
  let issues = upstream_issues.copy()
  issues.sort_by(moonecat_full_run_guard_text_compare)
  for index, issue in issues {
    moonecat_full_run_guard_validate_token("preflight issue", issue, 128)
    if index > 0 && issues[index - 1] == issue {
      raise InvalidMoonEcatFullRunGuard("duplicate preflight issue")
    }
  }
  if ready {
    if !issues.is_empty() {
      raise InvalidMoonEcatFullRunGuard("ready preflight retains issues")
    }
    moonecat_full_run_guard_validate_digest("backend binding", binding_digest)
    moonecat_full_run_guard_validate_digest("backend catalog", catalog_digest)
  } else if issues.is_empty() ||
    !binding_digest.is_empty() ||
    !catalog_digest.is_empty() {
    raise InvalidMoonEcatFullRunGuard("rejected preflight pin is inconsistent")
  }
  {
    ready,
    target_identity,
    preflight_digest,
    binding_digest,
    catalog_digest,
    observed_at_ns,
    upstream_issues: issues,
  }
}

///|
fn MoonEcatFullRunPreflightPin::target_pin(
  self : MoonEcatFullRunPreflightPin,
) -> MoonEcatFullRunGuardTargetPin? {
  if !self.ready {
    return None
  }
  Some(
    try! MoonEcatFullRunGuardTargetPin::new(
      target_identity=self.target_identity,
      preflight_digest=self.preflight_digest,
      preflight_observed_at_ns=self.observed_at_ns,
      binding_digest=self.binding_digest,
      catalog_digest=self.catalog_digest,
    ),
  )
}

///|
pub struct MoonEcatFullRunGuardedDryRunReport {
  priv composition_digest : String
  priv program_digest : String
  priv session_id : String
  priv target_identity : String
  priv preflight_digest : String
  priv preflight_observed_at_ns : Int64
  priv safe_output_digest : String
  priv manifest_digest : String?
  priv oracle_identity_digest : String?
  priv observed_at_ns : Int64
  priv upstream_preflight_issues : Array[String]
  priv issues : Array[MoonEcatFullRunGuardIssue]
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
/// Pure default preview. It consumes only a no-open preflight artifact and
/// immutable composition inputs; it cannot create an execute guard or receipt.
pub fn MoonEcatFullRunGuardedDryRunReport::new(
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  preflight : @fixed_npcap_target.FixedNpcapPreflightArtifact,
  manifest~ : MoonEcatFullRunSafetyManifest?,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity?,
  now_ns~ : Int64,
) -> MoonEcatFullRunGuardedDryRunReport raise MoonEcatFullRunGuardError {
  MoonEcatFullRunGuardedDryRunReport::make(
    composition,
    program,
    MoonEcatFullRunPreflightPin::from_artifact(preflight),
    manifest~,
    oracle~,
    now_ns~,
  )
}

///|
fn MoonEcatFullRunGuardedDryRunReport::make(
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  preflight : MoonEcatFullRunPreflightPin,
  manifest~ : MoonEcatFullRunSafetyManifest?,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity?,
  now_ns~ : Int64,
) -> MoonEcatFullRunGuardedDryRunReport raise MoonEcatFullRunGuardError {
  if now_ns < preflight.observed_at_ns {
    raise InvalidMoonEcatFullRunGuard(
      "dry-run instant predates the pinned preflight",
    )
  }
  let issues : Array[MoonEcatFullRunGuardIssue] = []
  if composition.selected_mode() != Native {
    issues.push(GuardNonNativeComposition)
  }
  if !program.matches(composition) {
    issues.push(GuardProgramMismatch)
  }
  if !preflight.ready {
    issues.push(GuardPreflightNotReady)
  }
  match manifest {
    None => issues.push(GuardSafetyManifestMissing)
    Some(value) => {
      let matches = match (preflight.target_pin(), oracle) {
        (Some(target), Some(effect_oracle)) =>
          value.matches(composition, program, target, effect_oracle)
        _ => false
      }
      if !matches {
        issues.push(GuardSafetyManifestMismatch)
      }
      if now_ns < value.confirmed_at_ns() || now_ns >= value.expires_at_ns() {
        issues.push(GuardManifestOutsideWindow)
      }
    }
  }
  match oracle {
    None => issues.push(GuardEffectOracleMissing)
    Some(value) => {
      let expectation = match manifest {
        Some(safety) => Some(safety.expectation())
        None => None
      }
      if !value.evidence_class().physical_effect_eligible() ||
        (
          expectation is Some(expected) &&
          !value.evidence_class().supports_effect(expected.expected_effect())
        ) {
        issues.push(GuardEffectOracleNotEligible)
      }
    }
  }
  let sorted = issues.copy()
  sorted.sort_by((left, right) => {
    moonecat_full_run_guard_text_compare(left.label(), right.label())
  })
  let composition_digest = composition.digest_hex()
  let program_digest = program.digest_hex()
  let session_id = program.session_id()
  let safe_output_digest = moonecat_full_run_compiled_safe_output_digest(
    composition,
  )
  let manifest_digest = manifest.map(value => value.digest_hex())
  let oracle_identity_digest = oracle.map(value => value.digest_hex())
  let builder = StringBuilder()
  for
    field in [
      "isochronon.moonecat-full-run-dry-run-report.v1",
      composition_digest,
      program_digest,
      session_id,
      preflight.target_identity,
      preflight.preflight_digest,
      preflight.observed_at_ns.to_string(),
      preflight.binding_digest,
      preflight.catalog_digest,
      safe_output_digest,
      manifest_digest.unwrap_or(""),
      oracle_identity_digest.unwrap_or(""),
      now_ns.to_string(),
      sorted.is_empty().to_string(),
      "false",
      preflight.upstream_issues.length().to_string(),
    ] {
    moonecat_full_run_guard_write_field(builder, field)
  }
  for issue in preflight.upstream_issues {
    moonecat_full_run_guard_write_field(builder, issue)
  }
  moonecat_full_run_guard_write_field(builder, sorted.length().to_string())
  for issue in sorted {
    moonecat_full_run_guard_write_field(builder, issue.label())
  }
  let canonical = moonecat_full_run_guard_canonical(
    MoonEcatFullRunDryRunReportContent,
    builder,
  )
  {
    composition_digest,
    program_digest,
    session_id,
    target_identity: preflight.target_identity,
    preflight_digest: preflight.preflight_digest,
    preflight_observed_at_ns: preflight.observed_at_ns,
    safe_output_digest,
    manifest_digest,
    oracle_identity_digest,
    observed_at_ns: now_ns,
    upstream_preflight_issues: preflight.upstream_issues.copy(),
    issues: sorted,
    canonical_bytes: Bytes::from_array(canonical.bytes().to_array()),
    digest: canonical.digest().to_hex(),
  }
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::ready_for_execute_once(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> Bool {
  self.issues.is_empty()
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::live_executed(
  _self : MoonEcatFullRunGuardedDryRunReport,
) -> Bool {
  false
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::composition_digest(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> String {
  self.composition_digest
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::program_digest(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> String {
  self.program_digest
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::session_id(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> String {
  self.session_id
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::target_identity(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> String {
  self.target_identity
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::preflight_digest(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> String {
  self.preflight_digest
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::preflight_observed_at_ns(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> Int64 {
  self.preflight_observed_at_ns
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::safe_output_digest(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> String {
  self.safe_output_digest
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::manifest_digest(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> String? {
  self.manifest_digest
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::oracle_identity_digest(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> String? {
  self.oracle_identity_digest
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::observed_at_ns(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> Int64 {
  self.observed_at_ns
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::upstream_preflight_issues(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> Array[String] {
  self.upstream_preflight_issues.copy()
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::issues(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> Array[MoonEcatFullRunGuardIssue] {
  self.issues.copy()
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::canonical_bytes(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::digest_hex(
  self : MoonEcatFullRunGuardedDryRunReport,
) -> String {
  self.digest
}

///|
fn moonecat_full_run_guard_text_compare(left : String, right : String) -> Int {
  let left_bytes = @utf8.encode(left)
  let right_bytes = @utf8.encode(right)
  let limit = if left_bytes.length() < right_bytes.length() {
    left_bytes.length()
  } else {
    right_bytes.length()
  }
  for index in 0..<limit {
    let difference = left_bytes[index].to_int() - right_bytes[index].to_int()
    if difference != 0 {
      return difference
    }
  }
  left_bytes.length() - right_bytes.length()
}
