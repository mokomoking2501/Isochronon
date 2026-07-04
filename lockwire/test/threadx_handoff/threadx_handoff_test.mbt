///|
test "threadx board evidence handoff policy accepts blocked no-live handoff" {
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
  )
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, threadx_board_evidence_handoff_policy_schema())
  assert_eq(report.target, "stm32-threadx")
  assert_eq(report.status, "blocked-template-ready")
  assert_eq(report.board_id, "board-a")
  assert_eq(report.requirement_count, 10)
  assert_eq(report.blocked_count, 10)
  assert_eq(report.command_count, 3)
  assert_eq(report.check_count, 2)
  assert_eq(report.artifact_count, 6)
  assert_true(!report.executes_live_io)
  assert_true(!report.may_open_device_now)
  assert_true(!report.live_evidence_present)
  assert_true(report.policy_requires_blocked_plan)
  assert_true(report.policy_requires_no_live_evidence)
  assert_true(report.policy_complete_evidence_checker_is_future_only)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_plan_digest)
  assert_true(!report.replaces_stdout_pass_tokens)
  assert_true(!report.compiles_threadx_bsp)
  assert_true(!report.flashes_board)
  assert_true(!report.live_io_evidence)
}

///|
test "threadx board evidence handoff policy rejects failed by default" {
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="failed"),
  )
  assert_true(!report.passes())
  assert_true(report.status_policy_failure_count > 0)
}

///|
test "threadx board evidence handoff policy can allow failed status" {
  let requirement : ThreadxBoardEvidenceHandoffPolicyRequirement = {
    require_blocked_template: false,
    require_no_live_execution: true,
  }
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="failed"),
    requirement~,
  )
  assert_true(report.passes())
}

///|
test "threadx board evidence handoff policy rejects live flags" {
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready").replace(
      old="\"may_open_device_now\":false",
      new="\"may_open_device_now\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "threadx board evidence handoff policy rejects requirement count drift" {
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready").replace(
      old="\"requirement_count\":10",
      new="\"requirement_count\":9",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.count_policy_failure_count > 0)
}

///|
test "threadx board evidence handoff policy rejects missing template check flag" {
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready").replace(
      old=",\"-Check\"",
      new="",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "threadx board evidence handoff policy rejects dangerous args" {
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready").replace(
      old="\"-RequireNoLiveEvidence\"",
      new="\"-EncodedCommand\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "threadx board evidence handoff policy rejects complete checker drift" {
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready").replace(
      old="\"requires_complete_evidence_package\":true",
      new="\"requires_complete_evidence_package\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "threadx board evidence handoff policy rejects failed check record" {
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready").replace(
      old="\"exit_code\":0,\"stdout_path\":\"_build/template.stdout.txt\"",
      new="\"exit_code\":1,\"stdout_path\":\"_build/template.stdout.txt\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.check_record_shape_failure_count > 0)
}

///|
test "threadx board evidence handoff policy rejects missing artifact label" {
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready").replace(
      old="\"blocked checker stderr\"",
      new="\"unknown artifact\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "threadx board evidence handoff policy rejects policy drift" {
  let report = threadx_board_evidence_handoff_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready").replace(
      old="\"complete_evidence_checker_is_future_only\":true",
      new="\"complete_evidence_checker_is_future_only\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.policy_shape_failure_count > 0)
}

///|
test "threadx board evidence handoff digest fact policy accepts matching source and facts" {
  let report = threadx_board_evidence_handoff_digest_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    digest_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    threadx_board_evidence_handoff_digest_fact_policy_schema(),
  )
  assert_eq(
    report.handoff_schema,
    threadx_board_evidence_handoff_policy_schema(),
  )
  assert_eq(report.target, "stm32-threadx")
  assert_eq(report.digest_source_line_count, 9)
  assert_eq(report.digest_source_shape_failure_count, 0)
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_plan_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.compiles_threadx_bsp)
  assert_true(!report.flashes_board)
  assert_true(!report.live_io_evidence)
}

///|
test "threadx board evidence handoff digest fact policy rejects source summary hash mismatch" {
  let report = threadx_board_evidence_handoff_digest_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    {
      commands_text_sha256: "sha-commands",
      source_summary_sha256: "stale-sha",
      source_summary_digest: "digest-summary",
      template_stdout_sha256: "sha-_build/template.stdout.txt",
      blocked_check_stdout_sha256: "sha-_build/check.stdout.txt",
    },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_fact_mismatch_count, 1)
}

///|
test "threadx board evidence handoff digest fact policy rejects stdout hash mismatch" {
  let report = threadx_board_evidence_handoff_digest_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    {
      commands_text_sha256: "sha-commands",
      source_summary_sha256: "sha-summary",
      source_summary_digest: "digest-summary",
      template_stdout_sha256: "stale-sha",
      blocked_check_stdout_sha256: "sha-_build/check.stdout.txt",
    },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_fact_mismatch_count, 1)
}

