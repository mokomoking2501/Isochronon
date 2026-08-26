///|
pub fn MoonEcatFullRunSafetyManifest::from_canonical_bytes(
  canonical_bytes : Bytes,
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  preflight : @fixed_npcap_target.FixedNpcapPreflightArtifact,
  target : @fixed_npcap_target.FixedNpcapHostTarget,
  expectation~ : @profile_cia402.Cia402SafeOutputEffectExpectation,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity,
  expected_digest~ : String,
) -> MoonEcatFullRunSafetyManifest raise MoonEcatFullRunGuardError {
  MoonEcatFullRunSafetyManifest::from_canonical_with_target(
    canonical_bytes,
    composition,
    program,
    moonecat_full_run_guard_target_pin(preflight, target),
    expectation~,
    oracle~,
    expected_digest~,
  )
}

///|
fn MoonEcatFullRunSafetyManifest::from_canonical_with_target(
  canonical_bytes : Bytes,
  composition : MoonEcatFullRunProjectComposition,
  program : MoonEcatFullRunProgram,
  target : MoonEcatFullRunGuardTargetPin,
  expectation~ : @profile_cia402.Cia402SafeOutputEffectExpectation,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity,
  expected_digest~ : String,
) -> MoonEcatFullRunSafetyManifest raise MoonEcatFullRunGuardError {
  moonecat_full_run_guard_validate_digest("expected manifest", expected_digest)
  let fields = moonecat_full_run_guard_parse_fields(canonical_bytes, 27)
  if fields[0] != "isochronon.moonecat-full-run-safety-manifest.v1" ||
    fields[3] != composition.digest_hex() ||
    fields[4] != composition.revision_record().digest_hex() ||
    fields[5] != composition.runnable().pin().digest_hex() ||
    fields[6] != composition.network_plan().digest() ||
    fields[7] != program.digest_hex() ||
    fields[8] != program.session_id() ||
    fields[9] != target.target_identity ||
    fields[10] != target.preflight_digest ||
    fields[11] != target.preflight_observed_at_ns.to_string() ||
    fields[12] != target.binding_digest ||
    fields[13] != target.catalog_digest ||
    fields[14] != moonecat_full_run_compiled_safe_output_digest(composition) ||
    fields[15] != expectation.profile_manifest_digest() ||
    fields[16] != expectation.digest_hex() ||
    fields[17] != oracle.digest_hex() {
    raise InvalidMoonEcatFullRunGuard("safety manifest canonical exact join")
  }
  let reopened = MoonEcatFullRunSafetyManifest::make(
    composition,
    program,
    target,
    expectation~,
    oracle~,
    manifest_id=fields[1],
    revision=moonecat_full_run_guard_parse_int("manifest revision", fields[2]),
    procedure_digest=fields[18],
    confirmation_evidence_digest=fields[19],
    operator_id=fields[20],
    emergency_stop_verified=moonecat_full_run_guard_parse_bool(
      "emergency stop",
      fields[21],
    ),
    axis_mechanically_secured=moonecat_full_run_guard_parse_bool(
      "mechanical secure",
      fields[22],
    ),
    load_path_safe=moonecat_full_run_guard_parse_bool("load path", fields[23]),
    personnel_clear=moonecat_full_run_guard_parse_bool(
      "personnel clear",
      fields[24],
    ),
    confirmed_at_ns=moonecat_full_run_guard_parse_int64(
      "confirmed instant",
      fields[25],
    ),
    expires_at_ns=moonecat_full_run_guard_parse_int64(
      "expiry instant",
      fields[26],
    ),
  )
  if reopened.canonical_bytes() != canonical_bytes ||
    reopened.digest_hex() != expected_digest {
    raise InvalidMoonEcatFullRunGuard("safety manifest is not byte exact")
  }
  reopened
}

