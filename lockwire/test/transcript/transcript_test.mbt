///|
test "bottom-layer transcript policy accepts pending no-live template" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=false),
    requirement=bottom_layer_live_transcript_pending_requirement(),
  )
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, bottom_layer_live_transcript_policy_schema())
  assert_eq(report.status, "pending-operator-evidence")
  assert_eq(report.command_slot_count, 10)
  assert_eq(report.artifact_count, 2)
  assert_eq(report.executed_slot_count, 0)
  assert_eq(report.live_expected_slot_count, 2)
  assert_true(report.request_present)
  assert_eq(report.expected_artifact_count, 6)
  assert_eq(report.produced_artifact_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_request_digest)
  assert_true(!report.replaces_stdout_pass_tokens)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer transcript policy accepts complete transcript when required" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=true),
    requirement=bottom_layer_live_transcript_complete_requirement(),
  )
  assert_true(report.passes())
  assert_eq(report.status, "complete-transcript")
  assert_eq(report.executed_slot_count, 10)
  assert_eq(report.produced_artifact_count, 6)
}

///|
test "bottom-layer transcript policy rejects pending when complete is required" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=false),
    requirement=bottom_layer_live_transcript_complete_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.status_policy_failure_count > 0)
  assert_true(report.complete_transcript_policy_failure_count > 0)
}

///|
test "bottom-layer transcript policy rejects complete when pending is required" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=true),
    requirement=bottom_layer_live_transcript_pending_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.status_policy_failure_count > 0)
  assert_true(report.pending_template_policy_failure_count > 0)
}

///|
test "bottom-layer transcript policy rejects live execution flags" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=false).replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "bottom-layer transcript policy rejects missing request when required" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=false, request_present=false),
    requirement=bottom_layer_live_transcript_pending_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.request_policy_failure_count > 0)
}

///|
test "bottom-layer transcript policy rejects slot order mismatch" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=false).replace(
      old="\"name\":\"windows npcap live evidence bundle\"",
      new="\"name\":\"windows npcap typo bundle\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.slot_shape_failure_count > 0)
}

///|
test "bottom-layer transcript policy rejects wrong may-open slot count" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=false).replace(
      old="\"expected_may_open_device_when_run\":true",
      new="\"expected_may_open_device_when_run\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.slot_shape_failure_count > 0)
}

///|
test "bottom-layer transcript policy rejects executed pending slot" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=false).replace(
      old="\"executed\":false",
      new="\"executed\":true",
    ),
    requirement=bottom_layer_live_transcript_pending_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.pending_template_policy_failure_count > 0)
}

///|
test "bottom-layer transcript policy rejects complete slot without stdout hash" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=true).replace(
      old="\"stdout_sha256\":\"sha\"",
      new="\"stdout_sha256\":\"\"",
    ),
    requirement=bottom_layer_live_transcript_complete_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.complete_transcript_policy_failure_count > 0)
}

///|
test "bottom-layer transcript policy rejects complete produced artifact mismatch" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=true).replace(
      old="\"label\":\"windows-npcap guarded live run summary\",\"path\":\"_build/transcript/windows-npcap guarded live run summary\"",
      new="\"label\":\"windows-npcap artifact typo\",\"path\":\"_build/transcript/windows-npcap guarded live run summary\"",
    ),
    requirement=bottom_layer_live_transcript_complete_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.complete_transcript_policy_failure_count > 0)
}

