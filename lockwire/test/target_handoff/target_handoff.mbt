///|
/// MoonBit policy tests for target-specific link readiness handoff plans.
///
/// This package owns JSON/policy correctness that used to live inside
/// `check-link-readiness-handoff-target-plan.ps1`. It parses JSON text,
/// explicit digest facts, explicit file/hash facts, and explicit checker stdout
/// facts only; scripts still own file existence, file reading, SHA256
/// calculation, checker execution, plan digest SHA256, and real target
/// evidence.

///|
pub fn target_handoff_policy_schema() -> String {
  "lockwire.link-readiness-handoff-target.v1"
}

///|
pub(all) suberror TargetHandoffPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct TargetHandoffPolicyRequirement {
  expected_target : String
  require_no_live_execution : Bool
  require_host_commands : Bool
  require_blocked_embedded : Bool
} derive(Eq, Debug)

///|
pub(all) struct TargetHandoffPolicyReport {
  schema : String
  target : String
  target_id : String
  status : String
  handoff_kind : String
  adapter : String
  selected_interface : String
  interface_placeholder : String
  command_count : Int
  script_ref_count : Int
  blocked_reason_count : Int
  executes_live_io : Bool
  may_open_device_now : Bool
  policy_requires_operator_review : Bool
  policy_requires_exact_interface_confirmation : Bool
  schema_error_count : Int
  target_policy_failure_count : Int
  status_policy_failure_count : Int
  no_live_policy_failure_count : Int
  host_command_shape_failure_count : Int
  embedded_policy_failure_count : Int
  policy_shape_failure_count : Int
  script_ref_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_cross_file_digest : Bool
  replaces_stdout_pass_tokens : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct TargetHandoffDigestFacts {
  commands_text_sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct TargetHandoffDigestFactPolicyReport {
  schema : String
  plan_schema : String
  target : String
  digest_source_line_count : Int
  digest_source_shape_failure_count : Int
  digest_source_mismatch_count : Int
  commands_text_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_plan_digest_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct TargetHandoffFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct TargetHandoffCheckerStdoutFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  stdout : String
} derive(Eq, Debug)

///|
pub(all) struct TargetHandoffFileFacts {
  commands_text_fact : TargetHandoffFileFact
  commands_text_lines : Array[String]
  checker_stdout_fact : TargetHandoffCheckerStdoutFact
} derive(Eq, Debug)

///|
pub(all) struct TargetHandoffFileFactPolicyReport {
  schema : String
  plan_schema : String
  target : String
  status : String
  command_count : Int
  commands_text_line_count : Int
  commands_text_file_fact_mismatch_count : Int
  commands_text_line_mismatch_count : Int
  checker_stdout_fact_mismatch_count : Int
  checker_stdout_marker_failure_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_plan_digest_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn target_handoff_default_requirement() -> TargetHandoffPolicyRequirement {
  {
    expected_target: "",
    require_no_live_execution: true,
    require_host_commands: true,
    require_blocked_embedded: true,
  }
}

///|
pub fn target_handoff_digest_fact_policy_schema() -> String {
  "lockwire.link-readiness-handoff-target-digest-fact-policy.v1"
}

///|
pub fn target_handoff_file_fact_policy_schema() -> String {
  "lockwire.link-readiness-handoff-target-file-fact-policy.v1"
}

///|
pub fn target_handoff_policy_report_from_json(
  text : String,
  requirement? : TargetHandoffPolicyRequirement = target_handoff_default_requirement(),
) -> TargetHandoffPolicyReport {
  target_handoff_policy_report_from_json_unchecked(text, requirement) catch {
    _ => target_handoff_policy_error_report()
  }
}

///|
pub fn target_handoff_digest_fact_policy_report_from_json(
  text : String,
  facts : TargetHandoffDigestFacts,
) -> TargetHandoffDigestFactPolicyReport {
  target_handoff_digest_fact_policy_report_from_json_unchecked(text, facts) catch {
    _ => target_handoff_digest_fact_policy_error_report()
  }
}

///|
pub fn target_handoff_file_fact_policy_report_from_json(
  text : String,
  facts : TargetHandoffFileFacts,
) -> TargetHandoffFileFactPolicyReport {
  target_handoff_file_fact_policy_report_from_json_unchecked(text, facts) catch {
    _ => target_handoff_file_fact_policy_error_report()
  }
}

///|
fn target_handoff_policy_report_from_json_unchecked(
  text : String,
  requirement : TargetHandoffPolicyRequirement,
) -> TargetHandoffPolicyReport raise TargetHandoffPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise TargetHandoffPolicyError::ParseFailed(err.to_string())
  }
  let policy = json_required_object(parsed, "policy")
  let commands = json_required_array(parsed, "commands")
  let existing_script_refs = json_required_string_array(
    parsed, "existing_script_refs",
  )
  let blocked_reasons = json_required_string_array(parsed, "blocked_reasons")
  let target = json_required_string(parsed, "target")
  let status = json_required_string(parsed, "status")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let may_open_device_now = json_required_bool(parsed, "may_open_device_now")
  let policy_requires_operator_review = json_required_bool(
    policy, "require_operator_review",
  )
  let policy_requires_exact_interface_confirmation = json_required_bool(
    policy, "require_exact_interface_confirmation",
  )
  {
    schema: json_required_string(parsed, "schema"),
    target,
    target_id: json_required_string(parsed, "target_id"),
    status,
    handoff_kind: json_required_string(parsed, "handoff_kind"),
    adapter: json_required_string(parsed, "adapter"),
    selected_interface: json_required_string(parsed, "selected_interface"),
    interface_placeholder: json_required_string(parsed, "interface_placeholder"),
    command_count: commands.length(),
    script_ref_count: existing_script_refs.length(),
    blocked_reason_count: blocked_reasons.length(),
    executes_live_io,
    may_open_device_now,
    policy_requires_operator_review,
    policy_requires_exact_interface_confirmation,
    schema_error_count: count_schema_errors(parsed),
    target_policy_failure_count: count_target_policy_failures(
      parsed, target, requirement,
    ),
    status_policy_failure_count: count_status_policy_failures(status),
    no_live_policy_failure_count: count_no_live_policy_failures(
      parsed, commands, requirement,
    ),
    host_command_shape_failure_count: count_host_command_shape_failures(
      parsed, commands, target, requirement,
    ),
    embedded_policy_failure_count: count_embedded_policy_failures(
      parsed, commands, blocked_reasons, target, requirement,
    ),
    policy_shape_failure_count: count_policy_shape_failures(policy, target),
    script_ref_failure_count: count_script_ref_failures(
      existing_script_refs, target,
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
fn target_handoff_digest_fact_policy_report_from_json_unchecked(
  text : String,
  facts : TargetHandoffDigestFacts,
) -> TargetHandoffDigestFactPolicyReport raise TargetHandoffPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise TargetHandoffPolicyError::ParseFailed(err.to_string())
  }
  let blocked_reasons = json_required_string_array(parsed, "blocked_reasons")
  let source = json_required_string(parsed, "digest_source")
  {
    schema: target_handoff_digest_fact_policy_schema(),
    plan_schema: json_required_string(parsed, "schema"),
    target: json_required_string(parsed, "target"),
    digest_source_line_count: count_digest_source_lines(source),
    digest_source_shape_failure_count: count_digest_source_shape_failures(
      parsed, source,
    ),
    digest_source_mismatch_count: bool_count(
      source != target_handoff_expected_digest_source(parsed, blocked_reasons),
    ),
    commands_text_fact_mismatch_count: bool_count(
      facts.commands_text_sha256 == "" ||
      facts.commands_text_sha256 !=
      json_string_or_empty(parsed, "commands_text_sha256"),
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
fn target_handoff_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : TargetHandoffFileFacts,
) -> TargetHandoffFileFactPolicyReport raise TargetHandoffPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise TargetHandoffPolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  {
    schema: target_handoff_file_fact_policy_schema(),
    plan_schema: json_required_string(parsed, "schema"),
    target: json_required_string(parsed, "target"),
    status: json_required_string(parsed, "status"),
    command_count: commands.length(),
    commands_text_line_count: facts.commands_text_lines.length(),
    commands_text_file_fact_mismatch_count: count_target_commands_text_file_fact_mismatches(
      parsed,
      facts.commands_text_fact,
    ),
    commands_text_line_mismatch_count: count_target_commands_text_line_mismatches(
      commands,
      facts.commands_text_lines,
    ),
    checker_stdout_fact_mismatch_count: count_target_checker_stdout_fact_mismatches(
      facts.checker_stdout_fact,
    ),
    checker_stdout_marker_failure_count: count_target_checker_stdout_marker_failures(
      parsed,
      facts.checker_stdout_fact,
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
pub fn target_handoff_policy_error_report() -> TargetHandoffPolicyReport {
  {
    schema: "",
    target: "",
    target_id: "",
    status: "",
    handoff_kind: "",
    adapter: "",
    selected_interface: "",
    interface_placeholder: "",
    command_count: 0,
    script_ref_count: 0,
    blocked_reason_count: 0,
    executes_live_io: false,
    may_open_device_now: false,
    policy_requires_operator_review: false,
    policy_requires_exact_interface_confirmation: false,
    schema_error_count: 0,
    target_policy_failure_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    host_command_shape_failure_count: 0,
    embedded_policy_failure_count: 0,
    policy_shape_failure_count: 0,
    script_ref_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_stdout_pass_tokens: false,
    live_io_evidence: false,
  }
}

///|
pub fn target_handoff_digest_fact_policy_error_report() -> TargetHandoffDigestFactPolicyReport {
  {
    schema: target_handoff_digest_fact_policy_schema(),
    plan_schema: "",
    target: "",
    digest_source_line_count: 0,
    digest_source_shape_failure_count: 0,
    digest_source_mismatch_count: 0,
    commands_text_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_plan_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn target_handoff_file_fact_policy_error_report() -> TargetHandoffFileFactPolicyReport {
  {
    schema: target_handoff_file_fact_policy_schema(),
    plan_schema: "",
    target: "",
    status: "",
    command_count: 0,
    commands_text_line_count: 0,
    commands_text_file_fact_mismatch_count: 0,
    commands_text_line_mismatch_count: 0,
    checker_stdout_fact_mismatch_count: 0,
    checker_stdout_marker_failure_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_plan_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn TargetHandoffPolicyReport::passes(
  self : TargetHandoffPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == target_handoff_policy_schema() &&
  is_valid_target(self.target) &&
  is_valid_status(self.status) &&
  self.schema_error_count == 0 &&
  self.target_policy_failure_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.host_command_shape_failure_count == 0 &&
  self.embedded_policy_failure_count == 0 &&
  self.policy_shape_failure_count == 0 &&
  self.script_ref_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_cross_file_digest &&
  !self.replaces_stdout_pass_tokens &&
  !self.live_io_evidence
}

///|
pub fn TargetHandoffDigestFactPolicyReport::passes(
  self : TargetHandoffDigestFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == target_handoff_digest_fact_policy_schema() &&
  self.plan_schema == target_handoff_policy_schema() &&
  is_valid_target(self.target) &&
  self.digest_source_line_count == 8 &&
  self.digest_source_shape_failure_count == 0 &&
  self.digest_source_mismatch_count == 0 &&
  self.commands_text_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_plan_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn TargetHandoffFileFactPolicyReport::passes(
  self : TargetHandoffFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == target_handoff_file_fact_policy_schema() &&
  self.plan_schema == target_handoff_policy_schema() &&
  is_valid_target(self.target) &&
  is_valid_status(self.status) &&
  self.command_count == self.commands_text_line_count &&
  self.commands_text_file_fact_mismatch_count == 0 &&
  self.commands_text_line_mismatch_count == 0 &&
  self.checker_stdout_fact_mismatch_count == 0 &&
  self.checker_stdout_marker_failure_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_plan_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
fn count_schema_errors(plan : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(plan, "schema") != target_handoff_policy_schema() {
    count += 1
  }
  if !is_valid_target(json_string_or_empty(plan, "target")) {
    count += 1
  }
  if !is_valid_status(json_string_or_empty(plan, "status")) {
    count += 1
  }
  if json_string_or_empty(plan, "target_id") == "" ||
    json_string_or_empty(plan, "handoff_kind") == "" ||
    json_string_or_empty(plan, "adapter") == "" ||
    json_string_or_empty(plan, "selected_interface") == "" ||
    json_string_or_empty(plan, "interface_placeholder") == "" ||
    json_string_or_empty(plan, "workspace_root") == "" ||
    json_string_or_empty(plan, "out_dir") == "" ||
    json_string_or_empty(plan, "summary_path") == "" ||
    json_string_or_empty(plan, "commands_text_path") == "" ||
    json_string_or_empty(plan, "commands_text_sha256") == "" ||
    json_string_or_empty(plan, "plan_digest") == "" {
    count += 1
  }
  count
}

///|
fn count_target_commands_text_file_fact_mismatches(
  plan : Json,
  fact : TargetHandoffFileFact,
) -> Int {
  let mut count = 0
  if fact.label != "target handoff commands text" {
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
fn count_target_commands_text_line_mismatches(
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
fn count_target_checker_stdout_fact_mismatches(
  fact : TargetHandoffCheckerStdoutFact,
) -> Int {
  let mut count = 0
  if fact.label != "target handoff checker stdout" {
    count += 1
  }
  if fact.path == "" {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" {
    count += 1
  }
  if fact.stdout == "" {
    count += 1
  }
  count
}

///|
fn count_target_checker_stdout_marker_failures(
  plan : Json,
  fact : TargetHandoffCheckerStdoutFact,
) -> Int {
  let mut count = 0
  let plan_digest = json_string_or_empty(plan, "plan_digest")
  if !fact.stdout.contains("link_readiness_handoff_target_check=PASS") {
    count += 1
  }
  if !fact.stdout.contains("target=\{json_string_or_empty(plan, "target")}") {
    count += 1
  }
  if !fact.stdout.contains("status=\{json_string_or_empty(plan, "status")}") {
    count += 1
  }
  if plan_digest == "" || !fact.stdout.contains("digest=\{plan_digest}") {
    count += 1
  }
  count
}

///|
fn target_handoff_expected_digest_source(
  plan : Json,
  blocked_reasons : ArrayView[String],
) -> String {
  [
    "schema=lockwire.link-readiness-handoff-target.v1",
    "target=\{json_string_or_empty(plan, "target")}",
    "target_id=\{json_string_or_empty(plan, "target_id")}",
    "status=\{json_string_or_empty(plan, "status")}",
    "adapter=\{json_string_or_empty(plan, "adapter")}",
    "selected=\{json_string_or_empty(plan, "selected_interface")}",
    "commands_sha256=\{json_string_or_empty(plan, "commands_text_sha256")}",
    "blocked=\{join_string_array(blocked_reasons, "|")}",
  ].join("\n")
}

///|
fn count_digest_source_shape_failures(plan : Json, source : String) -> Int {
  let mut count = 0
  if json_string_or_empty(plan, "schema") != target_handoff_policy_schema() {
    count += 1
  }
  if !is_valid_target(json_string_or_empty(plan, "target")) {
    count += 1
  }
  if json_string_or_empty(plan, "commands_text_sha256") == "" {
    count += 1
  }
  if json_string_or_empty(plan, "plan_digest") == "" {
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
fn count_target_policy_failures(
  plan : Json,
  target : String,
  requirement : TargetHandoffPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.expected_target != "" && target != requirement.expected_target {
    count += 1
  }
  if target == "windows-npcap" {
    if json_string_or_empty(plan, "target_id") !=
      "target.windows.npcap.full_link" {
      count += 1
    }
  } else if target == "linux-raw" {
    if json_string_or_empty(plan, "target_id") !=
      "target.linux.raw_udp_pcap.full_link" {
      count += 1
    }
  } else if target == "stm32-threadx" {
    if json_string_or_empty(plan, "target_id") !=
      "target.stm32.threadx.mac_can_uart" {
      count += 1
    }
  } else {
    count += 1
  }
  count
}

///|
fn count_status_policy_failures(status : String) -> Int {
  if is_valid_status(status) {
    0
  } else {
    1
  }
}

///|
fn count_no_live_policy_failures(
  plan : Json,
  commands : ArrayView[Json],
  requirement : TargetHandoffPolicyRequirement,
) -> Int {
  if !requirement.require_no_live_execution {
    return 0
  }
  let mut count = 0
  if json_bool_or_default(plan, "executes_live_io", false) ||
    json_bool_or_default(plan, "may_open_device_now", false) {
    count += 1
  }
  for command in commands {
    if json_bool_or_default(command, "executes_now", false) {
      count += 1
    }
  }
  count
}

///|
fn count_host_command_shape_failures(
  plan : Json,
  commands : ArrayView[Json],
  target : String,
  requirement : TargetHandoffPolicyRequirement,
) -> Int {
  if !is_host_target(target) {
    return 0
  }
  let mut count = 0
  let expected_adapter = expected_host_adapter(target)
  if json_string_or_empty(plan, "adapter") != expected_adapter {
    count += 1
  }
  if json_string_or_empty(plan, "interface_placeholder") !=
    expected_host_placeholder(target) {
    count += 1
  }
  if json_string_or_empty(plan, "handoff_kind") != "native-guarded-live" {
    count += 1
  }
  if json_string_or_empty(plan, "status") != "needs-interface" &&
    json_string_or_empty(plan, "status") != "ready" {
    count += 1
  }
  if requirement.require_host_commands && commands.length() != 4 {
    count += 1
  }
  if commands.length() == 4 {
    count += count_expected_command_shape(
      commands[0],
      "target no-live readiness gate",
      "scripts\\native-readiness-gate.ps1",
      expected_adapter,
      false,
    )
    count += count_expected_command_shape(
      commands[1],
      "target no-live evidence bundle",
      "scripts\\native-live-evidence-bundle.ps1",
      expected_adapter,
      false,
    )
    count += count_expected_command_shape(
      commands[2],
      "target guarded live execution",
      "scripts\\run-native-live-evidence-bundle.ps1",
      "",
      true,
    )
    count += count_expected_command_shape(
      commands[3],
      "target guarded live summary checker",
      "scripts\\check-native-live-evidence-guarded-run.ps1",
      "",
      false,
    )
    let live_args = json_string_array_or_empty(commands[2], "args")
    let check_args = json_string_array_or_empty(commands[3], "args")
    if !args_contains(live_args, "-AllowLiveExecution") ||
      !args_contains(live_args, "-ConfirmInterfaceName") {
      count += 1
    }
    if !args_contains(check_args, "-RequireExecutedLiveCommands") {
      count += 1
    }
  }
  count
}

///|
fn count_expected_command_shape(
  command : Json,
  expected_name : String,
  expected_file : String,
  expected_adapter : String,
  expected_may_open : Bool,
) -> Int {
  let mut count = 0
  let args = json_string_array_or_empty(command, "args")
  if json_string_or_empty(command, "name") != expected_name {
    count += 1
  }
  if json_bool_or_default(command, "executes_now", true) {
    count += 1
  }
  if json_bool_or_default(command, "may_open_nic_when_run", !expected_may_open) !=
    expected_may_open {
    count += 1
  }
  if get_arg_value(args, "-File") != expected_file {
    count += 1
  }
  if expected_adapter != "" &&
    get_arg_value(args, "-Adapter") != expected_adapter {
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
fn count_embedded_policy_failures(
  plan : Json,
  commands : ArrayView[Json],
  blocked_reasons : ArrayView[String],
  target : String,
  requirement : TargetHandoffPolicyRequirement,
) -> Int {
  if target != "stm32-threadx" {
    return 0
  }
  let mut count = 0
  if requirement.require_blocked_embedded &&
    json_string_or_empty(plan, "status") != "blocked" {
    count += 1
  }
  if commands.length() != 0 {
    count += 1
  }
  if json_string_or_empty(plan, "adapter") != "threadx-bsp" ||
    json_string_or_empty(plan, "handoff_kind") != "embedded-bsp-placeholder" ||
    json_string_or_empty(plan, "interface_placeholder") !=
    "<STM32_BOARD_PROFILE>" {
    count += 1
  }
  if !array_text_contains(blocked_reasons, "BSP") ||
    !array_text_contains(blocked_reasons, "board") ||
    !array_text_contains(blocked_reasons, "ThreadX") {
    count += 1
  }
  count
}

///|
fn count_policy_shape_failures(policy : Json, target : String) -> Int {
  let mut count = 0
  if json_string_or_empty(policy, "existing_guarded_runner") !=
    "scripts\\run-native-live-evidence-bundle.ps1" {
    count += 1
  }
  if json_string_or_empty(policy, "existing_guarded_checker") !=
    "scripts\\check-native-live-evidence-guarded-run.ps1" {
    count += 1
  }
  if !json_bool_or_default(policy, "require_operator_review", false) {
    count += 1
  }
  let expected_exact_confirmation = target != "stm32-threadx"
  if json_bool_or_default(
      policy,
      "require_exact_interface_confirmation",
      !expected_exact_confirmation,
    ) !=
    expected_exact_confirmation {
    count += 1
  }
  count
}

///|
fn count_script_ref_failures(
  existing_script_refs : ArrayView[String],
  target : String,
) -> Int {
  if target == "stm32-threadx" {
    if existing_script_refs.length() == 0 {
      return 0
    }
    return 1
  }
  if !is_host_target(target) {
    return 1
  }
  let mut count = 0
  for script in expected_host_script_refs() {
    if count_string(existing_script_refs, script) != 1 {
      count += 1
    }
  }
  count
}

///|
fn expected_host_script_refs() -> Array[String] {
  [
    "scripts\\native-readiness-gate.ps1", "scripts\\native-live-evidence-bundle.ps1",
    "scripts\\run-native-live-evidence-bundle.ps1", "scripts\\check-native-live-evidence-guarded-run.ps1",
  ]
}

///|
fn is_host_target(target : String) -> Bool {
  target == "windows-npcap" || target == "linux-raw"
}

///|
fn is_valid_target(target : String) -> Bool {
  is_host_target(target) || target == "stm32-threadx"
}

///|
fn is_valid_status(status : String) -> Bool {
  status == "needs-interface" || status == "ready" || status == "blocked"
}

///|
fn expected_host_adapter(target : String) -> String {
  if target == "windows-npcap" {
    "npcap"
  } else {
    "raw-socket"
  }
}

///|
fn expected_host_placeholder(target : String) -> String {
  if target == "windows-npcap" {
    "<NPF_INTERFACE_NAME>"
  } else {
    "<RAW_SOCKET_INTERFACE_NAME>"
  }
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
fn count_string(values : ArrayView[String], value : String) -> Int {
  let mut count = 0
  for item in values {
    if item == value {
      count += 1
    }
  }
  count
}

///|
fn join_string_array(values : ArrayView[String], delimiter : String) -> String {
  let mut text = ""
  let mut first = true
  for value in values {
    if first {
      first = false
    } else {
      text = text + delimiter
    }
    text = text + value
  }
  text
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
fn array_text_contains(values : ArrayView[String], text : String) -> Bool {
  for item in values {
    if item.contains(text) {
      return true
    }
  }
  false
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise TargetHandoffPolicyError {
  match (field, json) {
    ("policy", { "policy": Object(_) as value, .. }) => value
    _ => raise TargetHandoffPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise TargetHandoffPolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    _ => raise TargetHandoffPolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise TargetHandoffPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise TargetHandoffPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise TargetHandoffPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target_id", { "target_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("handoff_kind", { "handoff_kind": value, .. }) =>
      Some(decode_json_string(value, field))
    ("adapter", { "adapter": value, .. }) =>
      Some(decode_json_string(value, field))
    ("selected_interface", { "selected_interface": value, .. }) =>
      Some(decode_json_string(value, field))
    ("interface_placeholder", { "interface_placeholder": value, .. }) =>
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
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("command_line", { "command_line": value, .. }) =>
      Some(decode_json_string(value, field))
    ("existing_guarded_runner", { "existing_guarded_runner": value, .. }) =>
      Some(decode_json_string(value, field))
    ("existing_guarded_checker", { "existing_guarded_checker": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise TargetHandoffPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise TargetHandoffPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise TargetHandoffPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_now", { "may_open_device_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_nic_when_run", { "may_open_nic_when_run": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("executes_now", { "executes_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("require_operator_review", { "require_operator_review": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "require_exact_interface_confirmation",
      { "require_exact_interface_confirmation": value, .. },
    ) => Some(decode_json_bool(value, field))
    _ => None
  }
}

///|
fn json_required_string_array(
  json : Json,
  field : String,
) -> Array[String] raise TargetHandoffPolicyError {
  match json_optional_string_array(json, field) {
    Some(value) => value
    None => raise TargetHandoffPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string_array(
  json : Json,
  field : String,
) -> Array[String]? raise TargetHandoffPolicyError {
  match (field, json) {
    ("args", { "args": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    ("existing_script_refs", { "existing_script_refs": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    ("blocked_reasons", { "blocked_reasons": Array(values), .. }) =>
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
fn decode_json_string_array(
  values : Array[Json],
  field : String,
) -> Array[String] raise TargetHandoffPolicyError {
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
) -> String raise TargetHandoffPolicyError {
  @json.from_json(json) catch {
    _ => raise TargetHandoffPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise TargetHandoffPolicyError {
  @json.from_json(json) catch {
    _ => raise TargetHandoffPolicyError::InvalidField(field, json.stringify())
  }
}