///|
pub fn MoonEcatFullRunGuardedDryRunReport::from_canonical_bytes(
  canonical_bytes : Bytes,
  expected_digest~ : String,
) -> MoonEcatFullRunGuardedDryRunReport raise MoonEcatFullRunGuardError {
  moonecat_full_run_guard_validate_digest(
    "expected dry-run report", expected_digest,
  )
  let fields = moonecat_full_run_guard_parse_fields_bounded(
    canonical_bytes,
    min_count=17,
    max_count=64,
  )
  if fields[0] != "isochronon.moonecat-full-run-dry-run-report.v1" {
    raise InvalidMoonEcatFullRunGuard("dry-run report canonical schema")
  }
  for
    pair in [
      ("composition", 1),
      ("program", 2),
      ("preflight", 5),
      ("safe output", 9),
    ] {
    let (label, index) = pair
    moonecat_full_run_guard_validate_digest(label, fields[index])
  }
  moonecat_full_run_guard_validate_token("session id", fields[3], 256)
  moonecat_full_run_guard_validate_token("target identity", fields[4], 128)
  let preflight_observed_at_ns = moonecat_full_run_guard_parse_int64(
    "preflight observed instant",
    fields[6],
  )
  if preflight_observed_at_ns < 0L {
    raise InvalidMoonEcatFullRunGuard("preflight observed instant is negative")
  }
  if !fields[7].is_empty() {
    moonecat_full_run_guard_validate_digest("backend binding", fields[7])
  }
  if !fields[8].is_empty() {
    moonecat_full_run_guard_validate_digest("backend catalog", fields[8])
  }
  let manifest_digest = moonecat_full_run_guard_optional_digest(
    "manifest",
    fields[10],
  )
  let oracle_identity_digest = moonecat_full_run_guard_optional_digest(
    "oracle identity",
    fields[11],
  )
  let observed_at_ns = moonecat_full_run_guard_parse_int64(
    "dry-run instant",
    fields[12],
  )
  if observed_at_ns < preflight_observed_at_ns ||
    moonecat_full_run_guard_parse_bool("live executed", fields[14]) {
    raise InvalidMoonEcatFullRunGuard("dry-run report live boundary")
  }
  let upstream_count = moonecat_full_run_guard_parse_int(
    "upstream issue count",
    fields[15],
  )
  if upstream_count < 0 || upstream_count > 16 {
    raise InvalidMoonEcatFullRunGuard("upstream issue count is invalid")
  }
  let issue_count_index = 16 + upstream_count
  if issue_count_index >= fields.length() {
    raise InvalidMoonEcatFullRunGuard("dry-run issue fields are truncated")
  }
  let upstream : Array[String] = []
  for index in 16..<issue_count_index {
    moonecat_full_run_guard_validate_token(
      "upstream preflight issue",
      fields[index],
      128,
    )
    upstream.push(fields[index])
  }
  moonecat_full_run_guard_validate_sorted_unique_text(
    "upstream preflight issues", upstream,
  )
  let issue_count = moonecat_full_run_guard_parse_int(
    "guard issue count",
    fields[issue_count_index],
  )
  if issue_count < 0 ||
    issue_count > 8 ||
    fields.length() != issue_count_index + 1 + issue_count {
    raise InvalidMoonEcatFullRunGuard("guard issue count is invalid")
  }
  let issues : Array[MoonEcatFullRunGuardIssue] = []
  for index in (issue_count_index + 1)..<fields.length() {
    issues.push(moonecat_full_run_guard_issue_from_label(fields[index]))
  }
  let labels = issues.map(issue => issue.label())
  moonecat_full_run_guard_validate_sorted_unique_text("guard issues", labels)
  let preflight = MoonEcatFullRunPreflightPin::new(
    ready=upstream.is_empty(),
    target_identity=fields[4],
    preflight_digest=fields[5],
    binding_digest=fields[7],
    catalog_digest=fields[8],
    observed_at_ns=preflight_observed_at_ns,
    upstream_issues=upstream,
  )
  let declared_ready = moonecat_full_run_guard_parse_bool(
    "ready for execute once",
    fields[13],
  )
  if declared_ready != issues.is_empty() ||
    preflight.ready != !issues.contains(GuardPreflightNotReady) ||
    (manifest_digest is None) != issues.contains(GuardSafetyManifestMissing) ||
    (
      manifest_digest is None &&
      (
        issues.contains(GuardSafetyManifestMismatch) ||
        issues.contains(GuardManifestOutsideWindow)
      )
    ) ||
    (oracle_identity_digest is None) !=
    issues.contains(GuardEffectOracleMissing) ||
    (
      oracle_identity_digest is None &&
      issues.contains(GuardEffectOracleNotEligible)
    ) {
    raise InvalidMoonEcatFullRunGuard("dry-run report closure is inconsistent")
  }
  let canonical = @isocontent.CanonicalBytes::new(
    MoonEcatFullRunDryRunReportContent,
    schema_version=1,
    canonical_bytes,
  ) catch {
    error => raise InvalidMoonEcatFullRunGuard("dry-run reopen: \{Repr(error)}")
  }
  if canonical.digest().to_hex() != expected_digest {
    raise InvalidMoonEcatFullRunGuard("dry-run report digest mismatch")
  }
  {
    composition_digest: fields[1],
    program_digest: fields[2],
    session_id: fields[3],
    target_identity: preflight.target_identity,
    preflight_digest: preflight.preflight_digest,
    preflight_observed_at_ns: preflight.observed_at_ns,
    safe_output_digest: fields[9],
    manifest_digest,
    oracle_identity_digest,
    observed_at_ns,
    upstream_preflight_issues: preflight.upstream_issues,
    issues,
    canonical_bytes: Bytes::from_array(canonical_bytes.to_array()),
    digest: expected_digest,
  }
}

