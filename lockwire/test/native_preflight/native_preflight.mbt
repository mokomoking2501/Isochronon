///|
/// MoonBit policy tests for native preflight manifests.
///
/// This package owns correctness checks that used to live in
/// `check-native-preflight-manifest.ps1`. It parses JSON text only; scripts
/// still own process execution, artifact collection, file hashes, and live I/O.
/// File-fact reports consume runner-supplied path/bytes/SHA256 facts; they do
/// not read files or calculate hashes.

///|
pub fn native_preflight_manifest_schema() -> String {
  "lockwire.native-live-preflight.v1"
}

///|
pub(all) suberror NativePreflightPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct NativePreflightPolicyRequirement {
  require_no_live_attempt : Bool
  require_live_attempt : Bool
  allow_failed_commands : Bool
  require_udp_loopback_smoke : Bool
  require_npcap_interface_discovery : Bool
  require_npcap_no_live_dry_runs : Bool
  require_raw_socket_interface_discovery : Bool
  require_raw_socket_no_live_dry_runs : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativePreflightManifestPolicyReport {
  schema : String
  run_status : String
  target : String
  command_count : Int
  command_array_count : Int
  executed_command_count : Int
  actual_executed_command_count : Int
  passed_command_count : Int
  actual_passed_command_count : Int
  failed_command_count : Int
  actual_failed_command_count : Int
  may_open_nic_command_count : Int
  actual_may_open_nic_command_count : Int
  live_attempt_permitted : Bool
  contradictory_requirement_count : Int
  no_live_policy_failure_count : Int
  live_policy_failure_count : Int
  command_count_failure_count : Int
  command_state_failure_count : Int
  required_command_failure_count : Int
  command_shape_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativePreflightStdoutPolicyRequirement {
  require_udp_loopback_smoke : Bool
  require_npcap_interface_discovery : Bool
  min_npcap_interface_count : Int
  require_npcap_no_live_dry_runs : Bool
  require_raw_socket_interface_discovery : Bool
  min_raw_socket_interface_count : Int
  require_raw_socket_no_live_dry_runs : Bool
  require_live_evidence_fields : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativePreflightStdoutRecord {
  name : String
  args : Array[String]
  may_open_nic : Bool
  stdout : String
} derive(Eq, Debug)

///|
pub(all) struct NativePreflightStdoutTokenPolicyReport {
  schema : String
  record_count : Int
  may_open_nic_record_count : Int
  required_record_failure_count : Int
  stdout_token_failure_count : Int
  interface_count_policy_failure_count : Int
  live_evidence_policy_failure_count : Int
  replaces_stdout_file_read : Bool
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativePreflightFileFactRequirement {
  require_pcap_artifact_checks : Bool
  require_pcap_tshark_checks : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativePreflightCommandStreamFact {
  command_index : Int
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct NativePreflightFileFacts {
  command_stream_facts : Array[NativePreflightCommandStreamFact]
  pcap_tshark_oracle_reports : Array[@tshark.PcapTSharkOraclePolicyReport]
} derive(Eq, Debug)

///|
pub(all) struct NativePreflightFileFactPolicyReport {
  schema : String
  manifest_schema : String
  run_status : String
  command_count : Int
  executed_command_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  command_stream_fact_mismatch_count : Int
  pcap_artifact_check_failure_count : Int
  pcap_tshark_check_failure_count : Int
  pcap_tshark_oracle_report_count : Int
  pcap_tshark_oracle_policy_failure_count : Int
  pcap_checker_command_shape_failure_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_stdout_file_read : Bool
  replaces_file_sha256 : Bool
  replaces_shell_execution : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativePreflightEnvironmentPolicyReport {
  schema : String
  manifest_schema : String
  run_status : String
  snapshot_schema : String
  tool_command_count : Int
  git_status_line_count : Int
  actual_git_status_line_count : Int
  git_dirty : Bool
  actual_git_dirty : Bool
  required_field_failure_count : Int
  git_status_fact_mismatch_count : Int
  snapshot_error_count : Int
  tool_command_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn native_preflight_default_no_live_requirement() -> NativePreflightPolicyRequirement {
  {
    require_no_live_attempt: true,
    require_live_attempt: false,
    allow_failed_commands: false,
    require_udp_loopback_smoke: true,
    require_npcap_interface_discovery: true,
    require_npcap_no_live_dry_runs: true,
    require_raw_socket_interface_discovery: true,
    require_raw_socket_no_live_dry_runs: true,
  }
}

///|
pub fn native_preflight_stdout_token_policy_schema() -> String {
  "lockwire.native-preflight-stdout-token-policy.v1"
}

///|
pub fn native_preflight_file_fact_policy_schema() -> String {
  "lockwire.native-live-preflight-file-fact-policy.v1"
}

///|
pub fn native_preflight_environment_policy_schema() -> String {
  "lockwire.native-live-preflight-environment-policy.v1"
}

///|
pub fn native_preflight_environment_snapshot_schema() -> String {
  "lockwire.native-live-preflight.environment.v1"
}

///|
pub fn native_preflight_stdout_default_requirement() -> NativePreflightStdoutPolicyRequirement {
  {
    require_udp_loopback_smoke: true,
    require_npcap_interface_discovery: true,
    min_npcap_interface_count: 1,
    require_npcap_no_live_dry_runs: true,
    require_raw_socket_interface_discovery: true,
    min_raw_socket_interface_count: 0,
    require_raw_socket_no_live_dry_runs: true,
    require_live_evidence_fields: false,
  }
}

///|
pub fn native_preflight_file_fact_default_requirement() -> NativePreflightFileFactRequirement {
  { require_pcap_artifact_checks: true, require_pcap_tshark_checks: true }
}

///|
pub fn native_preflight_manifest_policy_report_from_json(
  text : String,
  requirement? : NativePreflightPolicyRequirement = native_preflight_default_no_live_requirement(),
) -> NativePreflightManifestPolicyReport {
  native_preflight_manifest_policy_report_from_json_unchecked(text, requirement) catch {
    _ => native_preflight_manifest_policy_error_report()
  }
}

///|
pub fn native_preflight_file_fact_policy_report_from_json(
  text : String,
  facts : NativePreflightFileFacts,
  requirement? : NativePreflightFileFactRequirement = native_preflight_file_fact_default_requirement(),
) -> NativePreflightFileFactPolicyReport {
  native_preflight_file_fact_policy_report_from_json_unchecked(
    text, facts, requirement,
  ) catch {
    _ => native_preflight_file_fact_policy_error_report()
  }
}

///|
pub fn native_preflight_environment_policy_report_from_json(
  text : String,
) -> NativePreflightEnvironmentPolicyReport {
  native_preflight_environment_policy_report_from_json_unchecked(text) catch {
    _ => native_preflight_environment_policy_error_report()
  }
}

///|
fn native_preflight_manifest_policy_report_from_json_unchecked(
  text : String,
  requirement : NativePreflightPolicyRequirement,
) -> NativePreflightManifestPolicyReport raise NativePreflightPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativePreflightPolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  let failed_count = count_commands_where(commands, fn(command) {
    json_string_or_empty(command, "status") == "failed"
  })
  let may_open_count = count_commands_where(commands, fn(command) {
    json_bool_or_default(command, "may_open_nic", false)
  })
  let live_attempt_permitted = json_required_bool(
    parsed, "live_attempt_permitted",
  )
  {
    schema: json_required_string(parsed, "schema"),
    run_status: json_required_string(parsed, "run_status"),
    target: json_required_string(parsed, "target"),
    command_count: json_required_int(parsed, "command_count"),
    command_array_count: commands.length(),
    executed_command_count: json_required_int(parsed, "executed_command_count"),
    actual_executed_command_count: count_commands_where(commands, fn(command) {
      json_bool_or_default(command, "executed", false)
    }),
    passed_command_count: json_required_int(parsed, "passed_command_count"),
    actual_passed_command_count: count_commands_where(commands, fn(command) {
      json_string_or_empty(command, "status") == "passed"
    }),
    failed_command_count: json_required_int(parsed, "failed_command_count"),
    actual_failed_command_count: failed_count,
    may_open_nic_command_count: json_required_int(
      parsed, "may_open_nic_command_count",
    ),
    actual_may_open_nic_command_count: may_open_count,
    live_attempt_permitted,
    contradictory_requirement_count: bool_count(
      requirement.require_no_live_attempt && requirement.require_live_attempt,
    ),
    no_live_policy_failure_count: count_no_live_policy_failures(
      requirement, live_attempt_permitted, may_open_count,
    ),
    live_policy_failure_count: count_live_policy_failures(
      requirement, live_attempt_permitted, may_open_count,
    ),
    command_count_failure_count: count_command_count_failures(
      parsed, commands, failed_count, may_open_count, requirement,
    ),
    command_state_failure_count: count_command_state_failures(
      commands, requirement,
    ),
    required_command_failure_count: count_required_command_failures(
      parsed, commands, requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(commands),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
fn native_preflight_environment_policy_report_from_json_unchecked(
  text : String,
) -> NativePreflightEnvironmentPolicyReport raise NativePreflightPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativePreflightPolicyError::ParseFailed(err.to_string())
  }
  let environment = json_required_object(parsed, "environment")
  let git_status_short = json_string_array_or_empty(
    environment, "git_status_short",
  )
  let snapshot_errors = json_string_array_or_empty(
    environment, "snapshot_errors",
  )
  let tool_commands = json_required_array(environment, "tool_commands")
  let git_status_line_count = json_int_or_default(
    environment, "git_status_line_count", -1,
  )
  let git_dirty = json_bool_or_default(environment, "git_dirty", false)
  {
    schema: native_preflight_environment_policy_schema(),
    manifest_schema: json_required_string(parsed, "schema"),
    run_status: json_required_string(parsed, "run_status"),
    snapshot_schema: json_string_or_empty(environment, "snapshot_schema"),
    tool_command_count: tool_commands.length(),
    git_status_line_count,
    actual_git_status_line_count: git_status_short.length(),
    git_dirty,
    actual_git_dirty: git_status_short.length() != 0,
    required_field_failure_count: count_environment_required_field_failures(
      environment,
    ),
    git_status_fact_mismatch_count: count_environment_git_status_fact_mismatches(
      environment, git_status_short,
    ),
    snapshot_error_count: snapshot_errors.length(),
    tool_command_failure_count: count_environment_tool_command_failures(
      tool_commands,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
fn native_preflight_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : NativePreflightFileFacts,
  requirement : NativePreflightFileFactRequirement,
) -> NativePreflightFileFactPolicyReport raise NativePreflightPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativePreflightPolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  {
    schema: native_preflight_file_fact_policy_schema(),
    manifest_schema: json_required_string(parsed, "schema"),
    run_status: json_required_string(parsed, "run_status"),
    command_count: commands.length(),
    executed_command_count: count_commands_where(commands, fn(command) {
      json_bool_or_default(command, "executed", false)
    }),
    expected_command_stream_fact_count: count_expected_command_stream_facts(
      commands,
    ),
    command_stream_fact_count: facts.command_stream_facts.length(),
    command_stream_fact_mismatch_count: count_preflight_command_stream_fact_mismatches(
      commands,
      facts.command_stream_facts,
    ),
    pcap_artifact_check_failure_count: count_pcap_artifact_check_failures(
      parsed, commands, requirement,
    ),
    pcap_tshark_check_failure_count: count_pcap_tshark_check_failures(
      parsed, commands, requirement,
    ),
    pcap_tshark_oracle_report_count: facts.pcap_tshark_oracle_reports.length(),
    pcap_tshark_oracle_policy_failure_count: count_pcap_tshark_oracle_policy_failures(
      facts, requirement,
    ),
    pcap_checker_command_shape_failure_count: count_pcap_checker_command_shape_failures(
      commands,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_stdout_file_read: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_preflight_stdout_token_policy_report(
  records : ArrayView[NativePreflightStdoutRecord],
  requirement? : NativePreflightStdoutPolicyRequirement = native_preflight_stdout_default_requirement(),
) -> NativePreflightStdoutTokenPolicyReport {
  let may_open_count = count_stdout_records_where(records, fn(record) {
    record.may_open_nic
  })
  {
    schema: native_preflight_stdout_token_policy_schema(),
    record_count: records.length(),
    may_open_nic_record_count: may_open_count,
    required_record_failure_count: count_stdout_required_record_failures(
      records, requirement,
    ),
    stdout_token_failure_count: count_stdout_token_failures(
      records, requirement,
    ),
    interface_count_policy_failure_count: count_stdout_interface_count_failures(
      records, requirement,
    ),
    live_evidence_policy_failure_count: count_stdout_live_evidence_failures(
      records, may_open_count, requirement,
    ),
    replaces_stdout_file_read: false,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_preflight_manifest_policy_error_report() -> NativePreflightManifestPolicyReport {
  {
    schema: "",
    run_status: "",
    target: "",
    command_count: 0,
    command_array_count: 0,
    executed_command_count: 0,
    actual_executed_command_count: 0,
    passed_command_count: 0,
    actual_passed_command_count: 0,
    failed_command_count: 0,
    actual_failed_command_count: 0,
    may_open_nic_command_count: 0,
    actual_may_open_nic_command_count: 0,
    live_attempt_permitted: false,
    contradictory_requirement_count: 0,
    no_live_policy_failure_count: 0,
    live_policy_failure_count: 0,
    command_count_failure_count: 0,
    command_state_failure_count: 0,
    required_command_failure_count: 0,
    command_shape_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_preflight_file_fact_policy_error_report() -> NativePreflightFileFactPolicyReport {
  {
    schema: native_preflight_file_fact_policy_schema(),
    manifest_schema: "",
    run_status: "",
    command_count: 0,
    executed_command_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    command_stream_fact_mismatch_count: 0,
    pcap_artifact_check_failure_count: 0,
    pcap_tshark_check_failure_count: 0,
    pcap_tshark_oracle_report_count: 0,
    pcap_tshark_oracle_policy_failure_count: 0,
    pcap_checker_command_shape_failure_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_stdout_file_read: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_preflight_environment_policy_error_report() -> NativePreflightEnvironmentPolicyReport {
  {
    schema: native_preflight_environment_policy_schema(),
    manifest_schema: "",
    run_status: "",
    snapshot_schema: "",
    tool_command_count: 0,
    git_status_line_count: 0,
    actual_git_status_line_count: 0,
    git_dirty: false,
    actual_git_dirty: false,
    required_field_failure_count: 0,
    git_status_fact_mismatch_count: 0,
    snapshot_error_count: 0,
    tool_command_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn NativePreflightStdoutTokenPolicyReport::passes(
  self : NativePreflightStdoutTokenPolicyReport,
) -> Bool {
  self.schema == native_preflight_stdout_token_policy_schema() &&
  self.required_record_failure_count == 0 &&
  self.stdout_token_failure_count == 0 &&
  self.interface_count_policy_failure_count == 0 &&
  self.live_evidence_policy_failure_count == 0 &&
  !self.replaces_stdout_file_read &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn NativePreflightEnvironmentPolicyReport::passes(
  self : NativePreflightEnvironmentPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_preflight_environment_policy_schema() &&
  self.manifest_schema == native_preflight_manifest_schema() &&
  (self.run_status == "passed" || self.run_status == "failed") &&
  self.snapshot_schema == native_preflight_environment_snapshot_schema() &&
  self.tool_command_count >= 3 &&
  self.git_status_line_count == self.actual_git_status_line_count &&
  self.git_dirty == self.actual_git_dirty &&
  self.required_field_failure_count == 0 &&
  self.git_status_fact_mismatch_count == 0 &&
  self.snapshot_error_count == 0 &&
  self.tool_command_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn NativePreflightFileFactPolicyReport::passes(
  self : NativePreflightFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_preflight_file_fact_policy_schema() &&
  self.manifest_schema == native_preflight_manifest_schema() &&
  (self.run_status == "passed" || self.run_status == "failed") &&
  self.expected_command_stream_fact_count == self.command_stream_fact_count &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.pcap_artifact_check_failure_count == 0 &&
  self.pcap_tshark_check_failure_count == 0 &&
  self.pcap_tshark_oracle_policy_failure_count == 0 &&
  self.pcap_checker_command_shape_failure_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_stdout_file_read &&
  !self.replaces_file_sha256 &&
  !self.replaces_shell_execution &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
pub fn NativePreflightManifestPolicyReport::passes(
  self : NativePreflightManifestPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_preflight_manifest_schema() &&
  (self.run_status == "passed" || self.run_status == "failed") &&
  self.command_count == self.command_array_count &&
  self.executed_command_count == self.actual_executed_command_count &&
  self.passed_command_count == self.actual_passed_command_count &&
  self.failed_command_count == self.actual_failed_command_count &&
  self.may_open_nic_command_count == self.actual_may_open_nic_command_count &&
  self.contradictory_requirement_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.live_policy_failure_count == 0 &&
  self.command_count_failure_count == 0 &&
  self.command_state_failure_count == 0 &&
  self.required_command_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
fn count_stdout_required_record_failures(
  records : ArrayView[NativePreflightStdoutRecord],
  requirement : NativePreflightStdoutPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_udp_loopback_smoke &&
    count_stdout_records_named(records, "udp loopback smoke") == 0 {
    count += 1
  }
  if requirement.require_npcap_interface_discovery &&
    count_stdout_records_named(records, "npcap interface discovery") == 0 {
    count += 1
  }
  if requirement.require_raw_socket_interface_discovery &&
    count_stdout_records_named(records, "raw socket interface discovery") == 0 {
    count += 1
  }
  if requirement.require_npcap_no_live_dry_runs {
    if count_stdout_records_named(
        records, "npcap send dry-run without interface or allow flag",
      ) ==
      0 ||
      count_stdout_records_named(
        records, "npcap roundtrip dry-run without interface or allow flags",
      ) ==
      0 ||
      count_stdout_records_named(
        records, "npcap capture artifact dry-run without interface or allow flag",
      ) ==
      0 {
      count += 1
    }
  }
  if requirement.require_raw_socket_no_live_dry_runs &&
    count_stdout_records_named(
      records, "raw socket dry-run without interface or allow flags",
    ) ==
    0 {
    count += 1
  }
  count
}

///|
fn count_stdout_token_failures(
  records : ArrayView[NativePreflightStdoutRecord],
  requirement : NativePreflightStdoutPolicyRequirement,
) -> Int {
  let mut count = 0
  for record in records {
    if requirement.require_udp_loopback_smoke &&
      record.name == "udp loopback smoke" {
      count += count_missing_tokens(record.stdout, udp_loopback_stdout_tokens())
    }
    if requirement.require_npcap_interface_discovery &&
      record.name == "npcap interface discovery" {
      count += count_missing_tokens(
        record.stdout,
        npcap_interface_discovery_stdout_tokens(),
      )
    }
    if requirement.require_raw_socket_interface_discovery &&
      record.name == "raw socket interface discovery" {
      count += count_missing_tokens(
        record.stdout,
        raw_socket_interface_discovery_stdout_tokens(),
      )
    }
    if requirement.require_npcap_no_live_dry_runs {
      count += count_missing_tokens(
        record.stdout,
        npcap_no_live_dry_run_stdout_tokens(record.name),
      )
    }
    if requirement.require_raw_socket_no_live_dry_runs &&
      record.name == "raw socket dry-run without interface or allow flags" {
      count += count_missing_tokens(
        record.stdout,
        raw_socket_no_live_dry_run_stdout_tokens(),
      )
    }
  }
  count
}

///|
fn count_stdout_interface_count_failures(
  records : ArrayView[NativePreflightStdoutRecord],
  requirement : NativePreflightStdoutPolicyRequirement,
) -> Int {
  let invalid_npcap_min = requirement.min_npcap_interface_count < 0
  let invalid_raw_socket_min = requirement.min_raw_socket_interface_count < 0
  let mut count = bool_count(invalid_npcap_min) +
    bool_count(invalid_raw_socket_min)
  if requirement.require_npcap_interface_discovery {
    for record in records {
      if !invalid_npcap_min &&
        record.name == "npcap interface discovery" &&
        parse_count_from_stdout(record.stdout, "npcap-list-ifaces") <
        requirement.min_npcap_interface_count {
        count += 1
      }
    }
  }
  if requirement.require_raw_socket_interface_discovery {
    for record in records {
      if !invalid_raw_socket_min &&
        record.name == "raw socket interface discovery" &&
        parse_count_from_stdout(record.stdout, "raw-socket-list-ifaces") <
        requirement.min_raw_socket_interface_count {
        count += 1
      }
    }
  }
  count
}

///|
fn count_stdout_live_evidence_failures(
  records : ArrayView[NativePreflightStdoutRecord],
  may_open_count : Int,
  requirement : NativePreflightStdoutPolicyRequirement,
) -> Int {
  if !requirement.require_live_evidence_fields {
    return 0
  }
  let mut count = bool_count(may_open_count == 0)
  for record in records {
    if record.may_open_nic {
      let tokens = live_evidence_stdout_tokens(record)
      if tokens.length() == 0 {
        count += 1
      } else {
        count += count_missing_tokens(record.stdout, tokens)
      }
    }
  }
  count
}

///|
fn udp_loopback_stdout_tokens() -> Array[String] {
  [
    "loopback_smoke_passed=true", "timeout_is_benign=true", "local_loopback_evidence=true",
    "live_nic_evidence=false",
  ]
}

///|
fn npcap_interface_discovery_stdout_tokens() -> Array[String] {
  [
    "runtime_available=true", "listing_supported=true", "live_capture_evidence=false",
    "label=native.npcap.interface-list",
  ]
}

///|
fn raw_socket_interface_discovery_stdout_tokens() -> Array[String] {
  [
    "surface_implemented=", "listing_supported=", "live_capture_evidence=false",
    "label=native.raw-socket.interface-list",
  ]
}

///|
fn npcap_no_live_dry_run_stdout_tokens(name : String) -> Array[String] {
  if name == "npcap send dry-run without interface or allow flag" {
    [
      "iface=<missing>", "allow_send=false", "attempted_open=false", "opened=false",
      "send_attempted=false", "live_send_evidence=false", "label=native.npcap.manual-send-smoke",
    ]
  } else if name == "npcap roundtrip dry-run without interface or allow flags" {
    [
      "iface=<missing>", "allow_send=false", "allow_capture=false", "attempted_open=false",
      "opened=false", "filter_attempted=false", "filter_configured=false", "send_attempted=false",
      "capture_attempted=false", "matched=false", "live_send_evidence=false", "live_capture_evidence=false",
      "live_roundtrip_evidence=false", "label=native.npcap.send-capture-roundtrip",
    ]
  } else if name ==
    "npcap capture artifact dry-run without interface or allow flag" {
    [
      "iface=<missing>", "allow_capture=false", "attempted_open=false", "opened=false",
      "filter_attempted=false", "filter_configured=false", "capture_attempted=false",
      "pcap_write_attempted=false", "artifact_evidence=false", "live_capture_evidence=false",
      "label=native.npcap.capture-pcap-artifact",
    ]
  } else {
    []
  }
}

///|
fn raw_socket_no_live_dry_run_stdout_tokens() -> Array[String] {
  [
    "iface=<missing>", "allow_send=false", "allow_capture=false", "attempted_open=false",
    "opened=false", "send_attempted=false", "capture_attempted=false", "matched=false",
    "live_send_evidence=false", "live_capture_evidence=false", "live_roundtrip_evidence=false",
    "label=native.raw-socket.manual-smoke",
  ]
}

///|
fn live_evidence_stdout_tokens(
  record : NativePreflightStdoutRecord,
) -> Array[String] {
  if record.name == "npcap live capture smoke" {
    ["live_capture_evidence=true"]
  } else if record.name == "npcap capture pcap artifact" {
    ["live_capture_evidence=true", "artifact_evidence=true"]
  } else if record.name == "npcap capture frame pool" {
    [
      "live_capture_evidence=true", "frame_pool_evidence=true", "live_frame_pool_evidence=true",
    ]
  } else if record.name == "npcap send smoke" {
    ["live_send_evidence=true"]
  } else if record.name == "npcap send capture roundtrip smoke" {
    [
      "live_send_evidence=true", "live_capture_evidence=true", "live_roundtrip_evidence=true",
    ]
  } else if record.name == "npcap roundtrip pcap artifact" {
    [
      "live_roundtrip_evidence=true", "artifact_evidence=true", "live_roundtrip_pcap_evidence=true",
    ]
  } else if record.name == "raw socket manual smoke" {
    raw_socket_manual_smoke_live_tokens(record.args)
  } else if record.name == "raw socket roundtrip pcap artifact" {
    [
      "live_send_evidence=true", "live_capture_evidence=true", "live_roundtrip_evidence=true",
      "artifact_evidence=true", "live_roundtrip_pcap_evidence=true",
    ]
  } else {
    []
  }
}

///|
fn raw_socket_manual_smoke_live_tokens(
  args : ArrayView[String],
) -> Array[String] {
  let tokens : Array[String] = []
  let send_allowed = args_contains(args, "--allow-send")
  let capture_allowed = args_contains(args, "--allow-capture")
  if send_allowed {
    tokens.push("live_send_evidence=true")
  }
  if capture_allowed {
    tokens.push("live_capture_evidence=true")
  }
  if send_allowed && capture_allowed {
    tokens.push("live_roundtrip_evidence=true")
  }
  tokens
}

///|
fn count_missing_tokens(stdout : String, tokens : ArrayView[String]) -> Int {
  let mut count = 0
  for token in tokens {
    if !stdout.contains(token) {
      count += 1
    }
  }
  count
}

///|
fn parse_count_from_stdout(stdout : String, command_prefix : String) -> Int {
  for raw_line in stdout.split("\n") {
    let line = raw_line.trim().to_owned()
    let mut expect_count = false
    for raw_part in line.split(" ") {
      let part = raw_part.trim().to_owned()
      if part != "" {
        if expect_count {
          if starts_with(part, "count=") {
            return @string.parse_int(part[6:]) catch { _ => -1 }
          }
          expect_count = false
        }
        if part == command_prefix {
          expect_count = true
        }
      }
    }
  }
  -1
}

///|
fn count_stdout_records_named(
  records : ArrayView[NativePreflightStdoutRecord],
  name : String,
) -> Int {
  count_stdout_records_where(records, fn(record) { record.name == name })
}

///|
fn count_stdout_records_where(
  records : ArrayView[NativePreflightStdoutRecord],
  predicate : (NativePreflightStdoutRecord) -> Bool,
) -> Int {
  let mut count = 0
  for record in records {
    if predicate(record) {
      count += 1
    }
  }
  count
}

///|
fn count_environment_required_field_failures(environment : Json) -> Int {
  bool_count(
    json_string_or_empty(environment, "snapshot_schema") !=
    native_preflight_environment_snapshot_schema(),
  ) +
  bool_count(json_string_or_empty(environment, "workspace_root") == "") +
  bool_count(json_string_or_empty(environment, "host_os") == "") +
  bool_count(json_string_or_empty(environment, "powershell_version") == "") +
  bool_count(json_string_or_empty(environment, "git_commit") == "") +
  bool_count(json_string_or_empty(environment, "git_status_sha256") == "") +
  bool_count(json_string_or_empty(environment, "moon_version") == "") +
  bool_count(
    (json_optional_bool(environment, "git_dirty") catch { _ => None }) is None,
  ) +
  bool_count(
    (json_optional_int(environment, "git_status_line_count") catch {
      _ => None
    })
    is None,
  )
}

///|
fn count_environment_git_status_fact_mismatches(
  environment : Json,
  git_status_short : ArrayView[String],
) -> Int {
  let git_status_line_count = json_int_or_default(
    environment, "git_status_line_count", -1,
  )
  let git_dirty = json_bool_or_default(environment, "git_dirty", false)
  bool_count(git_status_line_count != git_status_short.length()) +
  bool_count(git_dirty != (git_status_short.length() != 0))
}

///|
fn count_environment_tool_command_failures(
  tool_commands : ArrayView[Json],
) -> Int {
  let mut count = bool_count(tool_commands.length() < 3)
  for command in tool_commands {
    if json_string_or_empty(command, "name") == "" ||
      json_string_or_empty(command, "command") == "" {
      count += 1
    }
    match (json_optional_int(command, "exit_code") catch { _ => None }) {
      None => count += 1
      Some(code) => if code != 0 { count += 1 }
    }
  }
  count
}

///|
fn count_expected_command_stream_facts(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  for command in commands {
    if json_bool_or_default(command, "executed", false) {
      count += 2
    }
  }
  count
}

///|
fn count_preflight_command_stream_fact_mismatches(
  commands : ArrayView[Json],
  facts : ArrayView[NativePreflightCommandStreamFact],
) -> Int {
  let mut count = 0
  for command in commands {
    if json_bool_or_default(command, "executed", false) {
      count += count_preflight_command_stream_fact_mismatch(
        command, facts, "stdout",
      )
      count += count_preflight_command_stream_fact_mismatch(
        command, facts, "stderr",
      )
    }
  }
  count
}

///|
fn count_preflight_command_stream_fact_mismatch(
  command : Json,
  facts : ArrayView[NativePreflightCommandStreamFact],
  stream : String,
) -> Int {
  let index = json_int_or_default(command, "index", -1)
  let name = json_string_or_empty(command, "name")
  if count_preflight_command_stream_fact(facts, index, name, stream) != 1 {
    return 1
  }
  match preflight_command_stream_fact_by_index(facts, index, name, stream) {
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
fn count_pcap_artifact_check_failures(
  manifest : Json,
  commands : ArrayView[Json],
  requirement : NativePreflightFileFactRequirement,
) -> Int {
  if !requirement.require_pcap_artifact_checks {
    return 0
  }
  bool_count(
    !json_bool_or_default(manifest, "pcap_artifact_check_requested", false),
  ) +
  bool_count(json_string_or_empty(manifest, "pcap_artifact_checker") == "") +
  bool_count(
    count_passing_pcap_checker_commands(
      commands, "check-native-pcap-artifact.ps1",
    ) ==
    0,
  )
}

///|
fn count_pcap_tshark_check_failures(
  manifest : Json,
  commands : ArrayView[Json],
  requirement : NativePreflightFileFactRequirement,
) -> Int {
  if !requirement.require_pcap_tshark_checks {
    return 0
  }
  bool_count(
    !json_bool_or_default(manifest, "pcap_tshark_check_requested", false),
  ) +
  bool_count(json_string_or_empty(manifest, "pcap_tshark_checker") == "") +
  bool_count(
    count_passing_pcap_checker_commands(
      commands, "check-native-pcap-tshark.ps1",
    ) ==
    0,
  )
}

///|
fn count_pcap_tshark_oracle_policy_failures(
  facts : NativePreflightFileFacts,
  requirement : NativePreflightFileFactRequirement,
) -> Int {
  if !requirement.require_pcap_tshark_checks {
    return 0
  }
  let mut count = bool_count(facts.pcap_tshark_oracle_reports.length() == 0)
  for report in facts.pcap_tshark_oracle_reports {
    if !report.passes() {
      count += 1
    }
  }
  count
}

///|
fn count_pcap_checker_command_shape_failures(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  for command in commands {
    if is_pcap_checker_command(command) {
      let args = json_string_array_or_empty(command, "args")
      if json_bool_or_default(command, "may_open_nic", false) ||
        !args_contains(args, "-PcapPath") ||
        !args_contains(args, "-RequireEtherType") {
        count += 1
      }
    }
  }
  count
}

///|
fn count_passing_pcap_checker_commands(
  commands : ArrayView[Json],
  script_name : String,
) -> Int {
  count_commands_where(commands, fn(command) {
    let exit_code_is_zero = match
      (json_optional_int(command, "exit_code") catch { _ => None }) {
      Some(code) => code == 0
      None => false
    }
    json_string_or_empty(command, "command").contains(script_name) &&
    json_bool_or_default(command, "executed", false) &&
    json_string_or_empty(command, "status") == "passed" &&
    exit_code_is_zero
  })
}

///|
fn is_pcap_checker_command(command : Json) -> Bool {
  let command_text = json_string_or_empty(command, "command")
  command_text.contains("check-native-pcap-artifact.ps1") ||
  command_text.contains("check-native-pcap-tshark.ps1")
}

///|
fn count_preflight_command_stream_fact(
  facts : ArrayView[NativePreflightCommandStreamFact],
  index : Int,
  command_name : String,
  stream : String,
) -> Int {
  let mut count = 0
  for fact in facts {
    if fact.command_index == index &&
      fact.command_name == command_name &&
      fact.stream == stream {
      count += 1
    }
  }
  count
}

///|
fn preflight_command_stream_fact_by_index(
  facts : ArrayView[NativePreflightCommandStreamFact],
  index : Int,
  command_name : String,
  stream : String,
) -> NativePreflightCommandStreamFact? {
  for fact in facts {
    if fact.command_index == index &&
      fact.command_name == command_name &&
      fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn count_no_live_policy_failures(
  requirement : NativePreflightPolicyRequirement,
  live_attempt_permitted : Bool,
  may_open_count : Int,
) -> Int {
  if requirement.require_no_live_attempt &&
    (live_attempt_permitted || may_open_count != 0) {
    1
  } else {
    0
  }
}

///|
fn count_live_policy_failures(
  requirement : NativePreflightPolicyRequirement,
  live_attempt_permitted : Bool,
  may_open_count : Int,
) -> Int {
  if requirement.require_live_attempt &&
    (!live_attempt_permitted || may_open_count == 0) {
    1
  } else {
    0
  }
}

///|
fn count_command_count_failures(
  manifest : Json,
  commands : ArrayView[Json],
  failed_count : Int,
  may_open_count : Int,
  requirement : NativePreflightPolicyRequirement,
) -> Int {
  let mut count = 0
  if json_int_or_default(manifest, "command_count", -1) != commands.length() {
    count += 1
  }
  if json_int_or_default(manifest, "executed_command_count", -1) !=
    count_commands_where(commands, fn(command) {
      json_bool_or_default(command, "executed", false)
    }) {
    count += 1
  }
  if json_int_or_default(manifest, "passed_command_count", -1) !=
    count_commands_where(commands, fn(command) {
      json_string_or_empty(command, "status") == "passed"
    }) {
    count += 1
  }
  if json_int_or_default(manifest, "failed_command_count", -1) != failed_count {
    count += 1
  }
  if json_int_or_default(manifest, "may_open_nic_command_count", -1) !=
    may_open_count {
    count += 1
  }
  if !requirement.allow_failed_commands &&
    (
      json_string_or_empty(manifest, "run_status") == "failed" ||
      failed_count != 0
    ) {
    count += 1
  }
  count
}

///|
fn count_command_state_failures(
  commands : ArrayView[Json],
  requirement : NativePreflightPolicyRequirement,
) -> Int {
  let mut count = 0
  let mut expected_index = 1
  for command in commands {
    let index = json_int_or_default(command, "index", -1)
    let name = json_string_or_empty(command, "name")
    let command_text = json_string_or_empty(command, "command")
    let status = json_string_or_empty(command, "status")
    let executed = json_bool_or_default(command, "executed", false)
    let exit_code = json_optional_int(command, "exit_code") catch { _ => None }
    if index != expected_index ||
      name == "" ||
      command_text == "" ||
      json_string_array_or_empty(command, "args").length() == 0 ||
      !is_valid_command_status(status) ||
      status == "running" {
      count += 1
    }
    if executed {
      match exit_code {
        None => count += 1
        Some(code) =>
          if (status == "passed" && code != 0) ||
            (status == "failed" && code == 0) {
            count += 1
          }
      }
    } else if status != "planned" {
      count += 1
    }
    if !requirement.allow_failed_commands && status == "failed" {
      count += 1
    }
    expected_index += 1
  }
  count
}

///|
fn count_required_command_failures(
  manifest : Json,
  commands : ArrayView[Json],
  requirement : NativePreflightPolicyRequirement,
) -> Int {
  let mut count = 0
  let target = json_string_or_empty(manifest, "target")
  if requirement.require_udp_loopback_smoke {
    if target != "native" ||
      !json_bool_or_default(manifest, "udp_loopback_smoke_included", false) ||
      count_named_commands(commands, "udp loopback smoke") == 0 {
      count += 1
    }
  }
  if requirement.require_npcap_interface_discovery {
    if target != "native" {
      count += 1
    }
    count += count_required_executed_passed_command_failures(
      commands, "npcap interface discovery",
    )
  }
  if requirement.require_npcap_no_live_dry_runs {
    count += count_required_executed_passed_command_failures(
      commands, "npcap send dry-run without interface or allow flag",
    )
    count += count_required_executed_passed_command_failures(
      commands, "npcap roundtrip dry-run without interface or allow flags",
    )
    count += count_required_executed_passed_command_failures(
      commands, "npcap capture artifact dry-run without interface or allow flag",
    )
  }
  if requirement.require_raw_socket_interface_discovery {
    if target != "native" {
      count += 1
    }
    count += count_required_executed_passed_command_failures(
      commands, "raw socket interface discovery",
    )
  }
  if requirement.require_raw_socket_no_live_dry_runs {
    count += count_required_executed_passed_command_failures(
      commands, "raw socket dry-run without interface or allow flags",
    )
  }
  count
}

///|
fn count_required_executed_passed_command_failures(
  commands : ArrayView[Json],
  name : String,
) -> Int {
  let mut matched = 0
  let mut failures = 0
  for command in commands {
    if json_string_or_empty(command, "name") == name {
      matched += 1
      if !json_bool_or_default(command, "executed", false) ||
        json_string_or_empty(command, "status") != "passed" {
        failures += 1
      }
    }
  }
  if matched == 0 {
    failures + 1
  } else {
    failures
  }
}

///|
fn count_command_shape_failures(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  for command in commands {
    let name = json_string_or_empty(command, "name")
    let args = json_string_array_or_empty(command, "args")
    let may_open = json_bool_or_default(command, "may_open_nic", false)
    if name == "udp loopback smoke" {
      if may_open || !args_contains(args, "udp-loopback-smoke") {
        count += 1
      }
    } else if name == "npcap interface discovery" {
      if may_open || !args_contains(args, "npcap-list-ifaces") {
        count += 1
      }
    } else if name == "npcap send dry-run without interface or allow flag" {
      if may_open ||
        !args_contains(args, "npcap-send-smoke") ||
        args_contains(args, "--iface") ||
        args_contains(args, "--allow-send") {
        count += 1
      }
    } else if name == "npcap roundtrip dry-run without interface or allow flags" {
      if may_open ||
        !args_contains(args, "npcap-roundtrip-smoke") ||
        args_contains(args, "--iface") ||
        args_contains(args, "--allow-send") ||
        args_contains(args, "--allow-capture") {
        count += 1
      }
    } else if name ==
      "npcap capture artifact dry-run without interface or allow flag" {
      if may_open ||
        !args_contains(args, "npcap-capture-pcap") ||
        args_contains(args, "--iface") ||
        args_contains(args, "--allow-capture") {
        count += 1
      }
    } else if name == "raw socket dry-run without interface or allow flags" {
      if may_open ||
        !args_contains(args, "raw-socket-smoke") ||
        args_contains(args, "--iface") ||
        args_contains(args, "--allow-send") ||
        args_contains(args, "--allow-capture") {
        count += 1
      }
    } else if name == "raw socket interface discovery" {
      if may_open || !args_contains(args, "raw-socket-list-ifaces") {
        count += 1
      }
    }
  }
  count
}

///|
fn is_valid_command_status(status : String) -> Bool {
  status == "planned" ||
  status == "running" ||
  status == "passed" ||
  status == "failed"
}

///|
fn count_named_commands(commands : ArrayView[Json], name : String) -> Int {
  count_commands_where(commands, fn(command) {
    json_string_or_empty(command, "name") == name
  })
}

///|
fn count_commands_where(
  commands : ArrayView[Json],
  predicate : (Json) -> Bool,
) -> Int {
  let mut count = 0
  for command in commands {
    if predicate(command) {
      count += 1
    }
  }
  count
}

///|
fn args_contains(args : ArrayView[String], value : String) -> Bool {
  args.any(fn(arg) { arg == value })
}

///|
fn starts_with(value : String, prefix : String) -> Bool {
  value.length() >= prefix.length() && value[:prefix.length()] == prefix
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
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise NativePreflightPolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    ("tool_commands", { "tool_commands": Array(values), .. }) => values
    _ => raise NativePreflightPolicyError::MissingField(field)
  }
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise NativePreflightPolicyError {
  match (field, json) {
    ("environment", { "environment": value, .. }) => value
    _ => raise NativePreflightPolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise NativePreflightPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise NativePreflightPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise NativePreflightPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("run_status", { "run_status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("snapshot_schema", { "snapshot_schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(decode_json_string(value, field))
    ("host_os", { "host_os": value, .. }) =>
      Some(decode_json_string(value, field))
    ("powershell_version", { "powershell_version": value, .. }) =>
      Some(decode_json_string(value, field))
    ("git_commit", { "git_commit": value, .. }) =>
      Some(decode_json_string(value, field))
    ("git_status_sha256", { "git_status_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("moon_version", { "moon_version": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("command", { "command": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stdout_path", { "stdout_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_path", { "stderr_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stdout_sha256", { "stdout_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_sha256", { "stderr_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("pcap_artifact_checker", { "pcap_artifact_checker": value, .. }) =>
      Some(decode_json_string(value, field))
    ("pcap_tshark_checker", { "pcap_tshark_checker": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_int(
  json : Json,
  field : String,
) -> Int raise NativePreflightPolicyError {
  match json_optional_int(json, field) {
    Some(value) => value
    None => raise NativePreflightPolicyError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise NativePreflightPolicyError {
  match (field, json) {
    ("command_count", { "command_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("executed_command_count", { "executed_command_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("passed_command_count", { "passed_command_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("failed_command_count", { "failed_command_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("may_open_nic_command_count", { "may_open_nic_command_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("index", { "index": value, .. }) => Some(decode_json_int(value, field))
    ("exit_code", { "exit_code": value, .. }) =>
      Some(decode_json_int(value, field))
    ("stdout_bytes", { "stdout_bytes": value, .. }) =>
      Some(decode_json_int(value, field))
    ("stderr_bytes", { "stderr_bytes": value, .. }) =>
      Some(decode_json_int(value, field))
    ("git_status_line_count", { "git_status_line_count": value, .. }) =>
      Some(decode_json_int(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise NativePreflightPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise NativePreflightPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise NativePreflightPolicyError {
  match (field, json) {
    ("live_attempt_permitted", { "live_attempt_permitted": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("executed", { "executed": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_nic", { "may_open_nic": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("git_dirty", { "git_dirty": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("udp_loopback_smoke_included", { "udp_loopback_smoke_included": value, .. }
    ) => Some(decode_json_bool(value, field))
    (
      "pcap_artifact_check_requested",
      { "pcap_artifact_check_requested": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("pcap_tshark_check_requested", { "pcap_tshark_check_requested": value, .. }
    ) => Some(decode_json_bool(value, field))
    _ => None
  }
}

///|
fn json_optional_string_array(
  json : Json,
  field : String,
) -> Array[String]? raise NativePreflightPolicyError {
  match (field, json) {
    ("args", { "args": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    ("git_status_short", { "git_status_short": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    ("snapshot_errors", { "snapshot_errors": Array(values), .. }) =>
      Some(decode_json_string_array(values, field))
    _ => None
  }
}

///|
fn decode_json_string_array(
  values : Array[Json],
  field : String,
) -> Array[String] raise NativePreflightPolicyError {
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
) -> String raise NativePreflightPolicyError {
  @json.from_json(json) catch {
    _ => raise NativePreflightPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise NativePreflightPolicyError {
  @json.from_json(json) catch {
    _ => raise NativePreflightPolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise NativePreflightPolicyError {
  @json.from_json(json) catch {
    _ => raise NativePreflightPolicyError::InvalidField(field, json.stringify())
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
