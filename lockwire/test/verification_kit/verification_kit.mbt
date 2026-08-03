///|
/// MoonBit policy tests for bottom-layer live verification kit summaries.
///
/// This package owns JSON/policy, stdout-marker, digest-fact, and file-fact
/// correctness that used to live inside
/// `check-bottom-layer-live-verification-kit.ps1`. It parses JSON text,
/// explicit stdout text facts, explicit cross-file digest facts, and explicit
/// file/hash facts only; scripts still own file existence, file reading,
/// stdout/stderr SHA256, artifact SHA256, kit digest SHA256, and real device
/// evidence.

///|
pub fn bottom_layer_verification_kit_policy_schema() -> String {
  "isochronon.bottom-layer-live-verification-kit.v2"
}

///|
pub(all) suberror BottomLayerVerificationKitPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct BottomLayerVerificationKitPolicyRequirement {
  allow_failed : Bool
  require_ready : Bool
  require_no_live_execution : Bool
  require_multitarget_suite : Bool
  require_provider_manifest : Bool
  require_blocked_live_evidence : Bool
  require_provider_live_cli_migration : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitPolicyReport {
  schema : String
  status : String
  provider_filter : String
  target : String
  command_count : Int
  artifact_count : Int
  blocked_live_evidence_count : Int
  provider_live_cli_migration_count : Int
  executes_live_io : Bool
  may_open_device_now : Bool
  live_evidence_present : Bool
  multitarget_suite_status : String
  multitarget_suite_target_count : Int
  provider_manifest_status : String
  provider_manifest_provider_count : Int
  provider_manifest_capability_count : Int
  provider_manifest_evidence_slot_count : Int
  schema_error_count : Int
  status_policy_failure_count : Int
  no_live_policy_failure_count : Int
  composition_boundary_failure_count : Int
  multitarget_policy_failure_count : Int
  provider_manifest_policy_failure_count : Int
  command_shape_failure_count : Int
  blocked_live_evidence_failure_count : Int
  provider_live_cli_migration_failure_count : Int
  artifact_shape_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_cross_file_digest : Bool
  replaces_stdout_pass_tokens : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitStdoutMarkerRequirement {
  require_multitarget_check_pass : Bool
  require_provider_check_pass : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitStdoutRecord {
  label : String
  stdout : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitStdoutMarkerPolicyReport {
  schema : String
  record_count : Int
  required_record_failure_count : Int
  marker_failure_count : Int
  replaces_stdout_file_read : Bool
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitDigestFacts {
  multitarget_digest : String
  provider_digest : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitDigestFactPolicyReport {
  schema : String
  kit_schema : String
  digest_source_line_count : Int
  digest_source_shape_failure_count : Int
  digest_source_mismatch_count : Int
  cross_file_digest_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_kit_digest_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitMultitargetSuiteFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  digest : String
  status : String
  target_count : Int
  executes_live_io : Bool
  may_open_device_now : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitProviderManifestFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  digest : String
  status : String
  provider_count : Int
  capability_count : Int
  evidence_slot_count : Int
  executes_live_io : Bool
  may_open_device_now : Bool
  protocol_stack_dependency : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitCommandStreamFact {
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitFileFacts {
  commands_text_fact : BottomLayerVerificationKitFileFact
  commands_text_lines : Array[String]
  multitarget_suite_fact : BottomLayerVerificationKitMultitargetSuiteFact
  provider_manifest_fact : BottomLayerVerificationKitProviderManifestFact
  command_stream_facts : Array[BottomLayerVerificationKitCommandStreamFact]
  artifact_facts : Array[BottomLayerVerificationKitFileFact]
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerVerificationKitFileFactPolicyReport {
  schema : String
  kit_schema : String
  status : String
  command_count : Int
  artifact_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  artifact_fact_count : Int
  commands_text_line_count : Int
  commands_text_file_fact_mismatch_count : Int
  commands_text_line_mismatch_count : Int
  multitarget_suite_file_fact_mismatch_count : Int
  provider_manifest_file_fact_mismatch_count : Int
  command_stream_fact_mismatch_count : Int
  artifact_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_kit_digest_sha256 : Bool
  replaces_shell_execution : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn bottom_layer_verification_kit_default_requirement() -> BottomLayerVerificationKitPolicyRequirement {
  {
    allow_failed: false,
    require_ready: true,
    require_no_live_execution: true,
    require_multitarget_suite: true,
    require_provider_manifest: true,
    require_blocked_live_evidence: true,
    require_provider_live_cli_migration: true,
  }
}

///|
pub fn bottom_layer_verification_kit_digest_fact_policy_schema() -> String {
  "isochronon.bottom-layer-live-verification-kit-digest-fact-policy.v1"
}

///|
pub fn bottom_layer_verification_kit_file_fact_policy_schema() -> String {
  "isochronon.bottom-layer-live-verification-kit-file-fact-policy.v1"
}

///|
pub fn bottom_layer_verification_kit_stdout_marker_policy_schema() -> String {
  "isochronon.bottom-layer-live-verification-kit-stdout-marker-policy.v1"
}

///|
pub fn bottom_layer_verification_kit_stdout_marker_default_requirement() -> BottomLayerVerificationKitStdoutMarkerRequirement {
  { require_multitarget_check_pass: true, require_provider_check_pass: true }
}

///|
pub fn bottom_layer_verification_kit_stdout_marker_policy_report(
  records : ArrayView[BottomLayerVerificationKitStdoutRecord],
  requirement? : BottomLayerVerificationKitStdoutMarkerRequirement = bottom_layer_verification_kit_stdout_marker_default_requirement(),
) -> BottomLayerVerificationKitStdoutMarkerPolicyReport {
  {
    schema: bottom_layer_verification_kit_stdout_marker_policy_schema(),
    record_count: records.length(),
    required_record_failure_count: count_stdout_required_record_failures(
      records, requirement,
    ),
    marker_failure_count: count_stdout_marker_failures(records, requirement),
    replaces_stdout_file_read: false,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_verification_kit_policy_report_from_json(
  text : String,
  requirement? : BottomLayerVerificationKitPolicyRequirement = bottom_layer_verification_kit_default_requirement(),
) -> BottomLayerVerificationKitPolicyReport {
  bottom_layer_verification_kit_policy_report_from_json_unchecked(
    text, requirement,
  ) catch {
    _ => bottom_layer_verification_kit_policy_error_report()
  }
}

///|
pub fn bottom_layer_verification_kit_digest_fact_policy_report_from_json(
  text : String,
  facts : BottomLayerVerificationKitDigestFacts,
) -> BottomLayerVerificationKitDigestFactPolicyReport {
  bottom_layer_verification_kit_digest_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => bottom_layer_verification_kit_digest_fact_policy_error_report()
  }
}

///|
pub fn bottom_layer_verification_kit_file_fact_policy_report_from_json(
  text : String,
  facts : BottomLayerVerificationKitFileFacts,
) -> BottomLayerVerificationKitFileFactPolicyReport {
  bottom_layer_verification_kit_file_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => bottom_layer_verification_kit_file_fact_policy_error_report()
  }
}

///|
fn bottom_layer_verification_kit_policy_report_from_json_unchecked(
  text : String,
  requirement : BottomLayerVerificationKitPolicyRequirement,
) -> BottomLayerVerificationKitPolicyReport raise BottomLayerVerificationKitPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerVerificationKitPolicyError::ParseFailed(err.to_string())
  }
  let boundary = json_required_object(parsed, "composition_boundary")
  let multitarget = json_required_object(parsed, "multitarget_suite")
  let provider = json_required_object(parsed, "provider_manifest")
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  let blocked = json_required_array(parsed, "blocked_live_evidence")
  let migrations = json_required_array(parsed, "provider_live_cli_migration")
  let status = json_required_string(parsed, "status")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let may_open_device_now = json_required_bool(parsed, "may_open_device_now")
  let live_evidence_present = json_required_bool(
    parsed, "live_evidence_present",
  )
  let multitarget_status = json_required_string(multitarget, "status")
  let multitarget_count = json_required_int(multitarget, "target_count")
  let provider_status = json_required_string(provider, "status")
  let provider_count = json_required_int(provider, "provider_count")
  let provider_capability_count = json_required_int(
    provider, "capability_count",
  )
  let provider_evidence_slot_count = json_required_int(
    provider, "evidence_slot_count",
  )
  {
    schema: json_required_string(parsed, "schema"),
    status,
    provider_filter: json_required_string(parsed, "provider_filter"),
    target: json_required_string(parsed, "target"),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    blocked_live_evidence_count: blocked.length(),
    provider_live_cli_migration_count: migrations.length(),
    executes_live_io,
    may_open_device_now,
    live_evidence_present,
    multitarget_suite_status: multitarget_status,
    multitarget_suite_target_count: multitarget_count,
    provider_manifest_status: provider_status,
    provider_manifest_provider_count: provider_count,
    provider_manifest_capability_count: provider_capability_count,
    provider_manifest_evidence_slot_count: provider_evidence_slot_count,
    schema_error_count: count_schema_errors(parsed),
    status_policy_failure_count: count_status_policy_failures(
      status, requirement,
    ),
    no_live_policy_failure_count: count_no_live_policy_failures(
      executes_live_io, may_open_device_now, live_evidence_present, requirement,
    ),
    composition_boundary_failure_count: count_composition_boundary_failures(
      boundary,
    ),
    multitarget_policy_failure_count: count_multitarget_policy_failures(
      multitarget_status, multitarget_count, multitarget, requirement,
    ),
    provider_manifest_policy_failure_count: count_provider_manifest_policy_failures(
      provider_status, provider_count, provider_capability_count, provider_evidence_slot_count,
      provider, requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(commands),
    blocked_live_evidence_failure_count: count_blocked_live_evidence_failures(
      blocked, requirement,
    ),
    provider_live_cli_migration_failure_count: count_provider_live_cli_migration_failures(
      migrations, requirement,
    ),
    artifact_shape_failure_count: count_artifact_shape_failures(artifacts),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_stdout_pass_tokens: false,
    live_io_evidence: false,
  }
}

///|
fn bottom_layer_verification_kit_digest_fact_policy_report_from_json_unchecked(
  text : String,
  facts : BottomLayerVerificationKitDigestFacts,
) -> BottomLayerVerificationKitDigestFactPolicyReport raise BottomLayerVerificationKitPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerVerificationKitPolicyError::ParseFailed(err.to_string())
  }
  let multitarget = json_required_object(parsed, "multitarget_suite")
  let provider = json_required_object(parsed, "provider_manifest")
  let blocked = json_required_array(parsed, "blocked_live_evidence")
  let migrations = json_required_array(parsed, "provider_live_cli_migration")
  let source = json_required_string(parsed, "digest_source")
  {
    schema: bottom_layer_verification_kit_digest_fact_policy_schema(),
    kit_schema: json_required_string(parsed, "schema"),
    digest_source_line_count: count_digest_source_lines(source),
    digest_source_shape_failure_count: count_digest_source_shape_failures(
      parsed, source,
    ),
    digest_source_mismatch_count: bool_count(
      source !=
      bottom_layer_verification_kit_expected_digest_source(
        parsed, multitarget, provider, blocked, migrations,
      ),
    ),
    cross_file_digest_mismatch_count: count_cross_file_digest_mismatches(
      multitarget, provider, facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_kit_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn bottom_layer_verification_kit_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : BottomLayerVerificationKitFileFacts,
) -> BottomLayerVerificationKitFileFactPolicyReport raise BottomLayerVerificationKitPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerVerificationKitPolicyError::ParseFailed(err.to_string())
  }
  let multitarget = json_required_object(parsed, "multitarget_suite")
  let provider = json_required_object(parsed, "provider_manifest")
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  {
    schema: bottom_layer_verification_kit_file_fact_policy_schema(),
    kit_schema: json_required_string(parsed, "schema"),
    status: json_required_string(parsed, "status"),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    expected_command_stream_fact_count: commands.length() * 2,
    command_stream_fact_count: facts.command_stream_facts.length(),
    artifact_fact_count: facts.artifact_facts.length(),
    commands_text_line_count: facts.commands_text_lines.length(),
    commands_text_file_fact_mismatch_count: count_kit_commands_text_file_fact_mismatches(
      parsed,
      facts.commands_text_fact,
    ),
    commands_text_line_mismatch_count: count_kit_commands_text_line_mismatches(
      commands,
      facts.commands_text_lines,
    ),
    multitarget_suite_file_fact_mismatch_count: count_kit_multitarget_suite_file_fact_mismatches(
      multitarget,
      facts.multitarget_suite_fact,
    ),
    provider_manifest_file_fact_mismatch_count: count_kit_provider_manifest_file_fact_mismatches(
      provider,
      facts.provider_manifest_fact,
    ),
    command_stream_fact_mismatch_count: count_kit_command_stream_fact_mismatches(
      commands,
      facts.command_stream_facts,
    ),
    artifact_file_fact_mismatch_count: count_kit_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_kit_digest_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_verification_kit_policy_error_report() -> BottomLayerVerificationKitPolicyReport {
  {
    schema: "",
    status: "",
    provider_filter: "",
    target: "",
    command_count: 0,
    artifact_count: 0,
    blocked_live_evidence_count: 0,
    provider_live_cli_migration_count: 0,
    executes_live_io: false,
    may_open_device_now: false,
    live_evidence_present: false,
    multitarget_suite_status: "",
    multitarget_suite_target_count: 0,
    provider_manifest_status: "",
    provider_manifest_provider_count: 0,
    provider_manifest_capability_count: 0,
    provider_manifest_evidence_slot_count: 0,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    composition_boundary_failure_count: 0,
    multitarget_policy_failure_count: 0,
    provider_manifest_policy_failure_count: 0,
    command_shape_failure_count: 0,
    blocked_live_evidence_failure_count: 0,
    provider_live_cli_migration_failure_count: 0,
    artifact_shape_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_stdout_pass_tokens: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_verification_kit_digest_fact_policy_error_report() -> BottomLayerVerificationKitDigestFactPolicyReport {
  {
    schema: bottom_layer_verification_kit_digest_fact_policy_schema(),
    kit_schema: "",
    digest_source_line_count: 0,
    digest_source_shape_failure_count: 0,
    digest_source_mismatch_count: 0,
    cross_file_digest_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_kit_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_verification_kit_file_fact_policy_error_report() -> BottomLayerVerificationKitFileFactPolicyReport {
  {
    schema: bottom_layer_verification_kit_file_fact_policy_schema(),
    kit_schema: "",
    status: "",
    command_count: 0,
    artifact_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    artifact_fact_count: 0,
    commands_text_line_count: 0,
    commands_text_file_fact_mismatch_count: 0,
    commands_text_line_mismatch_count: 0,
    multitarget_suite_file_fact_mismatch_count: 0,
    provider_manifest_file_fact_mismatch_count: 0,
    command_stream_fact_mismatch_count: 0,
    artifact_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_kit_digest_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn BottomLayerVerificationKitStdoutMarkerPolicyReport::passes(
  self : BottomLayerVerificationKitStdoutMarkerPolicyReport,
) -> Bool {
  self.schema == bottom_layer_verification_kit_stdout_marker_policy_schema() &&
  self.required_record_failure_count == 0 &&
  self.marker_failure_count == 0 &&
  !self.replaces_stdout_file_read &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerVerificationKitFileFactPolicyReport::passes(
  self : BottomLayerVerificationKitFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_verification_kit_file_fact_policy_schema() &&
  self.kit_schema == bottom_layer_verification_kit_policy_schema() &&
  is_valid_kit_status(self.status) &&
  self.command_count == 4 &&
  self.artifact_count == 3 &&
  self.command_stream_fact_count == self.expected_command_stream_fact_count &&
  self.artifact_fact_count == 3 &&
  self.commands_text_line_count == self.command_count &&
  self.commands_text_file_fact_mismatch_count == 0 &&
  self.commands_text_line_mismatch_count == 0 &&
  self.multitarget_suite_file_fact_mismatch_count == 0 &&
  self.provider_manifest_file_fact_mismatch_count == 0 &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_kit_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerVerificationKitDigestFactPolicyReport::passes(
  self : BottomLayerVerificationKitDigestFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_verification_kit_digest_fact_policy_schema() &&
  self.kit_schema == bottom_layer_verification_kit_policy_schema() &&
  self.digest_source_line_count == 11 &&
  self.digest_source_shape_failure_count == 0 &&
  self.digest_source_mismatch_count == 0 &&
  self.cross_file_digest_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_kit_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerVerificationKitPolicyReport::passes(
  self : BottomLayerVerificationKitPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_verification_kit_policy_schema() &&
  is_valid_kit_status(self.status) &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.composition_boundary_failure_count == 0 &&
  self.multitarget_policy_failure_count == 0 &&
  self.provider_manifest_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.blocked_live_evidence_failure_count == 0 &&
  self.provider_live_cli_migration_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_cross_file_digest &&
  !self.replaces_stdout_pass_tokens &&
  !self.live_io_evidence
}

///|
fn count_kit_commands_text_file_fact_mismatches(
  kit : Json,
  fact : BottomLayerVerificationKitFileFact,
) -> Int {
  let mut count = 0
  if fact.label != "bottom-layer kit commands text" {
    count += 1
  }
  if fact.path == "" ||
    fact.path != json_string_or_empty(kit, "commands_text_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(kit, "commands_text_sha256") {
    count += 1
  }
  count
}

///|
fn count_kit_commands_text_line_mismatches(
  commands : ArrayView[Json],
  lines : ArrayView[String],
) -> Int {
  let mut count = 0
  if lines.length() != commands.length() {
    count += 1
  }
  let limit = if lines.length() < commands.length() {
    lines.length()
  } else {
    commands.length()
  }
  for index in 0..<limit {
    if lines[index] != json_string_or_empty(commands[index], "command_text") {
      count += 1
    }
  }
  count
}

///|
fn count_kit_multitarget_suite_file_fact_mismatches(
  multitarget : Json,
  fact : BottomLayerVerificationKitMultitargetSuiteFact,
) -> Int {
  let mut count = 0
  if fact.label != "multitarget handoff suite summary" {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(multitarget, "path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(multitarget, "sha256") {
    count += 1
  }
  if fact.digest == "" ||
    fact.digest != json_string_or_empty(multitarget, "digest") {
    count += 1
  }
  if fact.status != "handoff-suite-ready" ||
    fact.status != json_string_or_empty(multitarget, "status") {
    count += 1
  }
  if fact.target_count != json_int_or_default(multitarget, "target_count", -1) ||
    fact.target_count != 3 {
    count += 1
  }
  if fact.executes_live_io || fact.may_open_device_now {
    count += 1
  }
  count
}

///|
fn count_kit_provider_manifest_file_fact_mismatches(
  provider : Json,
  fact : BottomLayerVerificationKitProviderManifestFact,
) -> Int {
  let mut count = 0
  if fact.label != "provider composition contract" {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(provider, "path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(provider, "sha256") {
    count += 1
  }
  if fact.digest == "" ||
    fact.digest != json_string_or_empty(provider, "digest") {
    count += 1
  }
  if fact.status != "provider-composition-ready" ||
    fact.status != json_string_or_empty(provider, "status") {
    count += 1
  }
  if fact.provider_count != json_int_or_default(provider, "provider_count", -1) ||
    fact.provider_count < 1 {
    count += 1
  }
  if fact.capability_count !=
    json_int_or_default(provider, "capability_count", -1) ||
    fact.capability_count < 1 {
    count += 1
  }
  if fact.evidence_slot_count !=
    json_int_or_default(provider, "evidence_slot_count", -1) ||
    fact.evidence_slot_count != fact.capability_count {
    count += 1
  }
  if fact.executes_live_io || fact.may_open_device_now {
    count += 1
  }
  if fact.protocol_stack_dependency != "none" {
    count += 1
  }
  count
}

///|
fn count_kit_command_stream_fact_mismatches(
  commands : ArrayView[Json],
  facts : ArrayView[BottomLayerVerificationKitCommandStreamFact],
) -> Int {
  let mut count = 0
  for command in commands {
    count += count_kit_command_stream_fact_mismatch(command, facts, "stdout")
    count += count_kit_command_stream_fact_mismatch(command, facts, "stderr")
  }
  for fact in facts {
    if !kit_command_stream_fact_has_known_command(fact, commands) {
      count += 1
    }
  }
  count
}

///|
fn count_kit_command_stream_fact_mismatch(
  command : Json,
  facts : ArrayView[BottomLayerVerificationKitCommandStreamFact],
  stream : String,
) -> Int {
  let name = json_string_or_empty(command, "name")
  if count_kit_command_stream_fact(facts, name, stream) != 1 {
    return 1
  }
  match kit_command_stream_fact_by_name(facts, name, stream) {
    Some(fact) => {
      let path_field = if stream == "stdout" {
        "stdout_path"
      } else {
        "stderr_path"
      }
      let bytes_field = if stream == "stdout" {
        "stdout_bytes"
      } else {
        "stderr_bytes"
      }
      let sha_field = if stream == "stdout" {
        "stdout_sha256"
      } else {
        "stderr_sha256"
      }
      let mut count = 0
      if fact.path == "" ||
        fact.path != json_string_or_empty(command, path_field) {
        count += 1
      }
      if !fact.present {
        count += 1
      }
      if fact.bytes != json_int_or_default(command, bytes_field, -1) {
        count += 1
      }
      if fact.sha256 == "" ||
        fact.sha256 != json_string_or_empty(command, sha_field) {
        count += 1
      }
      count
    }
    None => 1
  }
}

///|
fn count_kit_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[BottomLayerVerificationKitFileFact],
) -> Int {
  let mut count = 0
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 ||
      count_kit_artifact_fact(facts, label) != 1 {
      count += 1
    } else {
      match
        (
          kit_artifact_by_label(artifacts, label),
          kit_artifact_fact_by_label(facts, label),
        ) {
        (Some(artifact), Some(fact)) =>
          count += count_kit_artifact_file_fact_mismatch(artifact, fact)
        _ => count += 1
      }
    }
  }
  count
}

///|
fn count_kit_artifact_file_fact_mismatch(
  artifact : Json,
  fact : BottomLayerVerificationKitFileFact,
) -> Int {
  let present = json_bool_or_default(artifact, "present", false)
  let mut count = 0
  if fact.path == "" || fact.path != json_string_or_empty(artifact, "path") {
    count += 1
  }
  if fact.present != present {
    count += 1
  }
  if present {
    if fact.bytes != json_int_or_default(artifact, "bytes", -1) {
      count += 1
    }
    if fact.sha256 == "" ||
      fact.sha256 != json_string_or_empty(artifact, "sha256") {
      count += 1
    }
  } else if fact.bytes != 0 || fact.sha256 != "" {
    count += 1
  }
  count
}

///|
fn count_kit_artifact_fact(
  facts : ArrayView[BottomLayerVerificationKitFileFact],
  label : String,
) -> Int {
  let mut count = 0
  for fact in facts {
    if fact.label == label {
      count += 1
    }
  }
  count
}

///|
fn count_kit_command_stream_fact(
  facts : ArrayView[BottomLayerVerificationKitCommandStreamFact],
  command_name : String,
  stream : String,
) -> Int {
  let mut count = 0
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      count += 1
    }
  }
  count
}

///|
fn kit_artifact_by_label(artifacts : ArrayView[Json], label : String) -> Json? {
  for artifact in artifacts {
    if json_string_or_empty(artifact, "label") == label {
      return Some(artifact)
    }
  }
  None
}

///|
fn kit_artifact_fact_by_label(
  facts : ArrayView[BottomLayerVerificationKitFileFact],
  label : String,
) -> BottomLayerVerificationKitFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn kit_command_stream_fact_by_name(
  facts : ArrayView[BottomLayerVerificationKitCommandStreamFact],
  command_name : String,
  stream : String,
) -> BottomLayerVerificationKitCommandStreamFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn kit_command_stream_fact_has_known_command(
  fact : BottomLayerVerificationKitCommandStreamFact,
  commands : ArrayView[Json],
) -> Bool {
  if !(fact.stream == "stdout" || fact.stream == "stderr") {
    return false
  }
  for command in commands {
    if fact.command_name == json_string_or_empty(command, "name") {
      return true
    }
  }
  false
}

///|
fn count_stdout_required_record_failures(
  records : ArrayView[BottomLayerVerificationKitStdoutRecord],
  requirement : BottomLayerVerificationKitStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_multitarget_check_pass &&
    count_stdout_records_with_label(records, "multitarget_suite_check_stdout") ==
    0 {
    count += 1
  }
  if requirement.require_provider_check_pass &&
    count_stdout_records_with_label(records, "provider_manifest_check_stdout") ==
    0 {
    count += 1
  }
  count
}

///|
fn count_stdout_marker_failures(
  records : ArrayView[BottomLayerVerificationKitStdoutRecord],
  requirement : BottomLayerVerificationKitStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_multitarget_check_pass {
    for record in records {
      if record.label == "multitarget_suite_check_stdout" &&
        !record.stdout.contains(
          "multitarget_link_evidence_handoff_suite_check=PASS",
        ) {
        count += 1
      }
    }
  }
  if requirement.require_provider_check_pass {
    for record in records {
      if record.label == "provider_manifest_check_stdout" &&
        !record.stdout.contains("provider_composition_contract_check=PASS") {
        count += 1
      }
    }
  }
  count
}

///|
fn count_stdout_records_with_label(
  records : ArrayView[BottomLayerVerificationKitStdoutRecord],
  label : String,
) -> Int {
  let mut count = 0
  for record in records {
    if record.label == label {
      count += 1
    }
  }
  count
}

///|
fn bottom_layer_verification_kit_expected_digest_source(
  kit : Json,
  multitarget : Json,
  provider : Json,
  blocked : ArrayView[Json],
  migrations : ArrayView[Json],
) -> String {
  let schema = json_string_or_empty(kit, "schema")
  let status = json_string_or_empty(kit, "status")
  let provider_filter = json_string_or_empty(kit, "provider_filter")
  let target = json_string_or_empty(kit, "target")
  let multitarget_sha256 = json_string_or_empty(multitarget, "sha256")
  let multitarget_digest = json_string_or_empty(multitarget, "digest")
  let provider_sha256 = json_string_or_empty(provider, "sha256")
  let provider_digest = json_string_or_empty(provider, "digest")
  let commands_text_sha256 = json_string_or_empty(kit, "commands_text_sha256")
  let blocked_ids = ids_joined(blocked)
  let migration_ids = ids_joined(migrations)
  [
    "schema=\{schema}",
    "status=\{status}",
    "provider_filter=\{provider_filter}",
    "target=\{target}",
    "multitarget_sha256=\{multitarget_sha256}",
    "multitarget_digest=\{multitarget_digest}",
    "provider_sha256=\{provider_sha256}",
    "provider_digest=\{provider_digest}",
    "commands_text_sha256=\{commands_text_sha256}",
    "blocked=\{blocked_ids}",
    "migration=\{migration_ids}",
  ].join("\n")
}

///|
fn count_digest_source_shape_failures(kit : Json, source : String) -> Int {
  let mut count = 0
  if json_string_or_empty(kit, "schema") !=
    bottom_layer_verification_kit_policy_schema() {
    count += 1
  }
  if json_string_or_empty(kit, "kit_digest") == "" {
    count += 1
  }
  if source == "" {
    count += 1
  }
  if count_digest_source_lines(source) != 11 {
    count += 1
  }
  count
}

///|
fn count_digest_source_lines(source : String) -> Int {
  if source == "" {
    0
  } else {
    source.split("\n").to_array().length()
  }
}

///|
fn count_cross_file_digest_mismatches(
  multitarget : Json,
  provider : Json,
  facts : BottomLayerVerificationKitDigestFacts,
) -> Int {
  let mut count = 0
  if facts.multitarget_digest == "" ||
    facts.multitarget_digest != json_string_or_empty(multitarget, "digest") {
    count += 1
  }
  if facts.provider_digest == "" ||
    facts.provider_digest != json_string_or_empty(provider, "digest") {
    count += 1
  }
  count
}

///|
fn ids_joined(items : ArrayView[Json]) -> String {
  let ids : Array[String] = []
  for item in items {
    ids.push(json_string_or_empty(item, "id"))
  }
  ids.join(",")
}

///|
fn count_schema_errors(kit : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(kit, "schema") !=
    bottom_layer_verification_kit_policy_schema() {
    count += 1
  }
  if !is_valid_kit_status(json_string_or_empty(kit, "status")) {
    count += 1
  }
  if !is_valid_provider_filter(json_string_or_empty(kit, "provider_filter")) {
    count += 1
  }
  if !is_valid_target(json_string_or_empty(kit, "target")) {
    count += 1
  }
  if json_string_or_empty(kit, "workspace_root") == "" ||
    json_string_or_empty(kit, "out_dir") == "" ||
    json_string_or_empty(kit, "commands_text_path") == "" ||
    json_string_or_empty(kit, "commands_text_sha256") == "" ||
    json_string_or_empty(kit, "kit_digest") == "" {
    count += 1
  }
  count
}

///|
fn count_status_policy_failures(
  status : String,
  requirement : BottomLayerVerificationKitPolicyRequirement,
) -> Int {
  let mut count = 0
  if status == "failed" && !requirement.allow_failed {
    count += 1
  }
  if requirement.require_ready && status != "verification-kit-ready" {
    count += 1
  }
  count
}

///|
fn count_no_live_policy_failures(
  executes_live_io : Bool,
  may_open_device_now : Bool,
  live_evidence_present : Bool,
  requirement : BottomLayerVerificationKitPolicyRequirement,
) -> Int {
  if !requirement.require_no_live_execution {
    return 0
  }
  bool_count(executes_live_io) +
  bool_count(may_open_device_now) +
  bool_count(live_evidence_present)
}

///|
fn count_composition_boundary_failures(boundary : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(boundary, "lockwire_protocol_stack_dependency") !=
    "none" {
    count += 1
  }
  if json_string_or_empty(boundary, "protocol_stack_lockwire_dependency") !=
    "none" {
    count += 1
  }
  if json_string_or_empty(boundary, "composition_seam") !=
    "provider bundle composition" {
    count += 1
  }
  if json_string_or_empty(boundary, "provider_bundle_boundary") !=
    "provider_* release modules" {
    count += 1
  }
  count
}

///|
fn count_multitarget_policy_failures(
  status : String,
  target_count : Int,
  multitarget : Json,
  requirement : BottomLayerVerificationKitPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_multitarget_suite {
    if status != "handoff-suite-ready" {
      count += 1
    }
    if target_count != 3 {
      count += 1
    }
  }
  if json_string_or_empty(multitarget, "path") == "" ||
    json_string_or_empty(multitarget, "sha256") == "" ||
    json_string_or_empty(multitarget, "digest") == "" {
    count += 1
  }
  count
}

///|
fn count_provider_manifest_policy_failures(
  status : String,
  provider_count : Int,
  capability_count : Int,
  evidence_slot_count : Int,
  provider : Json,
  requirement : BottomLayerVerificationKitPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_provider_manifest {
    if status != "provider-composition-ready" {
      count += 1
    }
    if provider_count < 1 {
      count += 1
    }
    if capability_count < 1 {
      count += 1
    }
    if evidence_slot_count != capability_count {
      count += 1
    }
  }
  if json_string_or_empty(provider, "path") == "" ||
    json_string_or_empty(provider, "sha256") == "" ||
    json_string_or_empty(provider, "digest") == "" {
    count += 1
  }
  count
}

///|
fn count_command_shape_failures(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  if commands.length() != 4 {
    count += 1
  }
  for spec in expected_command_specs() {
    if count_matching_command(commands, spec) != 1 {
      count += 1
    }
  }
  for command in commands {
    if json_int_or_default(command, "exit_code", -1) != 0 {
      count += 1
    }
    if json_string_or_empty(command, "executable") != "powershell" ||
      json_string_or_empty(command, "command_text") == "" ||
      json_string_or_empty(command, "stdout_path") == "" ||
      json_string_or_empty(command, "stdout_sha256") == "" ||
      json_string_or_empty(command, "stderr_path") == "" ||
      json_string_or_empty(command, "stderr_sha256") == "" {
      count += 1
    }
  }
  count
}

///|
fn count_blocked_live_evidence_failures(
  blocked : ArrayView[Json],
  requirement : BottomLayerVerificationKitPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_blocked_live_evidence {
    for id in required_blocked_live_evidence_ids() {
      if count_blocked_id(blocked, id) != 1 {
        count += 1
      }
    }
  }
  for item in blocked {
    if json_string_or_empty(item, "status") != "blocked" ||
      json_string_or_empty(item, "reason") == "" {
      count += 1
    }
  }
  count
}

///|
fn count_provider_live_cli_migration_failures(
  migrations : ArrayView[Json],
  requirement : BottomLayerVerificationKitPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_provider_live_cli_migration {
    for id in required_provider_live_cli_migration_ids() {
      if count_migration_id(migrations, id) != 1 {
        count += 1
      }
    }
  }
  for migration in migrations {
    let id = json_string_or_empty(migration, "id")
    let target = json_string_or_empty(migration, "to")
    let target_matches = match id {
      "moonecat-list-if-scan" =>
        target == "MoonECAT/isochronon_provider inspect-bus-identity"
      "profinet-dcp-rpc-pcap" => target.has_prefix("AR7 provider_profinet")
      _ => false
    }
    if json_string_or_empty(migration, "from") == "" ||
      !target_matches ||
      json_string_or_empty(migration, "status") != "deferred-no-live" {
      count += 1
    }
  }
  count
}

///|
fn count_artifact_shape_failures(artifacts : ArrayView[Json]) -> Int {
  let mut count = 0
  if artifacts.length() != 3 {
    count += 1
  }
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 {
      count += 1
    }
  }
  for artifact in artifacts {
    if !json_bool_or_default(artifact, "present", false) ||
      json_string_or_empty(artifact, "path") == "" ||
      json_string_or_empty(artifact, "sha256") == "" {
      count += 1
    }
  }
  count
}

///|
fn count_matching_command(
  commands : ArrayView[Json],
  spec : ExpectedKitCommand,
) -> Int {
  let mut count = 0
  for command in commands {
    if json_string_or_empty(command, "name") == spec.name {
      let args = json_string_array_or_empty(command, "args")
      if args_contains(args, spec.script) {
        count += 1
      }
    }
  }
  count
}

///|
fn count_blocked_id(blocked : ArrayView[Json], id : String) -> Int {
  let mut count = 0
  for item in blocked {
    if json_string_or_empty(item, "id") == id {
      count += 1
    }
  }
  count
}

///|
fn count_migration_id(migrations : ArrayView[Json], id : String) -> Int {
  let mut count = 0
  for migration in migrations {
    if json_string_or_empty(migration, "id") == id {
      count += 1
    }
  }
  count
}

///|
fn count_artifact_label(artifacts : ArrayView[Json], label : String) -> Int {
  let mut count = 0
  for artifact in artifacts {
    if json_string_or_empty(artifact, "label") == label {
      count += 1
    }
  }
  count
}

///|
priv struct ExpectedKitCommand {
  name : String
  script : String
}

///|
fn expected_command_specs() -> Array[ExpectedKitCommand] {
  [
    {
      name: "multitarget link evidence handoff suite",
      script: "scripts\\multitarget-link-evidence-handoff-suite.ps1",
    },
    {
      name: "multitarget link evidence handoff suite checker",
      script: "scripts\\check-multitarget-link-evidence-handoff-suite.ps1",
    },
    {
      name: "provider composition contract",
      script: "scripts\\provider-composition-contract.ps1",
    },
    {
      name: "provider composition contract checker",
      script: "scripts\\check-provider-composition-contract.ps1",
    },
  ]
}

///|
fn required_blocked_live_evidence_ids() -> Array[String] {
  [
    "windows-npcap-live", "linux-raw-live", "stm32-threadx-board", "pcap-tshark-oracle",
    "device-interoperability",
  ]
}

///|
fn required_provider_live_cli_migration_ids() -> Array[String] {
  ["moonecat-list-if-scan", "profinet-dcp-rpc-pcap"]
}

///|
fn required_artifact_labels() -> Array[String] {
  [
    "bottom-layer kit commands text", "multitarget handoff suite summary", "provider composition contract",
  ]
}

///|
fn is_valid_kit_status(status : String) -> Bool {
  status == "verification-kit-ready" || status == "failed"
}

///|
fn is_valid_provider_filter(provider : String) -> Bool {
  provider == "all" || provider == "moonecat" || provider == "profinet"
}

///|
fn is_valid_target(target : String) -> Bool {
  target == "wasm-gc" || target == "native" || target == "js"
}

///|
fn args_contains(args : ArrayView[String], value : String) -> Bool {
  args.any(fn(arg) { arg == value })
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise BottomLayerVerificationKitPolicyError {
  match (field, json) {
    ("composition_boundary", { "composition_boundary": Object(_) as value, .. }) =>
      value
    ("multitarget_suite", { "multitarget_suite": Object(_) as value, .. }) =>
      value
    ("provider_manifest", { "provider_manifest": Object(_) as value, .. }) =>
      value
    _ => raise BottomLayerVerificationKitPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise BottomLayerVerificationKitPolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    ("artifacts", { "artifacts": Array(values), .. }) => values
    ("blocked_live_evidence", { "blocked_live_evidence": Array(values), .. }) =>
      values
    (
      "provider_live_cli_migration",
      { "provider_live_cli_migration": Array(values), .. },
    ) => values
    _ => raise BottomLayerVerificationKitPolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise BottomLayerVerificationKitPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise BottomLayerVerificationKitPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise BottomLayerVerificationKitPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(decode_json_string(value, field))
    ("out_dir", { "out_dir": value, .. }) =>
      Some(decode_json_string(value, field))
    ("provider_filter", { "provider_filter": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_path", { "commands_text_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_sha256", { "commands_text_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("kit_digest", { "kit_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest_source", { "digest_source": value, .. }) =>
      Some(decode_json_string(value, field))
    (
      "lockwire_protocol_stack_dependency",
      { "lockwire_protocol_stack_dependency": value, .. },
    ) => Some(decode_json_string(value, field))
    (
      "protocol_stack_lockwire_dependency",
      { "protocol_stack_lockwire_dependency": value, .. },
    ) => Some(decode_json_string(value, field))
    ("protocol_stack_dependency", { "protocol_stack_dependency": value, .. }) =>
      Some(decode_json_string(value, field))
    ("composition_seam", { "composition_seam": value, .. }) =>
      Some(decode_json_string(value, field))
    ("provider_bundle_boundary", { "provider_bundle_boundary": value, .. }) =>
      Some(decode_json_string(value, field))
    ("path", { "path": value, .. }) => Some(decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest", { "digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("executable", { "executable": value, .. }) =>
      Some(decode_json_string(value, field))
    ("command_text", { "command_text": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stdout_path", { "stdout_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stdout_sha256", { "stdout_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_path", { "stderr_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_sha256", { "stderr_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("id", { "id": value, .. }) => Some(decode_json_string(value, field))
    ("reason", { "reason": value, .. }) =>
      Some(decode_json_string(value, field))
    ("from", { "from": value, .. }) => Some(decode_json_string(value, field))
    ("to", { "to": value, .. }) => Some(decode_json_string(value, field))
    ("label", { "label": value, .. }) => Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_int(
  json : Json,
  field : String,
) -> Int raise BottomLayerVerificationKitPolicyError {
  match json_optional_int(json, field) {
    Some(value) => value
    None => raise BottomLayerVerificationKitPolicyError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise BottomLayerVerificationKitPolicyError {
  match (field, json) {
    ("target_count", { "target_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("provider_count", { "provider_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("capability_count", { "capability_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("evidence_slot_count", { "evidence_slot_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("exit_code", { "exit_code": value, .. }) =>
      Some(decode_json_int(value, field))
    ("bytes", { "bytes": value, .. }) => Some(decode_json_int(value, field))
    ("stdout_bytes", { "stdout_bytes": value, .. }) =>
      Some(decode_json_int(value, field))
    ("stderr_bytes", { "stderr_bytes": value, .. }) =>
      Some(decode_json_int(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise BottomLayerVerificationKitPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise BottomLayerVerificationKitPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise BottomLayerVerificationKitPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_now", { "may_open_device_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("live_evidence_present", { "live_evidence_present": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(decode_json_bool(value, field))
    _ => None
  }
}

///|
fn json_string_array_or_empty(json : Json, field : String) -> Array[String] {
  match (json_optional_string_array(json, field) catch { _ => None }) {
    Some(value) => value
    None => []
  }
}

///|
fn json_optional_string_array(
  json : Json,
  field : String,
) -> Array[String]? raise BottomLayerVerificationKitPolicyError {
  match (field, json) {
    ("args", { "args": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    _ => None
  }
}

///|
fn decode_json_string_array(
  values : Array[Json],
  field : String,
) -> Array[String] raise BottomLayerVerificationKitPolicyError {
  let out : Array[String] = []
  for value in values {
    out.push(decode_json_string(value, field))
  }
  out
}

///|
fn json_string_or_empty(json : Json, field : String) -> String {
  match (json_optional_string(json, field) catch { _ => None }) {
    Some(value) => value
    None => ""
  }
}

///|
fn json_int_or_default(json : Json, field : String, default : Int) -> Int {
  match (json_optional_int(json, field) catch { _ => None }) {
    Some(value) => value
    None => default
  }
}

///|
fn json_bool_or_default(json : Json, field : String, default : Bool) -> Bool {
  match (json_optional_bool(json, field) catch { _ => None }) {
    Some(value) => value
    None => default
  }
}

///|
fn decode_json_string(
  json : Json,
  field : String,
) -> String raise BottomLayerVerificationKitPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerVerificationKitPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise BottomLayerVerificationKitPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerVerificationKitPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise BottomLayerVerificationKitPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerVerificationKitPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}
