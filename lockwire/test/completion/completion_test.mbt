///|
test "bottom-layer completion policy accepts blocked no-live summary" {
  let report = bottom_layer_live_completion_policy_report_from_json(
    blocked_completion_json(),
  )
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, bottom_layer_live_completion_policy_schema())
  assert_eq(report.completion_status, "blocked-missing-evidence")
  assert_eq(report.target_count, 3)
  assert_eq(report.command_count, 0)
  assert_eq(report.artifact_count, 5)
  assert_true(!report.executes_live_io)
  assert_true(!report.may_open_device_now)
  assert_true(report.live_evidence_required)
  assert_true(!report.live_evidence_verified)
  assert_eq(report.missing_target_count, 3)
  assert_eq(report.missing_or_blocked_count, 3)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_cross_file_digest)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer completion policy accepts complete summary when required" {
  let report = bottom_layer_live_completion_policy_report_from_json(
    complete_completion_json(),
    requirement=bottom_layer_live_completion_complete_requirement(),
  )
  assert_true(report.passes())
  assert_eq(report.completion_status, "complete")
  assert_true(report.live_evidence_verified)
  assert_eq(report.passed_target_count, 3)
  assert_eq(report.command_count, 4)
}

///|
test "bottom-layer completion policy rejects blocked summary when complete is required" {
  let report = bottom_layer_live_completion_policy_report_from_json(
    blocked_completion_json(),
    requirement=bottom_layer_live_completion_complete_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.status_policy_failure_count > 0)
  assert_true(report.target_policy_failure_count > 0)
}

///|
test "bottom-layer completion policy rejects complete summary when blocked is required" {
  let report = bottom_layer_live_completion_policy_report_from_json(
    complete_completion_json(),
    requirement=bottom_layer_live_completion_blocked_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.status_policy_failure_count > 0)
}

