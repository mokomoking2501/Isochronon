///|
test "provider handoff evidence report moves ps1 policy into mbt tests" {
  let report = provider_handoff_evidence_report()
  assert_true(report.passes())
  assert_eq(report.schema, provider_handoff_evidence_schema())
  assert_eq(report.provider_count, 2)
  assert_eq(report.handoff_count, 42)
  assert_eq(report.evidence_slot_count, report.handoff_count)
  assert_eq(report.live_default_open_allowed_count, 0)
  assert_eq(report.lockwire_dependency_count, 0)
  assert_eq(report.provider_boundary_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "provider handoff evidence canonical lines cover both providers" {
  let lines = provider_handoff_evidence_lines()
  assert_eq(lines.length(), 44)
  assert_true(lines[0].contains("provider=moonecat"))
  assert_true(lines.any(fn(line) { line.contains("command=list-if") }))
  assert_true(lines.any(fn(line) { line.contains("provider=profinet") }))
  assert_true(lines.any(fn(line) { line.contains("command=rpc-b4") }))
  assert_true(
    lines.all(fn(line) {
      !line.contains("live_evidence_present=true") &&
      !line.contains("lockwire_dependency_count=1") &&
      !line.contains("entry=MoonECAT/") &&
      !line.contains("entry=profinet_master/")
    }),
  )
}

///|
test "provider handoff evidence digest is deterministic" {
  let lines = provider_handoff_evidence_lines()
  let digest = stable_lines_digest(lines)
  assert_eq(digest, stable_lines_digest(provider_handoff_evidence_lines()))
  assert_eq(digest, provider_handoff_evidence_report().policy_digest)
  assert_true(digest > 0)
}

///|
test "provider handoff manifest json policy validates schema and no live flags" {
  let report = provider_handoff_manifest_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, provider_handoff_manifest_schema())
  assert_eq(report.provider_count, 2)
  assert_eq(report.provider_array_count, 2)
  assert_eq(report.handoff_count, 2)
  assert_eq(report.handoff_array_count, 2)
  assert_eq(report.evidence_slot_count, 2)
  assert_eq(report.provider_name_coverage_count, 2)
  assert_eq(report.provider_policy_failure_count, 0)
  assert_eq(report.handoff_policy_failure_count, 0)
  assert_eq(report.parse_error_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "provider handoff manifest json policy rejects live execution flags" {
  let report = provider_handoff_manifest_policy_report_from_json(
    valid_provider_handoff_manifest_json().replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.executes_live_io)
}

///|
test "provider handoff manifest json policy rejects count mismatch" {
  let report = provider_handoff_manifest_policy_report_from_json(
    valid_provider_handoff_manifest_json().replace(
      old="\"handoff_count\":2",
      new="\"handoff_count\":3",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.handoff_count, 3)
  assert_eq(report.handoff_array_count, 2)
}

///|
test "provider handoff manifest json policy rejects protocol owned entry" {
  let report = provider_handoff_manifest_policy_report_from_json(
    valid_provider_handoff_manifest_json().replace(
      old="fieldbus_core/moonecat_master_harness",
      new="MoonECAT/runtime",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.handoff_policy_failure_count, 1)
}

///|
test "provider handoff manifest digest fact policy accepts matching source and facts" {
  let report = provider_handoff_manifest_digest_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    provider_manifest_digest_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    provider_handoff_manifest_digest_fact_policy_schema(),
  )
  assert_eq(report.manifest_schema, provider_handoff_manifest_schema())
  assert_eq(report.provider_filter, "all")
  assert_eq(report.target, "wasm-gc")
  assert_eq(report.provider_count, 2)
  assert_eq(report.handoff_count, 2)
  assert_eq(report.evidence_slot_count, 2)
  assert_eq(report.digest_source_field_count, 10)
  assert_eq(report.digest_source_shape_failure_count, 0)
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_manifest_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "provider handoff manifest digest fact policy rejects commands text hash mismatch" {
  let report = provider_handoff_manifest_digest_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    { stdout_sha256: "sha-stdout", commands_text_sha256: "stale-sha" },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_fact_mismatch_count, 1)
}

///|
test "provider handoff manifest digest fact policy rejects stdout hash mismatch" {
  let report = provider_handoff_manifest_digest_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    { stdout_sha256: "stale-sha", commands_text_sha256: "sha-commands" },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_fact_mismatch_count, 1)
}

///|
test "provider handoff manifest digest fact policy rejects stale digest source text" {
  let report = provider_handoff_manifest_digest_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json().replace(
      old="\"stdout_sha256\":\"sha-stdout\",\"commands_text_sha256\":\"sha-commands\",\"provider_lines\"",
      new="\"stdout_sha256\":\"sha-stdout\",\"commands_text_sha256\":\"stale-sha\",\"provider_lines\"",
    ),
    provider_manifest_digest_facts(),
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_field_count, 10)
  assert_eq(report.digest_source_mismatch_count, 1)
  assert_eq(report.cross_file_fact_mismatch_count, 0)
}

///|
test "provider handoff manifest file fact policy accepts runner facts" {
  let report = provider_handoff_manifest_file_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    provider_manifest_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, provider_handoff_manifest_file_fact_policy_schema())
  assert_eq(report.manifest_schema, provider_handoff_manifest_schema())
  assert_eq(report.status, "handoff-manifest-ready")
  assert_eq(report.command_exit_code, 0)
  assert_eq(report.provider_count, 2)
  assert_eq(report.handoff_count, 2)
  assert_eq(report.artifact_count, 3)
  assert_eq(report.expected_command_stream_fact_count, 2)
  assert_eq(report.command_stream_fact_count, 2)
  assert_eq(report.artifact_fact_count, 3)
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_count, 1)
  assert_eq(report.commands_text_line_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.stdout_line_mismatch_count, 0)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_stdout_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_manifest_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "provider handoff manifest file fact policy rejects commands text hash drift" {
  let report = provider_handoff_manifest_file_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    provider_manifest_file_facts(commands_text_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
}

///|
test "provider handoff manifest file fact policy rejects commands text line drift" {
  let report = provider_handoff_manifest_file_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    provider_manifest_file_facts(commands_text_lines=[
      "moon run fieldbus_core/cmd/main --target wasm-gc -- harness-handoffs --provider moonecat",
    ]),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_count, 1)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "provider handoff manifest file fact policy rejects commands text line count drift" {
  let report = provider_handoff_manifest_file_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    provider_manifest_file_facts(commands_text_lines=[]),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_line_count, 0)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "provider handoff manifest file fact policy rejects command text drift" {
  let report = provider_handoff_manifest_file_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json().replace(
      old="\"command_text\":\"moon run fieldbus_core/cmd/main --target wasm-gc -- harness-handoffs --provider all\"",
      new="\"command_text\":\"moon run fieldbus_core/cmd/main --target native -- harness-handoffs --provider all\"",
    ),
    provider_manifest_file_facts(),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "provider handoff manifest file facts decode from json" {
  let facts = provider_handoff_manifest_file_facts_from_json(
    provider_manifest_file_facts_json(),
  )
  assert_eq(facts.commands_text_fact.label, "commands-text")
  assert_eq(facts.commands_text_fact.path, "_build/provider/commands.txt")
  assert_eq(facts.commands_text_fact.bytes, 20)
  assert_eq(facts.commands_text_fact.sha256, "sha-commands")
  assert_eq(facts.commands_text_lines.length(), 1)
  assert_eq(facts.stdout_fact.stream, "stdout")
  assert_eq(facts.stdout_fact.bytes, 12)
  assert_eq(facts.stdout_fact.sha256, "sha-stdout")
  assert_eq(facts.stdout_fact.lines.length(), 4)
  assert_eq(facts.stderr_fact.stream, "stderr")
  assert_eq(facts.stderr_fact.bytes, 0)
  assert_eq(facts.stderr_fact.lines.length(), 0)
  assert_eq(facts.artifact_facts.length(), 3)
  let report = provider_handoff_manifest_file_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    facts,
  )
  assert_true(report.passes())
}

///|
test "provider handoff manifest file facts decode tolerates malformed json" {
  let facts = provider_handoff_manifest_file_facts_from_json("not json")
  assert_eq(facts.commands_text_lines.length(), 0)
  assert_eq(facts.artifact_facts.length(), 0)
  let report = provider_handoff_manifest_file_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    facts,
  )
  assert_true(!report.passes())
}

///|
test "provider handoff manifest file fact policy rejects stdout stream drift" {
  let report = provider_handoff_manifest_file_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    provider_manifest_file_facts(stdout_bytes=99),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "provider handoff manifest file fact policy rejects missing stdout line" {
  let report = provider_handoff_manifest_file_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    provider_manifest_file_facts(include_all_stdout_lines=false),
  )
  assert_true(!report.passes())
  assert_true(report.stdout_line_mismatch_count > 0)
}

///|
test "provider handoff manifest file fact policy rejects artifact hash drift" {
  let report = provider_handoff_manifest_file_fact_policy_report_from_json(
    valid_provider_handoff_manifest_json(),
    provider_manifest_file_facts(artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "provider harness live run plan defaults to no live dry run" {
  let report = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "moonecat", "scan", "windows-npcap", "", false, "", "_build/provider-harness-live",
    ),
  )
  assert_true(report.passes())
  assert_eq(report.schema, provider_harness_live_run_plan_schema())
  assert_eq(report.status, "dry-run-plan-ready")
  assert_eq(report.provider_selection_count, 1)
  assert_eq(report.handoff_selection_count, 1)
  assert_true(report.target_supported)
  assert_true(!report.concrete_interface)
  assert_true(report.no_live_default)
  assert_true(!report.live_execution_requested)
  assert_true(!report.live_execution_authorized)
  assert_true(!report.executes_live_io_now)
  assert_true(!report.may_open_device_when_run)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_evidence_claim)
}

///|
test "provider harness live run plan authorizes only exact confirmed interface" {
  let report = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "profinet", "rpc-b4", "windows-npcap", "\\Device\\NPF_{TEST}", true, "\\Device\\NPF_{TEST}",
      "_build/provider-harness-live",
    ),
  )
  assert_true(report.passes())
  assert_eq(report.status, "live-run-authorized")
  assert_true(report.live_execution_requested)
  assert_true(report.live_execution_authorized)
  assert_true(report.concrete_interface)
  assert_true(report.exact_confirmation_required)
  assert_true(report.exact_confirmation_matched)
  assert_true(!report.executes_live_io_now)
  assert_true(report.may_open_device_when_run)
  assert_eq(report.policy_failure_count, 0)
}

