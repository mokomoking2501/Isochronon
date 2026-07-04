///|
/// MoonBit policy tests for STM32/ThreadX board evidence handoff plans.
///
/// This package owns JSON/policy correctness that used to live inside
/// `check-threadx-board-evidence-handoff-plan.ps1`. It parses JSON text,
/// explicit digest facts, explicit file/hash facts, and explicit checker stdout
/// facts only; scripts still own file existence, file reading, stdout/stderr
/// SHA256, artifact SHA256, `plan_digest` recomputation, summary checker
/// execution, BSP builds, flashing, and board I/O.

///|
pub fn threadx_board_evidence_handoff_policy_schema() -> String {
  "lockwire.threadx-board-evidence-handoff.v1"
}

///|
pub(all) suberror ThreadxBoardEvidenceHandoffPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct ThreadxBoardEvidenceHandoffPolicyRequirement {
  require_blocked_template : Bool
  require_no_live_execution : Bool
} derive(Eq, Debug)

///|
pub(all) struct ThreadxBoardEvidenceHandoffPolicyReport {
  schema : String
  target : String
  status : String
  board_id : String
  requirement_count : Int
  blocked_count : Int
  command_count : Int
  check_count : Int
  artifact_count : Int
  executes_live_io : Bool
  may_open_device_now : Bool
  live_evidence_present : Bool
  policy_requires_blocked_plan : Bool
  policy_requires_no_live_evidence : Bool
  policy_complete_evidence_checker_is_future_only : Bool
  schema_error_count : Int
  status_policy_failure_count : Int
  no_live_policy_failure_count : Int
  count_policy_failure_count : Int
  policy_shape_failure_count : Int
  command_shape_failure_count : Int
  check_record_shape_failure_count : Int
  artifact_shape_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_plan_digest : Bool
  replaces_stdout_pass_tokens : Bool
  compiles_threadx_bsp : Bool
  flashes_board : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ThreadxBoardEvidenceHandoffDigestFacts {
  commands_text_sha256 : String
  source_summary_sha256 : String
  source_summary_digest : String
  template_stdout_sha256 : String
  blocked_check_stdout_sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct ThreadxBoardEvidenceHandoffDigestFactPolicyReport {
  schema : String
  handoff_schema : String
  target : String
  digest_source_line_count : Int
  digest_source_shape_failure_count : Int
  digest_source_mismatch_count : Int
  cross_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_plan_digest_sha256 : Bool
  replaces_shell_execution : Bool
  compiles_threadx_bsp : Bool
  flashes_board : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ThreadxBoardEvidenceHandoffFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct ThreadxBoardEvidenceHandoffSourceSummaryFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  digest : String
  schema : String
  target : String
  live_evidence_present : Bool
} derive(Eq, Debug)

///|
pub(all) struct ThreadxBoardEvidenceHandoffCheckStreamFact {
  check_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  text : String
} derive(Eq, Debug)

///|
pub(all) struct ThreadxBoardEvidenceHandoffFileFacts {
  commands_text_fact : ThreadxBoardEvidenceHandoffFileFact
  commands_text_lines : Array[String]
  source_summary_fact : ThreadxBoardEvidenceHandoffSourceSummaryFact
  check_stream_facts : Array[ThreadxBoardEvidenceHandoffCheckStreamFact]
  artifact_facts : Array[ThreadxBoardEvidenceHandoffFileFact]
} derive(Eq, Debug)

///|
pub(all) struct ThreadxBoardEvidenceHandoffFileFactPolicyReport {
  schema : String
  handoff_schema : String
  target : String
  status : String
  command_count : Int
  commands_text_line_count : Int
  check_count : Int
  artifact_count : Int
  expected_check_stream_fact_count : Int
  check_stream_fact_count : Int
  artifact_fact_count : Int
  source_summary_file_fact_mismatch_count : Int
  commands_text_file_fact_mismatch_count : Int
  commands_text_line_mismatch_count : Int
  check_stream_fact_mismatch_count : Int
  checker_stdout_marker_failure_count : Int
  artifact_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_plan_digest_sha256 : Bool
  replaces_shell_execution : Bool
  compiles_threadx_bsp : Bool
  flashes_board : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn threadx_board_evidence_handoff_default_requirement() -> ThreadxBoardEvidenceHandoffPolicyRequirement {
  { require_blocked_template: true, require_no_live_execution: true }
}

///|
pub fn threadx_board_evidence_handoff_digest_fact_policy_schema() -> String {
  "lockwire.threadx-board-evidence-handoff-digest-fact-policy.v1"
}

///|
pub fn threadx_board_evidence_handoff_file_fact_policy_schema() -> String {
  "lockwire.threadx-board-evidence-handoff-file-fact-policy.v1"
}

///|
pub fn threadx_board_evidence_handoff_policy_report_from_json(
  text : String,
  requirement? : ThreadxBoardEvidenceHandoffPolicyRequirement = threadx_board_evidence_handoff_default_requirement(),
) -> ThreadxBoardEvidenceHandoffPolicyReport {
  threadx_board_evidence_handoff_policy_report_from_json_unchecked(
    text, requirement,
  ) catch {
    _ => threadx_board_evidence_handoff_policy_error_report()
  }
}

///|
pub fn threadx_board_evidence_handoff_digest_fact_policy_report_from_json(
  text : String,
  facts : ThreadxBoardEvidenceHandoffDigestFacts,
) -> ThreadxBoardEvidenceHandoffDigestFactPolicyReport {
  threadx_board_evidence_handoff_digest_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => threadx_board_evidence_handoff_digest_fact_policy_error_report()
  }
}

///|
pub fn threadx_board_evidence_handoff_file_fact_policy_report_from_json(
  text : String,
  facts : ThreadxBoardEvidenceHandoffFileFacts,
) -> ThreadxBoardEvidenceHandoffFileFactPolicyReport {
  threadx_board_evidence_handoff_file_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => threadx_board_evidence_handoff_file_fact_policy_error_report()
  }
}

///|
fn threadx_board_evidence_handoff_policy_report_from_json_unchecked(
  text : String,
  requirement : ThreadxBoardEvidenceHandoffPolicyRequirement,
) -> ThreadxBoardEvidenceHandoffPolicyReport raise ThreadxBoardEvidenceHandoffPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise ParseFailed(err.to_string())
  }
  let policy = json_required_object(parsed, "policy")
  let commands = json_required_array(parsed, "commands")
  let checks = json_required_array(parsed, "checks")
  let artifacts = json_required_array(parsed, "artifacts")
  let schema = json_required_string(parsed, "schema")
  let target = json_required_string(parsed, "target")
  let status = json_required_string(parsed, "status")
  let board_id = json_required_string(parsed, "board_id")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let may_open_device_now = json_required_bool(parsed, "may_open_device_now")
  let live_evidence_present = json_required_bool(
    parsed, "live_evidence_present",
  )
  let policy_requires_blocked_plan = json_required_bool(
    policy, "require_blocked_plan",
  )
  let policy_requires_no_live_evidence = json_required_bool(
    policy, "require_no_live_evidence",
  )
  let policy_complete_evidence_checker_is_future_only = json_required_bool(
    policy, "complete_evidence_checker_is_future_only",
  )
  {
    schema,
    target,
    status,
    board_id,
    requirement_count: json_int_or_default(parsed, "requirement_count", -1),
    blocked_count: json_int_or_default(parsed, "blocked_count", -1),
    command_count: commands.length(),
    check_count: checks.length(),
    artifact_count: artifacts.length(),
    executes_live_io,
    may_open_device_now,
    live_evidence_present,
    policy_requires_blocked_plan,
    policy_requires_no_live_evidence,
    policy_complete_evidence_checker_is_future_only,
    schema_error_count: count_schema_errors(parsed),
    status_policy_failure_count: count_status_policy_failures(
      status, requirement,
    ),
    no_live_policy_failure_count: count_no_live_policy_failures(
      parsed, commands, requirement,
    ),
    count_policy_failure_count: count_count_policy_failures(parsed),
    policy_shape_failure_count: count_policy_shape_failures(policy),
    command_shape_failure_count: count_command_shape_failures(commands),
    check_record_shape_failure_count: count_check_record_shape_failures(checks),
    artifact_shape_failure_count: count_artifact_shape_failures(artifacts),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_plan_digest: false,
    replaces_stdout_pass_tokens: false,
    compiles_threadx_bsp: false,
    flashes_board: false,
    live_io_evidence: false,
  }
}

