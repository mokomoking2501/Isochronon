///|
test "bottom-layer verification kit policy accepts ready no-live kit" {
  let report = bottom_layer_verification_kit_policy_report_from_json(
    ready_kit_json(),
  )
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, bottom_layer_verification_kit_policy_schema())
  assert_eq(report.status, "verification-kit-ready")
  assert_eq(report.provider_filter, "all")
  assert_eq(report.target, "wasm-gc")
  assert_eq(report.command_count, 4)
  assert_eq(report.artifact_count, 3)
  assert_eq(report.blocked_live_evidence_count, 5)
  assert_eq(report.provider_live_cli_migration_count, 2)
  assert_true(!report.executes_live_io)
  assert_true(!report.may_open_device_now)
  assert_true(!report.live_evidence_present)
  assert_eq(report.multitarget_suite_status, "handoff-suite-ready")
  assert_eq(report.multitarget_suite_target_count, 3)
  assert_eq(report.provider_manifest_status, "handoff-manifest-ready")
  assert_eq(report.provider_manifest_provider_count, 2)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_cross_file_digest)
  assert_true(!report.replaces_stdout_pass_tokens)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer verification kit policy rejects failed status by default" {
  let report = bottom_layer_verification_kit_policy_report_from_json(
    failed_kit_json(),
  )
  assert_true(!report.passes())
  assert_true(report.status_policy_failure_count > 0)
}

///|
test "bottom-layer verification kit policy can allow failed status" {
  let requirement : BottomLayerVerificationKitPolicyRequirement = {
    allow_failed: true,
    require_ready: false,
    require_no_live_execution: true,
    require_multitarget_suite: false,
    require_provider_manifest: false,
    require_blocked_live_evidence: true,
    require_provider_live_cli_migration: true,
  }
  let report = bottom_layer_verification_kit_policy_report_from_json(
    failed_kit_json(),
    requirement~,
  )
  assert_true(report.passes())
}

