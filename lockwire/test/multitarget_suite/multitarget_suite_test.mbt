///|
test "multitarget suite policy accepts ready no-live suite" {
  let report = multitarget_suite_policy_report_from_json(ready_suite_json())
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, multitarget_suite_policy_schema())
  assert_eq(report.status, "handoff-suite-ready")
  assert_eq(report.board_id, "<STM32_THREADX_BOARD_ID>")
  assert_eq(report.target_count, 3)
  assert_eq(report.target_entry_count, 3)
  assert_eq(report.command_count, 8)
  assert_eq(report.artifact_count, 5)
  assert_eq(report.threadx_handoff_status, "blocked-template-ready")
  assert_true(!report.executes_live_io)
  assert_true(!report.may_open_device_now)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_cross_file_digest)
  assert_true(!report.replaces_stdout_pass_tokens)
  assert_true(!report.live_io_evidence)
}

///|
test "multitarget suite policy rejects failed status by default" {
  let report = multitarget_suite_policy_report_from_json(failed_suite_json())
  assert_true(!report.passes())
  assert_true(report.status_policy_failure_count > 0)
}

///|
test "multitarget suite policy can allow failed status" {
  let requirement : MultitargetSuitePolicyRequirement = {
    allow_failed: true,
    require_ready: false,
    require_no_live_execution: true,
    require_host_targets: true,
    require_embedded_blocked: true,
    require_threadx_handoff: true,
  }
  let report = multitarget_suite_policy_report_from_json(
    failed_suite_json(),
    requirement~,
  )
  assert_true(report.passes())
}

