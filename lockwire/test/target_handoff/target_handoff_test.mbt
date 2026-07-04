///|
test "target handoff policy accepts windows npcap host plan" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("windows-npcap"),
  )
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, target_handoff_policy_schema())
  assert_eq(report.target, "windows-npcap")
  assert_eq(report.adapter, "npcap")
  assert_eq(report.command_count, 4)
  assert_eq(report.script_ref_count, 4)
  assert_true(!report.executes_live_io)
  assert_true(!report.may_open_device_now)
  assert_true(report.policy_requires_operator_review)
  assert_true(report.policy_requires_exact_interface_confirmation)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_cross_file_digest)
  assert_true(!report.replaces_stdout_pass_tokens)
  assert_true(!report.live_io_evidence)
}

///|
test "target handoff policy accepts linux raw host plan" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("linux-raw"),
  )
  assert_true(report.passes())
  assert_eq(report.target, "linux-raw")
  assert_eq(report.adapter, "raw-socket")
  assert_eq(report.interface_placeholder, "<RAW_SOCKET_INTERFACE_NAME>")
}

///|
test "target handoff policy accepts stm32 threadx blocked plan" {
  let requirement : TargetHandoffPolicyRequirement = {
    expected_target: "stm32-threadx",
    require_no_live_execution: true,
    require_host_commands: false,
    require_blocked_embedded: true,
  }
  let report = target_handoff_policy_report_from_json(
    embedded_target_json(),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.target, "stm32-threadx")
  assert_eq(report.status, "blocked")
  assert_eq(report.command_count, 0)
  assert_eq(report.script_ref_count, 0)
  assert_eq(report.blocked_reason_count, 5)
  assert_true(!report.policy_requires_exact_interface_confirmation)
}

///|
test "target handoff policy rejects explicit target mismatch" {
  let requirement : TargetHandoffPolicyRequirement = {
    expected_target: "linux-raw",
    require_no_live_execution: true,
    require_host_commands: true,
    require_blocked_embedded: true,
  }
  let report = target_handoff_policy_report_from_json(
    host_target_json("windows-npcap"),
    requirement~,
  )
  assert_true(!report.passes())
  assert_true(report.target_policy_failure_count > 0)
}

///|
test "target handoff policy rejects top level live flags" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("windows-npcap").replace(
      old="\"executes_live_io\":false,\"may_open_device_now\":false",
      new="\"executes_live_io\":true,\"may_open_device_now\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "target handoff policy rejects missing host command shape" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("windows-npcap").replace(
      old="\"name\":\"target guarded live execution\"",
      new="\"name\":\"target guarded live typo\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.host_command_shape_failure_count > 0)
}

///|
test "target handoff policy rejects command execution during plan generation" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("windows-npcap").replace(
      old="\"name\":\"target no-live readiness gate\",\"purpose\":\"fixture command\",\"may_open_nic_when_run\":false,\"executes_now\":false",
      new="\"name\":\"target no-live readiness gate\",\"purpose\":\"fixture command\",\"may_open_nic_when_run\":false,\"executes_now\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
  assert_true(report.host_command_shape_failure_count > 0)
}

///|
test "target handoff policy rejects no-live command may-open drift" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("linux-raw").replace(
      old="\"name\":\"target no-live evidence bundle\",\"purpose\":\"fixture command\",\"may_open_nic_when_run\":false,\"executes_now\":false",
      new="\"name\":\"target no-live evidence bundle\",\"purpose\":\"fixture command\",\"may_open_nic_when_run\":true,\"executes_now\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.host_command_shape_failure_count > 0)
}

///|
test "target handoff policy rejects dangerous powershell args" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("windows-npcap").replace(
      old="\"-AllowLiveExecution\"",
      new="\"-EncodedCommand\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.host_command_shape_failure_count > 0)
}

///|
test "target handoff policy rejects guarded live command without exact confirmation" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("windows-npcap").replace(
      old=",\"-ConfirmInterfaceName\",\"<NPF_INTERFACE_NAME>\"",
      new="",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.host_command_shape_failure_count > 0)
}