///|
test "bottom-layer transcript policy rejects missing artifact label" {
  let report = bottom_layer_live_transcript_policy_report_from_json(
    transcript_json(complete=false).replace(
      old=artifact_json("transcript commands text", true),
      new=artifact_json("transcript command typo", true),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "bottom-layer transcript stdout marker policy accepts complete checker pass markers" {
  let report = bottom_layer_live_transcript_stdout_marker_policy_report([
    stdout_record(
      "windows_npcap_guarded_live_check_stdout", "guarded_run_check=PASS\n",
    ),
    stdout_record(
      "linux_raw_guarded_live_check_stdout", "guarded_run_check=PASS\n",
    ),
    stdout_record(
      "stm32_threadx_board_evidence_check_stdout", "threadx_board_evidence_summary_check=PASS\n",
    ),
    stdout_record(
      "bottom_layer_completion_check_stdout", "bottom_layer_live_evidence_completion_check=PASS\n",
    ),
  ])
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_live_transcript_stdout_marker_policy_schema(),
  )
  assert_eq(report.record_count, 4)
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 0)
  assert_true(!report.replaces_stdout_file_read)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer transcript stdout marker policy rejects missing guarded run marker" {
  let report = bottom_layer_live_transcript_stdout_marker_policy_report([
    stdout_record(
      "windows_npcap_guarded_live_check_stdout", "guarded_run_check=PASS\n",
    ),
    stdout_record(
      "linux_raw_guarded_live_check_stdout", "guarded_run_check=FAIL\n",
    ),
    stdout_record(
      "stm32_threadx_board_evidence_check_stdout", "threadx_board_evidence_summary_check=PASS\n",
    ),
    stdout_record(
      "bottom_layer_completion_check_stdout", "bottom_layer_live_evidence_completion_check=PASS\n",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 1)
}

///|
test "bottom-layer transcript stdout marker policy rejects missing completion stdout record" {
  let report = bottom_layer_live_transcript_stdout_marker_policy_report([
    stdout_record(
      "windows_npcap_guarded_live_check_stdout", "guarded_run_check=PASS\n",
    ),
    stdout_record(
      "linux_raw_guarded_live_check_stdout", "guarded_run_check=PASS\n",
    ),
    stdout_record(
      "stm32_threadx_board_evidence_check_stdout", "threadx_board_evidence_summary_check=PASS\n",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 1)
  assert_eq(report.marker_failure_count, 0)
}

///|
test "bottom-layer transcript digest fact policy accepts matching source and request facts" {
  let report = bottom_layer_live_transcript_digest_fact_policy_report_from_json(
    transcript_json(complete=false),
    digest_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_live_transcript_digest_fact_policy_schema(),
  )
  assert_eq(
    report.transcript_schema,
    bottom_layer_live_transcript_policy_schema(),
  )
  assert_eq(report.digest_source_line_count, 17)
  assert_eq(report.digest_source_shape_failure_count, 0)
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_transcript_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer transcript digest fact policy rejects external request digest mismatch" {
  let report = bottom_layer_live_transcript_digest_fact_policy_report_from_json(
    transcript_json(complete=false),
    {
      request_sha256: "sha",
      request_digest: "stale-request-digest",
      request_commands_text_sha256: "sha",
    },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 1)
}

///|
test "bottom-layer transcript digest fact policy rejects stale digest source text" {
  let report = bottom_layer_live_transcript_digest_fact_policy_report_from_json(
    transcript_json(complete=false).replace(
      old="operator=operator-a",
      new="operator=operator-b",
    ),
    digest_facts(),
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_line_count, 17)
  assert_eq(report.digest_source_mismatch_count, 1)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
}

///|
test "bottom-layer transcript file fact policy accepts pending facts" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_live_transcript_file_fact_policy_schema(),
  )
  assert_eq(report.status, "pending-operator-evidence")
  assert_eq(report.command_slot_count, 10)
  assert_eq(report.artifact_count, 2)
  assert_true(report.request_present)
  assert_eq(report.executed_slot_count, 0)
  assert_eq(report.expected_command_stream_fact_count, 0)
  assert_eq(report.command_stream_fact_count, 0)
  assert_eq(report.expected_produced_artifact_fact_count, 0)
  assert_eq(report.produced_artifact_fact_count, 0)
  assert_eq(report.artifact_fact_count, 2)
  assert_eq(report.request_commands_text_line_count, 10)
  assert_eq(report.request_commands_text_line_mismatch_count, 0)
  assert_eq(report.transcript_commands_text_line_count, 10)
  assert_eq(report.transcript_commands_text_line_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_transcript_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer transcript file fact policy accepts complete facts" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=true),
    file_facts(complete=true),
  )
  assert_true(report.passes())
  assert_eq(report.status, "complete-transcript")
  assert_eq(report.executed_slot_count, 10)
  assert_eq(report.expected_command_stream_fact_count, 20)
  assert_eq(report.command_stream_fact_count, 20)
  assert_eq(report.expected_produced_artifact_fact_count, 6)
  assert_eq(report.produced_artifact_fact_count, 6)
  assert_eq(report.request_commands_text_line_count, 10)
  assert_eq(report.transcript_commands_text_line_count, 10)
}

///|
test "bottom-layer transcript file fact policy rejects request file hash mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, request_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_eq(report.request_file_fact_mismatch_count, 1)
}

///|
test "bottom-layer transcript file fact policy rejects request file path mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, request_path="_build/stale-request.json"),
  )
  assert_true(!report.passes())
  assert_true(report.request_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects request digest mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, request_digest="stale-digest"),
  )
  assert_true(!report.passes())
  assert_true(report.request_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects request commands text hash mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, request_commands_text_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_eq(report.request_commands_text_file_fact_mismatch_count, 1)
}