///|
pub fn MoonEcatFullRunExecuteReceipt::from_canonical_bytes(
  canonical_bytes : Bytes,
  expected_digest~ : String,
) -> MoonEcatFullRunExecuteReceipt raise MoonEcatFullRunGuardError {
  moonecat_full_run_guard_validate_digest("expected receipt", expected_digest)
  let fields = moonecat_full_run_guard_parse_fields(canonical_bytes, 16)
  if fields[0] != "isochronon.moonecat-full-run-execute-receipt.v1" ||
    !moonecat_full_run_guard_parse_bool("explicit execute", fields[14]) ||
    moonecat_full_run_guard_parse_bool("live executed", fields[15]) {
    raise InvalidMoonEcatFullRunGuard("execute receipt canonical boundary")
  }
  let target = MoonEcatFullRunGuardTargetPin::new(
    target_identity=fields[5],
    preflight_digest=fields[6],
    preflight_observed_at_ns=moonecat_full_run_guard_parse_int64(
      "receipt preflight observed instant",
      fields[7],
    ),
    binding_digest=fields[8],
    catalog_digest=fields[9],
  )
  let reopened = MoonEcatFullRunExecuteReceipt::make(
    guard_digest=fields[1],
    composition_digest=fields[2],
    program_digest=fields[3],
    session_id=fields[4],
    target~,
    manifest_digest=fields[10],
    oracle_identity_digest=fields[11],
    execute_nonce=fields[12],
    consumed_at_ns=moonecat_full_run_guard_parse_int64(
      "receipt consume instant",
      fields[13],
    ),
  )
  if reopened.canonical_bytes() != canonical_bytes ||
    reopened.digest_hex() != expected_digest {
    raise InvalidMoonEcatFullRunGuard("execute receipt is not byte exact")
  }
  reopened
}

///|
fn moonecat_full_run_guard_issue_from_label(
  value : String,
) -> MoonEcatFullRunGuardIssue raise MoonEcatFullRunGuardError {
  match value {
    "non-native-composition" => GuardNonNativeComposition
    "program-mismatch" => GuardProgramMismatch
    "preflight-not-ready" => GuardPreflightNotReady
    "safety-manifest-missing" => GuardSafetyManifestMissing
    "safety-manifest-mismatch" => GuardSafetyManifestMismatch
    "effect-oracle-missing" => GuardEffectOracleMissing
    "effect-oracle-not-eligible" => GuardEffectOracleNotEligible
    "manifest-outside-window" => GuardManifestOutsideWindow
    _ => raise InvalidMoonEcatFullRunGuard("unknown guard issue")
  }
}

