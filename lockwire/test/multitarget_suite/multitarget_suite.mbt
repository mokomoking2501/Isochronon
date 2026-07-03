///|
/// MoonBit policy tests for multitarget link evidence handoff suite summaries.
///
/// This package owns JSON/policy correctness that used to live inside
/// `check-multitarget-link-evidence-handoff-suite.ps1`. It parses JSON text
/// only; scripts still own file existence, stdout/stderr SHA256, checker PASS
/// tokens, file SHA256, plan digest SHA256, and real device evidence.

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