///|
fn threadx_board_evidence_handoff_digest_fact_policy_report_from_json_unchecked(
  text : String,
  facts : ThreadxBoardEvidenceHandoffDigestFacts,
) -> ThreadxBoardEvidenceHandoffDigestFactPolicyReport raise ThreadxBoardEvidenceHandoffPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise ParseFailed(err.to_string())
  }
  let checks = json_required_array(parsed, "checks")
  let source = json_required_string(parsed, "digest_source")
  {
    schema: threadx_board_evidence_handoff_digest_fact_policy_schema(),
    handoff_schema: json_required_string(parsed, "schema"),
    target: json_required_string(parsed, "target"),
    digest_source_line_count: count_digest_source_lines(source),
    digest_source_shape_failure_count: count_digest_source_shape_failures(
      parsed, checks, source,
    ),
    digest_source_mismatch_count: bool_count(
      source !=
      threadx_board_evidence_handoff_expected_digest_source(parsed, checks),
    ),
    cross_file_fact_mismatch_count: count_cross_file_fact_mismatches(
      parsed, checks, facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_plan_digest_sha256: false,
    replaces_shell_execution: false,
    compiles_threadx_bsp: false,
    flashes_board: false,
    live_io_evidence: false,
  }
}

///|
fn threadx_board_evidence_handoff_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : ThreadxBoardEvidenceHandoffFileFacts,
) -> ThreadxBoardEvidenceHandoffFileFactPolicyReport raise ThreadxBoardEvidenceHandoffPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  let checks = json_required_array(parsed, "checks")
  let artifacts = json_required_array(parsed, "artifacts")
  {
    schema: threadx_board_evidence_handoff_file_fact_policy_schema(),
    handoff_schema: json_required_string(parsed, "schema"),
    target: json_required_string(parsed, "target"),
    status: json_required_string(parsed, "status"),
    command_count: commands.length(),
    commands_text_line_count: facts.commands_text_lines.length(),
    check_count: checks.length(),
    artifact_count: artifacts.length(),
    expected_check_stream_fact_count: checks.length() * 2,
    check_stream_fact_count: facts.check_stream_facts.length(),
    artifact_fact_count: facts.artifact_facts.length(),
    source_summary_file_fact_mismatch_count: count_source_summary_file_fact_mismatches(
      parsed,
      facts.source_summary_fact,
    ),
    commands_text_file_fact_mismatch_count: count_commands_text_file_fact_mismatches(
      parsed,
      facts.commands_text_fact,
    ),
    commands_text_line_mismatch_count: count_commands_text_line_mismatches(
      commands,
      facts.commands_text_lines,
    ),
    check_stream_fact_mismatch_count: count_check_stream_fact_mismatches(
      checks,
      facts.check_stream_facts,
    ),
    checker_stdout_marker_failure_count: count_checker_stdout_marker_failures(
      checks,
      facts.check_stream_facts,
    ),
    artifact_file_fact_mismatch_count: count_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_plan_digest_sha256: false,
    replaces_shell_execution: false,
    compiles_threadx_bsp: false,
    flashes_board: false,
    live_io_evidence: false,
  }
}

