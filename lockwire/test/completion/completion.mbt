///|
/// MoonBit policy tests for bottom-layer live evidence completion summaries.
///
/// This package owns JSON/policy, stdout-marker, and digest-fact correctness
/// that used to live inside `check-bottom-layer-live-evidence-completion.ps1`.
/// It parses JSON text, explicit stdout text facts, explicit file facts, and
/// explicit cross-file digest/hash facts only; scripts still own file
/// existence, stdout/stderr SHA256, completion digest SHA256, TShark, and real
/// device evidence.

///|
pub fn bottom_layer_live_completion_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-completion.v1"
}

///|
pub(all) suberror BottomLayerLiveCompletionPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct BottomLayerLiveCompletionPolicyRequirement {
  allow_failed : Bool
  require_complete : Bool
  require_blocked : Bool
  require_no_live_execution : Bool
  require_verification_kit : Bool
  require_all_targets : Bool
  require_pcap_artifact_checks : Bool
  require_pcap_tshark_checks : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveCompletionPolicyReport {
  schema : String
  completion_status : String
  target_count : Int
  command_count : Int
  artifact_count : Int
  executes_live_io : Bool
  may_open_device_now : Bool
  live_evidence_required : Bool
  live_evidence_verified : Bool
  verification_kit_present : Bool
  verification_kit_status : String
  passed_target_count : Int
  missing_target_count : Int
  failed_target_count : Int
  not_checked_target_count : Int
  missing_or_blocked_count : Int
  policy_requires_pcap_artifact_checks : Bool
  policy_requires_pcap_tshark_checks : Bool
  policy_requires_windows_npcap_live : Bool
  policy_requires_linux_raw_live : Bool
  policy_requires_stm32_threadx_board : Bool
  schema_error_count : Int
  status_policy_failure_count : Int
  no_live_policy_failure_count : Int
  policy_shape_failure_count : Int
  verification_kit_policy_failure_count : Int
  target_policy_failure_count : Int
  command_shape_failure_count : Int
  artifact_shape_failure_count : Int
  pcap_policy_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_cross_file_digest : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveCompletionStdoutMarkerRequirement {
  require_verification_kit_check_pass : Bool
  require_windows_npcap_guarded_check_pass : Bool
  require_linux_raw_guarded_check_pass : Bool
  require_stm32_threadx_board_check_pass : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveCompletionStdoutRecord {
  label : String
  stdout : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveCompletionStdoutMarkerPolicyReport {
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
pub(all) struct BottomLayerLiveCompletionDigestFacts {
  verification_kit_sha256 : String
  verification_kit_digest : String
  windows_npcap_summary_sha256 : String
  linux_raw_summary_sha256 : String
  stm32_threadx_board_sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveCompletionDigestFactPolicyReport {
  schema : String
  completion_schema : String
  digest_source_line_count : Int
  digest_source_shape_failure_count : Int
  digest_source_mismatch_count : Int
  cross_file_digest_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_completion_digest_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveCompletionFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveCompletionTargetFileFact {
  target : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveCompletionCommandStreamFact {
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveCompletionFileFacts {
  commands_text_fact : BottomLayerLiveCompletionFileFact
  commands_text_lines : Array[String]
  verification_kit_fact : BottomLayerLiveCompletionFileFact
  verification_kit_digest : String
  target_facts : Array[BottomLayerLiveCompletionTargetFileFact]
  command_stream_facts : Array[BottomLayerLiveCompletionCommandStreamFact]
  artifact_facts : Array[BottomLayerLiveCompletionFileFact]
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveCompletionFileFactPolicyReport {
  schema : String
  completion_schema : String
  completion_status : String
  target_count : Int
  command_count : Int
  artifact_count : Int
  target_fact_count : Int
  artifact_fact_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  commands_text_line_count : Int
  commands_text_file_fact_mismatch_count : Int
  commands_text_line_mismatch_count : Int
  verification_kit_file_fact_mismatch_count : Int
  target_file_fact_mismatch_count : Int
  command_stream_fact_mismatch_count : Int
  artifact_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_shell_execution : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn bottom_layer_live_completion_default_requirement() -> BottomLayerLiveCompletionPolicyRequirement {
  {
    allow_failed: false,
    require_complete: false,
    require_blocked: false,
    require_no_live_execution: true,
    require_verification_kit: false,
    require_all_targets: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
}

///|
pub fn bottom_layer_live_completion_complete_requirement() -> BottomLayerLiveCompletionPolicyRequirement {
  {
    allow_failed: false,
    require_complete: true,
    require_blocked: false,
    require_no_live_execution: true,
    require_verification_kit: true,
    require_all_targets: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: true,
  }
}

///|
pub fn bottom_layer_live_completion_blocked_requirement() -> BottomLayerLiveCompletionPolicyRequirement {
  {
    allow_failed: false,
    require_complete: false,
    require_blocked: true,
    require_no_live_execution: true,
    require_verification_kit: false,
    require_all_targets: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
}

///|
pub fn bottom_layer_live_completion_stdout_marker_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-completion-stdout-marker-policy.v1"
}

///|
pub fn bottom_layer_live_completion_digest_fact_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-completion-digest-fact-policy.v1"
}

///|
pub fn bottom_layer_live_completion_file_fact_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-completion-file-fact-policy.v1"
}

///|
pub fn bottom_layer_live_completion_stdout_marker_default_requirement() -> BottomLayerLiveCompletionStdoutMarkerRequirement {
  {
    require_verification_kit_check_pass: true,
    require_windows_npcap_guarded_check_pass: true,
    require_linux_raw_guarded_check_pass: true,
    require_stm32_threadx_board_check_pass: true,
  }
}

///|
pub fn bottom_layer_live_completion_stdout_marker_policy_report(
  records : ArrayView[BottomLayerLiveCompletionStdoutRecord],
  requirement? : BottomLayerLiveCompletionStdoutMarkerRequirement = bottom_layer_live_completion_stdout_marker_default_requirement(),
) -> BottomLayerLiveCompletionStdoutMarkerPolicyReport {
  {
    schema: bottom_layer_live_completion_stdout_marker_policy_schema(),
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
pub fn bottom_layer_live_completion_policy_report_from_json(
  text : String,
  requirement? : BottomLayerLiveCompletionPolicyRequirement = bottom_layer_live_completion_default_requirement(),
) -> BottomLayerLiveCompletionPolicyReport {
  bottom_layer_live_completion_policy_report_from_json_unchecked(
    text, requirement,
  ) catch {
    _ => bottom_layer_live_completion_policy_error_report()
  }
}

///|
pub fn bottom_layer_live_completion_digest_fact_policy_report_from_json(
  text : String,
  facts : BottomLayerLiveCompletionDigestFacts,
) -> BottomLayerLiveCompletionDigestFactPolicyReport {
  bottom_layer_live_completion_digest_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => bottom_layer_live_completion_digest_fact_policy_error_report()
  }
}

///|
pub fn bottom_layer_live_completion_file_fact_policy_report_from_json(
  text : String,
  facts : BottomLayerLiveCompletionFileFacts,
) -> BottomLayerLiveCompletionFileFactPolicyReport {
  bottom_layer_live_completion_file_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => bottom_layer_live_completion_file_fact_policy_error_report()
  }
}

///|
fn bottom_layer_live_completion_policy_report_from_json_unchecked(
  text : String,
  requirement : BottomLayerLiveCompletionPolicyRequirement,
) -> BottomLayerLiveCompletionPolicyReport raise BottomLayerLiveCompletionPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerLiveCompletionPolicyError::ParseFailed(err.to_string())
  }
  let policy = json_required_object(parsed, "policy")
  let verification_kit = json_required_object(parsed, "verification_kit")
  let targets = json_required_array(parsed, "target_evidence")
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  let missing_or_blocked = json_string_array_or_empty(
    parsed, "missing_or_blocked",
  )
  let status = json_required_string(parsed, "completion_status")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let may_open_device_now = json_required_bool(parsed, "may_open_device_now")
  let live_evidence_required = json_required_bool(
    parsed, "live_evidence_required",
  )
  let live_evidence_verified = json_required_bool(
    parsed, "live_evidence_verified",
  )
  let verification_kit_present = json_required_bool(verification_kit, "present")
  let verification_kit_status = json_required_string(verification_kit, "status")
  let policy_requires_pcap_artifact_checks = json_required_bool(
    policy, "require_pcap_artifact_checks",
  )
  let policy_requires_pcap_tshark_checks = json_required_bool(
    policy, "require_pcap_tshark_checks",
  )
  let policy_requires_windows_npcap_live = json_required_bool(
    policy, "require_windows_npcap_live",
  )
  let policy_requires_linux_raw_live = json_required_bool(
    policy, "require_linux_raw_live",
  )
  let policy_requires_stm32_threadx_board = json_required_bool(
    policy, "require_stm32_threadx_board",
  )
  {
    schema: json_required_string(parsed, "schema"),
    completion_status: status,
    target_count: targets.length(),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    executes_live_io,
    may_open_device_now,
    live_evidence_required,
    live_evidence_verified,
    verification_kit_present,
    verification_kit_status,
    passed_target_count: count_targets_by_status(targets, "passed"),
    missing_target_count: count_targets_by_status(targets, "missing"),
    failed_target_count: count_targets_by_status(targets, "failed"),
    not_checked_target_count: count_targets_by_status(targets, "not-checked"),
    missing_or_blocked_count: missing_or_blocked.length(),
    policy_requires_pcap_artifact_checks,
    policy_requires_pcap_tshark_checks,
    policy_requires_windows_npcap_live,
    policy_requires_linux_raw_live,
    policy_requires_stm32_threadx_board,
    schema_error_count: count_schema_errors(parsed),
    status_policy_failure_count: count_status_policy_failures(
      status, live_evidence_verified, targets, requirement,
    ),
    no_live_policy_failure_count: count_no_live_policy_failures(
      executes_live_io, may_open_device_now, requirement,
    ),
    policy_shape_failure_count: count_policy_shape_failures(
      live_evidence_required, policy_requires_windows_npcap_live, policy_requires_linux_raw_live,
      policy_requires_stm32_threadx_board,
    ),
    verification_kit_policy_failure_count: count_verification_kit_policy_failures(
      verification_kit_present, verification_kit_status, status, requirement,
    ),
    target_policy_failure_count: count_target_policy_failures(
      targets, missing_or_blocked, status, requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(
      commands, targets, verification_kit_present, status, requirement,
    ),
    artifact_shape_failure_count: count_artifact_shape_failures(artifacts),
    pcap_policy_failure_count: count_pcap_policy_failures(
      policy_requires_pcap_artifact_checks, policy_requires_pcap_tshark_checks, commands,
      requirement,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
fn bottom_layer_live_completion_digest_fact_policy_report_from_json_unchecked(
  text : String,
  facts : BottomLayerLiveCompletionDigestFacts,
) -> BottomLayerLiveCompletionDigestFactPolicyReport raise BottomLayerLiveCompletionPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerLiveCompletionPolicyError::ParseFailed(err.to_string())
  }
  let kit = json_required_object(parsed, "verification_kit")
  let targets = json_required_array(parsed, "target_evidence")
  let policy = json_required_object(parsed, "policy")
  let source = json_required_string(parsed, "digest_source")
  {
    schema: bottom_layer_live_completion_digest_fact_policy_schema(),
    completion_schema: json_required_string(parsed, "schema"),
    digest_source_line_count: count_digest_source_lines(source),
    digest_source_shape_failure_count: count_digest_source_shape_failures(
      parsed, source,
    ),
    digest_source_mismatch_count: bool_count(
      source !=
      bottom_layer_live_completion_expected_digest_source(
        parsed, kit, policy, targets,
      ),
    ),
    cross_file_digest_mismatch_count: count_cross_file_digest_mismatches(
      kit, targets, facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_completion_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn bottom_layer_live_completion_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : BottomLayerLiveCompletionFileFacts,
) -> BottomLayerLiveCompletionFileFactPolicyReport raise BottomLayerLiveCompletionPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerLiveCompletionPolicyError::ParseFailed(err.to_string())
  }
  let kit = json_required_object(parsed, "verification_kit")
  let targets = json_required_array(parsed, "target_evidence")
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  {
    schema: bottom_layer_live_completion_file_fact_policy_schema(),
    completion_schema: json_required_string(parsed, "schema"),
    completion_status: json_required_string(parsed, "completion_status"),
    target_count: targets.length(),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    target_fact_count: facts.target_facts.length(),
    artifact_fact_count: facts.artifact_facts.length(),
    expected_command_stream_fact_count: commands.length() * 2,
    command_stream_fact_count: facts.command_stream_facts.length(),
    commands_text_line_count: facts.commands_text_lines.length(),
    commands_text_file_fact_mismatch_count: count_completion_commands_text_file_fact_mismatches(
      parsed,
      facts.commands_text_fact,
    ),
    commands_text_line_mismatch_count: count_completion_commands_text_line_mismatches(
      commands,
      facts.commands_text_lines,
    ),
    verification_kit_file_fact_mismatch_count: count_completion_verification_kit_file_fact_mismatches(
      kit,
      facts.verification_kit_fact,
      facts.verification_kit_digest,
    ),
    target_file_fact_mismatch_count: count_completion_target_file_fact_mismatches(
      targets,
      facts.target_facts,
    ),
    command_stream_fact_mismatch_count: count_completion_command_stream_fact_mismatches(
      commands,
      facts.command_stream_facts,
    ),
    artifact_file_fact_mismatch_count: count_completion_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_completion_policy_error_report() -> BottomLayerLiveCompletionPolicyReport {
  {
    schema: "",
    completion_status: "",
    target_count: 0,
    command_count: 0,
    artifact_count: 0,
    executes_live_io: false,
    may_open_device_now: false,
    live_evidence_required: false,
    live_evidence_verified: false,
    verification_kit_present: false,
    verification_kit_status: "",
    passed_target_count: 0,
    missing_target_count: 0,
    failed_target_count: 0,
    not_checked_target_count: 0,
    missing_or_blocked_count: 0,
    policy_requires_pcap_artifact_checks: false,
    policy_requires_pcap_tshark_checks: false,
    policy_requires_windows_npcap_live: false,
    policy_requires_linux_raw_live: false,
    policy_requires_stm32_threadx_board: false,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    policy_shape_failure_count: 0,
    verification_kit_policy_failure_count: 0,
    target_policy_failure_count: 0,
    command_shape_failure_count: 0,
    artifact_shape_failure_count: 0,
    pcap_policy_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_completion_digest_fact_policy_error_report() -> BottomLayerLiveCompletionDigestFactPolicyReport {
  {
    schema: bottom_layer_live_completion_digest_fact_policy_schema(),
    completion_schema: "",
    digest_source_line_count: 0,
    digest_source_shape_failure_count: 0,
    digest_source_mismatch_count: 0,
    cross_file_digest_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_completion_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_completion_file_fact_policy_error_report() -> BottomLayerLiveCompletionFileFactPolicyReport {
  {
    schema: bottom_layer_live_completion_file_fact_policy_schema(),
    completion_schema: "",
    completion_status: "",
    target_count: 0,
    command_count: 0,
    artifact_count: 0,
    target_fact_count: 0,
    artifact_fact_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    commands_text_line_count: 0,
    commands_text_file_fact_mismatch_count: 0,
    commands_text_line_mismatch_count: 0,
    verification_kit_file_fact_mismatch_count: 0,
    target_file_fact_mismatch_count: 0,
    command_stream_fact_mismatch_count: 0,
    artifact_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn BottomLayerLiveCompletionStdoutMarkerPolicyReport::passes(
  self : BottomLayerLiveCompletionStdoutMarkerPolicyReport,
) -> Bool {
  self.schema == bottom_layer_live_completion_stdout_marker_policy_schema() &&
  self.required_record_failure_count == 0 &&
  self.marker_failure_count == 0 &&
  !self.replaces_stdout_file_read &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveCompletionDigestFactPolicyReport::passes(
  self : BottomLayerLiveCompletionDigestFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_completion_digest_fact_policy_schema() &&
  self.completion_schema == bottom_layer_live_completion_policy_schema() &&
  self.digest_source_line_count == 8 &&
  self.digest_source_shape_failure_count == 0 &&
  self.digest_source_mismatch_count == 0 &&
  self.cross_file_digest_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_completion_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveCompletionFileFactPolicyReport::passes(
  self : BottomLayerLiveCompletionFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_completion_file_fact_policy_schema() &&
  self.completion_schema == bottom_layer_live_completion_policy_schema() &&
  is_valid_completion_status(self.completion_status) &&
  self.target_count == 3 &&
  self.target_fact_count == 3 &&
  self.artifact_count == 5 &&
  self.artifact_fact_count == 5 &&
  self.command_stream_fact_count == self.expected_command_stream_fact_count &&
  self.commands_text_line_count == self.command_count &&
  self.commands_text_file_fact_mismatch_count == 0 &&
  self.commands_text_line_mismatch_count == 0 &&
  self.verification_kit_file_fact_mismatch_count == 0 &&
  self.target_file_fact_mismatch_count == 0 &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_shell_execution &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveCompletionPolicyReport::passes(
  self : BottomLayerLiveCompletionPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_completion_policy_schema() &&
  is_valid_completion_status(self.completion_status) &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.policy_shape_failure_count == 0 &&
  self.verification_kit_policy_failure_count == 0 &&
  self.target_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  self.pcap_policy_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_cross_file_digest &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
fn count_completion_commands_text_file_fact_mismatches(
  summary : Json,
  fact : BottomLayerLiveCompletionFileFact,
) -> Int {
  let mut count = 0
  if fact.label != "completion commands text" {
    count += 1
  }
  if fact.path == "" ||
    fact.path != json_string_or_empty(summary, "commands_text_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(summary, "commands_text_sha256") {
    count += 1
  }
  count
}

///|
fn count_completion_commands_text_line_mismatches(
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
fn count_completion_verification_kit_file_fact_mismatches(
  kit : Json,
  fact : BottomLayerLiveCompletionFileFact,
  digest : String,
) -> Int {
  let present = json_bool_or_default(kit, "present", false)
  let mut count = 0
  if fact.label != "bottom-layer verification kit" {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(kit, "path") {
    count += 1
  }
  if present {
    if !fact.present {
      count += 1
    }
    if fact.bytes <= 0 {
      count += 1
    }
    if fact.sha256 == "" || fact.sha256 != json_string_or_empty(kit, "sha256") {
      count += 1
    }
    if digest == "" || digest != json_string_or_empty(kit, "digest") {
      count += 1
    }
  } else if fact.present || fact.bytes != 0 || fact.sha256 != "" || digest != "" {
    count += 1
  }
  count
}

///|
fn count_completion_target_file_fact_mismatches(
  targets : ArrayView[Json],
  facts : ArrayView[BottomLayerLiveCompletionTargetFileFact],
) -> Int {
  let mut count = 0
  for target in required_target_ids() {
    if count_completion_target_fact(facts, target) != 1 ||
      count_target_id(targets, target) != 1 {
      count += 1
    } else {
      match
        (
          completion_target_by_id(targets, target),
          completion_target_fact_by_id(facts, target),
        ) {
        (Some(target_json), Some(fact)) =>
          count += count_completion_target_file_fact_mismatch(target_json, fact)
        _ => count += 1
      }
    }
  }
  count
}

///|
fn count_completion_target_file_fact_mismatch(
  target : Json,
  fact : BottomLayerLiveCompletionTargetFileFact,
) -> Int {
  let present = json_bool_or_default(target, "present", false)
  let mut count = 0
  if fact.path == "" || fact.path != json_string_or_empty(target, "path") {
    count += 1
  }
  if present {
    if !fact.present {
      count += 1
    }
    if fact.bytes != json_int_or_default(target, "bytes", -1) {
      count += 1
    }
    if fact.sha256 == "" ||
      fact.sha256 != json_string_or_empty(target, "sha256") {
      count += 1
    }
  } else if fact.present || fact.bytes != 0 || fact.sha256 != "" {
    count += 1
  }
  count
}

///|
fn count_completion_command_stream_fact_mismatches(
  commands : ArrayView[Json],
  facts : ArrayView[BottomLayerLiveCompletionCommandStreamFact],
) -> Int {
  let mut count = 0
  for command in commands {
    count += count_completion_command_stream_fact_mismatch(
      command, facts, "stdout",
    )
    count += count_completion_command_stream_fact_mismatch(
      command, facts, "stderr",
    )
  }
  for fact in facts {
    if !completion_command_stream_fact_has_known_command(fact, commands) {
      count += 1
    }
  }
  count
}

///|
fn count_completion_command_stream_fact_mismatch(
  command : Json,
  facts : ArrayView[BottomLayerLiveCompletionCommandStreamFact],
  stream : String,
) -> Int {
  let name = json_string_or_empty(command, "name")
  if count_completion_command_stream_fact(facts, name, stream) != 1 {
    return 1
  }
  match completion_command_stream_fact_by_name(facts, name, stream) {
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
fn count_completion_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[BottomLayerLiveCompletionFileFact],
) -> Int {
  let mut count = 0
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 ||
      count_completion_artifact_fact(facts, label) != 1 {
      count += 1
    } else {
      match
        (
          completion_artifact_by_label(artifacts, label),
          completion_artifact_fact_by_label(facts, label),
        ) {
        (Some(artifact), Some(fact)) =>
          count += count_completion_artifact_file_fact_mismatch(artifact, fact)
        _ => count += 1
      }
    }
  }
  count
}

///|
fn count_completion_artifact_file_fact_mismatch(
  artifact : Json,
  fact : BottomLayerLiveCompletionFileFact,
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
fn count_stdout_required_record_failures(
  records : ArrayView[BottomLayerLiveCompletionStdoutRecord],
  requirement : BottomLayerLiveCompletionStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_verification_kit_check_pass &&
    count_stdout_records_with_label(
      records, "bottom_layer_verification_kit_check_stdout",
    ) ==
    0 {
    count += 1
  }
  if requirement.require_windows_npcap_guarded_check_pass &&
    count_stdout_records_with_label(
      records, "windows_npcap_guarded_live_check_stdout",
    ) ==
    0 {
    count += 1
  }
  if requirement.require_linux_raw_guarded_check_pass &&
    count_stdout_records_with_label(
      records, "linux_raw_guarded_live_check_stdout",
    ) ==
    0 {
    count += 1
  }
  if requirement.require_stm32_threadx_board_check_pass &&
    count_stdout_records_with_label(
      records, "stm32_threadx_board_evidence_check_stdout",
    ) ==
    0 {
    count += 1
  }
  count
}

///|
fn count_stdout_marker_failures(
  records : ArrayView[BottomLayerLiveCompletionStdoutRecord],
  requirement : BottomLayerLiveCompletionStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_verification_kit_check_pass {
    for record in records {
      if record.label == "bottom_layer_verification_kit_check_stdout" &&
        !record.stdout.contains("bottom_layer_live_verification_kit_check=PASS") {
        count += 1
      }
    }
  }
  if requirement.require_windows_npcap_guarded_check_pass {
    for record in records {
      if record.label == "windows_npcap_guarded_live_check_stdout" &&
        !record.stdout.contains("guarded_run_check=PASS") {
        count += 1
      }
    }
  }
  if requirement.require_linux_raw_guarded_check_pass {
    for record in records {
      if record.label == "linux_raw_guarded_live_check_stdout" &&
        !record.stdout.contains("guarded_run_check=PASS") {
        count += 1
      }
    }
  }
  if requirement.require_stm32_threadx_board_check_pass {
    for record in records {
      if record.label == "stm32_threadx_board_evidence_check_stdout" &&
        !record.stdout.contains("threadx_board_evidence_summary_check=PASS") {
        count += 1
      }
    }
  }
  count
}

///|
fn count_stdout_records_with_label(
  records : ArrayView[BottomLayerLiveCompletionStdoutRecord],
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
fn bottom_layer_live_completion_expected_digest_source(
  summary : Json,
  kit : Json,
  policy : Json,
  targets : ArrayView[Json],
) -> String {
  let schema = json_string_or_empty(summary, "schema")
  let completion_status = json_string_or_empty(summary, "completion_status")
  let kit_sha256 = json_string_or_empty(kit, "sha256")
  let kit_digest = json_string_or_empty(kit, "digest")
  let require_pcap_artifact_checks = ps_bool_text(
    json_bool_or_default(policy, "require_pcap_artifact_checks", false),
  )
  let require_pcap_tshark_checks = ps_bool_text(
    json_bool_or_default(policy, "require_pcap_tshark_checks", false),
  )
  let target_evidence = target_digest_lines_joined(targets)
  let commands_text_sha256 = json_string_or_empty(
    summary, "commands_text_sha256",
  )
  [
    "schema=\{schema}",
    "completion_status=\{completion_status}",
    "kit_sha256=\{kit_sha256}",
    "kit_digest=\{kit_digest}",
    "require_pcap_artifact_checks=\{require_pcap_artifact_checks}",
    "require_pcap_tshark_checks=\{require_pcap_tshark_checks}",
    "target_evidence=\{target_evidence}",
    "commands_text_sha256=\{commands_text_sha256}",
  ].join("\n")
}

///|
fn count_digest_source_shape_failures(summary : Json, source : String) -> Int {
  let mut count = 0
  if json_string_or_empty(summary, "schema") !=
    bottom_layer_live_completion_policy_schema() {
    count += 1
  }
  if json_string_or_empty(summary, "completion_digest") == "" {
    count += 1
  }
  if source == "" {
    count += 1
  }
  if count_digest_source_lines(source) != 8 {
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
  kit : Json,
  targets : ArrayView[Json],
  facts : BottomLayerLiveCompletionDigestFacts,
) -> Int {
  let mut count = 0
  if facts.verification_kit_sha256 == "" ||
    facts.verification_kit_sha256 != json_string_or_empty(kit, "sha256") {
    count += 1
  }
  if facts.verification_kit_digest == "" ||
    facts.verification_kit_digest != json_string_or_empty(kit, "digest") {
    count += 1
  }
  count += count_target_sha256_fact_mismatch(
    facts.windows_npcap_summary_sha256,
    targets,
    "windows-npcap",
  )
  count += count_target_sha256_fact_mismatch(
    facts.linux_raw_summary_sha256,
    targets,
    "linux-raw",
  )
  count += count_target_sha256_fact_mismatch(
    facts.stm32_threadx_board_sha256,
    targets,
    "stm32-threadx",
  )
  count
}

///|
fn count_target_sha256_fact_mismatch(
  facts_sha256 : String,
  targets : ArrayView[Json],
  target : String,
) -> Int {
  let expected = target_sha256(targets, target)
  if expected == "" {
    bool_count(facts_sha256 != "")
  } else {
    bool_count(facts_sha256 == "" || facts_sha256 != expected)
  }
}

///|
fn target_digest_lines_joined(targets : ArrayView[Json]) -> String {
  let lines : Array[String] = []
  for target in targets {
    let target_id = json_string_or_empty(target, "target")
    let status = json_string_or_empty(target, "status")
    let sha256 = json_string_or_empty(target, "sha256")
    let check_exit_code = json_int_or_default(target, "check_exit_code", -1)
    lines.push("\{target_id}|\{status}|\{sha256}|\{check_exit_code}")
  }
  lines.join(";")
}

///|
fn target_sha256(targets : ArrayView[Json], target_id : String) -> String {
  for target in targets {
    if json_string_or_empty(target, "target") == target_id {
      return json_string_or_empty(target, "sha256")
    }
  }
  ""
}

///|
fn ps_bool_text(value : Bool) -> String {
  if value {
    "True"
  } else {
    "False"
  }
}

///|
fn count_schema_errors(summary : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(summary, "schema") !=
    bottom_layer_live_completion_policy_schema() {
    count += 1
  }
  if !is_valid_completion_status(
      json_string_or_empty(summary, "completion_status"),
    ) {
    count += 1
  }
  if json_string_or_empty(summary, "workspace_root") == "" ||
    json_string_or_empty(summary, "out_dir") == "" ||
    json_string_or_empty(summary, "summary_path") == "" ||
    json_string_or_empty(summary, "commands_text_path") == "" ||
    json_string_or_empty(summary, "commands_text_sha256") == "" ||
    json_string_or_empty(summary, "completion_digest") == "" {
    count += 1
  }
  count
}

///|
fn count_status_policy_failures(
  status : String,
  live_evidence_verified : Bool,
  targets : ArrayView[Json],
  requirement : BottomLayerLiveCompletionPolicyRequirement,
) -> Int {
  let mut count = 0
  if status == "failed" && !requirement.allow_failed {
    count += 1
  }
  if requirement.require_complete && status != "complete" {
    count += 1
  }
  if requirement.require_blocked && status != "blocked-missing-evidence" {
    count += 1
  }
  if requirement.require_complete && !live_evidence_verified {
    count += 1
  }
  if requirement.require_blocked && live_evidence_verified {
    count += 1
  }
  if status == "complete" && !live_evidence_verified {
    count += 1
  }
  if status == "blocked-missing-evidence" && live_evidence_verified {
    count += 1
  }
  if status == "complete" && count_targets_by_status(targets, "passed") != 3 {
    count += 1
  }
  if status == "blocked-missing-evidence" &&
    count_targets_by_status(targets, "passed") == 3 {
    count += 1
  }
  count
}

///|
fn count_no_live_policy_failures(
  executes_live_io : Bool,
  may_open_device_now : Bool,
  requirement : BottomLayerLiveCompletionPolicyRequirement,
) -> Int {
  if !requirement.require_no_live_execution {
    return 0
  }
  bool_count(executes_live_io) + bool_count(may_open_device_now)
}

///|
fn count_policy_shape_failures(
  live_evidence_required : Bool,
  policy_requires_windows_npcap_live : Bool,
  policy_requires_linux_raw_live : Bool,
  policy_requires_stm32_threadx_board : Bool,
) -> Int {
  let mut count = 0
  if !live_evidence_required {
    count += 1
  }
  if !policy_requires_windows_npcap_live {
    count += 1
  }
  if !policy_requires_linux_raw_live {
    count += 1
  }
  if !policy_requires_stm32_threadx_board {
    count += 1
  }
  count
}

///|
fn count_verification_kit_policy_failures(
  present : Bool,
  status : String,
  completion_status : String,
  requirement : BottomLayerLiveCompletionPolicyRequirement,
) -> Int {
  let mut count = 0
  if !is_valid_evidence_status(status) {
    count += 1
  }
  if requirement.require_verification_kit && !present {
    count += 1
  }
  if completion_status == "complete" && (!present || status != "passed") {
    count += 1
  }
  if !present && status == "passed" {
    count += 1
  }
  if present && status == "missing" {
    count += 1
  }
  count
}

///|
fn count_target_policy_failures(
  targets : ArrayView[Json],
  missing_or_blocked : ArrayView[String],
  completion_status : String,
  requirement : BottomLayerLiveCompletionPolicyRequirement,
) -> Int {
  let mut count = 0
  if targets.length() != 3 {
    count += 1
  }
  for target in required_target_ids() {
    if count_target_id(targets, target) != 1 {
      count += 1
    }
  }
  let mut non_passed_count = 0
  for target in targets {
    let status = json_string_or_empty(target, "status")
    let present = json_bool_or_default(target, "present", false)
    if !is_valid_target_status(status) {
      count += 1
    }
    if status != "passed" {
      non_passed_count += 1
    }
    if requirement.require_all_targets && status != "passed" {
      count += 1
    }
    if completion_status == "complete" && status != "passed" {
      count += 1
    }
    if present && status == "missing" {
      count += 1
    }
    if !present && status == "passed" {
      count += 1
    }
    if status == "passed" &&
      json_int_or_default(target, "check_exit_code", -1) != 0 {
      count += 1
    }
  }
  if missing_or_blocked.length() != non_passed_count {
    count += 1
  }
  count
}

///|
fn count_command_shape_failures(
  commands : ArrayView[Json],
  targets : ArrayView[Json],
  verification_kit_present : Bool,
  completion_status : String,
  requirement : BottomLayerLiveCompletionPolicyRequirement,
) -> Int {
  let mut count = 0
  let expected_count = bool_count(verification_kit_present) +
    count_present_targets(targets)
  if commands.length() != expected_count {
    count += 1
  }
  for command in commands {
    let name = json_string_or_empty(command, "name")
    if !is_expected_command_name(name) {
      count += 1
    }
    if json_int_or_default(command, "exit_code", -1) != 0 {
      count += 1
    }
    if json_string_or_empty(command, "stdout_path") == "" ||
      json_string_or_empty(command, "stdout_sha256") == "" ||
      json_string_or_empty(command, "stderr_path") == "" ||
      json_string_or_empty(command, "stderr_sha256") == "" {
      count += 1
    }
    if name == "bottom-layer verification kit checker" &&
      !args_contains(
        json_string_array_or_empty(command, "args"),
        "-RequireBlockedLiveEvidence",
      ) {
      count += 1
    }
    if name.contains("guarded live evidence checker") {
      let args = json_string_array_or_empty(command, "args")
      if !args_contains(args, "-RequireLiveExecution") ||
        !args_contains(args, "-RequireReadyBundle") ||
        !args_contains(args, "-RequireExecutedLiveCommands") {
        count += 1
      }
    }
    if name == "stm32-threadx board evidence checker" &&
      !args_contains(
        json_string_array_or_empty(command, "args"),
        "-RequireCompleteEvidence",
      ) {
      count += 1
    }
  }
  if requirement.require_all_targets || completion_status == "complete" {
    if count_command_name(commands, "bottom-layer verification kit checker") !=
      1 ||
      count_command_name(
        commands, "windows-npcap guarded live evidence checker",
      ) !=
      1 ||
      count_command_name(commands, "linux-raw guarded live evidence checker") !=
      1 ||
      count_command_name(commands, "stm32-threadx board evidence checker") != 1 {
      count += 1
    }
  }
  count
}

///|
fn count_artifact_shape_failures(artifacts : ArrayView[Json]) -> Int {
  let mut count = 0
  if artifacts.length() != 5 {
    count += 1
  }
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 {
      count += 1
    }
  }
  count
}

///|
fn count_pcap_policy_failures(
  policy_requires_pcap_artifact_checks : Bool,
  policy_requires_pcap_tshark_checks : Bool,
  commands : ArrayView[Json],
  requirement : BottomLayerLiveCompletionPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_pcap_artifact_checks &&
    !policy_requires_pcap_artifact_checks {
    count += 1
  }
  if requirement.require_pcap_tshark_checks &&
    !policy_requires_pcap_tshark_checks {
    count += 1
  }
  for command in commands {
    if json_string_or_empty(command, "name").contains(
        "guarded live evidence checker",
      ) {
      let args = json_string_array_or_empty(command, "args")
      if requirement.require_pcap_artifact_checks &&
        !args_contains(args, "-RequirePcapArtifactChecks") {
        count += 1
      }
      if requirement.require_pcap_tshark_checks &&
        !args_contains(args, "-RequirePcapTSharkChecks") {
        count += 1
      }
    }
  }
  count
}

///|
fn count_targets_by_status(targets : ArrayView[Json], status : String) -> Int {
  let mut count = 0
  for target in targets {
    if json_string_or_empty(target, "status") == status {
      count += 1
    }
  }
  count
}

///|
fn count_present_targets(targets : ArrayView[Json]) -> Int {
  let mut count = 0
  for target in targets {
    if json_bool_or_default(target, "present", false) {
      count += 1
    }
  }
  count
}

///|
fn count_target_id(targets : ArrayView[Json], id : String) -> Int {
  let mut count = 0
  for target in targets {
    if json_string_or_empty(target, "target") == id {
      count += 1
    }
  }
  count
}

///|
fn count_command_name(commands : ArrayView[Json], name : String) -> Int {
  let mut count = 0
  for command in commands {
    if json_string_or_empty(command, "name") == name {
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
fn count_completion_target_fact(
  facts : ArrayView[BottomLayerLiveCompletionTargetFileFact],
  target : String,
) -> Int {
  let mut count = 0
  for fact in facts {
    if fact.target == target {
      count += 1
    }
  }
  count
}

///|
fn count_completion_artifact_fact(
  facts : ArrayView[BottomLayerLiveCompletionFileFact],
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
fn count_completion_command_stream_fact(
  facts : ArrayView[BottomLayerLiveCompletionCommandStreamFact],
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
fn completion_target_by_id(targets : ArrayView[Json], id : String) -> Json? {
  for target in targets {
    if json_string_or_empty(target, "target") == id {
      return Some(target)
    }
  }
  None
}

///|
fn completion_target_fact_by_id(
  facts : ArrayView[BottomLayerLiveCompletionTargetFileFact],
  id : String,
) -> BottomLayerLiveCompletionTargetFileFact? {
  for fact in facts {
    if fact.target == id {
      return Some(fact)
    }
  }
  None
}

///|
fn completion_artifact_by_label(
  artifacts : ArrayView[Json],
  label : String,
) -> Json? {
  for artifact in artifacts {
    if json_string_or_empty(artifact, "label") == label {
      return Some(artifact)
    }
  }
  None
}

///|
fn completion_artifact_fact_by_label(
  facts : ArrayView[BottomLayerLiveCompletionFileFact],
  label : String,
) -> BottomLayerLiveCompletionFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn completion_command_stream_fact_by_name(
  facts : ArrayView[BottomLayerLiveCompletionCommandStreamFact],
  command_name : String,
  stream : String,
) -> BottomLayerLiveCompletionCommandStreamFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn completion_command_stream_fact_has_known_command(
  fact : BottomLayerLiveCompletionCommandStreamFact,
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
fn required_target_ids() -> Array[String] {
  ["windows-npcap", "linux-raw", "stm32-threadx"]
}

///|
fn required_artifact_labels() -> Array[String] {
  [
    "completion commands text", "bottom-layer verification kit", "windows-npcap guarded run summary",
    "linux-raw guarded run summary", "stm32-threadx board evidence summary",
  ]
}

///|
fn is_expected_command_name(name : String) -> Bool {
  name == "bottom-layer verification kit checker" ||
  name == "windows-npcap guarded live evidence checker" ||
  name == "linux-raw guarded live evidence checker" ||
  name == "stm32-threadx board evidence checker"
}

///|
fn is_valid_completion_status(status : String) -> Bool {
  status == "complete" ||
  status == "blocked-missing-evidence" ||
  status == "failed"
}

///|
fn is_valid_evidence_status(status : String) -> Bool {
  status == "passed" ||
  status == "missing" ||
  status == "failed" ||
  status == "not-checked"
}

///|
fn is_valid_target_status(status : String) -> Bool {
  is_valid_evidence_status(status)
}

///|
fn args_contains(args : ArrayView[String], value : String) -> Bool {
  args.any(fn(arg) { arg == value })
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise BottomLayerLiveCompletionPolicyError {
  match (field, json) {
    ("policy", { "policy": Object(_) as value, .. }) => value
    ("verification_kit", { "verification_kit": Object(_) as value, .. }) =>
      value
    _ => raise BottomLayerLiveCompletionPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise BottomLayerLiveCompletionPolicyError {
  match (field, json) {
    ("target_evidence", { "target_evidence": Array(values), .. }) => values
    ("commands", { "commands": Array(values), .. }) => values
    ("artifacts", { "artifacts": Array(values), .. }) => values
    _ => raise BottomLayerLiveCompletionPolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise BottomLayerLiveCompletionPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise BottomLayerLiveCompletionPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise BottomLayerLiveCompletionPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("completion_status", { "completion_status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(decode_json_string(value, field))
    ("out_dir", { "out_dir": value, .. }) =>
      Some(decode_json_string(value, field))
    ("summary_path", { "summary_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_path", { "commands_text_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_sha256", { "commands_text_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("completion_digest", { "completion_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest_source", { "digest_source": value, .. }) =>
      Some(decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest", { "digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("path", { "path": value, .. }) => Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("stdout_path", { "stdout_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stdout_sha256", { "stdout_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_path", { "stderr_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_sha256", { "stderr_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("command_text", { "command_text": value, .. }) =>
      Some(decode_json_string(value, field))
    ("label", { "label": value, .. }) => Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise BottomLayerLiveCompletionPolicyError {
  match (field, json) {
    ("bytes", { "bytes": value, .. }) => Some(decode_json_int(value, field))
    ("check_exit_code", { "check_exit_code": value, .. }) =>
      Some(decode_json_int(value, field))
    ("exit_code", { "exit_code": value, .. }) =>
      Some(decode_json_int(value, field))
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
) -> Bool raise BottomLayerLiveCompletionPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise BottomLayerLiveCompletionPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise BottomLayerLiveCompletionPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_now", { "may_open_device_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("live_evidence_required", { "live_evidence_required": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("live_evidence_verified", { "live_evidence_verified": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "require_pcap_artifact_checks",
      { "require_pcap_artifact_checks": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("require_pcap_tshark_checks", { "require_pcap_tshark_checks": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("require_windows_npcap_live", { "require_windows_npcap_live": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("require_linux_raw_live", { "require_linux_raw_live": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("require_stm32_threadx_board", { "require_stm32_threadx_board": value, .. }
    ) => Some(decode_json_bool(value, field))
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
) -> Array[String]? raise BottomLayerLiveCompletionPolicyError {
  match (field, json) {
    ("args", { "args": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    ("missing_or_blocked", { "missing_or_blocked": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    _ => None
  }
}

///|
fn decode_json_string_array(
  values : Array[Json],
  field : String,
) -> Array[String] raise BottomLayerLiveCompletionPolicyError {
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
) -> String raise BottomLayerLiveCompletionPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveCompletionPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise BottomLayerLiveCompletionPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveCompletionPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise BottomLayerLiveCompletionPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveCompletionPolicyError::InvalidField(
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
