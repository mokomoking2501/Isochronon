///|
/// Provider harness execution summary policy.
///
/// The runner script executes `fieldbus_core/cmd/main harness-exec` and
/// records stdout/stderr/artifact facts. This policy owns the semantic checks
/// for provider-owned argv shape, no immediate live I/O, and script thinness.

///|
pub fn provider_harness_exec_summary_schema() -> String {
  "fieldbus_core.provider-harness-exec-summary.v1"
}

///|
pub fn provider_harness_exec_summary_file_fact_policy_schema() -> String {
  "fieldbus_core.provider-harness-exec-summary-file-fact-policy.v1"
}

///|
pub fn provider_harness_exec_summary_stdout_policy_schema() -> String {
  "fieldbus_core.provider-harness-exec-summary-stdout-policy.v1"
}

///|
pub(all) suberror ProviderHarnessExecSummaryPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct ProviderHarnessExecSummaryPolicyReport {
  schema : String
  status : String
  handoff_schema : String
  handoff_status : String
  provider : String
  handoff_command : String
  target : String
  provider_cli_package : String
  provider_interface_required : Bool
  provider_interface_flag : String
  provider_backend_arg : String
  provider_args_required : Bool
  provider_arg_count : Int
  request_provider_arg_count : Int
  command_text : String
  argv_count : Int
  live_execution_authorized : Bool
  executes_live_io_now : Bool
  may_open_device_when_run : Bool
  requires_external_runner : Bool
  protocol_stack_dependency : String
  provider_harness_boundary_ok : Bool
  policy_failure_count : Int
  handoff_live_evidence_claim : Bool
  summary_live_evidence_claim : Bool
  command_exit_code : Int
  command_may_open_device_now : Bool
  provider_command_execution_requested : Bool
  provider_command_executed : Bool
  provider_command_exit_code : Int
  artifact_count : Int
  present_artifact_count : Int
  request_handoff_mismatch_count : Int
  schema_error_count : Int
  boundary_policy_failure_count : Int
  command_shape_failure_count : Int
  artifact_shape_failure_count : Int
  execution_policy_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessExecSummaryFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessExecSummaryCommandStreamFact {
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  lines : Array[String]
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessExecSummaryFileFacts {
  stdout_fact : ProviderHarnessExecSummaryCommandStreamFact
  stderr_fact : ProviderHarnessExecSummaryCommandStreamFact
  artifact_facts : Array[ProviderHarnessExecSummaryFileFact]
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessExecSummaryStdoutPolicyReport {
  schema : String
  summary_schema : String
  status : String
  handoff_status : String
  provider_command_executed : Bool
  expected_line_count : Int
  stdout_line_count : Int
  missing_pass_line_count : Int
  missing_status_line_count : Int
  summary_path_line_mismatch_count : Int
  handoff_status_line_mismatch_count : Int
  provider_command_line_mismatch_count : Int
  unexpected_stdout_line_count : Int
  parse_error_count : Int
  replaces_stdout_file_reading : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn provider_harness_exec_summary_policy_report_from_json(
  text : String,
) -> ProviderHarnessExecSummaryPolicyReport {
  provider_harness_exec_summary_policy_report_from_json_unchecked(text) catch {
    _ => provider_harness_exec_summary_policy_error_report()
  }
}

///|
pub fn provider_harness_exec_summary_stdout_policy_report_from_json(
  text : String,
  stdout_lines : Array[String],
) -> ProviderHarnessExecSummaryStdoutPolicyReport {
  provider_harness_exec_summary_stdout_policy_report_from_json_unchecked(
    text, stdout_lines,
  ) catch {
    _ => provider_harness_exec_summary_stdout_policy_error_report()
  }
}

///|
pub fn provider_harness_exec_summary_file_fact_policy_report_from_json(
  text : String,
  facts : ProviderHarnessExecSummaryFileFacts,
) -> ProviderHarnessExecSummaryFileFactPolicyReport {
  provider_harness_exec_summary_file_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => provider_harness_exec_summary_file_fact_policy_error_report()
  }
}

///|
pub(all) struct ProviderHarnessExecSummaryFileFactPolicyReport {
  schema : String
  summary_schema : String
  status : String
  handoff_status : String
  command_exit_code : Int
  artifact_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  artifact_fact_count : Int
  command_stream_fact_mismatch_count : Int
  stdout_line_mismatch_count : Int
  artifact_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_stdout_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn ProviderHarnessExecSummaryPolicyReport::passes(
  self : ProviderHarnessExecSummaryPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema_error_count == 0 &&
  self.boundary_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  self.execution_policy_failure_count == 0 &&
  self.request_handoff_mismatch_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn ProviderHarnessExecSummaryStdoutPolicyReport::passes(
  self : ProviderHarnessExecSummaryStdoutPolicyReport,
) -> Bool {
  self.schema == provider_harness_exec_summary_stdout_policy_schema() &&
  self.summary_schema == provider_harness_exec_summary_schema() &&
  self.status == "passed" &&
  (
    self.handoff_status == "dry-run-command-ready" ||
    self.handoff_status == "live-command-ready"
  ) &&
  !self.provider_command_executed &&
  self.stdout_line_count == self.expected_line_count &&
  self.missing_pass_line_count == 0 &&
  self.missing_status_line_count == 0 &&
  self.summary_path_line_mismatch_count == 0 &&
  self.handoff_status_line_mismatch_count == 0 &&
  self.provider_command_line_mismatch_count == 0 &&
  self.unexpected_stdout_line_count == 0 &&
  self.parse_error_count == 0 &&
  !self.replaces_stdout_file_reading &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn ProviderHarnessExecSummaryFileFactPolicyReport::passes(
  self : ProviderHarnessExecSummaryFileFactPolicyReport,
) -> Bool {
  self.schema == provider_harness_exec_summary_file_fact_policy_schema() &&
  self.summary_schema == provider_harness_exec_summary_schema() &&
  self.status == "passed" &&
  self.command_exit_code == 0 &&
  self.artifact_count == self.artifact_fact_count &&
  self.expected_command_stream_fact_count == self.command_stream_fact_count &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.stdout_line_mismatch_count == 0 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  self.parse_error_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_stdout_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
fn provider_harness_exec_summary_stdout_policy_report_from_json_unchecked(
  text : String,
  stdout_lines : ArrayView[String],
) -> ProviderHarnessExecSummaryStdoutPolicyReport raise ProviderHarnessExecSummaryPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise ProviderHarnessExecSummaryPolicyError::ParseFailed(err.to_string())
  }
  let handoff = exec_summary_required_object(parsed, "handoff")
  let provider_command = exec_summary_required_object(
    parsed, "provider_command",
  )
  let status = exec_summary_required_string(parsed, "status")
  let handoff_status = exec_summary_required_string(handoff, "status")
  let provider_command_executed = exec_summary_bool_or_default(
    provider_command, "executed", true,
  )
  {
    schema: provider_harness_exec_summary_stdout_policy_schema(),
    summary_schema: exec_summary_required_string(parsed, "schema"),
    status,
    handoff_status,
    provider_command_executed,
    expected_line_count: 5,
    stdout_line_count: stdout_lines.length(),
    missing_pass_line_count: exec_summary_count_stdout_exact_line_mismatches(
      stdout_lines, "provider_harness_exec=PASS",
    ),
    missing_status_line_count: exec_summary_count_stdout_exact_line_mismatches(
      stdout_lines,
      "status=\{status}",
    ),
    summary_path_line_mismatch_count: exec_summary_count_summary_path_line_mismatches(
      stdout_lines,
      exec_summary_required_string(parsed, "out_dir"),
    ),
    handoff_status_line_mismatch_count: exec_summary_count_stdout_exact_line_mismatches(
      stdout_lines,
      "handoff_status=\{handoff_status}",
    ),
    provider_command_line_mismatch_count: exec_summary_count_stdout_exact_line_mismatches(
      stdout_lines,
      "provider_command_executed=\{exec_summary_bool_text(provider_command_executed)}",
    ),
    unexpected_stdout_line_count: exec_summary_count_unexpected_script_stdout_lines(
      stdout_lines,
      status,
      exec_summary_required_string(parsed, "out_dir"),
      handoff_status,
      provider_command_executed,
    ),
    parse_error_count: 0,
    replaces_stdout_file_reading: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn provider_harness_exec_summary_policy_report_from_json_unchecked(
  text : String,
) -> ProviderHarnessExecSummaryPolicyReport raise ProviderHarnessExecSummaryPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise ProviderHarnessExecSummaryPolicyError::ParseFailed(err.to_string())
  }
  let request = exec_summary_required_object(parsed, "request")
  let command = exec_summary_required_object(parsed, "command")
  let handoff = exec_summary_required_object(parsed, "handoff")
  let provider_command = exec_summary_required_object(
    parsed, "provider_command",
  )
  let artifacts = exec_summary_required_array(parsed, "artifacts")
  let status = exec_summary_required_string(parsed, "status")
  let handoff_status = exec_summary_required_string(handoff, "status")
  {
    schema: exec_summary_required_string(parsed, "schema"),
    status,
    handoff_schema: exec_summary_required_string(handoff, "schema"),
    handoff_status,
    provider: exec_summary_required_string(handoff, "provider"),
    handoff_command: exec_summary_required_string(handoff, "handoff_command"),
    target: exec_summary_required_string(handoff, "target"),
    provider_cli_package: exec_summary_required_string(
      handoff, "provider_cli_package",
    ),
    provider_interface_required: exec_summary_bool_or_default(
      handoff, "provider_interface_required", true,
    ),
    provider_interface_flag: exec_summary_string_or_empty(
      handoff, "provider_interface_flag",
    ),
    provider_backend_arg: exec_summary_string_or_empty(
      handoff, "provider_backend_arg",
    ),
    provider_args_required: exec_summary_bool_or_default(
      handoff, "provider_args_required", false,
    ),
    provider_arg_count: exec_summary_int_or_default(
      handoff, "provider_arg_count", -1,
    ),
    request_provider_arg_count: exec_summary_array_length_or_default(
      request, "provider_args", -1,
    ),
    command_text: exec_summary_required_string(handoff, "command_text"),
    argv_count: exec_summary_int_or_default(handoff, "argv_count", -1),
    live_execution_authorized: exec_summary_bool_or_default(
      handoff, "live_execution_authorized", false,
    ),
    executes_live_io_now: exec_summary_bool_or_default(
      handoff, "executes_live_io_now", true,
    ),
    may_open_device_when_run: exec_summary_bool_or_default(
      handoff, "may_open_device_when_run", false,
    ),
    requires_external_runner: exec_summary_bool_or_default(
      handoff, "requires_external_runner", false,
    ),
    protocol_stack_dependency: exec_summary_required_string(
      handoff, "protocol_stack_dependency",
    ),
    provider_harness_boundary_ok: exec_summary_bool_or_default(
      handoff, "provider_harness_boundary_ok", false,
    ),
    policy_failure_count: exec_summary_int_or_default(
      handoff, "policy_failure_count", -1,
    ),
    handoff_live_evidence_claim: exec_summary_bool_or_default(
      handoff, "live_evidence_claim", true,
    ),
    summary_live_evidence_claim: exec_summary_bool_or_default(
      parsed, "live_evidence_claim", true,
    ),
    command_exit_code: exec_summary_int_or_default(command, "exit_code", -1),
    command_may_open_device_now: exec_summary_bool_or_default(
      command, "may_open_device_now", true,
    ),
    provider_command_execution_requested: exec_summary_bool_or_default(
      provider_command, "execution_requested", true,
    ),
    provider_command_executed: exec_summary_bool_or_default(
      provider_command, "executed", true,
    ),
    provider_command_exit_code: exec_summary_int_or_default(
      provider_command, "exit_code", -1,
    ),
    artifact_count: artifacts.length(),
    present_artifact_count: exec_summary_count_present_artifacts(artifacts),
    request_handoff_mismatch_count: exec_summary_count_request_handoff_mismatches(
      request, handoff,
    ),
    schema_error_count: exec_summary_count_schema_errors(
      parsed, handoff, status, handoff_status,
    ),
    boundary_policy_failure_count: exec_summary_count_boundary_failures(
      parsed, handoff,
    ),
    command_shape_failure_count: exec_summary_count_command_shape_failures(
      command,
    ),
    artifact_shape_failure_count: exec_summary_count_artifact_shape_failures(
      artifacts,
    ),
    execution_policy_failure_count: exec_summary_count_execution_failures(
      handoff_status, handoff, provider_command,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
fn provider_harness_exec_summary_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : ProviderHarnessExecSummaryFileFacts,
) -> ProviderHarnessExecSummaryFileFactPolicyReport raise ProviderHarnessExecSummaryPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise ProviderHarnessExecSummaryPolicyError::ParseFailed(err.to_string())
  }
  let command = exec_summary_required_object(parsed, "command")
  let handoff = exec_summary_required_object(parsed, "handoff")
  let artifacts = exec_summary_required_array(parsed, "artifacts")
  {
    schema: provider_harness_exec_summary_file_fact_policy_schema(),
    summary_schema: exec_summary_required_string(parsed, "schema"),
    status: exec_summary_required_string(parsed, "status"),
    handoff_status: exec_summary_required_string(handoff, "status"),
    command_exit_code: exec_summary_int_or_default(command, "exit_code", -1),
    artifact_count: artifacts.length(),
    expected_command_stream_fact_count: 2,
    command_stream_fact_count: 2,
    artifact_fact_count: facts.artifact_facts.length(),
    command_stream_fact_mismatch_count: exec_summary_count_command_stream_fact_mismatches(
      command, facts,
    ),
    stdout_line_mismatch_count: exec_summary_count_stdout_line_mismatches(
      handoff,
      facts.stdout_fact.lines,
    ),
    artifact_file_fact_mismatch_count: exec_summary_count_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_stdout_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn provider_harness_exec_summary_policy_error_report() -> ProviderHarnessExecSummaryPolicyReport {
  {
    schema: "",
    status: "",
    handoff_schema: "",
    handoff_status: "",
    provider: "",
    handoff_command: "",
    target: "",
    provider_cli_package: "",
    provider_interface_required: false,
    provider_interface_flag: "",
    provider_backend_arg: "",
    provider_args_required: false,
    provider_arg_count: 0,
    request_provider_arg_count: 0,
    command_text: "",
    argv_count: 0,
    live_execution_authorized: false,
    executes_live_io_now: false,
    may_open_device_when_run: false,
    requires_external_runner: false,
    protocol_stack_dependency: "",
    provider_harness_boundary_ok: false,
    policy_failure_count: 0,
    handoff_live_evidence_claim: false,
    summary_live_evidence_claim: false,
    command_exit_code: -1,
    command_may_open_device_now: false,
    provider_command_execution_requested: false,
    provider_command_executed: false,
    provider_command_exit_code: -1,
    artifact_count: 0,
    present_artifact_count: 0,
    request_handoff_mismatch_count: 0,
    schema_error_count: 1,
    boundary_policy_failure_count: 0,
    command_shape_failure_count: 0,
    artifact_shape_failure_count: 0,
    execution_policy_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn provider_harness_exec_summary_stdout_policy_error_report() -> ProviderHarnessExecSummaryStdoutPolicyReport {
  {
    schema: provider_harness_exec_summary_stdout_policy_schema(),
    summary_schema: "",
    status: "",
    handoff_status: "",
    provider_command_executed: false,
    expected_line_count: 0,
    stdout_line_count: 0,
    missing_pass_line_count: 0,
    missing_status_line_count: 0,
    summary_path_line_mismatch_count: 0,
    handoff_status_line_mismatch_count: 0,
    provider_command_line_mismatch_count: 0,
    unexpected_stdout_line_count: 0,
    parse_error_count: 1,
    replaces_stdout_file_reading: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn provider_harness_exec_summary_file_fact_policy_error_report() -> ProviderHarnessExecSummaryFileFactPolicyReport {
  {
    schema: provider_harness_exec_summary_file_fact_policy_schema(),
    summary_schema: "",
    status: "",
    handoff_status: "",
    command_exit_code: -1,
    artifact_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    artifact_fact_count: 0,
    command_stream_fact_mismatch_count: 0,
    stdout_line_mismatch_count: 0,
    artifact_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_stdout_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn exec_summary_count_stdout_exact_line_mismatches(
  stdout_lines : ArrayView[String],
  expected : String,
) -> Int {
  if stdout_lines.any(fn(actual) { actual == expected }) {
    0
  } else {
    1
  }
}

///|
fn exec_summary_count_summary_path_line_mismatches(
  stdout_lines : ArrayView[String],
  out_dir : String,
) -> Int {
  if out_dir == "" {
    return 1
  }
  let windows = "summary_path=\{out_dir}\\provider-harness-exec-summary.json"
  let portable = "summary_path=\{out_dir}/provider-harness-exec-summary.json"
  if stdout_lines.any(fn(actual) { actual == windows || actual == portable }) {
    0
  } else {
    1
  }
}

///|
fn exec_summary_count_unexpected_script_stdout_lines(
  stdout_lines : ArrayView[String],
  status : String,
  out_dir : String,
  handoff_status : String,
  provider_command_executed : Bool,
) -> Int {
  let mut count = 0
  for line in stdout_lines {
    if !exec_summary_script_stdout_line_expected(
        line, status, out_dir, handoff_status, provider_command_executed,
      ) {
      count += 1
    }
  }
  count
}

///|
fn exec_summary_script_stdout_line_expected(
  line : String,
  status : String,
  out_dir : String,
  handoff_status : String,
  provider_command_executed : Bool,
) -> Bool {
  line == "provider_harness_exec=PASS" ||
  line == "status=\{status}" ||
  line == "handoff_status=\{handoff_status}" ||
  line ==
  "provider_command_executed=\{exec_summary_bool_text(provider_command_executed)}" ||
  exec_summary_path_line_matches(line, out_dir)
}

///|
fn exec_summary_path_line_matches(line : String, out_dir : String) -> Bool {
  if out_dir == "" {
    false
  } else {
    line == "summary_path=\{out_dir}\\provider-harness-exec-summary.json" ||
    line == "summary_path=\{out_dir}/provider-harness-exec-summary.json"
  }
}

///|
fn exec_summary_count_schema_errors(
  summary : Json,
  handoff : Json,
  status : String,
  handoff_status : String,
) -> Int {
  let mut count = 0
  if exec_summary_string_or_empty(summary, "schema") !=
    provider_harness_exec_summary_schema() {
    count += 1
  }
  if status != "passed" {
    count += 1
  }
  if exec_summary_string_or_empty(handoff, "schema") !=
    provider_harness_live_execution_handoff_schema() {
    count += 1
  }
  if handoff_status != "dry-run-command-ready" &&
    handoff_status != "live-command-ready" {
    count += 1
  }
  count
}

///|
fn exec_summary_count_boundary_failures(summary : Json, handoff : Json) -> Int {
  let mut count = 0
  if exec_summary_string_or_empty(summary, "script_boundary") !=
    "execute-and-collect" {
    count += 1
  }
  if exec_summary_bool_or_default(summary, "adds_correctness_oracle", true) {
    count += 1
  }
  if exec_summary_bool_or_default(summary, "live_evidence_claim", true) {
    count += 1
  }
  if exec_summary_string_or_empty(summary, "workspace_root") == "" ||
    exec_summary_string_or_empty(summary, "out_dir") == "" {
    count += 1
  }
  if exec_summary_bool_or_default(handoff, "executes_live_io_now", true) {
    count += 1
  }
  if !exec_summary_bool_or_default(handoff, "requires_external_runner", false) {
    count += 1
  }
  if exec_summary_string_or_empty(handoff, "protocol_stack_dependency") !=
    "none" {
    count += 1
  }
  if !exec_summary_bool_or_default(
      handoff, "provider_harness_boundary_ok", false,
    ) {
    count += 1
  }
  if exec_summary_bool_or_default(handoff, "live_evidence_claim", true) {
    count += 1
  }
  if exec_summary_int_or_default(handoff, "policy_failure_count", -1) != 0 {
    count += 1
  }
  count
}

///|
fn exec_summary_count_command_shape_failures(command : Json) -> Int {
  let mut count = 0
  if exec_summary_string_or_empty(command, "name") !=
    "fieldbus provider harness exec" {
    count += 1
  }
  if exec_summary_int_or_default(command, "exit_code", -1) != 0 {
    count += 1
  }
  if exec_summary_bool_or_default(command, "may_open_device_now", true) {
    count += 1
  }
  if exec_summary_array_length_or_default(command, "args", -1) <= 0 {
    count += 1
  }
  if exec_summary_string_or_empty(command, "stdout_path") == "" ||
    exec_summary_string_or_empty(command, "stderr_path") == "" {
    count += 1
  }
  if exec_summary_int_or_default(command, "stdout_bytes", -1) < 0 ||
    exec_summary_int_or_default(command, "stderr_bytes", -1) < 0 {
    count += 1
  }
  count
}

///|
fn exec_summary_count_artifact_shape_failures(
  artifacts : ArrayView[Json],
) -> Int {
  let mut count = 0
  if artifacts.length() < 2 {
    count += 1
  }
  for artifact in artifacts {
    if exec_summary_string_or_empty(artifact, "label") == "" ||
      exec_summary_string_or_empty(artifact, "path") == "" {
      count += 1
    }
    if !exec_summary_bool_or_default(artifact, "present", false) {
      count += 1
    }
    if exec_summary_int_or_default(artifact, "bytes", -1) < 0 {
      count += 1
    }
  }
  count
}

///|
fn exec_summary_count_execution_failures(
  handoff_status : String,
  handoff : Json,
  provider_command : Json,
) -> Int {
  let mut count = 0
  if exec_summary_bool_or_default(provider_command, "execution_requested", true) {
    count += 1
  }
  if exec_summary_bool_or_default(provider_command, "executed", true) {
    count += 1
  }
  if exec_summary_int_or_default(provider_command, "exit_code", -1) != -1 {
    count += 1
  }
  if handoff_status == "dry-run-command-ready" {
    if exec_summary_bool_or_default(handoff, "live_execution_authorized", true) ||
      exec_summary_bool_or_default(handoff, "may_open_device_when_run", true) {
      count += 1
    }
  } else if handoff_status == "live-command-ready" {
    if !exec_summary_bool_or_default(
        handoff, "live_execution_authorized", false,
      ) ||
      !exec_summary_bool_or_default(handoff, "may_open_device_when_run", false) {
      count += 1
    }
  } else {
    count += 1
  }
  count
}

///|
fn exec_summary_count_request_handoff_mismatches(
  request : Json,
  handoff : Json,
) -> Int {
  let mut count = 0
  if exec_summary_string_or_empty(request, "provider") !=
    exec_summary_string_or_empty(handoff, "provider") {
    count += 1
  }
  if exec_summary_string_or_empty(request, "handoff_command") !=
    exec_summary_string_or_empty(handoff, "handoff_command") {
    count += 1
  }
  if exec_summary_string_or_empty(request, "target") !=
    exec_summary_string_or_empty(handoff, "target") {
    count += 1
  }
  if exec_summary_array_length_or_default(request, "provider_args", -1) !=
    exec_summary_int_or_default(handoff, "provider_arg_count", -2) {
    count += 1
  }
  count
}

///|
fn exec_summary_count_present_artifacts(artifacts : ArrayView[Json]) -> Int {
  let mut count = 0
  for artifact in artifacts {
    if exec_summary_bool_or_default(artifact, "present", false) {
      count += 1
    }
  }
  count
}

///|
fn exec_summary_count_command_stream_fact_mismatches(
  command : Json,
  facts : ProviderHarnessExecSummaryFileFacts,
) -> Int {
  exec_summary_count_command_stream_fact_mismatch(
    command,
    facts.stdout_fact,
    "stdout",
  ) +
  exec_summary_count_command_stream_fact_mismatch(
    command,
    facts.stderr_fact,
    "stderr",
  )
}

///|
fn exec_summary_count_command_stream_fact_mismatch(
  command : Json,
  fact : ProviderHarnessExecSummaryCommandStreamFact,
  stream : String,
) -> Int {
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
  if fact.stream != stream {
    count += 1
  }
  if fact.path == "" ||
    fact.path != exec_summary_string_or_empty(command, path_field) {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes != exec_summary_int_or_default(command, bytes_field, -1) {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != exec_summary_string_or_empty(command, sha_field) {
    count += 1
  }
  count
}

///|
fn exec_summary_count_stdout_line_mismatches(
  handoff : Json,
  stdout_lines : ArrayView[String],
) -> Int {
  let expected = exec_summary_expected_stdout_lines(handoff)
  let mut count = 0
  for line in expected {
    if !stdout_lines.any(fn(actual) { actual == line }) {
      count += 1
    }
  }
  count
}

///|
fn exec_summary_expected_stdout_lines(handoff : Json) -> Array[String] {
  [
    "schema=\{exec_summary_string_or_empty(handoff, "schema")} status=\{exec_summary_string_or_empty(handoff, "status")} provider=\{exec_summary_string_or_empty(handoff, "provider")} handoff=\{exec_summary_string_or_empty(handoff, "handoff_command")} target=\{exec_summary_string_or_empty(handoff, "target")}",
    "command executable=\{exec_summary_string_or_empty(handoff, "executable")} argv_count=\{exec_summary_int_or_default(handoff, "argv_count", -1)} text=\{exec_summary_string_or_empty(handoff, "command_text")}",
    "provider package=\{exec_summary_string_or_empty(handoff, "provider_cli_package")} interface_flag=\{exec_summary_string_or_empty(handoff, "provider_interface_flag")} interface_required=\{exec_summary_bool_text(exec_summary_bool_or_default(handoff, "provider_interface_required", false))} backend_arg=\{exec_summary_string_or_empty(handoff, "provider_backend_arg")} provider_args_required=\{exec_summary_bool_text(exec_summary_bool_or_default(handoff, "provider_args_required", false))} provider_arg_count=\{exec_summary_int_or_default(handoff, "provider_arg_count", -1)}",
    "execution live_authorized=\{exec_summary_bool_text(exec_summary_bool_or_default(handoff, "live_execution_authorized", false))} executes_live_io_now=\{exec_summary_bool_text(exec_summary_bool_or_default(handoff, "executes_live_io_now", true))} may_open_device_when_run=\{exec_summary_bool_text(exec_summary_bool_or_default(handoff, "may_open_device_when_run", false))} requires_external_runner=\{exec_summary_bool_text(exec_summary_bool_or_default(handoff, "requires_external_runner", false))}",
    "boundary protocol_stack_dependency=\{exec_summary_string_or_empty(handoff, "protocol_stack_dependency")} provider_harness_boundary_ok=\{exec_summary_bool_text(exec_summary_bool_or_default(handoff, "provider_harness_boundary_ok", false))} live_evidence_claim=\{exec_summary_bool_text(exec_summary_bool_or_default(handoff, "live_evidence_claim", true))} policy_failure_count=\{exec_summary_int_or_default(handoff, "policy_failure_count", -1)}",
    "artifacts manual_evidence_slot=\{exec_summary_string_or_empty(handoff, "manual_evidence_slot")} artifact_dir=\{exec_summary_string_or_empty(handoff, "artifact_dir")}",
  ]
}

///|
fn exec_summary_count_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[ProviderHarnessExecSummaryFileFact],
) -> Int {
  let mut count = 0
  if artifacts.length() != facts.length() {
    count += 1
  }
  for artifact in artifacts {
    let label = exec_summary_string_or_empty(artifact, "label")
    if exec_summary_count_artifact_fact_by_label(facts, label) != 1 {
      count += 1
    } else {
      match exec_summary_artifact_fact_by_label(facts, label) {
        Some(fact) =>
          count += exec_summary_count_artifact_file_fact_mismatch(
            artifact, fact,
          )
        None => count += 1
      }
    }
  }
  count
}

///|
fn exec_summary_count_artifact_file_fact_mismatch(
  artifact : Json,
  fact : ProviderHarnessExecSummaryFileFact,
) -> Int {
  let mut count = 0
  if fact.label != exec_summary_string_or_empty(artifact, "label") {
    count += 1
  }
  if fact.path == "" ||
    fact.path != exec_summary_string_or_empty(artifact, "path") {
    count += 1
  }
  if fact.present != exec_summary_bool_or_default(artifact, "present", false) {
    count += 1
  }
  if fact.bytes != exec_summary_int_or_default(artifact, "bytes", -1) {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != exec_summary_string_or_empty(artifact, "sha256") {
    count += 1
  }
  count
}

///|
fn exec_summary_count_artifact_fact_by_label(
  facts : ArrayView[ProviderHarnessExecSummaryFileFact],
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
fn exec_summary_artifact_fact_by_label(
  facts : ArrayView[ProviderHarnessExecSummaryFileFact],
  label : String,
) -> ProviderHarnessExecSummaryFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn exec_summary_required_object(
  json : Json,
  field : String,
) -> Json raise ProviderHarnessExecSummaryPolicyError {
  match (field, json) {
    ("request", { "request": Object(_) as value, .. }) => value
    ("command", { "command": Object(_) as value, .. }) => value
    ("handoff", { "handoff": Object(_) as value, .. }) => value
    ("provider_command", { "provider_command": Object(_) as value, .. }) =>
      value
    _ => raise ProviderHarnessExecSummaryPolicyError::MissingField(field)
  }
}

///|
fn exec_summary_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise ProviderHarnessExecSummaryPolicyError {
  match exec_summary_optional_array(json, field) {
    Some(value) => value
    None => raise ProviderHarnessExecSummaryPolicyError::MissingField(field)
  }
}

///|
fn exec_summary_optional_array(json : Json, field : String) -> Array[Json]? {
  match (field, json) {
    ("artifacts", { "artifacts": Array(value), .. }) => Some(value)
    ("args", { "args": Array(value), .. }) => Some(value)
    ("provider_args", { "provider_args": Array(value), .. }) => Some(value)
    _ => None
  }
}

///|
fn exec_summary_required_string(
  json : Json,
  field : String,
) -> String raise ProviderHarnessExecSummaryPolicyError {
  match exec_summary_optional_string(json, field) {
    Some(value) => value
    None => raise ProviderHarnessExecSummaryPolicyError::MissingField(field)
  }
}

///|
fn exec_summary_optional_string(
  json : Json,
  field : String,
) -> String? raise ProviderHarnessExecSummaryPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("script_boundary", { "script_boundary": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("out_dir", { "out_dir": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("provider", { "provider": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("handoff_command", { "handoff_command": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("provider_cli_package", { "provider_cli_package": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("provider_interface_flag", { "provider_interface_flag": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("provider_backend_arg", { "provider_backend_arg": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("command_text", { "command_text": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("executable", { "executable": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("protocol_stack_dependency", { "protocol_stack_dependency": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("manual_evidence_slot", { "manual_evidence_slot": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("artifact_dir", { "artifact_dir": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("name", { "name": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("stdout_path", { "stdout_path": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("stderr_path", { "stderr_path": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("stdout_sha256", { "stdout_sha256": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("stderr_sha256", { "stderr_sha256": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("label", { "label": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("path", { "path": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(exec_summary_decode_json_string(value, field))
    _ => None
  }
}

///|
fn exec_summary_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise ProviderHarnessExecSummaryPolicyError {
  match (field, json) {
    ("adds_correctness_oracle", { "adds_correctness_oracle": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    ("live_evidence_claim", { "live_evidence_claim": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    ("provider_interface_required", { "provider_interface_required": value, .. }
    ) => Some(exec_summary_decode_json_bool(value, field))
    ("provider_args_required", { "provider_args_required": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    ("live_execution_authorized", { "live_execution_authorized": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    ("executes_live_io_now", { "executes_live_io_now": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    ("may_open_device_when_run", { "may_open_device_when_run": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    ("requires_external_runner", { "requires_external_runner": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    (
      "provider_harness_boundary_ok",
      { "provider_harness_boundary_ok": value, .. },
    ) => Some(exec_summary_decode_json_bool(value, field))
    ("may_open_device_now", { "may_open_device_now": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    ("execution_requested", { "execution_requested": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    ("executed", { "executed": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(exec_summary_decode_json_bool(value, field))
    _ => None
  }
}

///|
fn exec_summary_optional_int(
  json : Json,
  field : String,
) -> Int? raise ProviderHarnessExecSummaryPolicyError {
  match (field, json) {
    ("argv_count", { "argv_count": value, .. }) =>
      Some(exec_summary_decode_json_int(value, field))
    ("provider_arg_count", { "provider_arg_count": value, .. }) =>
      Some(exec_summary_decode_json_int(value, field))
    ("policy_failure_count", { "policy_failure_count": value, .. }) =>
      Some(exec_summary_decode_json_int(value, field))
    ("exit_code", { "exit_code": value, .. }) =>
      Some(exec_summary_decode_json_int(value, field))
    ("stdout_bytes", { "stdout_bytes": value, .. }) =>
      Some(exec_summary_decode_json_int(value, field))
    ("stderr_bytes", { "stderr_bytes": value, .. }) =>
      Some(exec_summary_decode_json_int(value, field))
    ("bytes", { "bytes": value, .. }) =>
      Some(exec_summary_decode_json_int(value, field))
    _ => None
  }
}

///|
fn exec_summary_array_length_or_default(
  json : Json,
  field : String,
  default : Int,
) -> Int {
  match exec_summary_optional_array(json, field) {
    Some(value) => value.length()
    None => default
  }
}

///|
fn exec_summary_string_or_empty(json : Json, field : String) -> String {
  match (exec_summary_optional_string(json, field) catch { _ => None }) {
    Some(value) => value
    None => ""
  }
}

///|
fn exec_summary_int_or_default(
  json : Json,
  field : String,
  default : Int,
) -> Int {
  match (exec_summary_optional_int(json, field) catch { _ => None }) {
    Some(value) => value
    None => default
  }
}

///|
fn exec_summary_bool_or_default(
  json : Json,
  field : String,
  default : Bool,
) -> Bool {
  match (exec_summary_optional_bool(json, field) catch { _ => None }) {
    Some(value) => value
    None => default
  }
}

///|
fn exec_summary_decode_json_string(
  json : Json,
  field : String,
) -> String raise ProviderHarnessExecSummaryPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ProviderHarnessExecSummaryPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn exec_summary_decode_json_int(
  json : Json,
  field : String,
) -> Int raise ProviderHarnessExecSummaryPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ProviderHarnessExecSummaryPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn exec_summary_decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise ProviderHarnessExecSummaryPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ProviderHarnessExecSummaryPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn exec_summary_bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
