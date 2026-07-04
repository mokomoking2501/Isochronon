///|
/// MoonBit policy for top-level thin runner summaries.
///
/// The scripts still execute commands, collect stdout/stderr, and record file
/// facts. This policy owns the summary contract that keeps those scripts out of
/// correctness/oracle territory.

///|
pub fn thin_runner_summary_policy_schema() -> String {
  "lockwire.thin-runner.v1"
}

///|
pub fn thin_runner_summary_file_fact_policy_schema() -> String {
  "lockwire.thin-runner-file-fact-policy.v1"
}

///|
pub fn thin_runner_summary_stdout_policy_schema() -> String {
  "lockwire.thin-runner-stdout-policy.v1"
}

///|
pub fn thin_runner_summary_suite_policy_schema() -> String {
  "lockwire.thin-runner-suite-policy.v1"
}

///|
pub(all) suberror ThinRunnerSummaryPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct ThinRunnerSummaryPolicyRequirement {
  require_passed : Bool
  require_no_live_command : Bool
  require_artifacts_present : Bool
} derive(Eq, Debug)

///|
pub(all) struct ThinRunnerSummaryPolicyReport {
  schema : String
  runner : String
  profile : String
  status : String
  command_count : Int
  artifact_count : Int
  live_command_count : Int
  live_device_command_count : Int
  present_artifact_count : Int
  schema_error_count : Int
  status_policy_failure_count : Int
  boundary_policy_failure_count : Int
  command_shape_failure_count : Int
  artifact_shape_failure_count : Int
  provider_cli_coverage_command_count : Int
  provider_cli_coverage_artifact_count : Int
  provider_cli_coverage_failure_count : Int
  provider_harness_run_plan_command_count : Int
  provider_harness_exec_command_count : Int
  provider_harness_run_plan_artifact_count : Int
  provider_harness_exec_artifact_count : Int
  provider_harness_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ThinRunnerSummaryStdoutPolicyReport {
  schema : String
  summary_schema : String
  runner : String
  status : String
  expected_line_count : Int
  stdout_line_count : Int
  missing_runner_line_count : Int
  missing_status_line_count : Int
  summary_path_line_mismatch_count : Int
  parse_error_count : Int
  replaces_stdout_file_reading : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ThinRunnerSummaryFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct ThinRunnerSummaryCommandStreamFact {
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct ThinRunnerSummaryFileFacts {
  command_stream_facts : Array[ThinRunnerSummaryCommandStreamFact]
  artifact_facts : Array[ThinRunnerSummaryFileFact]
} derive(Eq, Debug)

///|
pub(all) struct ThinRunnerSummaryEvidence {
  summary_json : String
  stdout_lines : Array[String]
  file_facts : ThinRunnerSummaryFileFacts
} derive(Eq, Debug)

///|
pub(all) struct ThinRunnerSummaryFileFactPolicyReport {
  schema : String
  summary_schema : String
  runner : String
  profile : String
  status : String
  command_count : Int
  artifact_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  artifact_fact_count : Int
  command_stream_fact_mismatch_count : Int
  artifact_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ThinRunnerSummarySuitePolicyReport {
  schema : String
  evidence_count : Int
  required_runner_count : Int
  missing_runner_count : Int
  duplicate_runner_count : Int
  unexpected_runner_count : Int
  summary_policy_failure_count : Int
  stdout_policy_failure_count : Int
  file_fact_policy_failure_count : Int
  replaces_shell_execution : Bool
  replaces_stdout_file_reading : Bool
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn thin_runner_summary_default_requirement() -> ThinRunnerSummaryPolicyRequirement {
  {
    require_passed: true,
    require_no_live_command: true,
    require_artifacts_present: true,
  }
}

///|
pub fn thin_runner_summary_suite_policy_report(
  evidence : Array[ThinRunnerSummaryEvidence],
) -> ThinRunnerSummarySuitePolicyReport {
  {
    schema: thin_runner_summary_suite_policy_schema(),
    evidence_count: evidence.length(),
    required_runner_count: required_thin_runner_suite_runner_count(),
    missing_runner_count: count_missing_thin_runner_suite_runners(evidence),
    duplicate_runner_count: count_duplicate_thin_runner_suite_runners(evidence),
    unexpected_runner_count: count_unexpected_thin_runner_suite_runners(
      evidence,
    ),
    summary_policy_failure_count: count_thin_runner_suite_summary_policy_failures(
      evidence,
    ),
    stdout_policy_failure_count: count_thin_runner_suite_stdout_policy_failures(
      evidence,
    ),
    file_fact_policy_failure_count: count_thin_runner_suite_file_fact_policy_failures(
      evidence,
    ),
    replaces_shell_execution: false,
    replaces_stdout_file_reading: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn thin_runner_summary_policy_report_from_json(
  text : String,
  requirement? : ThinRunnerSummaryPolicyRequirement = thin_runner_summary_default_requirement(),
) -> ThinRunnerSummaryPolicyReport {
  thin_runner_summary_policy_report_from_json_unchecked(text, requirement) catch {
    _ => thin_runner_summary_policy_error_report()
  }
}

///|
pub fn thin_runner_summary_stdout_policy_report_from_json(
  text : String,
  stdout_lines : Array[String],
) -> ThinRunnerSummaryStdoutPolicyReport {
  thin_runner_summary_stdout_policy_report_from_json_unchecked(
    text, stdout_lines,
  ) catch {
    _ => thin_runner_summary_stdout_policy_error_report()
  }
}

///|
pub fn thin_runner_summary_file_fact_policy_report_from_json(
  text : String,
  facts : ThinRunnerSummaryFileFacts,
) -> ThinRunnerSummaryFileFactPolicyReport {
  thin_runner_summary_file_fact_policy_report_from_json_unchecked(text, facts) catch {
    _ => thin_runner_summary_file_fact_policy_error_report()
  }
}

///|
pub fn ThinRunnerSummarySuitePolicyReport::passes(
  self : ThinRunnerSummarySuitePolicyReport,
) -> Bool {
  self.schema == thin_runner_summary_suite_policy_schema() &&
  self.evidence_count == self.required_runner_count &&
  self.missing_runner_count == 0 &&
  self.duplicate_runner_count == 0 &&
  self.unexpected_runner_count == 0 &&
  self.summary_policy_failure_count == 0 &&
  self.stdout_policy_failure_count == 0 &&
  self.file_fact_policy_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_stdout_file_reading &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn ThinRunnerSummaryPolicyReport::passes(
  self : ThinRunnerSummaryPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.boundary_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  self.provider_cli_coverage_failure_count == 0 &&
  self.provider_harness_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn ThinRunnerSummaryStdoutPolicyReport::passes(
  self : ThinRunnerSummaryStdoutPolicyReport,
) -> Bool {
  self.schema == thin_runner_summary_stdout_policy_schema() &&
  self.summary_schema == thin_runner_summary_policy_schema() &&
  self.status == "passed" &&
  self.stdout_line_count >= self.expected_line_count &&
  self.missing_runner_line_count == 0 &&
  self.missing_status_line_count == 0 &&
  self.summary_path_line_mismatch_count == 0 &&
  self.parse_error_count == 0 &&
  !self.replaces_stdout_file_reading &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn ThinRunnerSummaryFileFactPolicyReport::passes(
  self : ThinRunnerSummaryFileFactPolicyReport,
) -> Bool {
  self.schema == thin_runner_summary_file_fact_policy_schema() &&
  self.summary_schema == thin_runner_summary_policy_schema() &&
  self.status == "passed" &&
  self.command_count > 0 &&
  self.artifact_count > 0 &&
  self.expected_command_stream_fact_count == self.command_stream_fact_count &&
  self.artifact_count == self.artifact_fact_count &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  self.parse_error_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
fn required_thin_runner_suite_runner_count() -> Int {
  3
}

///|
fn count_missing_thin_runner_suite_runners(
  evidence : ArrayView[ThinRunnerSummaryEvidence],
) -> Int {
  let mut count = 0
  if count_thin_runner_suite_runner(evidence, "run-native") == 0 {
    count += 1
  }
  if count_thin_runner_suite_runner(evidence, "run-linux") == 0 {
    count += 1
  }
  if count_thin_runner_suite_runner(evidence, "run-stm32") == 0 {
    count += 1
  }
  count
}

///|
fn count_duplicate_thin_runner_suite_runners(
  evidence : ArrayView[ThinRunnerSummaryEvidence],
) -> Int {
  let mut count = 0
  let native_count = count_thin_runner_suite_runner(evidence, "run-native")
  let linux_count = count_thin_runner_suite_runner(evidence, "run-linux")
  let stm32_count = count_thin_runner_suite_runner(evidence, "run-stm32")
  if native_count > 1 {
    count += native_count
  }
  if linux_count > 1 {
    count += linux_count
  }
  if stm32_count > 1 {
    count += stm32_count
  }
  count
}

///|
fn count_unexpected_thin_runner_suite_runners(
  evidence : ArrayView[ThinRunnerSummaryEvidence],
) -> Int {
  let mut count = 0
  for item in evidence {
    let runner = thin_runner_suite_runner(item)
    if !is_thin_runner_id(runner) {
      count += 1
    }
  }
  count
}

///|
fn count_thin_runner_suite_runner(
  evidence : ArrayView[ThinRunnerSummaryEvidence],
  runner : String,
) -> Int {
  let mut count = 0
  for item in evidence {
    if thin_runner_suite_runner(item) == runner {
      count += 1
    }
  }
  count
}

///|
fn thin_runner_suite_runner(evidence : ThinRunnerSummaryEvidence) -> String {
  thin_runner_summary_policy_report_from_json(evidence.summary_json).runner
}

///|
fn count_thin_runner_suite_summary_policy_failures(
  evidence : ArrayView[ThinRunnerSummaryEvidence],
) -> Int {
  let mut count = 0
  for item in evidence {
    if !thin_runner_summary_policy_report_from_json(item.summary_json).passes() {
      count += 1
    }
  }
  count
}

///|
fn count_thin_runner_suite_stdout_policy_failures(
  evidence : ArrayView[ThinRunnerSummaryEvidence],
) -> Int {
  let mut count = 0
  for item in evidence {
    if !thin_runner_summary_stdout_policy_report_from_json(
        item.summary_json,
        item.stdout_lines,
      ).passes() {
      count += 1
    }
  }
  count
}

///|
fn count_thin_runner_suite_file_fact_policy_failures(
  evidence : ArrayView[ThinRunnerSummaryEvidence],
) -> Int {
  let mut count = 0
  for item in evidence {
    if !thin_runner_summary_file_fact_policy_report_from_json(
        item.summary_json,
        item.file_facts,
      ).passes() {
      count += 1
    }
  }
  count
}

///|
fn thin_runner_summary_policy_report_from_json_unchecked(
  text : String,
  requirement : ThinRunnerSummaryPolicyRequirement,
) -> ThinRunnerSummaryPolicyReport raise ThinRunnerSummaryPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise ThinRunnerSummaryPolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  let runner = json_required_string(parsed, "runner")
  let profile = json_required_string(parsed, "profile")
  let status = json_required_string(parsed, "status")
  {
    schema: json_required_string(parsed, "schema"),
    runner,
    profile,
    status,
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    live_command_count: count_live_commands(commands),
    live_device_command_count: count_live_device_commands(commands),
    present_artifact_count: count_present_artifacts(artifacts),
    schema_error_count: count_thin_runner_schema_errors(
      parsed, runner, profile, status,
    ),
    status_policy_failure_count: count_thin_runner_status_policy_failures(
      parsed, status, commands, artifacts, requirement,
    ),
    boundary_policy_failure_count: count_thin_runner_boundary_failures(parsed),
    command_shape_failure_count: count_thin_runner_command_shape_failures(
      commands, requirement,
    ),
    artifact_shape_failure_count: count_thin_runner_artifact_shape_failures(
      artifacts, requirement,
    ),
    provider_cli_coverage_command_count: count_thin_runner_command_name(
      commands,
      provider_cli_coverage_command_name(),
    ),
    provider_cli_coverage_artifact_count: count_thin_runner_artifact_label(
      artifacts,
      provider_cli_coverage_artifact_label(),
    ),
    provider_cli_coverage_failure_count: count_thin_runner_provider_cli_coverage_failures(
      runner, commands, artifacts,
    ),
    provider_harness_run_plan_command_count: count_thin_runner_command_names(
      commands,
      provider_harness_run_plan_command_names(),
    ),
    provider_harness_exec_command_count: count_thin_runner_command_names(
      commands,
      provider_harness_exec_command_names(),
    ),
    provider_harness_run_plan_artifact_count: count_thin_runner_artifact_labels(
      artifacts,
      provider_harness_run_plan_artifact_labels(),
    ),
    provider_harness_exec_artifact_count: count_thin_runner_artifact_labels(
      artifacts,
      provider_harness_exec_artifact_labels(),
    ),
    provider_harness_failure_count: count_thin_runner_provider_harness_failures(
      runner, commands, artifacts,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
fn thin_runner_summary_stdout_policy_report_from_json_unchecked(
  text : String,
  stdout_lines : ArrayView[String],
) -> ThinRunnerSummaryStdoutPolicyReport raise ThinRunnerSummaryPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise ThinRunnerSummaryPolicyError::ParseFailed(err.to_string())
  }
  let runner = json_required_string(parsed, "runner")
  let status = json_required_string(parsed, "status")
  {
    schema: thin_runner_summary_stdout_policy_schema(),
    summary_schema: json_required_string(parsed, "schema"),
    runner,
    status,
    expected_line_count: 3,
    stdout_line_count: stdout_lines.length(),
    missing_runner_line_count: count_expected_stdout_line_mismatches(
      stdout_lines,
      "thin_runner=\{runner}",
    ),
    missing_status_line_count: count_expected_stdout_line_mismatches(
      stdout_lines,
      "status=\{status}",
    ),
    summary_path_line_mismatch_count: count_summary_path_stdout_line_mismatches(
      stdout_lines,
      json_required_string(parsed, "out_dir"),
      thin_runner_summary_filename(runner),
    ),
    parse_error_count: 0,
    replaces_stdout_file_reading: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn thin_runner_summary_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : ThinRunnerSummaryFileFacts,
) -> ThinRunnerSummaryFileFactPolicyReport raise ThinRunnerSummaryPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise ThinRunnerSummaryPolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  {
    schema: thin_runner_summary_file_fact_policy_schema(),
    summary_schema: json_required_string(parsed, "schema"),
    runner: json_required_string(parsed, "runner"),
    profile: json_required_string(parsed, "profile"),
    status: json_required_string(parsed, "status"),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    expected_command_stream_fact_count: commands.length() * 2,
    command_stream_fact_count: facts.command_stream_facts.length(),
    artifact_fact_count: facts.artifact_facts.length(),
    command_stream_fact_mismatch_count: count_thin_runner_command_stream_fact_mismatches(
      commands,
      facts.command_stream_facts,
    ),
    artifact_file_fact_mismatch_count: count_thin_runner_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn thin_runner_summary_policy_error_report() -> ThinRunnerSummaryPolicyReport {
  {
    schema: "",
    runner: "",
    profile: "",
    status: "",
    command_count: 0,
    artifact_count: 0,
    live_command_count: 0,
    live_device_command_count: 0,
    present_artifact_count: 0,
    schema_error_count: 1,
    status_policy_failure_count: 0,
    boundary_policy_failure_count: 0,
    command_shape_failure_count: 0,
    artifact_shape_failure_count: 0,
    provider_cli_coverage_command_count: 0,
    provider_cli_coverage_artifact_count: 0,
    provider_cli_coverage_failure_count: 0,
    provider_harness_run_plan_command_count: 0,
    provider_harness_exec_command_count: 0,
    provider_harness_run_plan_artifact_count: 0,
    provider_harness_exec_artifact_count: 0,
    provider_harness_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
fn thin_runner_summary_stdout_policy_error_report() -> ThinRunnerSummaryStdoutPolicyReport {
  {
    schema: thin_runner_summary_stdout_policy_schema(),
    summary_schema: "",
    runner: "",
    status: "",
    expected_line_count: 0,
    stdout_line_count: 0,
    missing_runner_line_count: 0,
    missing_status_line_count: 0,
    summary_path_line_mismatch_count: 0,
    parse_error_count: 1,
    replaces_stdout_file_reading: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn thin_runner_summary_file_fact_policy_error_report() -> ThinRunnerSummaryFileFactPolicyReport {
  {
    schema: thin_runner_summary_file_fact_policy_schema(),
    summary_schema: "",
    runner: "",
    profile: "",
    status: "",
    command_count: 0,
    artifact_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    artifact_fact_count: 0,
    command_stream_fact_mismatch_count: 0,
    artifact_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn count_thin_runner_schema_errors(
  summary : Json,
  runner : String,
  profile : String,
  status : String,
) -> Int {
  let mut count = 0
  if json_string_or_empty(summary, "schema") !=
    thin_runner_summary_policy_schema() {
    count += 1
  }
  if !is_thin_runner_id(runner) {
    count += 1
  }
  if !is_thin_runner_profile_allowed(runner, profile) {
    count += 1
  }
  if status != "passed" && status != "failed" {
    count += 1
  }
  count
}

///|
fn count_thin_runner_status_policy_failures(
  summary : Json,
  status : String,
  commands : ArrayView[Json],
  artifacts : ArrayView[Json],
  requirement : ThinRunnerSummaryPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_passed && status != "passed" {
    count += 1
  }
  if status == "passed" && json_string_or_empty(summary, "error") != "" {
    count += 1
  }
  if status == "failed" && json_string_or_empty(summary, "error") == "" {
    count += 1
  }
  if status == "passed" && commands.length() == 0 {
    count += 1
  }
  if status == "passed" && artifacts.length() == 0 {
    count += 1
  }
  count
}

///|
fn count_thin_runner_boundary_failures(summary : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(summary, "script_boundary") != "execute-and-collect" {
    count += 1
  }
  if json_bool_or_default(summary, "adds_correctness_oracle", true) {
    count += 1
  }
  if json_bool_or_default(summary, "live_evidence_claim", true) {
    count += 1
  }
  if json_string_or_empty(summary, "workspace_root") == "" {
    count += 1
  }
  if json_string_or_empty(summary, "out_dir") == "" {
    count += 1
  }
  count
}

///|
fn count_thin_runner_command_shape_failures(
  commands : ArrayView[Json],
  requirement : ThinRunnerSummaryPolicyRequirement,
) -> Int {
  let mut count = 0
  for command in commands {
    if json_string_or_empty(command, "name") == "" {
      count += 1
    }
    if json_int_or_default(command, "exit_code", -999999) == -999999 {
      count += 1
    }
    if json_array_length_or_default(command, "args", -1) <= 0 {
      count += 1
    }
    if json_string_or_empty(command, "stdout_path") == "" ||
      json_string_or_empty(command, "stderr_path") == "" {
      count += 1
    }
    if json_int_or_default(command, "stdout_bytes", -1) < 0 ||
      json_int_or_default(command, "stderr_bytes", -1) < 0 {
      count += 1
    }
    if requirement.require_no_live_command &&
      (
        json_bool_or_default(command, "may_open_nic_when_run", false) ||
        json_bool_or_default(command, "may_open_device_when_run", false)
      ) {
      count += 1
    }
  }
  count
}

///|
fn count_thin_runner_artifact_shape_failures(
  artifacts : ArrayView[Json],
  requirement : ThinRunnerSummaryPolicyRequirement,
) -> Int {
  let mut count = 0
  for artifact in artifacts {
    if json_string_or_empty(artifact, "label") == "" ||
      json_string_or_empty(artifact, "path") == "" {
      count += 1
    }
    if requirement.require_artifacts_present &&
      !json_bool_or_default(artifact, "present", false) {
      count += 1
    }
    if json_int_or_default(artifact, "bytes", -1) < 0 {
      count += 1
    }
  }
  count
}

///|
fn count_thin_runner_provider_cli_coverage_failures(
  runner : String,
  commands : ArrayView[Json],
  artifacts : ArrayView[Json],
) -> Int {
  let command_count = count_thin_runner_command_name(
    commands,
    provider_cli_coverage_command_name(),
  )
  let artifact_count = count_thin_runner_artifact_label(
    artifacts,
    provider_cli_coverage_artifact_label(),
  )
  if runner == "run-native" {
    bool_count(command_count != 1) + bool_count(artifact_count != 1)
  } else {
    bool_count(command_count != 0) + bool_count(artifact_count != 0)
  }
}

///|
fn count_thin_runner_provider_harness_failures(
  runner : String,
  commands : ArrayView[Json],
  artifacts : ArrayView[Json],
) -> Int {
  let run_plan_command_count = count_thin_runner_command_names(
    commands,
    provider_harness_run_plan_command_names(),
  )
  let exec_command_count = count_thin_runner_command_names(
    commands,
    provider_harness_exec_command_names(),
  )
  let run_plan_artifact_count = count_thin_runner_artifact_labels(
    artifacts,
    provider_harness_run_plan_artifact_labels(),
  )
  let exec_artifact_count = count_thin_runner_artifact_labels(
    artifacts,
    provider_harness_exec_artifact_labels(),
  )
  if runner == "run-native" {
    count_thin_runner_command_name_set_failure(
      commands,
      provider_harness_run_plan_command_names(),
    ) +
    count_thin_runner_command_name_set_failure(
      commands,
      provider_harness_exec_command_names(),
    ) +
    count_thin_runner_artifact_label_set_failure(
      artifacts,
      provider_harness_run_plan_artifact_labels(),
    ) +
    count_thin_runner_artifact_label_set_failure(
      artifacts,
      provider_harness_exec_artifact_labels(),
    )
  } else {
    bool_count(run_plan_command_count != 0) +
    bool_count(exec_command_count != 0) +
    bool_count(run_plan_artifact_count != 0) +
    bool_count(exec_artifact_count != 0)
  }
}

///|
fn count_thin_runner_command_name_set_failure(
  commands : ArrayView[Json],
  names : ArrayView[String],
) -> Int {
  let mut mismatch = false
  for name in names {
    if count_thin_runner_command_name(commands, name) != 1 {
      mismatch = true
    }
  }
  bool_count(mismatch)
}

///|
fn count_thin_runner_command_name(
  commands : ArrayView[Json],
  name : String,
) -> Int {
  let mut count = 0
  for command in commands {
    if json_string_or_empty(command, "name") == name {
      count += 1
    }
  }
  count
}

///|
fn count_thin_runner_command_names(
  commands : ArrayView[Json],
  names : ArrayView[String],
) -> Int {
  let mut count = 0
  for name in names {
    count += count_thin_runner_command_name(commands, name)
  }
  count
}

///|
fn count_thin_runner_artifact_label_set_failure(
  artifacts : ArrayView[Json],
  labels : ArrayView[String],
) -> Int {
  let mut mismatch = false
  for label in labels {
    if count_thin_runner_artifact_label(artifacts, label) != 1 {
      mismatch = true
    }
  }
  bool_count(mismatch)
}

///|
fn count_thin_runner_artifact_label(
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
fn count_thin_runner_artifact_labels(
  artifacts : ArrayView[Json],
  labels : ArrayView[String],
) -> Int {
  let mut count = 0
  for label in labels {
    count += count_thin_runner_artifact_label(artifacts, label)
  }
  count
}

///|
fn count_expected_stdout_line_mismatches(
  lines : ArrayView[String],
  expected : String,
) -> Int {
  if count_exact_stdout_lines(lines, expected) == 1 {
    0
  } else {
    1
  }
}

///|
fn count_summary_path_stdout_line_mismatches(
  lines : ArrayView[String],
  out_dir : String,
  filename : String,
) -> Int {
  if out_dir == "" || filename == "" {
    return 1
  }
  if count_summary_path_stdout_lines(lines) != 1 {
    return 1
  }
  match summary_path_stdout_line(lines) {
    Some(line) =>
      if line.contains(out_dir) && line.contains(filename) {
        0
      } else {
        1
      }
    None => 1
  }
}

///|
fn count_exact_stdout_lines(
  lines : ArrayView[String],
  expected : String,
) -> Int {
  let mut count = 0
  for line in lines {
    if line == expected {
      count += 1
    }
  }
  count
}

///|
fn count_summary_path_stdout_lines(lines : ArrayView[String]) -> Int {
  let mut count = 0
  for line in lines {
    if line.contains("summary_path=") {
      count += 1
    }
  }
  count
}

///|
fn summary_path_stdout_line(lines : ArrayView[String]) -> String? {
  for line in lines {
    if line.contains("summary_path=") {
      return Some(line)
    }
  }
  None
}

///|
fn thin_runner_summary_filename(runner : String) -> String {
  match runner {
    "run-native" => "run-native-summary.json"
    "run-linux" => "run-linux-summary.json"
    "run-stm32" => "run-stm32-summary.json"
    _ => ""
  }
}

///|
fn provider_cli_coverage_command_name() -> String {
  "provider CLI coverage matrix"
}

///|
fn provider_cli_coverage_artifact_label() -> String {
  "provider CLI coverage report"
}

///|
fn provider_harness_run_plan_command_names() -> Array[String] {
  [
    "provider harness run-plan moonecat scan", "provider harness run-plan profinet scan",
  ]
}

///|
fn provider_harness_exec_command_names() -> Array[String] {
  ["provider harness exec moonecat scan", "provider harness exec profinet scan"]
}

///|
fn provider_harness_run_plan_artifact_labels() -> Array[String] {
  [
    "provider harness run-plan moonecat scan summary", "provider harness run-plan profinet scan summary",
  ]
}

///|
fn provider_harness_exec_artifact_labels() -> Array[String] {
  [
    "provider harness exec moonecat scan summary", "provider harness exec profinet scan summary",
  ]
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
fn count_thin_runner_command_stream_fact_mismatches(
  commands : ArrayView[Json],
  facts : ArrayView[ThinRunnerSummaryCommandStreamFact],
) -> Int {
  let mut count = 0
  if facts.length() != commands.length() * 2 {
    count += 1
  }
  for command in commands {
    count += count_thin_runner_command_stream_fact_mismatch(
      command, facts, "stdout",
    )
    count += count_thin_runner_command_stream_fact_mismatch(
      command, facts, "stderr",
    )
  }
  count
}

///|
fn count_thin_runner_command_stream_fact_mismatch(
  command : Json,
  facts : ArrayView[ThinRunnerSummaryCommandStreamFact],
  stream : String,
) -> Int {
  let name = json_string_or_empty(command, "name")
  if count_thin_runner_stream_facts(facts, name, stream) != 1 {
    return 1
  }
  match thin_runner_stream_fact(facts, name, stream) {
    Some(fact) =>
      count_thin_runner_command_stream_fact_field_mismatches(
        command, fact, stream,
      )
    None => 1
  }
}

///|
fn count_thin_runner_command_stream_fact_field_mismatches(
  command : Json,
  fact : ThinRunnerSummaryCommandStreamFact,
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
  if fact.command_name != json_string_or_empty(command, "name") ||
    fact.stream != stream {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(command, path_field) {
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

///|
fn count_thin_runner_stream_facts(
  facts : ArrayView[ThinRunnerSummaryCommandStreamFact],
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
fn thin_runner_stream_fact(
  facts : ArrayView[ThinRunnerSummaryCommandStreamFact],
  command_name : String,
  stream : String,
) -> ThinRunnerSummaryCommandStreamFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn count_thin_runner_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[ThinRunnerSummaryFileFact],
) -> Int {
  let mut count = 0
  if artifacts.length() != facts.length() {
    count += 1
  }
  for artifact in artifacts {
    let label = json_string_or_empty(artifact, "label")
    if count_thin_runner_artifact_facts(facts, label) != 1 {
      count += 1
    } else {
      match thin_runner_artifact_fact(facts, label) {
        Some(fact) =>
          count += count_thin_runner_artifact_file_fact_field_mismatches(
            artifact, fact,
          )
        None => count += 1
      }
    }
  }
  count
}

///|
fn count_thin_runner_artifact_file_fact_field_mismatches(
  artifact : Json,
  fact : ThinRunnerSummaryFileFact,
) -> Int {
  let mut count = 0
  if fact.label != json_string_or_empty(artifact, "label") {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(artifact, "path") {
    count += 1
  }
  if !fact.present ||
    fact.present != json_bool_or_default(artifact, "present", false) {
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
fn count_thin_runner_artifact_facts(
  facts : ArrayView[ThinRunnerSummaryFileFact],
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
fn thin_runner_artifact_fact(
  facts : ArrayView[ThinRunnerSummaryFileFact],
  label : String,
) -> ThinRunnerSummaryFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn count_live_commands(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  for command in commands {
    if json_bool_or_default(command, "may_open_nic_when_run", false) {
      count += 1
    }
  }
  count
}

///|
fn count_live_device_commands(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  for command in commands {
    if json_bool_or_default(command, "may_open_device_when_run", false) {
      count += 1
    }
  }
  count
}

///|
fn count_present_artifacts(artifacts : ArrayView[Json]) -> Int {
  let mut count = 0
  for artifact in artifacts {
    if json_bool_or_default(artifact, "present", false) {
      count += 1
    }
  }
  count
}

///|
fn is_thin_runner_id(runner : String) -> Bool {
  runner == "run-native" || runner == "run-linux" || runner == "run-stm32"
}

///|
fn is_thin_runner_profile_allowed(runner : String, profile : String) -> Bool {
  match runner {
    "run-native" =>
      profile == "readiness" ||
      profile == "target-handoff" ||
      profile == "session-handoff"
    "run-linux" => profile == "target-handoff"
    "run-stm32" => profile == "threadx-board-handoff"
    _ => false
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise ThinRunnerSummaryPolicyError {
  match json_optional_array(json, field) {
    Some(value) => value
    None => raise ThinRunnerSummaryPolicyError::MissingField(field)
  }
}

///|
fn json_optional_array(json : Json, field : String) -> Array[Json]? {
  match (field, json) {
    ("commands", { "commands": Array(value), .. }) => Some(value)
    ("artifacts", { "artifacts": Array(value), .. }) => Some(value)
    ("args", { "args": Array(value), .. }) => Some(value)
    _ => None
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise ThinRunnerSummaryPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise ThinRunnerSummaryPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise ThinRunnerSummaryPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("runner", { "runner": value, .. }) =>
      Some(decode_json_string(value, field))
    ("profile", { "profile": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("error", { "error": value, .. }) => Some(decode_json_string(value, field))
    ("script_boundary", { "script_boundary": value, .. }) =>
      Some(decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(decode_json_string(value, field))
    ("out_dir", { "out_dir": value, .. }) =>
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
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise ThinRunnerSummaryPolicyError {
  match (field, json) {
    ("adds_correctness_oracle", { "adds_correctness_oracle": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("live_evidence_claim", { "live_evidence_claim": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_nic_when_run", { "may_open_nic_when_run": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_when_run", { "may_open_device_when_run": value, .. }) =>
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
) -> Int? raise ThinRunnerSummaryPolicyError {
  match (field, json) {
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
fn json_array_length_or_default(
  json : Json,
  field : String,
  default : Int,
) -> Int {
  match json_optional_array(json, field) {
    Some(value) => value.length()
    None => default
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
) -> String raise ThinRunnerSummaryPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ThinRunnerSummaryPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise ThinRunnerSummaryPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ThinRunnerSummaryPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise ThinRunnerSummaryPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ThinRunnerSummaryPolicyError::InvalidField(field, json.stringify())
  }
}
