///|
/// MoonBit policy tests for STM32/ThreadX board evidence summaries.
///
/// This package owns JSON/policy correctness that used to live inside
/// `check-threadx-board-evidence-summary.ps1`. It parses JSON text only;
/// scripts still own artifact file existence, artifact SHA256 checks,
/// `summary_digest` recomputation, BSP builds, flashing, and board I/O.

///|
pub fn threadx_board_evidence_policy_schema() -> String {
  "lockwire.threadx-board-evidence-summary.v1"
}

///|
pub(all) suberror ThreadxBoardEvidencePolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct ThreadxBoardEvidencePolicyRequirement {
  require_blocked_plan : Bool
  require_complete_evidence : Bool
  require_no_live_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ThreadxBoardEvidencePolicyReport {
  schema : String
  target : String
  board_id : String
  requirement_count : Int
  declared_requirement_count : Int
  blocked_count : Int
  declared_blocked_count : Int
  present_count : Int
  declared_present_count : Int
  live_evidence_present_count : Int
  declared_live_evidence_present_count : Int
  live_evidence_present : Bool
  schema_error_count : Int
  count_field_failure_count : Int
  requirement_shape_failure_count : Int
  status_policy_failure_count : Int
  blocked_policy_failure_count : Int
  complete_policy_failure_count : Int
  no_live_policy_failure_count : Int
  artifact_shape_failure_count : Int
  parse_error_count : Int
  replaces_artifact_file_checks : Bool
  replaces_file_sha256 : Bool
  replaces_summary_digest : Bool
  compiles_threadx_bsp : Bool
  flashes_board : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn threadx_board_evidence_default_requirement() -> ThreadxBoardEvidencePolicyRequirement {
  {
    require_blocked_plan: false,
    require_complete_evidence: false,
    require_no_live_evidence: true,
  }
}

///|
pub fn threadx_board_evidence_blocked_requirement() -> ThreadxBoardEvidencePolicyRequirement {
  {
    require_blocked_plan: true,
    require_complete_evidence: false,
    require_no_live_evidence: true,
  }
}

///|
pub fn threadx_board_evidence_complete_requirement() -> ThreadxBoardEvidencePolicyRequirement {
  {
    require_blocked_plan: false,
    require_complete_evidence: true,
    require_no_live_evidence: false,
  }
}

///|
pub fn threadx_board_evidence_policy_report_from_json(
  text : String,
  requirement? : ThreadxBoardEvidencePolicyRequirement = threadx_board_evidence_default_requirement(),
) -> ThreadxBoardEvidencePolicyReport {
  threadx_board_evidence_policy_report_from_json_unchecked(text, requirement) catch {
    _ => threadx_board_evidence_policy_error_report()
  }
}

///|
fn threadx_board_evidence_policy_report_from_json_unchecked(
  text : String,
  requirement : ThreadxBoardEvidencePolicyRequirement,
) -> ThreadxBoardEvidencePolicyReport raise ThreadxBoardEvidencePolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise ParseFailed(err.to_string())
  }
  let requirements = json_required_array(parsed, "requirements")
  let schema = json_required_string(parsed, "schema")
  let target = json_required_string(parsed, "target")
  let board_id = json_required_string(parsed, "board_id")
  let live_evidence_present = json_required_bool(
    parsed, "live_evidence_present",
  )
  let blocked_count = count_requirements_with_status(requirements, "blocked")
  let present_count = count_requirements_with_status(requirements, "present")
  let live_evidence_present_count = count_live_requirements(requirements)
  {
    schema,
    target,
    board_id,
    requirement_count: requirements.length(),
    declared_requirement_count: json_int_or_default(
      parsed, "requirement_count", -1,
    ),
    blocked_count,
    declared_blocked_count: json_int_or_default(parsed, "blocked_count", -1),
    present_count,
    declared_present_count: json_int_or_default(parsed, "present_count", -1),
    live_evidence_present_count,
    declared_live_evidence_present_count: json_int_or_default(
      parsed, "live_evidence_present_count", -1,
    ),
    live_evidence_present,
    schema_error_count: count_schema_errors(parsed),
    count_field_failure_count: count_field_failures(
      parsed, requirements, blocked_count, present_count, live_evidence_present_count,
    ),
    requirement_shape_failure_count: count_requirement_shape_failures(
      requirements,
    ),
    status_policy_failure_count: count_status_policy_failures(requirements),
    blocked_policy_failure_count: count_blocked_policy_failures(
      requirements, requirement,
    ),
    complete_policy_failure_count: count_complete_policy_failures(
      requirements, live_evidence_present, requirement,
    ),
    no_live_policy_failure_count: count_no_live_policy_failures(
      requirements, live_evidence_present, requirement,
    ),
    artifact_shape_failure_count: count_artifact_shape_failures(requirements),
    parse_error_count: 0,
    replaces_artifact_file_checks: false,
    replaces_file_sha256: false,
    replaces_summary_digest: false,
    compiles_threadx_bsp: false,
    flashes_board: false,
    live_io_evidence: false,
  }
}