///|
pub fn threadx_board_evidence_handoff_policy_error_report() -> ThreadxBoardEvidenceHandoffPolicyReport {
  {
    schema: "",
    target: "",
    status: "",
    board_id: "",
    requirement_count: 0,
    blocked_count: 0,
    command_count: 0,
    check_count: 0,
    artifact_count: 0,
    executes_live_io: false,
    may_open_device_now: false,
    live_evidence_present: false,
    policy_requires_blocked_plan: false,
    policy_requires_no_live_evidence: false,
    policy_complete_evidence_checker_is_future_only: false,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    count_policy_failure_count: 0,
    policy_shape_failure_count: 0,
    command_shape_failure_count: 0,
    check_record_shape_failure_count: 0,
    artifact_shape_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_plan_digest: false,
    replaces_stdout_pass_tokens: false,
    compiles_threadx_bsp: false,
    flashes_board: false,
    live_io_evidence: false,
  }
}

///|
pub fn threadx_board_evidence_handoff_digest_fact_policy_error_report() -> ThreadxBoardEvidenceHandoffDigestFactPolicyReport {
  {
    schema: threadx_board_evidence_handoff_digest_fact_policy_schema(),
    handoff_schema: "",
    target: "",
    digest_source_line_count: 0,
    digest_source_shape_failure_count: 0,
    digest_source_mismatch_count: 0,
    cross_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_plan_digest_sha256: false,
    replaces_shell_execution: false,
    compiles_threadx_bsp: false,
    flashes_board: false,
    live_io_evidence: false,
  }
}

