///|
/// MoonBit policy tests for bottom-layer live evidence transcripts.
///
/// This package owns JSON/policy, stdout-marker, digest-fact, and file-fact
/// correctness that used to live inside
/// `check-bottom-layer-live-evidence-transcript.ps1`. It parses JSON text,
/// explicit stdout text facts, explicit file/hash facts, and explicit
/// cross-file request facts only; scripts still own file existence,
/// stdout/stderr SHA256, transcript digest SHA256, operator execution, TShark,
/// and real device evidence.

///|
pub fn bottom_layer_live_transcript_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-transcript.v1"
}

///|
pub(all) suberror BottomLayerLiveTranscriptPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct BottomLayerLiveTranscriptPolicyRequirement {
  require_no_live_execution : Bool
  require_pending_template : Bool
  require_complete_transcript : Bool
  require_request : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveTranscriptPolicyReport {
  schema : String
  status : String
  command_slot_count : Int
  artifact_count : Int
  executed_slot_count : Int
  live_expected_slot_count : Int
  request_present : Bool
  expected_artifact_count : Int
  produced_artifact_count : Int
  schema_error_count : Int
  status_policy_failure_count : Int
  no_live_policy_failure_count : Int
  request_policy_failure_count : Int
  slot_shape_failure_count : Int
  pending_template_policy_failure_count : Int
  complete_transcript_policy_failure_count : Int
  artifact_shape_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_request_digest : Bool
  replaces_stdout_pass_tokens : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveTranscriptStdoutMarkerRequirement {
  require_windows_npcap_guarded_check_pass : Bool
  require_linux_raw_guarded_check_pass : Bool
  require_stm32_threadx_board_check_pass : Bool
  require_completion_check_pass : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveTranscriptStdoutRecord {
  label : String
  stdout : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveTranscriptStdoutMarkerPolicyReport {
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
pub(all) struct BottomLayerLiveTranscriptDigestFacts {
  request_sha256 : String
  request_digest : String
  request_commands_text_sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveTranscriptDigestFactPolicyReport {
  schema : String
  transcript_schema : String
  digest_source_line_count : Int
  digest_source_shape_failure_count : Int
  digest_source_mismatch_count : Int
  cross_file_digest_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_transcript_digest_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveTranscriptFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveTranscriptCommandStreamFact {
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveTranscriptProducedArtifactFact {
  command_name : String
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveTranscriptFileFacts {
  request_fact : BottomLayerLiveTranscriptFileFact
  request_digest : String
  request_commands_text_fact : BottomLayerLiveTranscriptFileFact
  request_commands_text_lines : Array[String]
  transcript_commands_text_fact : BottomLayerLiveTranscriptFileFact
  transcript_commands_text_lines : Array[String]
  command_stream_facts : Array[BottomLayerLiveTranscriptCommandStreamFact]
  produced_artifact_facts : Array[BottomLayerLiveTranscriptProducedArtifactFact]
  artifact_facts : Array[BottomLayerLiveTranscriptFileFact]
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveTranscriptFileFactPolicyReport {
  schema : String
  transcript_schema : String
  status : String
  command_slot_count : Int
  artifact_count : Int
  request_present : Bool
  executed_slot_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  expected_produced_artifact_fact_count : Int
  produced_artifact_fact_count : Int
  artifact_fact_count : Int
  request_file_fact_mismatch_count : Int
  request_commands_text_file_fact_mismatch_count : Int
  request_commands_text_line_count : Int
  request_commands_text_line_mismatch_count : Int
  transcript_commands_text_file_fact_mismatch_count : Int
  transcript_commands_text_line_count : Int
  transcript_commands_text_line_mismatch_count : Int
  command_stream_fact_mismatch_count : Int
  produced_artifact_file_fact_mismatch_count : Int
  artifact_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_transcript_digest_sha256 : Bool
  replaces_shell_execution : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn bottom_layer_live_transcript_default_requirement() -> BottomLayerLiveTranscriptPolicyRequirement {
  {
    require_no_live_execution: true,
    require_pending_template: false,
    require_complete_transcript: false,
    require_request: false,
  }
}

///|
pub fn bottom_layer_live_transcript_pending_requirement() -> BottomLayerLiveTranscriptPolicyRequirement {
  {
    require_no_live_execution: true,
    require_pending_template: true,
    require_complete_transcript: false,
    require_request: true,
  }
}

///|
pub fn bottom_layer_live_transcript_complete_requirement() -> BottomLayerLiveTranscriptPolicyRequirement {
  {
    require_no_live_execution: true,
    require_pending_template: false,
    require_complete_transcript: true,
    require_request: true,
  }
}

///|
pub fn bottom_layer_live_transcript_stdout_marker_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-transcript-stdout-marker-policy.v1"
}

///|
pub fn bottom_layer_live_transcript_digest_fact_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-transcript-digest-fact-policy.v1"
}

///|
pub fn bottom_layer_live_transcript_file_fact_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-transcript-file-fact-policy.v1"
}

///|
pub fn bottom_layer_live_transcript_stdout_marker_default_requirement() -> BottomLayerLiveTranscriptStdoutMarkerRequirement {
  {
    require_windows_npcap_guarded_check_pass: true,
    require_linux_raw_guarded_check_pass: true,
    require_stm32_threadx_board_check_pass: true,
    require_completion_check_pass: true,
  }
}

///|
pub fn bottom_layer_live_transcript_stdout_marker_policy_report(
  records : ArrayView[BottomLayerLiveTranscriptStdoutRecord],
  requirement? : BottomLayerLiveTranscriptStdoutMarkerRequirement = bottom_layer_live_transcript_stdout_marker_default_requirement(),
) -> BottomLayerLiveTranscriptStdoutMarkerPolicyReport {
  {
    schema: bottom_layer_live_transcript_stdout_marker_policy_schema(),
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
pub fn bottom_layer_live_transcript_policy_report_from_json(
  text : String,
  requirement? : BottomLayerLiveTranscriptPolicyRequirement = bottom_layer_live_transcript_default_requirement(),
) -> BottomLayerLiveTranscriptPolicyReport {
  bottom_layer_live_transcript_policy_report_from_json_unchecked(
    text, requirement,
  ) catch {
    _ => bottom_layer_live_transcript_policy_error_report()
  }
}

///|
pub fn bottom_layer_live_transcript_digest_fact_policy_report_from_json(
  text : String,
  facts : BottomLayerLiveTranscriptDigestFacts,
) -> BottomLayerLiveTranscriptDigestFactPolicyReport {
  bottom_layer_live_transcript_digest_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => bottom_layer_live_transcript_digest_fact_policy_error_report()
  }
}

///|
pub fn bottom_layer_live_transcript_file_fact_policy_report_from_json(
  text : String,
  facts : BottomLayerLiveTranscriptFileFacts,
) -> BottomLayerLiveTranscriptFileFactPolicyReport {
  bottom_layer_live_transcript_file_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => bottom_layer_live_transcript_file_fact_policy_error_report()
  }
}

///|
fn bottom_layer_live_transcript_policy_report_from_json_unchecked(
  text : String,
  requirement : BottomLayerLiveTranscriptPolicyRequirement,
) -> BottomLayerLiveTranscriptPolicyReport raise BottomLayerLiveTranscriptPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerLiveTranscriptPolicyError::ParseFailed(err.to_string())
  }
  let request = json_required_object(parsed, "request")
  let slots = json_required_array(parsed, "command_slots")
  let artifacts = json_required_array(parsed, "artifacts")
  let status = json_required_string(parsed, "status")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let may_open_device_now = json_required_bool(parsed, "may_open_device_now")
  let live_execution_delegated_to_operator = json_required_bool(
    parsed, "live_execution_delegated_to_operator",
  )
  let request_present = json_required_bool(request, "present")
  {
    schema: json_required_string(parsed, "schema"),
    status,
    command_slot_count: slots.length(),
    artifact_count: artifacts.length(),
    executed_slot_count: count_executed_slots(slots),
    live_expected_slot_count: count_live_expected_slots(slots),
    request_present,
    expected_artifact_count: count_expected_artifacts(slots),
    produced_artifact_count: count_produced_artifacts(slots),
    schema_error_count: count_schema_errors(parsed),
    status_policy_failure_count: count_status_policy_failures(
      status, requirement,
    ),
    no_live_policy_failure_count: count_no_live_policy_failures(
      executes_live_io, may_open_device_now, live_execution_delegated_to_operator,
      requirement,
    ),
    request_policy_failure_count: count_request_policy_failures(
      request, request_present, requirement,
    ),
    slot_shape_failure_count: count_slot_shape_failures(slots),
    pending_template_policy_failure_count: count_pending_template_failures(
      slots, requirement,
    ),
    complete_transcript_policy_failure_count: count_complete_transcript_failures(
      slots, requirement,
    ),
    artifact_shape_failure_count: count_artifact_shape_failures(artifacts),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_request_digest: false,
    replaces_stdout_pass_tokens: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
fn bottom_layer_live_transcript_digest_fact_policy_report_from_json_unchecked(
  text : String,
  facts : BottomLayerLiveTranscriptDigestFacts,
) -> BottomLayerLiveTranscriptDigestFactPolicyReport raise BottomLayerLiveTranscriptPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerLiveTranscriptPolicyError::ParseFailed(err.to_string())
  }
  let request = json_required_object(parsed, "request")
  let slots = json_required_array(parsed, "command_slots")
  let source = json_required_string(parsed, "digest_source")
  {
    schema: bottom_layer_live_transcript_digest_fact_policy_schema(),
    transcript_schema: json_required_string(parsed, "schema"),
    digest_source_line_count: count_digest_source_lines(source),
    digest_source_shape_failure_count: count_digest_source_shape_failures(
      parsed, slots, source,
    ),
    digest_source_mismatch_count: bool_count(
      source !=
      bottom_layer_live_transcript_expected_digest_source(
        parsed, request, slots,
      ),
    ),
    cross_file_digest_mismatch_count: count_cross_file_digest_mismatches(
      request, facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_transcript_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn bottom_layer_live_transcript_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : BottomLayerLiveTranscriptFileFacts,
) -> BottomLayerLiveTranscriptFileFactPolicyReport raise BottomLayerLiveTranscriptPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise BottomLayerLiveTranscriptPolicyError::ParseFailed(err.to_string())
  }
  let request = json_required_object(parsed, "request")
  let slots = json_required_array(parsed, "command_slots")
  let artifacts = json_required_array(parsed, "artifacts")
  let status = json_required_string(parsed, "status")
  {
    schema: bottom_layer_live_transcript_file_fact_policy_schema(),
    transcript_schema: json_required_string(parsed, "schema"),
    status,
    command_slot_count: slots.length(),
    artifact_count: artifacts.length(),
    request_present: json_required_bool(request, "present"),
    executed_slot_count: count_executed_slots(slots),
    expected_command_stream_fact_count: count_executed_slots(slots) * 2,
    command_stream_fact_count: facts.command_stream_facts.length(),
    expected_produced_artifact_fact_count: count_expected_produced_artifact_facts(
      slots,
    ),
    produced_artifact_fact_count: facts.produced_artifact_facts.length(),
    artifact_fact_count: facts.artifact_facts.length(),
    request_file_fact_mismatch_count: count_transcript_request_file_fact_mismatches(
      request,
      facts.request_fact,
      facts.request_digest,
    ),
    request_commands_text_file_fact_mismatch_count: count_transcript_request_commands_text_file_fact_mismatches(
      request,
      facts.request_commands_text_fact,
    ),
    request_commands_text_line_count: facts.request_commands_text_lines.length(),
    request_commands_text_line_mismatch_count: count_request_commands_text_line_mismatches(
      request,
      slots,
      facts.request_commands_text_lines,
    ),
    transcript_commands_text_file_fact_mismatch_count: count_transcript_commands_text_file_fact_mismatches(
      parsed,
      facts.transcript_commands_text_fact,
    ),
    transcript_commands_text_line_count: facts.transcript_commands_text_lines.length(),
    transcript_commands_text_line_mismatch_count: count_transcript_commands_text_line_mismatches(
      slots,
      facts.transcript_commands_text_lines,
    ),
    command_stream_fact_mismatch_count: count_transcript_command_stream_fact_mismatches(
      slots,
      facts.command_stream_facts,
    ),
    produced_artifact_file_fact_mismatch_count: count_transcript_produced_artifact_file_fact_mismatches(
      slots,
      facts.produced_artifact_facts,
    ),
    artifact_file_fact_mismatch_count: count_transcript_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_transcript_digest_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_transcript_policy_error_report() -> BottomLayerLiveTranscriptPolicyReport {
  {
    schema: "",
    status: "",
    command_slot_count: 0,
    artifact_count: 0,
    executed_slot_count: 0,
    live_expected_slot_count: 0,
    request_present: false,
    expected_artifact_count: 0,
    produced_artifact_count: 0,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    request_policy_failure_count: 0,
    slot_shape_failure_count: 0,
    pending_template_policy_failure_count: 0,
    complete_transcript_policy_failure_count: 0,
    artifact_shape_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_request_digest: false,
    replaces_stdout_pass_tokens: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_transcript_digest_fact_policy_error_report() -> BottomLayerLiveTranscriptDigestFactPolicyReport {
  {
    schema: bottom_layer_live_transcript_digest_fact_policy_schema(),
    transcript_schema: "",
    digest_source_line_count: 0,
    digest_source_shape_failure_count: 0,
    digest_source_mismatch_count: 0,
    cross_file_digest_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_transcript_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_transcript_file_fact_policy_error_report() -> BottomLayerLiveTranscriptFileFactPolicyReport {
  {
    schema: bottom_layer_live_transcript_file_fact_policy_schema(),
    transcript_schema: "",
    status: "",
    command_slot_count: 0,
    artifact_count: 0,
    request_present: false,
    executed_slot_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    expected_produced_artifact_fact_count: 0,
    produced_artifact_fact_count: 0,
    artifact_fact_count: 0,
    request_file_fact_mismatch_count: 0,
    request_commands_text_file_fact_mismatch_count: 0,
    request_commands_text_line_count: 0,
    request_commands_text_line_mismatch_count: 0,
    transcript_commands_text_file_fact_mismatch_count: 0,
    transcript_commands_text_line_count: 0,
    transcript_commands_text_line_mismatch_count: 0,
    command_stream_fact_mismatch_count: 0,
    produced_artifact_file_fact_mismatch_count: 0,
    artifact_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_transcript_digest_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn BottomLayerLiveTranscriptStdoutMarkerPolicyReport::passes(
  self : BottomLayerLiveTranscriptStdoutMarkerPolicyReport,
) -> Bool {
  self.schema == bottom_layer_live_transcript_stdout_marker_policy_schema() &&
  self.required_record_failure_count == 0 &&
  self.marker_failure_count == 0 &&
  !self.replaces_stdout_file_read &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveTranscriptFileFactPolicyReport::passes(
  self : BottomLayerLiveTranscriptFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_transcript_file_fact_policy_schema() &&
  self.transcript_schema == bottom_layer_live_transcript_policy_schema() &&
  is_valid_transcript_status(self.status) &&
  self.command_slot_count == 10 &&
  self.artifact_count == 2 &&
  self.command_stream_fact_count == self.expected_command_stream_fact_count &&
  self.produced_artifact_fact_count ==
  self.expected_produced_artifact_fact_count &&
  self.artifact_fact_count == 2 &&
  self.request_file_fact_mismatch_count == 0 &&
  self.request_commands_text_file_fact_mismatch_count == 0 &&
  self.request_commands_text_line_count == self.command_slot_count &&
  self.request_commands_text_line_mismatch_count == 0 &&
  self.transcript_commands_text_file_fact_mismatch_count == 0 &&
  self.transcript_commands_text_line_count == self.command_slot_count &&
  self.transcript_commands_text_line_mismatch_count == 0 &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.produced_artifact_file_fact_mismatch_count == 0 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_transcript_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveTranscriptDigestFactPolicyReport::passes(
  self : BottomLayerLiveTranscriptDigestFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_transcript_digest_fact_policy_schema() &&
  self.transcript_schema == bottom_layer_live_transcript_policy_schema() &&
  self.digest_source_line_count == 17 &&
  self.digest_source_shape_failure_count == 0 &&
  self.digest_source_mismatch_count == 0 &&
  self.cross_file_digest_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_transcript_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveTranscriptPolicyReport::passes(
  self : BottomLayerLiveTranscriptPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_transcript_policy_schema() &&
  is_valid_transcript_status(self.status) &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.request_policy_failure_count == 0 &&
  self.slot_shape_failure_count == 0 &&
  self.pending_template_policy_failure_count == 0 &&
  self.complete_transcript_policy_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_request_digest &&
  !self.replaces_stdout_pass_tokens &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
fn count_transcript_request_file_fact_mismatches(
  request : Json,
  fact : BottomLayerLiveTranscriptFileFact,
  digest : String,
) -> Int {
  let present = json_bool_or_default(request, "present", false)
  let mut count = 0
  if fact.label != "bottom-layer live evidence request" {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(request, "path") {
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
      fact.sha256 != json_string_or_empty(request, "sha256") {
      count += 1
    }
    if digest == "" || digest != json_string_or_empty(request, "digest") {
      count += 1
    }
  } else if fact.present || fact.bytes != 0 || fact.sha256 != "" || digest != "" {
    count += 1
  }
  count
}

///|
fn count_transcript_request_commands_text_file_fact_mismatches(
  request : Json,
  fact : BottomLayerLiveTranscriptFileFact,
) -> Int {
  let present = json_bool_or_default(request, "present", false)
  let mut count = 0
  if fact.label != "request commands text" {
    count += 1
  }
  if fact.path == "" ||
    fact.path != json_string_or_empty(request, "commands_text_path") {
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
      fact.sha256 != json_string_or_empty(request, "commands_text_sha256") {
      count += 1
    }
  } else if fact.present || fact.bytes != 0 || fact.sha256 != "" {
    count += 1
  }
  count
}

///|
fn count_request_commands_text_line_mismatches(
  request : Json,
  slots : ArrayView[Json],
  lines : ArrayView[String],
) -> Int {
  if !json_bool_or_default(request, "present", false) {
    return bool_count(lines.length() != 0)
  }
  count_expected_command_text_line_mismatches(slots, lines, fn(slot) {
    json_string_or_empty(slot, "command_text")
  })
}

///|
fn count_transcript_commands_text_line_mismatches(
  slots : ArrayView[Json],
  lines : ArrayView[String],
) -> Int {
  count_expected_command_text_line_mismatches(slots, lines, fn(slot) {
    "\{json_int_or_default(slot, "index", -1)}: \{json_string_or_empty(slot, "command_text")}"
  })
}

///|
fn count_expected_command_text_line_mismatches(
  slots : ArrayView[Json],
  lines : ArrayView[String],
  expected_line : (Json) -> String,
) -> Int {
  let mut count = 0
  if slots.length() != lines.length() {
    count += 1
  }
  for index in 0..<slots.length() {
    if index < lines.length() {
      if lines[index] != expected_line(slots[index]) {
        count += 1
      }
    } else {
      count += 1
    }
  }
  count
}

///|
fn count_transcript_commands_text_file_fact_mismatches(
  transcript : Json,
  fact : BottomLayerLiveTranscriptFileFact,
) -> Int {
  let mut count = 0
  if fact.label != "transcript commands text" {
    count += 1
  }
  if fact.path == "" ||
    fact.path != json_string_or_empty(transcript, "commands_text_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(transcript, "commands_text_sha256") {
    count += 1
  }
  count
}

///|
fn count_transcript_command_stream_fact_mismatches(
  slots : ArrayView[Json],
  facts : ArrayView[BottomLayerLiveTranscriptCommandStreamFact],
) -> Int {
  let mut count = 0
  for slot in slots {
    if json_bool_or_default(slot, "executed", false) {
      count += count_transcript_command_stream_fact_mismatch(
        slot, facts, "stdout",
      )
      count += count_transcript_command_stream_fact_mismatch(
        slot, facts, "stderr",
      )
    }
  }
  for fact in facts {
    if !transcript_command_stream_fact_has_known_executed_slot(fact, slots) {
      count += 1
    }
  }
  count
}

///|
fn count_transcript_command_stream_fact_mismatch(
  slot : Json,
  facts : ArrayView[BottomLayerLiveTranscriptCommandStreamFact],
  stream : String,
) -> Int {
  let name = json_string_or_empty(slot, "name")
  if count_transcript_command_stream_fact(facts, name, stream) != 1 {
    return 1
  }
  match transcript_command_stream_fact_by_name(facts, name, stream) {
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
      if fact.path == "" || fact.path != json_string_or_empty(slot, path_field) {
        count += 1
      }
      if !fact.present {
        count += 1
      }
      if fact.bytes != json_int_or_default(slot, bytes_field, -1) {
        count += 1
      }
      if fact.sha256 == "" ||
        fact.sha256 != json_string_or_empty(slot, sha_field) {
        count += 1
      }
      count
    }
    None => 1
  }
}

///|
fn count_transcript_produced_artifact_file_fact_mismatches(
  slots : ArrayView[Json],
  facts : ArrayView[BottomLayerLiveTranscriptProducedArtifactFact],
) -> Int {
  let mut count = 0
  for slot in slots {
    if json_bool_or_default(slot, "executed", false) {
      let name = json_string_or_empty(slot, "name")
      for expected in json_array_or_empty(slot, "expected_artifacts") {
        if json_bool_or_default(
            expected, "required_for_complete_transcript", false,
          ) {
          let label = json_string_or_empty(expected, "label")
          if count_transcript_produced_artifact_fact(facts, name, label) != 1 ||
            count_artifact_label(
              json_array_or_empty(slot, "produced_artifacts"),
              label,
            ) !=
            1 {
            count += 1
          } else {
            match
              (
                transcript_produced_artifact_by_label(
                  json_array_or_empty(slot, "produced_artifacts"),
                  label,
                ),
                transcript_produced_artifact_fact_by_name(facts, name, label),
              ) {
              (Some(artifact), Some(fact)) =>
                count += count_transcript_produced_artifact_file_fact_mismatch(
                  artifact, fact,
                )
              _ => count += 1
            }
          }
        }
      }
    }
  }
  for fact in facts {
    if !transcript_produced_artifact_fact_has_known_artifact(fact, slots) {
      count += 1
    }
  }
  count
}

///|
fn count_transcript_produced_artifact_file_fact_mismatch(
  artifact : Json,
  fact : BottomLayerLiveTranscriptProducedArtifactFact,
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
fn count_transcript_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[BottomLayerLiveTranscriptFileFact],
) -> Int {
  let mut count = 0
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 ||
      count_transcript_artifact_fact(facts, label) != 1 {
      count += 1
    } else {
      match
        (
          transcript_artifact_by_label(artifacts, label),
          transcript_artifact_fact_by_label(facts, label),
        ) {
        (Some(artifact), Some(fact)) =>
          count += count_transcript_artifact_file_fact_mismatch(artifact, fact)
        _ => count += 1
      }
    }
  }
  count
}

///|
fn count_transcript_artifact_file_fact_mismatch(
  artifact : Json,
  fact : BottomLayerLiveTranscriptFileFact,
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
  records : ArrayView[BottomLayerLiveTranscriptStdoutRecord],
  requirement : BottomLayerLiveTranscriptStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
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
  if requirement.require_completion_check_pass &&
    count_stdout_records_with_label(
      records, "bottom_layer_completion_check_stdout",
    ) ==
    0 {
    count += 1
  }
  count
}

///|
fn count_stdout_marker_failures(
  records : ArrayView[BottomLayerLiveTranscriptStdoutRecord],
  requirement : BottomLayerLiveTranscriptStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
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
  if requirement.require_completion_check_pass {
    for record in records {
      if record.label == "bottom_layer_completion_check_stdout" &&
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
  records : ArrayView[BottomLayerLiveTranscriptStdoutRecord],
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
fn bottom_layer_live_transcript_expected_digest_source(
  transcript : Json,
  request : Json,
  slots : ArrayView[Json],
) -> String {
  let schema = json_string_or_empty(transcript, "schema")
  let status = json_string_or_empty(transcript, "status")
  let request_sha256 = json_string_or_empty(request, "sha256")
  let request_digest = json_string_or_empty(request, "digest")
  let operator = json_string_or_empty(transcript, "operator")
  let lab_id = json_string_or_empty(transcript, "lab_id")
  let command_slots = slot_digest_lines_joined(slots)
  let commands_text_sha256 = json_string_or_empty(
    transcript, "commands_text_sha256",
  )
  [
    "schema=\{schema}",
    "status=\{status}",
    "request_sha256=\{request_sha256}",
    "request_digest=\{request_digest}",
    "operator=\{operator}",
    "lab_id=\{lab_id}",
    "command_slots=\{command_slots}",
    "commands_text_sha256=\{commands_text_sha256}",
  ].join("\n")
}

///|
fn count_digest_source_shape_failures(
  transcript : Json,
  slots : ArrayView[Json],
  source : String,
) -> Int {
  let mut count = 0
  if json_string_or_empty(transcript, "schema") !=
    bottom_layer_live_transcript_policy_schema() {
    count += 1
  }
  if json_string_or_empty(transcript, "transcript_digest") == "" {
    count += 1
  }
  if source == "" {
    count += 1
  }
  if count_digest_source_lines(source) != 7 + slots.length() {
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
  request : Json,
  facts : BottomLayerLiveTranscriptDigestFacts,
) -> Int {
  let mut count = 0
  if facts.request_sha256 == "" ||
    facts.request_sha256 != json_string_or_empty(request, "sha256") {
    count += 1
  }
  if facts.request_digest == "" ||
    facts.request_digest != json_string_or_empty(request, "digest") {
    count += 1
  }
  if facts.request_commands_text_sha256 == "" ||
    facts.request_commands_text_sha256 !=
    json_string_or_empty(request, "commands_text_sha256") {
    count += 1
  }
  count
}

///|
fn slot_digest_lines_joined(slots : ArrayView[Json]) -> String {
  let lines : Array[String] = []
  for slot in slots {
    let index = json_int_or_default(slot, "index", -1)
    let target = json_string_or_empty(slot, "target")
    let phase = json_string_or_empty(slot, "phase")
    let name = json_string_or_empty(slot, "name")
    let may_open = ps_bool_text(
      json_bool_or_default(slot, "expected_may_open_device_when_run", false),
    )
    let executed = ps_bool_text(json_bool_or_default(slot, "executed", false))
    let exit_code = json_int_or_default(slot, "exit_code", -1)
    let command_text = json_string_or_empty(slot, "command_text")
    let stdout_sha256 = json_string_or_empty(slot, "stdout_sha256")
    let stderr_sha256 = json_string_or_empty(slot, "stderr_sha256")
    lines.push(
      "\{index}|\{target}|\{phase}|\{name}|\{may_open}|\{executed}|\{exit_code}|\{command_text}|\{stdout_sha256}|\{stderr_sha256}",
    )
  }
  lines.join("\n")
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
fn count_schema_errors(transcript : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(transcript, "schema") !=
    bottom_layer_live_transcript_policy_schema() {
    count += 1
  }
  if !is_valid_transcript_status(json_string_or_empty(transcript, "status")) {
    count += 1
  }
  if json_string_or_empty(transcript, "workspace_root") == "" ||
    json_string_or_empty(transcript, "out_dir") == "" ||
    json_string_or_empty(transcript, "transcript_path") == "" ||
    json_string_or_empty(transcript, "operator") == "" ||
    json_string_or_empty(transcript, "lab_id") == "" ||
    json_string_or_empty(transcript, "commands_text_path") == "" ||
    json_string_or_empty(transcript, "commands_text_sha256") == "" ||
    json_string_or_empty(transcript, "transcript_digest") == "" {
    count += 1
  }
  count
}

///|
fn count_status_policy_failures(
  status : String,
  requirement : BottomLayerLiveTranscriptPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_pending_template &&
    status != "pending-operator-evidence" {
    count += 1
  }
  if requirement.require_complete_transcript && status != "complete-transcript" {
    count += 1
  }
  if requirement.require_pending_template &&
    requirement.require_complete_transcript {
    count += 1
  }
  count
}

///|
fn count_no_live_policy_failures(
  executes_live_io : Bool,
  may_open_device_now : Bool,
  live_execution_delegated_to_operator : Bool,
  requirement : BottomLayerLiveTranscriptPolicyRequirement,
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
fn count_request_policy_failures(
  request : Json,
  present : Bool,
  requirement : BottomLayerLiveTranscriptPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_request && !present {
    count += 1
  }
  if present {
    if json_string_or_empty(request, "path") == "" ||
      json_string_or_empty(request, "sha256") == "" ||
      json_string_or_empty(request, "digest") == "" ||
      json_string_or_empty(request, "commands_text_path") == "" ||
      json_string_or_empty(request, "commands_text_sha256") == "" {
      count += 1
    }
  }
  count
}

///|
fn count_slot_shape_failures(slots : ArrayView[Json]) -> Int {
  let mut count = 0
  if slots.length() != expected_slot_specs().length() {
    count += 1
  }
  if count_live_expected_slots(slots) != 2 {
    count += 1
  }
  let specs = expected_slot_specs()
  let limit = if slots.length() < specs.length() {
    slots.length()
  } else {
    specs.length()
  }
  for i = 0; i < limit; i = i + 1 {
    let slot = slots[i]
    let spec = specs[i]
    if json_int_or_default(slot, "index", -1) != i {
      count += 1
    }
    if json_string_or_empty(slot, "name") != spec.name ||
      json_string_or_empty(slot, "target") != spec.target ||
      json_string_or_empty(slot, "phase") != spec.phase {
      count += 1
    }
    if json_bool_or_default(slot, "expected_may_open_device_when_run", false) !=
      spec.expected_may_open_device {
      count += 1
    }
    if !json_bool_or_default(slot, "must_be_run_by_operator", false) {
      count += 1
    }
    if json_string_or_empty(slot, "command_text") == "" {
      count += 1
    }
    count += count_expected_artifact_shape_failures(
      json_array_or_empty(slot, "expected_artifacts"),
      spec.expected_artifact_label,
    )
  }
  for slot in slots {
    let target = json_string_or_empty(slot, "target")
    if !(is_expected_target(target) || target == "all") {
      count += 1
    }
    if !is_expected_phase(json_string_or_empty(slot, "phase")) {
      count += 1
    }
  }
  count
}

///|
fn count_expected_artifact_shape_failures(
  artifacts : ArrayView[Json],
  expected_label : String,
) -> Int {
  let mut count = 0
  if expected_label == "" {
    if artifacts.length() != 0 {
      count += 1
    }
    return count
  }
  if artifacts.length() != 1 {
    count += 1
  }
  if count_expected_artifact_label(artifacts, expected_label) != 1 {
    count += 1
  }
  for artifact in artifacts {
    if json_string_or_empty(artifact, "expected_path") == "" {
      count += 1
    }
    if !json_bool_or_default(
        artifact, "required_for_complete_transcript", false,
      ) {
      count += 1
    }
  }
  count
}

///|
fn count_pending_template_failures(
  slots : ArrayView[Json],
  requirement : BottomLayerLiveTranscriptPolicyRequirement,
) -> Int {
  if !requirement.require_pending_template {
    return 0
  }
  let mut count = 0
  for slot in slots {
    if json_bool_or_default(slot, "executed", false) {
      count += 1
    }
    if json_int_or_default(slot, "exit_code", 0) != -1 {
      count += 1
    }
    if json_string_or_empty(slot, "stdout_path") != "" ||
      json_string_or_empty(slot, "stdout_sha256") != "" ||
      json_string_or_empty(slot, "stderr_path") != "" ||
      json_string_or_empty(slot, "stderr_sha256") != "" {
      count += 1
    }
    if json_array_or_empty(slot, "produced_artifacts").length() != 0 {
      count += 1
    }
  }
  count
}

///|
fn count_complete_transcript_failures(
  slots : ArrayView[Json],
  requirement : BottomLayerLiveTranscriptPolicyRequirement,
) -> Int {
  if !requirement.require_complete_transcript {
    return 0
  }
  let mut count = 0
  for slot in slots {
    if !json_bool_or_default(slot, "executed", false) {
      count += 1
    }
    if json_int_or_default(slot, "exit_code", -1) != 0 {
      count += 1
    }
    if json_string_or_empty(slot, "stdout_path") == "" ||
      json_string_or_empty(slot, "stdout_sha256") == "" ||
      json_string_or_empty(slot, "stderr_path") == "" ||
      json_string_or_empty(slot, "stderr_sha256") == "" {
      count += 1
    }
    let expected = json_array_or_empty(slot, "expected_artifacts")
    let produced = json_array_or_empty(slot, "produced_artifacts")
    if expected.length() > 0 && produced.length() < expected.length() {
      count += 1
    }
    for artifact in expected {
      if count_artifact_label(produced, json_string_or_empty(artifact, "label")) !=
        1 {
        count += 1
      }
    }
    for artifact in produced {
      if json_bool_or_default(artifact, "present", false) &&
        (
          json_string_or_empty(artifact, "path") == "" ||
          json_string_or_empty(artifact, "sha256") == ""
        ) {
        count += 1
      }
    }
  }
  count
}

///|
fn count_artifact_shape_failures(artifacts : ArrayView[Json]) -> Int {
  let mut count = 0
  if artifacts.length() != 2 {
    count += 1
  }
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 {
      count += 1
    }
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
fn count_executed_slots(slots : ArrayView[Json]) -> Int {
  let mut count = 0
  for slot in slots {
    if json_bool_or_default(slot, "executed", false) {
      count += 1
    }
  }
  count
}

///|
fn count_live_expected_slots(slots : ArrayView[Json]) -> Int {
  let mut count = 0
  for slot in slots {
    if json_bool_or_default(slot, "expected_may_open_device_when_run", false) {
      count += 1
    }
  }
  count
}

///|
fn count_expected_artifacts(slots : ArrayView[Json]) -> Int {
  let mut count = 0
  for slot in slots {
    count += json_array_or_empty(slot, "expected_artifacts").length()
  }
  count
}

///|
fn count_produced_artifacts(slots : ArrayView[Json]) -> Int {
  let mut count = 0
  for slot in slots {
    count += json_array_or_empty(slot, "produced_artifacts").length()
  }
  count
}

///|
fn count_expected_artifact_label(
  artifacts : ArrayView[Json],
  label : String,
) -> Int {
  let mut count = 0
  for artifact in artifacts {
    if json_string_or_empty(artifact, "label") == label {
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
fn count_expected_produced_artifact_facts(slots : ArrayView[Json]) -> Int {
  let mut count = 0
  for slot in slots {
    if json_bool_or_default(slot, "executed", false) {
      for artifact in json_array_or_empty(slot, "expected_artifacts") {
        if json_bool_or_default(
            artifact, "required_for_complete_transcript", false,
          ) {
          count += 1
        }
      }
    }
  }
  count
}

///|
fn count_transcript_command_stream_fact(
  facts : ArrayView[BottomLayerLiveTranscriptCommandStreamFact],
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
fn count_transcript_produced_artifact_fact(
  facts : ArrayView[BottomLayerLiveTranscriptProducedArtifactFact],
  command_name : String,
  label : String,
) -> Int {
  let mut count = 0
  for fact in facts {
    if fact.command_name == command_name && fact.label == label {
      count += 1
    }
  }
  count
}

///|
fn count_transcript_artifact_fact(
  facts : ArrayView[BottomLayerLiveTranscriptFileFact],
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
fn transcript_command_stream_fact_by_name(
  facts : ArrayView[BottomLayerLiveTranscriptCommandStreamFact],
  command_name : String,
  stream : String,
) -> BottomLayerLiveTranscriptCommandStreamFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn transcript_command_stream_fact_has_known_executed_slot(
  fact : BottomLayerLiveTranscriptCommandStreamFact,
  slots : ArrayView[Json],
) -> Bool {
  if !(fact.stream == "stdout" || fact.stream == "stderr") {
    return false
  }
  for slot in slots {
    if json_bool_or_default(slot, "executed", false) &&
      fact.command_name == json_string_or_empty(slot, "name") {
      return true
    }
  }
  false
}

///|
fn transcript_produced_artifact_by_label(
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
fn transcript_produced_artifact_fact_by_name(
  facts : ArrayView[BottomLayerLiveTranscriptProducedArtifactFact],
  command_name : String,
  label : String,
) -> BottomLayerLiveTranscriptProducedArtifactFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn transcript_produced_artifact_fact_has_known_artifact(
  fact : BottomLayerLiveTranscriptProducedArtifactFact,
  slots : ArrayView[Json],
) -> Bool {
  for slot in slots {
    if json_bool_or_default(slot, "executed", false) &&
      fact.command_name == json_string_or_empty(slot, "name") &&
      count_artifact_label(
        json_array_or_empty(slot, "produced_artifacts"),
        fact.label,
      ) ==
      1 {
      return true
    }
  }
  false
}

///|
fn transcript_artifact_by_label(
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
fn transcript_artifact_fact_by_label(
  facts : ArrayView[BottomLayerLiveTranscriptFileFact],
  label : String,
) -> BottomLayerLiveTranscriptFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
priv struct ExpectedTranscriptSlot {
  name : String
  target : String
  phase : String
  expected_may_open_device : Bool
  expected_artifact_label : String
}

///|
fn expected_slot_specs() -> Array[ExpectedTranscriptSlot] {
  [
    {
      name: "windows npcap live evidence bundle",
      target: "windows-npcap",
      phase: "prepare-live-bundle",
      expected_may_open_device: false,
      expected_artifact_label: "native live evidence bundle summary",
    },
    {
      name: "windows npcap guarded live run",
      target: "windows-npcap",
      phase: "execute-live",
      expected_may_open_device: true,
      expected_artifact_label: "windows-npcap guarded live run summary",
    },
    {
      name: "windows npcap guarded live evidence checker",
      target: "windows-npcap",
      phase: "check-live",
      expected_may_open_device: false,
      expected_artifact_label: "",
    },
    {
      name: "linux raw live evidence bundle",
      target: "linux-raw",
      phase: "prepare-live-bundle",
      expected_may_open_device: false,
      expected_artifact_label: "native live evidence bundle summary",
    },
    {
      name: "linux raw guarded live run",
      target: "linux-raw",
      phase: "execute-live",
      expected_may_open_device: true,
      expected_artifact_label: "linux-raw guarded live run summary",
    },
    {
      name: "linux raw guarded live evidence checker",
      target: "linux-raw",
      phase: "check-live",
      expected_may_open_device: false,
      expected_artifact_label: "",
    },
    {
      name: "stm32 threadx blocked evidence template",
      target: "stm32-threadx",
      phase: "prepare-board-template",
      expected_may_open_device: false,
      expected_artifact_label: "stm32-threadx board evidence summary",
    },
    {
      name: "stm32 threadx complete board evidence checker",
      target: "stm32-threadx",
      phase: "check-board-evidence",
      expected_may_open_device: false,
      expected_artifact_label: "",
    },
    {
      name: "bottom layer live evidence completion",
      target: "all",
      phase: "summarize-completion",
      expected_may_open_device: false,
      expected_artifact_label: "bottom-layer live evidence completion summary",
    },
    {
      name: "bottom layer live evidence completion checker",
      target: "all",
      phase: "check-completion",
      expected_may_open_device: false,
      expected_artifact_label: "",
    },
  ]
}

///|
fn required_artifact_labels() -> Array[String] {
  ["bottom-layer live evidence request", "transcript commands text"]
}

///|
fn is_valid_transcript_status(status : String) -> Bool {
  status == "pending-operator-evidence" || status == "complete-transcript"
}

///|
fn is_expected_target(target : String) -> Bool {
  target == "windows-npcap" ||
  target == "linux-raw" ||
  target == "stm32-threadx"
}

///|
fn is_expected_phase(phase : String) -> Bool {
  phase == "prepare-live-bundle" ||
  phase == "execute-live" ||
  phase == "check-live" ||
  phase == "prepare-board-template" ||
  phase == "check-board-evidence" ||
  phase == "summarize-completion" ||
  phase == "check-completion"
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise BottomLayerLiveTranscriptPolicyError {
  match (field, json) {
    ("request", { "request": Object(_) as value, .. }) => value
    _ => raise BottomLayerLiveTranscriptPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise BottomLayerLiveTranscriptPolicyError {
  match (field, json) {
    ("command_slots", { "command_slots": Array(values), .. }) => values
    ("artifacts", { "artifacts": Array(values), .. }) => values
    _ => raise BottomLayerLiveTranscriptPolicyError::MissingField(field)
  }
}

///|
fn json_array_or_empty(json : Json, field : String) -> Array[Json] {
  match (field, json) {
    ("expected_artifacts", { "expected_artifacts": Array(values), .. }) =>
      values
    ("produced_artifacts", { "produced_artifacts": Array(values), .. }) =>
      values
    _ => []
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise BottomLayerLiveTranscriptPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise BottomLayerLiveTranscriptPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise BottomLayerLiveTranscriptPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(decode_json_string(value, field))
    ("out_dir", { "out_dir": value, .. }) =>
      Some(decode_json_string(value, field))
    ("transcript_path", { "transcript_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("operator", { "operator": value, .. }) =>
      Some(decode_json_string(value, field))
    ("lab_id", { "lab_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_path", { "commands_text_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_sha256", { "commands_text_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("transcript_digest", { "transcript_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest_source", { "digest_source": value, .. }) =>
      Some(decode_json_string(value, field))
    ("path", { "path": value, .. }) => Some(decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest", { "digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("phase", { "phase": value, .. }) => Some(decode_json_string(value, field))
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
    ("expected_path", { "expected_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("label", { "label": value, .. }) => Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise BottomLayerLiveTranscriptPolicyError {
  match (field, json) {
    ("index", { "index": value, .. }) => Some(decode_json_int(value, field))
    ("exit_code", { "exit_code": value, .. }) =>
      Some(decode_json_int(value, field))
    ("stdout_bytes", { "stdout_bytes": value, .. }) =>
      Some(decode_json_int(value, field))
    ("stderr_bytes", { "stderr_bytes": value, .. }) =>
      Some(decode_json_int(value, field))
    ("bytes", { "bytes": value, .. }) => Some(decode_json_int(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise BottomLayerLiveTranscriptPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise BottomLayerLiveTranscriptPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise BottomLayerLiveTranscriptPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_now", { "may_open_device_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "live_execution_delegated_to_operator",
      { "live_execution_delegated_to_operator": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "expected_may_open_device_when_run",
      { "expected_may_open_device_when_run": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("must_be_run_by_operator", { "must_be_run_by_operator": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("executed", { "executed": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "required_for_complete_transcript",
      { "required_for_complete_transcript": value, .. },
    ) => Some(decode_json_bool(value, field))
    _ => None
  }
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
) -> String raise BottomLayerLiveTranscriptPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveTranscriptPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise BottomLayerLiveTranscriptPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveTranscriptPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise BottomLayerLiveTranscriptPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveTranscriptPolicyError::InvalidField(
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
