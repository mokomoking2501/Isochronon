///|
/// MoonBit policy tests for native no-live readiness gate summaries.
///
/// This package owns summary-level correctness for
/// `scripts/native-readiness-gate.ps1`. It parses JSON text only; scripts still
/// own process execution, stdout/stderr files, SHA256 calculation, and the
/// underlying native preflight manifest checks.

///|
pub fn native_readiness_gate_policy_schema() -> String {
  "lockwire.native-readiness-gate.v1"
}

///|
pub(all) suberror NativeReadinessGatePolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct NativeReadinessGatePolicyReport {
  schema : String
  status : String
  target : String
  adapter : String
  policy_count : Int
  expected_policy_count : Int
  missing_policy_count : Int
  unexpected_policy_count : Int
  runner_exit_code : Int
  checker_exit_code : Int
  schema_error_count : Int
  status_policy_failure_count : Int
  target_policy_failure_count : Int
  adapter_policy_failure_count : Int
  interface_count_policy_failure_count : Int
  command_shape_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn native_readiness_gate_policy_report_from_json(
  text : String,
) -> NativeReadinessGatePolicyReport {
  native_readiness_gate_policy_report_from_json_unchecked(text) catch {
    _ => native_readiness_gate_policy_error_report()
  }
}

///|
fn native_readiness_gate_policy_report_from_json_unchecked(
  text : String,
) -> NativeReadinessGatePolicyReport raise NativeReadinessGatePolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise NativeReadinessGatePolicyError::ParseFailed(err.to_string())
  }
  let policies = json_required_string_array(parsed, "policies")
  let runner = json_required_object(parsed, "runner")
  let checker = json_required_object(parsed, "checker")
  let status = json_required_string(parsed, "status")
  let target = json_required_string(parsed, "target")
  let adapter = json_required_string(parsed, "adapter")
  let expected = expected_readiness_policies(adapter)
  {
    schema: json_required_string(parsed, "schema"),
    status,
    target,
    adapter,
    policy_count: policies.length(),
    expected_policy_count: expected.length(),
    missing_policy_count: count_missing_policy(expected, policies),
    unexpected_policy_count: count_missing_policy(policies, expected),
    runner_exit_code: json_required_int(runner, "exit_code"),
    checker_exit_code: json_required_int(checker, "exit_code"),
    schema_error_count: count_schema_errors(parsed),
    status_policy_failure_count: count_status_policy_failures(status),
    target_policy_failure_count: count_target_policy_failures(target),
    adapter_policy_failure_count: count_adapter_policy_failures(adapter),
    interface_count_policy_failure_count: count_interface_count_failures(parsed),
    command_shape_failure_count: count_command_shape_failures(runner, checker),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn native_readiness_gate_policy_error_report() -> NativeReadinessGatePolicyReport {
  {
    schema: "",
    status: "",
    target: "",
    adapter: "",
    policy_count: 0,
    expected_policy_count: 0,
    missing_policy_count: 0,
    unexpected_policy_count: 0,
    runner_exit_code: -1,
    checker_exit_code: -1,
    schema_error_count: 0,
    status_policy_failure_count: 0,
    target_policy_failure_count: 0,
    adapter_policy_failure_count: 0,
    interface_count_policy_failure_count: 0,
    command_shape_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn NativeReadinessGatePolicyReport::passes(
  self : NativeReadinessGatePolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == native_readiness_gate_policy_schema() &&
  self.status == "passed" &&
  self.target == "native" &&
  is_valid_readiness_adapter(self.adapter) &&
  self.policy_count == self.expected_policy_count &&
  self.missing_policy_count == 0 &&
  self.unexpected_policy_count == 0 &&
  self.runner_exit_code == 0 &&
  self.checker_exit_code == 0 &&
  self.schema_error_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.target_policy_failure_count == 0 &&
  self.adapter_policy_failure_count == 0 &&
  self.interface_count_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
fn expected_readiness_policies(adapter : String) -> Array[String] {
  let policies = [
    "RequireNoLiveAttempt", "RequireEnvironmentSnapshot", "RequireUdpLoopbackSmoke",
  ]
  if readiness_adapter_uses_npcap(adapter) {
    policies.push("RequireNpcapInterfaceDiscovery")
    policies.push("RequireNpcapNoLiveDryRuns")
  }
  if readiness_adapter_uses_raw_socket(adapter) {
    policies.push("RequireRawSocketInterfaceDiscovery")
    policies.push("RequireRawSocketNoLiveDryRuns")
  }
  policies
}

///|
fn count_schema_errors(json : Json) -> Int {
  bool_count(
    json_string_or_empty(json, "schema") !=
    native_readiness_gate_policy_schema(),
  )
}

///|
fn count_status_policy_failures(status : String) -> Int {
  bool_count(status != "passed")
}

///|
fn count_target_policy_failures(target : String) -> Int {
  bool_count(target != "native")
}

///|
fn count_adapter_policy_failures(adapter : String) -> Int {
  bool_count(!is_valid_readiness_adapter(adapter))
}

///|
fn count_interface_count_failures(json : Json) -> Int {
  bool_count(json_int_or_default(json, "min_npcap_interface_count", -1) < 0) +
  bool_count(
    json_int_or_default(json, "min_raw_socket_interface_count", -1) < 0,
  )
}

///|
fn count_command_shape_failures(runner : Json, checker : Json) -> Int {
  count_command_record_failures(runner, "native no-live preflight runner") +
  count_command_record_failures(checker, "native preflight manifest checker")
}

///|
fn count_command_record_failures(command : Json, expected_name : String) -> Int {
  let exit_code = json_required_int(command, "exit_code") catch { _ => -1 }
  bool_count(json_string_or_empty(command, "name") != expected_name) +
  bool_count(exit_code != 0) +
  bool_count(json_string_or_empty(command, "stdout_path") == "") +
  bool_count(json_string_or_empty(command, "stdout_sha256") == "") +
  bool_count(json_string_or_empty(command, "stderr_path") == "") +
  bool_count(json_string_or_empty(command, "stderr_sha256") == "")
}

///|
fn readiness_adapter_uses_npcap(adapter : String) -> Bool {
  adapter == "npcap" || adapter == "auto" || adapter == "both"
}

///|
fn readiness_adapter_uses_raw_socket(adapter : String) -> Bool {
  adapter == "raw-socket" || adapter == "auto" || adapter == "both"
}

///|
fn is_valid_readiness_adapter(adapter : String) -> Bool {
  adapter == "npcap" ||
  adapter == "raw-socket" ||
  adapter == "auto" ||
  adapter == "both"
}

///|
fn count_missing_policy(
  expected : Array[String],
  actual : Array[String],
) -> Int {
  let mut count = 0
  for policy in expected {
    if !readiness_contains_string(actual, policy) {
      count += 1
    }
  }
  count
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise NativeReadinessGatePolicyError {
  match (field, json) {
    ("runner", { "runner": Object(_) as value, .. }) => value
    ("checker", { "checker": Object(_) as value, .. }) => value
    _ => raise NativeReadinessGatePolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise NativeReadinessGatePolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise NativeReadinessGatePolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise NativeReadinessGatePolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("adapter", { "adapter": value, .. }) =>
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
) -> Int raise NativeReadinessGatePolicyError {
  match json_optional_int(json, field) {
    Some(value) => value
    None => raise NativeReadinessGatePolicyError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise NativeReadinessGatePolicyError {
  match (field, json) {
    ("exit_code", { "exit_code": value, .. }) =>
      Some(decode_json_int(value, field))
    ("min_npcap_interface_count", { "min_npcap_interface_count": value, .. }) =>
      Some(decode_json_int(value, field))
    (
      "min_raw_socket_interface_count",
      { "min_raw_socket_interface_count": value, .. },
    ) => Some(decode_json_int(value, field))
    _ => None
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
fn json_string_or_empty(json : Json, field : String) -> String {
  match (json_optional_string(json, field) catch { _ => None }) {
    Some(value) => value
    None => ""
  }
}

///|
fn json_required_string_array(
  json : Json,
  field : String,
) -> Array[String] raise NativeReadinessGatePolicyError {
  match (field, json) {
    ("policies", { "policies": Array(values), .. }) =>
      decode_json_string_array(values, field)
    _ => raise NativeReadinessGatePolicyError::MissingField(field)
  }
}

///|
fn decode_json_string_array(
  values : Array[Json],
  field : String,
) -> Array[String] raise NativeReadinessGatePolicyError {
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
) -> String raise NativeReadinessGatePolicyError {
  @json.from_json(json) catch {
    _ =>
      raise NativeReadinessGatePolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise NativeReadinessGatePolicyError {
  @json.from_json(json) catch {
    _ =>
      raise NativeReadinessGatePolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn readiness_contains_string(items : ArrayView[String], item : String) -> Bool {
  for got in items {
    if got == item {
      return true
    }
  }
  false
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}
