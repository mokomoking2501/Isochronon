///|
/// MoonBit policy tests for native live evidence plan summaries.
///
/// This package owns JSON/policy correctness that used to live inside
/// `check-native-live-evidence-plan.ps1`. It parses JSON text only; scripts
/// still own referenced file existence, SHA256 checks, command text matching,
/// readiness/preflight cross-file checks, and real device evidence.

///|
pub fn native_live_plan_policy_schema() -> String {
  "lockwire.native-live-evidence-plan.v1"
}

///|
pub(all) suberror NativeLivePlanPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct NativeLivePlanPolicyRequirement {
  require_ready : Bool
  allow_unlisted_interface : Bool
  require_no_live_execution : Bool
  require_pcap_artifact_checks : Bool
  require_pcap_tshark_checks : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeLivePlanPolicyReport {
  schema : String
  status : String
  adapter : String
  mode : String
  interface_placeholder : String
  selected_interface : String
  selected_interface_known : Bool
  candidate_interface_count : Int
  command_count : Int
  executes_live_io : Bool
  policy_requires_live_attempt : Bool
  policy_requires_environment_snapshot : Bool
  policy_requires_live_evidence_fields : Bool
  policy_requires_pcap_artifact_checks : Bool
  policy_requires_pcap_tshark_checks : Bool
  schema_error_count : Int
  path_shape_failure_count : Int
  no_live_policy_failure_count : Int
  readiness_policy_failure_count : Int
  interface_policy_failure_count : Int
  command_shape_failure_count : Int
  pcap_policy_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_cross_file_digest : Bool
  replaces_command_text_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeLivePlanFileFacts {
  readiness_summary_sha256 : String
  readiness_summary_schema : String
  readiness_summary_status : String
  readiness_summary_adapter : String
  readiness_manifest_sha256 : String
  preflight_manifest_schema : String
  preflight_manifest_run_status : String
  preflight_manifest_adapter : String
  preflight_manifest_live_attempt_permitted : Bool
  discovery_stdout_sha256 : String
  command_text_sha256 : String
  command_text_lines : Array[String]
} derive(Eq, Debug)

///|
pub(all) struct NativeLivePlanFileFactPolicyReport {
  schema : String
  plan_schema : String
  status : String
  adapter : String
  command_count : Int
  command_text_line_count : Int
  path_hash_fact_mismatch_count : Int
  readiness_summary_fact_mismatch_count : Int
  preflight_manifest_fact_mismatch_count : Int
  command_text_line_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_shell_execution : Bool
  opens_live_nic : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn native_live_plan_default_requirement() -> NativeLivePlanPolicyRequirement {
  {
    require_ready: false,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
}

///|
pub fn native_live_plan_ready_requirement() -> NativeLivePlanPolicyRequirement {
  {
    require_ready: true,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
}

///|
pub fn native_live_plan_file_fact_policy_schema() -> String {
  "lockwire.native-live-evidence-plan-file-fact-policy.v1"
}

///|
pub fn native_live_plan_policy_report_from_json(
  text : String,
  requirement? : NativeLivePlanPolicyRequirement = native_live_plan_default_requirement(),
) -> NativeLivePlanPolicyReport {
  native_live_plan_policy_report_from_json_unchecked(text, requirement) catch {
    _ => native_live_plan_policy_error_report()
  }
}

///|
pub fn native_live_plan_file_fact_policy_report_from_json(
  text : String,
  facts : NativeLivePlanFileFacts,
) -> NativeLivePlanFileFactPolicyReport {
  native_live_plan_file_fact_policy_report_from_json_unchecked(text, facts) catch {
    _ => native_live_plan_file_fact_policy_error_report()
  }
}

///|
fn native_live_plan_policy_report_from_json_unchecked(
  text : String,
  requirement : NativeLivePlanPolicyRequirement,
) -> NativeLivePlanPolicyReport raise NativeLivePlanPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise ParseFailed(err.to_string())
  }
  let policy = json_required_object(parsed, "policy")
  let commands = json_required_array(parsed, "commands")
  let candidate_interfaces = json_required_array(parsed, "candidate_interfaces")
  let status = json_required_string(parsed, "status")
  let adapter = json_required_string(parsed, "adapter")
  let mode = json_required_string(parsed, "mode")
  let selected_interface = json_required_string(parsed, "selected_interface")
  let selected_interface_known = json_required_bool(
    parsed, "selected_interface_known",
  )
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let policy_requires_live_attempt = json_required_bool(
    policy, "require_live_attempt",
  )
  let policy_requires_environment_snapshot = json_required_bool(
    policy, "require_environment_snapshot",
  )
  let policy_requires_live_evidence_fields = json_required_bool(
    policy, "require_live_evidence_fields",
  )
  let policy_requires_pcap_artifact_checks = json_required_bool(
    policy, "require_pcap_artifact_checks",
  )
  let policy_requires_pcap_tshark_checks = json_required_bool(
    policy, "require_pcap_tshark_checks",
  )
  {
    schema: json_required_string(parsed, "schema"),
    status,
    adapter,
    mode,
    interface_placeholder: json_required_string(parsed, "interface_placeholder"),
    selected_interface,
    selected_interface_known,
    candidate_interface_count: candidate_interfaces.length(),
    command_count: commands.length(),
    executes_live_io,
    policy_requires_live_attempt,
    policy_requires_environment_snapshot,
    policy_requires_live_evidence_fields,
    policy_requires_pcap_artifact_checks,
    policy_requires_pcap_tshark_checks,
    schema_error_count: count_schema_errors(parsed),
    path_shape_failure_count: count_path_shape_failures(parsed),
    no_live_policy_failure_count: count_no_live_policy_failures(
      parsed, commands, requirement,
    ),
    readiness_policy_failure_count: count_readiness_policy_failures(
      policy_requires_live_attempt, policy_requires_environment_snapshot, policy_requires_live_evidence_fields,
    ),
    interface_policy_failure_count: count_interface_policy_failures(
      parsed, candidate_interfaces, status, adapter, selected_interface, selected_interface_known,
      requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(
      parsed, commands, adapter, mode, selected_interface,
    ),
    pcap_policy_failure_count: count_pcap_policy_failures(
      commands, policy_requires_pcap_artifact_checks, policy_requires_pcap_tshark_checks,
      requirement,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_command_text_oracle: false,
    live_io_evidence: false,
  }
}

///|
fn native_live_plan_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : NativeLivePlanFileFacts,
) -> NativeLivePlanFileFactPolicyReport raise NativeLivePlanPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  {
    schema: native_live_plan_file_fact_policy_schema(),
    plan_schema: json_required_string(parsed, "schema"),
    status: json_required_string(parsed, "status"),
    adapter: json_required_string(parsed, "adapter"),
    command_count: commands.length(),
    command_text_line_count: facts.command_text_lines.length(),
    path_hash_fact_mismatch_count: count_path_hash_fact_mismatches(
      parsed, facts,
    ),
    readiness_summary_fact_mismatch_count: count_readiness_summary_fact_mismatches(
      parsed, facts,
    ),
    preflight_manifest_fact_mismatch_count: count_preflight_manifest_fact_mismatches(
      parsed, facts,
    ),
    command_text_line_mismatch_count: count_command_text_line_mismatches(
      commands,
      facts.command_text_lines,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    opens_live_nic: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_live_plan_policy_error_report() -> NativeLivePlanPolicyReport {
  {
    schema: "",
    status: "",
    adapter: "",
    mode: "",
    interface_placeholder: "",
    selected_interface: "",
    selected_interface_known: false,
    candidate_interface_count: 0,
    command_count: 0,
    executes_live_io: false,
    policy_requires_live_attempt: false,
    policy_requires_environment_snapshot: false,
    policy_requires_live_evidence_fields: false,
    policy_requires_pcap_artifact_checks: false,
    policy_requires_pcap_tshark_checks: false,
    schema_error_count: 0,
    path_shape_failure_count: 0,
    no_live_policy_failure_count: 0,
    readiness_policy_failure_count: 0,
    interface_policy_failure_count: 0,
    command_shape_failure_count: 0,
    pcap_policy_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_cross_file_digest: false,
    replaces_command_text_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_live_plan_file_fact_policy_error_report() -> NativeLivePlanFileFactPolicyReport {
  {
    schema: native_live_plan_file_fact_policy_schema(),
    plan_schema: "",
    status: "",
    adapter: "",
    command_count: 0,
    command_text_line_count: 0,
    path_hash_fact_mismatch_count: 0,
    readiness_summary_fact_mismatch_count: 0,
    preflight_manifest_fact_mismatch_count: 0,
    command_text_line_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    opens_live_nic: false,
    live_io_evidence: false,
  }
}

///|
pub fn NativeLivePlanPolicyReport::passes(
  self : NativeLivePlanPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_live_plan_policy_schema() &&
  is_valid_plan_status(self.status) &&
  is_valid_adapter(self.adapter) &&
  is_valid_mode(self.mode) &&
  self.schema_error_count == 0 &&
  self.path_shape_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.readiness_policy_failure_count == 0 &&
  self.interface_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.pcap_policy_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_cross_file_digest &&
  !self.replaces_command_text_oracle &&
  !self.live_io_evidence
}

///|
pub fn NativeLivePlanFileFactPolicyReport::passes(
  self : NativeLivePlanFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_live_plan_file_fact_policy_schema() &&
  self.plan_schema == native_live_plan_policy_schema() &&
  is_valid_plan_status(self.status) &&
  is_valid_adapter(self.adapter) &&
  self.command_count == 2 &&
  self.command_text_line_count == self.command_count &&
  self.path_hash_fact_mismatch_count == 0 &&
  self.readiness_summary_fact_mismatch_count == 0 &&
  self.preflight_manifest_fact_mismatch_count == 0 &&
  self.command_text_line_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_shell_execution &&
  !self.opens_live_nic &&
  !self.live_io_evidence
}

///|
fn count_schema_errors(plan : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(plan, "schema") != native_live_plan_policy_schema() {
    count += 1
  }
  if !is_valid_plan_status(json_string_or_empty(plan, "status")) {
    count += 1
  }
  if !is_valid_adapter(json_string_or_empty(plan, "adapter")) {
    count += 1
  }
  if !is_valid_mode(json_string_or_empty(plan, "mode")) {
    count += 1
  }
  if json_string_or_empty(plan, "interface_placeholder") !=
    expected_placeholder(json_string_or_empty(plan, "adapter")) {
    count += 1
  }
  count
}

///|
fn count_path_shape_failures(plan : Json) -> Int {
  let mut count = 0
  for field in required_path_and_hash_fields() {
    if json_string_or_empty(plan, field) == "" {
      count += 1
    }
  }
  count
}

///|
fn count_path_hash_fact_mismatches(
  plan : Json,
  facts : NativeLivePlanFileFacts,
) -> Int {
  bool_count(
    facts.readiness_summary_sha256 == "" ||
    facts.readiness_summary_sha256 !=
    json_string_or_empty(plan, "readiness_summary_sha256"),
  ) +
  bool_count(
    facts.readiness_manifest_sha256 == "" ||
    facts.readiness_manifest_sha256 !=
    json_string_or_empty(plan, "readiness_manifest_sha256"),
  ) +
  bool_count(
    facts.discovery_stdout_sha256 == "" ||
    facts.discovery_stdout_sha256 !=
    json_string_or_empty(plan, "discovery_stdout_sha256"),
  ) +
  bool_count(
    facts.command_text_sha256 == "" ||
    facts.command_text_sha256 !=
    json_string_or_empty(plan, "command_text_sha256"),
  )
}

///|
fn count_readiness_summary_fact_mismatches(
  plan : Json,
  facts : NativeLivePlanFileFacts,
) -> Int {
  let adapter = json_string_or_empty(plan, "adapter")
  bool_count(
    facts.readiness_summary_schema != "lockwire.native-readiness-gate.v1",
  ) +
  bool_count(facts.readiness_summary_status != "passed") +
  bool_count(
    !summary_adapter_matches_plan(facts.readiness_summary_adapter, adapter),
  )
}

///|
fn count_preflight_manifest_fact_mismatches(
  plan : Json,
  facts : NativeLivePlanFileFacts,
) -> Int {
  let adapter = json_string_or_empty(plan, "adapter")
  bool_count(
    facts.preflight_manifest_schema != "lockwire.native-live-preflight.v1",
  ) +
  bool_count(facts.preflight_manifest_run_status != "passed") +
  bool_count(facts.preflight_manifest_live_attempt_permitted) +
  bool_count(
    !summary_adapter_matches_plan(facts.preflight_manifest_adapter, adapter),
  )
}

///|
fn summary_adapter_matches_plan(
  summary_adapter : String,
  adapter : String,
) -> Bool {
  summary_adapter == adapter ||
  summary_adapter == "auto" ||
  summary_adapter == "both"
}

///|
fn count_command_text_line_mismatches(
  commands : ArrayView[Json],
  command_text_lines : ArrayView[String],
) -> Int {
  let mut count = 0
  if command_text_lines.length() != commands.length() {
    count += 1
  }
  let limit = if command_text_lines.length() < commands.length() {
    command_text_lines.length()
  } else {
    commands.length()
  }
  for index in 0..<limit {
    if command_text_lines[index] !=
      json_string_or_empty(commands[index], "command") {
      count += 1
    }
  }
  count
}

///|
fn required_path_and_hash_fields() -> Array[String] {
  [
    "readiness_summary_path", "readiness_summary_sha256", "readiness_manifest_path",
    "readiness_manifest_sha256", "discovery_stdout_path", "discovery_stdout_sha256",
    "command_text_path", "command_text_sha256", "live_manifest_path", "live_out_dir",
  ]
}

///|
fn count_no_live_policy_failures(
  plan : Json,
  commands : ArrayView[Json],
  requirement : NativeLivePlanPolicyRequirement,
) -> Int {
  if !requirement.require_no_live_execution {
    return 0
  }
  let mut count = 0
  if json_bool_or_default(plan, "executes_live_io", false) {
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
fn count_readiness_policy_failures(
  require_live_attempt : Bool,
  require_environment_snapshot : Bool,
  require_live_evidence_fields : Bool,
) -> Int {
  bool_count(!require_live_attempt) +
  bool_count(!require_environment_snapshot) +
  bool_count(!require_live_evidence_fields)
}

///|
fn count_interface_policy_failures(
  plan : Json,
  candidate_interfaces : ArrayView[Json],
  status : String,
  adapter : String,
  selected_interface : String,
  selected_interface_known : Bool,
  requirement : NativeLivePlanPolicyRequirement,
) -> Int {
  let mut count = 0
  let placeholder = expected_placeholder(adapter)
  if adapter == "npcap" && candidate_interfaces.length() == 0 {
    count += 1
  }
  if status == "needs-interface" {
    if selected_interface != placeholder || selected_interface_known {
      count += 1
    }
  } else if status == "ready" {
    if selected_interface == placeholder ||
      !selected_interface_known ||
      count_candidate_name(candidate_interfaces, selected_interface) != 1 {
      count += 1
    }
  } else if status == "ready-unlisted-interface" {
    if !requirement.allow_unlisted_interface ||
      selected_interface == placeholder ||
      selected_interface_known ||
      count_candidate_name(candidate_interfaces, selected_interface) != 0 {
      count += 1
    }
  }
  if requirement.require_ready && status != "ready" {
    count += 1
  }
  if json_string_or_empty(plan, "selected_interface") == "" {
    count += 1
  }
  count
}

///|
fn count_command_shape_failures(
  plan : Json,
  commands : ArrayView[Json],
  adapter : String,
  mode : String,
  selected_interface : String,
) -> Int {
  let mut count = 0
  if commands.length() != 2 {
    return 1
  }
  count += count_runner_shape(
    commands[0],
    plan,
    adapter,
    mode,
    selected_interface,
  )
  count += count_checker_shape(commands[1], plan)
  count
}

///|
fn count_runner_shape(
  runner : Json,
  plan : Json,
  adapter : String,
  mode : String,
  selected_interface : String,
) -> Int {
  let mut count = 0
  let args = json_string_array_or_empty(runner, "args")
  if json_string_or_empty(runner, "name") != "native live preflight" {
    count += 1
  }
  if !json_bool_or_default(runner, "may_open_nic_when_run", false) {
    count += 1
  }
  if get_arg_value(args, "-File") != "scripts\\native-live-preflight.ps1" ||
    get_arg_value(args, "-Adapter") != adapter ||
    get_arg_value(args, "-InterfaceName") != selected_interface ||
    get_arg_value(args, "-OutDir") != json_string_or_empty(plan, "live_out_dir") {
    count += 1
  }
  if mode == "send-capture" {
    if !args_contains(args, "-AllowSend") ||
      !args_contains(args, "-AllowCapture") {
      count += 1
    }
  } else if mode == "capture-only" {
    if args_contains(args, "-AllowSend") ||
      !args_contains(args, "-AllowCapture") {
      count += 1
    }
  } else if mode == "send-only" {
    if !args_contains(args, "-AllowSend") ||
      args_contains(args, "-AllowCapture") {
      count += 1
    }
  }
  if json_string_or_empty(runner, "command") == "" {
    count += 1
  }
  count
}

///|
fn count_checker_shape(checker : Json, plan : Json) -> Int {
  let mut count = 0
  let args = json_string_array_or_empty(checker, "args")
  if json_string_or_empty(checker, "name") != "native live manifest checker" {
    count += 1
  }
  if json_bool_or_default(checker, "may_open_nic_when_run", true) {
    count += 1
  }
  if get_arg_value(args, "-File") !=
    "scripts\\check-native-preflight-manifest.ps1" ||
    get_arg_value(args, "-ManifestPath") !=
    json_string_or_empty(plan, "live_manifest_path") ||
    !args_contains(args, "-RootDir") ||
    !args_contains(args, "-RequireLiveAttempt") ||
    !args_contains(args, "-RequireEnvironmentSnapshot") ||
    !args_contains(args, "-RequireLiveEvidenceFields") {
    count += 1
  }
  if json_string_or_empty(checker, "command") == "" {
    count += 1
  }
  count
}

///|
fn count_pcap_policy_failures(
  commands : ArrayView[Json],
  policy_requires_pcap_artifact_checks : Bool,
  policy_requires_pcap_tshark_checks : Bool,
  requirement : NativeLivePlanPolicyRequirement,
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
  if commands.length() == 2 {
    let runner_args = json_string_array_or_empty(commands[0], "args")
    let checker_args = json_string_array_or_empty(commands[1], "args")
    if policy_requires_pcap_artifact_checks {
      if !args_contains(runner_args, "-CheckPcapArtifacts") ||
        !args_contains(checker_args, "-RequirePcapArtifactChecks") {
        count += 1
      }
    } else if args_contains(runner_args, "-CheckPcapArtifacts") ||
      args_contains(checker_args, "-RequirePcapArtifactChecks") {
      count += 1
    }
    if policy_requires_pcap_tshark_checks {
      if !args_contains(runner_args, "-CheckPcapWithTShark") ||
        !args_contains(checker_args, "-RequirePcapTSharkChecks") {
        count += 1
      }
    } else if args_contains(runner_args, "-CheckPcapWithTShark") ||
      args_contains(checker_args, "-RequirePcapTSharkChecks") {
      count += 1
    }
  }
  count
}

///|
fn count_candidate_name(
  candidate_interfaces : ArrayView[Json],
  name : String,
) -> Int {
  let mut count = 0
  for candidate in candidate_interfaces {
    if json_string_or_empty(candidate, "name") == name {
      count += 1
    }
  }
  count
}

///|
fn is_valid_plan_status(status : String) -> Bool {
  status == "needs-interface" ||
  status == "ready" ||
  status == "ready-unlisted-interface"
}

///|
fn is_valid_adapter(adapter : String) -> Bool {
  adapter == "npcap" || adapter == "raw-socket"
}

///|
fn is_valid_mode(mode : String) -> Bool {
  mode == "send-capture" || mode == "capture-only" || mode == "send-only"
}

///|
fn expected_placeholder(adapter : String) -> String {
  if adapter == "raw-socket" {
    "<RAW_SOCKET_INTERFACE_NAME>"
  } else {
    "<NPF_INTERFACE_NAME>"
  }
}

///|
fn args_contains(args : ArrayView[String], value : String) -> Bool {
  args.any(fn(arg) { arg == value })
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
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise NativeLivePlanPolicyError {
  match (field, json) {
    ("policy", { "policy": Object(_) as value, .. }) => value
    _ => raise MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise NativeLivePlanPolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    ("candidate_interfaces", { "candidate_interfaces": Array(values), .. }) =>
      values
    _ => raise MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise NativeLivePlanPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise NativeLivePlanPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("adapter", { "adapter": value, .. }) =>
      Some(decode_json_string(value, field))
    ("mode", { "mode": value, .. }) => Some(decode_json_string(value, field))
    ("interface_placeholder", { "interface_placeholder": value, .. }) =>
      Some(decode_json_string(value, field))
    ("readiness_summary_path", { "readiness_summary_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("readiness_summary_sha256", { "readiness_summary_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("readiness_manifest_path", { "readiness_manifest_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("readiness_manifest_sha256", { "readiness_manifest_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("discovery_stdout_path", { "discovery_stdout_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("discovery_stdout_sha256", { "discovery_stdout_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("command_text_path", { "command_text_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("command_text_sha256", { "command_text_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("live_manifest_path", { "live_manifest_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("live_out_dir", { "live_out_dir": value, .. }) =>
      Some(decode_json_string(value, field))
    ("plan_path", { "plan_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("selected_interface", { "selected_interface": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("command", { "command": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise NativeLivePlanPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise NativeLivePlanPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("selected_interface_known", { "selected_interface_known": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_nic_when_run", { "may_open_nic_when_run": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("executes_now", { "executes_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("require_live_attempt", { "require_live_attempt": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "require_environment_snapshot",
      { "require_environment_snapshot": value, .. },
    ) => Some(decode_json_bool(value, field))
    (
      "require_live_evidence_fields",
      { "require_live_evidence_fields": value, .. },
    ) => Some(decode_json_bool(value, field))
    (
      "require_pcap_artifact_checks",
      { "require_pcap_artifact_checks": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("require_pcap_tshark_checks", { "require_pcap_tshark_checks": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("likely_physical", { "likely_physical": value, .. }) =>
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
) -> Array[String]? raise NativeLivePlanPolicyError {
  match (field, json) {
    ("args", { "args": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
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
) -> Array[String] raise NativeLivePlanPolicyError {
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
) -> String raise NativeLivePlanPolicyError {
  @json.from_json(json) catch {
    _ => raise InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise NativeLivePlanPolicyError {
  @json.from_json(json) catch {
    _ => raise InvalidField(field, json.stringify())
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
