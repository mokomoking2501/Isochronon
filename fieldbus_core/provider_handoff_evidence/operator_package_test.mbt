///|
test "provider harness operator package accepts moonecat no-live chain" {
  let report = provider_harness_operator_package_policy_report(
    provider_operator_package_evidence(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, provider_harness_operator_package_schema())
  assert_eq(report.provider, "moonecat")
  assert_eq(report.handoff_command, "scan")
  assert_eq(report.manifest_provider_count, 2)
  assert_eq(report.manifest_handoff_count, 42)
  assert_true(report.manifest_policy_passed)
  assert_true(report.manifest_digest_fact_passed)
  assert_true(report.manifest_file_fact_passed)
  assert_true(report.runner_suite_passed)
  assert_true(report.live_cli_coverage_passed)
  assert_eq(report.manifest_policy_failure_count, 0)
  assert_eq(report.manifest_digest_fact_failure_count, 0)
  assert_eq(report.manifest_file_fact_failure_count, 0)
  assert_eq(report.runner_suite_failure_count, 0)
  assert_eq(report.live_cli_coverage_provider_count, 2)
  assert_eq(report.live_cli_coverage_handoff_count, 42)
  assert_eq(report.live_cli_coverage_case_count, 84)
  assert_eq(report.live_cli_ready_count, 68)
  assert_eq(report.live_cli_blocked_provider_cli_unavailable_count, 16)
  assert_eq(report.live_cli_coverage_failure_count, 0)
  assert_eq(report.inventory_alignment_failure_count, 0)
  assert_eq(report.provider_manifest_coverage_count, 1)
  assert_eq(report.handoff_manifest_coverage_count, 1)
  assert_true(report.manifest_no_live_boundary_passed)
  assert_true(report.runner_execution_boundary_passed)
  assert_eq(report.operator_package_failure_count, 0)
}

///|
test "provider harness operator package accepts profinet authorized chain" {
  let report = provider_harness_operator_package_policy_report(
    provider_operator_package_evidence(
      runner_provider="profinet",
      runner_handoff="rpc-b4",
      plan_status="live-run-authorized",
      exec_status="live-command-ready",
      allow_live=true,
      live_authorized=true,
      may_open=true,
      exact_required=true,
      exact_matched=true,
      cli_package="profinet_master/cmd/main",
      interface_flag="--iface",
      backend_arg="",
      provider_args=["192.168.0.10"],
      provider_args_required=true,
      command_text="moon run profinet_master/cmd/main -- rpc-b4 --iface '\\Device\\NPF_{TEST}' 192.168.0.10",
    ),
  )
  assert_true(report.passes())
  assert_eq(report.provider, "profinet")
  assert_eq(report.handoff_command, "rpc-b4")
  assert_eq(report.manifest_handoff_count, 42)
  assert_eq(report.provider_manifest_coverage_count, 1)
  assert_eq(report.handoff_manifest_coverage_count, 1)
}

///|
test "provider harness operator package rejects missing handoff in manifest" {
  let report = provider_harness_operator_package_policy_report(
    provider_operator_package_evidence(
      manifest_profinet_handoff="dcp-scan",
      runner_provider="profinet",
      runner_handoff="rpc-b4",
      plan_status="live-run-authorized",
      exec_status="live-command-ready",
      allow_live=true,
      live_authorized=true,
      may_open=true,
      exact_required=true,
      exact_matched=true,
      cli_package="profinet_master/cmd/main",
      interface_flag="--iface",
      backend_arg="",
      provider_args=["192.168.0.10"],
      provider_args_required=true,
      command_text="moon run profinet_master/cmd/main -- rpc-b4 --iface '\\Device\\NPF_{TEST}' 192.168.0.10",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.manifest_policy_passed)
  assert_true(report.runner_suite_passed)
  assert_eq(report.manifest_handoff_count, 42)
  assert_eq(report.provider_manifest_coverage_count, 1)
  assert_eq(report.handoff_manifest_coverage_count, 0)
  assert_eq(report.operator_package_failure_count, 1)
}

///|
test "provider harness operator package rejects manifest file fact drift" {
  let report = provider_harness_operator_package_policy_report(
    provider_operator_package_evidence(include_all_manifest_stdout_lines=false),
  )
  assert_true(!report.passes())
  assert_true(report.manifest_policy_passed)
  assert_true(report.manifest_digest_fact_passed)
  assert_true(!report.manifest_file_fact_passed)
  assert_true(report.runner_suite_passed)
  assert_true(report.manifest_file_fact_failure_count > 0)
  assert_true(report.operator_package_failure_count > 0)
}

///|
test "provider harness operator package rejects runner suite failure" {
  let report = provider_harness_operator_package_policy_report(
    provider_operator_package_evidence(run_plan_stdout_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.manifest_policy_passed)
  assert_true(report.manifest_file_fact_passed)
  assert_true(!report.runner_suite_passed)
  assert_true(report.runner_suite_failure_count > 0)
  assert_true(report.operator_package_failure_count > 0)
}

///|
test "provider harness operator package rejects manifest live boundary drift" {
  let report = provider_harness_operator_package_policy_report(
    provider_operator_package_evidence(manifest_executes_live_io=true),
  )
  assert_true(!report.passes())
  assert_true(!report.manifest_policy_passed)
  assert_true(!report.manifest_no_live_boundary_passed)
  assert_true(report.runner_suite_passed)
  assert_true(report.manifest_policy_failure_count > 0)
  assert_true(report.operator_package_failure_count > 0)
}

///|
test "provider harness operator package rejects live cli coverage drift" {
  let base_coverage = provider_live_cli_coverage_report(
    provider_live_cli_coverage_cases(),
  )
  let report = provider_harness_operator_package_policy_report(
    provider_operator_package_evidence(live_cli_coverage={
      ..base_coverage,
      live_command_ready_count: 67,
    }),
  )
  assert_true(!report.passes())
  assert_true(!report.live_cli_coverage_passed)
  assert_eq(report.live_cli_coverage_case_count, 84)
  assert_eq(report.live_cli_ready_count, 67)
  assert_eq(report.inventory_alignment_failure_count, 0)
  assert_true(report.live_cli_coverage_failure_count > 0)
  assert_true(report.operator_package_failure_count > 0)
}

///|
test "provider harness operator package rejects manifest coverage inventory drift" {
  let base_coverage = provider_live_cli_coverage_report(
    provider_live_cli_coverage_cases(),
  )
  let report = provider_harness_operator_package_policy_report(
    provider_operator_package_evidence(live_cli_coverage={
      ..base_coverage,
      handoff_count: 41,
    }),
  )
  assert_true(!report.passes())
  assert_eq(report.manifest_handoff_count, 42)
  assert_eq(report.live_cli_coverage_handoff_count, 41)
  assert_eq(report.inventory_alignment_failure_count, 1)
  assert_true(report.operator_package_failure_count > 0)
}

///|
test "provider harness operator package surfaces manifest digest fact failure" {
  let evidence = provider_operator_package_evidence()
  let report = provider_harness_operator_package_policy_report({
    ..evidence,
    manifest_digest_facts: {
      stdout_sha256: "stale-stdout",
      commands_text_sha256: "sha-commands",
    },
  })
  assert_true(!report.passes())
  assert_true(!report.manifest_digest_fact_passed)
  assert_true(report.manifest_digest_fact_failure_count > 0)
  assert_true(report.operator_package_failure_count > 0)
}

///|
test "provider harness operator package surfaces runner execution boundary failure" {
  let report = provider_harness_operator_package_policy_report(
    provider_operator_package_evidence(
      plan_status="live-run-authorized",
      exec_status="live-command-ready",
      allow_live=true,
      live_authorized=true,
      may_open=true,
      exact_required=true,
      exact_matched=true,
      command_text="moon run MoonECAT/cmd/main -- scan --backend native-windows-npcap --if '\\Device\\NPF_{TEST}'",
    ),
  )
  assert_true(report.passes())

  let drift = provider_harness_operator_package_policy_report(
    provider_operator_package_evidence(
      plan_status="live-run-authorized",
      exec_status="dry-run-command-ready",
      allow_live=true,
      live_authorized=true,
      may_open=true,
      exact_required=true,
      exact_matched=true,
      command_text="moon run MoonECAT/cmd/main -- scan --backend native-windows-npcap --if '\\Device\\NPF_{TEST}'",
    ),
  )
  assert_true(!drift.passes())
  assert_true(!drift.runner_suite_passed)
  assert_true(drift.runner_suite_failure_count > 0)
  assert_true(drift.operator_package_failure_count > 0)
}

///|
fn provider_operator_package_evidence(
  manifest_moonecat_handoff? : String = "scan",
  manifest_profinet_handoff? : String = "rpc-b4",
  manifest_executes_live_io? : Bool = false,
  include_all_manifest_stdout_lines? : Bool = true,
  runner_provider? : String = "moonecat",
  runner_handoff? : String = "scan",
  plan_status? : String = "dry-run-plan-ready",
  exec_status? : String = "dry-run-command-ready",
  allow_live? : Bool = false,
  live_authorized? : Bool = false,
  may_open? : Bool = false,
  exact_required? : Bool = false,
  exact_matched? : Bool = false,
  cli_package? : String = "MoonECAT/cmd/main",
  interface_flag? : String = "--if",
  backend_arg? : String = "native-windows-npcap",
  provider_args? : Array[String] = [],
  provider_args_required? : Bool = false,
  command_text? : String = "moon run MoonECAT/cmd/main -- scan --backend native-windows-npcap --if '<INTERFACE_NAME>'",
  run_plan_stdout_sha256? : String = "sha",
  live_cli_coverage? : ProviderLiveCliCoverageReport = provider_live_cli_coverage_report(
    provider_live_cli_coverage_cases(),
  ),
) -> ProviderHarnessOperatorPackageEvidence {
  {
    manifest_text: provider_operator_manifest_json(
      manifest_moonecat_handoff,
      manifest_profinet_handoff,
      executes_live_io=manifest_executes_live_io,
    ),
    manifest_digest_facts: {
      stdout_sha256: "sha-stdout",
      commands_text_sha256: "sha-commands",
    },
    manifest_file_facts: provider_operator_manifest_file_facts(
      manifest_moonecat_handoff,
      manifest_profinet_handoff,
      include_all_stdout_lines=include_all_manifest_stdout_lines,
    ),
    runner_suite_evidence: provider_runner_suite_evidence(
      provider=runner_provider,
      handoff=runner_handoff,
      plan_status~,
      exec_status~,
      allow_live~,
      live_authorized~,
      may_open~,
      exact_required~,
      exact_matched~,
      cli_package~,
      interface_flag~,
      backend_arg~,
      provider_args~,
      provider_args_required~,
      command_text~,
      run_plan_stdout_sha256~,
    ),
    live_cli_coverage,
  }
}

///|
fn provider_operator_manifest_json(
  manifest_moonecat_handoff : String,
  manifest_profinet_handoff : String,
  executes_live_io? : Bool = false,
) -> String {
  let handoffs = provider_operator_manifest_handoff_jsons(
    manifest_moonecat_handoff, manifest_profinet_handoff,
  )
  let handoff_count = handoffs.length()
  "{" +
  "\"schema\":\"fieldbus_core.provider-harness-handoff-manifest.v1\"," +
  "\"status\":\"handoff-manifest-ready\"," +
  "\"provider_filter\":\"all\"," +
  "\"target\":\"wasm-gc\"," +
  "\"executes_live_io\":\{operator_package_test_bool(executes_live_io)}," +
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
  "\"handoff_count\":\{handoff_count}," +
  "\"evidence_slot_count\":\{handoff_count}," +
  "\"providers\":[" +
  provider_operator_manifest_provider_json("moonecat") +
  "," +
  provider_operator_manifest_provider_json("profinet") +
  "]," +
  "\"handoffs\":[" +
  handoffs.join(",") +
  "]," +
  "\"artifacts\":[" +
  provider_operator_manifest_artifact_json(
    "commands-text", "_build/provider/commands.txt", 20, "sha-commands",
  ) +
  "," +
  provider_operator_manifest_artifact_json(
    "stdout-log", "_build/provider/stdout.txt", 12, "sha-stdout",
  ) +
  "," +
  provider_operator_manifest_artifact_json(
    "stderr-log", "_build/provider/stderr.txt", 0, "sha-stderr",
  ) +
  "]," +
  "\"digest_source\":\{provider_operator_manifest_digest_source_json(manifest_moonecat_handoff, manifest_profinet_handoff)}," +
  "\"manifest_digest\":\"digest-manifest\"" +
  "}"
}

///|
fn provider_operator_manifest_provider_json(provider : String) -> String {
  "{\"provider\":\"\{provider}\"," +
  "\"summary_line\":\"provider=\{provider} handoffs=\{provider_operator_manifest_provider_handoff_count(provider)}\"," +
  "\"live_default_open_allowed_count\":0," +
  "\"lockwire_dependency_count\":0," +
  "\"live_evidence_present\":\"false\"}"
}

///|
fn provider_operator_manifest_handoff_jsons(
  manifest_moonecat_handoff : String,
  manifest_profinet_handoff : String,
) -> Array[String] {
  let handoffs : Array[String] = []
  for case_ in provider_live_cli_coverage_cases() {
    if case_.target == "windows-npcap" {
      let command = provider_operator_manifest_command_for_case(
        case_, manifest_moonecat_handoff, manifest_profinet_handoff,
      )
      handoffs.push(
        provider_operator_manifest_handoff_json(
          case_.provider,
          command,
          case_.family,
          case_.target,
          "\{case_.provider}-\{command}.stdout",
          if case_.provider == "moonecat" {
            "fieldbus_core/moonecat_master_harness"
          } else {
            "fieldbus_core/profinet_master_harness"
          },
        ),
      )
    }
  }
  handoffs
}

///|
fn provider_operator_manifest_command_for_case(
  case_ : ProviderLiveCliCoverageCase,
  manifest_moonecat_handoff : String,
  manifest_profinet_handoff : String,
) -> String {
  if case_.provider == "moonecat" && case_.command == "scan" {
    manifest_moonecat_handoff
  } else if case_.provider == "profinet" && case_.command == "rpc-b4" {
    manifest_profinet_handoff
  } else {
    case_.command
  }
}

///|
fn provider_operator_manifest_handoff_json(
  provider : String,
  command : String,
  capability : String,
  binding : String,
  evidence_slot : String,
  entry : String,
) -> String {
  "{\"provider\":\"\{provider}\"," +
  "\"command\":\"\{command}\"," +
  "\"line\":\"handoff provider=\{provider} command=\{command}\"," +
  "\"capability\":\"\{capability}\"," +
  "\"required_binding_id\":\"\{binding}\"," +
  "\"manual_evidence_slot\":\"\{evidence_slot}\"," +
  "\"provider_harness_entry\":\"\{entry}\"}"
}

///|
fn provider_operator_manifest_digest_source_json(
  manifest_moonecat_handoff : String,
  manifest_profinet_handoff : String,
) -> String {
  let handoff_lines = provider_operator_manifest_handoff_lines(
    manifest_moonecat_handoff, manifest_profinet_handoff,
  )
  "{" +
  "\"schema\":\"fieldbus_core.provider-harness-handoff-manifest.v1\"," +
  "\"provider_filter\":\"all\"," +
  "\"target\":\"wasm-gc\"," +
  "\"provider_count\":2," +
  "\"handoff_count\":\{handoff_lines.length()}," +
  "\"evidence_slot_count\":\{handoff_lines.length()}," +
  "\"stdout_sha256\":\"sha-stdout\"," +
  "\"commands_text_sha256\":\"sha-commands\"," +
  "\"provider_lines\":\{provider_operator_manifest_provider_lines_json()}," +
  "\"handoff_lines\":\{provider_operator_manifest_string_array_json(handoff_lines)}" +
  "}"
}

///|
fn provider_operator_manifest_file_facts(
  manifest_moonecat_handoff : String,
  manifest_profinet_handoff : String,
  include_all_stdout_lines? : Bool = true,
) -> ProviderHandoffManifestFileFacts {
  {
    commands_text_fact: provider_operator_manifest_file_fact(
      "commands-text", "_build/provider/commands.txt", 20, "sha-commands",
    ),
    commands_text_lines: provider_operator_manifest_commands_text_lines(),
    stdout_fact: {
      stream: "stdout",
      path: "_build/provider/stdout.txt",
      present: true,
      bytes: 12,
      sha256: "sha-stdout",
      lines: provider_operator_manifest_stdout_lines(
        manifest_moonecat_handoff, manifest_profinet_handoff, include_all_stdout_lines,
      ),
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
      provider_operator_manifest_file_fact(
        "commands-text", "_build/provider/commands.txt", 20, "sha-commands",
      ),
      provider_operator_manifest_file_fact(
        "stdout-log", "_build/provider/stdout.txt", 12, "sha-stdout",
      ),
      provider_operator_manifest_file_fact(
        "stderr-log", "_build/provider/stderr.txt", 0, "sha-stderr",
      ),
    ],
  }
}

///|
fn provider_operator_manifest_commands_text_lines() -> Array[String] {
  [
    "moon run fieldbus_core/cmd/main --target wasm-gc -- harness-handoffs --provider all",
  ]
}

///|
fn provider_operator_manifest_stdout_lines(
  manifest_moonecat_handoff : String,
  manifest_profinet_handoff : String,
  include_all_stdout_lines : Bool,
) -> Array[String] {
  let lines = provider_operator_manifest_provider_lines()
  for
    line in provider_operator_manifest_handoff_lines(
      manifest_moonecat_handoff, manifest_profinet_handoff,
    ) {
    lines.push(line)
  }
  if include_all_stdout_lines {
    lines
  } else {
    lines[:3].to_owned()
  }
}

///|
fn provider_operator_manifest_provider_lines() -> Array[String] {
  [
    "provider=moonecat handoffs=\{provider_operator_manifest_provider_handoff_count("moonecat")}",
    "provider=profinet handoffs=\{provider_operator_manifest_provider_handoff_count("profinet")}",
  ]
}

///|
fn provider_operator_manifest_provider_lines_json() -> String {
  provider_operator_manifest_string_array_json(
    provider_operator_manifest_provider_lines(),
  )
}

///|
fn provider_operator_manifest_handoff_lines(
  manifest_moonecat_handoff : String,
  manifest_profinet_handoff : String,
) -> Array[String] {
  let lines : Array[String] = []
  for case_ in provider_live_cli_coverage_cases() {
    if case_.target == "windows-npcap" {
      let command = provider_operator_manifest_command_for_case(
        case_, manifest_moonecat_handoff, manifest_profinet_handoff,
      )
      lines.push("handoff provider=\{case_.provider} command=\{command}")
    }
  }
  lines
}

///|
fn provider_operator_manifest_string_array_json(
  lines : ArrayView[String],
) -> String {
  let encoded : Array[String] = []
  for line in lines {
    encoded.push("\"\{line}\"")
  }
  "[" + encoded.join(",") + "]"
}

///|
fn provider_operator_manifest_provider_handoff_count(provider : String) -> Int {
  let mut count = 0
  for case_ in provider_live_cli_coverage_cases() {
    if case_.provider == provider && case_.target == "windows-npcap" {
      count += 1
    }
  }
  count
}

///|
fn provider_operator_manifest_artifact_json(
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
fn provider_operator_manifest_file_fact(
  label : String,
  path : String,
  bytes : Int,
  sha256 : String,
) -> ProviderHandoffManifestFileFact {
  { label, path, present: true, bytes, sha256 }
}

///|
fn operator_package_test_bool(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
