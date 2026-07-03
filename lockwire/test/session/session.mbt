///|
/// MoonBit policy tests for native live evidence session facts.
///
/// This package owns JSON/policy and stdout-marker correctness that used to
/// live inside `check-native-live-evidence-session.ps1`. It does not read
/// referenced files, hash stdout/stderr, run TShark, or execute live I/O.

///|
pub fn native_session_policy_schema() -> String {
  "lockwire.native-live-evidence-session.v1"
}

///|
pub(all) suberror NativeSessionPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct NativeSessionPolicyRequirement {
  allow_failed_pipeline : Bool
  require_ready : Bool
  allow_unlisted_interface : Bool
  require_no_live_execution : Bool
  require_pcap_artifact_checks : Bool
  require_pcap_tshark_checks : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeSessionPolicyReport {
  schema : String
  status : String
  pipeline_status : String
  adapter : String
  mode : String
  command_count : Int
  artifact_count : Int
  executes_live_io : Bool
  selected_interface_known : Bool
  candidate_interface_count : Int
  ready_to_execute_live_plan : Bool
  policy_requires_pcap_artifact_checks : Bool
  policy_requires_pcap_tshark_checks : Bool
  schema_error_count : Int
  pipeline_policy_failure_count : Int
  no_live_policy_failure_count : Int
  ready_policy_failure_count : Int
  command_shape_failure_count : Int
  artifact_shape_failure_count : Int
  pcap_policy_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeSessionStdoutMarkerRequirement {
  require_bundle_check_pass : Bool
  require_guarded_run_check_pass : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeSessionStdoutRecord {
  label : String
  stdout : String
} derive(Eq, Debug)

///|
pub(all) struct NativeSessionStdoutMarkerPolicyReport {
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
pub fn native_session_default_no_live_requirement() -> NativeSessionPolicyRequirement {
  {
    allow_failed_pipeline: false,
    require_ready: false,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
}

///|
pub fn native_session_stdout_marker_policy_schema() -> String {
  "lockwire.native-live-evidence-session-stdout-marker-policy.v1"
}

///|
pub fn native_session_stdout_marker_default_requirement() -> NativeSessionStdoutMarkerRequirement {
  { require_bundle_check_pass: true, require_guarded_run_check_pass: true }
}

///|
pub fn native_session_ready_requirement() -> NativeSessionPolicyRequirement {
  {
    allow_failed_pipeline: false,
    require_ready: true,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
}

///|
pub fn native_session_stdout_marker_policy_report(
  records : ArrayView[NativeSessionStdoutRecord],
  requirement? : NativeSessionStdoutMarkerRequirement = native_session_stdout_marker_default_requirement(),
) -> NativeSessionStdoutMarkerPolicyReport {
  {
    schema: native_session_stdout_marker_policy_schema(),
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
pub fn native_session_policy_report_from_json(
  text : String,
  requirement? : NativeSessionPolicyRequirement = native_session_default_no_live_requirement(),
) -> NativeSessionPolicyReport {
  native_session_policy_report_from_json_unchecked(text, requirement) catch {
    _ => native_session_policy_error_report()
  }
}

///|
fn native_session_policy_report_from_json_unchecked(
  text : String,
  requirement : NativeSessionPolicyRequirement,
) -> NativeSessionPolicyReport raise NativeSessionPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativeSessionPolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  let policy = json_required_object(parsed, "policy")
  let bundle = json_required_object(parsed, "bundle")
  let guarded_run = json_required_object(parsed, "guarded_run")
  let adapter = json_required_string(parsed, "adapter")
  let status = json_required_string(parsed, "status")
  let pipeline_status = json_required_string(parsed, "pipeline_status")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let candidate_interface_count = json_required_int(
    parsed, "candidate_interface_count",
  )
  let selected_interface_known = json_required_bool(
    parsed, "selected_interface_known",
  )
  let ready_to_execute_live_plan = json_required_bool(
    parsed, "ready_to_execute_live_plan",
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
    pipeline_status,
    adapter,
    mode: json_required_string(parsed, "mode"),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    executes_live_io,
    selected_interface_known,
    candidate_interface_count,
    ready_to_execute_live_plan,
    policy_requires_pcap_artifact_checks,
    policy_requires_pcap_tshark_checks,
    schema_error_count: count_schema_errors(parsed, bundle, guarded_run),
    pipeline_policy_failure_count: count_pipeline_policy_failures(
      status, pipeline_status, requirement,
    ),
    no_live_policy_failure_count: count_no_live_policy_failures(
      parsed, bundle, guarded_run, commands, requirement,
    ),
    ready_policy_failure_count: count_ready_policy_failures(
      parsed, policy, adapter, status, selected_interface_known, ready_to_execute_live_plan,
      candidate_interface_count, requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(
      commands, adapter, pipeline_status, requirement,
    ),
    artifact_shape_failure_count: count_artifact_shape_failures(artifacts),
    pcap_policy_failure_count: count_pcap_policy_failures(
      policy_requires_pcap_artifact_checks, policy_requires_pcap_tshark_checks, commands,
      requirement,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_session_policy_error_report() -> NativeSessionPolicyReport {
  {
    schema: "",
    status: "",
    pipeline_status: "",
    adapter: "",
    mode: "",
    command_count: 0,
    artifact_count: 0,
    executes_live_io: false,
    selected_interface_known: false,
    candidate_interface_count: 0,
    ready_to_execute_live_plan: false,
    policy_requires_pcap_artifact_checks: false,
    policy_requires_pcap_tshark_checks: false,
    schema_error_count: 0,
    pipeline_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    ready_policy_failure_count: 0,
    command_shape_failure_count: 0,
    artifact_shape_failure_count: 0,
    pcap_policy_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn NativeSessionStdoutMarkerPolicyReport::passes(
  self : NativeSessionStdoutMarkerPolicyReport,
) -> Bool {
  self.schema == native_session_stdout_marker_policy_schema() &&
  self.required_record_failure_count == 0 &&
  self.marker_failure_count == 0 &&
  !self.replaces_stdout_file_read &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn NativeSessionPolicyReport::passes(
  self : NativeSessionPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_session_policy_schema() &&
  is_valid_session_status(self.status) &&
  is_valid_pipeline_status(self.pipeline_status) &&
  (self.adapter == "npcap" || self.adapter == "raw-socket") &&
  self.schema_error_count == 0 &&
  self.pipeline_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.ready_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  self.pcap_policy_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
fn count_stdout_required_record_failures(
  records : ArrayView[NativeSessionStdoutRecord],
  requirement : NativeSessionStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_bundle_check_pass &&
    count_stdout_records_with_label(records, "session_bundle_check_stdout") == 0 {
    count += 1
  }
  if requirement.require_guarded_run_check_pass &&
    count_stdout_records_with_label(records, "session_guarded_check_stdout") ==
    0 {
    count += 1
  }
  count
}

///|
fn count_stdout_marker_failures(
  records : ArrayView[NativeSessionStdoutRecord],
  requirement : NativeSessionStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  for record in records {
    if requirement.require_bundle_check_pass &&
      record.label == "session_bundle_check_stdout" &&
      !record.stdout.contains("bundle_check=PASS") {
      count += 1
    }
    if requirement.require_guarded_run_check_pass &&
      record.label == "session_guarded_check_stdout" &&
      !record.stdout.contains("guarded_run_check=PASS") {
      count += 1
    }
  }
  count
}

///|
fn count_stdout_records_with_label(
  records : ArrayView[NativeSessionStdoutRecord],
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
fn count_schema_errors(
  session : Json,
  bundle : Json,
  guarded_run : Json,
) -> Int {
  let mut count = 0
  if json_string_or_empty(session, "schema") != native_session_policy_schema() {
    count += 1
  }
  if !is_valid_session_status(json_string_or_empty(session, "status")) {
    count += 1
  }
  if !is_valid_pipeline_status(json_string_or_empty(session, "pipeline_status")) {
    count += 1
  }
  let adapter = json_string_or_empty(session, "adapter")
  if adapter != "npcap" && adapter != "raw-socket" {
    count += 1
  }
  if json_string_or_empty(session, "summary_path") == "" ||
    json_string_or_empty(session, "workspace_root") == "" ||
    json_string_or_empty(session, "out_dir") == "" ||
    json_string_or_empty(session, "mode") == "" ||
    json_string_or_empty(bundle, "summary_path") == "" ||
    json_string_or_empty(guarded_run, "summary_path") == "" {
    count += 1
  }
  count
}

///|
fn count_pipeline_policy_failures(
  status : String,
  pipeline_status : String,
  requirement : NativeSessionPolicyRequirement,
) -> Int {
  let mut count = 0
  if pipeline_status == "failed" && !requirement.allow_failed_pipeline {
    count += 1
  }
  if pipeline_status == "passed" && status == "failed" {
    count += 1
  }
  count
}

///|
fn count_no_live_policy_failures(
  session : Json,
  bundle : Json,
  guarded_run : Json,
  commands : ArrayView[Json],
  requirement : NativeSessionPolicyRequirement,
) -> Int {
  if !requirement.require_no_live_execution {
    return 0
  }
  let mut count = 0
  if json_bool_or_default(session, "executes_live_io", false) ||
    json_bool_or_default(bundle, "executes_live_io", false) ||
    json_bool_or_default(guarded_run, "executes_live_io", false) {
    count += 1
  }
  for command in commands {
    let args = json_string_array_or_empty(command, "args")
    if json_bool_or_default(command, "executes_live_io", false) ||
      args_contains(args, "-AllowLiveExecution") ||
      args_contains(args, "-ConfirmInterfaceName") {
      count += 1
    }
  }
  count
}

///|
fn count_ready_policy_failures(
  session : Json,
  policy : Json,
  adapter : String,
  status : String,
  selected_interface_known : Bool,
  ready_to_execute_live_plan : Bool,
  candidate_interface_count : Int,
  requirement : NativeSessionPolicyRequirement,
) -> Int {
  let mut count = 0
  let min_interface_count = if adapter == "raw-socket" {
    json_int_or_default(policy, "min_raw_socket_interface_count", 0)
  } else {
    json_int_or_default(policy, "min_npcap_interface_count", 1)
  }
  if candidate_interface_count < min_interface_count {
    count += 1
  }
  if status == "ready-unlisted-interface" &&
    !requirement.allow_unlisted_interface &&
    !json_bool_or_default(session, "allow_unlisted_interface", false) {
    count += 1
  }
  if status == "ready" && !selected_interface_known {
    count += 1
  }
  if requirement.require_ready &&
    (status != "ready" || !ready_to_execute_live_plan) {
    count += 1
  }
  count
}

///|
fn count_command_shape_failures(
  commands : ArrayView[Json],
  adapter : String,
  pipeline_status : String,
  requirement : NativeSessionPolicyRequirement,
) -> Int {
  if pipeline_status != "passed" {
    return 0
  }
  let mut count = 0
  if commands.length() != 4 {
    return 1
  }
  count += count_expected_command(
    commands[0],
    "native live evidence bundle",
    "scripts\\native-live-evidence-bundle.ps1",
  )
  count += count_expected_command(
    commands[1],
    "native live evidence bundle checker",
    "scripts\\check-native-live-evidence-bundle.ps1",
  )
  count += count_expected_command(
    commands[2],
    "native guarded live evidence dry-run",
    "scripts\\run-native-live-evidence-bundle.ps1",
  )
  count += count_expected_command(
    commands[3],
    "native guarded live evidence checker",
    "scripts\\check-native-live-evidence-guarded-run.ps1",
  )
  if get_arg_value(json_string_array_or_empty(commands[0], "args"), "-Adapter") !=
    adapter {
    count += 1
  }
  if !args_contains(
      json_string_array_or_empty(commands[3], "args"),
      "-RequireNoLiveExecution",
    ) {
    count += 1
  }
  if requirement.require_ready {
    if !args_contains(
        json_string_array_or_empty(commands[0], "args"),
        "-RequireReady",
      ) ||
      !args_contains(
        json_string_array_or_empty(commands[1], "args"),
        "-RequireReady",
      ) ||
      !args_contains(
        json_string_array_or_empty(commands[2], "args"),
        "-RequireReady",
      ) ||
      !args_contains(
        json_string_array_or_empty(commands[3], "args"),
        "-RequireReadyBundle",
      ) {
      count += 1
    }
  }
  count
}

///|
fn count_expected_command(
  command : Json,
  expected_name : String,
  expected_file : String,
) -> Int {
  let mut count = 0
  let args = json_string_array_or_empty(command, "args")
  if json_string_or_empty(command, "name") != expected_name {
    count += 1
  }
  if json_bool_or_default(command, "executes_live_io", false) {
    count += 1
  }
  if json_int_or_default(command, "exit_code", -1) != 0 {
    count += 1
  }
  if !args_contains(args, "-File") ||
    get_arg_value(args, "-File") != expected_file {
    count += 1
  }
  if args_contains(args, "-AllowLiveExecution") ||
    args_contains(args, "-ConfirmInterfaceName") {
    count += 1
  }
  count
}

///|
fn count_pcap_policy_failures(
  policy_requires_pcap_artifact_checks : Bool,
  policy_requires_pcap_tshark_checks : Bool,
  commands : ArrayView[Json],
  requirement : NativeSessionPolicyRequirement,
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
  if requirement.require_pcap_artifact_checks {
    for index in 1..<commands.length() {
      if !args_contains(
          json_string_array_or_empty(commands[index], "args"),
          "-RequirePcapArtifactChecks",
        ) {
        count += 1
      }
    }
  }
  if requirement.require_pcap_tshark_checks {
    for index in 1..<commands.length() {
      if !args_contains(
          json_string_array_or_empty(commands[index], "args"),
          "-RequirePcapTSharkChecks",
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
  if artifacts.length() != 10 {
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
    "bundle_summary", "guarded_run_summary", "session_bundle_stdout", "session_bundle_stderr",
    "session_bundle_check_stdout", "session_bundle_check_stderr", "session_guarded_run_stdout",
    "session_guarded_run_stderr", "session_guarded_check_stdout", "session_guarded_check_stderr",
  ]
}

///|
fn is_valid_session_status(status : String) -> Bool {
  status == "needs-interface" ||
  status == "ready" ||
  status == "ready-unlisted-interface" ||
  status == "failed"
}

///|
fn is_valid_pipeline_status(status : String) -> Bool {
  status == "passed" || status == "failed"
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
) -> Json raise NativeSessionPolicyError {
  match (field, json) {
    ("policy", { "policy": Object(_) as value, .. }) => value
    ("bundle", { "bundle": Object(_) as value, .. }) => value
    ("guarded_run", { "guarded_run": Object(_) as value, .. }) => value
    _ => raise NativeSessionPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise NativeSessionPolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    ("artifacts", { "artifacts": Array(values), .. }) => values
    _ => raise NativeSessionPolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise NativeSessionPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise NativeSessionPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise NativeSessionPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("pipeline_status", { "pipeline_status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("adapter", { "adapter": value, .. }) =>
      Some(decode_json_string(value, field))
    ("mode", { "mode": value, .. }) => Some(decode_json_string(value, field))
    ("summary_path", { "summary_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(decode_json_string(value, field))
    ("out_dir", { "out_dir": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("label", { "label": value, .. }) => Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_int(
  json : Json,
  field : String,
) -> Int raise NativeSessionPolicyError {
  match json_optional_int(json, field) {
    Some(value) => value
    None => raise NativeSessionPolicyError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise NativeSessionPolicyError {
  match (field, json) {
    ("candidate_interface_count", { "candidate_interface_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("min_npcap_interface_count", { "min_npcap_interface_count": value, .. }) =>
      Some(decode_json_int(value, field))
    (
      "min_raw_socket_interface_count",
      { "min_raw_socket_interface_count": value, .. },
    ) => Some(decode_json_int(value, field))
    ("exit_code", { "exit_code": value, .. }) =>
      Some(decode_json_int(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise NativeSessionPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise NativeSessionPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise NativeSessionPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("selected_interface_known", { "selected_interface_known": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("ready_to_execute_live_plan", { "ready_to_execute_live_plan": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "require_pcap_artifact_checks",
      { "require_pcap_artifact_checks": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("require_pcap_tshark_checks", { "require_pcap_tshark_checks": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("allow_unlisted_interface", { "allow_unlisted_interface": value, .. }) =>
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
) -> Array[String]? raise NativeSessionPolicyError {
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
) -> Array[String] raise NativeSessionPolicyError {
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
) -> String raise NativeSessionPolicyError {
  @json.from_json(json) catch {
    _ => raise NativeSessionPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise NativeSessionPolicyError {
  @json.from_json(json) catch {
    _ => raise NativeSessionPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise NativeSessionPolicyError {
  @json.from_json(json) catch {
    _ => raise NativeSessionPolicyError::InvalidField(field, json.stringify())
  }
}