///|
pub fn threadx_board_evidence_policy_error_report() -> ThreadxBoardEvidencePolicyReport {
  {
    schema: "",
    target: "",
    board_id: "",
    requirement_count: 0,
    declared_requirement_count: 0,
    blocked_count: 0,
    declared_blocked_count: 0,
    present_count: 0,
    declared_present_count: 0,
    live_evidence_present_count: 0,
    declared_live_evidence_present_count: 0,
    live_evidence_present: false,
    schema_error_count: 0,
    count_field_failure_count: 0,
    requirement_shape_failure_count: 0,
    status_policy_failure_count: 0,
    blocked_policy_failure_count: 0,
    complete_policy_failure_count: 0,
    no_live_policy_failure_count: 0,
    artifact_shape_failure_count: 0,
    parse_error_count: 1,
    replaces_artifact_file_checks: false,
    replaces_file_sha256: false,
    replaces_summary_digest: false,
    compiles_threadx_bsp: false,
    flashes_board: false,
    live_io_evidence: false,
  }
}

///|
pub fn ThreadxBoardEvidencePolicyReport::passes(
  self : ThreadxBoardEvidencePolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == threadx_board_evidence_policy_schema() &&
  self.target == "stm32-threadx" &&
  self.board_id != "" &&
  self.schema_error_count == 0 &&
  self.count_field_failure_count == 0 &&
  self.requirement_shape_failure_count == 0 &&
  self.status_policy_failure_count == 0 &&
  self.blocked_policy_failure_count == 0 &&
  self.complete_policy_failure_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  !self.replaces_artifact_file_checks &&
  !self.replaces_file_sha256 &&
  !self.replaces_summary_digest &&
  !self.compiles_threadx_bsp &&
  !self.flashes_board &&
  !self.live_io_evidence
}

///|
fn count_schema_errors(summary : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(summary, "schema") !=
    threadx_board_evidence_policy_schema() {
    count += 1
  }
  if json_string_or_empty(summary, "target") != "stm32-threadx" {
    count += 1
  }
  if json_string_or_empty(summary, "board_id") == "" {
    count += 1
  }
  if !json_has_bool(summary, "live_evidence_present") {
    count += 1
  }
  count
}

