///|
/// MoonBit policy tests for native preflight manifests.
///
/// This package owns correctness checks that used to live in
/// `check-native-preflight-manifest.ps1`. It parses JSON text only; scripts
/// still own process execution, artifact collection, file hashes, and live I/O.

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
  require_npcap_no_live_dry_runs : Bool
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
pub fn native_preflight_default_no_live_requirement() -> NativePreflightPolicyRequirement {
  {
    require_no_live_attempt: true,
    require_live_attempt: false,
    allow_failed_commands: false,
    require_udp_loopback_smoke: true,
    require_npcap_no_live_dry_runs: true,
    require_raw_socket_no_live_dry_runs: true,
  }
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
  if requirement.require_npcap_no_live_dry_runs {
    if count_named_commands(
        commands, "npcap send dry-run without interface or allow flag",
      ) ==
      0 ||
      count_named_commands(
        commands, "npcap roundtrip dry-run without interface or allow flags",
      ) ==
      0 ||
      count_named_commands(
        commands, "npcap capture artifact dry-run without interface or allow flag",
      ) ==
      0 {
      count += 1
    }
  }
  if requirement.require_raw_socket_no_live_dry_runs &&
    count_named_commands(
      commands, "raw socket dry-run without interface or allow flags",
    ) ==
    0 {
    count += 1
  }
  count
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
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("command", { "command": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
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
    ("udp_loopback_smoke_included", { "udp_loopback_smoke_included": value, .. }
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