///|
test "provider harness live run plan rejects missing confirmation" {
  let report = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "profinet", "rpc-b4", "windows-npcap", "\\Device\\NPF_{TEST}", true, "", "_build/provider-harness-live",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.status, "blocked-live-confirmation")
  assert_true(report.live_execution_requested)
  assert_true(!report.live_execution_authorized)
  assert_true(!report.may_open_device_when_run)
  assert_true(report.policy_failure_count > 0)
}

///|
test "provider harness live run plan rejects placeholder interface" {
  let report = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "moonecat", "run", "linux-raw", "<INTERFACE_NAME>", true, "<INTERFACE_NAME>",
      "_build/provider-harness-live",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.status, "blocked-live-interface")
  assert_true(!report.concrete_interface)
  assert_true(!report.live_execution_authorized)
  assert_true(!report.may_open_device_when_run)
}

///|
test "provider harness live run plan rejects unknown handoff and unsupported target" {
  let unknown = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "moonecat", "flash-firmware", "windows-npcap", "", false, "", "_build/provider-harness-live",
    ),
  )
  assert_true(!unknown.passes())
  assert_eq(unknown.status, "blocked-provider-handoff")
  assert_eq(unknown.handoff_selection_count, 0)
  let unsupported = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "profinet", "scan", "stm32-threadx", "", false, "", "_build/provider-harness-live",
    ),
  )
  assert_true(!unsupported.passes())
  assert_eq(unsupported.status, "blocked-target")
  assert_true(!unsupported.target_supported)
}