///|
test "target handoff policy rejects host adapter mismatch" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("windows-npcap").replace(
      old="\"adapter\":\"npcap\"",
      new="\"adapter\":\"raw-socket\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.host_command_shape_failure_count > 0)
}

///|
test "target handoff policy rejects missing host script ref" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("windows-npcap").replace(
      old="\"scripts\\\\native-live-evidence-bundle.ps1\",\"scripts\\\\run-native-live-evidence-bundle.ps1\"",
      new="\"scripts\\\\native-live-evidence-bundle.ps1\",\"scripts\\\\run-native-live-evidence-bundle-typo.ps1\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.script_ref_failure_count > 0)
}

///|
test "target handoff policy rejects embedded live commands" {
  let report = target_handoff_policy_report_from_json(
    embedded_target_json().replace(
      old="\"commands\":[]",
      new="\"commands\":[" +
        command_json(name="target guarded live execution", may_open=true, args=[
          "-ExecutionPolicy", "Bypass", "-File", "scripts\\run-native-live-evidence-bundle.ps1",
          "-AllowLiveExecution",
        ]) +
        "]",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.embedded_policy_failure_count > 0)
}

///|
test "target handoff policy rejects embedded blocked reason gaps" {
  let report = target_handoff_policy_report_from_json(
    embedded_target_json().replace(
      old="\"missing ThreadX build/project integration\"",
      new="\"missing RTOS build/project integration\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.embedded_policy_failure_count > 0)
}

///|
test "target handoff policy rejects policy runner drift" {
  let report = target_handoff_policy_report_from_json(
    host_target_json("windows-npcap").replace(
      old="\"existing_guarded_runner\":\"scripts\\\\run-native-live-evidence-bundle.ps1\"",
      new="\"existing_guarded_runner\":\"scripts\\\\legacy-runner.ps1\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.policy_shape_failure_count > 0)
}

///|
test "target handoff digest fact policy accepts host plan" {
  let report = target_handoff_digest_fact_policy_report_from_json(
    host_target_json("windows-npcap"),
    digest_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, target_handoff_digest_fact_policy_schema())
  assert_eq(report.plan_schema, target_handoff_policy_schema())
  assert_eq(report.target, "windows-npcap")
  assert_eq(report.digest_source_line_count, 8)
  assert_eq(report.digest_source_shape_failure_count, 0)
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.commands_text_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_plan_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "target handoff digest fact policy accepts embedded blocked plan" {
  let report = target_handoff_digest_fact_policy_report_from_json(
    embedded_target_json(),
    digest_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.target, "stm32-threadx")
  assert_eq(report.digest_source_line_count, 8)
}

///|
test "target handoff digest fact policy rejects commands text hash mismatch" {
  let report = target_handoff_digest_fact_policy_report_from_json(
    host_target_json("linux-raw"),
    { commands_text_sha256: "stale-sha" },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.commands_text_fact_mismatch_count, 1)
}

///|
test "target handoff digest fact policy rejects stale digest source text" {
  let report = target_handoff_digest_fact_policy_report_from_json(
    host_target_json("windows-npcap").replace(
      old="commands_sha256=sha",
      new="commands_sha256=stale-sha",
    ),
    digest_facts(),
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_line_count, 8)
  assert_eq(report.digest_source_mismatch_count, 1)
  assert_eq(report.commands_text_fact_mismatch_count, 0)
}

///|
test "target handoff file fact policy accepts host plan facts" {
  let report = target_handoff_file_fact_policy_report_from_json(
    host_target_json("windows-npcap"),
    file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, target_handoff_file_fact_policy_schema())
  assert_eq(report.plan_schema, target_handoff_policy_schema())
  assert_eq(report.target, "windows-npcap")
  assert_eq(report.status, "needs-interface")
  assert_eq(report.command_count, 4)
  assert_eq(report.commands_text_line_count, 4)
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_mismatch_count, 0)
  assert_eq(report.checker_stdout_fact_mismatch_count, 0)
  assert_eq(report.checker_stdout_marker_failure_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_plan_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "target handoff file fact policy accepts embedded blocked facts" {
  let report = target_handoff_file_fact_policy_report_from_json(
    embedded_target_json(),
    file_facts(
      commands_text_lines=[],
      checker_stdout=checker_stdout(
        target="stm32-threadx",
        status="blocked",
        digest="digest",
      ),
    ),
  )
  assert_true(report.passes())
  assert_eq(report.target, "stm32-threadx")
  assert_eq(report.status, "blocked")
  assert_eq(report.command_count, 0)
  assert_eq(report.commands_text_line_count, 0)
  assert_eq(report.commands_text_line_mismatch_count, 0)
}

///|
test "target handoff file fact policy rejects commands text hash drift" {
  let report = target_handoff_file_fact_policy_report_from_json(
    host_target_json("linux-raw"),
    file_facts(
      commands_text_sha256="stale-sha",
      checker_stdout=checker_stdout(target="linux-raw"),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
  assert_eq(report.checker_stdout_marker_failure_count, 0)
}

///|
test "target handoff file fact policy rejects commands text line drift" {
  let lines = target_handoff_command_lines()
  lines[2] = "powershell stale guarded live execution"
  let report = target_handoff_file_fact_policy_report_from_json(
    host_target_json("windows-npcap"),
    file_facts(commands_text_lines=lines),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_count, 4)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "target handoff file fact policy rejects commands text line count drift" {
  let report = target_handoff_file_fact_policy_report_from_json(
    host_target_json("linux-raw"),
    file_facts(
      commands_text_lines=[
        "powershell target no-live readiness gate", "powershell target no-live evidence bundle",
      ],
      checker_stdout=checker_stdout(target="linux-raw"),
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.command_count, 4)
  assert_eq(report.commands_text_line_count, 2)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "target handoff file fact policy rejects checker stdout fact drift" {
  let report = target_handoff_file_fact_policy_report_from_json(
    host_target_json("windows-npcap"),
    file_facts(checker_stdout_present=false),
  )
  assert_true(!report.passes())
  assert_true(report.checker_stdout_fact_mismatch_count > 0)
}

///|
test "target handoff file fact policy rejects missing checker pass marker" {
  let report = target_handoff_file_fact_policy_report_from_json(
    host_target_json("windows-npcap"),
    file_facts(
      checker_stdout=checker_stdout(
        target="windows-npcap",
        status="needs-interface",
        pass=false,
      ),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.checker_stdout_marker_failure_count > 0)
}

///|
test "target handoff file fact policy rejects checker digest drift" {
  let report = target_handoff_file_fact_policy_report_from_json(
    host_target_json("windows-npcap"),
    file_facts(
      checker_stdout=checker_stdout(
        target="windows-npcap",
        status="needs-interface",
        digest="stale-digest",
      ),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.checker_stdout_marker_failure_count > 0)
}

///|
test "target handoff file fact policy rejects empty plan digest marker source" {
  let report = target_handoff_file_fact_policy_report_from_json(
    host_target_json("windows-npcap").replace(
      old="\"plan_digest\":\"digest\"",
      new="\"plan_digest\":\"\"",
    ),
    file_facts(
      checker_stdout=checker_stdout(
        target="windows-npcap",
        status="needs-interface",
        digest="",
      ),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.checker_stdout_marker_failure_count > 0)
}

///|
fn host_target_json(target : String) -> String {
  let adapter = if target == "windows-npcap" { "npcap" } else { "raw-socket" }
  let target_id = if target == "windows-npcap" {
    "target.windows.npcap.full_link"
  } else {
    "target.linux.raw_udp_pcap.full_link"
  }
  let placeholder = if target == "windows-npcap" {
    "<NPF_INTERFACE_NAME>"
  } else {
    "<RAW_SOCKET_INTERFACE_NAME>"
  }
  target_json(
    target~,
    target_id~,
    status="needs-interface",
    handoff_kind="native-guarded-live",
    adapter~,
    selected_interface=placeholder,
    interface_placeholder=placeholder,
    commands=[
      command_json(name="target no-live readiness gate", may_open=false, args=[
        "-ExecutionPolicy", "Bypass", "-File", "scripts\\native-readiness-gate.ps1",
        "-Adapter", adapter,
      ]),
      command_json(name="target no-live evidence bundle", may_open=false, args=[
        "-ExecutionPolicy", "Bypass", "-File", "scripts\\native-live-evidence-bundle.ps1",
        "-Adapter", adapter,
      ]),
      command_json(name="target guarded live execution", may_open=true, args=[
        "-ExecutionPolicy", "Bypass", "-File", "scripts\\run-native-live-evidence-bundle.ps1",
        "-BundleSummaryPath", "_build/bundle/bundle-summary.json", "-RequireReady",
        "-AllowLiveExecution", "-ConfirmInterfaceName", placeholder,
      ]),
      command_json(name="target guarded live summary checker", may_open=false, args=[
        "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-native-live-evidence-guarded-run.ps1",
        "-GuardedRunSummaryPath", "_build/guarded-live/guarded-live-run-summary.json",
        "-RequireLiveExecution", "-RequireReadyBundle", "-RequireExecutedLiveCommands",
      ]),
    ],
    existing_script_refs=[
      "scripts\\native-readiness-gate.ps1", "scripts\\native-live-evidence-bundle.ps1",
      "scripts\\run-native-live-evidence-bundle.ps1", "scripts\\check-native-live-evidence-guarded-run.ps1",
    ],
    blocked_reasons=[],
    exact_confirmation=true,
  )
}

///|
fn embedded_target_json() -> String {
  target_json(
    target="stm32-threadx",
    target_id="target.stm32.threadx.mac_can_uart",
    status="blocked",
    handoff_kind="embedded-bsp-placeholder",
    adapter="threadx-bsp",
    selected_interface="<STM32_THREADX_BSP_PROFILE>",
    interface_placeholder="<STM32_BOARD_PROFILE>",
    commands=[],
    existing_script_refs=[],
    blocked_reasons=[
      "missing STM32 BSP profile and board selection", "missing ThreadX build/project integration",
      "missing board-level MAC/DMA/CAN/UART HAL driver binding", "missing embedded packet/trace artifact path",
      "missing board smoke evidence and pcap/tshark or equivalent oracle",
    ],
    exact_confirmation=false,
  )
}

///|
fn target_json(
  target~ : String,
  target_id~ : String,
  status~ : String,
  handoff_kind~ : String,
  adapter~ : String,
  selected_interface~ : String,
  interface_placeholder~ : String,
  commands~ : Array[String],
  existing_script_refs~ : Array[String],
  blocked_reasons~ : Array[String],
  exact_confirmation~ : Bool,
) -> String {
  let digest_source = target_digest_source_json(
    target, target_id, status, adapter, selected_interface, blocked_reasons,
  )
  "{" +
  "\"schema\":\"lockwire.link-readiness-handoff-target.v1\"," +
  "\"target\":\"\{target}\"," +
  "\"target_id\":\"\{target_id}\"," +
  "\"status\":\"\{status}\"," +
  "\"handoff_kind\":\"\{handoff_kind}\"," +
  "\"adapter\":\"\{adapter}\"," +
  "\"selected_interface\":\"\{selected_interface}\"," +
  "\"interface_placeholder\":\"\{interface_placeholder}\"," +
  "\"executes_live_io\":false,\"may_open_device_now\":false," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/target\"," +
  "\"summary_path\":\"_build/target/link-readiness-handoff-target-plan.json\"," +
  "\"commands_text_path\":\"_build/target/link-readiness-handoff-target.commands.txt\"," +
  "\"commands_text_sha256\":\"sha\"," +
  "\"plan_digest\":\"digest\"," +
  "\"mode\":\"send-capture\"," +
  "\"policy\":{" +
  "\"existing_guarded_runner\":\"scripts\\\\run-native-live-evidence-bundle.ps1\"," +
  "\"existing_guarded_checker\":\"scripts\\\\check-native-live-evidence-guarded-run.ps1\"," +
  "\"require_operator_review\":true," +
  "\"require_exact_interface_confirmation\":\{bool_json(exact_confirmation)}," +
  "\"skip_pcap_artifacts\":false," +
  "\"skip_tshark\":false" +
  "}," +
  "\"existing_script_refs\":[\{string_array_json(existing_script_refs)}]," +
  "\"commands\":[\{commands.join(",")}]," +
  "\"blocked_reasons\":[\{string_array_json(blocked_reasons)}]," +
  "\"digest_source\":\"\{digest_source}\"" +
  "}"
}

///|
fn digest_facts() -> TargetHandoffDigestFacts {
  { commands_text_sha256: "sha" }
}

///|
fn file_facts(
  commands_text_sha256? : String = "sha",
  commands_text_lines? : Array[String] = target_handoff_command_lines(),
  checker_stdout? : String = checker_stdout(),
  checker_stdout_present? : Bool = true,
) -> TargetHandoffFileFacts {
  {
    commands_text_fact: file_fact(
      "target handoff commands text", "_build/target/link-readiness-handoff-target.commands.txt",
      true, 1, commands_text_sha256,
    ),
    commands_text_lines,
    checker_stdout_fact: checker_stdout_fact(
      "target handoff checker stdout", "_build/target/check-link-readiness-handoff-target-plan.stdout.txt",
      checker_stdout_present, 1, "checker-stdout-sha", checker_stdout,
    ),
  }
}

///|
fn file_fact(
  label : String,
  path : String,
  present : Bool,
  bytes : Int,
  sha256 : String,
) -> TargetHandoffFileFact {
  { label, path, present, bytes, sha256 }
}

///|
fn target_handoff_command_lines() -> Array[String] {
  [
    "powershell target no-live readiness gate", "powershell target no-live evidence bundle",
    "powershell target guarded live execution", "powershell target guarded live summary checker",
  ]
}

///|
fn checker_stdout_fact(
  label : String,
  path : String,
  present : Bool,
  bytes : Int,
  sha256 : String,
  stdout : String,
) -> TargetHandoffCheckerStdoutFact {
  { label, path, present, bytes, sha256, stdout }
}

///|
fn checker_stdout(
  target? : String = "windows-npcap",
  status? : String = "needs-interface",
  digest? : String = "digest",
  pass? : Bool = true,
) -> String {
  let marker = if pass {
    "link_readiness_handoff_target_check=PASS"
  } else {
    "link_readiness_handoff_target_check=FAIL"
  }
  [marker, "target=\{target}", "status=\{status}", "digest=\{digest}"].join(
    "\n",
  )
}

///|
fn target_digest_source_json(
  target : String,
  target_id : String,
  status : String,
  adapter : String,
  selected_interface : String,
  blocked_reasons : ArrayView[String],
) -> String {
  [
    "schema=lockwire.link-readiness-handoff-target.v1",
    "target=\{target}",
    "target_id=\{target_id}",
    "status=\{status}",
    "adapter=\{adapter}",
    "selected=\{selected_interface}",
    "commands_sha256=sha",
    "blocked=\{join_values(blocked_reasons, "|")}",
  ].join("\\u000a")
}

///|
fn command_json(
  name~ : String,
  may_open~ : Bool,
  args~ : Array[String],
) -> String {
  "{\"name\":\"\{name}\"," +
  "\"purpose\":\"fixture command\"," +
  "\"may_open_nic_when_run\":\{bool_json(may_open)}," +
  "\"executes_now\":false," +
  "\"args\":[\{string_array_json(args)}]," +
  "\"command_line\":\"powershell \{name}\"}"
}

///|
fn string_array_json(values : ArrayView[String]) -> String {
  let mut text = ""
  let mut first = true
  for value in values {
    if first {
      first = false
    } else {
      text = text + ","
    }
    text = text + "\"\{json_escape(value)}\""
  }
  text
}

///|
fn join_values(values : ArrayView[String], delimiter : String) -> String {
  let mut text = ""
  let mut first = true
  for value in values {
    if first {
      first = false
    } else {
      text = text + delimiter
    }
    text = text + value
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