///|
fn count_field_failures(
  summary : Json,
  requirements : ArrayView[Json],
  blocked_count : Int,
  present_count : Int,
  live_evidence_present_count : Int,
) -> Int {
  let expected_count = @hal.threadx_evidence_requirements().length()
  let mut count = 0
  if requirements.length() != expected_count {
    count += 1
  }
  if json_has_int(summary, "requirement_count") &&
    json_int_or_default(summary, "requirement_count", -1) != expected_count {
    count += 1
  }
  if json_has_int(summary, "blocked_count") &&
    json_int_or_default(summary, "blocked_count", -1) != blocked_count {
    count += 1
  }
  if json_has_int(summary, "present_count") &&
    json_int_or_default(summary, "present_count", -1) != present_count {
    count += 1
  }
  if json_has_int(summary, "live_evidence_present_count") &&
    json_int_or_default(summary, "live_evidence_present_count", -1) !=
    live_evidence_present_count {
    count += 1
  }
  count
}

///|
fn count_requirement_shape_failures(requirements : ArrayView[Json]) -> Int {
  let mut count = 0
  let expected = @hal.threadx_evidence_requirements()
  for expected_item in expected {
    let matches = count_requirement_id(requirements, expected_item.id)
    if matches != 1 {
      count += 1
    }
    for item in requirements {
      if json_string_or_empty(item, "id") == expected_item.id {
        count += count_requirement_match_failures(item, expected_item)
      }
    }
  }
  for item in requirements {
    if !expected_requirement_id(json_string_or_empty(item, "id")) {
      count += 1
    }
  }
  count
}

///|
fn count_requirement_match_failures(
  item : Json,
  expected : @hal.ThreadxEvidenceRequirement,
) -> Int {
  let mut count = 0
  if json_string_or_empty(item, "kind") != expected.kind.label() {
    count += 1
  }
  if json_string_or_empty(item, "hook_id") != expected.hook_id {
    count += 1
  }
  if json_string_or_empty(item, "artifact_slot") != expected.artifact_slot {
    count += 1
  }
  if json_string_or_empty(item, "checker_id") != expected.checker_id {
    count += 1
  }
  if !json_bool_or_default(item, "requires_board", false) {
    count += 1
  }
  if json_bool_or_default(item, "requires_threadx_build", false) !=
    expected.requires_threadx_build {
    count += 1
  }
  if json_bool_or_default(item, "requires_external_oracle", false) !=
    expected.requires_external_oracle {
    count += 1
  }
  if !json_has_bool(item, "live_evidence_present") {
    count += 1
  }
  count
}

///|
fn count_status_policy_failures(requirements : ArrayView[Json]) -> Int {
  let mut count = 0
  for item in requirements {
    if !valid_requirement_status(json_string_or_empty(item, "status")) {
      count += 1
    }
  }
  count
}

///|
fn count_blocked_policy_failures(
  requirements : ArrayView[Json],
  policy : ThreadxBoardEvidencePolicyRequirement,
) -> Int {
  let mut count = 0
  for item in requirements {
    let status = json_string_or_empty(item, "status")
    if status == "blocked" && json_string_or_empty(item, "blocked_reason") == "" {
      count += 1
    }
    if policy.require_blocked_plan && status != "blocked" {
      count += 1
    }
  }
  count
}

///|
fn count_complete_policy_failures(
  requirements : ArrayView[Json],
  live_evidence_present : Bool,
  policy : ThreadxBoardEvidencePolicyRequirement,
) -> Int {
  if !policy.require_complete_evidence {
    return 0
  }
  let mut count = 0
  if !live_evidence_present {
    count += 1
  }
  for item in requirements {
    if json_string_or_empty(item, "status") != "present" {
      count += 1
    }
    if !json_bool_or_default(item, "live_evidence_present", false) {
      count += 1
    }
  }
  count
}

///|
fn count_no_live_policy_failures(
  requirements : ArrayView[Json],
  live_evidence_present : Bool,
  policy : ThreadxBoardEvidencePolicyRequirement,
) -> Int {
  if !policy.require_no_live_evidence {
    return 0
  }
  let mut count = 0
  if live_evidence_present {
    count += 1
  }
  for item in requirements {
    if json_bool_or_default(item, "live_evidence_present", false) {
      count += 1
    }
  }
  count
}