///|
pub fn threadx_board_evidence_handoff_file_fact_policy_error_report() -> ThreadxBoardEvidenceHandoffFileFactPolicyReport {
  {
    schema: threadx_board_evidence_handoff_file_fact_policy_schema(),
    handoff_schema: "",
    target: "",
    status: "",
    command_count: 0,
    commands_text_line_count: 0,
    check_count: 0,
    artifact_count: 0,
    expected_check_stream_fact_count: 0,
    check_stream_fact_count: 0,
    artifact_fact_count: 0,
    source_summary_file_fact_mismatch_count: 0,
    commands_text_file_fact_mismatch_count: 0,
    commands_text_line_mismatch_count: 0,
    check_stream_fact_mismatch_count: 0,
    checker_stdout_marker_failure_count: 0,
    artifact_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_plan_digest_sha256: false,
    replaces_shell_execution: false,
    compiles_threadx_bsp: false,
    flashes_board: false,
    live_io_evidence: false,
  }
}

///|
pub fn ThreadxBoardEvidenceHandoffPolicyReport::passes(
  self : ThreadxBoardEvidenceHandoffPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == threadx_board_evidence_handoff_policy_schema() &&
  self.target == "stm32-threadx" &&
  is_valid_handoff_status(self.status) &&
  self.board_id != "" &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.count_policy_failure_count == 0 &&
  self.policy_shape_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.check_record_shape_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_plan_digest &&
  !self.replaces_stdout_pass_tokens &&
  !self.compiles_threadx_bsp &&
  !self.flashes_board &&
  !self.live_io_evidence
}

///|
pub fn ThreadxBoardEvidenceHandoffDigestFactPolicyReport::passes(
  self : ThreadxBoardEvidenceHandoffDigestFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == threadx_board_evidence_handoff_digest_fact_policy_schema() &&
  self.handoff_schema == threadx_board_evidence_handoff_policy_schema() &&
  self.target == "stm32-threadx" &&
  self.digest_source_line_count == 9 &&
  self.digest_source_shape_failure_count == 0 &&
  self.digest_source_mismatch_count == 0 &&
  self.cross_file_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_plan_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.compiles_threadx_bsp &&
  !self.flashes_board &&
  !self.live_io_evidence
}

///|
pub fn ThreadxBoardEvidenceHandoffFileFactPolicyReport::passes(
  self : ThreadxBoardEvidenceHandoffFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == threadx_board_evidence_handoff_file_fact_policy_schema() &&
  self.handoff_schema == threadx_board_evidence_handoff_policy_schema() &&
  self.target == "stm32-threadx" &&
  is_valid_handoff_status(self.status) &&
  self.command_count == 3 &&
  self.command_count == self.commands_text_line_count &&
  self.check_count == 2 &&
  self.artifact_count == expected_artifact_labels().length() &&
  self.check_stream_fact_count == self.expected_check_stream_fact_count &&
  self.artifact_fact_count == expected_artifact_labels().length() &&
  self.source_summary_file_fact_mismatch_count == 0 &&
  self.commands_text_file_fact_mismatch_count == 0 &&
  self.commands_text_line_mismatch_count == 0 &&
  self.check_stream_fact_mismatch_count == 0 &&
  self.checker_stdout_marker_failure_count == 0 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_plan_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.compiles_threadx_bsp &&
  !self.flashes_board &&
  !self.live_io_evidence
}

///|
fn count_schema_errors(plan : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(plan, "schema") !=
    threadx_board_evidence_handoff_policy_schema() {
    count += 1
  }
  if json_string_or_empty(plan, "target") != "stm32-threadx" {
    count += 1
  }
  if json_string_or_empty(plan, "board_id") == "" {
    count += 1
  }
  for field in required_top_level_string_fields() {
    if json_string_or_empty(plan, field) == "" {
      count += 1
    }
  }
  count
}

///|
fn threadx_board_evidence_handoff_expected_digest_source(
  plan : Json,
  checks : ArrayView[Json],
) -> String {
  [
    "schema=lockwire.threadx-board-evidence-handoff.v1",
    "target=stm32-threadx",
    "status=\{json_string_or_empty(plan, "status")}",
    "board_id=\{json_string_or_empty(plan, "board_id")}",
    "summary_sha256=\{json_string_or_empty(plan, "source_summary_sha256")}",
    "summary_digest=\{json_string_or_empty(plan, "source_summary_digest")}",
    "commands_sha256=\{json_string_or_empty(plan, "commands_text_sha256")}",
    "template_stdout_sha256=\{check_stdout_sha256(checks, 0)}",
    "blocked_check_stdout_sha256=\{check_stdout_sha256(checks, 1)}",
  ].join("\n")
}

