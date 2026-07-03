///|
/// MoonBit policy tests for native live evidence handoff summaries.
///
/// This package owns JSON/policy, stdout-marker, and file-fact correctness that used to
/// live inside `check-native-live-evidence-handoff-plan.ps1`. It parses JSON
/// text and explicit stdout/file facts only; scripts still own file reads,
/// SHA256 calculation, external command execution, and live device evidence.

///|
pub fn native_handoff_policy_schema() -> String {
  "lockwire.native-live-evidence-handoff.v1"
}

///|
pub(all) suberror NativeHandoffPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct NativeHandoffPolicyRequirement {
  allow_failed : Bool
  require_ready : Bool
  require_no_live_execution : Bool
  require_pcap_artifact_checks : Bool
  require_pcap_tshark_checks : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffPolicyReport {
  schema : String
  status : String
  adapter : String
  command_count : Int
  artifact_count : Int
  executes_live_io : Bool
  source_session_status : String
  source_session_pipeline_status : String
  source_session_selected_interface_known : Bool
  source_session_ready_to_execute_live_plan : Bool
  bundle_status : String
  live_execution_requires_manual_execution : Bool
  policy_requires_pcap_artifact_checks : Bool
  policy_requires_pcap_tshark_checks : Bool
  schema_error_count : Int
  status_policy_failure_count : Int
  no_live_policy_failure_count : Int
  ready_policy_failure_count : Int
  session_check_shape_failure_count : Int
  command_shape_failure_count : Int
  artifact_shape_failure_count : Int
  pcap_policy_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_commands_text_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffStdoutMarkerRequirement {
  require_session_check_pass : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffStdoutRecord {
  label : String
  stdout : String
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffStdoutMarkerPolicyReport {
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
pub(all) struct NativeHandoffArtifactFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffBundleSummaryFileFact {
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffCommandStreamFact {
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffFileFacts {
  artifact_facts : Array[NativeHandoffArtifactFileFact]
  bundle_summary_fact : NativeHandoffBundleSummaryFileFact
  command_stream_facts : Array[NativeHandoffCommandStreamFact]
  commands_text_lines : Array[String]
  source_session_schema : String
  source_session_status : String
  source_session_pipeline_status : String
  source_session_executes_live_io : Bool
  source_session_adapter : String
  source_session_selected_interface : String
  source_session_selected_interface_known : Bool
  source_session_ready_to_execute_live_plan : Bool
  source_session_bundle_status : String
  bundle_schema : String
  bundle_status : String
  bundle_adapter : String
  bundle_ready_to_execute_live_plan : Bool
  bundle_selected_interface_known : Bool
  bundle_policy_requires_pcap_artifact_checks : Bool
  bundle_policy_requires_pcap_tshark_checks : Bool
  session_check_stdout_contains_pass : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffFileFactPolicyReport {
  schema : String
  handoff_schema : String
  status : String
  adapter : String
  command_count : Int
  artifact_count : Int
  artifact_fact_count : Int
  command_stream_fact_count : Int
  commands_text_line_count : Int
  artifact_file_fact_mismatch_count : Int
  bundle_summary_file_fact_mismatch_count : Int
  command_stream_fact_mismatch_count : Int
  source_session_fact_mismatch_count : Int
  bundle_summary_fact_mismatch_count : Int
  commands_text_line_mismatch_count : Int
  session_check_stdout_marker_failure_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_shell_execution : Bool
  replaces_commands_text_file_read : Bool
  opens_live_nic : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn native_handoff_default_requirement() -> NativeHandoffPolicyRequirement {
  {
    allow_failed: false,
    require_ready: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
}

///|
pub fn native_handoff_file_fact_policy_schema() -> String {
  "lockwire.native-live-evidence-handoff-file-fact-policy.v1"
}

///|
pub fn native_handoff_stdout_marker_policy_schema() -> String {
  "lockwire.native-live-evidence-handoff-stdout-marker-policy.v1"
}

///|
pub fn native_handoff_stdout_marker_default_requirement() -> NativeHandoffStdoutMarkerRequirement {
  { require_session_check_pass: true }
}

///|
pub fn native_handoff_ready_requirement() -> NativeHandoffPolicyRequirement {
  {
    allow_failed: false,
    require_ready: true,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
}

///|
pub fn native_handoff_stdout_marker_policy_report(
  records : ArrayView[NativeHandoffStdoutRecord],
  requirement? : NativeHandoffStdoutMarkerRequirement = native_handoff_stdout_marker_default_requirement(),
) -> NativeHandoffStdoutMarkerPolicyReport {
  {
    schema: native_handoff_stdout_marker_policy_schema(),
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
pub fn native_handoff_file_fact_policy_report_from_json(
  text : String,
  facts : NativeHandoffFileFacts,
) -> NativeHandoffFileFactPolicyReport {
  native_handoff_file_fact_policy_report_from_json_unchecked(text, facts) catch {
    _ => native_handoff_file_fact_policy_error_report()
  }
}

///|
pub fn native_handoff_policy_report_from_json(
  text : String,
  requirement? : NativeHandoffPolicyRequirement = native_handoff_default_requirement(),
) -> NativeHandoffPolicyReport {
  native_handoff_policy_report_from_json_unchecked(text, requirement) catch {
    _ => native_handoff_policy_error_report()
  }
}

///|
fn native_handoff_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : NativeHandoffFileFacts,
) -> NativeHandoffFileFactPolicyReport raise NativeHandoffPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativeHandoffPolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  let source_session = json_required_object(parsed, "source_session")
  let bundle = json_required_object(parsed, "bundle")
  let policy = json_required_object(parsed, "policy")
  let session_check = json_required_object(parsed, "session_check")
  {
    schema: native_handoff_file_fact_policy_schema(),
    handoff_schema: json_required_string(parsed, "schema"),
    status: json_required_string(parsed, "status"),
    adapter: json_required_string(parsed, "adapter"),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    artifact_fact_count: facts.artifact_facts.length(),
    command_stream_fact_count: facts.command_stream_facts.length(),
    commands_text_line_count: facts.commands_text_lines.length(),
    artifact_file_fact_mismatch_count: count_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    bundle_summary_file_fact_mismatch_count: count_bundle_summary_file_fact_mismatches(
      bundle,
      facts.bundle_summary_fact,
    ),
    command_stream_fact_mismatch_count: count_handoff_command_stream_fact_mismatches(
      session_check,
      facts.command_stream_facts,
    ),
    source_session_fact_mismatch_count: count_source_session_fact_mismatches(
      parsed, source_session, facts,
    ),
    bundle_summary_fact_mismatch_count: count_bundle_summary_fact_mismatches(
      parsed, bundle, policy, facts,
    ),
    commands_text_line_mismatch_count: count_commands_text_line_mismatches(
      commands,
      json_required_string(parsed, "status"),
      facts.commands_text_lines,
    ),
    session_check_stdout_marker_failure_count: bool_count(
      json_required_string(parsed, "status") == "ready" &&
      !facts.session_check_stdout_contains_pass,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    replaces_commands_text_file_read: false,
    opens_live_nic: false,
    live_io_evidence: false,
  }
}

///|
fn native_handoff_policy_report_from_json_unchecked(
  text : String,
  requirement : NativeHandoffPolicyRequirement,
) -> NativeHandoffPolicyReport raise NativeHandoffPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativeHandoffPolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  let policy = json_required_object(parsed, "policy")
  let source_session = json_required_object(parsed, "source_session")
  let bundle = json_required_object(parsed, "bundle")
  let live_execution = json_required_object(parsed, "live_execution")
  let session_check = json_required_object(parsed, "session_check")
  let status = json_required_string(parsed, "status")
  let adapter = json_required_string(parsed, "adapter")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let source_session_status = json_required_string(source_session, "status")
  let source_session_pipeline_status = json_required_string(
    source_session, "pipeline_status",
  )
  let source_session_selected_interface_known = json_required_bool(
    source_session, "selected_interface_known",
  )
  let source_session_ready_to_execute_live_plan = json_required_bool(
    source_session, "ready_to_execute_live_plan",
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
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    executes_live_io,
    source_session_status,
    source_session_pipeline_status,
    source_session_selected_interface_known,
    source_session_ready_to_execute_live_plan,
    bundle_status: json_required_string(bundle, "status"),
    live_execution_requires_manual_execution: json_required_bool(
      live_execution, "requires_manual_execution",
    ),
    policy_requires_pcap_artifact_checks,
    policy_requires_pcap_tshark_checks,
    schema_error_count: count_schema_errors(parsed),
    status_policy_failure_count: count_status_policy_failures(
      status, requirement,
    ),
    no_live_policy_failure_count: count_no_live_policy_failures(
      parsed, source_session, session_check, commands, requirement,
    ),
    ready_policy_failure_count: count_ready_policy_failures(
      source_session_status,
      source_session_pipeline_status,
      source_session_selected_interface_known,
      source_session_ready_to_execute_live_plan,
      json_required_string(bundle, "status"),
      json_required_bool(live_execution, "requires_manual_execution"),
      requirement,
    ),
    session_check_shape_failure_count: count_session_check_shape_failures(
      session_check, source_session, requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(
      commands, parsed, source_session, bundle, live_execution, status, requirement,
    ),
    artifact_shape_failure_count: count_artifact_shape_failures(artifacts),
    pcap_policy_failure_count: count_pcap_policy_failures(
      policy_requires_pcap_artifact_checks, policy_requires_pcap_tshark_checks, session_check,
      commands, requirement,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_commands_text_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_handoff_file_fact_policy_error_report() -> NativeHandoffFileFactPolicyReport {
  {
    schema: native_handoff_file_fact_policy_schema(),
    handoff_schema: "",
    status: "",
    adapter: "",
    command_count: 0,
    artifact_count: 0,
    artifact_fact_count: 0,
    command_stream_fact_count: 0,
    commands_text_line_count: 0,
    artifact_file_fact_mismatch_count: 0,
    bundle_summary_file_fact_mismatch_count: 0,
    command_stream_fact_mismatch_count: 0,
    source_session_fact_mismatch_count: 0,
    bundle_summary_fact_mismatch_count: 0,
    commands_text_line_mismatch_count: 0,
    session_check_stdout_marker_failure_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    replaces_commands_text_file_read: false,
    opens_live_nic: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_handoff_policy_error_report() -> NativeHandoffPolicyReport {
  {
    schema: "",
    status: "",
    adapter: "",
    command_count: 0,
    artifact_count: 0,
    executes_live_io: false,
    source_session_status: "",
    source_session_pipeline_status: "",
    source_session_selected_interface_known: false,
    source_session_ready_to_execute_live_plan: false,
    bundle_status: "",
    live_execution_requires_manual_execution: false,
    policy_requires_pcap_artifact_checks: false,
    policy_requires_pcap_tshark_checks: false,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    ready_policy_failure_count: 0,
    session_check_shape_failure_count: 0,
    command_shape_failure_count: 0,
    artifact_shape_failure_count: 0,
    pcap_policy_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_commands_text_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn NativeHandoffFileFactPolicyReport::passes(
  self : NativeHandoffFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_handoff_file_fact_policy_schema() &&
  self.handoff_schema == native_handoff_policy_schema() &&
  is_valid_handoff_status(self.status) &&
  (self.adapter == "npcap" || self.adapter == "raw-socket") &&
  (
    (self.status == "ready" && self.command_count == 2) ||
    (self.status == "failed" && self.command_count == 0)
  ) &&
  self.artifact_count == 4 &&
  self.artifact_fact_count == 4 &&
  self.command_stream_fact_count == 2 &&
  (
    (self.status == "ready" && self.commands_text_line_count == 2) ||
    (self.status == "failed" && self.commands_text_line_count == 0)
  ) &&
  self.artifact_file_fact_mismatch_count == 0 &&
  self.bundle_summary_file_fact_mismatch_count == 0 &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.source_session_fact_mismatch_count == 0 &&
  self.bundle_summary_fact_mismatch_count == 0 &&
  self.commands_text_line_mismatch_count == 0 &&
  self.session_check_stdout_marker_failure_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_shell_execution &&
  !self.replaces_commands_text_file_read &&
  !self.opens_live_nic &&
  !self.live_io_evidence
}

///|
pub fn NativeHandoffStdoutMarkerPolicyReport::passes(
  self : NativeHandoffStdoutMarkerPolicyReport,
) -> Bool {
  self.schema == native_handoff_stdout_marker_policy_schema() &&
  self.required_record_failure_count == 0 &&
  self.marker_failure_count == 0 &&
  !self.replaces_stdout_file_read &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn NativeHandoffPolicyReport::passes(
  self : NativeHandoffPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_handoff_policy_schema() &&
  is_valid_handoff_status(self.status) &&
  (self.adapter == "npcap" || self.adapter == "raw-socket") &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.ready_policy_failure_count == 0 &&
  self.session_check_shape_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  self.pcap_policy_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_commands_text_oracle &&
  !self.live_io_evidence
}

///|
fn count_stdout_required_record_failures(
  records : ArrayView[NativeHandoffStdoutRecord],
  requirement : NativeHandoffStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_session_check_pass &&
    count_stdout_records_with_label(records, "session_check_stdout") == 0 {
    count += 1
  }
  count
}

///|
fn count_stdout_marker_failures(
  records : ArrayView[NativeHandoffStdoutRecord],
  requirement : NativeHandoffStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_session_check_pass {
    for record in records {
      if record.label == "session_check_stdout" &&
        !record.stdout.contains("session_check=PASS") {
        count += 1
      }
    }
  }
  count
}

///|
fn count_stdout_records_with_label(
  records : ArrayView[NativeHandoffStdoutRecord],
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
fn count_schema_errors(handoff : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(handoff, "schema") != native_handoff_policy_schema() {
    count += 1
  }
  if !is_valid_handoff_status(json_string_or_empty(handoff, "status")) {
    count += 1
  }
  let adapter = json_string_or_empty(handoff, "adapter")
  if adapter != "npcap" && adapter != "raw-socket" {
    count += 1
  }
  if json_string_or_empty(handoff, "workspace_root") == "" ||
    json_string_or_empty(handoff, "out_dir") == "" ||
    json_string_or_empty(handoff, "summary_path") == "" ||
    json_string_or_empty(handoff, "commands_text_path") == "" {
    count += 1
  }
  count
}

///|
fn count_status_policy_failures(
  status : String,
  requirement : NativeHandoffPolicyRequirement,
) -> Int {
  let mut count = 0
  if status == "failed" && !requirement.allow_failed {
    count += 1
  }
  if requirement.require_ready && status != "ready" {
    count += 1
  }
  count
}

///|
fn count_no_live_policy_failures(
  handoff : Json,
  source_session : Json,
  session_check : Json,
  commands : ArrayView[Json],
  requirement : NativeHandoffPolicyRequirement,
) -> Int {
  if !requirement.require_no_live_execution {
    return 0
  }
  let mut count = 0
  if json_bool_or_default(handoff, "executes_live_io", false) ||
    json_bool_or_default(source_session, "executes_live_io", false) ||
    json_bool_or_default(session_check, "executes_live_io", false) {
    count += 1
  }
  for command in commands {
    if json_bool_or_default(command, "executes_now", false) ||
      json_bool_or_default(command, "executes_live_io", false) {
      count += 1
    }
  }
  count
}

///|
fn count_ready_policy_failures(
  source_status : String,
  source_pipeline_status : String,
  selected_interface_known : Bool,
  ready_to_execute_live_plan : Bool,
  bundle_status : String,
  requires_manual_execution : Bool,
  requirement : NativeHandoffPolicyRequirement,
) -> Int {
  if !requirement.require_ready {
    return 0
  }
  let mut count = 0
  if source_status != "ready" {
    count += 1
  }
  if source_pipeline_status != "passed" {
    count += 1
  }
  if !selected_interface_known {
    count += 1
  }
  if !ready_to_execute_live_plan {
    count += 1
  }
  if bundle_status != "ready" {
    count += 1
  }
  if !requires_manual_execution {
    count += 1
  }
  count
}

///|
fn count_session_check_shape_failures(
  session_check : Json,
  source_session : Json,
  requirement : NativeHandoffPolicyRequirement,
) -> Int {
  let mut count = 0
  let args = json_string_array_or_empty(session_check, "args")
  if json_string_or_empty(session_check, "name") !=
    "native live evidence session checker" {
    count += 1
  }
  if json_bool_or_default(session_check, "executes_live_io", true) {
    count += 1
  }
  if requirement.require_ready &&
    json_int_or_default(session_check, "exit_code", -1) != 0 {
    count += 1
  }
  if !args_contains(args, "-File") ||
    get_arg_value(args, "-File") !=
    "scripts\\check-native-live-evidence-session.ps1" {
    count += 1
  }
  if get_arg_value(args, "-SessionSummaryPath") !=
    json_string_or_empty(source_session, "summary_path") {
    count += 1
  }
  if !args_contains(args, "-RequireNoLiveExecution") ||
    !args_contains(args, "-RequireReady") {
    count += 1
  }
  if args_contains(args, "-AllowLiveExecution") ||
    args_contains(args, "-ConfirmInterfaceName") ||
    args_contains(args, "-Command") ||
    args_contains(args, "-EncodedCommand") ||
    args_contains(args, "-NoExit") {
    count += 1
  }
  if requirement.require_pcap_artifact_checks &&
    !args_contains(args, "-RequirePcapArtifactChecks") {
    count += 1
  }
  if requirement.require_pcap_tshark_checks &&
    !args_contains(args, "-RequirePcapTSharkChecks") {
    count += 1
  }
  count
}

///|
fn count_command_shape_failures(
  commands : ArrayView[Json],
  handoff : Json,
  source_session : Json,
  bundle : Json,
  live_execution : Json,
  status : String,
  requirement : NativeHandoffPolicyRequirement,
) -> Int {
  if status == "failed" {
    if commands.length() == 0 {
      return 0
    }
    return 1
  }
  let mut count = 0
  if commands.length() != 2 {
    return 1
  }
  count += count_live_execution_command(
    commands[0],
    handoff,
    source_session,
    bundle,
    live_execution,
    requirement,
  )
  count += count_guarded_checker_command(
    commands[1],
    handoff,
    live_execution,
    requirement,
  )
  count
}

///|
fn count_live_execution_command(
  command : Json,
  handoff : Json,
  source_session : Json,
  bundle : Json,
  live_execution : Json,
  requirement : NativeHandoffPolicyRequirement,
) -> Int {
  let mut count = 0
  let args = json_string_array_or_empty(command, "args")
  if json_string_or_empty(command, "name") != "native guarded live execution" {
    count += 1
  }
  if !json_bool_or_default(command, "may_open_nic_when_run", false) {
    count += 1
  }
  if json_bool_or_default(command, "executes_now", true) {
    count += 1
  }
  if !args_contains(args, "-File") ||
    get_arg_value(args, "-File") !=
    "scripts\\run-native-live-evidence-bundle.ps1" {
    count += 1
  }
  if get_arg_value(args, "-BundleSummaryPath") !=
    json_string_or_empty(bundle, "summary_path") {
    count += 1
  }
  if get_arg_value(args, "-OutDir") !=
    json_string_or_empty(live_execution, "out_dir") {
    count += 1
  }
  if !args_contains(args, "-RequireReady") ||
    !args_contains(args, "-AllowLiveExecution") {
    count += 1
  }
  if get_arg_value(args, "-ConfirmInterfaceName") !=
    json_string_or_empty(source_session, "selected_interface") {
    count += 1
  }
  if has_dangerous_args(args) {
    count += 1
  }
  if requirement.require_pcap_artifact_checks &&
    !args_contains(args, "-RequirePcapArtifactChecks") {
    count += 1
  }
  if requirement.require_pcap_tshark_checks &&
    !args_contains(args, "-RequirePcapTSharkChecks") {
    count += 1
  }
  if json_string_or_empty(command, "command_line") == "" ||
    json_string_or_empty(handoff, "commands_text_path") == "" {
    count += 1
  }
  count
}

///|
fn count_guarded_checker_command(
  command : Json,
  handoff : Json,
  live_execution : Json,
  requirement : NativeHandoffPolicyRequirement,
) -> Int {
  let mut count = 0
  let args = json_string_array_or_empty(command, "args")
  if json_string_or_empty(command, "name") !=
    "native live execution guarded summary checker" {
    count += 1
  }
  if json_bool_or_default(command, "may_open_nic_when_run", true) {
    count += 1
  }
  if json_bool_or_default(command, "executes_now", true) {
    count += 1
  }
  if !args_contains(args, "-File") ||
    get_arg_value(args, "-File") !=
    "scripts\\check-native-live-evidence-guarded-run.ps1" {
    count += 1
  }
  if get_arg_value(args, "-GuardedRunSummaryPath") !=
    json_string_or_empty(live_execution, "guarded_run_summary_path") {
    count += 1
  }
  if !args_contains(args, "-RequireLiveExecution") ||
    !args_contains(args, "-RequireReadyBundle") ||
    !args_contains(args, "-RequireExecutedLiveCommands") {
    count += 1
  }
  if args_contains(args, "-AllowLiveExecution") ||
    args_contains(args, "-ConfirmInterfaceName") ||
    has_dangerous_args(args) {
    count += 1
  }
  if requirement.require_pcap_artifact_checks &&
    !args_contains(args, "-RequirePcapArtifactChecks") {
    count += 1
  }
  if requirement.require_pcap_tshark_checks &&
    !args_contains(args, "-RequirePcapTSharkChecks") {
    count += 1
  }
  if json_string_or_empty(command, "command_line") == "" ||
    json_string_or_empty(handoff, "commands_text_path") == "" {
    count += 1
  }
  count
}

///|
fn count_artifact_shape_failures(artifacts : ArrayView[Json]) -> Int {
  let mut count = 0
  if artifacts.length() != 4 {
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
fn required_artifact_labels() -> Array[String] {
  [
    "source_session_summary", "session_check_stdout", "session_check_stderr", "handoff_commands_text",
  ]
}

///|
fn count_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[NativeHandoffArtifactFileFact],
) -> Int {
  let mut count = 0
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 ||
      count_artifact_file_fact_label(facts, label) != 1 {
      count += 1
    } else {
      match
        (
          artifact_json_by_label(artifacts, label),
          artifact_file_fact_by_label(facts, label),
        ) {
        (Some(artifact), Some(fact)) =>
          count += count_artifact_file_fact_mismatch(artifact, fact)
        _ => count += 1
      }
    }
  }
  count
}

///|
fn count_artifact_file_fact_mismatch(
  artifact : Json,
  fact : NativeHandoffArtifactFileFact,
) -> Int {
  let mut count = 0
  let present = json_bool_or_default(artifact, "present", false)
  if fact.path == "" || fact.path != json_string_or_empty(artifact, "path") {
    count += 1
  }
  if fact.present != present {
    count += 1
  }
  if present {
    if !fact.present {
      count += 1
    }
    if fact.bytes != json_int_or_default(artifact, "bytes", -1) {
      count += 1
    }
    if fact.sha256 == "" ||
      fact.sha256 != json_string_or_empty(artifact, "sha256") {
      count += 1
    }
  }
  count
}

///|
fn count_bundle_summary_file_fact_mismatches(
  bundle : Json,
  fact : NativeHandoffBundleSummaryFileFact,
) -> Int {
  let mut count = 0
  if fact.path == "" ||
    fact.path != json_string_or_empty(bundle, "summary_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(bundle, "summary_sha256") {
    count += 1
  }
  count
}

///|
fn count_handoff_command_stream_fact_mismatches(
  session_check : Json,
  facts : ArrayView[NativeHandoffCommandStreamFact],
) -> Int {
  count_command_stream_fact_mismatch(
    session_check, facts, "native live evidence session checker", "stdout",
  ) +
  count_command_stream_fact_mismatch(
    session_check, facts, "native live evidence session checker", "stderr",
  ) +
  count_extra_command_stream_facts(
    facts, "native live evidence session checker",
  )
}

///|
fn count_command_stream_fact_mismatch(
  command : Json,
  facts : ArrayView[NativeHandoffCommandStreamFact],
  command_name : String,
  stream : String,
) -> Int {
  if count_command_stream_fact(facts, command_name, stream) != 1 {
    return 1
  }
  match command_stream_fact_by_name(facts, command_name, stream) {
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
fn count_source_session_fact_mismatches(
  handoff : Json,
  source_session : Json,
  facts : NativeHandoffFileFacts,
) -> Int {
  bool_count(
    facts.source_session_schema != "lockwire.native-live-evidence-session.v1",
  ) +
  bool_count(
    facts.source_session_status !=
    json_string_or_empty(source_session, "status"),
  ) +
  bool_count(
    facts.source_session_pipeline_status !=
    json_string_or_empty(source_session, "pipeline_status"),
  ) +
  bool_count(facts.source_session_executes_live_io) +
  bool_count(
    facts.source_session_adapter != json_string_or_empty(handoff, "adapter"),
  ) +
  bool_count(
    facts.source_session_selected_interface !=
    json_string_or_empty(source_session, "selected_interface"),
  ) +
  bool_count(
    facts.source_session_selected_interface_known !=
    json_bool_or_default(source_session, "selected_interface_known", false),
  ) +
  bool_count(
    facts.source_session_ready_to_execute_live_plan !=
    json_bool_or_default(source_session, "ready_to_execute_live_plan", false),
  )
}

///|
fn count_bundle_summary_fact_mismatches(
  handoff : Json,
  bundle : Json,
  policy : Json,
  facts : NativeHandoffFileFacts,
) -> Int {
  bool_count(facts.bundle_schema != "lockwire.native-live-evidence-bundle.v1") +
  bool_count(facts.bundle_status != json_string_or_empty(bundle, "status")) +
  bool_count(facts.bundle_status != facts.source_session_bundle_status) +
  bool_count(facts.bundle_adapter != json_string_or_empty(handoff, "adapter")) +
  bool_count(
    facts.bundle_policy_requires_pcap_artifact_checks !=
    json_bool_or_default(policy, "require_pcap_artifact_checks", false),
  ) +
  bool_count(
    facts.bundle_policy_requires_pcap_tshark_checks !=
    json_bool_or_default(policy, "require_pcap_tshark_checks", false),
  ) +
  bool_count(
    json_string_or_empty(handoff, "status") == "ready" &&
    !facts.bundle_ready_to_execute_live_plan,
  ) +
  bool_count(
    json_string_or_empty(handoff, "status") == "ready" &&
    !facts.bundle_selected_interface_known,
  )
}

///|
fn count_commands_text_line_mismatches(
  commands : ArrayView[Json],
  status : String,
  lines : ArrayView[String],
) -> Int {
  if status == "failed" {
    return lines.length()
  }
  let mut count = 0
  if lines.length() != 2 || commands.length() != 2 {
    return 1
  }
  if lines[0] != json_string_or_empty(commands[0], "command_line") {
    count += 1
  }
  if lines[1] != json_string_or_empty(commands[1], "command_line") {
    count += 1
  }
  count
}

///|
fn count_artifact_file_fact_label(
  facts : ArrayView[NativeHandoffArtifactFileFact],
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
fn artifact_json_by_label(artifacts : ArrayView[Json], label : String) -> Json? {
  for artifact in artifacts {
    if json_string_or_empty(artifact, "label") == label {
      return Some(artifact)
    }
  }
  None
}

///|
fn artifact_file_fact_by_label(
  facts : ArrayView[NativeHandoffArtifactFileFact],
  label : String,
) -> NativeHandoffArtifactFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn count_command_stream_fact(
  facts : ArrayView[NativeHandoffCommandStreamFact],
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
fn count_extra_command_stream_facts(
  facts : ArrayView[NativeHandoffCommandStreamFact],
  expected_command_name : String,
) -> Int {
  let mut count = 0
  for fact in facts {
    if fact.command_name != expected_command_name {
      count += 1
    }
  }
  count
}

///|
fn command_stream_fact_by_name(
  facts : ArrayView[NativeHandoffCommandStreamFact],
  command_name : String,
  stream : String,
) -> NativeHandoffCommandStreamFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn count_pcap_policy_failures(
  policy_requires_pcap_artifact_checks : Bool,
  policy_requires_pcap_tshark_checks : Bool,
  session_check : Json,
  commands : ArrayView[Json],
  requirement : NativeHandoffPolicyRequirement,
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
  if requirement.require_pcap_artifact_checks &&
    !args_contains(
      json_string_array_or_empty(session_check, "args"),
      "-RequirePcapArtifactChecks",
    ) {
    count += 1
  }
  if requirement.require_pcap_tshark_checks &&
    !args_contains(
      json_string_array_or_empty(session_check, "args"),
      "-RequirePcapTSharkChecks",
    ) {
    count += 1
  }
  for command in commands {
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
  count
}

///|
fn is_valid_handoff_status(status : String) -> Bool {
  status == "ready" || status == "failed"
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
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise NativeHandoffPolicyError {
  match (field, json) {
    ("policy", { "policy": Object(_) as value, .. }) => value
    ("source_session", { "source_session": Object(_) as value, .. }) => value
    ("bundle", { "bundle": Object(_) as value, .. }) => value
    ("live_execution", { "live_execution": Object(_) as value, .. }) => value
    ("session_check", { "session_check": Object(_) as value, .. }) => value
    _ => raise NativeHandoffPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise NativeHandoffPolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    ("artifacts", { "artifacts": Array(values), .. }) => values
    _ => raise NativeHandoffPolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise NativeHandoffPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise NativeHandoffPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise NativeHandoffPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("adapter", { "adapter": value, .. }) =>
      Some(decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(decode_json_string(value, field))
    ("out_dir", { "out_dir": value, .. }) =>
      Some(decode_json_string(value, field))
    ("summary_path", { "summary_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("summary_sha256", { "summary_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_path", { "commands_text_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("pipeline_status", { "pipeline_status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("selected_interface", { "selected_interface": value, .. }) =>
      Some(decode_json_string(value, field))
    ("guarded_run_summary_path", { "guarded_run_summary_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("command_line", { "command_line": value, .. }) =>
      Some(decode_json_string(value, field))
    ("label", { "label": value, .. }) => Some(decode_json_string(value, field))
    ("path", { "path": value, .. }) => Some(decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stdout_path", { "stdout_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stdout_sha256", { "stdout_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_path", { "stderr_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_sha256", { "stderr_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise NativeHandoffPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise NativeHandoffPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise NativeHandoffPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("selected_interface_known", { "selected_interface_known": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("ready_to_execute_live_plan", { "ready_to_execute_live_plan": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("requires_manual_execution", { "requires_manual_execution": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "require_pcap_artifact_checks",
      { "require_pcap_artifact_checks": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("require_pcap_tshark_checks", { "require_pcap_tshark_checks": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_nic_when_run", { "may_open_nic_when_run": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("executes_now", { "executes_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(decode_json_bool(value, field))
    _ => None
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise NativeHandoffPolicyError {
  match (field, json) {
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
) -> Array[String]? raise NativeHandoffPolicyError {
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
) -> Array[String] raise NativeHandoffPolicyError {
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
) -> String raise NativeHandoffPolicyError {
  @json.from_json(json) catch {
    _ => raise NativeHandoffPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise NativeHandoffPolicyError {
  @json.from_json(json) catch {
    _ => raise NativeHandoffPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise NativeHandoffPolicyError {
  @json.from_json(json) catch {
    _ => raise NativeHandoffPolicyError::InvalidField(field, json.stringify())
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
