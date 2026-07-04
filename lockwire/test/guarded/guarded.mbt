///|
/// MoonBit policy tests for guarded native live evidence run summaries.
///
/// This package owns JSON/policy and file-fact correctness that used to live inside
/// `check-native-live-evidence-guarded-run.ps1`. It does not read referenced
/// files, hash stdout/stderr, compare bundle files, or execute live I/O.

///|
pub fn native_guarded_run_policy_schema() -> String {
  "lockwire.native-live-evidence-guarded-run.v1"
}

///|
pub(all) suberror NativeGuardedRunPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct NativeGuardedRunPolicyRequirement {
  allow_refused : Bool
  allow_failed : Bool
  require_no_live_execution : Bool
  require_live_execution : Bool
  require_ready_bundle : Bool
  require_pcap_artifact_checks : Bool
  require_pcap_tshark_checks : Bool
  require_executed_live_commands : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeGuardedRunPolicyReport {
  schema : String
  status : String
  mode : String
  adapter : String
  bundle_status : String
  bundle_pipeline_status : String
  plan_status : String
  command_count : Int
  planned_command_count : Int
  refusal_reason_count : Int
  executes_live_io : Bool
  live_execution_permitted : Bool
  allow_live_execution : Bool
  selected_interface_known : Bool
  bundle_ready_to_execute_live_plan : Bool
  policy_requires_pcap_artifact_checks : Bool
  policy_requires_pcap_tshark_checks : Bool
  schema_error_count : Int
  status_policy_failure_count : Int
  live_policy_failure_count : Int
  ready_policy_failure_count : Int
  bundle_check_shape_failure_count : Int
  command_shape_failure_count : Int
  pcap_policy_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeGuardedRunBundleSummaryFileFact {
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct NativeGuardedRunCommandStreamFact {
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct NativeGuardedRunFileFacts {
  bundle_summary_fact : NativeGuardedRunBundleSummaryFileFact
  command_stream_facts : Array[NativeGuardedRunCommandStreamFact]
  bundle_schema : String
  bundle_status : String
  bundle_pipeline_status : String
  bundle_ready_to_execute_live_plan : Bool
  bundle_selected_interface : String
  bundle_adapter : String
  bundle_selected_interface_known : Bool
  bundle_policy_requires_pcap_artifact_checks : Bool
  bundle_policy_requires_pcap_tshark_checks : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeGuardedRunFileFactPolicyReport {
  schema : String
  guarded_schema : String
  status : String
  mode : String
  command_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  bundle_summary_file_fact_mismatch_count : Int
  command_stream_fact_mismatch_count : Int
  bundle_summary_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_shell_execution : Bool
  opens_live_nic : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn native_guarded_run_default_requirement() -> NativeGuardedRunPolicyRequirement {
  {
    allow_refused: false,
    allow_failed: false,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_bundle: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
    require_executed_live_commands: false,
  }
}

///|
pub fn native_guarded_run_ready_requirement() -> NativeGuardedRunPolicyRequirement {
  {
    allow_refused: false,
    allow_failed: false,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_bundle: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
    require_executed_live_commands: false,
  }
}

///|
pub fn native_guarded_run_live_requirement() -> NativeGuardedRunPolicyRequirement {
  {
    allow_refused: false,
    allow_failed: false,
    require_no_live_execution: false,
    require_live_execution: true,
    require_ready_bundle: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: true,
    require_executed_live_commands: true,
  }
}

///|
pub fn native_guarded_run_file_fact_policy_schema() -> String {
  "lockwire.native-live-evidence-guarded-run-file-fact-policy.v1"
}

///|
pub fn native_guarded_run_policy_report_from_json(
  text : String,
  requirement? : NativeGuardedRunPolicyRequirement = native_guarded_run_default_requirement(),
) -> NativeGuardedRunPolicyReport {
  native_guarded_run_policy_report_from_json_unchecked(text, requirement) catch {
    _ => native_guarded_run_policy_error_report()
  }
}

///|
pub fn native_guarded_run_file_fact_policy_report_from_json(
  text : String,
  facts : NativeGuardedRunFileFacts,
) -> NativeGuardedRunFileFactPolicyReport {
  native_guarded_run_file_fact_policy_report_from_json_unchecked(text, facts) catch {
    _ => native_guarded_run_file_fact_policy_error_report()
  }
}

///|
fn native_guarded_run_policy_report_from_json_unchecked(
  text : String,
  requirement : NativeGuardedRunPolicyRequirement,
) -> NativeGuardedRunPolicyReport raise NativeGuardedRunPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativeGuardedRunPolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  let policy = json_required_object(parsed, "policy")
  let bundle_check = json_required_object(parsed, "bundle_check")
  let status = json_required_string(parsed, "status")
  let mode = json_required_string(parsed, "mode")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let live_execution_permitted = json_required_bool(
    parsed, "live_execution_permitted",
  )
  let allow_live_execution = json_required_bool(parsed, "allow_live_execution")
  let bundle_status = json_required_string(parsed, "bundle_status")
  let bundle_pipeline_status = json_required_string(
    parsed, "bundle_pipeline_status",
  )
  let adapter = json_required_string(parsed, "adapter")
  let selected_interface_known = json_required_bool(
    parsed, "selected_interface_known",
  )
  let bundle_ready_to_execute_live_plan = json_required_bool(
    parsed, "bundle_ready_to_execute_live_plan",
  )
  let planned_command_count = json_required_int(parsed, "planned_command_count")
  let policy_requires_pcap_artifact_checks = json_required_bool(
    policy, "require_pcap_artifact_checks",
  )
  let policy_requires_pcap_tshark_checks = json_required_bool(
    policy, "require_pcap_tshark_checks",
  )
  {
    schema: json_required_string(parsed, "schema"),
    status,
    mode,
    adapter,
    bundle_status,
    bundle_pipeline_status,
    plan_status: json_required_string(parsed, "plan_status"),
    command_count: commands.length(),
    planned_command_count,
    refusal_reason_count: json_string_array_or_empty(parsed, "refusal_reasons").length(),
    executes_live_io,
    live_execution_permitted,
    allow_live_execution,
    selected_interface_known,
    bundle_ready_to_execute_live_plan,
    policy_requires_pcap_artifact_checks,
    policy_requires_pcap_tshark_checks,
    schema_error_count: count_schema_errors(parsed),
    status_policy_failure_count: count_status_policy_failures(
      status, mode, allow_live_execution, requirement,
    ),
    live_policy_failure_count: count_live_policy_failures(
      parsed, commands, executes_live_io, live_execution_permitted, mode, allow_live_execution,
      requirement,
    ),
    ready_policy_failure_count: count_ready_policy_failures(
      bundle_status, selected_interface_known, bundle_ready_to_execute_live_plan,
      requirement,
    ),
    bundle_check_shape_failure_count: count_bundle_check_shape_failures(
      bundle_check, parsed, requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(
      commands, planned_command_count, status, mode, requirement,
    ),
    pcap_policy_failure_count: count_pcap_policy_failures(
      policy_requires_pcap_artifact_checks, policy_requires_pcap_tshark_checks, bundle_check,
      commands, requirement,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
fn native_guarded_run_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : NativeGuardedRunFileFacts,
) -> NativeGuardedRunFileFactPolicyReport raise NativeGuardedRunPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativeGuardedRunPolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  let policy = json_required_object(parsed, "policy")
  let bundle_check = json_required_object(parsed, "bundle_check")
  {
    schema: native_guarded_run_file_fact_policy_schema(),
    guarded_schema: json_required_string(parsed, "schema"),
    status: json_required_string(parsed, "status"),
    mode: json_required_string(parsed, "mode"),
    command_count: commands.length(),
    expected_command_stream_fact_count: expected_command_stream_fact_count(
      bundle_check, commands,
    ),
    command_stream_fact_count: facts.command_stream_facts.length(),
    bundle_summary_file_fact_mismatch_count: count_bundle_summary_file_fact_mismatches(
      parsed,
      facts.bundle_summary_fact,
    ),
    command_stream_fact_mismatch_count: count_guarded_command_stream_fact_mismatches(
      bundle_check,
      commands,
      facts.command_stream_facts,
    ),
    bundle_summary_fact_mismatch_count: count_bundle_summary_fact_mismatches(
      parsed, policy, facts,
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
pub fn native_guarded_run_policy_error_report() -> NativeGuardedRunPolicyReport {
  {
    schema: "",
    status: "",
    mode: "",
    adapter: "",
    bundle_status: "",
    bundle_pipeline_status: "",
    plan_status: "",
    command_count: 0,
    planned_command_count: 0,
    refusal_reason_count: 0,
    executes_live_io: false,
    live_execution_permitted: false,
    allow_live_execution: false,
    selected_interface_known: false,
    bundle_ready_to_execute_live_plan: false,
    policy_requires_pcap_artifact_checks: false,
    policy_requires_pcap_tshark_checks: false,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    live_policy_failure_count: 0,
    ready_policy_failure_count: 0,
    bundle_check_shape_failure_count: 0,
    command_shape_failure_count: 0,
    pcap_policy_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_guarded_run_file_fact_policy_error_report() -> NativeGuardedRunFileFactPolicyReport {
  {
    schema: native_guarded_run_file_fact_policy_schema(),
    guarded_schema: "",
    status: "",
    mode: "",
    command_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    bundle_summary_file_fact_mismatch_count: 0,
    command_stream_fact_mismatch_count: 0,
    bundle_summary_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    opens_live_nic: false,
    live_io_evidence: false,
  }
}

///|
pub fn NativeGuardedRunPolicyReport::passes(
  self : NativeGuardedRunPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_guarded_run_policy_schema() &&
  is_valid_guarded_status(self.status) &&
  is_valid_guarded_mode(self.mode) &&
  (self.adapter == "npcap" || self.adapter == "raw-socket") &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.live_policy_failure_count == 0 &&
  self.ready_policy_failure_count == 0 &&
  self.bundle_check_shape_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.pcap_policy_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
pub fn NativeGuardedRunFileFactPolicyReport::passes(
  self : NativeGuardedRunFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_guarded_run_file_fact_policy_schema() &&
  self.guarded_schema == native_guarded_run_policy_schema() &&
  is_valid_guarded_status(self.status) &&
  is_valid_guarded_mode(self.mode) &&
  self.command_count == 2 &&
  (
    self.expected_command_stream_fact_count == 2 ||
    self.expected_command_stream_fact_count == 6
  ) &&
  self.command_stream_fact_count == self.expected_command_stream_fact_count &&
  self.bundle_summary_file_fact_mismatch_count == 0 &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.bundle_summary_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_shell_execution &&
  !self.opens_live_nic &&
  !self.live_io_evidence
}

///|
fn count_schema_errors(summary : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(summary, "schema") !=
    native_guarded_run_policy_schema() {
    count += 1
  }
  if !is_valid_guarded_status(json_string_or_empty(summary, "status")) {
    count += 1
  }
  if !is_valid_guarded_mode(json_string_or_empty(summary, "mode")) {
    count += 1
  }
  let adapter = json_string_or_empty(summary, "adapter")
  if adapter != "npcap" && adapter != "raw-socket" {
    count += 1
  }
  if json_string_or_empty(summary, "summary_path") == "" ||
    json_string_or_empty(summary, "bundle_summary_path") == "" ||
    json_string_or_empty(summary, "bundle_summary_sha256") == "" ||
    json_string_or_empty(summary, "bundle_status") == "" ||
    json_string_or_empty(summary, "bundle_pipeline_status") == "" ||
    json_string_or_empty(summary, "selected_interface") == "" ||
    json_string_or_empty(summary, "plan_path") == "" ||
    json_string_or_empty(summary, "plan_status") == "" ||
    json_string_or_empty(summary, "live_manifest_path") == "" {
    count += 1
  }
  count
}

///|
fn count_status_policy_failures(
  status : String,
  mode : String,
  allow_live_execution : Bool,
  requirement : NativeGuardedRunPolicyRequirement,
) -> Int {
  let mut count = 0
  if status == "refused" && !requirement.allow_refused {
    count += 1
  }
  if status == "failed" && !requirement.allow_failed {
    count += 1
  }
  if mode == "refused" && status != "refused" {
    count += 1
  }
  if mode == "refused" && !allow_live_execution {
    count += 1
  }
  if mode == "dry-run" && allow_live_execution {
    count += 1
  }
  count
}

///|
fn count_live_policy_failures(
  summary : Json,
  commands : ArrayView[Json],
  executes_live_io : Bool,
  live_execution_permitted : Bool,
  mode : String,
  allow_live_execution : Bool,
  requirement : NativeGuardedRunPolicyRequirement,
) -> Int {
  let mut count = 0
  if executes_live_io != live_execution_permitted {
    count += 1
  }
  if requirement.require_no_live_execution && executes_live_io {
    count += 1
  }
  if requirement.require_live_execution && !executes_live_io {
    count += 1
  }
  if mode == "live-execution" &&
    (!allow_live_execution || !live_execution_permitted) {
    count += 1
  }
  if requirement.require_live_execution &&
    json_string_or_empty(summary, "confirm_interface_name") !=
    json_string_or_empty(summary, "selected_interface") {
    count += 1
  }
  if requirement.require_live_execution &&
    !is_concrete_guarded_interface(
      json_string_or_empty(summary, "selected_interface"),
    ) {
    count += 1
  }
  if mode == "refused" &&
    json_string_array_or_empty(summary, "refusal_reasons").length() < 1 {
    count += 1
  }
  if json_string_or_empty(summary, "status") == "failed" &&
    json_string_array_or_empty(summary, "validation_errors").length() < 1 {
    count += 1
  }
  for command in commands {
    if requirement.require_no_live_execution &&
      json_bool_or_default(command, "executed", false) {
      count += 1
    }
    if command_name_is_live_runner(command) &&
      !json_bool_or_default(command, "may_open_nic_when_run", false) {
      count += 1
    }
    if command_name_is_manifest_checker(command) &&
      json_bool_or_default(command, "may_open_nic_when_run", false) {
      count += 1
    }
  }
  count
}

///|
fn count_ready_policy_failures(
  bundle_status : String,
  selected_interface_known : Bool,
  bundle_ready_to_execute_live_plan : Bool,
  requirement : NativeGuardedRunPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_ready_bundle {
    if bundle_status != "ready" {
      count += 1
    }
    if !bundle_ready_to_execute_live_plan {
      count += 1
    }
    if !selected_interface_known {
      count += 1
    }
  }
  count
}

///|
fn count_bundle_check_shape_failures(
  bundle_check : Json,
  summary : Json,
  requirement : NativeGuardedRunPolicyRequirement,
) -> Int {
  let mut count = 0
  let args = json_string_array_or_empty(bundle_check, "args")
  if json_string_or_empty(bundle_check, "name") !=
    "native live evidence bundle checker" {
    count += 1
  }
  if json_bool_or_default(bundle_check, "may_open_nic_when_run", true) {
    count += 1
  }
  if !json_bool_or_default(bundle_check, "executed", false) {
    count += 1
  }
  if !args_contains(args, "-File") ||
    get_arg_value(args, "-File") !=
    "scripts\\check-native-live-evidence-bundle.ps1" {
    count += 1
  }
  if get_arg_value(args, "-BundleSummaryPath") !=
    json_string_or_empty(summary, "bundle_summary_path") {
    count += 1
  }
  if requirement.require_ready_bundle && !args_contains(args, "-RequireReady") {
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
  planned_command_count : Int,
  status : String,
  mode : String,
  requirement : NativeGuardedRunPolicyRequirement,
) -> Int {
  let mut count = 0
  if planned_command_count != commands.length() {
    count += 1
  }
  if commands.length() != 2 {
    return count + 1
  }
  let require_executed = requirement.require_executed_live_commands ||
    requirement.require_live_execution ||
    mode == "live-execution"
  let require_success = require_executed && !requirement.allow_failed
  count += count_expected_command(
    commands[0],
    "native live preflight",
    true,
    require_executed,
    require_success,
    !require_executed,
  )
  count += count_expected_command(
    commands[1],
    "native live manifest checker",
    false,
    require_executed,
    require_success,
    !require_executed,
  )
  if status == "passed" &&
    mode == "dry-run" &&
    (
      json_bool_or_default(commands[0], "executed", false) ||
      json_bool_or_default(commands[1], "executed", false)
    ) {
    count += 1
  }
  count
}

///|
fn count_expected_command(
  command : Json,
  expected_name : String,
  expected_may_open_nic : Bool,
  require_executed : Bool,
  require_success : Bool,
  require_not_executed : Bool,
) -> Int {
  let mut count = 0
  if json_string_or_empty(command, "name") != expected_name {
    count += 1
  }
  if json_bool_or_default(command, "may_open_nic_when_run", false) !=
    expected_may_open_nic {
    count += 1
  }
  let executed = json_bool_or_default(command, "executed", false)
  if require_executed && !executed {
    count += 1
  }
  if require_not_executed && executed {
    count += 1
  }
  if require_success && json_int_or_default(command, "exit_code", -1) != 0 {
    count += 1
  }
  if !executed {
    if json_string_or_empty(command, "stdout_path") != "" ||
      json_int_or_default(command, "stdout_bytes", 0) != 0 ||
      json_string_or_empty(command, "stderr_path") != "" ||
      json_int_or_default(command, "stderr_bytes", 0) != 0 {
      count += 1
    }
  }
  count
}

///|
fn count_pcap_policy_failures(
  policy_requires_pcap_artifact_checks : Bool,
  policy_requires_pcap_tshark_checks : Bool,
  bundle_check : Json,
  commands : ArrayView[Json],
  requirement : NativeGuardedRunPolicyRequirement,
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
      json_string_array_or_empty(bundle_check, "args"),
      "-RequirePcapArtifactChecks",
    ) {
    count += 1
  }
  if requirement.require_pcap_tshark_checks &&
    !args_contains(
      json_string_array_or_empty(bundle_check, "args"),
      "-RequirePcapTSharkChecks",
    ) {
    count += 1
  }
  if requirement.require_pcap_artifact_checks ||
    requirement.require_pcap_tshark_checks {
    for command in commands {
      let args = json_string_array_or_empty(command, "args")
      if command_name_is_live_runner(command) {
        if requirement.require_pcap_artifact_checks &&
          !args_contains(args, "-CheckPcapArtifacts") {
          count += 1
        }
        if requirement.require_pcap_tshark_checks &&
          !args_contains(args, "-CheckPcapWithTShark") {
          count += 1
        }
      }
      if command_name_is_manifest_checker(command) {
        if requirement.require_pcap_artifact_checks &&
          !args_contains(args, "-RequirePcapArtifactChecks") {
          count += 1
        }
        if requirement.require_pcap_tshark_checks &&
          !args_contains(args, "-RequirePcapTSharkChecks") {
          count += 1
        }
      }
    }
  }
  count
}

///|
fn expected_command_stream_fact_count(
  bundle_check : Json,
  commands : ArrayView[Json],
) -> Int {
  let mut count = 0
  if json_bool_or_default(bundle_check, "executed", false) {
    count += 2
  }
  for command in commands {
    if json_bool_or_default(command, "executed", false) {
      count += 2
    }
  }
  count
}

///|
fn count_bundle_summary_file_fact_mismatches(
  summary : Json,
  fact : NativeGuardedRunBundleSummaryFileFact,
) -> Int {
  let mut count = 0
  if fact.path == "" ||
    fact.path != json_string_or_empty(summary, "bundle_summary_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(summary, "bundle_summary_sha256") {
    count += 1
  }
  count
}

///|
fn count_guarded_command_stream_fact_mismatches(
  bundle_check : Json,
  commands : ArrayView[Json],
  facts : ArrayView[NativeGuardedRunCommandStreamFact],
) -> Int {
  let mut count = 0
  count += count_guarded_command_stream_fact_set(bundle_check, facts)
  for command in commands {
    count += count_guarded_command_stream_fact_set(command, facts)
  }
  for fact in facts {
    if !guarded_command_stream_fact_has_known_command(
        bundle_check,
        commands,
        fact.command_name,
      ) {
      count += 1
    }
  }
  count
}

///|
fn count_guarded_command_stream_fact_set(
  command : Json,
  facts : ArrayView[NativeGuardedRunCommandStreamFact],
) -> Int {
  let name = json_string_or_empty(command, "name")
  if json_bool_or_default(command, "executed", false) {
    return count_guarded_command_stream_fact_mismatch(
        command, facts, name, "stdout",
      ) +
      count_guarded_command_stream_fact_mismatch(command, facts, name, "stderr")
  }
  count_guarded_command_stream_fact(facts, name, "stdout") +
  count_guarded_command_stream_fact(facts, name, "stderr")
}

///|
fn count_guarded_command_stream_fact_mismatch(
  command : Json,
  facts : ArrayView[NativeGuardedRunCommandStreamFact],
  command_name : String,
  stream : String,
) -> Int {
  if count_guarded_command_stream_fact(facts, command_name, stream) != 1 {
    return 1
  }
  match guarded_command_stream_fact_by_name(facts, command_name, stream) {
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
fn count_bundle_summary_fact_mismatches(
  summary : Json,
  policy : Json,
  facts : NativeGuardedRunFileFacts,
) -> Int {
  bool_count(facts.bundle_schema != "lockwire.native-live-evidence-bundle.v1") +
  bool_count(
    facts.bundle_status != json_string_or_empty(summary, "bundle_status"),
  ) +
  bool_count(
    facts.bundle_pipeline_status !=
    json_string_or_empty(summary, "bundle_pipeline_status"),
  ) +
  bool_count(
    facts.bundle_ready_to_execute_live_plan !=
    json_bool_or_default(summary, "bundle_ready_to_execute_live_plan", false),
  ) +
  bool_count(
    facts.bundle_selected_interface !=
    json_string_or_empty(summary, "selected_interface"),
  ) +
  bool_count(facts.bundle_adapter != json_string_or_empty(summary, "adapter")) +
  bool_count(
    facts.bundle_selected_interface_known !=
    json_bool_or_default(summary, "selected_interface_known", false),
  ) +
  bool_count(
    facts.bundle_policy_requires_pcap_artifact_checks !=
    json_bool_or_default(policy, "require_pcap_artifact_checks", false),
  ) +
  bool_count(
    facts.bundle_policy_requires_pcap_tshark_checks !=
    json_bool_or_default(policy, "require_pcap_tshark_checks", false),
  )
}

///|
fn guarded_command_stream_fact_has_known_command(
  bundle_check : Json,
  commands : ArrayView[Json],
  command_name : String,
) -> Bool {
  if command_name == json_string_or_empty(bundle_check, "name") {
    return true
  }
  for command in commands {
    if command_name == json_string_or_empty(command, "name") {
      return true
    }
  }
  false
}

///|
fn count_guarded_command_stream_fact(
  facts : ArrayView[NativeGuardedRunCommandStreamFact],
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
fn guarded_command_stream_fact_by_name(
  facts : ArrayView[NativeGuardedRunCommandStreamFact],
  command_name : String,
  stream : String,
) -> NativeGuardedRunCommandStreamFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn command_name_is_live_runner(command : Json) -> Bool {
  json_string_or_empty(command, "name") == "native live preflight"
}

///|
fn command_name_is_manifest_checker(command : Json) -> Bool {
  json_string_or_empty(command, "name") == "native live manifest checker"
}

///|
fn is_valid_guarded_status(status : String) -> Bool {
  status == "passed" || status == "refused" || status == "failed"
}

///|
fn is_valid_guarded_mode(mode : String) -> Bool {
  mode == "dry-run" || mode == "refused" || mode == "live-execution"
}

///|
fn is_concrete_guarded_interface(value : String) -> Bool {
  value != "" &&
  value != "<NPF_INTERFACE_NAME>" &&
  value != "<RAW_SOCKET_INTERFACE_NAME>"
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
) -> Json raise NativeGuardedRunPolicyError {
  match (field, json) {
    ("policy", { "policy": Object(_) as value, .. }) => value
    ("bundle_check", { "bundle_check": Object(_) as value, .. }) => value
    _ => raise NativeGuardedRunPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise NativeGuardedRunPolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    _ => raise NativeGuardedRunPolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise NativeGuardedRunPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise NativeGuardedRunPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise NativeGuardedRunPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("mode", { "mode": value, .. }) => Some(decode_json_string(value, field))
    ("adapter", { "adapter": value, .. }) =>
      Some(decode_json_string(value, field))
    ("bundle_status", { "bundle_status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("bundle_pipeline_status", { "bundle_pipeline_status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("plan_status", { "plan_status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("summary_path", { "summary_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("bundle_summary_path", { "bundle_summary_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("bundle_summary_sha256", { "bundle_summary_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("selected_interface", { "selected_interface": value, .. }) =>
      Some(decode_json_string(value, field))
    ("confirm_interface_name", { "confirm_interface_name": value, .. }) =>
      Some(decode_json_string(value, field))
    ("plan_path", { "plan_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("live_manifest_path", { "live_manifest_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("stdout_path", { "stdout_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_path", { "stderr_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stdout_sha256", { "stdout_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_sha256", { "stderr_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_int(
  json : Json,
  field : String,
) -> Int raise NativeGuardedRunPolicyError {
  match json_optional_int(json, field) {
    Some(value) => value
    None => raise NativeGuardedRunPolicyError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise NativeGuardedRunPolicyError {
  match (field, json) {
    ("planned_command_count", { "planned_command_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("exit_code", { "exit_code": value, .. }) =>
      Some(decode_json_int(value, field))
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
) -> Bool raise NativeGuardedRunPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise NativeGuardedRunPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise NativeGuardedRunPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("live_execution_permitted", { "live_execution_permitted": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("allow_live_execution", { "allow_live_execution": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("selected_interface_known", { "selected_interface_known": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "bundle_ready_to_execute_live_plan",
      { "bundle_ready_to_execute_live_plan": value, .. },
    ) => Some(decode_json_bool(value, field))
    (
      "require_pcap_artifact_checks",
      { "require_pcap_artifact_checks": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("require_pcap_tshark_checks", { "require_pcap_tshark_checks": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_nic_when_run", { "may_open_nic_when_run": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("executed", { "executed": value, .. }) =>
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
) -> Array[String]? raise NativeGuardedRunPolicyError {
  match (field, json) {
    ("args", { "args": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    ("refusal_reasons", { "refusal_reasons": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    ("validation_errors", { "validation_errors": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    _ => None
  }
}

///|
fn decode_json_string_array(
  values : Array[Json],
  field : String,
) -> Array[String] raise NativeGuardedRunPolicyError {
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
) -> String raise NativeGuardedRunPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise NativeGuardedRunPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise NativeGuardedRunPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise NativeGuardedRunPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise NativeGuardedRunPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise NativeGuardedRunPolicyError::InvalidField(field, json.stringify())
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
