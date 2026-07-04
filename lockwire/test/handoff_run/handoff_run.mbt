///|
/// MoonBit policy tests for native live evidence handoff runner summaries.
///
/// This package owns the summary-level correctness from
/// `scripts/run-native-live-evidence-handoff.ps1`. It parses JSON text and
/// explicit file facts only; the PowerShell wrapper still owns process
/// execution, file reads, stdout and stderr artifacts, SHA256 calculation, and
/// live NIC permission gates.

///|
pub fn native_handoff_run_policy_schema() -> String {
  "lockwire.native-live-evidence-handoff-run.v1"
}

///|
pub(all) suberror NativeHandoffRunPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct NativeHandoffRunPolicyRequirement {
  allow_refused : Bool
  allow_failed : Bool
  require_no_live_execution : Bool
  require_live_execution : Bool
  require_ready_handoff : Bool
  require_pcap_artifact_checks : Bool
  require_pcap_tshark_checks : Bool
  require_executed_live_commands : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffRunPolicyReport {
  schema : String
  status : String
  mode : String
  adapter : String
  handoff_status : String
  source_session_status : String
  bundle_status : String
  selected_interface : String
  command_count : Int
  planned_command_count : Int
  refusal_reason_count : Int
  validation_error_count : Int
  handoff_check_exit_code : Int
  executes_live_io : Bool
  live_execution_permitted : Bool
  allow_live_execution : Bool
  selected_interface_concrete : Bool
  policy_requires_pcap_artifact_checks : Bool
  policy_requires_pcap_tshark_checks : Bool
  schema_error_count : Int
  status_policy_failure_count : Int
  live_policy_failure_count : Int
  ready_policy_failure_count : Int
  handoff_check_shape_failure_count : Int
  command_shape_failure_count : Int
  pcap_policy_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffRunHandoffPlanFileFact {
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffRunCommandStreamFact {
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffRunFileFacts {
  handoff_plan_fact : NativeHandoffRunHandoffPlanFileFact
  command_stream_facts : Array[NativeHandoffRunCommandStreamFact]
  source_handoff_schema : String
  source_handoff_status : String
  source_handoff_executes_live_io : Bool
  source_handoff_adapter : String
  source_handoff_source_session_status : String
  source_handoff_bundle_status : String
  source_handoff_selected_interface : String
  source_handoff_command_count : Int
  source_handoff_policy_requires_pcap_artifact_checks : Bool
  source_handoff_policy_requires_pcap_tshark_checks : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeHandoffRunFileFactPolicyReport {
  schema : String
  runner_schema : String
  status : String
  mode : String
  command_count : Int
  planned_command_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  handoff_plan_file_fact_mismatch_count : Int
  command_stream_fact_mismatch_count : Int
  source_handoff_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_shell_execution : Bool
  opens_live_nic : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn native_handoff_run_default_requirement() -> NativeHandoffRunPolicyRequirement {
  {
    allow_refused: false,
    allow_failed: false,
    require_no_live_execution: true,
    require_live_execution: false,
    require_ready_handoff: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
    require_executed_live_commands: false,
  }
}

///|
pub fn native_handoff_run_live_requirement() -> NativeHandoffRunPolicyRequirement {
  {
    allow_refused: false,
    allow_failed: false,
    require_no_live_execution: false,
    require_live_execution: true,
    require_ready_handoff: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: true,
    require_executed_live_commands: true,
  }
}

///|
pub fn native_handoff_run_file_fact_policy_schema() -> String {
  "lockwire.native-live-evidence-handoff-run-file-fact-policy.v1"
}

///|
pub fn native_handoff_run_policy_report_from_json(
  text : String,
  requirement? : NativeHandoffRunPolicyRequirement = native_handoff_run_default_requirement(),
) -> NativeHandoffRunPolicyReport {
  native_handoff_run_policy_report_from_json_unchecked(text, requirement) catch {
    _ => native_handoff_run_policy_error_report()
  }
}

///|
pub fn native_handoff_run_file_fact_policy_report_from_json(
  text : String,
  facts : NativeHandoffRunFileFacts,
) -> NativeHandoffRunFileFactPolicyReport {
  native_handoff_run_file_fact_policy_report_from_json_unchecked(text, facts) catch {
    _ => native_handoff_run_file_fact_policy_error_report()
  }
}

///|
fn native_handoff_run_policy_report_from_json_unchecked(
  text : String,
  requirement : NativeHandoffRunPolicyRequirement,
) -> NativeHandoffRunPolicyReport raise NativeHandoffRunPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativeHandoffRunPolicyError::ParseFailed(err.to_string())
  }
  let policy = json_required_object(parsed, "policy")
  let handoff_check = json_required_object(parsed, "handoff_check")
  let commands = json_required_array(parsed, "commands")
  let status = json_required_string(parsed, "status")
  let mode = json_required_string(parsed, "mode")
  let selected_interface = json_required_string(parsed, "selected_interface")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let live_execution_permitted = json_required_bool(
    parsed, "live_execution_permitted",
  )
  let allow_live_execution = json_required_bool(parsed, "allow_live_execution")
  let policy_requires_pcap_artifact_checks = json_required_bool(
    policy, "require_pcap_artifact_checks",
  )
  let policy_requires_pcap_tshark_checks = json_required_bool(
    policy, "require_pcap_tshark_checks",
  )
  let handoff_check_exit_code = json_int_or_default(
    handoff_check, "exit_code", -1,
  )
  {
    schema: json_required_string(parsed, "schema"),
    status,
    mode,
    adapter: json_required_string(parsed, "adapter"),
    handoff_status: json_required_string(parsed, "handoff_status"),
    source_session_status: json_required_string(parsed, "source_session_status"),
    bundle_status: json_required_string(parsed, "bundle_status"),
    selected_interface,
    command_count: commands.length(),
    planned_command_count: json_required_int(parsed, "planned_command_count"),
    refusal_reason_count: json_string_array_or_empty(parsed, "refusal_reasons").length(),
    validation_error_count: json_string_array_or_empty(
      parsed, "validation_errors",
    ).length(),
    handoff_check_exit_code,
    executes_live_io,
    live_execution_permitted,
    allow_live_execution,
    selected_interface_concrete: is_concrete_interface(selected_interface),
    policy_requires_pcap_artifact_checks,
    policy_requires_pcap_tshark_checks,
    schema_error_count: count_schema_errors(parsed),
    status_policy_failure_count: count_status_policy_failures(
      status, mode, requirement,
    ),
    live_policy_failure_count: count_live_policy_failures(
      parsed, status, mode, executes_live_io, live_execution_permitted, allow_live_execution,
      selected_interface, requirement,
    ),
    ready_policy_failure_count: count_ready_policy_failures(
      parsed, selected_interface, requirement,
    ),
    handoff_check_shape_failure_count: count_handoff_check_shape_failures(
      handoff_check, status, requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(
      commands, parsed, status, mode, requirement,
    ),
    pcap_policy_failure_count: count_pcap_policy_failures(
      policy_requires_pcap_artifact_checks, policy_requires_pcap_tshark_checks, handoff_check,
      commands, requirement,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
fn native_handoff_run_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : NativeHandoffRunFileFacts,
) -> NativeHandoffRunFileFactPolicyReport raise NativeHandoffRunPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativeHandoffRunPolicyError::ParseFailed(err.to_string())
  }
  let policy = json_required_object(parsed, "policy")
  let handoff_check = json_required_object(parsed, "handoff_check")
  let commands = json_required_array(parsed, "commands")
  let status = json_required_string(parsed, "status")
  let mode = json_required_string(parsed, "mode")
  let expected_command_stream_fact_count = expected_handoff_run_stream_fact_count(
    mode,
  )
  {
    schema: native_handoff_run_file_fact_policy_schema(),
    runner_schema: json_required_string(parsed, "schema"),
    status,
    mode,
    command_count: commands.length(),
    planned_command_count: json_required_int(parsed, "planned_command_count"),
    expected_command_stream_fact_count,
    command_stream_fact_count: facts.command_stream_facts.length(),
    handoff_plan_file_fact_mismatch_count: count_handoff_plan_file_fact_mismatches(
      parsed,
      facts.handoff_plan_fact,
    ),
    command_stream_fact_mismatch_count: count_handoff_run_command_stream_fact_mismatches(
      handoff_check,
      commands,
      mode,
      facts.command_stream_facts,
    ),
    source_handoff_fact_mismatch_count: count_source_handoff_fact_mismatches(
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
pub fn native_handoff_run_policy_error_report() -> NativeHandoffRunPolicyReport {
  {
    schema: "",
    status: "",
    mode: "",
    adapter: "",
    handoff_status: "",
    source_session_status: "",
    bundle_status: "",
    selected_interface: "",
    command_count: 0,
    planned_command_count: 0,
    refusal_reason_count: 0,
    validation_error_count: 0,
    handoff_check_exit_code: -1,
    executes_live_io: false,
    live_execution_permitted: false,
    allow_live_execution: false,
    selected_interface_concrete: false,
    policy_requires_pcap_artifact_checks: false,
    policy_requires_pcap_tshark_checks: false,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    live_policy_failure_count: 0,
    ready_policy_failure_count: 0,
    handoff_check_shape_failure_count: 0,
    command_shape_failure_count: 0,
    pcap_policy_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_handoff_run_file_fact_policy_error_report() -> NativeHandoffRunFileFactPolicyReport {
  {
    schema: native_handoff_run_file_fact_policy_schema(),
    runner_schema: "",
    status: "",
    mode: "",
    command_count: 0,
    planned_command_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    handoff_plan_file_fact_mismatch_count: 0,
    command_stream_fact_mismatch_count: 0,
    source_handoff_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    opens_live_nic: false,
    live_io_evidence: false,
  }
}

///|
pub fn NativeHandoffRunPolicyReport::passes(
  self : NativeHandoffRunPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_handoff_run_policy_schema() &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.live_policy_failure_count == 0 &&
  self.ready_policy_failure_count == 0 &&
  self.handoff_check_shape_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.pcap_policy_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn NativeHandoffRunFileFactPolicyReport::passes(
  self : NativeHandoffRunFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_handoff_run_file_fact_policy_schema() &&
  self.runner_schema == native_handoff_run_policy_schema() &&
  is_valid_handoff_run_status_mode(self.status, self.mode) &&
  self.command_count == 2 &&
  self.planned_command_count == 2 &&
  (
    self.expected_command_stream_fact_count == 2 ||
    self.expected_command_stream_fact_count == 6
  ) &&
  self.command_stream_fact_count == self.expected_command_stream_fact_count &&
  self.handoff_plan_file_fact_mismatch_count == 0 &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.source_handoff_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_shell_execution &&
  !self.opens_live_nic &&
  !self.live_io_evidence
}

///|
fn expected_handoff_run_stream_fact_count(mode : String) -> Int {
  if mode == "live-execution" {
    6
  } else {
    2
  }
}

///|
fn count_handoff_plan_file_fact_mismatches(
  summary : Json,
  fact : NativeHandoffRunHandoffPlanFileFact,
) -> Int {
  let mut count = 0
  if fact.path == "" ||
    fact.path != json_string_or_empty(summary, "handoff_plan_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(summary, "handoff_plan_sha256") {
    count += 1
  }
  count
}

///|
fn count_handoff_run_command_stream_fact_mismatches(
  handoff_check : Json,
  commands : ArrayView[Json],
  mode : String,
  facts : ArrayView[NativeHandoffRunCommandStreamFact],
) -> Int {
  let mut count = count_handoff_run_command_stream_fact_set(
    handoff_check, facts,
  )
  if mode == "live-execution" {
    if commands.length() == 2 {
      count += count_handoff_run_command_stream_fact_set(commands[0], facts)
      count += count_handoff_run_command_stream_fact_set(commands[1], facts)
    } else {
      count += 1
    }
  }
  for fact in facts {
    if !handoff_run_command_stream_fact_is_expected(fact, mode) {
      count += 1
    }
  }
  count
}

///|
fn count_handoff_run_command_stream_fact_set(
  command : Json,
  facts : ArrayView[NativeHandoffRunCommandStreamFact],
) -> Int {
  let name = json_string_or_empty(command, "name")
  count_handoff_run_command_stream_fact_mismatch(command, facts, name, "stdout") +
  count_handoff_run_command_stream_fact_mismatch(command, facts, name, "stderr")
}

///|
fn count_handoff_run_command_stream_fact_mismatch(
  command : Json,
  facts : ArrayView[NativeHandoffRunCommandStreamFact],
  command_name : String,
  stream : String,
) -> Int {
  if count_handoff_run_command_stream_fact(facts, command_name, stream) != 1 {
    return 1
  }
  match handoff_run_command_stream_fact_by_name(facts, command_name, stream) {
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
fn count_source_handoff_fact_mismatches(
  summary : Json,
  policy : Json,
  facts : NativeHandoffRunFileFacts,
) -> Int {
  bool_count(
    facts.source_handoff_schema != "lockwire.native-live-evidence-handoff.v1",
  ) +
  bool_count(
    facts.source_handoff_status !=
    json_string_or_empty(summary, "handoff_status"),
  ) +
  bool_count(facts.source_handoff_executes_live_io) +
  bool_count(
    facts.source_handoff_adapter != json_string_or_empty(summary, "adapter"),
  ) +
  bool_count(
    facts.source_handoff_source_session_status !=
    json_string_or_empty(summary, "source_session_status"),
  ) +
  bool_count(
    facts.source_handoff_bundle_status !=
    json_string_or_empty(summary, "bundle_status"),
  ) +
  bool_count(
    facts.source_handoff_selected_interface !=
    json_string_or_empty(summary, "selected_interface"),
  ) +
  bool_count(
    facts.source_handoff_command_count !=
    json_int_or_default(summary, "planned_command_count", -1),
  ) +
  bool_count(
    facts.source_handoff_policy_requires_pcap_artifact_checks &&
    !json_bool_or_default(policy, "require_pcap_artifact_checks", false),
  ) +
  bool_count(
    facts.source_handoff_policy_requires_pcap_tshark_checks &&
    !json_bool_or_default(policy, "require_pcap_tshark_checks", false),
  )
}

///|
fn handoff_run_command_stream_fact_is_expected(
  fact : NativeHandoffRunCommandStreamFact,
  mode : String,
) -> Bool {
  (
    fact.command_name == "native live evidence handoff checker" &&
    (fact.stream == "stdout" || fact.stream == "stderr")
  ) ||
  (
    mode == "live-execution" &&
    (
      fact.command_name == "native guarded live execution" ||
      fact.command_name == "native live execution guarded summary checker"
    ) &&
    (fact.stream == "stdout" || fact.stream == "stderr")
  )
}

///|
fn count_handoff_run_command_stream_fact(
  facts : ArrayView[NativeHandoffRunCommandStreamFact],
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
fn handoff_run_command_stream_fact_by_name(
  facts : ArrayView[NativeHandoffRunCommandStreamFact],
  command_name : String,
  stream : String,
) -> NativeHandoffRunCommandStreamFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn is_valid_handoff_run_status_mode(status : String, mode : String) -> Bool {
  (status == "passed" && (mode == "dry-run" || mode == "live-execution")) ||
  (status == "refused" && mode == "refused") ||
  (status == "failed" && mode == "failed")
}

///|
fn count_schema_errors(summary : Json) -> Int {
  bool_count(
    json_string_or_empty(summary, "schema") !=
    native_handoff_run_policy_schema(),
  )
}

///|
fn count_status_policy_failures(
  status : String,
  mode : String,
  requirement : NativeHandoffRunPolicyRequirement,
) -> Int {
  let valid_pair = (
      status == "passed" && (mode == "dry-run" || mode == "live-execution")
    ) ||
    (status == "refused" && mode == "refused") ||
    (status == "failed" && mode == "failed")
  bool_count(!valid_pair) +
  bool_count(status == "refused" && !requirement.allow_refused) +
  bool_count(status == "failed" && !requirement.allow_failed)
}

///|
fn count_live_policy_failures(
  summary : Json,
  status : String,
  mode : String,
  executes_live_io : Bool,
  live_execution_permitted : Bool,
  allow_live_execution : Bool,
  selected_interface : String,
  requirement : NativeHandoffRunPolicyRequirement,
) -> Int {
  let confirm_interface_name = json_string_or_empty(
    summary, "confirm_interface_name",
  )
  let refusal_count = json_string_array_or_empty(summary, "refusal_reasons").length()
  let validation_count = json_string_array_or_empty(
    summary, "validation_errors",
  ).length()
  let no_live_failures = if requirement.require_no_live_execution {
    bool_count(executes_live_io) +
    bool_count(live_execution_permitted) +
    bool_count(mode == "live-execution")
  } else {
    0
  }
  let live_required_failures = if requirement.require_live_execution {
    bool_count(!executes_live_io) +
    bool_count(!live_execution_permitted) +
    bool_count(mode != "live-execution") +
    bool_count(!allow_live_execution) +
    bool_count(confirm_interface_name != selected_interface) +
    bool_count(!is_concrete_interface(selected_interface))
  } else {
    0
  }
  no_live_failures +
  live_required_failures +
  bool_count(!allow_live_execution && confirm_interface_name != "") +
  bool_count(mode == "dry-run" && allow_live_execution) +
  bool_count(mode == "dry-run" && refusal_count != 0) +
  bool_count(mode == "dry-run" && validation_count != 0) +
  bool_count(mode == "refused" && executes_live_io) +
  bool_count(mode == "refused" && live_execution_permitted) +
  bool_count(mode == "refused" && refusal_count == 0) +
  bool_count(mode == "failed" && status != "failed") +
  bool_count(mode == "failed" && validation_count == 0) +
  bool_count(mode == "live-execution" && !executes_live_io) +
  bool_count(mode == "live-execution" && !live_execution_permitted)
}

///|
fn count_ready_policy_failures(
  summary : Json,
  selected_interface : String,
  requirement : NativeHandoffRunPolicyRequirement,
) -> Int {
  if !requirement.require_ready_handoff {
    return 0
  }
  bool_count(json_string_or_empty(summary, "handoff_status") != "ready") +
  bool_count(json_string_or_empty(summary, "source_session_status") != "ready") +
  bool_count(json_string_or_empty(summary, "bundle_status") != "ready") +
  bool_count(!is_concrete_interface(selected_interface))
}

///|
fn count_handoff_check_shape_failures(
  handoff_check : Json,
  status : String,
  requirement : NativeHandoffRunPolicyRequirement,
) -> Int {
  let args = json_string_array_or_empty(handoff_check, "args")
  let exit_code = json_int_or_default(handoff_check, "exit_code", -1)
  count_command_record_base_failures(
    handoff_check, "native live evidence handoff checker",
  ) +
  bool_count(json_bool_or_default(handoff_check, "may_open_nic_when_run", true)) +
  bool_count(!json_bool_or_default(handoff_check, "executed", false)) +
  bool_count(json_string_or_empty(handoff_check, "stdout_path") == "") +
  bool_count(json_string_or_empty(handoff_check, "stdout_sha256") == "") +
  bool_count(json_string_or_empty(handoff_check, "stderr_path") == "") +
  bool_count(json_string_or_empty(handoff_check, "stderr_sha256") == "") +
  bool_count(
    !args_has_file(args, "scripts\\check-native-live-evidence-handoff-plan.ps1"),
  ) +
  bool_count(!args_contains(args, "-RequireNoLiveExecution")) +
  bool_count(!args_contains(args, "-RequireReady")) +
  bool_count(
    exit_code != 0 && !(status == "failed" && requirement.allow_failed),
  )
}

///|
fn count_command_shape_failures(
  commands : ArrayView[Json],
  summary : Json,
  status : String,
  mode : String,
  requirement : NativeHandoffRunPolicyRequirement,
) -> Int {
  let planned_command_count = json_int_or_default(
    summary, "planned_command_count", -1,
  )
  let mut failures = bool_count(planned_command_count != 2) +
    bool_count(commands.length() != planned_command_count)
  if commands.length() != 2 {
    return failures + 1
  }
  failures += count_handoff_runner_command_failures(
    commands[0],
    mode,
    requirement,
  )
  failures += count_guarded_checker_command_failures(
    commands[1],
    mode,
    requirement,
  )
  if mode != "live-execution" {
    failures += bool_count(json_bool_or_default(commands[0], "executed", true))
    failures += bool_count(json_bool_or_default(commands[1], "executed", true))
  }
  if mode == "failed" && status == "failed" && requirement.allow_failed {
    return failures
  }
  failures
}

///|
fn count_handoff_runner_command_failures(
  command : Json,
  mode : String,
  requirement : NativeHandoffRunPolicyRequirement,
) -> Int {
  let args = json_string_array_or_empty(command, "args")
  count_command_record_base_failures(command, "native guarded live execution") +
  bool_count(!json_bool_or_default(command, "may_open_nic_when_run", false)) +
  bool_count(
    !args_has_file(args, "scripts\\run-native-live-evidence-bundle.ps1"),
  ) +
  bool_count(!args_contains(args, "-AllowLiveExecution")) +
  bool_count(!args_contains(args, "-ConfirmInterfaceName")) +
  count_dangerous_arg_failures(args) +
  count_execution_record_failures(command, mode, requirement)
}

///|
fn count_guarded_checker_command_failures(
  command : Json,
  mode : String,
  requirement : NativeHandoffRunPolicyRequirement,
) -> Int {
  let args = json_string_array_or_empty(command, "args")
  count_command_record_base_failures(
    command, "native live execution guarded summary checker",
  ) +
  bool_count(json_bool_or_default(command, "may_open_nic_when_run", true)) +
  bool_count(
    !args_has_file(args, "scripts\\check-native-live-evidence-guarded-run.ps1"),
  ) +
  bool_count(!args_contains(args, "-RequireLiveExecution")) +
  bool_count(!args_contains(args, "-RequireReadyBundle")) +
  bool_count(!args_contains(args, "-RequireExecutedLiveCommands")) +
  count_dangerous_arg_failures(args) +
  count_execution_record_failures(command, mode, requirement)
}

///|
fn count_command_record_base_failures(
  command : Json,
  expected_name : String,
) -> Int {
  bool_count(json_string_or_empty(command, "name") != expected_name)
}

///|
fn count_execution_record_failures(
  command : Json,
  mode : String,
  requirement : NativeHandoffRunPolicyRequirement,
) -> Int {
  if !(mode == "live-execution" || requirement.require_executed_live_commands) {
    return 0
  }
  bool_count(!json_bool_or_default(command, "executed", false)) +
  bool_count(json_int_or_default(command, "exit_code", -1) != 0) +
  bool_count(json_string_or_empty(command, "stdout_path") == "") +
  bool_count(json_string_or_empty(command, "stdout_sha256") == "") +
  bool_count(json_string_or_empty(command, "stderr_path") == "") +
  bool_count(json_string_or_empty(command, "stderr_sha256") == "")
}

///|
fn count_pcap_policy_failures(
  require_pcap_artifact_checks : Bool,
  require_pcap_tshark_checks : Bool,
  handoff_check : Json,
  commands : ArrayView[Json],
  requirement : NativeHandoffRunPolicyRequirement,
) -> Int {
  let mut failures = bool_count(
      requirement.require_pcap_artifact_checks && !require_pcap_artifact_checks,
    ) +
    bool_count(
      requirement.require_pcap_tshark_checks && !require_pcap_tshark_checks,
    )
  if require_pcap_artifact_checks {
    failures += bool_count(
      !args_contains(
        json_string_array_or_empty(handoff_check, "args"),
        "-RequirePcapArtifactChecks",
      ),
    )
    failures += count_command_arg_presence(
      commands, "-RequirePcapArtifactChecks",
    )
  }
  if require_pcap_tshark_checks {
    failures += bool_count(
      !args_contains(
        json_string_array_or_empty(handoff_check, "args"),
        "-RequirePcapTSharkChecks",
      ),
    )
    failures += count_command_arg_presence(commands, "-RequirePcapTSharkChecks")
  }
  failures
}

///|
fn count_command_arg_presence(commands : ArrayView[Json], arg : String) -> Int {
  let mut missing = 0
  for command in commands {
    if !args_contains(json_string_array_or_empty(command, "args"), arg) {
      missing += 1
    }
  }
  missing
}

///|
fn count_dangerous_arg_failures(args : ArrayView[String]) -> Int {
  bool_count(args_contains(args, "-Command")) +
  bool_count(args_contains(args, "-EncodedCommand")) +
  bool_count(args_contains(args, "-NoExit"))
}

///|
fn args_has_file(args : ArrayView[String], expected_file : String) -> Bool {
  for index in 0..<args.length() {
    if args[index] == "-File" &&
      index + 1 < args.length() &&
      args[index + 1] == expected_file {
      return true
    }
  }
  false
}

///|
fn args_contains(args : ArrayView[String], expected : String) -> Bool {
  for arg in args {
    if arg == expected {
      return true
    }
  }
  false
}

///|
fn is_concrete_interface(value : String) -> Bool {
  value != "" &&
  value != "<NPF_INTERFACE_NAME>" &&
  value != "<RAW_SOCKET_INTERFACE_NAME>"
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
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise NativeHandoffRunPolicyError {
  match (field, json) {
    ("policy", { "policy": Object(_) as value, .. }) => value
    ("handoff_check", { "handoff_check": Object(_) as value, .. }) => value
    _ => raise NativeHandoffRunPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise NativeHandoffRunPolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    _ => raise NativeHandoffRunPolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise NativeHandoffRunPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise NativeHandoffRunPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise NativeHandoffRunPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("mode", { "mode": value, .. }) => Some(decode_json_string(value, field))
    ("adapter", { "adapter": value, .. }) =>
      Some(decode_json_string(value, field))
    ("handoff_status", { "handoff_status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("source_session_status", { "source_session_status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("bundle_status", { "bundle_status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("selected_interface", { "selected_interface": value, .. }) =>
      Some(decode_json_string(value, field))
    ("confirm_interface_name", { "confirm_interface_name": value, .. }) =>
      Some(decode_json_string(value, field))
    ("handoff_plan_path", { "handoff_plan_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("handoff_plan_sha256", { "handoff_plan_sha256": value, .. }) =>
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
    _ => None
  }
}

///|
fn json_required_int(
  json : Json,
  field : String,
) -> Int raise NativeHandoffRunPolicyError {
  match json_optional_int(json, field) {
    Some(value) => value
    None => raise NativeHandoffRunPolicyError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise NativeHandoffRunPolicyError {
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
) -> Bool raise NativeHandoffRunPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise NativeHandoffRunPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise NativeHandoffRunPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("live_execution_permitted", { "live_execution_permitted": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("allow_live_execution", { "allow_live_execution": value, .. }) =>
      Some(decode_json_bool(value, field))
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
) -> Array[String]? raise NativeHandoffRunPolicyError {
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
) -> Array[String] raise NativeHandoffRunPolicyError {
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
) -> String raise NativeHandoffRunPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise NativeHandoffRunPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise NativeHandoffRunPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise NativeHandoffRunPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise NativeHandoffRunPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise NativeHandoffRunPolicyError::InvalidField(field, json.stringify())
  }
}