///|
fn count_digest_source_shape_failures(
  plan : Json,
  checks : ArrayView[Json],
  source : String,
) -> Int {
  let mut count = 0
  if json_string_or_empty(plan, "schema") !=
    threadx_board_evidence_handoff_policy_schema() {
    count += 1
  }
  if json_string_or_empty(plan, "target") != "stm32-threadx" {
    count += 1
  }
  if json_string_or_empty(plan, "plan_digest") == "" {
    count += 1
  }
  if json_string_or_empty(plan, "commands_text_sha256") == "" ||
    json_string_or_empty(plan, "source_summary_sha256") == "" ||
    json_string_or_empty(plan, "source_summary_digest") == "" {
    count += 1
  }
  if check_stdout_sha256(checks, 0) == "" ||
    check_stdout_sha256(checks, 1) == "" {
    count += 1
  }
  if checks.length() != 2 {
    count += 1
  }
  if source == "" {
    count += 1
  }
  if count_digest_source_lines(source) != 9 {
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
fn count_cross_file_fact_mismatches(
  plan : Json,
  checks : ArrayView[Json],
  facts : ThreadxBoardEvidenceHandoffDigestFacts,
) -> Int {
  let mut count = 0
  count += bool_count(
    facts.commands_text_sha256 == "" ||
    facts.commands_text_sha256 !=
    json_string_or_empty(plan, "commands_text_sha256"),
  )
  count += bool_count(
    facts.source_summary_sha256 == "" ||
    facts.source_summary_sha256 !=
    json_string_or_empty(plan, "source_summary_sha256"),
  )
  count += bool_count(
    facts.source_summary_digest == "" ||
    facts.source_summary_digest !=
    json_string_or_empty(plan, "source_summary_digest"),
  )
  count += bool_count(
    facts.template_stdout_sha256 == "" ||
    facts.template_stdout_sha256 != check_stdout_sha256(checks, 0),
  )
  count += bool_count(
    facts.blocked_check_stdout_sha256 == "" ||
    facts.blocked_check_stdout_sha256 != check_stdout_sha256(checks, 1),
  )
  count
}

///|
fn count_source_summary_file_fact_mismatches(
  plan : Json,
  fact : ThreadxBoardEvidenceHandoffSourceSummaryFact,
) -> Int {
  let mut count = 0
  if fact.label != "threadx board evidence summary" {
    count += 1
  }
  if fact.path == "" ||
    fact.path != json_string_or_empty(plan, "source_summary_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(plan, "source_summary_sha256") {
    count += 1
  }
  if fact.digest == "" ||
    fact.digest != json_string_or_empty(plan, "source_summary_digest") {
    count += 1
  }
  if fact.schema != "lockwire.threadx-board-evidence-summary.v1" ||
    fact.target != "stm32-threadx" ||
    fact.live_evidence_present {
    count += 1
  }
  count
}

///|
fn count_commands_text_file_fact_mismatches(
  plan : Json,
  fact : ThreadxBoardEvidenceHandoffFileFact,
) -> Int {
  let mut count = 0
  if fact.label != "threadx handoff commands text" {
    count += 1
  }
  if fact.path == "" ||
    fact.path != json_string_or_empty(plan, "commands_text_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(plan, "commands_text_sha256") {
    count += 1
  }
  count
}

///|
fn count_commands_text_line_mismatches(
  commands : ArrayView[Json],
  lines : ArrayView[String],
) -> Int {
  let mut count = 0
  if commands.length() != lines.length() {
    count += 1
  }
  for index in 0..<commands.length() {
    if index < lines.length() {
      if lines[index] != json_string_or_empty(commands[index], "command_line") {
        count += 1
      }
    } else {
      count += 1
    }
  }
  count
}

///|
fn count_check_stream_fact_mismatches(
  checks : ArrayView[Json],
  facts : ArrayView[ThreadxBoardEvidenceHandoffCheckStreamFact],
) -> Int {
  let mut count = 0
  for check in checks {
    count += count_one_check_stream_fact_mismatches(check, facts, "stdout")
    count += count_one_check_stream_fact_mismatches(check, facts, "stderr")
  }
  count
}

///|
fn count_one_check_stream_fact_mismatches(
  check : Json,
  facts : ArrayView[ThreadxBoardEvidenceHandoffCheckStreamFact],
  stream : String,
) -> Int {
  let check_name = json_string_or_empty(check, "name")
  let matches = find_check_stream_facts(facts, check_name, stream)
  if matches.length() != 1 {
    return 1
  }
  let fact = matches[0]
  let path_field = "\{stream}_path"
  let bytes_field = "\{stream}_bytes"
  let sha_field = "\{stream}_sha256"
  let mut count = 0
  if fact.path == "" || fact.path != json_string_or_empty(check, path_field) {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes != json_int_or_default(check, bytes_field, -1) {
    count += 1
  }
  if fact.sha256 == "" || fact.sha256 != json_string_or_empty(check, sha_field) {
    count += 1
  }
  if stream == "stdout" && fact.text == "" {
    count += 1
  }
  count
}

///|
fn count_checker_stdout_marker_failures(
  checks : ArrayView[Json],
  facts : ArrayView[ThreadxBoardEvidenceHandoffCheckStreamFact],
) -> Int {
  let mut count = 0
  let expected_name = "threadx blocked board evidence summary checker"
  if count_check_name(checks, expected_name) != 1 {
    count += 1
  }
  let matches = find_check_stream_facts(facts, expected_name, "stdout")
  if matches.length() != 1 {
    return count + 1
  }
  if !matches[0].text.contains("threadx_board_evidence_summary_check=PASS") {
    count += 1
  }
  count
}

///|
fn count_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[ThreadxBoardEvidenceHandoffFileFact],
) -> Int {
  let mut count = 0
  for artifact in artifacts {
    count += count_one_artifact_file_fact_mismatches(artifact, facts)
  }
  count
}

///|
fn count_one_artifact_file_fact_mismatches(
  artifact : Json,
  facts : ArrayView[ThreadxBoardEvidenceHandoffFileFact],
) -> Int {
  let label = json_string_or_empty(artifact, "label")
  let matches = find_artifact_file_facts(facts, label)
  if matches.length() != 1 {
    return 1
  }
  let fact = matches[0]
  let mut count = 0
  if fact.path == "" || fact.path != json_string_or_empty(artifact, "path") {
    count += 1
  }
  if !fact.present || !json_bool_or_default(artifact, "present", false) {
    count += 1
  }
  if fact.bytes != json_int_or_default(artifact, "bytes", -1) {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(artifact, "sha256") {
    count += 1
  }
  count
}

///|
fn find_check_stream_facts(
  facts : ArrayView[ThreadxBoardEvidenceHandoffCheckStreamFact],
  check_name : String,
  stream : String,
) -> Array[ThreadxBoardEvidenceHandoffCheckStreamFact] {
  let matches = []
  for fact in facts {
    if fact.check_name == check_name && fact.stream == stream {
      matches.push(fact)
    }
  }
  matches
}

///|
fn find_artifact_file_facts(
  facts : ArrayView[ThreadxBoardEvidenceHandoffFileFact],
  label : String,
) -> Array[ThreadxBoardEvidenceHandoffFileFact] {
  let matches = []
  for fact in facts {
    if fact.label == label {
      matches.push(fact)
    }
  }
  matches
}

///|
fn count_check_name(checks : ArrayView[Json], name : String) -> Int {
  let mut count = 0
  for check in checks {
    if json_string_or_empty(check, "name") == name {
      count += 1
    }
  }
  count
}

///|
fn check_stdout_sha256(checks : ArrayView[Json], index : Int) -> String {
  if index >= 0 && index < checks.length() {
    json_string_or_empty(checks[index], "stdout_sha256")
  } else {
    ""
  }
}

///|
fn required_top_level_string_fields() -> Array[String] {
  [
    "workspace_root", "out_dir", "plan_path", "commands_text_path", "commands_text_sha256",
    "source_summary_path", "source_summary_sha256", "source_summary_digest", "plan_digest",
  ]
}

///|
fn count_status_policy_failures(
  status : String,
  requirement : ThreadxBoardEvidenceHandoffPolicyRequirement,
) -> Int {
  let mut count = 0
  if !is_valid_handoff_status(status) {
    count += 1
  }
  if requirement.require_blocked_template && status != "blocked-template-ready" {
    count += 1
  }
  count
}

///|
fn count_no_live_policy_failures(
  plan : Json,
  commands : ArrayView[Json],
  requirement : ThreadxBoardEvidenceHandoffPolicyRequirement,
) -> Int {
  if !requirement.require_no_live_execution {
    return 0
  }
  let mut count = 0
  if json_bool_or_default(plan, "executes_live_io", false) ||
    json_bool_or_default(plan, "may_open_device_now", false) ||
    json_bool_or_default(plan, "live_evidence_present", false) {
    count += 1
  }
  for command in commands {
    if json_bool_or_default(command, "executes_now", false) ||
      json_bool_or_default(command, "may_open_device_when_run", false) {
      count += 1
    }
  }
  count
}

///|
fn count_count_policy_failures(plan : Json) -> Int {
  let expected = @hal.threadx_evidence_requirements().length()
  let mut count = 0
  if json_int_or_default(plan, "requirement_count", -1) != expected {
    count += 1
  }
  if json_int_or_default(plan, "blocked_count", -1) != expected {
    count += 1
  }
  count
}

///|
fn count_policy_shape_failures(policy : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(policy, "template_script") !=
    "scripts\\threadx-board-evidence-summary-template.ps1" {
    count += 1
  }
  if json_string_or_empty(policy, "summary_checker") !=
    "scripts\\check-threadx-board-evidence-summary.ps1" {
    count += 1
  }
  if !json_bool_or_default(policy, "require_blocked_plan", false) {
    count += 1
  }
  if !json_bool_or_default(policy, "require_no_live_evidence", false) {
    count += 1
  }
  if !json_bool_or_default(
      policy, "complete_evidence_checker_is_future_only", false,
    ) {
    count += 1
  }
  count
}

///|
fn count_command_shape_failures(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  if commands.length() != 3 {
    return 1
  }
  count += count_expected_script_command(
    commands[0],
    "threadx board evidence summary template",
    "scripts\\threadx-board-evidence-summary-template.ps1",
    false,
  )
  if !args_contains(json_string_array_or_empty(commands[0], "args"), "-Check") {
    count += 1
  }
  count += count_expected_script_command(
    commands[1],
    "threadx blocked board evidence summary checker",
    "scripts\\check-threadx-board-evidence-summary.ps1",
    false,
  )
  let blocked_args = json_string_array_or_empty(commands[1], "args")
  if !args_contains(blocked_args, "-SummaryPath") ||
    !args_contains(blocked_args, "-RequireBlockedPlan") ||
    !args_contains(blocked_args, "-RequireNoLiveEvidence") {
    count += 1
  }
  count += count_expected_script_command(
    commands[2],
    "threadx complete board evidence summary checker",
    "scripts\\check-threadx-board-evidence-summary.ps1",
    true,
  )
  let complete_args = json_string_array_or_empty(commands[2], "args")
  if !args_contains(complete_args, "-SummaryPath") ||
    !args_contains(complete_args, "-RequireCompleteEvidence") {
    count += 1
  }
  count
}

///|
fn count_expected_script_command(
  command : Json,
  expected_name : String,
  expected_file : String,
  expected_complete_package : Bool,
) -> Int {
  let mut count = 0
  let args = json_string_array_or_empty(command, "args")
  if json_string_or_empty(command, "name") != expected_name {
    count += 1
  }
  if json_bool_or_default(command, "may_open_device_when_run", true) {
    count += 1
  }
  if json_bool_or_default(command, "executes_now", true) {
    count += 1
  }
  if json_bool_or_default(
      command,
      "requires_complete_evidence_package",
      !expected_complete_package,
    ) !=
    expected_complete_package {
    count += 1
  }
  if get_arg_value(args, "-File") != expected_file {
    count += 1
  }
  if has_dangerous_args(args) {
    count += 1
  }
  if json_string_or_empty(command, "command_line") == "" {
    count += 1
  }
  count
}

///|
fn count_check_record_shape_failures(checks : ArrayView[Json]) -> Int {
  if checks.length() != 2 {
    return 1
  }
  count_expected_check_record(
    checks[0],
    "threadx board evidence summary template",
  ) +
  count_expected_check_record(
    checks[1],
    "threadx blocked board evidence summary checker",
  )
}

///|
fn count_expected_check_record(check : Json, expected_name : String) -> Int {
  let mut count = 0
  if json_string_or_empty(check, "name") != expected_name {
    count += 1
  }
  if json_int_or_default(check, "exit_code", -1) != 0 {
    count += 1
  }
  for field in ["stdout_path", "stdout_sha256", "stderr_path", "stderr_sha256"] {
    if json_string_or_empty(check, field) == "" {
      count += 1
    }
  }
  count
}

///|
fn count_artifact_shape_failures(artifacts : ArrayView[Json]) -> Int {
  let mut count = 0
  if artifacts.length() != expected_artifact_labels().length() {
    count += 1
  }
  for label in expected_artifact_labels() {
    let matches = count_artifact_label(artifacts, label)
    if matches != 1 {
      count += 1
    }
  }
  for artifact in artifacts {
    if !expected_artifact_label(json_string_or_empty(artifact, "label")) {
      count += 1
    }
    if !json_bool_or_default(artifact, "present", false) {
      count += 1
    }
    if json_string_or_empty(artifact, "path") == "" ||
      json_string_or_empty(artifact, "sha256") == "" {
      count += 1
    }
  }
  count
}

///|
fn expected_artifact_labels() -> Array[String] {
  [
    "threadx board evidence summary", "threadx handoff commands text", "template stdout",
    "template stderr", "blocked checker stdout", "blocked checker stderr",
  ]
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
fn expected_artifact_label(label : String) -> Bool {
  expected_artifact_labels().any(fn(expected) { expected == label })
}

///|
fn is_valid_handoff_status(status : String) -> Bool {
  status == "blocked-template-ready" || status == "failed"
}

///|
fn args_contains(args : ArrayView[String], value : String) -> Bool {
  args.any(fn(arg) { arg == value })
}

///|
fn has_dangerous_args(args : ArrayView[String]) -> Bool {
  args_contains(args, "-Command") ||
  args_contains(args, "-EncodedCommand") ||
  args_contains(args, "-NoExit")
}

///|
fn get_arg_value(args : ArrayView[String], key : String) -> String {
  for index in 0..<args.length() {
    if args[index] == key && index + 1 < args.length() {
      return args[index + 1]
    }
  }
  ""
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise ThreadxBoardEvidenceHandoffPolicyError {
  match (field, json) {
    ("policy", { "policy": Object(_) as value, .. }) => value
    _ => raise MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise ThreadxBoardEvidenceHandoffPolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    ("checks", { "checks": Array(values), .. }) => values
    ("artifacts", { "artifacts": Array(values), .. }) => values
    _ => raise MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise ThreadxBoardEvidenceHandoffPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise ThreadxBoardEvidenceHandoffPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("board_id", { "board_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(decode_json_string(value, field))
    ("out_dir", { "out_dir": value, .. }) =>
      Some(decode_json_string(value, field))
    ("plan_path", { "plan_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_path", { "commands_text_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_sha256", { "commands_text_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("source_summary_path", { "source_summary_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("source_summary_sha256", { "source_summary_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("source_summary_digest", { "source_summary_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("plan_digest", { "plan_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest_source", { "digest_source": value, .. }) =>
      Some(decode_json_string(value, field))
    ("template_script", { "template_script": value, .. }) =>
      Some(decode_json_string(value, field))
    ("summary_checker", { "summary_checker": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("command_line", { "command_line": value, .. }) =>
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
    ("path", { "path": value, .. }) => Some(decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise ThreadxBoardEvidenceHandoffPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise ThreadxBoardEvidenceHandoffPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_now", { "may_open_device_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("live_evidence_present", { "live_evidence_present": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("require_blocked_plan", { "require_blocked_plan": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("require_no_live_evidence", { "require_no_live_evidence": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "complete_evidence_checker_is_future_only",
      { "complete_evidence_checker_is_future_only": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("may_open_device_when_run", { "may_open_device_when_run": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("executes_now", { "executes_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "requires_complete_evidence_package",
      { "requires_complete_evidence_package": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(decode_json_bool(value, field))
    _ => None
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise ThreadxBoardEvidenceHandoffPolicyError {
  match (field, json) {
    ("requirement_count", { "requirement_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("blocked_count", { "blocked_count": value, .. }) =>
      Some(decode_json_int(value, field))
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
fn json_optional_string_array(
  json : Json,
  field : String,
) -> Array[String]? raise ThreadxBoardEvidenceHandoffPolicyError {
  match (field, json) {
    ("args", { "args": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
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
fn json_string_or_empty(json : Json, field : String) -> String {
  match (json_optional_string(json, field) catch { _ => None }) {
    Some(value) => value
    None => ""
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
fn json_int_or_default(json : Json, field : String, default : Int) -> Int {
  match (json_optional_int(json, field) catch { _ => None }) {
    Some(value) => value
    None => default
  }
}

///|
fn decode_json_string_array(
  values : Array[Json],
  field : String,
) -> Array[String] raise ThreadxBoardEvidenceHandoffPolicyError {
  let out : Array[String] = []
  for value in values {
    out.push(decode_json_string(value, field))
  }
  out
}

///|
fn decode_json_string(
  json : Json,
  field : String,
) -> String raise ThreadxBoardEvidenceHandoffPolicyError {
  @json.from_json(json) catch {
    _ => raise InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise ThreadxBoardEvidenceHandoffPolicyError {
  @json.from_json(json) catch {
    _ => raise InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise ThreadxBoardEvidenceHandoffPolicyError {
  @json.from_json(json) catch {
    _ => raise InvalidField(field, json.stringify())
  }
}
