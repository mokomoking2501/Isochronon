///|
test "threadx board evidence policy accepts blocked no-live template" {
  let report = threadx_board_evidence_policy_report_from_json(
    board_summary_json(blocked=true),
    requirement=threadx_board_evidence_blocked_requirement(),
  )
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, threadx_board_evidence_policy_schema())
  assert_eq(report.target, "stm32-threadx")
  assert_eq(report.board_id, "board-a")
  assert_eq(report.requirement_count, 10)
  assert_eq(report.declared_requirement_count, 10)
  assert_eq(report.blocked_count, 10)
  assert_eq(report.declared_blocked_count, 10)
  assert_eq(report.present_count, 0)
  assert_eq(report.declared_present_count, 0)
  assert_eq(report.live_evidence_present_count, 0)
  assert_eq(report.declared_live_evidence_present_count, 0)
  assert_true(!report.live_evidence_present)
  assert_true(!report.replaces_artifact_file_checks)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_summary_digest)
  assert_true(!report.compiles_threadx_bsp)
  assert_true(!report.flashes_board)
  assert_true(!report.live_io_evidence)
}

///|
test "threadx board evidence policy accepts complete summary when required" {
  let report = threadx_board_evidence_policy_report_from_json(
    board_summary_json(blocked=false),
    requirement=threadx_board_evidence_complete_requirement(),
  )
  assert_true(report.passes())
  assert_true(report.live_evidence_present)
  assert_eq(report.present_count, 10)
  assert_eq(report.live_evidence_present_count, 10)
}

///|
test "threadx board evidence policy rejects live evidence in no-live mode" {
  let report = threadx_board_evidence_policy_report_from_json(
    board_summary_json(blocked=false),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "threadx board evidence policy rejects blocked template as complete evidence" {
  let report = threadx_board_evidence_policy_report_from_json(
    board_summary_json(blocked=true),
    requirement=threadx_board_evidence_complete_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.complete_policy_failure_count > 0)
}

///|
test "threadx board evidence policy rejects target drift" {
  let report = threadx_board_evidence_policy_report_from_json(
    board_summary_json(blocked=true).replace(
      old="\"target\":\"stm32-threadx\"",
      new="\"target\":\"linux-raw\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.schema_error_count > 0)
}

///|
test "threadx board evidence policy rejects requirement id drift" {
  let report = threadx_board_evidence_policy_report_from_json(
    board_summary_json(blocked=true).replace(
      old="\"id\":\"threadx.evidence.mac-smoke\"",
      new="\"id\":\"threadx.evidence.mac-smoke-typo\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.requirement_shape_failure_count > 0)
}

///|
test "threadx board evidence policy rejects kind drift" {
  let report = threadx_board_evidence_policy_report_from_json(
    board_summary_json(blocked=true).replace(
      old="\"kind\":\"mac-smoke\"",
      new="\"kind\":\"uart-smoke\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.requirement_shape_failure_count > 0)
}

///|
test "threadx board evidence policy rejects count drift" {
  let report = threadx_board_evidence_policy_report_from_json(
    board_summary_json(blocked=true).replace(
      old="\"blocked_count\":10",
      new="\"blocked_count\":9",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.count_field_failure_count > 0)
}

///|
test "threadx board evidence policy rejects blocked requirement without reason" {
  let report = threadx_board_evidence_policy_report_from_json(
    board_summary_json(blocked=true).replace(
      old="\"blocked_reason\":\"blocked:threadx.evidence.mac-smoke\"",
      new="\"blocked_reason\":\"\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.blocked_policy_failure_count > 0)
}

///|
test "threadx board evidence policy rejects present requirement missing artifact hash" {
  let report = threadx_board_evidence_policy_report_from_json(
    board_summary_json(blocked=false).replace(
      old="\"artifact_sha256\":\"sha-threadx.evidence.mac-smoke\"",
      new="\"artifact_sha256\":\"\"",
    ),
    requirement=threadx_board_evidence_complete_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
fn board_summary_json(blocked~ : Bool) -> String {
  let requirement_count = @hal.threadx_evidence_requirements().length()
  "{" +
  "\"schema\":\"lockwire.threadx-board-evidence-summary.v1\"," +
  "\"target\":\"stm32-threadx\"," +
  "\"board_id\":\"board-a\"," +
  "\"live_evidence_present\":\{bool_json(!blocked)}," +
  "\"requirement_count\":\{requirement_count}," +
  "\"blocked_count\":\{if blocked { requirement_count } else { 0 }}," +
  "\"present_count\":\{if blocked { 0 } else { requirement_count }}," +
  "\"live_evidence_present_count\":\{if blocked { 0 } else { requirement_count }}," +
  "\"requirements\":[\{requirement_array_json(blocked)}]," +
  "\"summary_digest\":\"digest\"" +
  "}"
}

///|
fn requirement_array_json(blocked : Bool) -> String {
  let mut text = ""
  let mut first = true
  for requirement in @hal.threadx_evidence_requirements() {
    if first {
      first = false
    } else {
      text = text + ","
    }
    text = text + requirement_json(requirement, blocked)
  }
  text
}

///|
fn requirement_json(
  requirement : @hal.ThreadxEvidenceRequirement,
  blocked : Bool,
) -> String {
  let status = if blocked { "blocked" } else { "present" }
  let path = if blocked { "" } else { "_build/\{requirement.artifact_slot}" }
  let sha = if blocked { "" } else { "sha-\{requirement.id}" }
  "{" +
  "\"id\":\"\{requirement.id}\"," +
  "\"kind\":\"\{requirement.kind.label()}\"," +
  "\"hook_id\":\"\{requirement.hook_id}\"," +
  "\"artifact_slot\":\"\{requirement.artifact_slot}\"," +
  "\"checker_id\":\"\{requirement.checker_id}\"," +
  "\"requires_board\":true," +
  "\"requires_threadx_build\":\{bool_json(requirement.requires_threadx_build)}," +
  "\"requires_external_oracle\":\{bool_json(requirement.requires_external_oracle)}," +
  "\"status\":\"\{status}\"," +
  "\"blocked_reason\":\"\{if blocked { "blocked:\{requirement.id}" } else { "" }}\"," +
  "\"artifact_path\":\"\{path}\"," +
  "\"artifact_sha256\":\"\{sha}\"," +
  "\"artifact_bytes\":\{if blocked { 0 } else { 128 }}," +
  "\"live_evidence_present\":\{bool_json(!blocked)}" +
  "}"
}

///|
fn bool_json(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