///|
test "threadx board evidence handoff digest fact policy rejects stale digest source text" {
  let report = threadx_board_evidence_handoff_digest_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready").replace(
      old="commands_sha256=sha-commands",
      new="commands_sha256=stale-sha",
    ),
    digest_facts(),
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_line_count, 9)
  assert_eq(report.digest_source_mismatch_count, 1)
  assert_eq(report.cross_file_fact_mismatch_count, 0)
}

///|
test "threadx board evidence handoff file fact policy accepts blocked facts" {
  let report = threadx_board_evidence_handoff_file_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    file_facts(),
  )
  assert_eq(
    report.schema,
    threadx_board_evidence_handoff_file_fact_policy_schema(),
  )
  assert_eq(
    report.handoff_schema,
    threadx_board_evidence_handoff_policy_schema(),
  )
  assert_eq(report.target, "stm32-threadx")
  assert_eq(report.status, "blocked-template-ready")
  assert_eq(report.command_count, 3)
  assert_eq(report.commands_text_line_count, 3)
  assert_eq(report.check_count, 2)
  assert_eq(report.artifact_count, 6)
  assert_eq(report.expected_check_stream_fact_count, 4)
  assert_eq(report.check_stream_fact_count, 4)
  assert_eq(report.artifact_fact_count, 6)
  assert_eq(report.source_summary_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_mismatch_count, 0)
  assert_eq(report.check_stream_fact_mismatch_count, 0)
  assert_eq(report.checker_stdout_marker_failure_count, 0)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_plan_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.compiles_threadx_bsp)
  assert_true(!report.flashes_board)
  assert_true(!report.live_io_evidence)
  assert_true(report.passes())
}

///|
test "threadx board evidence handoff file fact policy rejects source summary drift" {
  let report = threadx_board_evidence_handoff_file_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    file_facts(source_summary_digest="stale-digest"),
  )
  assert_true(!report.passes())
  assert_true(report.source_summary_file_fact_mismatch_count > 0)
}

///|
test "threadx board evidence handoff file fact policy rejects commands text hash drift" {
  let report = threadx_board_evidence_handoff_file_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    file_facts(commands_text_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
}

///|
test "threadx board evidence handoff file fact policy rejects commands text line drift" {
  let lines = threadx_handoff_command_lines()
  lines[1] = "powershell scripts\\check-threadx-board-evidence-summary-stale.ps1"
  let report = threadx_board_evidence_handoff_file_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    file_facts(commands_text_lines=lines),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_count, 3)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "threadx board evidence handoff file fact policy rejects commands text line count drift" {
  let report = threadx_board_evidence_handoff_file_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    file_facts(commands_text_lines=[
      "powershell scripts\\threadx-board-evidence-summary-template.ps1", "powershell scripts\\check-threadx-board-evidence-summary.ps1",
    ]),
  )
  assert_true(!report.passes())
  assert_eq(report.command_count, 3)
  assert_eq(report.commands_text_line_count, 2)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "threadx board evidence handoff file fact policy rejects check stream drift" {
  let report = threadx_board_evidence_handoff_file_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    file_facts(template_stdout_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.check_stream_fact_mismatch_count > 0)
}

///|
test "threadx board evidence handoff file fact policy rejects missing blocked checker pass marker" {
  let report = threadx_board_evidence_handoff_file_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    file_facts(blocked_check_stdout="threadx_board_evidence_summary_check=FAIL"),
  )
  assert_true(!report.passes())
  assert_true(report.checker_stdout_marker_failure_count > 0)
}