///|
test "bottom-layer transcript file fact policy rejects request commands text path mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(
      complete=false,
      request_commands_text_path="_build/stale-request-commands.txt",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.request_commands_text_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects request commands text line drift" {
  let lines = request_command_text_lines()
  lines[1] = "powershell stale windows npcap guarded live run"
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, request_commands_text_lines=lines),
  )
  assert_true(!report.passes())
  assert_eq(report.request_commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.request_commands_text_line_count, 10)
  assert_true(report.request_commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects request commands text line count drift" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, request_commands_text_lines=[
      "powershell windows npcap live evidence bundle", "powershell windows npcap guarded live run",
    ]),
  )
  assert_true(!report.passes())
  assert_eq(report.request_commands_text_line_count, 2)
  assert_true(report.request_commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects transcript commands text hash mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, transcript_commands_text_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_eq(report.transcript_commands_text_file_fact_mismatch_count, 1)
}

///|
test "bottom-layer transcript file fact policy rejects transcript commands text path mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(
      complete=false,
      transcript_commands_text_path="_build/stale-transcript-commands.txt",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.transcript_commands_text_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects transcript commands text line drift" {
  let lines = transcript_command_text_lines()
  lines[8] = "8: powershell stale bottom layer live evidence completion"
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, transcript_commands_text_lines=lines),
  )
  assert_true(!report.passes())
  assert_eq(report.transcript_commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.transcript_commands_text_line_count, 10)
  assert_true(report.transcript_commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects transcript commands text line count drift" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, transcript_commands_text_lines=[
      "0: powershell windows npcap live evidence bundle", "1: powershell windows npcap guarded live run",
    ]),
  )
  assert_true(!report.passes())
  assert_eq(report.transcript_commands_text_line_count, 2)
  assert_true(report.transcript_commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects missing complete stream fact" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=true),
    file_facts(complete=true, drop_last_stream_fact=true),
  )
  assert_true(!report.passes())
  assert_eq(report.command_stream_fact_count, 19)
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects produced artifact hash mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=true),
    file_facts(complete=true, produced_artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_eq(report.produced_artifact_file_fact_mismatch_count, 1)
}

///|
test "bottom-layer transcript file fact policy rejects produced artifact path mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=true),
    file_facts(complete=true, produced_artifact_path="_build/stale-produced"),
  )
  assert_true(!report.passes())
  assert_true(report.produced_artifact_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects stream facts on pending template" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, extra_pending_stream_fact=true),
  )
  assert_true(!report.passes())
  assert_eq(report.expected_command_stream_fact_count, 0)
  assert_eq(report.command_stream_fact_count, 1)
  assert_eq(report.command_stream_fact_mismatch_count, 1)
}