///|
test "bottom-layer verification kit policy rejects live execution flags" {
  let report = bottom_layer_verification_kit_policy_report_from_json(
    ready_kit_json().replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "bottom-layer verification kit policy rejects composition coupling" {
  let report = bottom_layer_verification_kit_policy_report_from_json(
    ready_kit_json().replace(
      old="\"lockwire_protocol_stack_dependency\":\"none\"",
      new="\"lockwire_protocol_stack_dependency\":\"profinet_master\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.composition_boundary_failure_count > 0)
}

///|
test "bottom-layer verification kit policy rejects multitarget count mismatch" {
  let report = bottom_layer_verification_kit_policy_report_from_json(
    ready_kit_json().replace(old="\"target_count\":3", new="\"target_count\":2"),
  )
  assert_true(!report.passes())
  assert_true(report.multitarget_policy_failure_count > 0)
}

///|
test "bottom-layer verification kit policy rejects provider manifest evidence mismatch" {
  let report = bottom_layer_verification_kit_policy_report_from_json(
    ready_kit_json().replace(
      old="\"evidence_slot_count\":42",
      new="\"evidence_slot_count\":41",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.provider_manifest_policy_failure_count > 0)
}

///|
test "bottom-layer verification kit policy rejects missing command" {
  let report = bottom_layer_verification_kit_policy_report_from_json(
    ready_kit_json().replace(
      old="\"name\":\"provider harness handoff manifest checker\"",
      new="\"name\":\"provider harness handoff typo\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "bottom-layer verification kit policy rejects missing blocked evidence id" {
  let report = bottom_layer_verification_kit_policy_report_from_json(
    ready_kit_json().replace(
      old="\"id\":\"pcap-tshark-oracle\"",
      new="\"id\":\"pcap-oracle-typo\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.blocked_live_evidence_failure_count > 0)
}

///|
test "bottom-layer verification kit policy rejects migration outside provider harness" {
  let report = bottom_layer_verification_kit_policy_report_from_json(
    ready_kit_json().replace(
      old="\"to\":\"fieldbus_core/profinet_master_harness provider entry\"",
      new="\"to\":\"profinet_master/cmd/main\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.provider_live_cli_migration_failure_count > 0)
}

///|
test "bottom-layer verification kit policy rejects missing artifact label" {
  let report = bottom_layer_verification_kit_policy_report_from_json(
    ready_kit_json().replace(
      old=artifact_json("provider harness handoff manifest"),
      new=artifact_json("provider harness typo"),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "bottom-layer verification kit stdout marker policy accepts checker pass markers" {
  let report = bottom_layer_verification_kit_stdout_marker_policy_report([
    stdout_record(
      "multitarget_suite_check_stdout", "multitarget_link_evidence_handoff_suite_check=PASS\n",
    ),
    stdout_record(
      "provider_manifest_check_stdout", "provider_harness_handoff_manifest_check=PASS\n",
    ),
  ])
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_verification_kit_stdout_marker_policy_schema(),
  )
  assert_eq(report.record_count, 2)
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 0)
  assert_true(!report.replaces_stdout_file_read)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer verification kit stdout marker policy rejects missing multitarget pass marker" {
  let report = bottom_layer_verification_kit_stdout_marker_policy_report([
    stdout_record("multitarget_suite_check_stdout", "check=FAIL\n"),
    stdout_record(
      "provider_manifest_check_stdout", "provider_harness_handoff_manifest_check=PASS\n",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 1)
}

///|
test "bottom-layer verification kit stdout marker policy rejects missing provider stdout record" {
  let report = bottom_layer_verification_kit_stdout_marker_policy_report([
    stdout_record(
      "multitarget_suite_check_stdout", "multitarget_link_evidence_handoff_suite_check=PASS\n",
    ),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 1)
  assert_eq(report.marker_failure_count, 0)
}

///|
test "bottom-layer verification kit digest fact policy accepts matching source and external digests" {
  let report = bottom_layer_verification_kit_digest_fact_policy_report_from_json(
    ready_kit_json(),
    digest_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_verification_kit_digest_fact_policy_schema(),
  )
  assert_eq(report.kit_schema, bottom_layer_verification_kit_policy_schema())
  assert_eq(report.digest_source_line_count, 11)
  assert_eq(report.digest_source_shape_failure_count, 0)
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_kit_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer verification kit digest fact policy rejects external provider digest mismatch" {
  let report = bottom_layer_verification_kit_digest_fact_policy_report_from_json(
    ready_kit_json(),
    {
      multitarget_digest: "multitarget-digest",
      provider_digest: "stale-provider-digest",
    },
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_mismatch_count, 0)
  assert_eq(report.cross_file_digest_mismatch_count, 1)
}

///|
test "bottom-layer verification kit digest fact policy rejects stale digest source text" {
  let report = bottom_layer_verification_kit_digest_fact_policy_report_from_json(
    ready_kit_json().replace(
      old="provider_digest=provider-digest",
      new="provider_digest=stale-provider-digest",
    ),
    digest_facts(),
  )
  assert_true(!report.passes())
  assert_eq(report.digest_source_line_count, 11)
  assert_eq(report.digest_source_mismatch_count, 1)
  assert_eq(report.cross_file_digest_mismatch_count, 0)
}

///|
test "bottom-layer verification kit file fact policy accepts ready facts" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(
    report.schema,
    bottom_layer_verification_kit_file_fact_policy_schema(),
  )
  assert_eq(report.kit_schema, bottom_layer_verification_kit_policy_schema())
  assert_eq(report.status, "verification-kit-ready")
  assert_eq(report.command_count, 4)
  assert_eq(report.artifact_count, 3)
  assert_eq(report.expected_command_stream_fact_count, 8)
  assert_eq(report.command_stream_fact_count, 8)
  assert_eq(report.artifact_fact_count, 3)
  assert_eq(report.commands_text_line_count, 4)
  assert_eq(report.commands_text_file_fact_mismatch_count, 0)
  assert_eq(report.commands_text_line_mismatch_count, 0)
  assert_eq(report.multitarget_suite_file_fact_mismatch_count, 0)
  assert_eq(report.provider_manifest_file_fact_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_kit_digest_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "bottom-layer verification kit file fact policy rejects commands text hash drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(commands_text_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects commands text path drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(commands_text_path="_build/stale-commands.txt"),
  )
  assert_true(!report.passes())
  assert_true(report.commands_text_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects commands text line drift" {
  let lines = kit_command_text_lines()
  lines[2] = "powershell provider harness stale manifest"
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(commands_text_lines=lines),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_line_count, 4)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects commands text line count drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(commands_text_lines=kit_command_text_lines_without_last()),
  )
  assert_true(!report.passes())
  assert_eq(report.commands_text_line_count, 3)
  assert_true(report.commands_text_line_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects multitarget digest drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(multitarget_digest="stale-digest"),
  )
  assert_true(!report.passes())
  assert_true(report.multitarget_suite_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects multitarget path drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(multitarget_path="_build/stale-multitarget.json"),
  )
  assert_true(!report.passes())
  assert_true(report.multitarget_suite_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects multitarget live flag drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(multitarget_executes_live_io=true),
  )
  assert_true(!report.passes())
  assert_true(report.multitarget_suite_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects multitarget target count drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(multitarget_target_count=2),
  )
  assert_true(!report.passes())
  assert_true(report.multitarget_suite_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects provider hash drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(provider_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.provider_manifest_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects provider path drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(provider_path="_build/stale-provider.json"),
  )
  assert_true(!report.passes())
  assert_true(report.provider_manifest_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects provider digest drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(provider_digest="stale-digest"),
  )
  assert_true(!report.passes())
  assert_true(report.provider_manifest_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects provider dependency drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(provider_protocol_stack_dependency="profinet_master"),
  )
  assert_true(!report.passes())
  assert_true(report.provider_manifest_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects provider evidence count drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(provider_evidence_slot_count=41),
  )
  assert_true(!report.passes())
  assert_true(report.provider_manifest_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects command stream drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(command_stdout_bytes=2),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects command stream path drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(command_stream_path="_build/stale-stream.txt"),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects artifact hash drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "bottom-layer verification kit file fact policy rejects artifact path drift" {
  let report = bottom_layer_verification_kit_file_fact_policy_report_from_json(
    ready_kit_json(),
    kit_file_facts(artifact_path="_build/stale-artifact"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
fn ready_kit_json() -> String {
  kit_json(status="verification-kit-ready")
}

///|
fn failed_kit_json() -> String {
  kit_json(status="failed")
}

///|
fn kit_json(status~ : String) -> String {
  let digest_source = kit_digest_source_json(status~)
  "{" +
  "\"schema\":\"isochronon.bottom-layer-live-verification-kit.v1\"," +
  "\"status\":\"\{status}\"," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/bottom-layer-live-verification-kit\"," +
  "\"provider_filter\":\"all\"," +
  "\"target\":\"wasm-gc\"," +
  "\"executes_live_io\":false," +
  "\"may_open_device_now\":false," +
  "\"live_evidence_present\":false," +
  "\"composition_boundary\":{" +
  "\"lockwire_protocol_stack_dependency\":\"none\"," +
  "\"protocol_stack_lockwire_dependency\":\"none\"," +
  "\"composition_seam\":\"fieldbus_core provider harness\"," +
  "\"provider_harness_boundary\":\"fieldbus_core/*_harness\"" +
  "}," +
  "\"multitarget_suite\":{" +
  "\"path\":\"_build/kit/multitarget.json\"," +
  "\"sha256\":\"sha\"," +
  "\"digest\":\"multitarget-digest\"," +
  "\"status\":\"\{if status == "verification-kit-ready" { "handoff-suite-ready" } else { "missing" }}\"," +
  "\"target_count\":3" +
  "}," +
  "\"provider_manifest\":{" +
  "\"path\":\"_build/kit/provider.json\"," +
  "\"sha256\":\"sha\"," +
  "\"digest\":\"provider-digest\"," +
  "\"status\":\"\{if status == "verification-kit-ready" { "handoff-manifest-ready" } else { "missing" }}\"," +
  "\"provider_count\":2," +
  "\"handoff_count\":42," +
  "\"evidence_slot_count\":42" +
  "}," +
  "\"provider_live_cli_migration\":[" +
  migration_json(
    "moonecat-list-if-scan", "MoonECAT/cmd/main live list-if and scan commands",
    "fieldbus_core/moonecat_master_harness provider entry",
  ) +
  "," +
  migration_json(
    "profinet-dcp-rpc-pcap", "profinet_master/cmd/main dcp, rpc-b4*, and pcap-baseline live commands",
    "fieldbus_core/profinet_master_harness provider entry",
  ) +
  "]," +
  "\"blocked_live_evidence\":[" +
  blocked_json("windows-npcap-live") +
  "," +
  blocked_json("linux-raw-live") +
  "," +
  blocked_json("stm32-threadx-board") +
  "," +
  blocked_json("pcap-tshark-oracle") +
  "," +
  blocked_json("device-interoperability") +
  "]," +
  "\"commands\":[" +
  command_json(
    "multitarget link evidence handoff suite", "scripts\\multitarget-link-evidence-handoff-suite.ps1",
  ) +
  "," +
  command_json(
    "multitarget link evidence handoff suite checker", "scripts\\check-multitarget-link-evidence-handoff-suite.ps1",
  ) +
  "," +
  command_json(
    "provider harness handoff manifest", "scripts\\provider-harness-handoff-manifest.ps1",
  ) +
  "," +
  command_json(
    "provider harness handoff manifest checker", "scripts\\check-provider-harness-handoff-manifest.ps1",
  ) +
  "]," +
  "\"commands_text_path\":\"_build/kit/commands.txt\"," +
  "\"commands_text_sha256\":\"sha\"," +
  "\"artifacts\":[" +
  artifact_json("bottom-layer kit commands text") +
  "," +
  artifact_json("multitarget handoff suite summary") +
  "," +
  artifact_json("provider harness handoff manifest") +
  "]," +
  "\"kit_digest\":\"digest\"," +
  "\"digest_source\":\"\{digest_source}\"" +
  "}"
}

///|
fn kit_digest_source_json(status~ : String) -> String {
  "schema=isochronon.bottom-layer-live-verification-kit.v1\\u000a" +
  "status=\{status}\\u000a" +
  "provider_filter=all\\u000a" +
  "target=wasm-gc\\u000a" +
  "multitarget_sha256=sha\\u000a" +
  "multitarget_digest=multitarget-digest\\u000a" +
  "provider_sha256=sha\\u000a" +
  "provider_digest=provider-digest\\u000a" +
  "commands_text_sha256=sha\\u000a" +
  "blocked=windows-npcap-live,linux-raw-live,stm32-threadx-board,pcap-tshark-oracle,device-interoperability\\u000a" +
  "migration=moonecat-list-if-scan,profinet-dcp-rpc-pcap"
}

///|
fn migration_json(id : String, from : String, to : String) -> String {
  "{\"id\":\"\{id}\"," +
  "\"from\":\"\{from}\"," +
  "\"to\":\"\{to}\"," +
  "\"status\":\"handoff-required\"}"
}

///|
fn blocked_json(id : String) -> String {
  "{\"id\":\"\{id}\"," +
  "\"status\":\"blocked\"," +
  "\"reason\":\"requires real evidence\"}"
}

///|
fn command_json(name : String, script : String) -> String {
  "{\"name\":\"\{name}\"," +
  "\"executable\":\"powershell\"," +
  "\"args\":[\"-ExecutionPolicy\",\"Bypass\",\"-File\",\"\{script.replace(old="\\", new="\\\\")}\"]," +
  "\"command_text\":\"powershell \{name}\"," +
  "\"exit_code\":0," +
  "\"stdout_path\":\"_build/kit/\{name}.stdout.txt\"," +
  "\"stdout_bytes\":1," +
  "\"stdout_sha256\":\"sha\"," +
  "\"stderr_path\":\"_build/kit/\{name}.stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha\"}"
}

///|
fn artifact_json(label : String) -> String {
  "{\"label\":\"\{label}\"," +
  "\"path\":\"_build/kit/\{label}\"," +
  "\"present\":true," +
  "\"bytes\":1," +
  "\"sha256\":\"sha\"}"
}

///|
fn digest_facts() -> BottomLayerVerificationKitDigestFacts {
  {
    multitarget_digest: "multitarget-digest",
    provider_digest: "provider-digest",
  }
}

///|
fn stdout_record(
  label : String,
  stdout : String,
) -> BottomLayerVerificationKitStdoutRecord {
  { label, stdout }
}

///|
fn kit_file_facts(
  commands_text_path? : String = "_build/kit/commands.txt",
  commands_text_sha256? : String = "sha",
  commands_text_lines? : Array[String] = kit_command_text_lines(),
  multitarget_path? : String = "_build/kit/multitarget.json",
  multitarget_sha256? : String = "sha",
  multitarget_digest? : String = "multitarget-digest",
  multitarget_status? : String = "handoff-suite-ready",
  multitarget_target_count? : Int = 3,
  multitarget_executes_live_io? : Bool = false,
  multitarget_may_open_device_now? : Bool = false,
  provider_path? : String = "_build/kit/provider.json",
  provider_sha256? : String = "sha",
  provider_digest? : String = "provider-digest",
  provider_status? : String = "handoff-manifest-ready",
  provider_count? : Int = 2,
  provider_handoff_count? : Int = 42,
  provider_evidence_slot_count? : Int = 42,
  provider_executes_live_io? : Bool = false,
  provider_may_open_device_now? : Bool = false,
  provider_protocol_stack_dependency? : String = "none",
  command_stdout_bytes? : Int = 1,
  command_stream_path? : String = "",
  artifact_sha256? : String = "sha",
  artifact_path? : String = "",
) -> BottomLayerVerificationKitFileFacts {
  {
    commands_text_fact: kit_file_fact(
      "bottom-layer kit commands text", commands_text_path, true, 1, commands_text_sha256,
    ),
    commands_text_lines,
    multitarget_suite_fact: {
      label: "multitarget handoff suite summary",
      path: multitarget_path,
      present: true,
      bytes: 1,
      sha256: multitarget_sha256,
      digest: multitarget_digest,
      status: multitarget_status,
      target_count: multitarget_target_count,
      executes_live_io: multitarget_executes_live_io,
      may_open_device_now: multitarget_may_open_device_now,
    },
    provider_manifest_fact: {
      label: "provider harness handoff manifest",
      path: provider_path,
      present: true,
      bytes: 1,
      sha256: provider_sha256,
      digest: provider_digest,
      status: provider_status,
      provider_count,
      handoff_count: provider_handoff_count,
      evidence_slot_count: provider_evidence_slot_count,
      executes_live_io: provider_executes_live_io,
      may_open_device_now: provider_may_open_device_now,
      protocol_stack_dependency: provider_protocol_stack_dependency,
    },
    command_stream_facts: [
      kit_command_stream_fact(
        "multitarget link evidence handoff suite",
        "stdout",
        command_stdout_bytes,
        "sha",
        path=command_stream_path,
      ),
      kit_command_stream_fact(
        "multitarget link evidence handoff suite", "stderr", 0, "sha",
      ),
      kit_command_stream_fact(
        "multitarget link evidence handoff suite checker", "stdout", command_stdout_bytes,
        "sha",
      ),
      kit_command_stream_fact(
        "multitarget link evidence handoff suite checker", "stderr", 0, "sha",
      ),
      kit_command_stream_fact(
        "provider harness handoff manifest", "stdout", command_stdout_bytes, "sha",
      ),
      kit_command_stream_fact(
        "provider harness handoff manifest", "stderr", 0, "sha",
      ),
      kit_command_stream_fact(
        "provider harness handoff manifest checker", "stdout", command_stdout_bytes,
        "sha",
      ),
      kit_command_stream_fact(
        "provider harness handoff manifest checker", "stderr", 0, "sha",
      ),
    ],
    artifact_facts: [
      kit_file_fact(
        "bottom-layer kit commands text",
        if artifact_path == "" {
          "_build/kit/bottom-layer kit commands text"
        } else {
          artifact_path
        },
        true,
        1,
        artifact_sha256,
      ),
      kit_file_fact(
        "multitarget handoff suite summary",
        if artifact_path == "" {
          "_build/kit/multitarget handoff suite summary"
        } else {
          artifact_path
        },
        true,
        1,
        artifact_sha256,
      ),
      kit_file_fact(
        "provider harness handoff manifest",
        if artifact_path == "" {
          "_build/kit/provider harness handoff manifest"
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
fn kit_command_text_lines() -> Array[String] {
  [
    "powershell multitarget link evidence handoff suite", "powershell multitarget link evidence handoff suite checker",
    "powershell provider harness handoff manifest", "powershell provider harness handoff manifest checker",
  ]
}

///|
fn kit_command_text_lines_without_last() -> Array[String] {
  let lines = kit_command_text_lines()
  let trimmed : Array[String] = []
  for index in 0..<3 {
    trimmed.push(lines[index])
  }
  trimmed
}

///|
fn kit_file_fact(
  label : String,
  path : String,
  present : Bool,
  bytes : Int,
  sha256 : String,
) -> BottomLayerVerificationKitFileFact {
  { label, path, present, bytes, sha256 }
}

///|
fn kit_command_stream_fact(
  command_name : String,
  stream : String,
  bytes : Int,
  sha256 : String,
  path? : String = "",
) -> BottomLayerVerificationKitCommandStreamFact {
  {
    command_name,
    stream,
    path: if path == "" {
      "_build/kit/\{command_name}.\{stream}.txt"
    } else {
      path
    },
    present: true,
    bytes,
    sha256,
  }
}