///|
test "bottom-layer completion policy rejects live execution flags" {
  let report = bottom_layer_live_completion_policy_report_from_json(
    blocked_completion_json().replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "bottom-layer completion policy rejects failed status by default" {
  let report = bottom_layer_live_completion_policy_report_from_json(
    failed_completion_json(),
  )
  assert_true(!report.passes())
  assert_eq(report.status_policy_failure_count, 1)
}

///|
test "bottom-layer completion policy can allow failed status" {
  let requirement : BottomLayerLiveCompletionPolicyRequirement = {
    allow_failed: true,
    require_complete: false,
    require_blocked: false,
    require_no_live_execution: true,
    require_verification_kit: false,
    require_all_targets: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
  let report = bottom_layer_live_completion_policy_report_from_json(
    failed_completion_json(),
    requirement~,
  )
  assert_true(report.passes())
}

///|
test "bottom-layer completion policy rejects missing target evidence" {
  let report = bottom_layer_live_completion_policy_report_from_json(
    blocked_completion_json().replace(
      old="\"target\":\"stm32-threadx\"",
      new="\"target\":\"linux-raw\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.target_policy_failure_count > 0)
}

///|
test "bottom-layer completion policy rejects missing pcap gate" {
  let requirement : BottomLayerLiveCompletionPolicyRequirement = {
    allow_failed: false,
    require_complete: false,
    require_blocked: false,
    require_no_live_execution: true,
    require_verification_kit: false,
    require_all_targets: false,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: false,
  }
  let report = bottom_layer_live_completion_policy_report_from_json(
    blocked_completion_json().replace(
      old="\"require_pcap_artifact_checks\":true",
      new="\"require_pcap_artifact_checks\":false",
    ),
    requirement~,
  )
  assert_true(!report.passes())
  assert_true(report.pcap_policy_failure_count > 0)
}

///|
test "bottom-layer completion policy rejects guarded command without pcap args" {
  let report = bottom_layer_live_completion_policy_report_from_json(
    complete_completion_json().replace(
      old=",\"-RequirePcapArtifactChecks\",\"-RequirePcapTSharkChecks\"",
      new="",
    ),
    requirement=bottom_layer_live_completion_complete_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.pcap_policy_failure_count > 0)
}

///|
test "bottom-layer completion policy rejects missing artifact label" {
  let report = bottom_layer_live_completion_policy_report_from_json(
    blocked_completion_json().replace(
      old=artifact_json("stm32-threadx board evidence summary", false),
      new=artifact_json("stm32 evidence typo", false),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "bottom-layer completion stdout marker policy accepts complete checker pass markers" {
  let report = bottom_layer_live_completion_stdout_marker_policy_report([
    stdout_record(
      "bottom_layer_verification_kit_check_stdout", "bottom_layer_live_verification_kit_check=PASS\n",
    ),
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
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_live_completion_stdout_marker_policy_schema(),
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
test "bottom-layer completion stdout marker policy rejects missing guarded run marker" {
  let report = bottom_layer_live_completion_stdout_marker_policy_report([
    stdout_record(
      "bottom_layer_verification_kit_check_stdout", "bottom_layer_live_verification_kit_check=PASS\n",
    ),
    stdout_record(
      "windows_npcap_guarded_live_check_stdout", "guarded_run_check=PASS\n",
    ),
    stdout_record(
      "linux_raw_guarded_live_check_stdout", "guarded_run_check=FAIL\n",
    ),
    stdout_record(
      "stm32_threadx_board_evidence_check_stdout", "threadx_board_evidence_summary_check=PASS\n",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 1)
}

///|
test "bottom-layer completion stdout marker policy rejects missing board evidence stdout record" {
  let report = bottom_layer_live_completion_stdout_marker_policy_report([
    stdout_record(
      "bottom_layer_verification_kit_check_stdout", "bottom_layer_live_verification_kit_check=PASS\n",
    ),
    stdout_record(
      "windows_npcap_guarded_live_check_stdout", "guarded_run_check=PASS\n",
    ),
    stdout_record(
      "linux_raw_guarded_live_check_stdout", "guarded_run_check=PASS\n",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 1)
  assert_eq(report.marker_failure_count, 0)
}

///|
test "bottom-layer completion digest fact policy accepts matching source and external facts" {
  let report = bottom_layer_live_completion_digest_fact_policy_report_from_json(
    complete_completion_json(),
    digest_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_live_completion_digest_fact_policy_schema(),
  )
  assert_eq(
    report.completion_schema,
    bottom_layer_live_completion_policy_schema(),
  )
  assert_eq(report.digest_source_line_count, 8)
  assert_eq(report.digest_source_shape_failure_count, 0)
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_completion_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer completion digest fact policy accepts blocked missing target facts" {
  let report = bottom_layer_live_completion_digest_fact_policy_report_from_json(
    blocked_completion_json(),
    {
      verification_kit_sha256: "sha",
      verification_kit_digest: "digest",
      windows_npcap_summary_sha256: "",
      linux_raw_summary_sha256: "",
      stm32_threadx_board_sha256: "",
    },
  )
  assert_true(report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
}

///|
test "bottom-layer completion digest fact policy rejects external linux raw hash mismatch" {
  let report = bottom_layer_live_completion_digest_fact_policy_report_from_json(
    complete_completion_json(),
    {
      verification_kit_sha256: "sha",
      verification_kit_digest: "digest",
      windows_npcap_summary_sha256: "sha",
      linux_raw_summary_sha256: "stale-sha",
      stm32_threadx_board_sha256: "sha",
    },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 1)
}

///|
test "bottom-layer completion digest fact policy rejects stale digest source text" {
  let report = bottom_layer_live_completion_digest_fact_policy_report_from_json(
    complete_completion_json().replace(
      old="linux-raw|passed|sha|0",
      new="linux-raw|passed|stale-sha|0",
    ),
    digest_facts(),
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_line_count, 8)
  assert_eq(report.digest_source_mismatch_count, 1)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
}

///|
test "bottom-layer completion file fact policy accepts blocked facts" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    blocked_completion_json(),
    completion_file_facts(complete=false),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_live_completion_file_fact_policy_schema(),
  )
  assert_eq(
    report.completion_schema,
    bottom_layer_live_completion_policy_schema(),
  )
  assert_eq(report.completion_status, "blocked-missing-evidence")
  assert_eq(report.command_count, 0)
  assert_eq(report.expected_command_stream_fact_count, 0)
  assert_eq(report.command_stream_fact_count, 0)
  assert_eq(report.commands_text_line_count, 0)
  assert_eq(report.target_fact_count, 3)
  assert_eq(report.artifact_fact_count, 5)
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_mismatch_count, 0)
  assert_eq(report.verification_kit_file_fact_mismatch_count, 0)
  assert_eq(report.target_file_fact_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer completion file fact policy accepts complete facts" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(),
  )
  assert_eq(report.completion_status, "complete")
  assert_eq(report.command_count, 4)
  assert_eq(report.expected_command_stream_fact_count, 8)
  assert_eq(report.command_stream_fact_count, 8)
  assert_eq(report.commands_text_line_count, 4)
  assert_eq(report.commands_text_line_mismatch_count, 0)
  assert_true(report.passes())
}

///|
test "bottom-layer completion file fact policy rejects commands text hash drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(commands_text_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects commands text line drift" {
  let lines = completion_command_text_lines()
  lines[2] = "powershell stale guarded checker"
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(commands_text_lines=lines),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_line_count, 4)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects commands text line count drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(
      commands_text_lines=completion_command_text_lines_without_last(),
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_line_count, 3)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects verification kit digest drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(verification_kit_digest="stale-digest"),
  )
  assert_true(!report.passes())
  assert_true(report.verification_kit_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects complete verification kit path drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(verification_kit_path="_build/stale-kit.json"),
  )
  assert_true(!report.passes())
  assert_true(report.verification_kit_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects blocked verification kit path drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    blocked_completion_json(),
    completion_file_facts(
      complete=false,
      verification_kit_path="_build/stale-kit.json",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.verification_kit_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects target hash drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(target_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.target_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects complete target path drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(target_path="_build/stale-target.json"),
  )
  assert_true(!report.passes())
  assert_true(report.target_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects blocked target path drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    blocked_completion_json(),
    completion_file_facts(
      complete=false,
      target_path="_build/stale-target.json",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.target_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects command stream drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(command_stdout_bytes=2),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects blocked command stream facts" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    blocked_completion_json(),
    completion_file_facts(complete=false, extra_command_stream_fact=true),
  )
  assert_true(!report.passes())
  assert_eq(report.expected_command_stream_fact_count, 0)
  assert_true(report.command_stream_fact_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects artifact hash drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer completion file fact policy rejects artifact path drift" {
  let report = bottom_layer_live_completion_file_fact_policy_report_from_json(
    complete_completion_json(),
    completion_file_facts(artifact_path="_build/stale-artifact"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
fn blocked_completion_json() -> String {
  completion_json(status="blocked-missing-evidence", complete=false)
}

///|
fn complete_completion_json() -> String {
  completion_json(status="complete", complete=true)
}

///|
fn failed_completion_json() -> String {
  completion_json(status="failed", complete=false)
}

///|
fn completion_json(status~ : String, complete~ : Bool) -> String {
  let digest_source = completion_digest_source_json(status~, complete~)
  let target_status = if complete { "passed" } else { "missing" }
  let target_present = complete
  let target_exit_code = if complete { 0 } else { -1 }
  let commands = if complete {
    kit_command_json() +
    "," +
    guarded_command_json("windows-npcap") +
    "," +
    guarded_command_json("linux-raw") +
    "," +
    board_command_json()
  } else {
    ""
  }
  "{" +
  "\"schema\":\"isochronon.bottom-layer-live-evidence-completion.v1\"," +
  "\"completion_status\":\"\{status}\"," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/completion\"," +
  "\"summary_path\":\"_build/completion/bottom-layer-live-evidence-completion.json\"," +
  "\"executes_live_io\":false," +
  "\"may_open_device_now\":false," +
  "\"live_evidence_required\":true," +
  "\"live_evidence_verified\":\{bool_json(complete)}," +
  "\"policy\":{" +
  "\"require_pcap_artifact_checks\":true," +
  "\"require_pcap_tshark_checks\":true," +
  "\"require_windows_npcap_live\":true," +
  "\"require_linux_raw_live\":true," +
  "\"require_stm32_threadx_board\":true" +
  "}," +
  "\"verification_kit\":{" +
  "\"path\":\"_build/kit/kit.json\"," +
  "\"present\":\{bool_json(complete)}," +
  "\"sha256\":\"sha\"," +
  "\"digest\":\"digest\"," +
  "\"status\":\"\{if complete { "passed" } else { "missing" }}\"," +
  "\"check_command_name\":\"\{if complete { "bottom-layer verification kit checker" } else { "" }}\"," +
  "\"check_exit_code\":\{if complete { 0 } else { -1 }}" +
  "}," +
  "\"target_evidence\":[" +
  target_json(
    "windows-npcap", "guarded-live-run-summary", target_status, target_present, target_exit_code,
  ) +
  "," +
  target_json(
    "linux-raw", "guarded-live-run-summary", target_status, target_present, target_exit_code,
  ) +
  "," +
  target_json(
    "stm32-threadx", "threadx-board-evidence-summary", target_status, target_present,
    target_exit_code,
  ) +
  "]," +
  "\"missing_or_blocked\":\{missing_or_blocked_json(complete)}," +
  "\"commands\":[" +
  commands +
  "]," +
  "\"commands_text_path\":\"_build/completion/commands.txt\"," +
  "\"commands_text_sha256\":\"sha\"," +
  "\"artifacts\":[" +
  artifact_json("completion commands text", true) +
  "," +
  artifact_json("bottom-layer verification kit", complete) +
  "," +
  artifact_json("windows-npcap guarded run summary", complete) +
  "," +
  artifact_json("linux-raw guarded run summary", complete) +
  "," +
  artifact_json("stm32-threadx board evidence summary", complete) +
  "]," +
  "\"completion_digest\":\"digest\"," +
  "\"digest_source\":\"\{digest_source}\"" +
  "}"
}

///|
fn completion_digest_source_json(status~ : String, complete~ : Bool) -> String {
  let target_status = if complete { "passed" } else { "missing" }
  let target_sha256 = if complete { "sha" } else { "" }
  let target_exit_code = if complete { 0 } else { -1 }
  "schema=isochronon.bottom-layer-live-evidence-completion.v1\\u000a" +
  "completion_status=\{status}\\u000a" +
  "kit_sha256=sha\\u000a" +
  "kit_digest=digest\\u000a" +
  "require_pcap_artifact_checks=True\\u000a" +
  "require_pcap_tshark_checks=True\\u000a" +
  "target_evidence=windows-npcap|\{target_status}|\{target_sha256}|\{target_exit_code};" +
  "linux-raw|\{target_status}|\{target_sha256}|\{target_exit_code};" +
  "stm32-threadx|\{target_status}|\{target_sha256}|\{target_exit_code}\\u000a" +
  "commands_text_sha256=sha"
}

///|
fn target_json(
  target : String,
  kind : String,
  status : String,
  present : Bool,
  check_exit_code : Int,
) -> String {
  "{\"target\":\"\{target}\"," +
  "\"kind\":\"\{kind}\"," +
  "\"path\":\"_build/\{target}.json\"," +
  "\"present\":\{bool_json(present)}," +
  "\"bytes\":\{if present { 1 } else { 0 }}," +
  "\"sha256\":\"\{if present { "sha" } else { "" }}\"," +
  "\"status\":\"\{status}\"," +
  "\"check_command_name\":\"\{if present { target + " checker" } else { "" }}\"," +
  "\"check_exit_code\":\{check_exit_code}}"
}

///|
fn kit_command_json() -> String {
  command_json(name="bottom-layer verification kit checker", args=[
    "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-bottom-layer-live-verification-kit.ps1",
    "-KitPath", "_build/kit/kit.json", "-RequireNoLiveExecution", "-RequireMultitargetSuite",
    "-RequireProviderManifest", "-RequireBlockedLiveEvidence",
  ])
}

///|
fn guarded_command_json(target : String) -> String {
  command_json(name="\{target} guarded live evidence checker", args=[
    "-ExecutionPolicy",
    "Bypass",
    "-File",
    "scripts\\check-native-live-evidence-guarded-run.ps1",
    "-GuardedRunSummaryPath",
    "_build/\{target}.json",
    "-RequireLiveExecution",
    "-RequireReadyBundle",
    "-RequireExecutedLiveCommands",
    "-RequirePcapArtifactChecks",
    "-RequirePcapTSharkChecks",
  ])
}

///|
fn board_command_json() -> String {
  command_json(name="stm32-threadx board evidence checker", args=[
    "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-threadx-board-evidence-summary.ps1",
    "-SummaryPath", "_build/stm32-threadx.json", "-RequireCompleteEvidence",
  ])
}

///|
fn command_json(name~ : String, args~ : Array[String]) -> String {
  "{\"name\":\"\{name}\"," +
  "\"executable\":\"powershell\"," +
  "\"args\":[\{args_json(args)}]," +
  "\"command_text\":\"powershell \{name}\"," +
  "\"exit_code\":0," +
  "\"stdout_path\":\"_build/completion/\{name}.stdout.txt\"," +
  "\"stdout_bytes\":1," +
  "\"stdout_sha256\":\"sha\"," +
  "\"stderr_path\":\"_build/completion/\{name}.stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha\"}"
}

///|
fn artifact_json(label : String, present : Bool) -> String {
  "{\"label\":\"\{label}\"," +
  "\"path\":\"_build/completion/\{label}\"," +
  "\"present\":\{bool_json(present)}," +
  "\"bytes\":\{if present { 1 } else { 0 }}," +
  "\"sha256\":\"\{if present { "sha" } else { "" }}\"}"
}

///|
fn missing_or_blocked_json(complete : Bool) -> String {
  if complete {
    "[]"
  } else {
    "[\"windows-npcap\",\"linux-raw\",\"stm32-threadx\"]"
  }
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
fn digest_facts() -> BottomLayerLiveCompletionDigestFacts {
  {
    verification_kit_sha256: "sha",
    verification_kit_digest: "digest",
    windows_npcap_summary_sha256: "sha",
    linux_raw_summary_sha256: "sha",
    stm32_threadx_board_sha256: "sha",
  }
}

///|
fn stdout_record(
  label : String,
  stdout : String,
) -> BottomLayerLiveCompletionStdoutRecord {
  { label, stdout }
}

///|
fn completion_file_facts(
  complete? : Bool = true,
  commands_text_sha256? : String = "sha",
  commands_text_lines? : Array[String] = completion_command_text_lines(
    complete~,
  ),
  verification_kit_path? : String = "_build/kit/kit.json",
  verification_kit_digest? : String = "digest",
  target_path? : String = "",
  target_sha256? : String = "sha",
  command_stdout_bytes? : Int = 1,
  artifact_sha256? : String = "sha",
  artifact_path? : String = "",
  extra_command_stream_fact? : Bool = false,
) -> BottomLayerLiveCompletionFileFacts {
  let command_facts : Array[BottomLayerLiveCompletionCommandStreamFact] = []
  if complete || extra_command_stream_fact {
    command_facts.push(
      completion_command_stream_fact(
        "bottom-layer verification kit checker", "stdout", command_stdout_bytes,
        "sha",
      ),
    )
    command_facts.push(
      completion_command_stream_fact(
        "bottom-layer verification kit checker", "stderr", 0, "sha",
      ),
    )
  }
  if complete {
    for target in ["windows-npcap", "linux-raw"] {
      command_facts.push(
        completion_command_stream_fact(
          "\{target} guarded live evidence checker",
          "stdout",
          command_stdout_bytes,
          "sha",
        ),
      )
      command_facts.push(
        completion_command_stream_fact(
          "\{target} guarded live evidence checker",
          "stderr",
          0,
          "sha",
        ),
      )
    }
    command_facts.push(
      completion_command_stream_fact(
        "stm32-threadx board evidence checker", "stdout", command_stdout_bytes, "sha",
      ),
    )
    command_facts.push(
      completion_command_stream_fact(
        "stm32-threadx board evidence checker", "stderr", 0, "sha",
      ),
    )
  }
  {
    commands_text_fact: completion_file_fact(
      "completion commands text", "_build/completion/commands.txt", true, 1, commands_text_sha256,
    ),
    commands_text_lines,
    verification_kit_fact: completion_file_fact(
      "bottom-layer verification kit",
      verification_kit_path,
      complete,
      if complete {
        1
      } else {
        0
      },
      if complete {
        "sha"
      } else {
        ""
      },
    ),
    verification_kit_digest: if complete {
      verification_kit_digest
    } else {
      ""
    },
    target_facts: [
      completion_target_file_fact(
        "windows-npcap", complete, target_sha256, target_path,
      ),
      completion_target_file_fact(
        "linux-raw", complete, target_sha256, target_path,
      ),
      completion_target_file_fact(
        "stm32-threadx", complete, target_sha256, target_path,
      ),
    ],
    command_stream_facts: command_facts,
    artifact_facts: [
      completion_file_fact(
        "completion commands text", "_build/completion/completion commands text",
        true, 1, artifact_sha256,
      ),
      completion_file_fact(
        "bottom-layer verification kit",
        if artifact_path == "" {
          "_build/completion/bottom-layer verification kit"
        } else {
          artifact_path
        },
        complete,
        if complete {
          1
        } else {
          0
        },
        if complete {
          artifact_sha256
        } else {
          ""
        },
      ),
      completion_file_fact(
        "windows-npcap guarded run summary",
        if artifact_path == "" {
          "_build/completion/windows-npcap guarded run summary"
        } else {
          artifact_path
        },
        complete,
        if complete {
          1
        } else {
          0
        },
        if complete {
          artifact_sha256
        } else {
          ""
        },
      ),
      completion_file_fact(
        "linux-raw guarded run summary",
        if artifact_path == "" {
          "_build/completion/linux-raw guarded run summary"
        } else {
          artifact_path
        },
        complete,
        if complete {
          1
        } else {
          0
        },
        if complete {
          artifact_sha256
        } else {
          ""
        },
      ),
      completion_file_fact(
        "stm32-threadx board evidence summary",
        if artifact_path == "" {
          "_build/completion/stm32-threadx board evidence summary"
        } else {
          artifact_path
        },
        complete,
        if complete {
          1
        } else {
          0
        },
        if complete {
          artifact_sha256
        } else {
          ""
        },
      ),
    ],
  }
}

///|
fn completion_command_text_lines(complete? : Bool = true) -> Array[String] {
  if !complete {
    return []
  }
  [
    "powershell bottom-layer verification kit checker", "powershell windows-npcap guarded live evidence checker",
    "powershell linux-raw guarded live evidence checker", "powershell stm32-threadx board evidence checker",
  ]
}

///|
fn completion_command_text_lines_without_last() -> Array[String] {
  let lines = completion_command_text_lines()
  let trimmed : Array[String] = []
  for index in 0..<3 {
    trimmed.push(lines[index])
  }
  trimmed
}

///|
fn completion_file_fact(
  label : String,
  path : String,
  present : Bool,
  bytes : Int,
  sha256 : String,
) -> BottomLayerLiveCompletionFileFact {
  { label, path, present, bytes, sha256 }
}

///|
fn completion_target_file_fact(
  target : String,
  present : Bool,
  sha256 : String,
  path_override : String,
) -> BottomLayerLiveCompletionTargetFileFact {
  {
    target,
    path: if path_override == "" {
      "_build/\{target}.json"
    } else {
      path_override
    },
    present,
    bytes: if present {
      1
    } else {
      0
    },
    sha256: if present {
      sha256
    } else {
      ""
    },
  }
}

///|
fn completion_command_stream_fact(
  command_name : String,
  stream : String,
  bytes : Int,
  sha256 : String,
) -> BottomLayerLiveCompletionCommandStreamFact {
  {
    command_name,
    stream,
    path: "_build/completion/\{command_name}.\{stream}.txt",
    present: true,
    bytes,
    sha256,
  }
}
