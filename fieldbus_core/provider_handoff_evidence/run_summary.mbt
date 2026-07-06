///|
/// Provider harness run-plan summary policy.
///
/// The PowerShell script only runs `fieldbus_core/cmd/main harness-run-plan`
/// and records stdout/stderr facts. This MoonBit policy owns the semantic
/// checks for no-live defaults, exact live authorization, and provider boundary.

///|
pub fn provider_harness_run_plan_summary_schema() -> String {
  "fieldbus_core.provider-harness-run-plan-summary.v1"
}

///|
pub fn provider_harness_run_plan_summary_file_fact_policy_schema() -> String {
  "fieldbus_core.provider-harness-run-plan-summary-file-fact-policy.v1"
}

///|
pub fn provider_harness_run_plan_summary_stdout_policy_schema() -> String {
  "fieldbus_core.provider-harness-run-plan-summary-stdout-policy.v1"
}

///|
pub(all) suberror ProviderHarnessRunPlanSummaryPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct ProviderHarnessRunPlanSummaryPolicyReport {
  schema : String
  status : String
  plan_schema : String
  plan_status : String
  provider : String
  handoff_command : String
  target : String
  live_execution_requested : Bool
  live_execution_authorized : Bool
  executes_live_io_now : Bool
  plan_may_open_device_when_run : Bool
  command_may_open_device_when_run : Bool
  exact_confirmation_required : Bool
  exact_confirmation_matched : Bool
  protocol_stack_dependency : String
  provider_harness_boundary_ok : Bool
  lockwire_dependency_count : Int
  plan_live_evidence_claim : Bool
  summary_live_evidence_claim : Bool
  command_exit_code : Int
  plan_command_count : Int
  plan_artifact_slot_count : Int
  artifact_count : Int
  present_artifact_count : Int
  request_plan_mismatch_count : Int
  schema_error_count : Int
  boundary_policy_failure_count : Int
  command_shape_failure_count : Int
  artifact_shape_failure_count : Int
  authorization_policy_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessRunPlanSummaryFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessRunPlanSummaryCommandStreamFact {
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  lines : Array[String]
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessRunPlanSummaryFileFacts {
  stdout_fact : ProviderHarnessRunPlanSummaryCommandStreamFact
  stderr_fact : ProviderHarnessRunPlanSummaryCommandStreamFact
  artifact_facts : Array[ProviderHarnessRunPlanSummaryFileFact]
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessRunPlanSummaryFileFactPolicyReport {
  schema : String
  summary_schema : String
  status : String
  plan_status : String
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
pub(all) struct ProviderHarnessRunPlanSummaryStdoutPolicyReport {
  schema : String
  summary_schema : String
  status : String
  plan_status : String
  live_execution_authorized : Bool
  expected_line_count : Int
  stdout_line_count : Int
  missing_pass_line_count : Int
  missing_status_line_count : Int
  summary_path_line_mismatch_count : Int
  plan_status_line_mismatch_count : Int
  live_authorized_line_mismatch_count : Int
  unexpected_stdout_line_count : Int
  authorization_policy_failure_count : Int
  parse_error_count : Int
  replaces_stdout_file_reading : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn provider_harness_run_plan_summary_policy_report_from_json(
  text : String,
) -> ProviderHarnessRunPlanSummaryPolicyReport {
  provider_harness_run_plan_summary_policy_report_from_json_unchecked(text) catch {
    _ => provider_harness_run_plan_summary_policy_error_report()
  }
}

///|
pub fn provider_harness_run_plan_summary_stdout_policy_report_from_json(
  text : String,
  stdout_lines : Array[String],
) -> ProviderHarnessRunPlanSummaryStdoutPolicyReport {
  provider_harness_run_plan_summary_stdout_policy_report_from_json_unchecked(
    text, stdout_lines,
  ) catch {
    _ => provider_harness_run_plan_summary_stdout_policy_error_report()
  }
}

///|
pub fn provider_harness_run_plan_summary_file_fact_policy_report_from_json(
  text : String,
  facts : ProviderHarnessRunPlanSummaryFileFacts,
) -> ProviderHarnessRunPlanSummaryFileFactPolicyReport {
  provider_harness_run_plan_summary_file_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => provider_harness_run_plan_summary_file_fact_policy_error_report()
  }
}

///|
pub fn ProviderHarnessRunPlanSummaryPolicyReport::passes(
  self : ProviderHarnessRunPlanSummaryPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema_error_count == 0 &&
  self.boundary_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  self.authorization_policy_failure_count == 0 &&
  self.request_plan_mismatch_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn ProviderHarnessRunPlanSummaryStdoutPolicyReport::passes(
  self : ProviderHarnessRunPlanSummaryStdoutPolicyReport,
) -> Bool {
  self.schema == provider_harness_run_plan_summary_stdout_policy_schema() &&
  self.summary_schema == provider_harness_run_plan_summary_schema() &&
  self.status == "passed" &&
  (
    self.plan_status == "dry-run-plan-ready" ||
    self.plan_status == "live-run-authorized"
  ) &&
  self.stdout_line_count == self.expected_line_count &&
  self.missing_pass_line_count == 0 &&
  self.missing_status_line_count == 0 &&
  self.summary_path_line_mismatch_count == 0 &&
  self.plan_status_line_mismatch_count == 0 &&
  self.live_authorized_line_mismatch_count == 0 &&
  self.unexpected_stdout_line_count == 0 &&
  self.authorization_policy_failure_count == 0 &&
  self.parse_error_count == 0 &&
  !self.replaces_stdout_file_reading &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn ProviderHarnessRunPlanSummaryFileFactPolicyReport::passes(
  self : ProviderHarnessRunPlanSummaryFileFactPolicyReport,
) -> Bool {
  self.schema == provider_harness_run_plan_summary_file_fact_policy_schema() &&
  self.summary_schema == provider_harness_run_plan_summary_schema() &&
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
fn provider_harness_run_plan_summary_stdout_policy_report_from_json_unchecked(
  text : String,
  stdout_lines : ArrayView[String],
) -> ProviderHarnessRunPlanSummaryStdoutPolicyReport raise ProviderHarnessRunPlanSummaryPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise ProviderHarnessRunPlanSummaryPolicyError::ParseFailed(
        err.to_string(),
      )
  }
  let plan = summary_json_required_object(parsed, "plan")
  let status = summary_json_required_string(parsed, "status")
  let plan_status = summary_json_required_string(plan, "status")
  let live_authorized = summary_json_bool_or_default(
    plan, "live_execution_authorized", true,
  )
  {
    schema: provider_harness_run_plan_summary_stdout_policy_schema(),
    summary_schema: summary_json_required_string(parsed, "schema"),
    status,
    plan_status,
    live_execution_authorized: live_authorized,
    expected_line_count: 5,
    stdout_line_count: stdout_lines.length(),
    missing_pass_line_count: summary_count_stdout_exact_line_mismatches(
      stdout_lines, "provider_harness_run_plan=PASS",
    ),
    missing_status_line_count: summary_count_stdout_exact_line_mismatches(
      stdout_lines,
      "status=\{status}",
    ),
    summary_path_line_mismatch_count: summary_count_run_plan_summary_path_line_mismatches(
      stdout_lines,
      summary_json_required_string(parsed, "out_dir"),
    ),
    plan_status_line_mismatch_count: summary_count_stdout_exact_line_mismatches(
      stdout_lines,
      "plan_status=\{plan_status}",
    ),
    live_authorized_line_mismatch_count: summary_count_stdout_exact_line_mismatches(
      stdout_lines,
      "live_authorized=\{summary_powershell_bool_text(live_authorized)}",
    ),
    unexpected_stdout_line_count: summary_count_unexpected_run_plan_stdout_lines(
      stdout_lines,
      status,
      summary_json_required_string(parsed, "out_dir"),
      plan_status,
      live_authorized,
    ),
    authorization_policy_failure_count: summary_count_stdout_authorization_failures(
      plan_status, live_authorized,
    ),
    parse_error_count: 0,
    replaces_stdout_file_reading: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn provider_harness_run_plan_summary_policy_report_from_json_unchecked(
  text : String,
) -> ProviderHarnessRunPlanSummaryPolicyReport raise ProviderHarnessRunPlanSummaryPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise ProviderHarnessRunPlanSummaryPolicyError::ParseFailed(
        err.to_string(),
      )
  }
  let request = summary_json_required_object(parsed, "request")
  let command = summary_json_required_object(parsed, "command")
  let plan = summary_json_required_object(parsed, "plan")
  let artifacts = summary_json_required_array(parsed, "artifacts")
  let status = summary_json_required_string(parsed, "status")
  let plan_status = summary_json_required_string(plan, "status")
  let live_requested = summary_json_bool_or_default(
    plan, "live_execution_requested", false,
  )
  let live_authorized = summary_json_bool_or_default(
    plan, "live_execution_authorized", false,
  )
  {
    schema: summary_json_required_string(parsed, "schema"),
    status,
    plan_schema: summary_json_required_string(plan, "schema"),
    plan_status,
    provider: summary_json_required_string(plan, "provider"),
    handoff_command: summary_json_required_string(plan, "handoff_command"),
    target: summary_json_required_string(plan, "target"),
    live_execution_requested: live_requested,
    live_execution_authorized: live_authorized,
    executes_live_io_now: summary_json_bool_or_default(
      plan, "executes_live_io_now", true,
    ),
    plan_may_open_device_when_run: summary_json_bool_or_default(
      plan, "may_open_device_when_run", false,
    ),
    command_may_open_device_when_run: summary_json_bool_or_default(
      command, "may_open_device_when_run", true,
    ),
    exact_confirmation_required: summary_json_bool_or_default(
      plan, "exact_confirmation_required", false,
    ),
    exact_confirmation_matched: summary_json_bool_or_default(
      plan, "exact_confirmation_matched", false,
    ),
    protocol_stack_dependency: summary_json_required_string(
      plan, "protocol_stack_dependency",
    ),
    provider_harness_boundary_ok: summary_json_bool_or_default(
      plan, "provider_harness_boundary_ok", false,
    ),
    lockwire_dependency_count: summary_json_int_or_default(
      plan, "lockwire_dependency_count", -1,
    ),
    plan_live_evidence_claim: summary_json_bool_or_default(
      plan, "live_evidence_claim", true,
    ),
    summary_live_evidence_claim: summary_json_bool_or_default(
      parsed, "live_evidence_claim", true,
    ),
    command_exit_code: summary_json_int_or_default(command, "exit_code", -1),
    plan_command_count: summary_json_int_or_default(plan, "command_count", -1),
    plan_artifact_slot_count: summary_json_int_or_default(
      plan, "artifact_slot_count", -1,
    ),
    artifact_count: artifacts.length(),
    present_artifact_count: summary_count_present_artifacts(artifacts),
    request_plan_mismatch_count: summary_count_request_plan_mismatches(
      request, plan,
    ),
    schema_error_count: summary_count_schema_errors(parsed, plan, status),
    boundary_policy_failure_count: summary_count_boundary_policy_failures(
      parsed, plan,
    ),
    command_shape_failure_count: summary_count_command_shape_failures(command),
    artifact_shape_failure_count: summary_count_artifact_shape_failures(
      artifacts,
    ),
    authorization_policy_failure_count: summary_count_authorization_failures(
      plan_status, live_requested, live_authorized, plan, command,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
fn provider_harness_run_plan_summary_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : ProviderHarnessRunPlanSummaryFileFacts,
) -> ProviderHarnessRunPlanSummaryFileFactPolicyReport raise ProviderHarnessRunPlanSummaryPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise ProviderHarnessRunPlanSummaryPolicyError::ParseFailed(
        err.to_string(),
      )
  }
  let command = summary_json_required_object(parsed, "command")
  let plan = summary_json_required_object(parsed, "plan")
  let artifacts = summary_json_required_array(parsed, "artifacts")
  {
    schema: provider_harness_run_plan_summary_file_fact_policy_schema(),
    summary_schema: summary_json_required_string(parsed, "schema"),
    status: summary_json_required_string(parsed, "status"),
    plan_status: summary_json_required_string(plan, "status"),
    command_exit_code: summary_json_int_or_default(command, "exit_code", -1),
    artifact_count: artifacts.length(),
    expected_command_stream_fact_count: 2,
    command_stream_fact_count: 2,
    artifact_fact_count: facts.artifact_facts.length(),
    command_stream_fact_mismatch_count: summary_count_command_stream_fact_mismatches(
      command, facts,
    ),
    stdout_line_mismatch_count: summary_count_stdout_line_mismatches(
      plan,
      facts.stdout_fact.lines,
    ),
    artifact_file_fact_mismatch_count: summary_count_artifact_file_fact_mismatches(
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
fn provider_harness_run_plan_summary_policy_error_report() -> ProviderHarnessRunPlanSummaryPolicyReport {
  {
    schema: "",
    status: "",
    plan_schema: "",
    plan_status: "",
    provider: "",
    handoff_command: "",
    target: "",
    live_execution_requested: false,
    live_execution_authorized: false,
    executes_live_io_now: false,
    plan_may_open_device_when_run: false,
    command_may_open_device_when_run: false,
    exact_confirmation_required: false,
    exact_confirmation_matched: false,
    protocol_stack_dependency: "",
    provider_harness_boundary_ok: false,
    lockwire_dependency_count: 0,
    plan_live_evidence_claim: false,
    summary_live_evidence_claim: false,
    command_exit_code: -1,
    plan_command_count: 0,
    plan_artifact_slot_count: 0,
    artifact_count: 0,
    present_artifact_count: 0,
    request_plan_mismatch_count: 0,
    schema_error_count: 1,
    boundary_policy_failure_count: 0,
    command_shape_failure_count: 0,
    artifact_shape_failure_count: 0,
    authorization_policy_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn provider_harness_run_plan_summary_stdout_policy_error_report() -> ProviderHarnessRunPlanSummaryStdoutPolicyReport {
  {
    schema: provider_harness_run_plan_summary_stdout_policy_schema(),
    summary_schema: "",
    status: "",
    plan_status: "",
    live_execution_authorized: false,
    expected_line_count: 0,
    stdout_line_count: 0,
    missing_pass_line_count: 0,
    missing_status_line_count: 0,
    summary_path_line_mismatch_count: 0,
    plan_status_line_mismatch_count: 0,
    live_authorized_line_mismatch_count: 0,
    unexpected_stdout_line_count: 0,
    authorization_policy_failure_count: 0,
    parse_error_count: 1,
    replaces_stdout_file_reading: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn provider_harness_run_plan_summary_file_fact_policy_error_report() -> ProviderHarnessRunPlanSummaryFileFactPolicyReport {
  {
    schema: provider_harness_run_plan_summary_file_fact_policy_schema(),
    summary_schema: "",
    status: "",
    plan_status: "",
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
fn summary_count_stdout_exact_line_mismatches(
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
fn summary_count_run_plan_summary_path_line_mismatches(
  stdout_lines : ArrayView[String],
  out_dir : String,
) -> Int {
  if out_dir == "" {
    return 1
  }
  let windows = "summary_path=\{out_dir}\\provider-harness-run-plan-summary.json"
  let portable = "summary_path=\{out_dir}/provider-harness-run-plan-summary.json"
  if stdout_lines.any(fn(actual) { actual == windows || actual == portable }) {
    0
  } else {
    1
  }
}

///|
fn summary_count_unexpected_run_plan_stdout_lines(
  stdout_lines : ArrayView[String],
  status : String,
  out_dir : String,
  plan_status : String,
  live_authorized : Bool,
) -> Int {
  let mut count = 0
  for line in stdout_lines {
    if !summary_run_plan_stdout_line_expected(
        line, status, out_dir, plan_status, live_authorized,
      ) {
      count += 1
    }
  }
  count
}

///|
fn summary_run_plan_stdout_line_expected(
  line : String,
  status : String,
  out_dir : String,
  plan_status : String,
  live_authorized : Bool,
) -> Bool {
  line == "provider_harness_run_plan=PASS" ||
  line == "status=\{status}" ||
  line == "plan_status=\{plan_status}" ||
  line == "live_authorized=\{summary_powershell_bool_text(live_authorized)}" ||
  summary_run_plan_summary_path_line_matches(line, out_dir)
}

///|
fn summary_run_plan_summary_path_line_matches(
  line : String,
  out_dir : String,
) -> Bool {
  if out_dir == "" {
    false
  } else {
    line == "summary_path=\{out_dir}\\provider-harness-run-plan-summary.json" ||
    line == "summary_path=\{out_dir}/provider-harness-run-plan-summary.json"
  }
}

///|
fn summary_count_stdout_authorization_failures(
  plan_status : String,
  live_authorized : Bool,
) -> Int {
  if plan_status == "dry-run-plan-ready" {
    if live_authorized {
      1
    } else {
      0
    }
  } else if plan_status == "live-run-authorized" {
    if live_authorized {
      0
    } else {
      1
    }
  } else {
    1
  }
}

///|
fn summary_count_schema_errors(
  summary : Json,
  plan : Json,
  status : String,
) -> Int {
  let mut count = 0
  if summary_json_string_or_empty(summary, "schema") !=
    provider_harness_run_plan_summary_schema() {
    count += 1
  }
  if status != "passed" {
    count += 1
  }
  if summary_json_string_or_empty(plan, "schema") !=
    provider_harness_live_run_plan_schema() {
    count += 1
  }
  let plan_status = summary_json_string_or_empty(plan, "status")
  if plan_status != "dry-run-plan-ready" && plan_status != "live-run-authorized" {
    count += 1
  }
  if summary_json_string_or_empty(plan, "provider") != "moonecat" &&
    summary_json_string_or_empty(plan, "provider") != "profinet" {
    count += 1
  }
  count
}

///|
fn summary_count_boundary_policy_failures(summary : Json, plan : Json) -> Int {
  let mut count = 0
  if summary_json_string_or_empty(summary, "script_boundary") !=
    "execute-and-collect" {
    count += 1
  }
  if summary_json_bool_or_default(summary, "adds_correctness_oracle", true) {
    count += 1
  }
  if summary_json_bool_or_default(summary, "live_evidence_claim", true) {
    count += 1
  }
  if summary_json_string_or_empty(summary, "workspace_root") == "" ||
    summary_json_string_or_empty(summary, "out_dir") == "" {
    count += 1
  }
  if summary_json_bool_or_default(plan, "executes_live_io_now", true) {
    count += 1
  }
  if summary_json_bool_or_default(plan, "live_evidence_claim", true) {
    count += 1
  }
  if summary_json_string_or_empty(plan, "protocol_stack_dependency") != "none" {
    count += 1
  }
  if !summary_json_bool_or_default(plan, "provider_harness_boundary_ok", false) {
    count += 1
  }
  if summary_json_int_or_default(plan, "lockwire_dependency_count", -1) != 0 {
    count += 1
  }
  count
}

///|
fn summary_count_command_shape_failures(command : Json) -> Int {
  let mut count = 0
  if summary_json_string_or_empty(command, "name") !=
    "fieldbus provider harness run plan" {
    count += 1
  }
  if summary_json_int_or_default(command, "exit_code", -1) != 0 {
    count += 1
  }
  if summary_json_bool_or_default(command, "may_open_device_when_run", true) {
    count += 1
  }
  if summary_json_array_length_or_default(command, "args", -1) <= 0 {
    count += 1
  }
  if summary_json_string_or_empty(command, "stdout_path") == "" ||
    summary_json_string_or_empty(command, "stderr_path") == "" {
    count += 1
  }
  if summary_json_int_or_default(command, "stdout_bytes", -1) < 0 ||
    summary_json_int_or_default(command, "stderr_bytes", -1) < 0 {
    count += 1
  }
  count
}

///|
fn summary_count_artifact_shape_failures(artifacts : ArrayView[Json]) -> Int {
  let mut count = 0
  if artifacts.length() < 2 {
    count += 1
  }
  for artifact in artifacts {
    if summary_json_string_or_empty(artifact, "label") == "" ||
      summary_json_string_or_empty(artifact, "path") == "" {
      count += 1
    }
    if !summary_json_bool_or_default(artifact, "present", false) {
      count += 1
    }
    if summary_json_int_or_default(artifact, "bytes", -1) < 0 {
      count += 1
    }
  }
  count
}

///|
fn summary_count_authorization_failures(
  plan_status : String,
  live_requested : Bool,
  live_authorized : Bool,
  plan : Json,
  command : Json,
) -> Int {
  let mut count = 0
  if summary_json_bool_or_default(command, "may_open_device_when_run", true) {
    count += 1
  }
  if plan_status == "dry-run-plan-ready" {
    if live_requested ||
      live_authorized ||
      summary_json_bool_or_default(plan, "may_open_device_when_run", true) {
      count += 1
    }
  } else if plan_status == "live-run-authorized" {
    if !live_requested ||
      !live_authorized ||
      !summary_json_bool_or_default(plan, "may_open_device_when_run", false) ||
      !summary_json_bool_or_default(plan, "exact_confirmation_required", false) ||
      !summary_json_bool_or_default(plan, "exact_confirmation_matched", false) {
      count += 1
    }
  } else {
    count += 1
  }
  count
}

///|
fn summary_count_request_plan_mismatches(request : Json, plan : Json) -> Int {
  let mut count = 0
  if summary_json_string_or_empty(request, "provider") !=
    summary_json_string_or_empty(plan, "provider") {
    count += 1
  }
  if summary_json_string_or_empty(request, "handoff_command") !=
    summary_json_string_or_empty(plan, "handoff_command") {
    count += 1
  }
  if summary_json_string_or_empty(request, "target") !=
    summary_json_string_or_empty(plan, "target") {
    count += 1
  }
  if summary_json_bool_or_default(request, "allow_live_execution", false) !=
    summary_json_bool_or_default(plan, "live_execution_requested", false) {
    count += 1
  }
  count
}

///|
fn summary_count_present_artifacts(artifacts : ArrayView[Json]) -> Int {
  let mut count = 0
  for artifact in artifacts {
    if summary_json_bool_or_default(artifact, "present", false) {
      count += 1
    }
  }
  count
}

///|
fn summary_count_command_stream_fact_mismatches(
  command : Json,
  facts : ProviderHarnessRunPlanSummaryFileFacts,
) -> Int {
  summary_count_command_stream_fact_mismatch(
    command,
    facts.stdout_fact,
    "stdout",
  ) +
  summary_count_command_stream_fact_mismatch(
    command,
    facts.stderr_fact,
    "stderr",
  )
}

///|
fn summary_count_command_stream_fact_mismatch(
  command : Json,
  fact : ProviderHarnessRunPlanSummaryCommandStreamFact,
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
    fact.path != summary_json_string_or_empty(command, path_field) {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes != summary_json_int_or_default(command, bytes_field, -1) {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != summary_json_string_or_empty(command, sha_field) {
    count += 1
  }
  count
}

///|
fn summary_count_stdout_line_mismatches(
  plan : Json,
  stdout_lines : ArrayView[String],
) -> Int {
  let expected = summary_expected_stdout_lines(plan)
  let mut count = 0
  for line in expected {
    if !summary_string_lines_contain(stdout_lines, line) {
      count += 1
    }
  }
  count
}

///|
fn summary_expected_stdout_lines(plan : Json) -> Array[String] {
  [
    "schema=\{summary_json_string_or_empty(plan, "schema")} status=\{summary_json_string_or_empty(plan, "status")} provider=\{summary_json_string_or_empty(plan, "provider")} handoff=\{summary_json_string_or_empty(plan, "handoff_command")} target=\{summary_json_string_or_empty(plan, "target")}",
    "execution live_requested=\{summary_bool_text(summary_json_bool_or_default(plan, "live_execution_requested", false))} live_authorized=\{summary_bool_text(summary_json_bool_or_default(plan, "live_execution_authorized", false))} executes_live_io_now=\{summary_bool_text(summary_json_bool_or_default(plan, "executes_live_io_now", true))} may_open_device_when_run=\{summary_bool_text(summary_json_bool_or_default(plan, "may_open_device_when_run", false))} exact_confirmation_required=\{summary_bool_text(summary_json_bool_or_default(plan, "exact_confirmation_required", false))} exact_confirmation_matched=\{summary_bool_text(summary_json_bool_or_default(plan, "exact_confirmation_matched", false))}",
    "boundary protocol_stack_dependency=\{summary_json_string_or_empty(plan, "protocol_stack_dependency")} provider_harness_boundary_ok=\{summary_bool_text(summary_json_bool_or_default(plan, "provider_harness_boundary_ok", false))} lockwire_dependency_count=\{summary_json_int_or_default(plan, "lockwire_dependency_count", -1)} live_evidence_claim=\{summary_bool_text(summary_json_bool_or_default(plan, "live_evidence_claim", true))}",
    "artifacts manual_evidence_slot=\{summary_json_string_or_empty(plan, "manual_evidence_slot")} artifact_dir=\{summary_json_string_or_empty(plan, "artifact_dir")} command_count=\{summary_json_int_or_default(plan, "command_count", -1)} artifact_slot_count=\{summary_json_int_or_default(plan, "artifact_slot_count", -1)}",
  ]
}

///|
fn summary_count_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[ProviderHarnessRunPlanSummaryFileFact],
) -> Int {
  let mut count = 0
  if artifacts.length() != facts.length() {
    count += 1
  }
  for artifact in artifacts {
    let label = summary_json_string_or_empty(artifact, "label")
    if summary_count_artifact_fact_by_label(facts, label) != 1 {
      count += 1
    } else {
      match summary_artifact_fact_by_label(facts, label) {
        Some(fact) =>
          count += summary_count_artifact_file_fact_mismatch(artifact, fact)
        None => count += 1
      }
    }
  }
  count
}

///|
fn summary_count_artifact_file_fact_mismatch(
  artifact : Json,
  fact : ProviderHarnessRunPlanSummaryFileFact,
) -> Int {
  let mut count = 0
  if fact.label != summary_json_string_or_empty(artifact, "label") {
    count += 1
  }
  if fact.path == "" ||
    fact.path != summary_json_string_or_empty(artifact, "path") {
    count += 1
  }
  if fact.present != summary_json_bool_or_default(artifact, "present", false) {
    count += 1
  }
  if fact.bytes != summary_json_int_or_default(artifact, "bytes", -1) {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != summary_json_string_or_empty(artifact, "sha256") {
    count += 1
  }
  count
}

///|
fn summary_count_artifact_fact_by_label(
  facts : ArrayView[ProviderHarnessRunPlanSummaryFileFact],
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
fn summary_artifact_fact_by_label(
  facts : ArrayView[ProviderHarnessRunPlanSummaryFileFact],
  label : String,
) -> ProviderHarnessRunPlanSummaryFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn summary_string_lines_contain(
  lines : ArrayView[String],
  expected : String,
) -> Bool {
  lines.any(fn(line) { line == expected })
}

///|
fn summary_bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
fn summary_powershell_bool_text(value : Bool) -> String {
  if value {
    "True"
  } else {
    "False"
  }
}

///|
fn summary_json_required_object(
  json : Json,
  field : String,
) -> Json raise ProviderHarnessRunPlanSummaryPolicyError {
  match (field, json) {
    ("request", { "request": Object(_) as value, .. }) => value
    ("command", { "command": Object(_) as value, .. }) => value
    ("plan", { "plan": Object(_) as value, .. }) => value
    _ => raise ProviderHarnessRunPlanSummaryPolicyError::MissingField(field)
  }
}

///|
fn summary_json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise ProviderHarnessRunPlanSummaryPolicyError {
  match summary_json_optional_array(json, field) {
    Some(value) => value
    None => raise ProviderHarnessRunPlanSummaryPolicyError::MissingField(field)
  }
}

///|
fn summary_json_optional_array(json : Json, field : String) -> Array[Json]? {
  match (field, json) {
    ("artifacts", { "artifacts": Array(value), .. }) => Some(value)
    ("args", { "args": Array(value), .. }) => Some(value)
    _ => None
  }
}

///|
fn summary_json_required_string(
  json : Json,
  field : String,
) -> String raise ProviderHarnessRunPlanSummaryPolicyError {
  match summary_json_optional_string(json, field) {
    Some(value) => value
    None => raise ProviderHarnessRunPlanSummaryPolicyError::MissingField(field)
  }
}

///|
fn summary_json_optional_string(
  json : Json,
  field : String,
) -> String? raise ProviderHarnessRunPlanSummaryPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("provider", { "provider": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("handoff_command", { "handoff_command": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("protocol_stack_dependency", { "protocol_stack_dependency": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("script_boundary", { "script_boundary": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("out_dir", { "out_dir": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("name", { "name": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("stdout_path", { "stdout_path": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("stderr_path", { "stderr_path": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("stdout_sha256", { "stdout_sha256": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("stderr_sha256", { "stderr_sha256": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("manual_evidence_slot", { "manual_evidence_slot": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("artifact_dir", { "artifact_dir": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("label", { "label": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("path", { "path": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(summary_decode_json_string(value, field))
    _ => None
  }
}

///|
fn summary_json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise ProviderHarnessRunPlanSummaryPolicyError {
  match (field, json) {
    ("adds_correctness_oracle", { "adds_correctness_oracle": value, .. }) =>
      Some(summary_decode_json_bool(value, field))
    ("live_evidence_claim", { "live_evidence_claim": value, .. }) =>
      Some(summary_decode_json_bool(value, field))
    ("allow_live_execution", { "allow_live_execution": value, .. }) =>
      Some(summary_decode_json_bool(value, field))
    ("live_execution_requested", { "live_execution_requested": value, .. }) =>
      Some(summary_decode_json_bool(value, field))
    ("live_execution_authorized", { "live_execution_authorized": value, .. }) =>
      Some(summary_decode_json_bool(value, field))
    ("executes_live_io_now", { "executes_live_io_now": value, .. }) =>
      Some(summary_decode_json_bool(value, field))
    ("may_open_device_when_run", { "may_open_device_when_run": value, .. }) =>
      Some(summary_decode_json_bool(value, field))
    ("exact_confirmation_required", { "exact_confirmation_required": value, .. }
    ) => Some(summary_decode_json_bool(value, field))
    ("exact_confirmation_matched", { "exact_confirmation_matched": value, .. }) =>
      Some(summary_decode_json_bool(value, field))
    (
      "provider_harness_boundary_ok",
      { "provider_harness_boundary_ok": value, .. },
    ) => Some(summary_decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(summary_decode_json_bool(value, field))
    _ => None
  }
}

///|
fn summary_json_optional_int(
  json : Json,
  field : String,
) -> Int? raise ProviderHarnessRunPlanSummaryPolicyError {
  match (field, json) {
    ("exit_code", { "exit_code": value, .. }) =>
      Some(summary_decode_json_int(value, field))
    ("lockwire_dependency_count", { "lockwire_dependency_count": value, .. }) =>
      Some(summary_decode_json_int(value, field))
    ("command_count", { "command_count": value, .. }) =>
      Some(summary_decode_json_int(value, field))
    ("artifact_slot_count", { "artifact_slot_count": value, .. }) =>
      Some(summary_decode_json_int(value, field))
    ("stdout_bytes", { "stdout_bytes": value, .. }) =>
      Some(summary_decode_json_int(value, field))
    ("stderr_bytes", { "stderr_bytes": value, .. }) =>
      Some(summary_decode_json_int(value, field))
    ("bytes", { "bytes": value, .. }) =>
      Some(summary_decode_json_int(value, field))
    _ => None
  }
}

///|
fn summary_json_array_length_or_default(
  json : Json,
  field : String,
  default : Int,
) -> Int {
  match summary_json_optional_array(json, field) {
    Some(value) => value.length()
    None => default
  }
}

///|
fn summary_json_string_or_empty(json : Json, field : String) -> String {
  match (summary_json_optional_string(json, field) catch { _ => None }) {
    Some(value) => value
    None => ""
  }
}

///|
fn summary_json_int_or_default(
  json : Json,
  field : String,
  default : Int,
) -> Int {
  match (summary_json_optional_int(json, field) catch { _ => None }) {
    Some(value) => value
    None => default
  }
}

///|
fn summary_json_bool_or_default(
  json : Json,
  field : String,
  default : Bool,
) -> Bool {
  match (summary_json_optional_bool(json, field) catch { _ => None }) {
    Some(value) => value
    None => default
  }
}

///|
fn summary_decode_json_string(
  json : Json,
  field : String,
) -> String raise ProviderHarnessRunPlanSummaryPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ProviderHarnessRunPlanSummaryPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn summary_decode_json_int(
  json : Json,
  field : String,
) -> Int raise ProviderHarnessRunPlanSummaryPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ProviderHarnessRunPlanSummaryPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn summary_decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise ProviderHarnessRunPlanSummaryPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ProviderHarnessRunPlanSummaryPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}
