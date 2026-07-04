///|
/// MoonBit policy tests for bottom-layer live evidence intake closeout summaries.
///
/// This package owns JSON/policy and stdout-marker correctness that used to
/// live inside `check-bottom-layer-live-evidence-intake-closeout.ps1`. It
/// parses JSON text, explicit stdout text facts, and explicit file/hash facts
/// only; scripts still own file existence, stdout file reading, stdout/stderr
/// SHA256, transcript and completion digest recomputation, closeout digest
/// recomputation, command execution, and real device evidence.

///|
pub fn bottom_layer_live_intake_closeout_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-intake-closeout.v1"
}

///|
pub(all) suberror BottomLayerLiveIntakeCloseoutPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutPolicyRequirement {
  allow_failed : Bool
  require_complete : Bool
  require_blocked : Bool
  require_no_live_execution : Bool
  require_transcript : Bool
  require_completion : Bool
  require_alignment : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutPolicyReport {
  schema : String
  closeout_status : String
  command_count : Int
  artifact_count : Int
  executes_live_io : Bool
  may_open_device_now : Bool
  live_execution_delegated_to_operator : Bool
  live_evidence_verified : Bool
  transcript_present : Bool
  transcript_status : String
  completion_present : Bool
  completion_status : String
  transcript_check_exit_code : Int
  completion_check_exit_code : Int
  completion_summary_path_matches_request : Bool
  schema_error_count : Int
  status_policy_failure_count : Int
  no_live_policy_failure_count : Int
  transcript_policy_failure_count : Int
  completion_policy_failure_count : Int
  alignment_policy_failure_count : Int
  command_shape_failure_count : Int
  artifact_shape_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_cross_file_digest : Bool
  replaces_stdout_pass_tokens : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutStdoutMarkerRequirement {
  require_transcript_check_pass : Bool
  require_completion_check_pass : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutStdoutRecord {
  label : String
  stdout : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutStdoutMarkerPolicyReport {
  schema : String
  record_count : Int
  required_record_failure_count : Int
  marker_failure_count : Int
  replaces_stdout_file_read : Bool
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_cross_file_digest : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutDigestFacts {
  transcript_digest : String
  completion_digest : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutDigestFactPolicyReport {
  schema : String
  closeout_schema : String
  digest_source_line_count : Int
  digest_source_shape_failure_count : Int
  digest_source_mismatch_count : Int
  cross_file_digest_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_closeout_digest_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutCommandStreamFact {
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutFileFacts {
  transcript_fact : BottomLayerLiveIntakeCloseoutFileFact
  transcript_digest : String
  completion_fact : BottomLayerLiveIntakeCloseoutFileFact
  completion_digest : String
  commands_text_fact : BottomLayerLiveIntakeCloseoutFileFact
  commands_text_lines : Array[String]
  command_stream_facts : Array[BottomLayerLiveIntakeCloseoutCommandStreamFact]
  artifact_facts : Array[BottomLayerLiveIntakeCloseoutFileFact]
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveIntakeCloseoutFileFactPolicyReport {
  schema : String
  closeout_schema : String
  closeout_status : String
  command_count : Int
  artifact_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  artifact_fact_count : Int
  transcript_file_fact_mismatch_count : Int
  completion_file_fact_mismatch_count : Int
  commands_text_line_count : Int
  commands_text_file_fact_mismatch_count : Int
  commands_text_line_mismatch_count : Int
  command_stream_fact_mismatch_count : Int
  artifact_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_closeout_digest_sha256 : Bool
  replaces_shell_execution : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn bottom_layer_live_intake_closeout_default_requirement() -> BottomLayerLiveIntakeCloseoutPolicyRequirement {
  {
    allow_failed: false,
    require_complete: false,
    require_blocked: false,
    require_no_live_execution: true,
    require_transcript: true,
    require_completion: true,
    require_alignment: true,
  }
}

///|
pub fn bottom_layer_live_intake_closeout_complete_requirement() -> BottomLayerLiveIntakeCloseoutPolicyRequirement {
  {
    allow_failed: false,
    require_complete: true,
    require_blocked: false,
    require_no_live_execution: true,
    require_transcript: true,
    require_completion: true,
    require_alignment: true,
  }
}

///|
pub fn bottom_layer_live_intake_closeout_blocked_requirement() -> BottomLayerLiveIntakeCloseoutPolicyRequirement {
  {
    allow_failed: false,
    require_complete: false,
    require_blocked: true,
    require_no_live_execution: true,
    require_transcript: true,
    require_completion: true,
    require_alignment: true,
  }
}

///|
pub fn bottom_layer_live_intake_closeout_digest_fact_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-intake-closeout-digest-fact-policy.v1"
}

///|
pub fn bottom_layer_live_intake_closeout_file_fact_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-intake-closeout-file-fact-policy.v1"
}

///|
pub fn bottom_layer_live_intake_closeout_stdout_marker_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-intake-closeout-stdout-marker-policy.v1"
}

///|
pub fn bottom_layer_live_intake_closeout_stdout_marker_default_requirement() -> BottomLayerLiveIntakeCloseoutStdoutMarkerRequirement {
  { require_transcript_check_pass: true, require_completion_check_pass: true }
}

///|
pub fn bottom_layer_live_intake_closeout_stdout_marker_policy_report(
  records : ArrayView[BottomLayerLiveIntakeCloseoutStdoutRecord],
  requirement? : BottomLayerLiveIntakeCloseoutStdoutMarkerRequirement = bottom_layer_live_intake_closeout_stdout_marker_default_requirement(),
) -> BottomLayerLiveIntakeCloseoutStdoutMarkerPolicyReport {
  {
    schema: bottom_layer_live_intake_closeout_stdout_marker_policy_schema(),
    record_count: records.length(),
    required_record_failure_count: count_stdout_required_record_failures(
      records, requirement,
    ),
    marker_failure_count: count_stdout_marker_failures(records, requirement),
    replaces_stdout_file_read: false,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_intake_closeout_policy_report_from_json(
  text : String,
  requirement? : BottomLayerLiveIntakeCloseoutPolicyRequirement = bottom_layer_live_intake_closeout_default_requirement(),
) -> BottomLayerLiveIntakeCloseoutPolicyReport {
  bottom_layer_live_intake_closeout_policy_report_from_json_unchecked(
    text, requirement,
  ) catch {
    _ => bottom_layer_live_intake_closeout_policy_error_report()
  }
}

///|
pub fn bottom_layer_live_intake_closeout_digest_fact_policy_report_from_json(
  text : String,
  facts : BottomLayerLiveIntakeCloseoutDigestFacts,
) -> BottomLayerLiveIntakeCloseoutDigestFactPolicyReport {
  bottom_layer_live_intake_closeout_digest_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => bottom_layer_live_intake_closeout_digest_fact_policy_error_report()
  }
}

///|
pub fn bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
  text : String,
  facts : BottomLayerLiveIntakeCloseoutFileFacts,
) -> BottomLayerLiveIntakeCloseoutFileFactPolicyReport {
  bottom_layer_live_intake_closeout_file_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => bottom_layer_live_intake_closeout_file_fact_policy_error_report()
  }
}

///|
fn bottom_layer_live_intake_closeout_policy_report_from_json_unchecked(
  text : String,
  requirement : BottomLayerLiveIntakeCloseoutPolicyRequirement,
) -> BottomLayerLiveIntakeCloseoutPolicyReport raise BottomLayerLiveIntakeCloseoutPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerLiveIntakeCloseoutPolicyError::ParseFailed(
        err.to_string(),
      )
  }
  let transcript = json_required_object(parsed, "transcript")
  let completion = json_required_object(parsed, "completion")
  let alignment = json_required_object(parsed, "alignment")
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  let schema = json_required_string(parsed, "schema")
  let status = json_required_string(parsed, "closeout_status")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let may_open_device_now = json_required_bool(parsed, "may_open_device_now")
  let live_execution_delegated_to_operator = json_required_bool(
    parsed, "live_execution_delegated_to_operator",
  )
  let live_evidence_verified = json_required_bool(
    parsed, "live_evidence_verified",
  )
  let transcript_present = json_required_bool(transcript, "present")
  let completion_present = json_required_bool(completion, "present")
  let transcript_status = json_required_string(transcript, "status")
  let completion_status = json_required_string(completion, "status")
  let transcript_check_exit_code = json_required_int(
    transcript, "check_exit_code",
  )
  let completion_check_exit_code = json_required_int(
    completion, "check_exit_code",
  )
  let matches_request = json_required_bool(
    alignment, "completion_summary_path_matches_request",
  )
  {
    schema,
    closeout_status: status,
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    executes_live_io,
    may_open_device_now,
    live_execution_delegated_to_operator,
    live_evidence_verified,
    transcript_present,
    transcript_status,
    completion_present,
    completion_status,
    transcript_check_exit_code,
    completion_check_exit_code,
    completion_summary_path_matches_request: matches_request,
    schema_error_count: count_schema_errors(parsed),
    status_policy_failure_count: count_status_policy_failures(
      status, live_evidence_verified, transcript_status, completion_status, requirement,
    ),
    no_live_policy_failure_count: count_no_live_policy_failures(
      executes_live_io, may_open_device_now, live_execution_delegated_to_operator,
      requirement,
    ),
    transcript_policy_failure_count: count_transcript_policy_failures(
      transcript, transcript_present, transcript_status, transcript_check_exit_code,
      status, requirement,
    ),
    completion_policy_failure_count: count_completion_policy_failures(
      completion, completion_present, completion_status, completion_check_exit_code,
      status, requirement,
    ),
    alignment_policy_failure_count: count_alignment_policy_failures(
      alignment, matches_request, requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(
      commands, transcript_status, completion_status,
    ),
    artifact_shape_failure_count: count_artifact_shape_failures(
      artifacts, transcript_present, completion_present,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_stdout_pass_tokens: false,
    live_io_evidence: false,
  }
}

///|
fn bottom_layer_live_intake_closeout_digest_fact_policy_report_from_json_unchecked(
  text : String,
  facts : BottomLayerLiveIntakeCloseoutDigestFacts,
) -> BottomLayerLiveIntakeCloseoutDigestFactPolicyReport raise BottomLayerLiveIntakeCloseoutPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerLiveIntakeCloseoutPolicyError::ParseFailed(
        err.to_string(),
      )
  }
  let transcript = json_required_object(parsed, "transcript")
  let completion = json_required_object(parsed, "completion")
  let alignment = json_required_object(parsed, "alignment")
  let source = json_required_string(parsed, "digest_source")
  {
    schema: bottom_layer_live_intake_closeout_digest_fact_policy_schema(),
    closeout_schema: json_required_string(parsed, "schema"),
    digest_source_line_count: count_digest_source_lines(source),
    digest_source_shape_failure_count: count_digest_source_shape_failures(
      parsed, source,
    ),
    digest_source_mismatch_count: bool_count(
      source !=
      bottom_layer_live_intake_closeout_expected_digest_source(
        parsed, transcript, completion, alignment,
      ),
    ),
    cross_file_digest_mismatch_count: count_cross_file_digest_mismatches(
      transcript, completion, facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_closeout_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn bottom_layer_live_intake_closeout_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : BottomLayerLiveIntakeCloseoutFileFacts,
) -> BottomLayerLiveIntakeCloseoutFileFactPolicyReport raise BottomLayerLiveIntakeCloseoutPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerLiveIntakeCloseoutPolicyError::ParseFailed(
        err.to_string(),
      )
  }
  let transcript = json_required_object(parsed, "transcript")
  let completion = json_required_object(parsed, "completion")
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  {
    schema: bottom_layer_live_intake_closeout_file_fact_policy_schema(),
    closeout_schema: json_required_string(parsed, "schema"),
    closeout_status: json_required_string(parsed, "closeout_status"),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    expected_command_stream_fact_count: commands.length() * 2,
    command_stream_fact_count: facts.command_stream_facts.length(),
    artifact_fact_count: facts.artifact_facts.length(),
    transcript_file_fact_mismatch_count: count_intake_closeout_transcript_file_fact_mismatches(
      transcript,
      facts.transcript_fact,
      facts.transcript_digest,
    ),
    completion_file_fact_mismatch_count: count_intake_closeout_completion_file_fact_mismatches(
      completion,
      facts.completion_fact,
      facts.completion_digest,
    ),
    commands_text_line_count: facts.commands_text_lines.length(),
    commands_text_file_fact_mismatch_count: count_intake_closeout_commands_text_file_fact_mismatches(
      parsed,
      facts.commands_text_fact,
    ),
    commands_text_line_mismatch_count: count_intake_closeout_commands_text_line_mismatches(
      commands,
      facts.commands_text_lines,
    ),
    command_stream_fact_mismatch_count: count_intake_closeout_command_stream_fact_mismatches(
      commands,
      facts.command_stream_facts,
    ),
    artifact_file_fact_mismatch_count: count_intake_closeout_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_closeout_digest_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_intake_closeout_policy_error_report() -> BottomLayerLiveIntakeCloseoutPolicyReport {
  {
    schema: "",
    closeout_status: "",
    command_count: 0,
    artifact_count: 0,
    executes_live_io: false,
    may_open_device_now: false,
    live_execution_delegated_to_operator: false,
    live_evidence_verified: false,
    transcript_present: false,
    transcript_status: "",
    completion_present: false,
    completion_status: "",
    transcript_check_exit_code: -1,
    completion_check_exit_code: -1,
    completion_summary_path_matches_request: false,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    transcript_policy_failure_count: 0,
    completion_policy_failure_count: 0,
    alignment_policy_failure_count: 0,
    command_shape_failure_count: 0,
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
pub fn bottom_layer_live_intake_closeout_digest_fact_policy_error_report() -> BottomLayerLiveIntakeCloseoutDigestFactPolicyReport {
  {
    schema: bottom_layer_live_intake_closeout_digest_fact_policy_schema(),
    closeout_schema: "",
    digest_source_line_count: 0,
    digest_source_shape_failure_count: 0,
    digest_source_mismatch_count: 0,
    cross_file_digest_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_closeout_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_intake_closeout_file_fact_policy_error_report() -> BottomLayerLiveIntakeCloseoutFileFactPolicyReport {
  {
    schema: bottom_layer_live_intake_closeout_file_fact_policy_schema(),
    closeout_schema: "",
    closeout_status: "",
    command_count: 0,
    artifact_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    artifact_fact_count: 0,
    transcript_file_fact_mismatch_count: 0,
    completion_file_fact_mismatch_count: 0,
    commands_text_line_count: 0,
    commands_text_file_fact_mismatch_count: 0,
    commands_text_line_mismatch_count: 0,
    command_stream_fact_mismatch_count: 0,
    artifact_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_closeout_digest_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn BottomLayerLiveIntakeCloseoutPolicyReport::passes(
  self : BottomLayerLiveIntakeCloseoutPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_intake_closeout_policy_schema() &&
  is_valid_closeout_status(self.closeout_status) &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.transcript_policy_failure_count == 0 &&
  self.completion_policy_failure_count == 0 &&
  self.alignment_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_cross_file_digest &&
  !self.replaces_stdout_pass_tokens &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveIntakeCloseoutFileFactPolicyReport::passes(
  self : BottomLayerLiveIntakeCloseoutFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_intake_closeout_file_fact_policy_schema() &&
  self.closeout_schema == bottom_layer_live_intake_closeout_policy_schema() &&
  is_valid_closeout_status(self.closeout_status) &&
  self.command_count == 2 &&
  self.artifact_count == 3 &&
  self.command_stream_fact_count == self.expected_command_stream_fact_count &&
  self.artifact_fact_count == 3 &&
  self.transcript_file_fact_mismatch_count == 0 &&
  self.completion_file_fact_mismatch_count == 0 &&
  self.commands_text_line_count == self.command_count &&
  self.commands_text_file_fact_mismatch_count == 0 &&
  self.commands_text_line_mismatch_count == 0 &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_closeout_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveIntakeCloseoutDigestFactPolicyReport::passes(
  self : BottomLayerLiveIntakeCloseoutDigestFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_intake_closeout_digest_fact_policy_schema() &&
  self.closeout_schema == bottom_layer_live_intake_closeout_policy_schema() &&
  self.digest_source_line_count == 10 &&
  self.digest_source_shape_failure_count == 0 &&
  self.digest_source_mismatch_count == 0 &&
  self.cross_file_digest_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_closeout_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveIntakeCloseoutStdoutMarkerPolicyReport::passes(
  self : BottomLayerLiveIntakeCloseoutStdoutMarkerPolicyReport,
) -> Bool {
  self.schema == bottom_layer_live_intake_closeout_stdout_marker_policy_schema() &&
  self.required_record_failure_count == 0 &&
  self.marker_failure_count == 0 &&
  !self.replaces_stdout_file_read &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_cross_file_digest &&
  !self.live_io_evidence
}

///|
fn count_intake_closeout_transcript_file_fact_mismatches(
  transcript : Json,
  fact : BottomLayerLiveIntakeCloseoutFileFact,
  digest : String,
) -> Int {
  count_intake_closeout_external_summary_file_fact_mismatches(
    transcript, fact, digest, "bottom-layer live evidence transcript",
  )
}

///|
fn count_intake_closeout_completion_file_fact_mismatches(
  completion : Json,
  fact : BottomLayerLiveIntakeCloseoutFileFact,
  digest : String,
) -> Int {
  count_intake_closeout_external_summary_file_fact_mismatches(
    completion, fact, digest, "bottom-layer live evidence completion summary",
  )
}

///|
fn count_intake_closeout_external_summary_file_fact_mismatches(
  summary : Json,
  fact : BottomLayerLiveIntakeCloseoutFileFact,
  digest : String,
  label : String,
) -> Int {
  let present = json_bool_or_default(summary, "present", false)
  let mut count = 0
  if fact.label != label {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(summary, "path") {
    count += 1
  }
  if present {
    if !fact.present {
      count += 1
    }
    if fact.bytes <= 0 {
      count += 1
    }
    if fact.sha256 == "" ||
      fact.sha256 != json_string_or_empty(summary, "sha256") {
      count += 1
    }
    if digest == "" || digest != json_string_or_empty(summary, "digest") {
      count += 1
    }
  } else if fact.present || fact.bytes != 0 || fact.sha256 != "" || digest != "" {
    count += 1
  }
  count
}

///|
fn count_intake_closeout_commands_text_file_fact_mismatches(
  summary : Json,
  fact : BottomLayerLiveIntakeCloseoutFileFact,
) -> Int {
  let mut count = 0
  if fact.label != "intake closeout commands text" {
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
fn count_intake_closeout_commands_text_line_mismatches(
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
fn count_intake_closeout_command_stream_fact_mismatches(
  commands : ArrayView[Json],
  facts : ArrayView[BottomLayerLiveIntakeCloseoutCommandStreamFact],
) -> Int {
  let mut count = 0
  for command in commands {
    count += count_intake_closeout_command_stream_fact_mismatch(
      command, facts, "stdout",
    )
    count += count_intake_closeout_command_stream_fact_mismatch(
      command, facts, "stderr",
    )
  }
  for fact in facts {
    if !intake_closeout_command_stream_fact_has_known_command(fact, commands) {
      count += 1
    }
  }
  count
}

///|
fn count_intake_closeout_command_stream_fact_mismatch(
  command : Json,
  facts : ArrayView[BottomLayerLiveIntakeCloseoutCommandStreamFact],
  stream : String,
) -> Int {
  let name = json_string_or_empty(command, "name")
  if count_intake_closeout_command_stream_fact(facts, name, stream) != 1 {
    return 1
  }
  match intake_closeout_command_stream_fact_by_name(facts, name, stream) {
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
fn count_intake_closeout_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[BottomLayerLiveIntakeCloseoutFileFact],
) -> Int {
  let mut count = 0
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 ||
      count_intake_closeout_artifact_fact(facts, label) != 1 {
      count += 1
    } else {
      match
        (
          intake_closeout_artifact_by_label(artifacts, label),
          intake_closeout_artifact_fact_by_label(facts, label),
        ) {
        (Some(artifact), Some(fact)) =>
          count += count_intake_closeout_artifact_file_fact_mismatch(
            artifact, fact,
          )
        _ => count += 1
      }
    }
  }
  count
}

///|
fn count_intake_closeout_artifact_file_fact_mismatch(
  artifact : Json,
  fact : BottomLayerLiveIntakeCloseoutFileFact,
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
fn count_intake_closeout_artifact_fact(
  facts : ArrayView[BottomLayerLiveIntakeCloseoutFileFact],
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
fn count_intake_closeout_command_stream_fact(
  facts : ArrayView[BottomLayerLiveIntakeCloseoutCommandStreamFact],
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
fn intake_closeout_artifact_by_label(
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
fn intake_closeout_artifact_fact_by_label(
  facts : ArrayView[BottomLayerLiveIntakeCloseoutFileFact],
  label : String,
) -> BottomLayerLiveIntakeCloseoutFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn intake_closeout_command_stream_fact_by_name(
  facts : ArrayView[BottomLayerLiveIntakeCloseoutCommandStreamFact],
  command_name : String,
  stream : String,
) -> BottomLayerLiveIntakeCloseoutCommandStreamFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn intake_closeout_command_stream_fact_has_known_command(
  fact : BottomLayerLiveIntakeCloseoutCommandStreamFact,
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
  records : ArrayView[BottomLayerLiveIntakeCloseoutStdoutRecord],
  requirement : BottomLayerLiveIntakeCloseoutStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_transcript_check_pass &&
    count_stdout_records_with_label(
      records, "intake_closeout_transcript_check_stdout",
    ) ==
    0 {
    count += 1
  }
  if requirement.require_completion_check_pass &&
    count_stdout_records_with_label(
      records, "intake_closeout_completion_check_stdout",
    ) ==
    0 {
    count += 1
  }
  count
}

///|
fn count_stdout_marker_failures(
  records : ArrayView[BottomLayerLiveIntakeCloseoutStdoutRecord],
  requirement : BottomLayerLiveIntakeCloseoutStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_transcript_check_pass {
    for record in records {
      if record.label == "intake_closeout_transcript_check_stdout" &&
        !record.stdout.contains(
          "bottom_layer_live_evidence_transcript_check=PASS",
        ) {
        count += 1
      }
    }
  }
  if requirement.require_completion_check_pass {
    for record in records {
      if record.label == "intake_closeout_completion_check_stdout" &&
        !record.stdout.contains(
          "bottom_layer_live_evidence_completion_check=PASS",
        ) {
        count += 1
      }
    }
  }
  count
}

///|
fn count_stdout_records_with_label(
  records : ArrayView[BottomLayerLiveIntakeCloseoutStdoutRecord],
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
fn bottom_layer_live_intake_closeout_expected_digest_source(
  summary : Json,
  transcript : Json,
  completion : Json,
  alignment : Json,
) -> String {
  let schema = json_string_or_empty(summary, "schema")
  let closeout_status = json_string_or_empty(summary, "closeout_status")
  let transcript_sha256 = json_string_or_empty(transcript, "sha256")
  let transcript_digest = json_string_or_empty(transcript, "digest")
  let transcript_status = json_string_or_empty(transcript, "status")
  let completion_sha256 = json_string_or_empty(completion, "sha256")
  let completion_digest = json_string_or_empty(completion, "digest")
  let completion_status = json_string_or_empty(completion, "status")
  let expected_completion_matches = ps_bool_text(
    json_bool_or_default(
      alignment, "completion_summary_path_matches_request", false,
    ),
  )
  let commands_text_sha256 = json_string_or_empty(
    summary, "commands_text_sha256",
  )
  [
    "schema=\{schema}",
    "closeout_status=\{closeout_status}",
    "transcript_sha256=\{transcript_sha256}",
    "transcript_digest=\{transcript_digest}",
    "transcript_status=\{transcript_status}",
    "completion_sha256=\{completion_sha256}",
    "completion_digest=\{completion_digest}",
    "completion_status=\{completion_status}",
    "expected_completion_matches=\{expected_completion_matches}",
    "commands_text_sha256=\{commands_text_sha256}",
  ].join("\n")
}

///|
fn count_digest_source_shape_failures(summary : Json, source : String) -> Int {
  let mut count = 0
  if json_string_or_empty(summary, "schema") !=
    bottom_layer_live_intake_closeout_policy_schema() {
    count += 1
  }
  if json_string_or_empty(summary, "closeout_digest") == "" {
    count += 1
  }
  if source == "" {
    count += 1
  }
  if count_digest_source_lines(source) != 10 {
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
  transcript : Json,
  completion : Json,
  facts : BottomLayerLiveIntakeCloseoutDigestFacts,
) -> Int {
  let mut count = 0
  if facts.transcript_digest == "" ||
    facts.transcript_digest != json_string_or_empty(transcript, "digest") {
    count += 1
  }
  if facts.completion_digest == "" ||
    facts.completion_digest != json_string_or_empty(completion, "digest") {
    count += 1
  }
  count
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
    bottom_layer_live_intake_closeout_policy_schema() {
    count += 1
  }
  if !is_valid_closeout_status(json_string_or_empty(summary, "closeout_status")) {
    count += 1
  }
  if json_string_or_empty(summary, "workspace_root") == "" ||
    json_string_or_empty(summary, "out_dir") == "" ||
    json_string_or_empty(summary, "summary_path") == "" ||
    json_string_or_empty(summary, "commands_text_path") == "" ||
    json_string_or_empty(summary, "commands_text_sha256") == "" ||
    json_string_or_empty(summary, "closeout_digest") == "" {
    count += 1
  }
  count
}

///|
fn count_status_policy_failures(
  status : String,
  live_evidence_verified : Bool,
  transcript_status : String,
  completion_status : String,
  requirement : BottomLayerLiveIntakeCloseoutPolicyRequirement,
) -> Int {
  let mut count = 0
  if status == "failed" && !requirement.allow_failed {
    count += 1
  }
  if requirement.require_complete && status != "complete" {
    count += 1
  }
  if requirement.require_blocked && status != "blocked-missing-live-evidence" {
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
  if status == "blocked-missing-live-evidence" && live_evidence_verified {
    count += 1
  }
  if status == "complete" &&
    (
      transcript_status != "complete-transcript" ||
      completion_status != "complete"
    ) {
    count += 1
  }
  if status == "blocked-missing-live-evidence" &&
    transcript_status == "complete-transcript" &&
    completion_status == "complete" {
    count += 1
  }
  if requirement.require_complete && requirement.require_blocked {
    count += 1
  }
  count
}

///|
fn count_no_live_policy_failures(
  executes_live_io : Bool,
  may_open_device_now : Bool,
  live_execution_delegated_to_operator : Bool,
  requirement : BottomLayerLiveIntakeCloseoutPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_no_live_execution {
    count += bool_count(executes_live_io)
    count += bool_count(may_open_device_now)
  }
  if !live_execution_delegated_to_operator {
    count += 1
  }
  count
}

///|
fn count_transcript_policy_failures(
  transcript : Json,
  present : Bool,
  status : String,
  check_exit_code : Int,
  closeout_status : String,
  requirement : BottomLayerLiveIntakeCloseoutPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_transcript && !present {
    count += 1
  }
  if present {
    if json_string_or_empty(transcript, "path") == "" ||
      json_string_or_empty(transcript, "sha256") == "" ||
      json_string_or_empty(transcript, "digest") == "" ||
      json_string_or_empty(transcript, "check_command_name") == "" {
      count += 1
    }
    if !is_valid_transcript_status(status) {
      count += 1
    }
    if check_exit_code != 0 {
      count += 1
    }
    if json_string_or_empty(transcript, "check_command_name") !=
      "bottom-layer live evidence transcript checker" {
      count += 1
    }
    if closeout_status == "complete" && status != "complete-transcript" {
      count += 1
    }
  }
  count
}

///|
fn count_completion_policy_failures(
  completion : Json,
  present : Bool,
  status : String,
  check_exit_code : Int,
  closeout_status : String,
  requirement : BottomLayerLiveIntakeCloseoutPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_completion && !present {
    count += 1
  }
  if present {
    if json_string_or_empty(completion, "path") == "" ||
      json_string_or_empty(completion, "sha256") == "" ||
      json_string_or_empty(completion, "digest") == "" ||
      json_string_or_empty(completion, "check_command_name") == "" {
      count += 1
    }
    if !is_valid_completion_status(status) {
      count += 1
    }
    if check_exit_code != 0 {
      count += 1
    }
    if json_string_or_empty(completion, "check_command_name") !=
      "bottom-layer live evidence completion checker" {
      count += 1
    }
    if closeout_status == "complete" && status != "complete" {
      count += 1
    }
  }
  count
}

///|
fn count_alignment_policy_failures(
  alignment : Json,
  matches_request : Bool,
  requirement : BottomLayerLiveIntakeCloseoutPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_alignment && !matches_request {
    count += 1
  }
  if matches_request {
    if json_string_or_empty(alignment, "request_path") == "" ||
      json_string_or_empty(alignment, "request_digest") == "" ||
      json_string_or_empty(alignment, "expected_completion_summary_path") == "" ||
      json_string_or_empty(
        alignment, "expected_completion_summary_resolved_path",
      ) ==
      "" {
      count += 1
    }
  }
  count
}

///|
fn count_command_shape_failures(
  commands : ArrayView[Json],
  transcript_status : String,
  completion_status : String,
) -> Int {
  let mut count = 0
  if commands.length() != 2 {
    count += 1
  }
  for spec in expected_command_specs(transcript_status, completion_status) {
    if count_matching_command(commands, spec) != 1 {
      count += 1
    }
  }
  for command in commands {
    if json_int_or_default(command, "exit_code", -1) != 0 {
      count += 1
    }
    if json_string_or_empty(command, "executable") == "" ||
      json_string_or_empty(command, "command_text") == "" ||
      json_string_or_empty(command, "stdout_path") == "" ||
      json_string_or_empty(command, "stdout_sha256") == "" ||
      json_string_or_empty(command, "stderr_path") == "" ||
      json_string_or_empty(command, "stderr_sha256") == "" {
      count += 1
    }
    let args = json_string_array_or_empty(command, "args")
    let name = json_string_or_empty(command, "name")
    if name == "bottom-layer live evidence transcript checker" {
      if !args_contains(
          args, "scripts\\check-bottom-layer-live-evidence-transcript.ps1",
        ) ||
        !args_contains(args, "-RequireNoLiveExecution") ||
        !args_contains(args, "-RequireRequest") {
        count += 1
      }
    } else if name == "bottom-layer live evidence completion checker" {
      if !args_contains(
          args, "scripts\\check-bottom-layer-live-evidence-completion.ps1",
        ) ||
        !args_contains(args, "-RequireNoLiveExecution") ||
        !args_contains(args, "-RequireVerificationKit") {
        count += 1
      }
    } else {
      count += 1
    }
  }
  count
}

///|
fn count_artifact_shape_failures(
  artifacts : ArrayView[Json],
  transcript_present : Bool,
  completion_present : Bool,
) -> Int {
  let mut count = 0
  if artifacts.length() != 3 {
    count += 1
  }
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 {
      count += 1
    }
  }
  if transcript_present !=
    artifact_label_is_present(
      artifacts, "bottom-layer live evidence transcript",
    ) {
    count += 1
  }
  if completion_present !=
    artifact_label_is_present(
      artifacts, "bottom-layer live evidence completion summary",
    ) {
    count += 1
  }
  if !artifact_label_is_present(artifacts, "intake closeout commands text") {
    count += 1
  }
  for artifact in artifacts {
    if json_bool_or_default(artifact, "present", false) &&
      (
        json_string_or_empty(artifact, "path") == "" ||
        json_string_or_empty(artifact, "sha256") == ""
      ) {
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
fn artifact_label_is_present(
  artifacts : ArrayView[Json],
  label : String,
) -> Bool {
  for artifact in artifacts {
    if json_string_or_empty(artifact, "label") == label {
      return json_bool_or_default(artifact, "present", false)
    }
  }
  false
}

///|
fn count_matching_command(
  commands : ArrayView[Json],
  spec : ExpectedCloseoutCommand,
) -> Int {
  let mut count = 0
  for command in commands {
    if json_string_or_empty(command, "name") == spec.name &&
      args_contains(json_string_array_or_empty(command, "args"), spec.mode_arg) {
      count += 1
    }
  }
  count
}

///|
priv struct ExpectedCloseoutCommand {
  name : String
  mode_arg : String
}

///|
fn expected_command_specs(
  transcript_status : String,
  completion_status : String,
) -> Array[ExpectedCloseoutCommand] {
  [
    {
      name: "bottom-layer live evidence transcript checker",
      mode_arg: if transcript_status == "complete-transcript" {
        "-RequireCompleteTranscript"
      } else {
        "-RequirePendingTemplate"
      },
    },
    {
      name: "bottom-layer live evidence completion checker",
      mode_arg: if completion_status == "complete" {
        "-RequireComplete"
      } else {
        "-RequireBlocked"
      },
    },
  ]
}

///|
fn required_artifact_labels() -> Array[String] {
  [
    "bottom-layer live evidence transcript", "bottom-layer live evidence completion summary",
    "intake closeout commands text",
  ]
}

///|
fn is_valid_closeout_status(status : String) -> Bool {
  status == "complete" ||
  status == "blocked-missing-live-evidence" ||
  status == "failed"
}

///|
fn is_valid_transcript_status(status : String) -> Bool {
  status == "pending-operator-evidence" || status == "complete-transcript"
}

///|
fn is_valid_completion_status(status : String) -> Bool {
  status == "complete" ||
  status == "blocked-missing-evidence" ||
  status == "failed"
}

///|
fn args_contains(args : ArrayView[String], value : String) -> Bool {
  args.any(fn(arg) { arg == value })
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise BottomLayerLiveIntakeCloseoutPolicyError {
  match (field, json) {
    ("transcript", { "transcript": Object(_) as value, .. }) => value
    ("completion", { "completion": Object(_) as value, .. }) => value
    ("alignment", { "alignment": Object(_) as value, .. }) => value
    _ => raise BottomLayerLiveIntakeCloseoutPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise BottomLayerLiveIntakeCloseoutPolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    ("artifacts", { "artifacts": Array(values), .. }) => values
    _ => raise BottomLayerLiveIntakeCloseoutPolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise BottomLayerLiveIntakeCloseoutPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise BottomLayerLiveIntakeCloseoutPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise BottomLayerLiveIntakeCloseoutPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("closeout_status", { "closeout_status": value, .. }) =>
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
    ("closeout_digest", { "closeout_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest_source", { "digest_source": value, .. }) =>
      Some(decode_json_string(value, field))
    ("path", { "path": value, .. }) => Some(decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest", { "digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("check_command_name", { "check_command_name": value, .. }) =>
      Some(decode_json_string(value, field))
    ("request_path", { "request_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("request_digest", { "request_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    (
      "expected_completion_summary_path",
      { "expected_completion_summary_path": value, .. },
    ) => Some(decode_json_string(value, field))
    (
      "expected_completion_summary_resolved_path",
      { "expected_completion_summary_resolved_path": value, .. },
    ) => Some(decode_json_string(value, field))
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
    ("label", { "label": value, .. }) => Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_int(
  json : Json,
  field : String,
) -> Int raise BottomLayerLiveIntakeCloseoutPolicyError {
  match json_optional_int(json, field) {
    Some(value) => value
    None => raise BottomLayerLiveIntakeCloseoutPolicyError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise BottomLayerLiveIntakeCloseoutPolicyError {
  match (field, json) {
    ("check_exit_code", { "check_exit_code": value, .. }) =>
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
) -> Bool raise BottomLayerLiveIntakeCloseoutPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise BottomLayerLiveIntakeCloseoutPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise BottomLayerLiveIntakeCloseoutPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_now", { "may_open_device_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "live_execution_delegated_to_operator",
      { "live_execution_delegated_to_operator": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("live_evidence_verified", { "live_evidence_verified": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "completion_summary_path_matches_request",
      { "completion_summary_path_matches_request": value, .. },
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
) -> Array[String]? raise BottomLayerLiveIntakeCloseoutPolicyError {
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
) -> Array[String] raise BottomLayerLiveIntakeCloseoutPolicyError {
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
) -> String raise BottomLayerLiveIntakeCloseoutPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveIntakeCloseoutPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise BottomLayerLiveIntakeCloseoutPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveIntakeCloseoutPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise BottomLayerLiveIntakeCloseoutPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveIntakeCloseoutPolicyError::InvalidField(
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