///|
test "threadx board evidence handoff file fact policy rejects artifact hash drift" {
  let report = threadx_board_evidence_handoff_file_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    file_facts(artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "threadx board evidence handoff file fact policy rejects source live evidence drift" {
  let report = threadx_board_evidence_handoff_file_fact_policy_report_from_json(
    threadx_handoff_json(status="blocked-template-ready"),
    file_facts(source_summary_live_evidence_present=true),
  )
  assert_true(!report.passes())
  assert_true(report.source_summary_file_fact_mismatch_count > 0)
}

///|
fn threadx_handoff_json(status~ : String) -> String {
  let requirement_count = @hal.threadx_evidence_requirements().length()
  let digest_source = digest_source_json(status)
  "{" +
  "\"schema\":\"lockwire.threadx-board-evidence-handoff.v1\"," +
  "\"target\":\"stm32-threadx\"," +
  "\"status\":\"\{status}\"," +
  "\"board_id\":\"board-a\"," +
  "\"executes_live_io\":false," +
  "\"may_open_device_now\":false," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/threadx-handoff\"," +
  "\"plan_path\":\"_build/threadx-handoff/plan.json\"," +
  "\"commands_text_path\":\"_build/threadx-handoff/commands.txt\"," +
  "\"commands_text_sha256\":\"sha-commands\"," +
  "\"source_summary_path\":\"_build/threadx-handoff/board.evidence-summary.json\"," +
  "\"source_summary_sha256\":\"sha-summary\"," +
  "\"source_summary_digest\":\"digest-summary\"," +
  "\"requirement_count\":\{requirement_count}," +
  "\"blocked_count\":\{requirement_count}," +
  "\"live_evidence_present\":false," +
  "\"plan_digest\":\"digest-plan\"," +
  "\"policy\":{" +
  "\"template_script\":\"scripts\\\\threadx-board-evidence-summary-template.ps1\"," +
  "\"summary_checker\":\"scripts\\\\check-threadx-board-evidence-summary.ps1\"," +
  "\"require_blocked_plan\":true," +
  "\"require_no_live_evidence\":true," +
  "\"complete_evidence_checker_is_future_only\":true" +
  "}," +
  "\"commands\":[" +
  command_json(
    "threadx board evidence summary template",
    "scripts\\threadx-board-evidence-summary-template.ps1",
    false,
    [
      "-ExecutionPolicy", "Bypass", "-File", "scripts\\threadx-board-evidence-summary-template.ps1",
      "-OutDir", "_build/evidence", "-BoardId", "board-a", "-Check",
    ],
  ) +
  "," +
  command_json(
    "threadx blocked board evidence summary checker",
    "scripts\\check-threadx-board-evidence-summary.ps1",
    false,
    [
      "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-threadx-board-evidence-summary.ps1",
      "-SummaryPath", "_build/evidence/board.evidence-summary.json", "-RequireBlockedPlan",
      "-RequireNoLiveEvidence",
    ],
  ) +
  "," +
  command_json(
    "threadx complete board evidence summary checker",
    "scripts\\check-threadx-board-evidence-summary.ps1",
    true,
    [
      "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-threadx-board-evidence-summary.ps1",
      "-SummaryPath", "_build/evidence/board.evidence-summary.json", "-RequireCompleteEvidence",
    ],
  ) +
  "]," +
  "\"checks\":[" +
  check_json(
    "threadx board evidence summary template", "_build/template.stdout.txt", "_build/template.stderr.txt",
  ) +
  "," +
  check_json(
    "threadx blocked board evidence summary checker", "_build/check.stdout.txt",
    "_build/check.stderr.txt",
  ) +
  "]," +
  "\"artifacts\":[" +
  artifact_json("threadx board evidence summary") +
  "," +
  artifact_json("threadx handoff commands text") +
  "," +
  artifact_json("template stdout") +
  "," +
  artifact_json("template stderr") +
  "," +
  artifact_json("blocked checker stdout") +
  "," +
  artifact_json("blocked checker stderr") +
  "]," +
  "\"digest_source\":\"\{digest_source}\"" +
  "}"
}

///|
fn digest_facts() -> ThreadxBoardEvidenceHandoffDigestFacts {
  {
    commands_text_sha256: "sha-commands",
    source_summary_sha256: "sha-summary",
    source_summary_digest: "digest-summary",
    template_stdout_sha256: "sha-_build/template.stdout.txt",
    blocked_check_stdout_sha256: "sha-_build/check.stdout.txt",
  }
}

///|
fn file_facts(
  source_summary_digest? : String = "digest-summary",
  source_summary_live_evidence_present? : Bool = false,
  commands_text_sha256? : String = "sha-commands",
  commands_text_lines? : Array[String] = threadx_handoff_command_lines(),
  template_stdout_sha256? : String = "sha-_build/template.stdout.txt",
  blocked_check_stdout? : String = "threadx_board_evidence_summary_check=PASS",
  artifact_sha256? : String = "",
) -> ThreadxBoardEvidenceHandoffFileFacts {
  {
    commands_text_fact: file_fact(
      "threadx handoff commands text", "_build/threadx-handoff/commands.txt", true,
      1, commands_text_sha256,
    ),
    commands_text_lines,
    source_summary_fact: source_summary_fact(
      source_summary_digest~,
      source_summary_live_evidence_present~,
    ),
    check_stream_facts: [
      check_stream_fact(
        "threadx board evidence summary template", "stdout", "_build/template.stdout.txt",
        1, template_stdout_sha256, "template_ok",
      ),
      check_stream_fact(
        "threadx board evidence summary template", "stderr", "_build/template.stderr.txt",
        0, "sha-_build/template.stderr.txt", "",
      ),
      check_stream_fact(
        "threadx blocked board evidence summary checker", "stdout", "_build/check.stdout.txt",
        1, "sha-_build/check.stdout.txt", blocked_check_stdout,
      ),
      check_stream_fact(
        "threadx blocked board evidence summary checker", "stderr", "_build/check.stderr.txt",
        0, "sha-_build/check.stderr.txt", "",
      ),
    ],
    artifact_facts: artifact_facts(artifact_sha256),
  }
}

///|
fn source_summary_fact(
  source_summary_digest~ : String,
  source_summary_live_evidence_present~ : Bool,
) -> ThreadxBoardEvidenceHandoffSourceSummaryFact {
  {
    label: "threadx board evidence summary",
    path: "_build/threadx-handoff/board.evidence-summary.json",
    present: true,
    bytes: 1,
    sha256: "sha-summary",
    digest: source_summary_digest,
    schema: "lockwire.threadx-board-evidence-summary.v1",
    target: "stm32-threadx",
    live_evidence_present: source_summary_live_evidence_present,
  }
}

///|
fn file_fact(
  label : String,
  path : String,
  present : Bool,
  bytes : Int,
  sha256 : String,
) -> ThreadxBoardEvidenceHandoffFileFact {
  { label, path, present, bytes, sha256 }
}

///|
fn threadx_handoff_command_lines() -> Array[String] {
  [
    "powershell scripts\\threadx-board-evidence-summary-template.ps1", "powershell scripts\\check-threadx-board-evidence-summary.ps1",
    "powershell scripts\\check-threadx-board-evidence-summary.ps1",
  ]
}

///|
fn check_stream_fact(
  check_name : String,
  stream : String,
  path : String,
  bytes : Int,
  sha256 : String,
  text : String,
) -> ThreadxBoardEvidenceHandoffCheckStreamFact {
  { check_name, stream, path, present: true, bytes, sha256, text }
}

///|
fn artifact_facts(
  artifact_sha256 : String,
) -> Array[ThreadxBoardEvidenceHandoffFileFact] {
  let summary_sha = if artifact_sha256 == "" {
    "sha-threadx board evidence summary"
  } else {
    artifact_sha256
  }
  [
    file_fact(
      "threadx board evidence summary", "_build/threadx board evidence summary",
      true, 1, summary_sha,
    ),
    file_fact(
      "threadx handoff commands text", "_build/threadx handoff commands text", true,
      1, "sha-threadx handoff commands text",
    ),
    file_fact(
      "template stdout", "_build/template stdout", true, 1, "sha-template stdout",
    ),
    file_fact(
      "template stderr", "_build/template stderr", true, 1, "sha-template stderr",
    ),
    file_fact(
      "blocked checker stdout", "_build/blocked checker stdout", true, 1, "sha-blocked checker stdout",
    ),
    file_fact(
      "blocked checker stderr", "_build/blocked checker stderr", true, 1, "sha-blocked checker stderr",
    ),
  ]
}

///|
fn digest_source_json(status : String) -> String {
  [
    "schema=lockwire.threadx-board-evidence-handoff.v1",
    "target=stm32-threadx",
    "status=\{status}",
    "board_id=board-a",
    "summary_sha256=sha-summary",
    "summary_digest=digest-summary",
    "commands_sha256=sha-commands",
    "template_stdout_sha256=sha-_build/template.stdout.txt",
    "blocked_check_stdout_sha256=sha-_build/check.stdout.txt",
  ].join("\\u000a")
}

///|
fn command_json(
  name : String,
  expected_file : String,
  complete : Bool,
  args : Array[String],
) -> String {
  "{\"name\":\"\{name}\"," +
  "\"purpose\":\"test\"," +
  "\"may_open_device_when_run\":false," +
  "\"executes_now\":false," +
  "\"requires_complete_evidence_package\":\{bool_json(complete)}," +
  "\"args\":[\{args_json(args)}]," +
  "\"command_line\":\"powershell \{json_escape(expected_file)}\"}"
}

///|
fn check_json(name : String, stdout : String, stderr : String) -> String {
  "{\"name\":\"\{name}\"," +
  "\"exit_code\":0," +
  "\"stdout_path\":\"\{stdout}\"," +
  "\"stdout_bytes\":1," +
  "\"stdout_sha256\":\"sha-\{stdout}\"," +
  "\"stderr_path\":\"\{stderr}\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha-\{stderr}\"}"
}

///|
fn artifact_json(label : String) -> String {
  "{\"label\":\"\{label}\"," +
  "\"path\":\"_build/\{label}\"," +
  "\"present\":true," +
  "\"bytes\":1," +
  "\"sha256\":\"sha-\{label}\"}"
}

///|
fn args_json(args : ArrayView[String]) -> String {
  let mut text = ""
  let mut first = true
  for arg in args {
    if first {
      first = false
    } else {
      text = text + ","
    }
    text = text + "\"\{json_escape(arg)}\""
  }
  text
}

///|
fn json_escape(text : String) -> String {
  text.replace(old="\\", new="\\\\").replace(old="\"", new="\\\"")
}

///|
fn bool_json(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
