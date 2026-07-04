///|
test "bottom-layer intake closeout policy accepts blocked no-live closeout" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    blocked_closeout_json(),
    requirement=bottom_layer_live_intake_closeout_blocked_requirement(),
  )
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, bottom_layer_live_intake_closeout_policy_schema())
  assert_eq(report.closeout_status, "blocked-missing-live-evidence")
  assert_eq(report.command_count, 2)
  assert_eq(report.artifact_count, 3)
  assert_true(!report.executes_live_io)
  assert_true(!report.may_open_device_now)
  assert_true(report.live_execution_delegated_to_operator)
  assert_true(!report.live_evidence_verified)
  assert_true(report.transcript_present)
  assert_eq(report.transcript_status, "pending-operator-evidence")
  assert_true(report.completion_present)
  assert_eq(report.completion_status, "blocked-missing-evidence")
  assert_true(report.completion_summary_path_matches_request)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_cross_file_digest)
  assert_true(!report.replaces_stdout_pass_tokens)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer intake closeout policy accepts complete closeout when required" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    complete_closeout_json(),
    requirement=bottom_layer_live_intake_closeout_complete_requirement(),
  )
  assert_true(report.passes())
  assert_eq(report.closeout_status, "complete")
  assert_true(report.live_evidence_verified)
  assert_eq(report.transcript_status, "complete-transcript")
  assert_eq(report.completion_status, "complete")
}

///|
test "bottom-layer intake closeout policy rejects blocked when complete is required" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    blocked_closeout_json(),
    requirement=bottom_layer_live_intake_closeout_complete_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.status_policy_failure_count > 0)
}

///|
test "bottom-layer intake closeout policy rejects complete when blocked is required" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    complete_closeout_json(),
    requirement=bottom_layer_live_intake_closeout_blocked_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.status_policy_failure_count > 0)
}

///|
test "bottom-layer intake closeout policy rejects failed status by default" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    failed_closeout_json(),
  )
  assert_true(!report.passes())
  assert_true(report.status_policy_failure_count > 0)
}

///|
test "bottom-layer intake closeout policy can allow failed status" {
  let requirement : BottomLayerLiveIntakeCloseoutPolicyRequirement = {
    allow_failed: true,
    require_complete: false,
    require_blocked: false,
    require_no_live_execution: true,
    require_transcript: true,
    require_completion: true,
    require_alignment: true,
  }
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    failed_closeout_json(),
    requirement~,
  )
  assert_true(report.passes())
}

///|
test "bottom-layer intake closeout failed status keeps artifact-specific checker modes" {
  let requirement : BottomLayerLiveIntakeCloseoutPolicyRequirement = {
    allow_failed: true,
    require_complete: false,
    require_blocked: false,
    require_no_live_execution: true,
    require_transcript: true,
    require_completion: true,
    require_alignment: true,
  }
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    complete_closeout_json()
    .replace(
      old="\"closeout_status\":\"complete\"",
      new="\"closeout_status\":\"failed\"",
    )
    .replace(
      old="\"live_evidence_verified\":true",
      new="\"live_evidence_verified\":false",
    ),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.command_shape_failure_count, 0)
  assert_eq(report.transcript_status, "complete-transcript")
  assert_eq(report.completion_status, "complete")
}

///|
test "bottom-layer intake closeout policy rejects live execution flags" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    blocked_closeout_json().replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "bottom-layer intake closeout policy rejects missing transcript when required" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    blocked_closeout_json().replace(
      old="\"present\":true,\"sha256\":\"sha\",\"digest\":\"transcript-digest\"",
      new="\"present\":false,\"sha256\":\"\",\"digest\":\"\"",
    ),
    requirement=bottom_layer_live_intake_closeout_blocked_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.transcript_policy_failure_count > 0)
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "bottom-layer intake closeout policy rejects completion summary mismatch" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    blocked_closeout_json().replace(
      old="\"completion_summary_path_matches_request\":true",
      new="\"completion_summary_path_matches_request\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.alignment_policy_failure_count > 0)
}