///|
test "provider harness live run plan lines expose execution boundary" {
  let report = provider_harness_live_run_plan_report(
    provider_harness_live_run_request(
      "moonecat", "scan", "windows-npcap", "", false, "", "_build/provider-harness-live",
    ),
  )
  let lines = provider_harness_live_run_plan_lines(report)
  assert_eq(lines.length(), 5)
  assert_true(lines[0].contains("status=dry-run-plan-ready"))
  assert_true(lines[2].contains("executes_live_io_now=false"))
  assert_true(lines[2].contains("may_open_device_when_run=false"))
  assert_true(lines[3].contains("protocol_stack_dependency=none"))
  assert_true(lines[3].contains("live_evidence_claim=false"))
}

///|
test "multitarget bottom layer evidence policy covers windows linux and threadx" {
  let report = multitarget_bottom_layer_evidence_report(seed=757)
  assert_true(report.passes())
  assert_eq(report.target_count, 3)
  assert_eq(report.windows_target_count, 1)
  assert_eq(report.linux_target_count, 1)
  assert_eq(report.stm32_threadx_target_count, 1)
  assert_eq(report.host_no_live_plan_ready_count, 2)
  assert_eq(report.embedded_blocked_target_count, 1)
  assert_eq(report.threadx_requirement_count, 10)
  assert_eq(report.threadx_blocked_requirement_count, 10)
  assert_eq(report.expected_shell_command_log_count, 8)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "multitarget bottom layer evidence lines keep live claims blocked" {
  let lines = multitarget_bottom_layer_evidence_lines(seed=757)
  assert_eq(lines.length(), 4)
  assert_true(lines.any(fn(line) { line.contains("target=windows-npcap") }))
  assert_true(lines.any(fn(line) { line.contains("target=linux-raw") }))
  assert_true(lines.any(fn(line) { line.contains("target=stm32-threadx") }))
  assert_true(lines.any(fn(line) { line.contains("threadx requirements=10") }))
  assert_true(
    lines.all(fn(line) { !line.contains("live_evidence_present=true") }),
  )
  assert_true(
    lines.any(fn(line) {
      line.contains("target=stm32-threadx") &&
      line.contains("no_live_plan_ready=false")
    }),
  )
}

///|
test "multitarget bottom layer evidence digest is deterministic" {
  let first = multitarget_bottom_layer_evidence_report(seed=757)
  let second = multitarget_bottom_layer_evidence_report(seed=757)
  assert_eq(first.policy_digest, second.policy_digest)
  assert_eq(
    first.policy_digest,
    stable_lines_digest(multitarget_bottom_layer_evidence_lines(seed=757)),
  )
}

///|
fn valid_provider_handoff_manifest_json() -> String {
  "{" +
  "\"schema\":\"fieldbus_core.provider-harness-handoff-manifest.v1\"," +
  "\"status\":\"handoff-manifest-ready\"," +
  "\"provider_filter\":\"all\"," +
  "\"target\":\"wasm-gc\"," +
  "\"executes_live_io\":false," +
  "\"may_open_device_now\":false," +
  "\"protocol_stack_dependency\":\"none\"," +
  "\"provider_harness_boundary\":\"fieldbus_core/*_harness\"," +
  "\"command\":{" +
  "\"name\":\"fieldbus provider harness handoff inventory\"," +
  "\"command_text\":\"moon run fieldbus_core/cmd/main --target wasm-gc -- harness-handoffs --provider all\"," +
  "\"exit_code\":0," +
  "\"stdout_path\":\"_build/provider/stdout.txt\"," +
  "\"stdout_bytes\":12," +
  "\"stdout_sha256\":\"sha-stdout\"," +
  "\"stderr_path\":\"_build/provider/stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha-stderr\"}," +
  "\"commands_text_path\":\"_build/provider/commands.txt\"," +
  "\"commands_text_sha256\":\"sha-commands\"," +
  "\"provider_count\":2," +
  "\"handoff_count\":2," +
  "\"evidence_slot_count\":2," +
  "\"providers\":[" +
  "{\"provider\":\"moonecat\",\"summary_line\":\"provider=moonecat handoffs=1\",\"live_default_open_allowed_count\":0,\"lockwire_dependency_count\":0,\"live_evidence_present\":\"false\"}," +
  "{\"provider\":\"profinet\",\"summary_line\":\"provider=profinet handoffs=1\",\"live_default_open_allowed_count\":0,\"lockwire_dependency_count\":0,\"live_evidence_present\":\"false\"}" +
  "]," +
  "\"handoffs\":[" +
  "{\"provider\":\"moonecat\",\"command\":\"list-if\",\"line\":\"handoff provider=moonecat command=list-if\",\"capability\":\"ethercat-interface-list\",\"required_binding_id\":\"windows-npcap\",\"manual_evidence_slot\":\"moonecat-list-if.stdout\",\"provider_harness_entry\":\"fieldbus_core/moonecat_master_harness\"}," +
  "{\"provider\":\"profinet\",\"command\":\"dcp-scan\",\"line\":\"handoff provider=profinet command=dcp-scan\",\"capability\":\"profinet-dcp-scan\",\"required_binding_id\":\"windows-npcap\",\"manual_evidence_slot\":\"profinet-dcp-scan.stdout\",\"provider_harness_entry\":\"fieldbus_core/profinet_master_harness\"}" +
  "]," +
  "\"artifacts\":[" +
  provider_manifest_artifact_json(
    "commands-text", "_build/provider/commands.txt", 20, "sha-commands",
  ) +
  "," +
  provider_manifest_artifact_json(
    "stdout-log", "_build/provider/stdout.txt", 12, "sha-stdout",
  ) +
  "," +
  provider_manifest_artifact_json(
    "stderr-log", "_build/provider/stderr.txt", 0, "sha-stderr",
  ) +
  "]," +
  "\"digest_source\":\{provider_manifest_digest_source_json()}," +
  "\"manifest_digest\":\"digest-manifest\"" +
  "}"
}

///|
fn provider_manifest_digest_facts() -> ProviderHandoffManifestDigestFacts {
  { stdout_sha256: "sha-stdout", commands_text_sha256: "sha-commands" }
}

///|
fn provider_manifest_file_facts(
  commands_text_sha256? : String = "sha-commands",
  stdout_sha256? : String = "sha-stdout",
  stdout_bytes? : Int = 12,
  artifact_sha256? : String = "sha-commands",
  include_all_stdout_lines? : Bool = true,
  commands_text_lines? : Array[String] = provider_manifest_commands_text_lines(),
) -> ProviderHandoffManifestFileFacts {
  {
    commands_text_fact: provider_manifest_file_fact(
      "commands-text", "_build/provider/commands.txt", 20, commands_text_sha256,
    ),
    commands_text_lines,
    stdout_fact: {
      stream: "stdout",
      path: "_build/provider/stdout.txt",
      present: true,
      bytes: stdout_bytes,
      sha256: stdout_sha256,
      lines: provider_manifest_stdout_lines(include_all_stdout_lines~),
    },
    stderr_fact: {
      stream: "stderr",
      path: "_build/provider/stderr.txt",
      present: true,
      bytes: 0,
      sha256: "sha-stderr",
      lines: [],
    },
    artifact_facts: [
      provider_manifest_file_fact(
        "commands-text", "_build/provider/commands.txt", 20, artifact_sha256,
      ),
      provider_manifest_file_fact(
        "stdout-log", "_build/provider/stdout.txt", 12, "sha-stdout",
      ),
      provider_manifest_file_fact(
        "stderr-log", "_build/provider/stderr.txt", 0, "sha-stderr",
      ),
    ],
  }
}

///|
fn provider_manifest_commands_text_lines() -> Array[String] {
  [
    "moon run fieldbus_core/cmd/main --target wasm-gc -- harness-handoffs --provider all",
  ]
}

///|
fn provider_manifest_file_fact(
  label : String,
  path : String,
  bytes : Int,
  sha256 : String,
) -> ProviderHandoffManifestFileFact {
  { label, path, present: true, bytes, sha256 }
}

///|
fn provider_manifest_stdout_lines(
  include_all_stdout_lines? : Bool = true,
) -> Array[String] {
  if include_all_stdout_lines {
    [
      "provider=moonecat handoffs=1", "provider=profinet handoffs=1", "handoff provider=moonecat command=list-if",
      "handoff provider=profinet command=dcp-scan",
    ]
  } else {
    [
      "provider=moonecat handoffs=1", "provider=profinet handoffs=1", "handoff provider=moonecat command=list-if",
    ]
  }
}

///|
fn provider_manifest_artifact_json(
  label : String,
  path : String,
  bytes : Int,
  sha256 : String,
) -> String {
  "{\"label\":\"\{label}\"," +
  "\"path\":\"\{path}\"," +
  "\"present\":true," +
  "\"bytes\":\{bytes}," +
  "\"sha256\":\"\{sha256}\"}"
}

///|
fn provider_manifest_command_stream_fact_json(
  stream : String,
  path : String,
  bytes : Int,
  sha256 : String,
  lines : Array[String],
) -> String {
  "{\"stream\":" +
  file_facts_json_string(stream) +
  "," +
  "\"path\":" +
  file_facts_json_string(path) +
  "," +
  "\"present\":true," +
  "\"bytes\":\{bytes}," +
  "\"sha256\":" +
  file_facts_json_string(sha256) +
  "," +
  "\"lines\":" +
  file_facts_json_string_array(lines) +
  "}"
}

///|
fn provider_manifest_file_facts_json() -> String {
  "{" +
  "\"commands_text_fact\":" +
  provider_manifest_artifact_json(
    "commands-text", "_build/provider/commands.txt", 20, "sha-commands",
  ) +
  "," +
  "\"commands_text_lines\":" +
  file_facts_json_string_array(provider_manifest_commands_text_lines()) +
  "," +
  "\"stdout_fact\":" +
  provider_manifest_command_stream_fact_json(
    "stdout",
    "_build/provider/stdout.txt",
    12,
    "sha-stdout",
    provider_manifest_stdout_lines(),
  ) +
  "," +
  "\"stderr_fact\":" +
  provider_manifest_command_stream_fact_json(
    "stderr",
    "_build/provider/stderr.txt",
    0,
    "sha-stderr",
    [],
  ) +
  "," +
  "\"artifact_facts\":[" +
  provider_manifest_artifact_json(
    "commands-text", "_build/provider/commands.txt", 20, "sha-commands",
  ) +
  "," +
  provider_manifest_artifact_json(
    "stdout-log", "_build/provider/stdout.txt", 12, "sha-stdout",
  ) +
  "," +
  provider_manifest_artifact_json(
    "stderr-log", "_build/provider/stderr.txt", 0, "sha-stderr",
  ) +
  "]}"
}

///|
fn file_facts_json_string(value : String) -> String {
  "\"" +
  value
  .replace(old="\\", new="\\\\")
  .replace(old="\"", new="\\\"")
  .replace(old="\r", new="\\r")
  .replace(old="\n", new="\\n") +
  "\""
}

///|
fn file_facts_json_string_array(values : Array[String]) -> String {
  let encoded : Array[String] = []
  for value in values {
    encoded.push(file_facts_json_string(value))
  }
  "[" + encoded.join(",") + "]"
}

///|
fn provider_manifest_digest_source_json() -> String {
  "{" +
  "\"schema\":\"fieldbus_core.provider-harness-handoff-manifest.v1\"," +
  "\"provider_filter\":\"all\"," +
  "\"target\":\"wasm-gc\"," +
  "\"provider_count\":2," +
  "\"handoff_count\":2," +
  "\"evidence_slot_count\":2," +
  "\"stdout_sha256\":\"sha-stdout\"," +
  "\"commands_text_sha256\":\"sha-commands\"," +
  "\"provider_lines\":[\"provider=moonecat handoffs=1\",\"provider=profinet handoffs=1\"]," +
  "\"handoff_lines\":[\"handoff provider=moonecat command=list-if\",\"handoff provider=profinet command=dcp-scan\"]" +
  "}"
}
