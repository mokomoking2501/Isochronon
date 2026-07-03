///|
test "bottom-layer request policy accepts request-ready no-live package" {
  let report = bottom_layer_live_request_policy_report_from_json(
    request_json(kit_present=true),
    requirement=bottom_layer_live_request_full_requirement(),
  )
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, bottom_layer_live_request_policy_schema())
  assert_eq(report.status, "request-ready")
  assert_eq(report.target_count, 3)
  assert_eq(report.command_count, 10)
  assert_eq(report.artifact_count, 2)
  assert_eq(report.live_command_count, 2)
  assert_true(report.verification_kit_present)
  assert_eq(report.windows_command_count, 3)
  assert_eq(report.linux_command_count, 3)
  assert_eq(report.stm32_threadx_command_count, 2)
  assert_eq(report.completion_command_count, 1)
  assert_true(!report.executes_live_io)
  assert_true(!report.may_open_device_now)
  assert_true(report.live_execution_delegated_to_operator)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_request_digest)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer request policy allows missing kit unless required" {
  let report = bottom_layer_live_request_policy_report_from_json(
    request_json(kit_present=false),
  )
  assert_true(report.passes())
  assert_true(!report.verification_kit_present)
}

///|
test "bottom-layer request policy rejects missing kit when required" {
  let report = bottom_layer_live_request_policy_report_from_json(
    request_json(kit_present=false),
    requirement=bottom_layer_live_request_full_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.verification_kit_policy_failure_count > 0)
}