///|
test "bottom-layer intake closeout policy rejects command exit failure" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    blocked_closeout_json().replace(
      old="\"exit_code\":0",
      new="\"exit_code\":1",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "bottom-layer intake closeout policy rejects missing checker mode arg" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    blocked_closeout_json().replace(
      old="\"-RequirePendingTemplate\"",
      new="\"-RequireCompleteTranscript\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "bottom-layer intake closeout policy rejects missing artifact label" {
  let report = bottom_layer_live_intake_closeout_policy_report_from_json(
    blocked_closeout_json().replace(
      old=artifact_json("intake closeout commands text", true),
      new=artifact_json("intake commands typo", true),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "bottom-layer intake closeout stdout marker policy accepts checker pass markers" {
  let report = bottom_layer_live_intake_closeout_stdout_marker_policy_report([
    stdout_record(
      "intake_closeout_transcript_check_stdout", "bottom_layer_live_evidence_transcript_check=PASS\n",
    ),
    stdout_record(
      "intake_closeout_completion_check_stdout", "bottom_layer_live_evidence_completion_check=PASS\n",
    ),
  ])
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_live_intake_closeout_stdout_marker_policy_schema(),
  )
  assert_eq(report.record_count, 2)
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 0)
  assert_true(!report.replaces_stdout_file_read)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_cross_file_digest)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer intake closeout stdout marker policy rejects missing transcript marker" {
  let report = bottom_layer_live_intake_closeout_stdout_marker_policy_report([
    stdout_record(
      "intake_closeout_transcript_check_stdout", "bottom_layer_live_evidence_transcript_check=FAIL\n",
    ),
    stdout_record(
      "intake_closeout_completion_check_stdout", "bottom_layer_live_evidence_completion_check=PASS\n",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 1)
}

///|
test "bottom-layer intake closeout stdout marker policy rejects missing completion record" {
  let report = bottom_layer_live_intake_closeout_stdout_marker_policy_report([
    stdout_record(
      "intake_closeout_transcript_check_stdout", "bottom_layer_live_evidence_transcript_check=PASS\n",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 1)
  assert_eq(report.marker_failure_count, 0)
}

///|
test "bottom-layer intake closeout digest fact policy accepts matching source and external digests" {
  let report = bottom_layer_live_intake_closeout_digest_fact_policy_report_from_json(
    blocked_closeout_json(),
    digest_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_live_intake_closeout_digest_fact_policy_schema(),
  )
  assert_eq(
    report.closeout_schema,
    bottom_layer_live_intake_closeout_policy_schema(),
  )
  assert_eq(report.digest_source_line_count, 10)
  assert_eq(report.digest_source_shape_failure_count, 0)
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_closeout_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer intake closeout digest fact policy rejects external transcript digest mismatch" {
  let report = bottom_layer_live_intake_closeout_digest_fact_policy_report_from_json(
    blocked_closeout_json(),
    {
      transcript_digest: "stale-transcript-digest",
      completion_digest: "completion-digest",
    },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 1)
}

///|
test "bottom-layer intake closeout digest fact policy rejects stale digest source text" {
  let report = bottom_layer_live_intake_closeout_digest_fact_policy_report_from_json(
    blocked_closeout_json().replace(
      old="transcript_digest=transcript-digest",
      new="transcript_digest=stale-transcript-digest",
    ),
    digest_facts(),
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_line_count, 10)
  assert_eq(report.digest_source_mismatch_count, 1)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
}

///|
test "bottom-layer intake closeout file fact policy accepts blocked facts" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_live_intake_closeout_file_fact_policy_schema(),
  )
  assert_eq(
    report.closeout_schema,
    bottom_layer_live_intake_closeout_policy_schema(),
  )
  assert_eq(report.closeout_status, "blocked-missing-live-evidence")
  assert_eq(report.command_count, 2)
  assert_eq(report.artifact_count, 3)
  assert_eq(report.expected_command_stream_fact_count, 4)
  assert_eq(report.command_stream_fact_count, 4)
  assert_eq(report.artifact_fact_count, 3)
  assert_eq(report.transcript_file_fact_mismatch_count, 0)
  assert_eq(report.completion_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_count, 2)
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_closeout_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer intake closeout file fact policy accepts complete facts" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    complete_closeout_json(),
    intake_closeout_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.closeout_status, "complete")
  assert_eq(report.command_stream_fact_count, 4)
  assert_eq(report.commands_text_line_count, 2)
  assert_eq(report.commands_text_line_mismatch_count, 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects transcript hash drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(transcript_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.transcript_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects transcript digest drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(transcript_digest="stale-digest"),
  )
  assert_true(!report.passes())
  assert_true(report.transcript_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects transcript path drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(transcript_path="_build/stale-transcript.json"),
  )
  assert_true(!report.passes())
  assert_true(report.transcript_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects completion hash drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    complete_closeout_json(),
    intake_closeout_file_facts(completion_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.completion_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects completion digest drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    complete_closeout_json(),
    intake_closeout_file_facts(completion_digest="stale-digest"),
  )
  assert_true(!report.passes())
  assert_true(report.completion_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects completion path drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    complete_closeout_json(),
    intake_closeout_file_facts(completion_path="_build/stale-completion.json"),
  )
  assert_true(!report.passes())
  assert_true(report.completion_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects commands text hash drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(commands_text_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects commands text path drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(commands_text_path="_build/stale-commands.txt"),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects commands text line drift" {
  let lines = intake_closeout_command_text_lines()
  lines[1] = "powershell stale completion checker"
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(commands_text_lines=lines),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_line_count, 2)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects commands text line count drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(
      commands_text_lines=intake_closeout_command_text_lines_without_last(),
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_line_count, 1)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects command stream drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(command_stdout_bytes=2),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects command stream path drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(command_stream_path="_build/stale-stream.txt"),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects artifact hash drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer intake closeout file fact policy rejects artifact path drift" {
  let report = bottom_layer_live_intake_closeout_file_fact_policy_report_from_json(
    blocked_closeout_json(),
    intake_closeout_file_facts(artifact_path="_build/stale-artifact"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
fn blocked_closeout_json() -> String {
  closeout_json(
    status="blocked-missing-live-evidence",
    transcript_status="pending-operator-evidence",
    completion_status="blocked-missing-evidence",
    live_verified=false,
  )
}

///|
fn complete_closeout_json() -> String {
  closeout_json(
    status="complete",
    transcript_status="complete-transcript",
    completion_status="complete",
    live_verified=true,
  )
}

///|
fn failed_closeout_json() -> String {
  closeout_json(
    status="failed",
    transcript_status="pending-operator-evidence",
    completion_status="blocked-missing-evidence",
    live_verified=false,
  )
}

///|
fn closeout_json(
  status~ : String,
  transcript_status~ : String,
  completion_status~ : String,
  live_verified~ : Bool,
) -> String {
  let digest_source = closeout_digest_source_json(
    status~,
    transcript_status~,
    completion_status~,
  )
  "{" +
  "\"schema\":\"isochronon.bottom-layer-live-evidence-intake-closeout.v1\"," +
  "\"closeout_status\":\"\{status}\"," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/intake-closeout\"," +
  "\"summary_path\":\"_build/intake-closeout/bottom-layer-live-evidence-intake-closeout.json\"," +
  "\"executes_live_io\":false," +
  "\"may_open_device_now\":false," +
  "\"live_execution_delegated_to_operator\":true," +
  "\"live_evidence_verified\":\{bool_json(live_verified)}," +
  "\"transcript\":{" +
  "\"path\":\"_build/transcript/transcript.json\"," +
  "\"present\":true," +
  "\"sha256\":\"sha\"," +
  "\"digest\":\"transcript-digest\"," +
  "\"status\":\"\{transcript_status}\"," +
  "\"check_command_name\":\"bottom-layer live evidence transcript checker\"," +
  "\"check_exit_code\":0" +
  "}," +
  "\"completion\":{" +
  "\"path\":\"_build/completion/completion.json\"," +
  "\"present\":true," +
  "\"sha256\":\"sha\"," +
  "\"digest\":\"completion-digest\"," +
  "\"status\":\"\{completion_status}\"," +
  "\"check_command_name\":\"bottom-layer live evidence completion checker\"," +
  "\"check_exit_code\":0" +
  "}," +
  "\"alignment\":{" +
  "\"request_path\":\"_build/request/request.json\"," +
  "\"request_digest\":\"request-digest\"," +
  "\"expected_completion_summary_path\":\"_build/completion/completion.json\"," +
  "\"expected_completion_summary_resolved_path\":\"C:/repo/_build/completion/completion.json\"," +
  "\"completion_summary_path_matches_request\":true" +
  "}," +
  "\"commands\":[" +
  transcript_command_json(status) +
  "," +
  completion_command_json(status) +
  "]," +
  "\"commands_text_path\":\"_build/intake-closeout/commands.txt\"," +
  "\"commands_text_sha256\":\"sha\"," +
  "\"artifacts\":[" +
  artifact_json("bottom-layer live evidence transcript", true) +
  "," +
  artifact_json("bottom-layer live evidence completion summary", true) +
  "," +
  artifact_json("intake closeout commands text", true) +
  "]," +
  "\"closeout_digest\":\"digest\"," +
  "\"digest_source\":\"\{digest_source}\"" +
  "}"
}

///|
fn closeout_digest_source_json(
  status~ : String,
  transcript_status~ : String,
  completion_status~ : String,
) -> String {
  "schema=isochronon.bottom-layer-live-evidence-intake-closeout.v1\\u000a" +
  "closeout_status=\{status}\\u000a" +
  "transcript_sha256=sha\\u000a" +
  "transcript_digest=transcript-digest\\u000a" +
  "transcript_status=\{transcript_status}\\u000a" +
  "completion_sha256=sha\\u000a" +
  "completion_digest=completion-digest\\u000a" +
  "completion_status=\{completion_status}\\u000a" +
  "expected_completion_matches=True\\u000a" +
  "commands_text_sha256=sha"
}

///|
fn transcript_command_json(status : String) -> String {
  command_json(name="bottom-layer live evidence transcript checker", args=[
    "-ExecutionPolicy",
    "Bypass",
    "-File",
    "scripts\\check-bottom-layer-live-evidence-transcript.ps1",
    "-TranscriptPath",
    "_build/transcript/transcript.json",
    "-RequireNoLiveExecution",
    transcript_mode_arg(status),
    "-RequireRequest",
  ])
}

///|
fn completion_command_json(status : String) -> String {
  command_json(name="bottom-layer live evidence completion checker", args=[
    "-ExecutionPolicy",
    "Bypass",
    "-File",
    "scripts\\check-bottom-layer-live-evidence-completion.ps1",
    "-SummaryPath",
    "_build/completion/completion.json",
    "-RequireNoLiveExecution",
    "-RequireVerificationKit",
    completion_mode_arg(status),
  ])
}

///|
fn transcript_mode_arg(status : String) -> String {
  if status == "complete" {
    "-RequireCompleteTranscript"
  } else {
    "-RequirePendingTemplate"
  }
}

///|
fn completion_mode_arg(status : String) -> String {
  if status == "complete" {
    "-RequireComplete"
  } else {
    "-RequireBlocked"
  }
}

///|
fn command_json(name~ : String, args~ : Array[String]) -> String {
  "{\"name\":\"\{name}\"," +
  "\"executable\":\"powershell\"," +
  "\"args\":[\{args_json(args)}]," +
  "\"command_text\":\"powershell \{name}\"," +
  "\"exit_code\":0," +
  "\"stdout_path\":\"_build/intake-closeout/\{name}.stdout.txt\"," +
  "\"stdout_bytes\":1," +
  "\"stdout_sha256\":\"sha\"," +
  "\"stderr_path\":\"_build/intake-closeout/\{name}.stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha\"}"
}

///|
fn artifact_json(label : String, present : Bool) -> String {
  "{\"label\":\"\{label}\"," +
  "\"path\":\"_build/intake-closeout/\{label}\"," +
  "\"present\":\{bool_json(present)}," +
  "\"bytes\":\{if present { 1 } else { 0 }}," +
  "\"sha256\":\"\{if present { "sha" } else { "" }}\"}"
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
    text = text + "\"\{arg.replace(old="\\", new="\\\\")}\""
  }
  text
}

///|
fn bool_json(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
fn digest_facts() -> BottomLayerLiveIntakeCloseoutDigestFacts {
  {
    transcript_digest: "transcript-digest",
    completion_digest: "completion-digest",
  }
}

///|
fn stdout_record(
  label : String,
  stdout : String,
) -> BottomLayerLiveIntakeCloseoutStdoutRecord {
  { label, stdout }
}

///|
fn intake_closeout_file_facts(
  transcript_path? : String = "_build/transcript/transcript.json",
  transcript_sha256? : String = "sha",
  transcript_digest? : String = "transcript-digest",
  completion_path? : String = "_build/completion/completion.json",
  completion_sha256? : String = "sha",
  completion_digest? : String = "completion-digest",
  commands_text_path? : String = "_build/intake-closeout/commands.txt",
  commands_text_sha256? : String = "sha",
  commands_text_lines? : Array[String] = intake_closeout_command_text_lines(),
  command_stdout_bytes? : Int = 1,
  command_stream_path? : String = "",
  artifact_sha256? : String = "sha",
  artifact_path? : String = "",
) -> BottomLayerLiveIntakeCloseoutFileFacts {
  {
    transcript_fact: intake_closeout_file_fact(
      "bottom-layer live evidence transcript", transcript_path, true, 1, transcript_sha256,
    ),
    transcript_digest,
    completion_fact: intake_closeout_file_fact(
      "bottom-layer live evidence completion summary", completion_path, true, 1,
      completion_sha256,
    ),
    completion_digest,
    commands_text_fact: intake_closeout_file_fact(
      "intake closeout commands text", commands_text_path, true, 1, commands_text_sha256,
    ),
    commands_text_lines,
    command_stream_facts: [
      intake_closeout_command_stream_fact(
        "bottom-layer live evidence transcript checker",
        "stdout",
        command_stdout_bytes,
        "sha",
        path=command_stream_path,
      ),
      intake_closeout_command_stream_fact(
        "bottom-layer live evidence transcript checker", "stderr", 0, "sha",
      ),
      intake_closeout_command_stream_fact(
        "bottom-layer live evidence completion checker", "stdout", command_stdout_bytes,
        "sha",
      ),
      intake_closeout_command_stream_fact(
        "bottom-layer live evidence completion checker", "stderr", 0, "sha",
      ),
    ],
    artifact_facts: [
      intake_closeout_file_fact(
        "bottom-layer live evidence transcript",
        if artifact_path == "" {
          "_build/intake-closeout/bottom-layer live evidence transcript"
        } else {
          artifact_path
        },
        true,
        1,
        artifact_sha256,
      ),
      intake_closeout_file_fact(
        "bottom-layer live evidence completion summary",
        if artifact_path == "" {
          "_build/intake-closeout/bottom-layer live evidence completion summary"
        } else {
          artifact_path
        },
        true,
        1,
        artifact_sha256,
      ),
      intake_closeout_file_fact(
        "intake closeout commands text",
        if artifact_path == "" {
          "_build/intake-closeout/intake closeout commands text"
        } else {
          artifact_path
        },
        true,
        1,
        artifact_sha256,
      ),
    ],
  }
}

///|
fn intake_closeout_command_text_lines() -> Array[String] {
  [
    "powershell bottom-layer live evidence transcript checker", "powershell bottom-layer live evidence completion checker",
  ]
}

///|
fn intake_closeout_command_text_lines_without_last() -> Array[String] {
  let lines = intake_closeout_command_text_lines()
  let trimmed : Array[String] = []
  for index in 0..<1 {
    trimmed.push(lines[index])
  }
  trimmed
}

///|
fn intake_closeout_file_fact(
  label : String,
  path : String,
  present : Bool,
  bytes : Int,
  sha256 : String,
) -> BottomLayerLiveIntakeCloseoutFileFact {
  { label, path, present, bytes, sha256 }
}

///|
fn intake_closeout_command_stream_fact(
  command_name : String,
  stream : String,
  bytes : Int,
  sha256 : String,
  path? : String = "",
) -> BottomLayerLiveIntakeCloseoutCommandStreamFact {
  {
    command_name,
    stream,
    path: if path == "" {
      "_build/intake-closeout/\{command_name}.\{stream}.txt"
    } else {
      path
    },
    present: true,
    bytes,
    sha256,
  }
}