///|
test "multitarget suite policy rejects live execution flags" {
  let report = multitarget_suite_policy_report_from_json(
    ready_suite_json().replace(
      old="\"board_id\":\"<STM32_THREADX_BOARD_ID>\",\"executes_live_io\":false",
      new="\"board_id\":\"<STM32_THREADX_BOARD_ID>\",\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "multitarget suite policy rejects target count mismatch" {
  let report = multitarget_suite_policy_report_from_json(
    ready_suite_json().replace(
      old="\"target_count\":3",
      new="\"target_count\":2",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.target_policy_failure_count > 0)
}

///|
test "multitarget suite policy rejects host target status outside ready set" {
  let report = multitarget_suite_policy_report_from_json(
    ready_suite_json().replace(
      old="\"target\":\"windows-npcap\",\"status\":\"needs-interface\"",
      new="\"target\":\"windows-npcap\",\"status\":\"blocked\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.target_policy_failure_count > 0)
}

///|
test "multitarget suite policy rejects embedded target that is not blocked" {
  let report = multitarget_suite_policy_report_from_json(
    ready_suite_json().replace(
      old="\"target\":\"stm32-threadx\",\"status\":\"blocked\"",
      new="\"target\":\"stm32-threadx\",\"status\":\"ready\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.target_policy_failure_count > 0)
}

///|
test "multitarget suite policy rejects threadx handoff status mismatch" {
  let report = multitarget_suite_policy_report_from_json(
    ready_suite_json().replace(
      old="\"status\":\"blocked-template-ready\",\"plan_path\":\"_build/threadx.json\"",
      new="\"status\":\"complete\",\"plan_path\":\"_build/threadx.json\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.threadx_policy_failure_count > 0)
}

///|
test "multitarget suite policy rejects missing command" {
  let report = multitarget_suite_policy_report_from_json(
    ready_suite_json().replace(
      old="\"name\":\"threadx board evidence handoff checker\"",
      new="\"name\":\"threadx board evidence typo\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "multitarget suite policy rejects command exit failure" {
  let report = multitarget_suite_policy_report_from_json(
    ready_suite_json().replace(old="\"exit_code\":0", new="\"exit_code\":1"),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "multitarget suite policy rejects missing artifact label" {
  let report = multitarget_suite_policy_report_from_json(
    ready_suite_json().replace(
      old=artifact_json("linux-raw target handoff plan"),
      new=artifact_json("linux-raw typo"),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "multitarget suite digest fact policy accepts matching source and external facts" {
  let report = multitarget_suite_digest_fact_policy_report_from_json(
    ready_suite_json(),
    digest_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, multitarget_suite_digest_fact_policy_schema())
  assert_eq(report.suite_schema, multitarget_suite_policy_schema())
  assert_eq(report.digest_source_line_count, 9)
  assert_eq(report.digest_source_shape_failure_count, 0)
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_plan_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "multitarget suite digest fact policy rejects target digest mismatch" {
  let report = multitarget_suite_digest_fact_policy_report_from_json(
    ready_suite_json(),
    {
      windows_npcap_plan_sha256: "sha",
      windows_npcap_plan_digest: "windows-npcap-digest",
      linux_raw_plan_sha256: "sha",
      linux_raw_plan_digest: "stale-digest",
      stm32_threadx_plan_sha256: "sha",
      stm32_threadx_plan_digest: "stm32-threadx-digest",
      threadx_handoff_plan_sha256: "sha",
      threadx_handoff_plan_digest: "threadx-digest",
      commands_text_sha256: "sha",
    },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 1)
}

///|
test "multitarget suite digest fact policy rejects threadx hash mismatch" {
  let report = multitarget_suite_digest_fact_policy_report_from_json(
    ready_suite_json(),
    {
      windows_npcap_plan_sha256: "sha",
      windows_npcap_plan_digest: "windows-npcap-digest",
      linux_raw_plan_sha256: "sha",
      linux_raw_plan_digest: "linux-raw-digest",
      stm32_threadx_plan_sha256: "sha",
      stm32_threadx_plan_digest: "stm32-threadx-digest",
      threadx_handoff_plan_sha256: "stale-sha",
      threadx_handoff_plan_digest: "threadx-digest",
      commands_text_sha256: "sha",
    },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 1)
}

///|
test "multitarget suite digest fact policy rejects stale digest source text" {
  let report = multitarget_suite_digest_fact_policy_report_from_json(
    ready_suite_json().replace(
      old="target_digest=windows-npcap|needs-interface|sha|windows-npcap-digest",
      new="target_digest=windows-npcap|needs-interface|sha|stale-digest",
    ),
    digest_facts(),
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_line_count, 9)
  assert_eq(report.digest_source_mismatch_count, 1)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
}

///|
fn ready_suite_json() -> String {
  suite_json(status="handoff-suite-ready")
}

///|
fn failed_suite_json() -> String {
  suite_json(status="failed")
}

///|
fn suite_json(status~ : String) -> String {
  let digest_source = suite_digest_source_json(status)
  "{" +
  "\"schema\":\"lockwire.multitarget-link-evidence-handoff-suite.v1\"," +
  "\"status\":\"\{status}\"," +
  "\"target_count\":3," +
  "\"targets\":[" +
  target_json("windows-npcap", "needs-interface") +
  "," +
  target_json("linux-raw", "needs-interface") +
  "," +
  target_json("stm32-threadx", "blocked") +
  "]," +
  "\"board_id\":\"<STM32_THREADX_BOARD_ID>\"," +
  "\"executes_live_io\":false," +
  "\"may_open_device_now\":false," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/suite\"," +
  "\"summary_path\":\"_build/suite/multitarget.json\"," +
  "\"commands_text_path\":\"_build/suite/commands.txt\"," +
  "\"commands_text_sha256\":\"sha\"," +
  "\"threadx_board_evidence_handoff\":{" +
  "\"status\":\"blocked-template-ready\"," +
  "\"plan_path\":\"_build/threadx.json\"," +
  "\"plan_sha256\":\"sha\"," +
  "\"plan_digest\":\"threadx-digest\"," +
  "\"plan_command_exit_code\":0," +
  "\"check_command_exit_code\":0," +
  "\"executes_live_io\":false," +
  "\"may_open_device_now\":false" +
  "}," +
  "\"commands\":[" +
  command_json("target windows-npcap handoff plan") +
  "," +
  command_json("target windows-npcap handoff checker") +
  "," +
  command_json("target linux-raw handoff plan") +
  "," +
  command_json("target linux-raw handoff checker") +
  "," +
  command_json("target stm32-threadx handoff plan") +
  "," +
  command_json("target stm32-threadx handoff checker") +
  "," +
  command_json("threadx board evidence handoff plan") +
  "," +
  command_json("threadx board evidence handoff checker") +
  "]," +
  "\"artifacts\":[" +
  artifact_json("multitarget suite commands text") +
  "," +
  artifact_json("windows-npcap target handoff plan") +
  "," +
  artifact_json("linux-raw target handoff plan") +
  "," +
  artifact_json("stm32-threadx target handoff plan") +
  "," +
  artifact_json("threadx board evidence handoff plan") +
  "]," +
  "\"plan_digest\":\"suite-digest\"," +
  "\"digest_source\":\"\{digest_source}\"" +
  "}"
}

///|
fn digest_facts() -> MultitargetSuiteDigestFacts {
  {
    windows_npcap_plan_sha256: "sha",
    windows_npcap_plan_digest: "windows-npcap-digest",
    linux_raw_plan_sha256: "sha",
    linux_raw_plan_digest: "linux-raw-digest",
    stm32_threadx_plan_sha256: "sha",
    stm32_threadx_plan_digest: "stm32-threadx-digest",
    threadx_handoff_plan_sha256: "sha",
    threadx_handoff_plan_digest: "threadx-digest",
    commands_text_sha256: "sha",
  }
}

///|
fn suite_digest_source_json(status : String) -> String {
  let target_digest = [
    target_digest_source_line("windows-npcap", "needs-interface"),
    target_digest_source_line("linux-raw", "needs-interface"),
    target_digest_source_line("stm32-threadx", "blocked"),
  ].join("\\u000a")
  [
    "schema=lockwire.multitarget-link-evidence-handoff-suite.v1",
    "status=\{status}",
    "board_id=<STM32_THREADX_BOARD_ID>",
    "target_digest=\{target_digest}",
    "threadx_sha256=sha",
    "threadx_digest=threadx-digest",
    "commands_sha256=sha",
  ].join("\\u000a")
}

///|
fn target_digest_source_line(target : String, status : String) -> String {
  "\{target}|\{status}|sha|\{target}-digest"
}

///|
fn target_json(target : String, status : String) -> String {
  "{\"target\":\"\{target}\"," +
  "\"status\":\"\{status}\"," +
  "\"plan_path\":\"_build/\{target}.json\"," +
  "\"plan_sha256\":\"sha\"," +
  "\"plan_digest\":\"\{target}-digest\"," +
  "\"plan_command_exit_code\":0," +
  "\"check_command_exit_code\":0," +
  "\"executes_live_io\":false," +
  "\"may_open_device_now\":false}"
}

///|
fn command_json(name : String) -> String {
  "{\"name\":\"\{name}\"," +
  "\"exit_code\":0," +
  "\"stdout_path\":\"_build/suite/\{name}.stdout.txt\"," +
  "\"stdout_bytes\":1," +
  "\"stdout_sha256\":\"sha\"," +
  "\"stderr_path\":\"_build/suite/\{name}.stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha\"}"
}

///|
fn artifact_json(label : String) -> String {
  "{\"label\":\"\{label}\"," +
  "\"path\":\"_build/suite/\{label}\"," +
  "\"present\":true," +
  "\"bytes\":1," +
  "\"sha256\":\"sha\"}"
}
