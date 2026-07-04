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
test "multitarget suite file fact policy accepts ready facts" {
  let report = multitarget_suite_file_fact_policy_report_from_json(
    ready_suite_json(),
    suite_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, multitarget_suite_file_fact_policy_schema())
  assert_eq(report.suite_schema, multitarget_suite_policy_schema())
  assert_eq(report.status, "handoff-suite-ready")
  assert_eq(report.target_count, 3)
  assert_eq(report.command_count, 8)
  assert_eq(report.artifact_count, 5)
  assert_eq(report.commands_text_line_count, 8)
  assert_eq(report.target_plan_fact_count, 3)
  assert_eq(report.expected_command_stream_fact_count, 16)
  assert_eq(report.command_stream_fact_count, 16)
  assert_eq(report.artifact_fact_count, 5)
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_mismatch_count, 0)
  assert_eq(report.target_plan_file_fact_mismatch_count, 0)
  assert_eq(report.threadx_handoff_file_fact_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_plan_digest_sha256)
  assert_true(!report.replaces_stdout_pass_tokens)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "multitarget suite file fact policy rejects commands text hash drift" {
  let report = multitarget_suite_file_fact_policy_report_from_json(
    ready_suite_json(),
    suite_file_facts(commands_text_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
}

///|
test "multitarget suite file fact policy rejects commands text line drift" {
  let lines = multitarget_suite_command_lines()
  lines[6] = "powershell stale threadx board evidence handoff plan"
  let report = multitarget_suite_file_fact_policy_report_from_json(
    ready_suite_json(),
    suite_file_facts(commands_text_lines=lines),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_count, 8)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "multitarget suite file fact policy rejects commands text line count drift" {
  let report = multitarget_suite_file_fact_policy_report_from_json(
    ready_suite_json(),
    suite_file_facts(commands_text_lines=[
      "powershell target windows-npcap handoff plan", "powershell target windows-npcap handoff checker",
    ]),
  )
  assert_true(!report.passes())
  assert_eq(report.command_count, 8)
  assert_eq(report.commands_text_line_count, 2)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "multitarget suite file fact policy rejects target plan digest drift" {
  let report = multitarget_suite_file_fact_policy_report_from_json(
    ready_suite_json(),
    suite_file_facts(linux_raw_digest="stale-digest"),
  )
  assert_true(!report.passes())
  assert_true(report.target_plan_file_fact_mismatch_count > 0)
}

///|
test "multitarget suite file fact policy rejects target live flag drift" {
  let report = multitarget_suite_file_fact_policy_report_from_json(
    ready_suite_json(),
    suite_file_facts(windows_executes_live_io=true),
  )
  assert_true(!report.passes())
  assert_true(report.target_plan_file_fact_mismatch_count > 0)
}

///|
test "multitarget suite file fact policy rejects threadx status drift" {
  let report = multitarget_suite_file_fact_policy_report_from_json(
    ready_suite_json(),
    suite_file_facts(threadx_status="complete"),
  )
  assert_true(!report.passes())
  assert_true(report.threadx_handoff_file_fact_mismatch_count > 0)
}

///|
test "multitarget suite file fact policy rejects command stream drift" {
  let report = multitarget_suite_file_fact_policy_report_from_json(
    ready_suite_json(),
    suite_file_facts(command_stdout_bytes=2),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "multitarget suite file fact policy rejects missing checker pass marker" {
  let report = multitarget_suite_file_fact_policy_report_from_json(
    ready_suite_json(),
    suite_file_facts(checker_pass_marker=false),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "multitarget suite file fact policy rejects artifact hash drift" {
  let report = multitarget_suite_file_fact_policy_report_from_json(
    ready_suite_json(),
    suite_file_facts(artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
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

///|
fn suite_file_facts(
  commands_text_sha256? : String = "sha",
  windows_sha256? : String = "sha",
  windows_digest? : String = "windows-npcap-digest",
  windows_executes_live_io? : Bool = false,
  linux_raw_sha256? : String = "sha",
  linux_raw_digest? : String = "linux-raw-digest",
  stm32_sha256? : String = "sha",
  stm32_digest? : String = "stm32-threadx-digest",
  threadx_sha256? : String = "sha",
  threadx_digest? : String = "threadx-digest",
  threadx_status? : String = "blocked-template-ready",
  command_stdout_bytes? : Int = 1,
  checker_pass_marker? : Bool = true,
  artifact_sha256? : String = "sha",
  commands_text_lines? : Array[String] = multitarget_suite_command_lines(),
) -> MultitargetSuiteFileFacts {
  {
    commands_text_fact: suite_file_fact(
      "multitarget suite commands text", "_build/suite/commands.txt", true, 1, commands_text_sha256,
    ),
    commands_text_lines,
    target_plan_facts: [
      target_plan_fact(
        "windows-npcap", "_build/windows-npcap.json", windows_sha256, windows_digest,
        windows_executes_live_io,
      ),
      target_plan_fact(
        "linux-raw", "_build/linux-raw.json", linux_raw_sha256, linux_raw_digest,
        false,
      ),
      target_plan_fact(
        "stm32-threadx", "_build/stm32-threadx.json", stm32_sha256, stm32_digest,
        false,
      ),
    ],
    threadx_handoff_fact: {
      label: "threadx board evidence handoff plan",
      path: "_build/threadx.json",
      present: true,
      bytes: 1,
      sha256: threadx_sha256,
      digest: threadx_digest,
      status: threadx_status,
      executes_live_io: false,
      may_open_device_now: false,
    },
    command_stream_facts: suite_command_stream_facts(
      command_stdout_bytes, checker_pass_marker,
    ),
    artifact_facts: [
      suite_file_fact(
        "multitarget suite commands text", "_build/suite/multitarget suite commands text",
        true, 1, artifact_sha256,
      ),
      suite_file_fact(
        "windows-npcap target handoff plan", "_build/suite/windows-npcap target handoff plan",
        true, 1, artifact_sha256,
      ),
      suite_file_fact(
        "linux-raw target handoff plan", "_build/suite/linux-raw target handoff plan",
        true, 1, artifact_sha256,
      ),
      suite_file_fact(
        "stm32-threadx target handoff plan", "_build/suite/stm32-threadx target handoff plan",
        true, 1, artifact_sha256,
      ),
      suite_file_fact(
        "threadx board evidence handoff plan", "_build/suite/threadx board evidence handoff plan",
        true, 1, artifact_sha256,
      ),
    ],
  }
}

///|
fn multitarget_suite_command_lines() -> Array[String] {
  [
    "powershell -ExecutionPolicy Bypass -File scripts\\link-readiness-handoff-target-plan.ps1 -Target windows-npcap -OutDir _build/suite\\target-handoffs -Mode send-capture -TimeoutMs 100 -Attempts 3 -Filter \"ether proto 0x88b5\" -Ethertype 0x88b5 -PayloadHex \"de ad be ef\"",
    "powershell -ExecutionPolicy Bypass -File scripts\\check-link-readiness-handoff-target-plan.ps1 -PlanPath _build/suite\\target-handoffs\\windows-npcap\\link-readiness-handoff-target-plan.json -Target windows-npcap -RequireNoLiveExecution -RequireHostCommands",
    "powershell -ExecutionPolicy Bypass -File scripts\\link-readiness-handoff-target-plan.ps1 -Target linux-raw -OutDir _build/suite\\target-handoffs -Mode send-capture -TimeoutMs 100 -Attempts 3 -Filter \"ether proto 0x88b5\" -Ethertype 0x88b5 -PayloadHex \"de ad be ef\"",
    "powershell -ExecutionPolicy Bypass -File scripts\\check-link-readiness-handoff-target-plan.ps1 -PlanPath _build/suite\\target-handoffs\\linux-raw\\link-readiness-handoff-target-plan.json -Target linux-raw -RequireNoLiveExecution -RequireHostCommands",
    "powershell -ExecutionPolicy Bypass -File scripts\\link-readiness-handoff-target-plan.ps1 -Target stm32-threadx -OutDir _build/suite\\target-handoffs -Mode send-capture -TimeoutMs 100 -Attempts 3 -Filter \"ether proto 0x88b5\" -Ethertype 0x88b5 -PayloadHex \"de ad be ef\"",
    "powershell -ExecutionPolicy Bypass -File scripts\\check-link-readiness-handoff-target-plan.ps1 -PlanPath _build/suite\\target-handoffs\\stm32-threadx\\link-readiness-handoff-target-plan.json -Target stm32-threadx -RequireNoLiveExecution -RequireBlockedEmbedded",
    "powershell -ExecutionPolicy Bypass -File scripts\\threadx-board-evidence-handoff-plan.ps1 -OutDir _build/suite\\threadx-board-evidence -BoardId \"<STM32_THREADX_BOARD_ID>\"",
    "powershell -ExecutionPolicy Bypass -File scripts\\check-threadx-board-evidence-handoff-plan.ps1 -PlanPath _build/suite\\threadx-board-evidence\\threadx-board-evidence-handoff-plan.json -RequireNoLiveExecution -RequireBlockedTemplate",
  ]
}

///|
fn suite_file_fact(
  label : String,
  path : String,
  present : Bool,
  bytes : Int,
  sha256 : String,
) -> MultitargetSuiteFileFact {
  { label, path, present, bytes, sha256 }
}

///|
fn target_plan_fact(
  target : String,
  path : String,
  sha256 : String,
  digest : String,
  executes_live_io : Bool,
) -> MultitargetSuiteTargetPlanFact {
  {
    target,
    path,
    present: true,
    bytes: 1,
    sha256,
    digest,
    executes_live_io,
    may_open_device_now: false,
  }
}

///|
fn suite_command_stream_facts(
  stdout_bytes : Int,
  checker_pass_marker : Bool,
) -> Array[MultitargetSuiteCommandStreamFact] {
  let facts : Array[MultitargetSuiteCommandStreamFact] = []
  for
    name in [
      "target windows-npcap handoff plan", "target windows-npcap handoff checker",
      "target linux-raw handoff plan", "target linux-raw handoff checker", "target stm32-threadx handoff plan",
      "target stm32-threadx handoff checker", "threadx board evidence handoff plan",
      "threadx board evidence handoff checker",
    ] {
    facts.push(
      suite_command_stream_fact(
        name,
        "stdout",
        stdout_bytes,
        "sha",
        name.contains("checker") && checker_pass_marker,
      ),
    )
    facts.push(suite_command_stream_fact(name, "stderr", 0, "sha", false))
  }
  facts
}

///|
fn suite_command_stream_fact(
  command_name : String,
  stream : String,
  bytes : Int,
  sha256 : String,
  pass_marker_present : Bool,
) -> MultitargetSuiteCommandStreamFact {
  {
    command_name,
    stream,
    path: "_build/suite/\{command_name}.\{stream}.txt",
    present: true,
    bytes,
    sha256,
    pass_marker_present,
  }
}
