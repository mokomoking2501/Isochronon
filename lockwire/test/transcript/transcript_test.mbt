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
fn transcript_json(complete~ : Bool, request_present? : Bool = true) -> String {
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
  "\"digest_source\":\"source\"" +
  "}"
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
fn stdout_record(
  label : String,
  stdout : String,
) -> BottomLayerLiveTranscriptStdoutRecord {
  { label, stdout }
}
