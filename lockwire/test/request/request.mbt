///|
/// MoonBit policy tests for bottom-layer live evidence request summaries.
///
/// This package owns JSON/policy, explicit file fact, and digest-fact
/// correctness that used to live inside
/// `check-bottom-layer-live-evidence-request.ps1`. It parses JSON text and
/// runner supplied facts only; scripts still own commands text files, file
/// SHA256, request digest SHA256, operator execution, TShark, and real device
/// evidence.

///|
pub fn bottom_layer_live_request_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-request.v1"
}

///|
pub(all) suberror BottomLayerLiveRequestPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct BottomLayerLiveRequestPolicyRequirement {
  require_verification_kit : Bool
  require_no_live_execution : Bool
  require_all_targets : Bool
  require_completion_command : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveRequestPolicyReport {
  schema : String
  status : String
  target_count : Int
  command_count : Int
  artifact_count : Int
  live_command_count : Int
  executes_live_io : Bool
  may_open_device_now : Bool
  live_execution_delegated_to_operator : Bool
  verification_kit_present : Bool
  windows_command_count : Int
  linux_command_count : Int
  stm32_threadx_command_count : Int
  completion_command_count : Int
  schema_error_count : Int
  no_live_policy_failure_count : Int
  verification_kit_policy_failure_count : Int
  target_policy_failure_count : Int
  command_shape_failure_count : Int
  completion_command_failure_count : Int
  artifact_shape_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  replaces_request_digest : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveRequestDigestFacts {
  verification_kit_sha256 : String
  verification_kit_digest : String
  commands_text_sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveRequestDigestFactPolicyReport {
  schema : String
  request_schema : String
  digest_source_line_count : Int
  digest_source_shape_failure_count : Int
  digest_source_mismatch_count : Int
  cross_file_digest_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_request_digest_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveRequestFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveRequestFileFacts {
  commands_text_fact : BottomLayerLiveRequestFileFact
  commands_text_lines : Array[String]
  verification_kit_fact : BottomLayerLiveRequestFileFact
  verification_kit_digest : String
  artifact_facts : Array[BottomLayerLiveRequestFileFact]
} derive(Eq, Debug)

///|
pub(all) struct BottomLayerLiveRequestFileFactPolicyReport {
  schema : String
  request_schema : String
  status : String
  target_count : Int
  command_count : Int
  artifact_count : Int
  artifact_fact_count : Int
  commands_text_line_count : Int
  commands_text_file_fact_mismatch_count : Int
  commands_text_line_mismatch_count : Int
  verification_kit_file_fact_mismatch_count : Int
  artifact_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_request_digest_sha256 : Bool
  replaces_shell_execution : Bool
  replaces_tshark_oracle : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn bottom_layer_live_request_default_requirement() -> BottomLayerLiveRequestPolicyRequirement {
  {
    require_verification_kit: false,
    require_no_live_execution: true,
    require_all_targets: false,
    require_completion_command: false,
  }
}

///|
pub fn bottom_layer_live_request_full_requirement() -> BottomLayerLiveRequestPolicyRequirement {
  {
    require_verification_kit: true,
    require_no_live_execution: true,
    require_all_targets: true,
    require_completion_command: true,
  }
}

///|
pub fn bottom_layer_live_request_digest_fact_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-request-digest-fact-policy.v1"
}

///|
pub fn bottom_layer_live_request_file_fact_policy_schema() -> String {
  "isochronon.bottom-layer-live-evidence-request-file-fact-policy.v1"
}

///|
pub fn bottom_layer_live_request_policy_report_from_json(
  text : String,
  requirement? : BottomLayerLiveRequestPolicyRequirement = bottom_layer_live_request_default_requirement(),
) -> BottomLayerLiveRequestPolicyReport {
  bottom_layer_live_request_policy_report_from_json_unchecked(text, requirement) catch {
    _ => bottom_layer_live_request_policy_error_report()
  }
}

///|
pub fn bottom_layer_live_request_digest_fact_policy_report_from_json(
  text : String,
  facts : BottomLayerLiveRequestDigestFacts,
) -> BottomLayerLiveRequestDigestFactPolicyReport {
  bottom_layer_live_request_digest_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => bottom_layer_live_request_digest_fact_policy_error_report()
  }
}

///|
pub fn bottom_layer_live_request_file_fact_policy_report_from_json(
  text : String,
  facts : BottomLayerLiveRequestFileFacts,
) -> BottomLayerLiveRequestFileFactPolicyReport {
  bottom_layer_live_request_file_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => bottom_layer_live_request_file_fact_policy_error_report()
  }
}

///|
fn bottom_layer_live_request_policy_report_from_json_unchecked(
  text : String,
  requirement : BottomLayerLiveRequestPolicyRequirement,
) -> BottomLayerLiveRequestPolicyReport raise BottomLayerLiveRequestPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise BottomLayerLiveRequestPolicyError::ParseFailed(err.to_string())
  }
  let verification_kit = json_required_object(parsed, "verification_kit")
  let targets = json_required_array(parsed, "targets")
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  let schema = json_required_string(parsed, "schema")
  let status = json_required_string(parsed, "status")
  let executes_live_io = json_required_bool(parsed, "executes_live_io")
  let may_open_device_now = json_required_bool(parsed, "may_open_device_now")
  let live_execution_delegated_to_operator = json_required_bool(
    parsed, "live_execution_delegated_to_operator",
  )
  let verification_kit_present = json_required_bool(verification_kit, "present")
  {
    schema,
    status,
    target_count: targets.length(),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    live_command_count: count_live_commands(commands),
    executes_live_io,
    may_open_device_now,
    live_execution_delegated_to_operator,
    verification_kit_present,
    windows_command_count: count_commands_by_target(commands, "windows-npcap"),
    linux_command_count: count_commands_by_target(commands, "linux-raw"),
    stm32_threadx_command_count: count_commands_by_target(
      commands, "stm32-threadx",
    ),
    completion_command_count: count_completion_checker_commands(commands),
    schema_error_count: count_schema_errors(parsed),
    no_live_policy_failure_count: count_no_live_policy_failures(
      executes_live_io, may_open_device_now, live_execution_delegated_to_operator,
      requirement,
    ),
    verification_kit_policy_failure_count: count_verification_kit_policy_failures(
      verification_kit, verification_kit_present, requirement,
    ),
    target_policy_failure_count: count_target_policy_failures(
      targets, commands, requirement,
    ),
    command_shape_failure_count: count_command_shape_failures(commands),
    completion_command_failure_count: count_completion_command_failures(
      commands, requirement,
    ),
    artifact_shape_failure_count: count_artifact_shape_failures(
      artifacts, verification_kit_present,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_request_digest: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
fn bottom_layer_live_request_digest_fact_policy_report_from_json_unchecked(
  text : String,
  facts : BottomLayerLiveRequestDigestFacts,
) -> BottomLayerLiveRequestDigestFactPolicyReport raise BottomLayerLiveRequestPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise BottomLayerLiveRequestPolicyError::ParseFailed(err.to_string())
  }
  let verification_kit = json_required_object(parsed, "verification_kit")
  let targets = json_required_array(parsed, "targets")
  let commands = json_required_array(parsed, "commands")
  let source = json_required_string(parsed, "digest_source")
  {
    schema: bottom_layer_live_request_digest_fact_policy_schema(),
    request_schema: json_required_string(parsed, "schema"),
    digest_source_line_count: count_digest_source_lines(source),
    digest_source_shape_failure_count: count_digest_source_shape_failures(
      parsed, targets, commands, source,
    ),
    digest_source_mismatch_count: bool_count(
      source !=
      bottom_layer_live_request_expected_digest_source(
        parsed, verification_kit, targets, commands,
      ),
    ),
    cross_file_digest_mismatch_count: count_cross_file_digest_mismatches(
      parsed, verification_kit, facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_request_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn bottom_layer_live_request_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : BottomLayerLiveRequestFileFacts,
) -> BottomLayerLiveRequestFileFactPolicyReport raise BottomLayerLiveRequestPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err => raise BottomLayerLiveRequestPolicyError::ParseFailed(err.to_string())
  }
  let kit = json_required_object(parsed, "verification_kit")
  let targets = json_required_array(parsed, "targets")
  let commands = json_required_array(parsed, "commands")
  let artifacts = json_required_array(parsed, "artifacts")
  {
    schema: bottom_layer_live_request_file_fact_policy_schema(),
    request_schema: json_required_string(parsed, "schema"),
    status: json_required_string(parsed, "status"),
    target_count: targets.length(),
    command_count: commands.length(),
    artifact_count: artifacts.length(),
    artifact_fact_count: facts.artifact_facts.length(),
    commands_text_line_count: facts.commands_text_lines.length(),
    commands_text_file_fact_mismatch_count: count_request_commands_text_file_fact_mismatches(
      parsed,
      facts.commands_text_fact,
    ),
    commands_text_line_mismatch_count: count_request_commands_text_line_mismatches(
      commands,
      facts.commands_text_lines,
    ),
    verification_kit_file_fact_mismatch_count: count_request_verification_kit_file_fact_mismatches(
      kit,
      facts.verification_kit_fact,
      facts.verification_kit_digest,
    ),
    artifact_file_fact_mismatch_count: count_request_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_request_digest_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_request_policy_error_report() -> BottomLayerLiveRequestPolicyReport {
  {
    schema: "",
    status: "",
    target_count: 0,
    command_count: 0,
    artifact_count: 0,
    live_command_count: 0,
    executes_live_io: false,
    may_open_device_now: false,
    live_execution_delegated_to_operator: false,
    verification_kit_present: false,
    windows_command_count: 0,
    linux_command_count: 0,
    stm32_threadx_command_count: 0,
    completion_command_count: 0,
    schema_error_count: 0,
    no_live_policy_failure_count: 0,
    verification_kit_policy_failure_count: 0,
    target_policy_failure_count: 0,
    command_shape_failure_count: 0,
    completion_command_failure_count: 0,
    artifact_shape_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    replaces_request_digest: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_request_digest_fact_policy_error_report() -> BottomLayerLiveRequestDigestFactPolicyReport {
  {
    schema: bottom_layer_live_request_digest_fact_policy_schema(),
    request_schema: "",
    digest_source_line_count: 0,
    digest_source_shape_failure_count: 0,
    digest_source_mismatch_count: 0,
    cross_file_digest_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_request_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn bottom_layer_live_request_file_fact_policy_error_report() -> BottomLayerLiveRequestFileFactPolicyReport {
  {
    schema: bottom_layer_live_request_file_fact_policy_schema(),
    request_schema: "",
    status: "",
    target_count: 0,
    command_count: 0,
    artifact_count: 0,
    artifact_fact_count: 0,
    commands_text_line_count: 0,
    commands_text_file_fact_mismatch_count: 0,
    commands_text_line_mismatch_count: 0,
    verification_kit_file_fact_mismatch_count: 0,
    artifact_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_request_digest_sha256: false,
    replaces_shell_execution: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
pub fn BottomLayerLiveRequestPolicyReport::passes(
  self : BottomLayerLiveRequestPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_request_policy_schema() &&
  self.status == "request-ready" &&
  self.schema_error_count == 0 &&
  self.no_live_policy_failure_count == 0 &&
  self.verification_kit_policy_failure_count == 0 &&
  self.target_policy_failure_count == 0 &&
  self.command_shape_failure_count == 0 &&
  self.completion_command_failure_count == 0 &&
  self.artifact_shape_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.replaces_request_digest &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveRequestDigestFactPolicyReport::passes(
  self : BottomLayerLiveRequestDigestFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_request_digest_fact_policy_schema() &&
  self.request_schema == bottom_layer_live_request_policy_schema() &&
  self.digest_source_line_count == 20 &&
  self.digest_source_shape_failure_count == 0 &&
  self.digest_source_mismatch_count == 0 &&
  self.cross_file_digest_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_request_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn BottomLayerLiveRequestFileFactPolicyReport::passes(
  self : BottomLayerLiveRequestFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == bottom_layer_live_request_file_fact_policy_schema() &&
  self.request_schema == bottom_layer_live_request_policy_schema() &&
  self.status == "request-ready" &&
  self.target_count == 3 &&
  self.command_count == 10 &&
  self.artifact_count == 2 &&
  self.artifact_fact_count == 2 &&
  self.commands_text_line_count == self.command_count &&
  self.commands_text_file_fact_mismatch_count == 0 &&
  self.commands_text_line_mismatch_count == 0 &&
  self.verification_kit_file_fact_mismatch_count == 0 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_request_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.replaces_tshark_oracle &&
  !self.live_io_evidence
}

///|
fn count_schema_errors(request : Json) -> Int {
  let mut count = 0
  if json_string_or_empty(request, "schema") !=
    bottom_layer_live_request_policy_schema() {
    count += 1
  }
  if json_string_or_empty(request, "status") != "request-ready" {
    count += 1
  }
  if json_string_or_empty(request, "workspace_root") == "" ||
    json_string_or_empty(request, "out_dir") == "" ||
    json_string_or_empty(request, "evidence_root") == "" ||
    json_string_or_empty(request, "windows_interface_name") == "" ||
    json_string_or_empty(request, "linux_interface_name") == "" ||
    json_string_or_empty(request, "board_id") == "" ||
    json_string_or_empty(request, "commands_text_path") == "" ||
    json_string_or_empty(request, "commands_text_sha256") == "" ||
    json_string_or_empty(request, "completion_summary_path") == "" ||
    json_string_or_empty(request, "request_digest") == "" {
    count += 1
  }
  count
}

///|
fn bottom_layer_live_request_expected_digest_source(
  request : Json,
  kit : Json,
  targets : ArrayView[Json],
  commands : ArrayView[Json],
) -> String {
  let schema = json_string_or_empty(request, "schema")
  let kit_sha256 = json_string_or_empty(kit, "sha256")
  let kit_digest = json_string_or_empty(kit, "digest")
  let windows_interface = json_string_or_empty(
    request, "windows_interface_name",
  )
  let linux_interface = json_string_or_empty(request, "linux_interface_name")
  let board_id = json_string_or_empty(request, "board_id")
  let target_digest_text = target_digest_lines_joined(targets)
  let command_digest_text = command_digest_lines_joined(commands)
  let commands_text_sha256 = json_string_or_empty(
    request, "commands_text_sha256",
  )
  [
    "schema=\{schema}",
    "kit_sha256=\{kit_sha256}",
    "kit_digest=\{kit_digest}",
    "windows_interface=\{windows_interface}",
    "linux_interface=\{linux_interface}",
    "board_id=\{board_id}",
    "targets=\{target_digest_text}",
    "commands=\{command_digest_text}",
    "commands_text_sha256=\{commands_text_sha256}",
  ].join("\n")
}

///|
fn count_digest_source_shape_failures(
  request : Json,
  targets : ArrayView[Json],
  commands : ArrayView[Json],
  source : String,
) -> Int {
  let mut count = 0
  if json_string_or_empty(request, "schema") !=
    bottom_layer_live_request_policy_schema() {
    count += 1
  }
  if json_string_or_empty(request, "request_digest") == "" {
    count += 1
  }
  if source == "" {
    count += 1
  }
  if count_digest_source_lines(source) !=
    7 + targets.length() + commands.length() {
    count += 1
  }
  count
}

///|
fn count_digest_source_lines(source : String) -> Int {
  if source == "" {
    0
  } else {
    source.split("\n").to_array().length()
  }
}

///|
fn count_cross_file_digest_mismatches(
  request : Json,
  kit : Json,
  facts : BottomLayerLiveRequestDigestFacts,
) -> Int {
  let mut count = 0
  if facts.verification_kit_sha256 == "" ||
    facts.verification_kit_sha256 != json_string_or_empty(kit, "sha256") {
    count += 1
  }
  if facts.verification_kit_digest == "" ||
    facts.verification_kit_digest != json_string_or_empty(kit, "digest") {
    count += 1
  }
  if facts.commands_text_sha256 == "" ||
    facts.commands_text_sha256 !=
    json_string_or_empty(request, "commands_text_sha256") {
    count += 1
  }
  count
}

///|
fn count_request_commands_text_file_fact_mismatches(
  request : Json,
  fact : BottomLayerLiveRequestFileFact,
) -> Int {
  let mut count = 0
  if fact.label != "request commands text" {
    count += 1
  }
  if fact.path == "" ||
    fact.path != json_string_or_empty(request, "commands_text_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(request, "commands_text_sha256") {
    count += 1
  }
  count
}

///|
fn count_request_commands_text_line_mismatches(
  commands : ArrayView[Json],
  lines : ArrayView[String],
) -> Int {
  let mut count = 0
  if lines.length() != commands.length() {
    count += 1
  }
  let limit = if lines.length() < commands.length() {
    lines.length()
  } else {
    commands.length()
  }
  for index in 0..<limit {
    if lines[index] != json_string_or_empty(commands[index], "command_text") {
      count += 1
    }
  }
  count
}

///|
fn count_request_verification_kit_file_fact_mismatches(
  kit : Json,
  fact : BottomLayerLiveRequestFileFact,
  digest : String,
) -> Int {
  let present = json_bool_or_default(kit, "present", false)
  let mut count = 0
  if fact.label != "bottom-layer verification kit" {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(kit, "path") {
    count += 1
  }
  if present {
    if !fact.present {
      count += 1
    }
    if fact.bytes <= 0 {
      count += 1
    }
    if fact.sha256 == "" || fact.sha256 != json_string_or_empty(kit, "sha256") {
      count += 1
    }
    if digest == "" || digest != json_string_or_empty(kit, "digest") {
      count += 1
    }
  } else if fact.present || fact.bytes != 0 || fact.sha256 != "" || digest != "" {
    count += 1
  }
  count
}

///|
fn count_request_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[BottomLayerLiveRequestFileFact],
) -> Int {
  let mut count = 0
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 ||
      count_request_artifact_fact(facts, label) != 1 {
      count += 1
    } else {
      match
        (
          request_artifact_by_label(artifacts, label),
          request_artifact_fact_by_label(facts, label),
        ) {
        (Some(artifact), Some(fact)) =>
          count += count_request_artifact_file_fact_mismatch(artifact, fact)
        _ => count += 1
      }
    }
  }
  count
}

///|
fn count_request_artifact_file_fact_mismatch(
  artifact : Json,
  fact : BottomLayerLiveRequestFileFact,
) -> Int {
  let present = json_bool_or_default(artifact, "present", false)
  let mut count = 0
  if fact.path == "" || fact.path != json_string_or_empty(artifact, "path") {
    count += 1
  }
  if fact.present != present {
    count += 1
  }
  if present {
    if fact.bytes != json_int_or_default(artifact, "bytes", -1) {
      count += 1
    }
    if fact.sha256 == "" ||
      fact.sha256 != json_string_or_empty(artifact, "sha256") {
      count += 1
    }
  } else if fact.bytes != 0 || fact.sha256 != "" {
    count += 1
  }
  count
}

///|
fn target_digest_lines_joined(targets : ArrayView[Json]) -> String {
  let lines : Array[String] = []
  for target in targets {
    let target_id = json_string_or_empty(target, "target")
    let required_artifact = json_string_or_empty(target, "required_artifact")
    let command_count = json_int_or_default(target, "command_count", -1)
    lines.push("\{target_id}|\{required_artifact}|\{command_count}")
  }
  lines.join("\n")
}

///|
fn command_digest_lines_joined(commands : ArrayView[Json]) -> String {
  let lines : Array[String] = []
  for command in commands {
    let target = json_string_or_empty(command, "target")
    let phase = json_string_or_empty(command, "phase")
    let name = json_string_or_empty(command, "name")
    let may_open = ps_bool_text(
      json_bool_or_default(command, "may_open_device_when_run", false),
    )
    let command_text = json_string_or_empty(command, "command_text")
    lines.push("\{target}|\{phase}|\{name}|\{may_open}|\{command_text}")
  }
  lines.join("\n")
}

///|
fn ps_bool_text(value : Bool) -> String {
  if value {
    "True"
  } else {
    "False"
  }
}

///|
fn count_no_live_policy_failures(
  executes_live_io : Bool,
  may_open_device_now : Bool,
  live_execution_delegated_to_operator : Bool,
  requirement : BottomLayerLiveRequestPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_no_live_execution {
    count += bool_count(executes_live_io)
    count += bool_count(may_open_device_now)
  }
  if !live_execution_delegated_to_operator {
    count += 1
  }
  count
}

///|
fn count_verification_kit_policy_failures(
  kit : Json,
  present : Bool,
  requirement : BottomLayerLiveRequestPolicyRequirement,
) -> Int {
  let mut count = 0
  if requirement.require_verification_kit && !present {
    count += 1
  }
  if present {
    if json_string_or_empty(kit, "path") == "" ||
      json_string_or_empty(kit, "sha256") == "" ||
      json_string_or_empty(kit, "digest") == "" {
      count += 1
    }
  }
  count
}

///|
fn count_target_policy_failures(
  targets : ArrayView[Json],
  commands : ArrayView[Json],
  requirement : BottomLayerLiveRequestPolicyRequirement,
) -> Int {
  let mut count = 0
  if targets.length() != 3 {
    count += 1
  }
  for target in required_target_ids() {
    if count_target_id(targets, target) != 1 {
      count += 1
    }
  }
  for target in targets {
    let id = json_string_or_empty(target, "target")
    if !is_expected_target_id(id) {
      count += 1
    }
    if json_string_or_empty(target, "required_artifact") == "" {
      count += 1
    }
    let command_count = json_int_or_default(target, "command_count", -1)
    if command_count != count_commands_by_target(commands, id) {
      count += 1
    }
  }
  if requirement.require_all_targets {
    if count_commands_by_target(commands, "windows-npcap") != 3 {
      count += 1
    }
    if count_commands_by_target(commands, "linux-raw") != 3 {
      count += 1
    }
    if count_commands_by_target(commands, "stm32-threadx") != 2 {
      count += 1
    }
  }
  count
}

///|
fn count_command_shape_failures(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  if commands.length() != 10 {
    count += 1
  }
  if count_live_commands(commands) != 2 {
    count += 1
  }
  for spec in expected_command_specs() {
    if count_matching_command(commands, spec) != 1 {
      count += 1
    }
  }
  for command in commands {
    if !json_bool_or_default(command, "must_be_run_by_operator", false) {
      count += 1
    }
    if json_string_or_empty(command, "command_text") == "" {
      count += 1
    }
    if json_string_or_empty(command, "executable") == "" {
      count += 1
    }
    if json_string_array_or_empty(command, "args").length() == 0 {
      count += 1
    }
    let target = json_string_or_empty(command, "target")
    if !(is_expected_target_id(target) || target == "all") {
      count += 1
    }
    if !is_expected_phase(json_string_or_empty(command, "phase")) {
      count += 1
    }
  }
  count
}

///|
fn count_completion_command_failures(
  commands : ArrayView[Json],
  requirement : BottomLayerLiveRequestPolicyRequirement,
) -> Int {
  if !requirement.require_completion_command {
    return 0
  }
  let mut count = 0
  if count_completion_checker_commands(commands) != 1 {
    count += 1
  }
  for command in commands {
    if json_string_or_empty(command, "phase") == "check-completion" {
      let text = json_string_or_empty(command, "command_text")
      let args = json_string_array_or_empty(command, "args")
      if !text.contains("check-bottom-layer-live-evidence-completion.ps1") &&
        !args_contains(
          args, "scripts\\check-bottom-layer-live-evidence-completion.ps1",
        ) {
        count += 1
      }
      if !text.contains("-RequireComplete") &&
        !args_contains(args, "-RequireComplete") {
        count += 1
      }
    }
  }
  count
}

///|
fn count_artifact_shape_failures(
  artifacts : ArrayView[Json],
  kit_present : Bool,
) -> Int {
  let mut count = 0
  if artifacts.length() != 2 {
    count += 1
  }
  for label in required_artifact_labels() {
    if count_artifact_label(artifacts, label) != 1 {
      count += 1
    }
  }
  if !artifact_label_is_present(artifacts, "request commands text") {
    count += 1
  }
  if kit_present !=
    artifact_label_is_present(artifacts, "bottom-layer verification kit") {
    count += 1
  }
  count
}

///|
fn count_live_commands(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  for command in commands {
    if json_bool_or_default(command, "may_open_device_when_run", false) {
      count += 1
    }
  }
  count
}

///|
fn count_commands_by_target(commands : ArrayView[Json], target : String) -> Int {
  let mut count = 0
  for command in commands {
    if json_string_or_empty(command, "target") == target {
      count += 1
    }
  }
  count
}

///|
fn count_completion_checker_commands(commands : ArrayView[Json]) -> Int {
  let mut count = 0
  for command in commands {
    if json_string_or_empty(command, "phase") == "check-completion" &&
      json_string_or_empty(command, "command_text").contains(
        "check-bottom-layer-live-evidence-completion.ps1",
      ) {
      count += 1
    }
  }
  count
}

///|
fn count_target_id(targets : ArrayView[Json], id : String) -> Int {
  let mut count = 0
  for target in targets {
    if json_string_or_empty(target, "target") == id {
      count += 1
    }
  }
  count
}

///|
fn count_matching_command(
  commands : ArrayView[Json],
  spec : ExpectedRequestCommand,
) -> Int {
  let mut count = 0
  for command in commands {
    if json_string_or_empty(command, "name") == spec.name &&
      json_string_or_empty(command, "target") == spec.target &&
      json_string_or_empty(command, "phase") == spec.phase &&
      json_bool_or_default(command, "may_open_device_when_run", false) ==
      spec.may_open_device {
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
fn artifact_label_is_present(
  artifacts : ArrayView[Json],
  label : String,
) -> Bool {
  for artifact in artifacts {
    if json_string_or_empty(artifact, "label") == label {
      return json_bool_or_default(artifact, "present", false)
    }
  }
  false
}

///|
fn count_request_artifact_fact(
  facts : ArrayView[BottomLayerLiveRequestFileFact],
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
fn request_artifact_by_label(
  artifacts : ArrayView[Json],
  label : String,
) -> Json? {
  for artifact in artifacts {
    if json_string_or_empty(artifact, "label") == label {
      return Some(artifact)
    }
  }
  None
}

///|
fn request_artifact_fact_by_label(
  facts : ArrayView[BottomLayerLiveRequestFileFact],
  label : String,
) -> BottomLayerLiveRequestFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
priv struct ExpectedRequestCommand {
  name : String
  target : String
  phase : String
  may_open_device : Bool
}

///|
fn expected_command_specs() -> Array[ExpectedRequestCommand] {
  [
    {
      name: "windows npcap live evidence bundle",
      target: "windows-npcap",
      phase: "prepare-live-bundle",
      may_open_device: false,
    },
    {
      name: "windows npcap guarded live run",
      target: "windows-npcap",
      phase: "execute-live",
      may_open_device: true,
    },
    {
      name: "windows npcap guarded live evidence checker",
      target: "windows-npcap",
      phase: "check-live",
      may_open_device: false,
    },
    {
      name: "linux raw live evidence bundle",
      target: "linux-raw",
      phase: "prepare-live-bundle",
      may_open_device: false,
    },
    {
      name: "linux raw guarded live run",
      target: "linux-raw",
      phase: "execute-live",
      may_open_device: true,
    },
    {
      name: "linux raw guarded live evidence checker",
      target: "linux-raw",
      phase: "check-live",
      may_open_device: false,
    },
    {
      name: "stm32 threadx blocked evidence template",
      target: "stm32-threadx",
      phase: "prepare-board-template",
      may_open_device: false,
    },
    {
      name: "stm32 threadx complete board evidence checker",
      target: "stm32-threadx",
      phase: "check-board-evidence",
      may_open_device: false,
    },
    {
      name: "bottom layer live evidence completion",
      target: "all",
      phase: "summarize-completion",
      may_open_device: false,
    },
    {
      name: "bottom layer live evidence completion checker",
      target: "all",
      phase: "check-completion",
      may_open_device: false,
    },
  ]
}

///|
fn required_target_ids() -> Array[String] {
  ["windows-npcap", "linux-raw", "stm32-threadx"]
}

///|
fn required_artifact_labels() -> Array[String] {
  ["request commands text", "bottom-layer verification kit"]
}

///|
fn is_expected_target_id(id : String) -> Bool {
  id == "windows-npcap" || id == "linux-raw" || id == "stm32-threadx"
}

///|
fn is_expected_phase(phase : String) -> Bool {
  phase == "prepare-live-bundle" ||
  phase == "execute-live" ||
  phase == "check-live" ||
  phase == "prepare-board-template" ||
  phase == "check-board-evidence" ||
  phase == "summarize-completion" ||
  phase == "check-completion"
}

///|
fn args_contains(args : ArrayView[String], value : String) -> Bool {
  args.any(fn(arg) { arg == value })
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise BottomLayerLiveRequestPolicyError {
  match (field, json) {
    ("verification_kit", { "verification_kit": Object(_) as value, .. }) =>
      value
    _ => raise BottomLayerLiveRequestPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise BottomLayerLiveRequestPolicyError {
  match (field, json) {
    ("targets", { "targets": Array(values), .. }) => values
    ("commands", { "commands": Array(values), .. }) => values
    ("artifacts", { "artifacts": Array(values), .. }) => values
    _ => raise BottomLayerLiveRequestPolicyError::MissingField(field)
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise BottomLayerLiveRequestPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise BottomLayerLiveRequestPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise BottomLayerLiveRequestPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("workspace_root", { "workspace_root": value, .. }) =>
      Some(decode_json_string(value, field))
    ("out_dir", { "out_dir": value, .. }) =>
      Some(decode_json_string(value, field))
    ("evidence_root", { "evidence_root": value, .. }) =>
      Some(decode_json_string(value, field))
    ("windows_interface_name", { "windows_interface_name": value, .. }) =>
      Some(decode_json_string(value, field))
    ("linux_interface_name", { "linux_interface_name": value, .. }) =>
      Some(decode_json_string(value, field))
    ("board_id", { "board_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_path", { "commands_text_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_sha256", { "commands_text_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("completion_summary_path", { "completion_summary_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("request_digest", { "request_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest_source", { "digest_source": value, .. }) =>
      Some(decode_json_string(value, field))
    ("path", { "path": value, .. }) => Some(decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest", { "digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("required_artifact", { "required_artifact": value, .. }) =>
      Some(decode_json_string(value, field))
    ("name", { "name": value, .. }) => Some(decode_json_string(value, field))
    ("phase", { "phase": value, .. }) => Some(decode_json_string(value, field))
    ("executable", { "executable": value, .. }) =>
      Some(decode_json_string(value, field))
    ("command_text", { "command_text": value, .. }) =>
      Some(decode_json_string(value, field))
    ("label", { "label": value, .. }) => Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise BottomLayerLiveRequestPolicyError {
  match (field, json) {
    ("bytes", { "bytes": value, .. }) => Some(decode_json_int(value, field))
    ("command_count", { "command_count": value, .. }) =>
      Some(decode_json_int(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise BottomLayerLiveRequestPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise BottomLayerLiveRequestPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise BottomLayerLiveRequestPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_now", { "may_open_device_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    (
      "live_execution_delegated_to_operator",
      { "live_execution_delegated_to_operator": value, .. },
    ) => Some(decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_when_run", { "may_open_device_when_run": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("must_be_run_by_operator", { "must_be_run_by_operator": value, .. }) =>
      Some(decode_json_bool(value, field))
    _ => None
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
) -> Array[String]? raise BottomLayerLiveRequestPolicyError {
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
) -> Array[String] raise BottomLayerLiveRequestPolicyError {
  let out : Array[String] = []
  for value in values {
    out.push(decode_json_string(value, field))
  }
  out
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
) -> String raise BottomLayerLiveRequestPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveRequestPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise BottomLayerLiveRequestPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveRequestPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise BottomLayerLiveRequestPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise BottomLayerLiveRequestPolicyError::InvalidField(
        field,
        json.stringify(),
      )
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