///|
test "bottom-layer request policy rejects live execution flags" {
  let report = bottom_layer_live_request_policy_report_from_json(
    request_json(kit_present=true).replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "bottom-layer request policy rejects non delegated live execution" {
  let report = bottom_layer_live_request_policy_report_from_json(
    request_json(kit_present=true).replace(
      old="\"live_execution_delegated_to_operator\":true",
      new="\"live_execution_delegated_to_operator\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "bottom-layer request policy rejects missing target" {
  let report = bottom_layer_live_request_policy_report_from_json(
    request_json(kit_present=true).replace(
      old="\"target\":\"stm32-threadx\"",
      new="\"target\":\"linux-raw\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.target_policy_failure_count > 0)
}

///|
test "bottom-layer request policy rejects wrong live command count" {
  let report = bottom_layer_live_request_policy_report_from_json(
    request_json(kit_present=true).replace(
      old="\"may_open_device_when_run\":true",
      new="\"may_open_device_when_run\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "bottom-layer request policy rejects non-operator command" {
  let report = bottom_layer_live_request_policy_report_from_json(
    request_json(kit_present=true).replace(
      old="\"must_be_run_by_operator\":true",
      new="\"must_be_run_by_operator\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "bottom-layer request policy rejects completion command without require complete" {
  let report = bottom_layer_live_request_policy_report_from_json(
    request_json(kit_present=true, completion_requires_complete=false),
    requirement=bottom_layer_live_request_full_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.completion_command_failure_count > 0)
}

///|
test "bottom-layer request policy rejects missing artifact label" {
  let report = bottom_layer_live_request_policy_report_from_json(
    request_json(kit_present=true).replace(
      old=artifact_json("request commands text", true),
      new=artifact_json("request commands typo", true),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
fn request_json(
  kit_present~ : Bool,
  completion_requires_complete? : Bool = true,
) -> String {
  "{" +
  "\"schema\":\"isochronon.bottom-layer-live-evidence-request.v1\"," +
  "\"status\":\"request-ready\"," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/request\"," +
  "\"executes_live_io\":false," +
  "\"may_open_device_now\":false," +
  "\"live_execution_delegated_to_operator\":true," +
  "\"verification_kit\":{" +
  "\"path\":\"_build/kit/kit.json\"," +
  "\"present\":\{bool_json(kit_present)}," +
  "\"sha256\":\"\{if kit_present { "sha" } else { "" }}\"," +
  "\"digest\":\"\{if kit_present { "digest" } else { "" }}\"" +
  "}," +
  "\"evidence_root\":\"_build/intake\"," +
  "\"windows_interface_name\":\"npf0\"," +
  "\"linux_interface_name\":\"eth0\"," +
  "\"board_id\":\"board-a\"," +
  "\"targets\":[" +
  target_json("windows-npcap", "win.json", 3) +
  "," +
  target_json("linux-raw", "linux.json", 3) +
  "," +
  target_json("stm32-threadx", "board.json", 2) +
  "]," +
  "\"commands\":[" +
  command_json(
    "windows npcap live evidence bundle",
    "windows-npcap",
    "prepare-live-bundle",
    false,
    ["scripts\\native-live-evidence-bundle.ps1", "-Adapter", "npcap"],
  ) +
  "," +
  command_json(
    "windows npcap guarded live run",
    "windows-npcap",
    "execute-live",
    true,
    ["scripts\\run-native-live-evidence-bundle.ps1", "-AllowLiveExecution"],
  ) +
  "," +
  command_json(
    "windows npcap guarded live evidence checker",
    "windows-npcap",
    "check-live",
    false,
    [
      "scripts\\check-native-live-evidence-guarded-run.ps1", "-RequireLiveExecution",
      "-RequireReadyBundle", "-RequireExecutedLiveCommands",
    ],
  ) +
  "," +
  command_json(
    "linux raw live evidence bundle",
    "linux-raw",
    "prepare-live-bundle",
    false,
    ["scripts\\native-live-evidence-bundle.ps1", "-Adapter", "raw-socket"],
  ) +
  "," +
  command_json(
    "linux raw guarded live run",
    "linux-raw",
    "execute-live",
    true,
    ["scripts\\run-native-live-evidence-bundle.ps1", "-AllowLiveExecution"],
  ) +
  "," +
  command_json(
    "linux raw guarded live evidence checker",
    "linux-raw",
    "check-live",
    false,
    [
      "scripts\\check-native-live-evidence-guarded-run.ps1", "-RequireLiveExecution",
      "-RequireReadyBundle", "-RequireExecutedLiveCommands",
    ],
  ) +
  "," +
  command_json(
    "stm32 threadx blocked evidence template",
    "stm32-threadx",
    "prepare-board-template",
    false,
    ["scripts\\threadx-board-evidence-summary-template.ps1", "-Check"],
  ) +
  "," +
  command_json(
    "stm32 threadx complete board evidence checker",
    "stm32-threadx",
    "check-board-evidence",
    false,
    [
      "scripts\\check-threadx-board-evidence-summary.ps1", "-RequireCompleteEvidence",
    ],
  ) +
  "," +
  command_json(
    "bottom layer live evidence completion",
    "all",
    "summarize-completion",
    false,
    ["scripts\\bottom-layer-live-evidence-completion.ps1"],
  ) +
  "," +
  command_json(
    "bottom layer live evidence completion checker",
    "all",
    "check-completion",
    false,
    completion_checker_args(completion_requires_complete),
  ) +
  "]," +
  "\"commands_text_path\":\"_build/request/commands.txt\"," +
  "\"commands_text_sha256\":\"sha\"," +
  "\"completion_summary_path\":\"_build/completion/summary.json\"," +
  "\"artifacts\":[" +
  artifact_json("request commands text", true) +
  "," +
  artifact_json("bottom-layer verification kit", kit_present) +
  "]," +
  "\"request_digest\":\"digest\"," +
  "\"digest_source\":\"source\"" +
  "}"
}

///|
fn target_json(
  target : String,
  artifact : String,
  command_count : Int,
) -> String {
  "{\"target\":\"\{target}\"," +
  "\"required_artifact\":\"\{artifact}\"," +
  "\"operator_inputs\":[\"operator\"]," +
  "\"command_count\":\{command_count}}"
}

///|
fn command_json(
  name : String,
  target : String,
  phase : String,
  may_open : Bool,
  args : Array[String],
) -> String {
  "{\"name\":\"\{name}\"," +
  "\"target\":\"\{target}\"," +
  "\"phase\":\"\{phase}\"," +
  "\"executable\":\"powershell\"," +
  "\"args\":[\{args_json(args)}]," +
  "\"command_text\":\"\{json_escape("powershell " + args[0] + completion_command_suffix(args))}\"," +
  "\"may_open_device_when_run\":\{bool_json(may_open)}," +
  "\"must_be_run_by_operator\":true}"
}

///|
fn completion_checker_args(requires_complete : Bool) -> Array[String] {
  if requires_complete {
    [
      "scripts\\check-bottom-layer-live-evidence-completion.ps1", "-RequireNoLiveExecution",
      "-RequireComplete", "-RequireVerificationKit", "-RequireAllTargets",
    ]
  } else {
    [
      "scripts\\check-bottom-layer-live-evidence-completion.ps1", "-RequireNoLiveExecution",
      "-RequireVerificationKit", "-RequireAllTargets",
    ]
  }
}

///|
fn completion_command_suffix(args : ArrayView[String]) -> String {
  if args.any(fn(arg) { arg == "-RequireComplete" }) {
    " -RequireComplete"
  } else {
    ""
  }
}

///|
fn artifact_json(label : String, present : Bool) -> String {
  "{\"label\":\"\{label}\"," +
  "\"path\":\"_build/request/\{label}\"," +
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
    text = text + "\"\{json_escape(arg)}\""
  }
  text
}

///|
fn json_escape(value : String) -> String {
  value.replace(old="\\", new="\\\\").replace(old="\"", new="\\\"")
}

///|
fn bool_json(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