///|
fn moonecat_full_run_guard_optional_digest(
  label : String,
  value : String,
) -> String? raise MoonEcatFullRunGuardError {
  if value.is_empty() {
    None
  } else {
    moonecat_full_run_guard_validate_digest(label, value)
    Some(value)
  }
}

///|
fn moonecat_full_run_guard_parse_bool(
  label : String,
  value : String,
) -> Bool raise MoonEcatFullRunGuardError {
  match value {
    "true" => true
    "false" => false
    _ => raise InvalidMoonEcatFullRunGuard("\{label} is not canonical bool")
  }
}

///|
fn moonecat_full_run_guard_parse_int(
  label : String,
  value : String,
) -> Int raise MoonEcatFullRunGuardError {
  let parsed = @string.parse_int(value[:]) catch {
    _ => raise InvalidMoonEcatFullRunGuard("\{label} is not decimal")
  }
  if parsed.to_string() != value {
    raise InvalidMoonEcatFullRunGuard("\{label} is not canonical decimal")
  }
  parsed
}

///|
fn moonecat_full_run_guard_parse_int64(
  label : String,
  value : String,
) -> Int64 raise MoonEcatFullRunGuardError {
  let parsed = @string.parse_int64(value[:]) catch {
    _ => raise InvalidMoonEcatFullRunGuard("\{label} is not decimal")
  }
  if parsed.to_string() != value {
    raise InvalidMoonEcatFullRunGuard("\{label} is not canonical decimal")
  }
  parsed
}

///|
fn moonecat_full_run_guard_validate_sorted_unique_text(
  label : String,
  values : Array[String],
) -> Unit raise MoonEcatFullRunGuardError {
  for index, value in values {
    if index > 0 &&
      moonecat_full_run_guard_text_compare(values[index - 1], value) >= 0 {
      raise InvalidMoonEcatFullRunGuard("\{label} are not sorted unique")
    }
  }
}

///|
fn moonecat_full_run_guard_parse_fields(
  bytes : Bytes,
  expected_count : Int,
) -> Array[String] raise MoonEcatFullRunGuardError {
  let fields = moonecat_full_run_guard_parse_fields_bounded(
    bytes,
    min_count=expected_count,
    max_count=expected_count,
  )
  fields
}

///|
fn moonecat_full_run_guard_parse_fields_bounded(
  bytes : Bytes,
  min_count~ : Int,
  max_count~ : Int,
) -> Array[String] raise MoonEcatFullRunGuardError {
  if bytes.is_empty() ||
    bytes.length() > 64 * 1_024 ||
    min_count <= 0 ||
    max_count < min_count ||
    max_count > 128 {
    raise InvalidMoonEcatFullRunGuard("canonical payload bounds are invalid")
  }
  let fields : Array[String] = []
  let mut cursor = 0
  while cursor < bytes.length() {
    if fields.length() >= max_count {
      raise InvalidMoonEcatFullRunGuard("canonical payload has trailing fields")
    }
    let length_start = cursor
    let mut length = 0
    while cursor < bytes.length() && bytes[cursor] != b':' {
      let digit = bytes[cursor].to_int() - b'0'.to_int()
      if digit < 0 || digit > 9 || cursor - length_start > 6 {
        raise InvalidMoonEcatFullRunGuard("canonical field length is invalid")
      }
      length = length * 10 + digit
      cursor += 1
    }
    if cursor == length_start ||
      cursor >= bytes.length() ||
      (cursor - length_start > 1 && bytes[length_start] == b'0') {
      raise InvalidMoonEcatFullRunGuard("canonical field length is not minimal")
    }
    cursor += 1
    if length > 16 * 1_024 || cursor + length > bytes.length() {
      raise InvalidMoonEcatFullRunGuard(
        "canonical field is truncated or too large",
      )
    }
    let value = @utf8.decode(
      Bytes::makei(length, index => bytes[cursor + index]),
    ) catch {
      _ => raise InvalidMoonEcatFullRunGuard("canonical field is not UTF-8")
    }
    cursor += length
    fields.push(value)
  }
  if fields.length() < min_count || fields.length() > max_count {
    raise InvalidMoonEcatFullRunGuard("canonical field count is invalid")
  }
  fields
}
