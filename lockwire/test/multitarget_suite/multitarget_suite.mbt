///|
/// MoonBit policy tests for multitarget link evidence handoff suite summaries.
///
/// This package owns JSON/policy, digest-fact, and file-fact correctness that
/// used to live inside `check-multitarget-link-evidence-handoff-suite.ps1`.
/// It parses JSON text and explicit runner-supplied facts only; scripts still
/// own file existence, file reading, stdout/stderr SHA256, artifact SHA256,
/// plan digest SHA256, and real device evidence.

///|
pub fn multitarget_suite_policy_schema() -> String {
  "lockwire.multitarget-link-evidence-handoff-suite.v1"
}

///|
pub(all) suberror MultitargetSuitePolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct MultitargetSuitePolicyRequirement {
  allow_failed : Bool
  require_ready : Bool
  require_no_live_execution : Bool
  require_host_targets : Bool
  require_embedded_blocked : Bool
  require_threadx_handoff : Bool
} derive(Eq, Debug)

///|
pub(all) struct MultitargetSuitePolicyReport {
  schema : String
  status : String
  board_id : String
  target_count : Int
  target_entry_count : Int
  command_count : Int
  artifact_count : Int
  executes_live_io : Bool
  may_open_device_now : Bool
  threadx_handoff_status : String
  schema_error_count : Int
  status_policy_failure_count : Int
  no_live_policy_failure_count : Int
  target_policy_failure_count : Int
  threadx_policy_failure_count : Int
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
pub(all) struct MultitargetSuiteDigestFacts {
  windows_npcap_plan_sha256 : String
  windows_npcap_plan_digest : String
  linux_raw_plan_sha256 : String
  linux_raw_plan_digest : String
  stm32_threadx_plan_sha256 : String
  stm32_threadx_plan_digest : String
  threadx_handoff_plan_sha256 : String
  threadx_handoff_plan_digest : String
  commands_text_sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct MultitargetSuiteDigestFactPolicyReport {
  schema : String
  suite_schema : String
  digest_source_line_count : Int
  digest_source_shape_failure_count : Int
  digest_source_mismatch_count : Int
  cross_file_digest_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_plan_digest_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct MultitargetSuiteFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct MultitargetSuiteTargetPlanFact {
  target : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  digest : String
  executes_live_io : Bool
  may_open_device_now : Bool
} derive(Eq, Debug)

///|
pub(all) struct MultitargetSuiteThreadxHandoffFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  digest : String
  status : String
  executes_live_io : Bool
  may_open_device_now : Bool
} derive(Eq, Debug)

///|
pub(all) struct MultitargetSuiteCommandStreamFact {
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  pass_marker_present : Bool
} derive(Eq, Debug)

///|
pub(all) struct MultitargetSuiteFileFacts {
  commands_text_fact : MultitargetSuiteFileFact
  commands_text_lines : Array[String]
  target_plan_facts : Array[MultitargetSuiteTargetPlanFact]
  threadx_handoff_fact : MultitargetSuiteThreadxHandoffFact
  command_stream_facts : Array[MultitargetSuiteCommandStreamFact]
  artifact_facts : Array[MultitargetSuiteFileFact]
} derive(Eq, Debug)

///|
pub(all) struct MultitargetSuiteFileFactPolicyReport {
  schema : String
  suite_schema : String
  status : String
  target_count : Int
  command_count : Int
  artifact_count : Int
  commands_text_line_count : Int
  target_plan_fact_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  artifact_fact_count : Int
  commands_text_file_fact_mismatch_count : Int
  commands_text_line_mismatch_count : Int
  target_plan_file_fact_mismatch_count : Int
  threadx_handoff_file_fact_mismatch_count : Int
  command_stream_fact_mismatch_count : Int
  artifact_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_plan_digest_sha256 : Bool
  replaces_stdout_pass_tokens : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn multitarget_suite_default_requirement() -> MultitargetSuitePolicyRequirement {
  {
    allow_failed: false,
    require_ready: true,
    require_no_live_execution: true,
    require_host_targets: true,
    require_embedded_blocked: true,
    require_threadx_handoff: true,
  }
}

///|
pub fn multitarget_suite_digest_fact_policy_schema() -> String {
  "lockwire.multitarget-link-evidence-handoff-suite-digest-fact-policy.v1"
}

///|
pub fn multitarget_suite_file_fact_policy_schema() -> String {
  "lockwire.multitarget-link-evidence-handoff-suite-file-fact-policy.v1"
}

///|
pub fn multitarget_suite_policy_report_from_json(
  text : String,
  requirement? : MultitargetSuitePolicyRequirement = multitarget_suite_default_requirement(),
) -> MultitargetSuitePolicyReport {
  multitarget_suite_policy_report_from_json_unchecked(text, requirement) catch {
    _ => multitarget_suite_policy_error_report()
  }
}

///|
pub fn multitarget_suite_digest_fact_policy_report_from_json(
  text : String,
  facts : MultitargetSuiteDigestFacts,
) -> MultitargetSuiteDigestFactPolicyReport {
  multitarget_suite_digest_fact_policy_report_from_json_unchecked(text, facts) catch {
    _ => multitarget_suite_digest_fact_policy_error_report()
  }
}

///|
pub fn multitarget_suite_file_fact_policy_report_from_json(
  text : String,
  facts : MultitargetSuiteFileFacts,
) -> MultitargetSuiteFileFactPolicyReport {
  multitarget_suite_file_fact_policy_report_from_json_unchecked(text, facts) catch {
    _ => multitarget_suite_file_fact_policy_error_report()
  }
}

///|
fn multitarget_suite_policy_report_from_json_unchecked(
  text : String,
  requirement : MultitargetSuitePolicyRequirement,
) -> MultitargetSuitePolicyReport raise MultitargetSuitePolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise MultitargetSuitePolicyError::ParseFailed(err.to_string())
  }
  let targets = json_required_array(parsed, "targets")
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  let threadx = json_required_object(parsed, "threadx_board_evidence_handoff")
  let status = json_required_string(parsed, "status")
  let target_count = json_required_int(parsed, "target_count")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let may_open_device_now = json_required_bool(parsed, "may_open_device_now")
  {
    schema: json_required_string(parsed, "schema"),
    status,
    board_id: json_required_string(parsed, "board_id"),
    target_count,
    target_entry_count: targets.length(),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    executes_live_io,
    may_open_device_now,
    threadx_handoff_status: json_required_string(threadx, "status"),
    schema_error_count: count_schema_errors(parsed),
    status_policy_failure_count: count_status_policy_failures(
      status, requirement,
    ),
    no_live_policy_failure_count: count_no_live_policy_failures(
      executes_live_io, may_open_device_now, requirement,
    ),
    target_policy_failure_count: count_target_policy_failures(
      targets, target_count, requirement,
    ),
    threadx_policy_failure_count: count_threadx_policy_failures(
      threadx, requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(commands),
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
fn multitarget_suite_digest_fact_policy_report_from_json_unchecked(
  text : String,
  facts : MultitargetSuiteDigestFacts,
) -> MultitargetSuiteDigestFactPolicyReport raise MultitargetSuitePolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise MultitargetSuitePolicyError::ParseFailed(err.to_string())
  }
  let targets = json_required_array(parsed, "targets")
  let threadx = json_required_object(parsed, "threadx_board_evidence_handoff")
  let source = json_required_string(parsed, "digest_source")
  {
    schema: multitarget_suite_digest_fact_policy_schema(),
    suite_schema: json_required_string(parsed, "schema"),
    digest_source_line_count: count_digest_source_lines(source),
    digest_source_shape_failure_count: count_digest_source_shape_failures(
      parsed, targets, source,
    ),
    digest_source_mismatch_count: bool_count(
      source !=
      multitarget_suite_expected_digest_source(parsed, targets, threadx),
    ),
    cross_file_digest_mismatch_count: count_cross_file_digest_mismatches(
      parsed, targets, threadx, facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_plan_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn multitarget_suite_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : MultitargetSuiteFileFacts,
) -> MultitargetSuiteFileFactPolicyReport raise MultitargetSuitePolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise MultitargetSuitePolicyError::ParseFailed(err.to_string())
  }
  let targets = json_required_array(parsed, "targets")
  let threadx = json_required_object(parsed, "threadx_board_evidence_handoff")
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  {
    schema: multitarget_suite_file_fact_policy_schema(),
    suite_schema: json_required_string(parsed, "schema"),
    status: json_required_string(parsed, "status"),
    target_count: json_required_int(parsed, "target_count"),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    commands_text_line_count: facts.commands_text_lines.length(),
    target_plan_fact_count: facts.target_plan_facts.length(),
    expected_command_stream_fact_count: commands.length() * 2,
    command_stream_fact_count: facts.command_stream_facts.length(),
    artifact_fact_count: facts.artifact_facts.length(),
    commands_text_file_fact_mismatch_count: count_suite_commands_text_file_fact_mismatches(
      parsed,
      facts.commands_text_fact,
    ),
    commands_text_line_mismatch_count: count_suite_commands_text_line_mismatches(
      parsed,
      commands,
      facts.commands_text_lines,
    ),
    target_plan_file_fact_mismatch_count: count_suite_target_plan_file_fact_mismatches(
      targets,
      facts.target_plan_facts,
    ),
    threadx_handoff_file_fact_mismatch_count: count_suite_threadx_handoff_file_fact_mismatches(
      threadx,
      facts.threadx_handoff_fact,
    ),
    command_stream_fact_mismatch_count: count_suite_command_stream_fact_mismatches(
      commands,
      facts.command_stream_facts,
    ),
    artifact_file_fact_mismatch_count: count_suite_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_plan_digest_sha256: false,
    replaces_stdout_pass_tokens: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn multitarget_suite_policy_error_report() -> MultitargetSuitePolicyReport {
  {
    schema: "",
    status: "",
    board_id: "",
    target_count: 0,
    target_entry_count: 0,
    command_count: 0,
    artifact_count: 0,
    executes_live_io: false,
    may_open_device_now: false,
    threadx_handoff_status: "",
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    target_policy_failure_count: 0,
    threadx_policy_failure_count: 0,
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
pub fn multitarget_suite_digest_fact_policy_error_report() -> MultitargetSuiteDigestFactPolicyReport {
  {
    schema: multitarget_suite_digest_fact_policy_schema(),
    suite_schema: "",
    digest_source_line_count: 0,
    digest_source_shape_failure_count: 0,
    digest_source_mismatch_count: 0,
    cross_file_digest_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_plan_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn multitarget_suite_file_fact_policy_error_report() -> MultitargetSuiteFileFactPolicyReport {
  {
    schema: multitarget_suite_file_fact_policy_schema(),
    suite_schema: "",
    status: "",
    target_count: 0,
    command_count: 0,
    artifact_count: 0,
    commands_text_line_count: 0,
    target_plan_fact_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    artifact_fact_count: 0,
    commands_text_file_fact_mismatch_count: 0,
    commands_text_line_mismatch_count: 0,
    target_plan_file_fact_mismatch_count: 0,
    threadx_handoff_file_fact_mismatch_count: 0,
    command_stream_fact_mismatch_count: 0,
    artifact_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_plan_digest_sha256: false,
    replaces_stdout_pass_tokens: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn MultitargetSuitePolicyReport::passes(
  self : MultitargetSuitePolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == multitarget_suite_policy_schema() &&
  is_valid_suite_status(self.status) &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.target_policy_failure_count == 0 &&
  self.threadx_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_cross_file_digest &&
  !self.replaces_stdout_pass_tokens &&
  !self.live_io_evidence
}

///|
pub fn MultitargetSuiteDigestFactPolicyReport::passes(
  self : MultitargetSuiteDigestFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == multitarget_suite_digest_fact_policy_schema() &&
  self.suite_schema == multitarget_suite_policy_schema() &&
  self.digest_source_line_count == 9 &&
  self.digest_source_shape_failure_count == 0 &&
  self.digest_source_mismatch_count == 0 &&
  self.cross_file_digest_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_plan_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn MultitargetSuiteFileFactPolicyReport::passes(
  self : MultitargetSuiteFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == multitarget_suite_file_fact_policy_schema() &&
  self.suite_schema == multitarget_suite_policy_schema() &&
  is_valid_suite_status(self.status) &&
  self.target_count == 3 &&
  self.command_count == 8 &&
  self.artifact_count == 5 &&
  self.commands_text_line_count == self.command_count &&
  self.target_plan_fact_count == 3 &&
  self.expected_command_stream_fact_count == 16 &&
  self.command_stream_fact_count == self.expected_command_stream_fact_count &&
  self.artifact_fact_count == 5 &&
  self.commands_text_file_fact_mismatch_count == 0 &&
  self.commands_text_line_mismatch_count == 0 &&
  self.target_plan_file_fact_mismatch_count == 0 &&
  self.threadx_handoff_file_fact_mismatch_count == 0 &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_plan_digest_sha256 &&
  !self.replaces_stdout_pass_tokens &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
fn count_suite_commands_text_file_fact_mismatches(
  suite : Json,
  fact : MultitargetSuiteFileFact,
) -> Int {
  let mut count = 0
  if fact.label != "multitarget suite commands text" {
    count += 1
  }
  if fact.path == "" ||
    fact.path != json_string_or_empty(suite, "commands_text_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(suite, "commands_text_sha256") {
    count += 1
  }
  count
}

///|
fn count_suite_commands_text_line_mismatches(
  suite : Json,
  commands : ArrayView[Json],
  lines : ArrayView[String],
) -> Int {
  let mut count = 0
  let expected = expected_suite_command_text_lines(suite)
  let names = expected_command_names()
  if commands.length() != expected.length() {
    count += 1
  }
  if lines.length() != expected.length() {
    count += 1
  }
  for index in 0..<expected.length() {
    if index < lines.length() {
      if lines[index] != expected[index] {
        count += 1
      }
    } else {
      count += 1
    }
  }
  for index in 0..<names.length() {
    if index < commands.length() {
      if json_string_or_empty(commands[index], "name") != names[index] {
        count += 1
      }
    } else {
      count += 1
    }
  }
  count
}

///|
fn expected_suite_command_text_lines(suite : Json) -> Array[String] {
  let out_dir = json_string_or_empty(suite, "out_dir")
  let target_root = path_join_fragment(out_dir, "target-handoffs")
  let threadx_out = path_join_fragment(out_dir, "threadx-board-evidence")
  let board_id = json_string_or_empty(suite, "board_id")
  [
    target_plan_command_line("windows-npcap", target_root),
    target_check_command_line("windows-npcap", target_root),
    target_plan_command_line("linux-raw", target_root),
    target_check_command_line("linux-raw", target_root),
    target_plan_command_line("stm32-threadx", target_root),
    target_check_command_line("stm32-threadx", target_root),
    threadx_plan_command_line(threadx_out, board_id),
    threadx_check_command_line(threadx_out),
  ]
}

///|
fn target_plan_command_line(target : String, target_root : String) -> String {
  format_suite_command([
    "-ExecutionPolicy", "Bypass", "-File", "scripts\\link-readiness-handoff-target-plan.ps1",
    "-Target", target, "-OutDir", target_root, "-Mode", "send-capture", "-TimeoutMs",
    "100", "-Attempts", "3", "-Filter", "ether proto 0x88b5", "-Ethertype", "0x88b5",
    "-PayloadHex", "de ad be ef",
  ])
}

///|
fn target_check_command_line(target : String, target_root : String) -> String {
  let target_plan_path = path_join_fragment(
    path_join_fragment(target_root, target),
    "link-readiness-handoff-target-plan.json",
  )
  let requirement = if target == "stm32-threadx" {
    "-RequireBlockedEmbedded"
  } else {
    "-RequireHostCommands"
  }
  format_suite_command([
    "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-link-readiness-handoff-target-plan.ps1",
    "-PlanPath", target_plan_path, "-Target", target, "-RequireNoLiveExecution",
    requirement,
  ])
}

///|
fn threadx_plan_command_line(threadx_out : String, board_id : String) -> String {
  format_suite_command([
    "-ExecutionPolicy", "Bypass", "-File", "scripts\\threadx-board-evidence-handoff-plan.ps1",
    "-OutDir", threadx_out, "-BoardId", board_id,
  ])
}

///|
fn threadx_check_command_line(threadx_out : String) -> String {
  format_suite_command([
    "-ExecutionPolicy",
    "Bypass",
    "-File",
    "scripts\\check-threadx-board-evidence-handoff-plan.ps1",
    "-PlanPath",
    path_join_fragment(threadx_out, "threadx-board-evidence-handoff-plan.json"),
    "-RequireNoLiveExecution",
    "-RequireBlockedTemplate",
  ])
}

///|
fn format_suite_command(args : ArrayView[String]) -> String {
  let parts : Array[String] = [quote_multitarget_suite_arg("powershell")]
  for arg in args {
    parts.push(quote_multitarget_suite_arg(arg))
  }
  parts.join(" ")
}

///|
fn quote_multitarget_suite_arg(arg : String) -> String {
  if requires_multitarget_suite_arg_quote(arg) {
    "\"\{arg.replace(old="\"", new="\\\"")}\""
  } else {
    arg
  }
}

///|
fn requires_multitarget_suite_arg_quote(arg : String) -> Bool {
  arg.contains(" ") ||
  arg.contains("\t") ||
  arg.contains("\n") ||
  arg.contains("\"") ||
  arg.contains("<") ||
  arg.contains(">") ||
  arg.contains("&") ||
  arg.contains("|") ||
  arg.contains("{") ||
  arg.contains("}")
}

///|
fn path_join_fragment(base : String, child : String) -> String {
  if base == "" {
    child
  } else {
    "\{base}\\\{child}"
  }
}

///|
fn count_suite_target_plan_file_fact_mismatches(
  targets : ArrayView[Json],
  facts : ArrayView[MultitargetSuiteTargetPlanFact],
) -> Int {
  let mut count = 0
  for target_id in required_target_ids() {
    if count_target_id(targets, target_id) != 1 ||
      count_suite_target_plan_fact(facts, target_id) != 1 {
      count += 1
    } else {
      match
        (
          suite_target_by_id(targets, target_id),
          suite_target_plan_fact_by_id(facts, target_id),
        ) {
        (Some(target), Some(fact)) =>
          count += count_suite_target_plan_file_fact_mismatch(target, fact)
        _ => count += 1
      }
    }
  }
  for fact in facts {
    if !suite_target_fact_has_known_target(fact, targets) {
      count += 1
    }
  }
  count
}

///|
fn count_suite_target_plan_file_fact_mismatch(
  target : Json,
  fact : MultitargetSuiteTargetPlanFact,
) -> Int {
  let mut count = 0
  if fact.path == "" || fact.path != json_string_or_empty(target, "plan_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(target, "plan_sha256") {
    count += 1
  }
  if fact.digest == "" ||
    fact.digest != json_string_or_empty(target, "plan_digest") {
    count += 1
  }
  if fact.executes_live_io || fact.may_open_device_now {
    count += 1
  }
  if json_int_or_default(target, "plan_command_exit_code", -1) != 0 ||
    json_int_or_default(target, "check_command_exit_code", -1) != 0 {
    count += 1
  }
  count
}

///|
fn count_suite_threadx_handoff_file_fact_mismatches(
  threadx : Json,
  fact : MultitargetSuiteThreadxHandoffFact,
) -> Int {
  let mut count = 0
  if fact.label != "threadx board evidence handoff plan" {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(threadx, "plan_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(threadx, "plan_sha256") {
    count += 1
  }
  if fact.digest == "" ||
    fact.digest != json_string_or_empty(threadx, "plan_digest") {
    count += 1
  }
  if fact.status != "blocked-template-ready" ||
    fact.status != json_string_or_empty(threadx, "status") {
    count += 1
  }
  if fact.executes_live_io || fact.may_open_device_now {
    count += 1
  }
  if json_int_or_default(threadx, "plan_command_exit_code", -1) != 0 ||
    json_int_or_default(threadx, "check_command_exit_code", -1) != 0 {
    count += 1
  }
  count
}

///|
fn count_suite_command_stream_fact_mismatches(
  commands : ArrayView[Json],
  facts : ArrayView[MultitargetSuiteCommandStreamFact],
) -> Int {
  let mut count = 0
  for command in commands {
    count += count_suite_command_stream_fact_mismatch(command, facts, "stdout")
    count += count_suite_command_stream_fact_mismatch(command, facts, "stderr")
  }
  for fact in facts {
    if !suite_command_stream_fact_has_known_command(fact, commands) ||
      suite_command_stream_fact_has_impossible_marker(fact) {
      count += 1
    }
  }
  count
}

///|
fn count_suite_command_stream_fact_mismatch(
  command : Json,
  facts : ArrayView[MultitargetSuiteCommandStreamFact],
  stream : String,
) -> Int {
  let name = json_string_or_empty(command, "name")
  if count_suite_command_stream_fact(facts, name, stream) != 1 {
    return 1
  }
  match suite_command_stream_fact_by_name(facts, name, stream) {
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
      if command_name_is_suite_checker(command) &&
        stream == "stdout" &&
        !fact.pass_marker_present {
        count += 1
      }
      count
    }
    None => 1
  }
}

///|
fn count_suite_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[MultitargetSuiteFileFact],
) -> Int {
  let mut count = 0
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 ||
      count_suite_artifact_fact(facts, label) != 1 {
      count += 1
    } else {
      match
        (
          suite_artifact_by_label(artifacts, label),
          suite_artifact_fact_by_label(facts, label),
        ) {
        (Some(artifact), Some(fact)) =>
          count += count_suite_artifact_file_fact_mismatch(artifact, fact)
        _ => count += 1
      }
    }
  }
  count
}

///|
fn count_suite_artifact_file_fact_mismatch(
  artifact : Json,
  fact : MultitargetSuiteFileFact,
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
fn count_schema_errors(suite : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(suite, "schema") != multitarget_suite_policy_schema() {
    count += 1
  }
  if !is_valid_suite_status(json_string_or_empty(suite, "status")) {
    count += 1
  }
  if json_string_or_empty(suite, "board_id") == "" ||
    json_string_or_empty(suite, "workspace_root") == "" ||
    json_string_or_empty(suite, "out_dir") == "" ||
    json_string_or_empty(suite, "summary_path") == "" ||
    json_string_or_empty(suite, "commands_text_path") == "" ||
    json_string_or_empty(suite, "commands_text_sha256") == "" ||
    json_string_or_empty(suite, "plan_digest") == "" {
    count += 1
  }
  count
}

///|
fn multitarget_suite_expected_digest_source(
  suite : Json,
  targets : ArrayView[Json],
  threadx : Json,
) -> String {
  let schema = json_string_or_empty(suite, "schema")
  let status = json_string_or_empty(suite, "status")
  let board_id = json_string_or_empty(suite, "board_id")
  let target_digest = target_digest_lines_joined(targets)
  let threadx_sha256 = json_string_or_empty(threadx, "plan_sha256")
  let threadx_digest = json_string_or_empty(threadx, "plan_digest")
  let commands_sha256 = json_string_or_empty(suite, "commands_text_sha256")
  [
    "schema=\{schema}",
    "status=\{status}",
    "board_id=\{board_id}",
    "target_digest=\{target_digest}",
    "threadx_sha256=\{threadx_sha256}",
    "threadx_digest=\{threadx_digest}",
    "commands_sha256=\{commands_sha256}",
  ].join("\n")
}

///|
fn count_digest_source_shape_failures(
  suite : Json,
  targets : ArrayView[Json],
  source : String,
) -> Int {
  let mut count = 0
  if json_string_or_empty(suite, "schema") != multitarget_suite_policy_schema() {
    count += 1
  }
  if json_string_or_empty(suite, "plan_digest") == "" {
    count += 1
  }
  if source == "" {
    count += 1
  }
  if count_digest_source_lines(source) != 6 + targets.length() {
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
  suite : Json,
  targets : ArrayView[Json],
  threadx : Json,
  facts : MultitargetSuiteDigestFacts,
) -> Int {
  let mut count = 0
  count += bool_count(
    facts.windows_npcap_plan_sha256 == "" ||
    facts.windows_npcap_plan_sha256 != target_sha256(targets, "windows-npcap"),
  )
  count += bool_count(
    facts.windows_npcap_plan_digest == "" ||
    facts.windows_npcap_plan_digest != target_digest(targets, "windows-npcap"),
  )
  count += bool_count(
    facts.linux_raw_plan_sha256 == "" ||
    facts.linux_raw_plan_sha256 != target_sha256(targets, "linux-raw"),
  )
  count += bool_count(
    facts.linux_raw_plan_digest == "" ||
    facts.linux_raw_plan_digest != target_digest(targets, "linux-raw"),
  )
  count += bool_count(
    facts.stm32_threadx_plan_sha256 == "" ||
    facts.stm32_threadx_plan_sha256 != target_sha256(targets, "stm32-threadx"),
  )
  count += bool_count(
    facts.stm32_threadx_plan_digest == "" ||
    facts.stm32_threadx_plan_digest != target_digest(targets, "stm32-threadx"),
  )
  count += bool_count(
    facts.threadx_handoff_plan_sha256 == "" ||
    facts.threadx_handoff_plan_sha256 !=
    json_string_or_empty(threadx, "plan_sha256"),
  )
  count += bool_count(
    facts.threadx_handoff_plan_digest == "" ||
    facts.threadx_handoff_plan_digest !=
    json_string_or_empty(threadx, "plan_digest"),
  )
  count += bool_count(
    facts.commands_text_sha256 == "" ||
    facts.commands_text_sha256 !=
    json_string_or_empty(suite, "commands_text_sha256"),
  )
  count
}

///|
fn target_digest_lines_joined(targets : ArrayView[Json]) -> String {
  let lines : Array[String] = []
  for target in targets {
    let target_id = json_string_or_empty(target, "target")
    let status = json_string_or_empty(target, "status")
    let sha256 = json_string_or_empty(target, "plan_sha256")
    let digest = json_string_or_empty(target, "plan_digest")
    lines.push("\{target_id}|\{status}|\{sha256}|\{digest}")
  }
  lines.join("\n")
}

///|
fn target_sha256(targets : ArrayView[Json], target_id : String) -> String {
  for target in targets {
    if json_string_or_empty(target, "target") == target_id {
      return json_string_or_empty(target, "plan_sha256")
    }
  }
  ""
}

///|
fn target_digest(targets : ArrayView[Json], target_id : String) -> String {
  for target in targets {
    if json_string_or_empty(target, "target") == target_id {
      return json_string_or_empty(target, "plan_digest")
    }
  }
  ""
}

///|
fn count_status_policy_failures(
  status : String,
  requirement : MultitargetSuitePolicyRequirement,
) -> Int {
  let mut count = 0
  if status == "failed" && !requirement.allow_failed {
    count += 1
  }
  if requirement.require_ready && status != "handoff-suite-ready" {
    count += 1
  }
  count
}

///|
fn count_no_live_policy_failures(
  executes_live_io : Bool,
  may_open_device_now : Bool,
  requirement : MultitargetSuitePolicyRequirement,
) -> Int {
  if !requirement.require_no_live_execution {
    return 0
  }
  bool_count(executes_live_io) + bool_count(may_open_device_now)
}

///|
fn count_target_policy_failures(
  targets : ArrayView[Json],
  target_count : Int,
  requirement : MultitargetSuitePolicyRequirement,
) -> Int {
  let mut count = 0
  if target_count != 3 || targets.length() != 3 {
    count += 1
  }
  for id in required_target_ids() {
    if count_target_id(targets, id) != 1 {
      count += 1
    }
  }
  for target in targets {
    let id = json_string_or_empty(target, "target")
    let status = json_string_or_empty(target, "status")
    if id == "" ||
      status == "" ||
      json_string_or_empty(target, "plan_path") == "" ||
      json_string_or_empty(target, "plan_sha256") == "" ||
      json_string_or_empty(target, "plan_digest") == "" {
      count += 1
    }
    if json_int_or_default(target, "plan_command_exit_code", -1) != 0 ||
      json_int_or_default(target, "check_command_exit_code", -1) != 0 {
      count += 1
    }
    if json_bool_or_default(target, "executes_live_io", false) ||
      json_bool_or_default(target, "may_open_device_now", false) {
      count += 1
    }
    if requirement.require_host_targets &&
      (id == "windows-npcap" || id == "linux-raw") &&
      !(status == "needs-interface" || status == "ready") {
      count += 1
    }
    if requirement.require_embedded_blocked &&
      id == "stm32-threadx" &&
      status != "blocked" {
      count += 1
    }
  }
  count
}

///|
fn count_threadx_policy_failures(
  threadx : Json,
  requirement : MultitargetSuitePolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_threadx_handoff &&
    json_string_or_empty(threadx, "status") != "blocked-template-ready" {
    count += 1
  }
  if json_string_or_empty(threadx, "plan_path") == "" ||
    json_string_or_empty(threadx, "plan_sha256") == "" ||
    json_string_or_empty(threadx, "plan_digest") == "" {
    count += 1
  }
  if json_int_or_default(threadx, "plan_command_exit_code", -1) != 0 ||
    json_int_or_default(threadx, "check_command_exit_code", -1) != 0 {
    count += 1
  }
  if json_bool_or_default(threadx, "executes_live_io", false) ||
    json_bool_or_default(threadx, "may_open_device_now", false) {
    count += 1
  }
  count
}

///|
fn count_command_shape_failures(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  if commands.length() != 8 {
    count += 1
  }
  for name in expected_command_names() {
    if count_command_name(commands, name) != 1 {
      count += 1
    }
  }
  for command in commands {
    if json_int_or_default(command, "exit_code", -1) != 0 {
      count += 1
    }
    if json_string_or_empty(command, "name") == "" ||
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
fn required_target_ids() -> Array[String] {
  ["windows-npcap", "linux-raw", "stm32-threadx"]
}

///|
fn expected_command_names() -> Array[String] {
  [
    "target windows-npcap handoff plan", "target windows-npcap handoff checker",
    "target linux-raw handoff plan", "target linux-raw handoff checker", "target stm32-threadx handoff plan",
    "target stm32-threadx handoff checker", "threadx board evidence handoff plan",
    "threadx board evidence handoff checker",
  ]
}

///|
fn required_artifact_labels() -> Array[String] {
  [
    "multitarget suite commands text", "windows-npcap target handoff plan", "linux-raw target handoff plan",
    "stm32-threadx target handoff plan", "threadx board evidence handoff plan",
  ]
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
fn count_suite_target_plan_fact(
  facts : ArrayView[MultitargetSuiteTargetPlanFact],
  target_id : String,
) -> Int {
  let mut count = 0
  for fact in facts {
    if fact.target == target_id {
      count += 1
    }
  }
  count
}

///|
fn count_suite_command_stream_fact(
  facts : ArrayView[MultitargetSuiteCommandStreamFact],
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
fn count_suite_artifact_fact(
  facts : ArrayView[MultitargetSuiteFileFact],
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
fn suite_target_by_id(targets : ArrayView[Json], target_id : String) -> Json? {
  for target in targets {
    if json_string_or_empty(target, "target") == target_id {
      return Some(target)
    }
  }
  None
}

///|
fn suite_target_plan_fact_by_id(
  facts : ArrayView[MultitargetSuiteTargetPlanFact],
  target_id : String,
) -> MultitargetSuiteTargetPlanFact? {
  for fact in facts {
    if fact.target == target_id {
      return Some(fact)
    }
  }
  None
}

///|
fn suite_target_fact_has_known_target(
  fact : MultitargetSuiteTargetPlanFact,
  targets : ArrayView[Json],
) -> Bool {
  for target in targets {
    if fact.target == json_string_or_empty(target, "target") {
      return true
    }
  }
  false
}

///|
fn suite_artifact_by_label(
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
fn suite_artifact_fact_by_label(
  facts : ArrayView[MultitargetSuiteFileFact],
  label : String,
) -> MultitargetSuiteFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn suite_command_stream_fact_by_name(
  facts : ArrayView[MultitargetSuiteCommandStreamFact],
  command_name : String,
  stream : String,
) -> MultitargetSuiteCommandStreamFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn suite_command_stream_fact_has_known_command(
  fact : MultitargetSuiteCommandStreamFact,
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
fn suite_command_stream_fact_has_impossible_marker(
  fact : MultitargetSuiteCommandStreamFact,
) -> Bool {
  fact.pass_marker_present &&
  !(fact.stream == "stdout" && fact.command_name.contains("checker"))
}

///|
fn command_name_is_suite_checker(command : Json) -> Bool {
  json_string_or_empty(command, "name").contains("checker")
}

///|
fn is_valid_suite_status(status : String) -> Bool {
  status == "handoff-suite-ready" || status == "failed"
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise MultitargetSuitePolicyError {
  match (field, json) {
    (
      "threadx_board_evidence_handoff",
      { "threadx_board_evidence_handoff": Object(_) as value, .. },
    ) => value
    _ => raise MultitargetSuitePolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise MultitargetSuitePolicyError {
  match (field, json) {
    ("targets", { "targets": Array(values), .. }) => values
    ("commands", { "commands": Array(values), .. }) => values
    ("artifacts", { "artifacts": Array(values), .. }) => values
    _ => raise MultitargetSuitePolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise MultitargetSuitePolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise MultitargetSuitePolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise MultitargetSuitePolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("board_id", { "board_id": value, .. }) =>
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
    ("plan_digest", { "plan_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest_source", { "digest_source": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("plan_path", { "plan_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("plan_sha256", { "plan_sha256": value, .. }) =>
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
    ("label", { "label": value, .. }) => Some(decode_json_string(value, field))
    ("path", { "path": value, .. }) => Some(decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_int(
  json : Json,
  field : String,
) -> Int raise MultitargetSuitePolicyError {
  match json_optional_int(json, field) {
    Some(value) => value
    None => raise MultitargetSuitePolicyError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise MultitargetSuitePolicyError {
  match (field, json) {
    ("target_count", { "target_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("plan_command_exit_code", { "plan_command_exit_code": value, .. }) =>
      Some(decode_json_int(value, field))
    ("check_command_exit_code", { "check_command_exit_code": value, .. }) =>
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
) -> Bool raise MultitargetSuitePolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise MultitargetSuitePolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise MultitargetSuitePolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_now", { "may_open_device_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(decode_json_bool(value, field))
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
) -> String raise MultitargetSuitePolicyError {
  @json.from_json(json) catch {
    _ =>
      raise MultitargetSuitePolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise MultitargetSuitePolicyError {
  @json.from_json(json) catch {
    _ =>
      raise MultitargetSuitePolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise MultitargetSuitePolicyError {
  @json.from_json(json) catch {
    _ =>
      raise MultitargetSuitePolicyError::InvalidField(field, json.stringify())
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
