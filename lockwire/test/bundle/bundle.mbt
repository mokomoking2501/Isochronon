///|
/// MoonBit policy tests for native live evidence bundle facts.
///
/// This package owns summary and stdout-marker correctness that used to live inside
/// `check-native-live-evidence-bundle.ps1`. It parses JSON text and explicit
/// stdout/file facts only; scripts still own command execution, file reads,
/// SHA256 calculation, and live device evidence.

///|
pub fn native_bundle_policy_schema() -> String {
  "lockwire.native-live-evidence-bundle.v1"
}

///|
pub(all) suberror NativeBundlePolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct NativeBundlePolicyRequirement {
  allow_failed_pipeline : Bool
  require_ready : Bool
  allow_unlisted_interface : Bool
  require_pcap_artifact_checks : Bool
  require_pcap_tshark_checks : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeBundlePolicyReport {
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
  readiness_status : String
  readiness_manifest_run_status : String
  readiness_live_attempt_permitted : Bool
  live_plan_status : String
  policy_requires_pcap_artifact_checks : Bool
  policy_requires_pcap_tshark_checks : Bool
  schema_error_count : Int
  pipeline_policy_failure_count : Int
  no_live_policy_failure_count : Int
  ready_policy_failure_count : Int
  component_status_failure_count : Int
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
pub(all) struct NativeBundleStdoutMarkerRequirement {
  require_plan_check_pass : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeBundleStdoutRecord {
  label : String
  stdout : String
} derive(Eq, Debug)

///|
pub(all) struct NativeBundleStdoutMarkerPolicyReport {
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
pub(all) struct NativeBundleArtifactFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct NativeBundleCommandStreamFact {
  command_name : String
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct NativeBundleFileFacts {
  artifact_facts : Array[NativeBundleArtifactFileFact]
  command_stream_facts : Array[NativeBundleCommandStreamFact]
  readiness_summary_schema : String
  readiness_summary_status : String
  readiness_manifest_schema : String
  readiness_manifest_run_status : String
  readiness_manifest_live_attempt_permitted : Bool
  live_plan_schema : String
  live_plan_executes_live_io : Bool
  live_plan_adapter : String
  live_plan_status : String
  live_plan_candidate_interface_count : Int
  live_plan_selected_interface_known : Bool
  plan_check_stdout_contains_pass : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeBundleFileFactPolicyReport {
  schema : String
  bundle_schema : String
  status : String
  pipeline_status : String
  command_count : Int
  artifact_count : Int
  artifact_fact_count : Int
  command_stream_fact_count : Int
  artifact_file_fact_mismatch_count : Int
  command_stream_fact_mismatch_count : Int
  readiness_summary_fact_mismatch_count : Int
  readiness_manifest_fact_mismatch_count : Int
  live_plan_fact_mismatch_count : Int
  plan_check_stdout_marker_failure_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_shell_execution : Bool
  opens_live_nic : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn native_bundle_default_requirement() -> NativeBundlePolicyRequirement {
  {
    allow_failed_pipeline: false,
    require_ready: false,
    allow_unlisted_interface: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
}

///|
pub fn native_bundle_stdout_marker_policy_schema() -> String {
  "lockwire.native-live-evidence-bundle-stdout-marker-policy.v1"
}

///|
pub fn native_bundle_file_fact_policy_schema() -> String {
  "lockwire.native-live-evidence-bundle-file-fact-policy.v1"
}

///|
pub fn native_bundle_stdout_marker_default_requirement() -> NativeBundleStdoutMarkerRequirement {
  { require_plan_check_pass: true }
}

///|
pub fn native_bundle_ready_requirement() -> NativeBundlePolicyRequirement {
  {
    allow_failed_pipeline: false,
    require_ready: true,
    allow_unlisted_interface: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
}

///|
pub fn native_bundle_stdout_marker_policy_report(
  records : ArrayView[NativeBundleStdoutRecord],
  requirement? : NativeBundleStdoutMarkerRequirement = native_bundle_stdout_marker_default_requirement(),
) -> NativeBundleStdoutMarkerPolicyReport {
  {
    schema: native_bundle_stdout_marker_policy_schema(),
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
pub fn native_bundle_file_fact_policy_report_from_json(
  text : String,
  facts : NativeBundleFileFacts,
) -> NativeBundleFileFactPolicyReport {
  native_bundle_file_fact_policy_report_from_json_unchecked(text, facts) catch {
    _ => native_bundle_file_fact_policy_error_report()
  }
}

///|
pub fn native_bundle_policy_report_from_json(
  text : String,
  requirement? : NativeBundlePolicyRequirement = native_bundle_default_requirement(),
) -> NativeBundlePolicyReport {
  native_bundle_policy_report_from_json_unchecked(text, requirement) catch {
    _ => native_bundle_policy_error_report()
  }
}

///|
fn native_bundle_policy_report_from_json_unchecked(
  text : String,
  requirement : NativeBundlePolicyRequirement,
) -> NativeBundlePolicyReport raise NativeBundlePolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativeBundlePolicyError::ParseFailed(err.to_string())
  }
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  let policy = json_required_object(parsed, "policy")
  let readiness = json_required_object(parsed, "readiness")
  let live_plan = json_required_object(parsed, "live_plan")
  let status = json_required_string(parsed, "status")
  let pipeline_status = json_required_string(parsed, "pipeline_status")
  let adapter = json_required_string(parsed, "adapter")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let selected_interface_known = json_required_bool(
    parsed, "selected_interface_known",
  )
  let candidate_interface_count = json_required_int(
    parsed, "candidate_interface_count",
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
    readiness_status: json_required_string(readiness, "status"),
    readiness_manifest_run_status: json_required_string(
      readiness, "manifest_run_status",
    ),
    readiness_live_attempt_permitted: json_required_bool(
      readiness, "live_attempt_permitted",
    ),
    live_plan_status: json_required_string(live_plan, "status"),
    policy_requires_pcap_artifact_checks,
    policy_requires_pcap_tshark_checks,
    schema_error_count: count_schema_errors(parsed),
    pipeline_policy_failure_count: count_pipeline_policy_failures(
      status, pipeline_status, requirement,
    ),
    no_live_policy_failure_count: bool_count(executes_live_io),
    ready_policy_failure_count: count_ready_policy_failures(
      parsed, policy, adapter, status, selected_interface_known, ready_to_execute_live_plan,
      candidate_interface_count, requirement,
    ),
    component_status_failure_count: count_component_status_failures(
      pipeline_status,
      status,
      json_required_string(readiness, "status"),
      json_required_string(readiness, "manifest_run_status"),
      json_required_bool(readiness, "live_attempt_permitted"),
      json_required_string(live_plan, "status"),
    ),
    command_shape_failure_count: count_command_shape_failures(
      commands, pipeline_status,
    ),
    artifact_shape_failure_count: count_artifact_shape_failures(artifacts),
    pcap_policy_failure_count: count_pcap_policy_failures(
      policy_requires_pcap_artifact_checks, policy_requires_pcap_tshark_checks, requirement,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
fn native_bundle_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : NativeBundleFileFacts,
) -> NativeBundleFileFactPolicyReport raise NativeBundlePolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativeBundlePolicyError::ParseFailed(err.to_string())
  }
  let artifacts = json_required_array(parsed, "artifacts")
  let commands = json_required_array(parsed, "commands")
  let readiness = json_required_object(parsed, "readiness")
  let live_plan = json_required_object(parsed, "live_plan")
  {
    schema: native_bundle_file_fact_policy_schema(),
    bundle_schema: json_required_string(parsed, "schema"),
    status: json_required_string(parsed, "status"),
    pipeline_status: json_required_string(parsed, "pipeline_status"),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    artifact_fact_count: facts.artifact_facts.length(),
    command_stream_fact_count: facts.command_stream_facts.length(),
    artifact_file_fact_mismatch_count: count_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    command_stream_fact_mismatch_count: count_command_stream_fact_mismatches(
      commands,
      facts.command_stream_facts,
    ),
    readiness_summary_fact_mismatch_count: count_bundle_readiness_summary_fact_mismatches(
      readiness, facts,
    ),
    readiness_manifest_fact_mismatch_count: count_bundle_readiness_manifest_fact_mismatches(
      readiness, facts,
    ),
    live_plan_fact_mismatch_count: count_bundle_live_plan_fact_mismatches(
      parsed, live_plan, facts,
    ),
    plan_check_stdout_marker_failure_count: bool_count(
      !facts.plan_check_stdout_contains_pass,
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
pub fn native_bundle_policy_error_report() -> NativeBundlePolicyReport {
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
    readiness_status: "",
    readiness_manifest_run_status: "",
    readiness_live_attempt_permitted: false,
    live_plan_status: "",
    policy_requires_pcap_artifact_checks: false,
    policy_requires_pcap_tshark_checks: false,
    schema_error_count: 0,
    pipeline_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    ready_policy_failure_count: 0,
    component_status_failure_count: 0,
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
pub fn native_bundle_file_fact_policy_error_report() -> NativeBundleFileFactPolicyReport {
  {
    schema: native_bundle_file_fact_policy_schema(),
    bundle_schema: "",
    status: "",
    pipeline_status: "",
    command_count: 0,
    artifact_count: 0,
    artifact_fact_count: 0,
    command_stream_fact_count: 0,
    artifact_file_fact_mismatch_count: 0,
    command_stream_fact_mismatch_count: 0,
    readiness_summary_fact_mismatch_count: 0,
    readiness_manifest_fact_mismatch_count: 0,
    live_plan_fact_mismatch_count: 0,
    plan_check_stdout_marker_failure_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_shell_execution: false,
    opens_live_nic: false,
    live_io_evidence: false,
  }
}

///|
pub fn NativeBundleStdoutMarkerPolicyReport::passes(
  self : NativeBundleStdoutMarkerPolicyReport,
) -> Bool {
  self.schema == native_bundle_stdout_marker_policy_schema() &&
  self.required_record_failure_count == 0 &&
  self.marker_failure_count == 0 &&
  !self.replaces_stdout_file_read &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn NativeBundleFileFactPolicyReport::passes(
  self : NativeBundleFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_bundle_file_fact_policy_schema() &&
  self.bundle_schema == native_bundle_policy_schema() &&
  self.pipeline_status == "passed" &&
  is_valid_bundle_status(self.status) &&
  self.command_count == 3 &&
  self.artifact_count == 10 &&
  self.artifact_fact_count == 10 &&
  self.command_stream_fact_count == 6 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.readiness_summary_fact_mismatch_count == 0 &&
  self.readiness_manifest_fact_mismatch_count == 0 &&
  self.live_plan_fact_mismatch_count == 0 &&
  self.plan_check_stdout_marker_failure_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_shell_execution &&
  !self.opens_live_nic &&
  !self.live_io_evidence
}

///|
pub fn NativeBundlePolicyReport::passes(
  self : NativeBundlePolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_bundle_policy_schema() &&
  is_valid_bundle_status(self.status) &&
  is_valid_pipeline_status(self.pipeline_status) &&
  (self.adapter == "npcap" || self.adapter == "raw-socket") &&
  self.schema_error_count == 0 &&
  self.pipeline_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.ready_policy_failure_count == 0 &&
  self.component_status_failure_count == 0 &&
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
  records : ArrayView[NativeBundleStdoutRecord],
  requirement : NativeBundleStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_plan_check_pass &&
    count_stdout_records_with_label(records, "live_evidence_plan_check_stdout") ==
    0 {
    count += 1
  }
  count
}

///|
fn count_stdout_marker_failures(
  records : ArrayView[NativeBundleStdoutRecord],
  requirement : NativeBundleStdoutMarkerRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_plan_check_pass {
    for record in records {
      if record.label == "live_evidence_plan_check_stdout" &&
        !record.stdout.contains("plan_check=PASS") {
        count += 1
      }
    }
  }
  count
}

///|
fn count_stdout_records_with_label(
  records : ArrayView[NativeBundleStdoutRecord],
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
fn count_schema_errors(bundle : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(bundle, "schema") != native_bundle_policy_schema() {
    count += 1
  }
  if !is_valid_bundle_status(json_string_or_empty(bundle, "status")) {
    count += 1
  }
  if !is_valid_pipeline_status(json_string_or_empty(bundle, "pipeline_status")) {
    count += 1
  }
  let adapter = json_string_or_empty(bundle, "adapter")
  if adapter != "npcap" && adapter != "raw-socket" {
    count += 1
  }
  if json_string_or_empty(bundle, "summary_path") == "" ||
    json_string_or_empty(bundle, "out_dir") == "" ||
    json_string_or_empty(bundle, "mode") == "" {
    count += 1
  }
  count
}

///|
fn count_pipeline_policy_failures(
  status : String,
  pipeline_status : String,
  requirement : NativeBundlePolicyRequirement,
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
fn count_ready_policy_failures(
  bundle : Json,
  policy : Json,
  adapter : String,
  status : String,
  selected_interface_known : Bool,
  ready_to_execute_live_plan : Bool,
  candidate_interface_count : Int,
  requirement : NativeBundlePolicyRequirement,
) -> Int {
  let mut count = 0
  let min_npcap_interface_count = json_int_or_default(
    policy, "min_npcap_interface_count", 1,
  )
  let min_raw_socket_interface_count = json_int_or_default(
    policy, "min_raw_socket_interface_count", 0,
  )
  if min_npcap_interface_count < 0 {
    count += 1
  }
  if min_raw_socket_interface_count < 0 {
    count += 1
  }
  let min_interface_count = if adapter == "raw-socket" {
    min_raw_socket_interface_count
  } else {
    min_npcap_interface_count
  }
  if candidate_interface_count < min_interface_count {
    count += 1
  }
  if requirement.require_ready && status != "ready" {
    count += 1
  }
  if status == "ready" && !selected_interface_known {
    count += 1
  }
  if status == "ready-unlisted-interface" &&
    !requirement.allow_unlisted_interface &&
    !json_bool_or_default(bundle, "allow_unlisted_interface", false) {
    count += 1
  }
  let expected_ready_to_execute = json_string_or_empty(
      bundle, "pipeline_status",
    ) ==
    "passed" &&
    status == "ready"
  if ready_to_execute_live_plan != expected_ready_to_execute {
    count += 1
  }
  count
}

///|
fn count_command_shape_failures(
  commands : ArrayView[Json],
  pipeline_status : String,
) -> Int {
  if pipeline_status != "passed" {
    return 0
  }
  let mut count = 0
  if commands.length() != 3 {
    return 1
  }
  count += count_expected_command(commands[0], "native no-live readiness gate")
  count += count_expected_command(commands[1], "native live evidence plan")
  count += count_expected_command(
    commands[2],
    "native live evidence plan checker",
  )
  count
}

///|
fn count_component_status_failures(
  pipeline_status : String,
  bundle_status : String,
  readiness_status : String,
  readiness_manifest_run_status : String,
  readiness_live_attempt_permitted : Bool,
  live_plan_status : String,
) -> Int {
  if pipeline_status != "passed" {
    return 0
  }
  let mut count = 0
  if readiness_status != "passed" {
    count += 1
  }
  if readiness_manifest_run_status != "passed" {
    count += 1
  }
  if readiness_live_attempt_permitted {
    count += 1
  }
  if live_plan_status != bundle_status {
    count += 1
  }
  count
}

///|
fn count_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[NativeBundleArtifactFileFact],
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
  fact : NativeBundleArtifactFileFact,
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
fn count_command_stream_fact_mismatches(
  commands : ArrayView[Json],
  facts : ArrayView[NativeBundleCommandStreamFact],
) -> Int {
  let mut count = 0
  for command in commands {
    let name = json_string_or_empty(command, "name")
    count += count_command_stream_fact_mismatch(command, facts, name, "stdout")
    count += count_command_stream_fact_mismatch(command, facts, name, "stderr")
  }
  count
}

///|
fn count_command_stream_fact_mismatch(
  command : Json,
  facts : ArrayView[NativeBundleCommandStreamFact],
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
fn count_bundle_readiness_summary_fact_mismatches(
  readiness : Json,
  facts : NativeBundleFileFacts,
) -> Int {
  bool_count(
    facts.readiness_summary_schema != "lockwire.native-readiness-gate.v1",
  ) +
  bool_count(facts.readiness_summary_status != "passed") +
  bool_count(
    facts.readiness_summary_status != json_string_or_empty(readiness, "status"),
  )
}

///|
fn count_bundle_readiness_manifest_fact_mismatches(
  readiness : Json,
  facts : NativeBundleFileFacts,
) -> Int {
  bool_count(
    facts.readiness_manifest_schema != "lockwire.native-live-preflight.v1",
  ) +
  bool_count(facts.readiness_manifest_run_status != "passed") +
  bool_count(facts.readiness_manifest_live_attempt_permitted) +
  bool_count(
    facts.readiness_manifest_run_status !=
    json_string_or_empty(readiness, "manifest_run_status"),
  ) +
  bool_count(
    facts.readiness_manifest_live_attempt_permitted !=
    json_bool_or_default(readiness, "live_attempt_permitted", false),
  )
}

///|
fn count_bundle_live_plan_fact_mismatches(
  bundle : Json,
  live_plan : Json,
  facts : NativeBundleFileFacts,
) -> Int {
  bool_count(facts.live_plan_schema != "lockwire.native-live-evidence-plan.v1") +
  bool_count(facts.live_plan_executes_live_io) +
  bool_count(facts.live_plan_adapter != json_string_or_empty(bundle, "adapter")) +
  bool_count(
    facts.live_plan_status != json_string_or_empty(live_plan, "status"),
  ) +
  bool_count(facts.live_plan_status != json_string_or_empty(bundle, "status")) +
  bool_count(
    facts.live_plan_candidate_interface_count !=
    json_int_or_default(bundle, "candidate_interface_count", -1),
  ) +
  bool_count(
    facts.live_plan_selected_interface_known !=
    json_bool_or_default(bundle, "selected_interface_known", false),
  )
}

///|
fn count_expected_command(command : Json, expected_name : String) -> Int {
  let mut count = 0
  if json_string_or_empty(command, "name") != expected_name {
    count += 1
  }
  if json_int_or_default(command, "exit_code", -1) != 0 {
    count += 1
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
fn count_artifact_file_fact_label(
  facts : ArrayView[NativeBundleArtifactFileFact],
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
  facts : ArrayView[NativeBundleArtifactFileFact],
  label : String,
) -> NativeBundleArtifactFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn count_command_stream_fact(
  facts : ArrayView[NativeBundleCommandStreamFact],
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
fn command_stream_fact_by_name(
  facts : ArrayView[NativeBundleCommandStreamFact],
  command_name : String,
  stream : String,
) -> NativeBundleCommandStreamFact? {
  for fact in facts {
    if fact.command_name == command_name && fact.stream == stream {
      return Some(fact)
    }
  }
  None
}

///|
fn required_artifact_labels() -> Array[String] {
  [
    "readiness_summary", "readiness_manifest", "live_evidence_plan", "live_evidence_commands",
    "readiness_gate_stdout", "readiness_gate_stderr", "live_evidence_plan_stdout",
    "live_evidence_plan_stderr", "live_evidence_plan_check_stdout", "live_evidence_plan_check_stderr",
  ]
}

///|
fn count_pcap_policy_failures(
  policy_requires_pcap_artifact_checks : Bool,
  policy_requires_pcap_tshark_checks : Bool,
  requirement : NativeBundlePolicyRequirement,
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
  count
}

///|
fn is_valid_bundle_status(status : String) -> Bool {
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
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise NativeBundlePolicyError {
  match (field, json) {
    ("policy", { "policy": Object(_) as value, .. }) => value
    ("readiness", { "readiness": Object(_) as value, .. }) => value
    ("live_plan", { "live_plan": Object(_) as value, .. }) => value
    _ => raise NativeBundlePolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise NativeBundlePolicyError {
  match (field, json) {
    ("commands", { "commands": Array(values), .. }) => values
    ("artifacts", { "artifacts": Array(values), .. }) => values
    _ => raise NativeBundlePolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise NativeBundlePolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise NativeBundlePolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise NativeBundlePolicyError {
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
    ("out_dir", { "out_dir": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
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
    ("manifest_run_status", { "manifest_run_status": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_int(
  json : Json,
  field : String,
) -> Int raise NativeBundlePolicyError {
  match json_optional_int(json, field) {
    Some(value) => value
    None => raise NativeBundlePolicyError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise NativeBundlePolicyError {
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
    ("bytes", { "bytes": value, .. }) => Some(decode_json_int(value, field))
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
) -> Bool raise NativeBundlePolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise NativeBundlePolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise NativeBundlePolicyError {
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
    ("live_attempt_permitted", { "live_attempt_permitted": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("allow_unlisted_interface", { "allow_unlisted_interface": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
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
fn decode_json_string(
  json : Json,
  field : String,
) -> String raise NativeBundlePolicyError {
  @json.from_json(json) catch {
    _ => raise NativeBundlePolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise NativeBundlePolicyError {
  @json.from_json(json) catch {
    _ => raise NativeBundlePolicyError::InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise NativeBundlePolicyError {
  @json.from_json(json) catch {
    _ => raise NativeBundlePolicyError::InvalidField(field, json.stringify())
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
