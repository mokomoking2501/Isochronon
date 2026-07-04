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
test "bottom-layer request digest fact policy accepts matching source and external facts" {
  let report = bottom_layer_live_request_digest_fact_policy_report_from_json(
    request_json(kit_present=true),
    digest_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_live_request_digest_fact_policy_schema(),
  )
  assert_eq(report.request_schema, bottom_layer_live_request_policy_schema())
  assert_eq(report.digest_source_line_count, 20)
  assert_eq(report.digest_source_shape_failure_count, 0)
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_request_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer request digest fact policy rejects external kit hash mismatch" {
  let report = bottom_layer_live_request_digest_fact_policy_report_from_json(
    request_json(kit_present=true),
    {
      verification_kit_sha256: "stale-sha",
      verification_kit_digest: "digest",
      commands_text_sha256: "sha",
    },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 1)
}

///|
test "bottom-layer request digest fact policy rejects external commands text hash mismatch" {
  let report = bottom_layer_live_request_digest_fact_policy_report_from_json(
    request_json(kit_present=true),
    {
      verification_kit_sha256: "sha",
      verification_kit_digest: "digest",
      commands_text_sha256: "stale-sha",
    },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 1)
}

///|
test "bottom-layer request digest fact policy rejects stale digest source text" {
  let report = bottom_layer_live_request_digest_fact_policy_report_from_json(
    request_json(kit_present=true).replace(
      old="linux_interface=eth0",
      new="linux_interface=eth1",
    ),
    digest_facts(),
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_line_count, 20)
  assert_eq(report.digest_source_mismatch_count, 1)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
}

///|
test "bottom-layer request file fact policy accepts matching facts" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=true),
    request_file_facts(kit_present=true),
  )
  assert_true(report.passes())
  assert_eq(report.schema, bottom_layer_live_request_file_fact_policy_schema())
  assert_eq(report.request_schema, bottom_layer_live_request_policy_schema())
  assert_eq(report.status, "request-ready")
  assert_eq(report.target_count, 3)
  assert_eq(report.command_count, 10)
  assert_eq(report.artifact_count, 2)
  assert_eq(report.artifact_fact_count, 2)
  assert_eq(report.commands_text_line_count, 10)
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_mismatch_count, 0)
  assert_eq(report.verification_kit_file_fact_mismatch_count, 0)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_request_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer request file fact policy accepts missing kit facts" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=false),
    request_file_facts(kit_present=false),
  )
  assert_true(report.passes())
}