///|
test "bottom-layer transcript file fact policy rejects artifact hash mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer transcript file fact policy rejects artifact path mismatch" {
  let report = bottom_layer_live_transcript_file_fact_policy_report_from_json(
    transcript_json(complete=false),
    file_facts(complete=false, artifact_path="_build/stale-artifact"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
fn transcript_json(complete~ : Bool, request_present? : Bool = true) -> String {
  let digest_source = transcript_digest_source_json(complete, request_present)
  "{" +
  "\"schema\":\"isochronon.bottom-layer-live-evidence-transcript.v1\"," +
  "\"status\":\"\{if complete { "complete-transcript" } else { "pending-operator-evidence" }}\"," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/transcript\"," +
  "\"transcript_path\":\"_build/transcript/transcript.json\"," +
  "\"executes_live_io\":false," +
  "\"may_open_device_now\":false," +
  "\"live_execution_delegated_to_operator\":true," +
  "\"operator\":\"operator-a\"," +
  "\"lab_id\":\"lab-a\"," +
  "\"request\":{" +
  "\"path\":\"_build/request/request.json\"," +
  "\"present\":\{bool_json(request_present)}," +
  "\"sha256\":\"\{if request_present { "sha" } else { "" }}\"," +
  "\"digest\":\"\{if request_present { "digest" } else { "" }}\"," +
  "\"commands_text_path\":\"_build/request/commands.txt\"," +
  "\"commands_text_sha256\":\"\{if request_present { "sha" } else { "" }}\"" +
  "}," +
  "\"command_slots\":[" +
  slot_json(
    0, "windows npcap live evidence bundle", "windows-npcap", "prepare-live-bundle",
    false, "native live evidence bundle summary", complete,
  ) +
  "," +
  slot_json(
    1, "windows npcap guarded live run", "windows-npcap", "execute-live", true, "windows-npcap guarded live run summary",
    complete,
  ) +
  "," +
  slot_json(
    2, "windows npcap guarded live evidence checker", "windows-npcap", "check-live",
    false, "", complete,
  ) +
  "," +
  slot_json(
    3, "linux raw live evidence bundle", "linux-raw", "prepare-live-bundle", false,
    "native live evidence bundle summary", complete,
  ) +
  "," +
  slot_json(
    4, "linux raw guarded live run", "linux-raw", "execute-live", true, "linux-raw guarded live run summary",
    complete,
  ) +
  "," +
  slot_json(
    5, "linux raw guarded live evidence checker", "linux-raw", "check-live", false,
    "", complete,
  ) +
  "," +
  slot_json(
    6, "stm32 threadx blocked evidence template", "stm32-threadx", "prepare-board-template",
    false, "stm32-threadx board evidence summary", complete,
  ) +
  "," +
  slot_json(
    7, "stm32 threadx complete board evidence checker", "stm32-threadx", "check-board-evidence",
    false, "", complete,
  ) +
  "," +
  slot_json(
    8, "bottom layer live evidence completion", "all", "summarize-completion", false,
    "bottom-layer live evidence completion summary", complete,
  ) +
  "," +
  slot_json(
    9, "bottom layer live evidence completion checker", "all", "check-completion",
    false, "", complete,
  ) +
  "]," +
  "\"commands_text_path\":\"_build/transcript/commands.txt\"," +
  "\"commands_text_sha256\":\"sha\"," +
  "\"artifacts\":[" +
  artifact_json("bottom-layer live evidence request", request_present) +
  "," +
  artifact_json("transcript commands text", true) +
  "]," +
  "\"transcript_digest\":\"digest\"," +
  "\"digest_source\":\"\{digest_source}\"" +
  "}"
}

///|
fn transcript_digest_source_json(
  complete : Bool,
  request_present : Bool,
) -> String {
  let status = if complete {
    "complete-transcript"
  } else {
    "pending-operator-evidence"
  }
  let request_sha256 = if request_present { "sha" } else { "" }
  let request_digest = if request_present { "digest" } else { "" }
  let command_slots = [
    slot_digest_source_line(
      0, "windows npcap live evidence bundle", "windows-npcap", "prepare-live-bundle",
      false, complete,
    ),
    slot_digest_source_line(
      1, "windows npcap guarded live run", "windows-npcap", "execute-live", true,
      complete,
    ),
    slot_digest_source_line(
      2, "windows npcap guarded live evidence checker", "windows-npcap", "check-live",
      false, complete,
    ),
    slot_digest_source_line(
      3, "linux raw live evidence bundle", "linux-raw", "prepare-live-bundle", false,
      complete,
    ),
    slot_digest_source_line(
      4, "linux raw guarded live run", "linux-raw", "execute-live", true, complete,
    ),
    slot_digest_source_line(
      5, "linux raw guarded live evidence checker", "linux-raw", "check-live", false,
      complete,
    ),
    slot_digest_source_line(
      6, "stm32 threadx blocked evidence template", "stm32-threadx", "prepare-board-template",
      false, complete,
    ),
    slot_digest_source_line(
      7, "stm32 threadx complete board evidence checker", "stm32-threadx", "check-board-evidence",
      false, complete,
    ),
    slot_digest_source_line(
      8, "bottom layer live evidence completion", "all", "summarize-completion",
      false, complete,
    ),
    slot_digest_source_line(
      9, "bottom layer live evidence completion checker", "all", "check-completion",
      false, complete,
    ),
  ].join("\\u000a")
  [
    "schema=isochronon.bottom-layer-live-evidence-transcript.v1",
    "status=\{status}",
    "request_sha256=\{request_sha256}",
    "request_digest=\{request_digest}",
    "operator=operator-a",
    "lab_id=lab-a",
    "command_slots=\{command_slots}",
    "commands_text_sha256=sha",
  ].join("\\u000a")
}

///|
fn slot_digest_source_line(
  index : Int,
  name : String,
  target : String,
  phase : String,
  may_open : Bool,
  complete : Bool,
) -> String {
  let may_open_text = ps_bool_digest_text(may_open)
  let executed_text = ps_bool_digest_text(complete)
  let exit_code = if complete { 0 } else { -1 }
  let stdout_sha256 = if complete { "sha" } else { "" }
  let stderr_sha256 = if complete { "sha" } else { "" }
  "\{index}|\{target}|\{phase}|\{name}|\{may_open_text}|\{executed_text}|\{exit_code}|powershell \{name}|\{stdout_sha256}|\{stderr_sha256}"
}

///|
fn slot_json(
  index : Int,
  name : String,
  target : String,
  phase : String,
  may_open : Bool,
  expected_artifact_label : String,
  complete : Bool,
) -> String {
  "{\"index\":\{index}," +
  "\"name\":\"\{name}\"," +
  "\"target\":\"\{target}\"," +
  "\"phase\":\"\{phase}\"," +
  "\"command_text\":\"powershell \{name}\"," +
  "\"expected_may_open_device_when_run\":\{bool_json(may_open)}," +
  "\"must_be_run_by_operator\":true," +
  "\"expected_artifacts\":\{expected_artifacts_json(expected_artifact_label)}," +
  "\"executed\":\{bool_json(complete)}," +
  "\"exit_code\":\{if complete { 0 } else { -1 }}," +
  "\"stdout_path\":\"\{if complete { "_build/transcript/" + index.to_string() + ".stdout.txt" } else { "" }}\"," +
  "\"stdout_bytes\":\{if complete { 1 } else { 0 }}," +
  "\"stdout_sha256\":\"\{if complete { "sha" } else { "" }}\"," +
  "\"stderr_path\":\"\{if complete { "_build/transcript/" + index.to_string() + ".stderr.txt" } else { "" }}\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"\{if complete { "sha" } else { "" }}\"," +
  "\"produced_artifacts\":\{produced_artifacts_json(expected_artifact_label, complete)}," +
  "\"operator_notes\":\"\"}"
}

///|
fn expected_artifacts_json(label : String) -> String {
  if label == "" {
    "[]"
  } else {
    "[{\"label\":\"\{label}\",\"expected_path\":\"_build/\{label}.json\",\"required_for_complete_transcript\":true}]"
  }
}

///|
fn produced_artifacts_json(label : String, complete : Bool) -> String {
  if label == "" || !complete {
    "[]"
  } else {
    "[" + artifact_json(label, true) + "]"
  }
}

///|
fn artifact_json(label : String, present : Bool) -> String {
  "{\"label\":\"\{label}\"," +
  "\"path\":\"_build/transcript/\{label}\"," +
  "\"present\":\{bool_json(present)}," +
  "\"bytes\":\{if present { 1 } else { 0 }}," +
  "\"sha256\":\"\{if present { "sha" } else { "" }}\"}"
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
fn ps_bool_digest_text(value : Bool) -> String {
  if value {
    "True"
  } else {
    "False"
  }
}

///|
fn request_command_text_lines() -> Array[String] {
  [
    "powershell windows npcap live evidence bundle", "powershell windows npcap guarded live run",
    "powershell windows npcap guarded live evidence checker", "powershell linux raw live evidence bundle",
    "powershell linux raw guarded live run", "powershell linux raw guarded live evidence checker",
    "powershell stm32 threadx blocked evidence template", "powershell stm32 threadx complete board evidence checker",
    "powershell bottom layer live evidence completion", "powershell bottom layer live evidence completion checker",
  ]
}

///|
fn transcript_command_text_lines() -> Array[String] {
  [
    "0: powershell windows npcap live evidence bundle", "1: powershell windows npcap guarded live run",
    "2: powershell windows npcap guarded live evidence checker", "3: powershell linux raw live evidence bundle",
    "4: powershell linux raw guarded live run", "5: powershell linux raw guarded live evidence checker",
    "6: powershell stm32 threadx blocked evidence template", "7: powershell stm32 threadx complete board evidence checker",
    "8: powershell bottom layer live evidence completion", "9: powershell bottom layer live evidence completion checker",
  ]
}

///|
fn file_facts(
  complete~ : Bool,
  request_path? : String = "_build/request/request.json",
  request_sha256? : String = "sha",
  request_digest? : String = "digest",
  request_commands_text_path? : String = "_build/request/commands.txt",
  request_commands_text_sha256? : String = "sha",
  transcript_commands_text_path? : String = "_build/transcript/commands.txt",
  transcript_commands_text_sha256? : String = "sha",
  request_commands_text_lines? : Array[String] = request_command_text_lines(),
  transcript_commands_text_lines? : Array[String] = transcript_command_text_lines(),
  drop_last_stream_fact? : Bool = false,
  produced_artifact_sha256? : String = "sha",
  produced_artifact_path? : String = "",
  artifact_sha256? : String = "sha",
  artifact_path? : String = "",
  extra_pending_stream_fact? : Bool = false,
) -> BottomLayerLiveTranscriptFileFacts {
  let streams : Array[BottomLayerLiveTranscriptCommandStreamFact] = []
  let produced : Array[BottomLayerLiveTranscriptProducedArtifactFact] = []
  if complete {
    push_slot_file_facts(
      streams, produced, 0, "windows npcap live evidence bundle", "native live evidence bundle summary",
      produced_artifact_sha256, produced_artifact_path,
    )
    push_slot_file_facts(
      streams, produced, 1, "windows npcap guarded live run", "windows-npcap guarded live run summary",
      "sha", "",
    )
    push_slot_file_facts(
      streams, produced, 2, "windows npcap guarded live evidence checker", "", "sha",
      "",
    )
    push_slot_file_facts(
      streams, produced, 3, "linux raw live evidence bundle", "native live evidence bundle summary",
      "sha", "",
    )
    push_slot_file_facts(
      streams, produced, 4, "linux raw guarded live run", "linux-raw guarded live run summary",
      "sha", "",
    )
    push_slot_file_facts(
      streams, produced, 5, "linux raw guarded live evidence checker", "", "sha",
      "",
    )
    push_slot_file_facts(
      streams, produced, 6, "stm32 threadx blocked evidence template", "stm32-threadx board evidence summary",
      "sha", "",
    )
    push_slot_file_facts(
      streams, produced, 7, "stm32 threadx complete board evidence checker", "",
      "sha", "",
    )
    push_slot_file_facts(
      streams, produced, 8, "bottom layer live evidence completion", "bottom-layer live evidence completion summary",
      "sha", "",
    )
    push_slot_file_facts(
      streams, produced, 9, "bottom layer live evidence completion checker", "",
      "sha", "",
    )
    if drop_last_stream_fact && streams.length() > 0 {
      ignore(streams.remove(streams.length() - 1))
    }
  } else if extra_pending_stream_fact {
    streams.push(
      transcript_stream_fact(
        "windows npcap guarded live run",
        "stdout",
        "_build/transcript/1.stdout.txt",
        bytes=1,
      ),
    )
  }
  {
    request_fact: transcript_file_fact(
      "bottom-layer live evidence request",
      request_path,
      present=true,
      bytes=1,
      sha256=request_sha256,
    ),
    request_digest,
    request_commands_text_fact: transcript_file_fact(
      "request commands text",
      request_commands_text_path,
      present=true,
      bytes=1,
      sha256=request_commands_text_sha256,
    ),
    request_commands_text_lines,
    transcript_commands_text_fact: transcript_file_fact(
      "transcript commands text",
      transcript_commands_text_path,
      present=true,
      bytes=1,
      sha256=transcript_commands_text_sha256,
    ),
    transcript_commands_text_lines,
    command_stream_facts: streams,
    produced_artifact_facts: produced,
    artifact_facts: [
      transcript_file_fact(
        "bottom-layer live evidence request",
        if artifact_path == "" {
          "_build/transcript/bottom-layer live evidence request"
        } else {
          artifact_path
        },
        present=true,
        bytes=1,
        sha256=artifact_sha256,
      ),
      transcript_file_fact(
        "transcript commands text",
        if artifact_path == "" {
          "_build/transcript/transcript commands text"
        } else {
          artifact_path
        },
        present=true,
        bytes=1,
        sha256=artifact_sha256,
      ),
    ],
  }
}

///|
fn push_slot_file_facts(
  streams : Array[BottomLayerLiveTranscriptCommandStreamFact],
  produced : Array[BottomLayerLiveTranscriptProducedArtifactFact],
  index : Int,
  command_name : String,
  artifact_label : String,
  artifact_sha256 : String,
  artifact_path : String,
) -> Unit {
  streams.push(
    transcript_stream_fact(
      command_name,
      "stdout",
      "_build/transcript/\{index}.stdout.txt",
      bytes=1,
    ),
  )
  streams.push(
    transcript_stream_fact(
      command_name,
      "stderr",
      "_build/transcript/\{index}.stderr.txt",
      bytes=0,
    ),
  )
  if artifact_label != "" {
    produced.push(
      transcript_produced_artifact_fact(
        command_name,
        artifact_label,
        if artifact_path == "" {
          "_build/transcript/\{artifact_label}"
        } else {
          artifact_path
        },
        present=true,
        bytes=1,
        sha256=artifact_sha256,
      ),
    )
  }
}

///|
fn transcript_file_fact(
  label : String,
  path : String,
  present~ : Bool,
  bytes~ : Int,
  sha256~ : String,
) -> BottomLayerLiveTranscriptFileFact {
  { label, path, present, bytes, sha256 }
}

///|
fn transcript_stream_fact(
  command_name : String,
  stream : String,
  path : String,
  bytes~ : Int,
) -> BottomLayerLiveTranscriptCommandStreamFact {
  { command_name, stream, path, present: true, bytes, sha256: "sha" }
}

///|
fn transcript_produced_artifact_fact(
  command_name : String,
  label : String,
  path : String,
  present~ : Bool,
  bytes~ : Int,
  sha256~ : String,
) -> BottomLayerLiveTranscriptProducedArtifactFact {
  { command_name, label, path, present, bytes, sha256 }
}

///|
fn digest_facts() -> BottomLayerLiveTranscriptDigestFacts {
  {
    request_sha256: "sha",
    request_digest: "digest",
    request_commands_text_sha256: "sha",
  }
}

///|
fn stdout_record(
  label : String,
  stdout : String,
) -> BottomLayerLiveTranscriptStdoutRecord {
  { label, stdout }
}