///|
fn count_artifact_shape_failures(requirements : ArrayView[Json]) -> Int {
  let mut count = 0
  for item in requirements {
    if json_string_or_empty(item, "status") == "present" {
      if json_string_or_empty(item, "artifact_path") == "" ||
        json_string_or_empty(item, "artifact_sha256") == "" {
        count += 1
      }
    }
  }
  count
}

///|
fn count_requirements_with_status(
  requirements : ArrayView[Json],
  status : String,
) -> Int {
  let mut count = 0
  for item in requirements {
    if json_string_or_empty(item, "status") == status {
      count += 1
    }
  }
  count
}

///|
fn count_live_requirements(requirements : ArrayView[Json]) -> Int {
  let mut count = 0
  for item in requirements {
    if json_bool_or_default(item, "live_evidence_present", false) {
      count += 1
    }
  }
  count
}

///|
fn count_requirement_id(requirements : ArrayView[Json], id : String) -> Int {
  let mut count = 0
  for item in requirements {
    if json_string_or_empty(item, "id") == id {
      count += 1
    }
  }
  count
}

///|
fn expected_requirement_id(id : String) -> Bool {
  @hal.threadx_evidence_requirements().any(fn(item) { item.id == id })
}

///|
fn valid_requirement_status(status : String) -> Bool {
  status == "blocked" ||
  status == "present" ||
  status == "missing" ||
  status == "failed"
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise ThreadxBoardEvidencePolicyError {
  match (field, json) {
    ("requirements", { "requirements": Array(values), .. }) => values
    _ => raise MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise ThreadxBoardEvidencePolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise ThreadxBoardEvidencePolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("board_id", { "board_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("id", { "id": value, .. }) => Some(decode_json_string(value, field))
    ("kind", { "kind": value, .. }) => Some(decode_json_string(value, field))
    ("hook_id", { "hook_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("artifact_slot", { "artifact_slot": value, .. }) =>
      Some(decode_json_string(value, field))
    ("checker_id", { "checker_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("blocked_reason", { "blocked_reason": value, .. }) =>
      Some(decode_json_string(value, field))
    ("artifact_path", { "artifact_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("artifact_sha256", { "artifact_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise ThreadxBoardEvidencePolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise ThreadxBoardEvidencePolicyError {
  match (field, json) {
    ("live_evidence_present", { "live_evidence_present": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("requires_board", { "requires_board": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("requires_threadx_build", { "requires_threadx_build": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("requires_external_oracle", { "requires_external_oracle": value, .. }) =>
      Some(decode_json_bool(value, field))
    _ => None
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise ThreadxBoardEvidencePolicyError {
  match (field, json) {
    ("requirement_count", { "requirement_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("blocked_count", { "blocked_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("present_count", { "present_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("live_evidence_present_count", { "live_evidence_present_count": value, .. }
    ) => Some(decode_json_int(value, field))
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
fn json_bool_or_default(json : Json, field : String, default : Bool) -> Bool {
  match (json_optional_bool(json, field) catch { _ => None }) {
    Some(value) => value
    None => default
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
fn json_has_bool(json : Json, field : String) -> Bool {
  match (json_optional_bool(json, field) catch { _ => None }) {
    Some(_) => true
    None => false
  }
}

///|
fn json_has_int(json : Json, field : String) -> Bool {
  match (json_optional_int(json, field) catch { _ => None }) {
    Some(_) => true
    None => false
  }
}

///|
fn decode_json_string(
  json : Json,
  field : String,
) -> String raise ThreadxBoardEvidencePolicyError {
  @json.from_json(json) catch {
    _ => raise InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise ThreadxBoardEvidencePolicyError {
  @json.from_json(json) catch {
    _ => raise InvalidField(field, json.stringify())
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise ThreadxBoardEvidencePolicyError {
  @json.from_json(json) catch {
    _ => raise InvalidField(field, json.stringify())
  }
}