///|
test "bottom-layer request file fact policy rejects commands text hash drift" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=true),
    request_file_facts(kit_present=true, commands_text_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer request file fact policy rejects commands text path drift" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=true),
    request_file_facts(
      kit_present=true,
      commands_text_path="_build/stale-commands.txt",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer request file fact policy rejects commands text line drift" {
  let lines = request_command_text_lines()
  lines[1] = "powershell scripts/run-native-live-evidence-bundle.ps1 --stale"
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=true),
    request_file_facts(kit_present=true, commands_text_lines=lines),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_line_count, 10)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer request file fact policy rejects commands text line count drift" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=true),
    request_file_facts(
      kit_present=true,
      commands_text_lines=request_command_text_lines_without_last(),
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_line_count, 9)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer request file fact policy rejects verification kit digest drift" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=true),
    request_file_facts(kit_present=true, verification_kit_digest="stale-digest"),
  )
  assert_true(!report.passes())
  assert_true(report.verification_kit_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer request file fact policy rejects verification kit hash drift" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=true),
    request_file_facts(kit_present=true, verification_kit_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.verification_kit_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer request file fact policy rejects present kit path drift" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=true),
    request_file_facts(
      kit_present=true,
      verification_kit_path="_build/stale-kit.json",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.verification_kit_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer request file fact policy rejects missing kit path drift" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=false),
    request_file_facts(
      kit_present=false,
      verification_kit_path="_build/stale-kit.json",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.verification_kit_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer request file fact policy rejects artifact hash drift" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=true),
    request_file_facts(kit_present=true, artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer request file fact policy rejects missing artifact path drift" {
  let report = bottom_layer_live_request_file_fact_policy_report_from_json(
    request_json(kit_present=false),
    request_file_facts(kit_present=false, artifact_path="_build/stale-artifact"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
fn request_json(
  kit_present~ : Bool,
  completion_requires_complete? : Bool = true,
) -> String {
  let digest_source = request_digest_source_json(
    kit_present, completion_requires_complete,
  )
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
  "\"digest_source\":\"\{digest_source}\"" +
  "}"
}

///|
fn digest_facts() -> BottomLayerLiveRequestDigestFacts {
  {
    verification_kit_sha256: "sha",
    verification_kit_digest: "digest",
    commands_text_sha256: "sha",
  }
}

///|
fn request_file_facts(
  kit_present~ : Bool,
  commands_text_path? : String = "_build/request/commands.txt",
  commands_text_sha256? : String = "sha",
  commands_text_lines? : Array[String] = request_command_text_lines(),
  verification_kit_path? : String = "_build/kit/kit.json",
  verification_kit_sha256? : String = "sha",
  verification_kit_digest? : String = "digest",
  artifact_sha256? : String = "sha",
  artifact_path? : String = "",
) -> BottomLayerLiveRequestFileFacts {
  {
    commands_text_fact: request_file_fact(
      "request commands text", commands_text_path, true, 1, commands_text_sha256,
    ),
    commands_text_lines,
    verification_kit_fact: request_file_fact(
      "bottom-layer verification kit",
      verification_kit_path,
      kit_present,
      if kit_present {
        1
      } else {
        0
      },
      if kit_present {
        verification_kit_sha256
      } else {
        ""
      },
    ),
    verification_kit_digest: if kit_present {
      verification_kit_digest
    } else {
      ""
    },
    artifact_facts: [
      request_file_fact(
        "request commands text",
        if artifact_path == "" {
          "_build/request/request commands text"
        } else {
          artifact_path
        },
        true,
        1,
        artifact_sha256,
      ),
      request_file_fact(
        "bottom-layer verification kit",
        if artifact_path == "" {
          "_build/request/bottom-layer verification kit"
        } else {
          artifact_path
        },
        kit_present,
        if kit_present {
          1
        } else {
          0
        },
        if kit_present {
          artifact_sha256
        } else {
          ""
        },
      ),
    ],
  }
}

///|
fn request_command_text_lines(
  completion_requires_complete? : Bool = true,
) -> Array[String] {
  [
    command_text_from_args([
      "scripts\\native-live-evidence-bundle.ps1", "-Adapter", "npcap",
    ]),
    command_text_from_args([
      "scripts\\run-native-live-evidence-bundle.ps1", "-AllowLiveExecution",
    ]),
    command_text_from_args([
      "scripts\\check-native-live-evidence-guarded-run.ps1", "-RequireLiveExecution",
      "-RequireReadyBundle", "-RequireExecutedLiveCommands",
    ]),
    command_text_from_args([
      "scripts\\native-live-evidence-bundle.ps1", "-Adapter", "raw-socket",
    ]),
    command_text_from_args([
      "scripts\\run-native-live-evidence-bundle.ps1", "-AllowLiveExecution",
    ]),
    command_text_from_args([
      "scripts\\check-native-live-evidence-guarded-run.ps1", "-RequireLiveExecution",
      "-RequireReadyBundle", "-RequireExecutedLiveCommands",
    ]),
    command_text_from_args([
      "scripts\\threadx-board-evidence-summary-template.ps1", "-Check",
    ]),
    command_text_from_args([
      "scripts\\check-threadx-board-evidence-summary.ps1", "-RequireCompleteEvidence",
    ]),
    command_text_from_args([
      "scripts\\bottom-layer-live-evidence-completion.ps1",
    ]),
    command_text_from_args(
      completion_checker_args(completion_requires_complete),
    ),
  ]
}

///|
fn request_command_text_lines_without_last() -> Array[String] {
  let lines = request_command_text_lines()
  let trimmed : Array[String] = []
  for index in 0..<9 {
    trimmed.push(lines[index])
  }
  trimmed
}

///|
fn request_file_fact(
  label : String,
  path : String,
  present : Bool,
  bytes : Int,
  sha256 : String,
) -> BottomLayerLiveRequestFileFact {
  { label, path, present, bytes, sha256 }
}

///|
fn request_digest_source_json(
  kit_present : Bool,
  completion_requires_complete : Bool,
) -> String {
  let kit_sha256 = if kit_present { "sha" } else { "" }
  let kit_digest = if kit_present { "digest" } else { "" }
  let target_digest_text = [
    target_digest_source_line("windows-npcap", "win.json", 3),
    target_digest_source_line("linux-raw", "linux.json", 3),
    target_digest_source_line("stm32-threadx", "board.json", 2),
  ].join("\\u000a")
  let command_digest_text = [
    command_digest_source_line(
      "windows-npcap",
      "prepare-live-bundle",
      "windows npcap live evidence bundle",
      false,
      ["scripts\\native-live-evidence-bundle.ps1", "-Adapter", "npcap"],
    ),
    command_digest_source_line(
      "windows-npcap",
      "execute-live",
      "windows npcap guarded live run",
      true,
      ["scripts\\run-native-live-evidence-bundle.ps1", "-AllowLiveExecution"],
    ),
    command_digest_source_line(
      "windows-npcap",
      "check-live",
      "windows npcap guarded live evidence checker",
      false,
      [
        "scripts\\check-native-live-evidence-guarded-run.ps1", "-RequireLiveExecution",
        "-RequireReadyBundle", "-RequireExecutedLiveCommands",
      ],
    ),
    command_digest_source_line(
      "linux-raw",
      "prepare-live-bundle",
      "linux raw live evidence bundle",
      false,
      ["scripts\\native-live-evidence-bundle.ps1", "-Adapter", "raw-socket"],
    ),
    command_digest_source_line(
      "linux-raw",
      "execute-live",
      "linux raw guarded live run",
      true,
      ["scripts\\run-native-live-evidence-bundle.ps1", "-AllowLiveExecution"],
    ),
    command_digest_source_line(
      "linux-raw",
      "check-live",
      "linux raw guarded live evidence checker",
      false,
      [
        "scripts\\check-native-live-evidence-guarded-run.ps1", "-RequireLiveExecution",
        "-RequireReadyBundle", "-RequireExecutedLiveCommands",
      ],
    ),
    command_digest_source_line(
      "stm32-threadx",
      "prepare-board-template",
      "stm32 threadx blocked evidence template",
      false,
      ["scripts\\threadx-board-evidence-summary-template.ps1", "-Check"],
    ),
    command_digest_source_line(
      "stm32-threadx",
      "check-board-evidence",
      "stm32 threadx complete board evidence checker",
      false,
      [
        "scripts\\check-threadx-board-evidence-summary.ps1", "-RequireCompleteEvidence",
      ],
    ),
    command_digest_source_line(
      "all",
      "summarize-completion",
      "bottom layer live evidence completion",
      false,
      ["scripts\\bottom-layer-live-evidence-completion.ps1"],
    ),
    command_digest_source_line(
      "all",
      "check-completion",
      "bottom layer live evidence completion checker",
      false,
      completion_checker_args(completion_requires_complete),
    ),
  ].join("\\u000a")
  [
    "schema=isochronon.bottom-layer-live-evidence-request.v1",
    "kit_sha256=\{kit_sha256}",
    "kit_digest=\{kit_digest}",
    "windows_interface=npf0",
    "linux_interface=eth0",
    "board_id=board-a",
    "targets=\{target_digest_text}",
    "commands=\{command_digest_text}",
    "commands_text_sha256=sha",
  ].join("\\u000a")
}

///|
fn target_digest_source_line(
  target : String,
  artifact : String,
  command_count : Int,
) -> String {
  "\{target}|\{artifact}|\{command_count}"
}

///|
fn command_digest_source_line(
  target : String,
  phase : String,
  name : String,
  may_open : Bool,
  args : Array[String],
) -> String {
  let may_open_text = ps_bool_digest_text(may_open)
  "\{target}|\{phase}|\{name}|\{may_open_text}|\{command_text_from_args(args)}"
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
  "\"command_text\":\"\{json_escape(command_text_from_args(args))}\"," +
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
fn command_text_from_args(args : ArrayView[String]) -> String {
  "powershell " +
  args[0].replace(old="\\", new="/") +
  completion_command_suffix(args)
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
  value
  .replace(old="\\", new="\\\\")
  .replace(old="\"", new="\\\"")
  .replace(old="\n", new="\\n")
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
