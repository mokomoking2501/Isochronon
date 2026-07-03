///|
test "native live plan policy accepts npcap needs-interface plan" {
  let report = native_live_plan_policy_report_from_json(
    live_plan_json(
      adapter="npcap",
      status="needs-interface",
      mode="send-capture",
      selected_interface="<NPF_INTERFACE_NAME>",
      selected_known=false,
      candidates=[candidate_json("npf-a")],
      pcap=true,
      tshark=true,
    ),
  )
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, native_live_plan_policy_schema())
  assert_eq(report.status, "needs-interface")
  assert_eq(report.adapter, "npcap")
  assert_eq(report.mode, "send-capture")
  assert_eq(report.command_count, 2)
  assert_eq(report.candidate_interface_count, 1)
  assert_true(!report.executes_live_io)
  assert_true(report.policy_requires_live_attempt)
  assert_true(report.policy_requires_environment_snapshot)
  assert_true(report.policy_requires_live_evidence_fields)
  assert_true(report.policy_requires_pcap_artifact_checks)
  assert_true(report.policy_requires_pcap_tshark_checks)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_cross_file_digest)
  assert_true(!report.replaces_command_text_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "native live plan policy accepts ready npcap plan" {
  let report = native_live_plan_policy_report_from_json(
    live_plan_json(
      adapter="npcap",
      status="ready",
      mode="send-capture",
      selected_interface="npf-a",
      selected_known=true,
      candidates=[candidate_json("npf-a")],
      pcap=true,
      tshark=true,
    ),
    requirement=native_live_plan_ready_requirement(),
  )
  assert_true(report.passes())
  assert_eq(report.status, "ready")
  assert_true(report.selected_interface_known)
}

///|
test "native live plan policy accepts raw socket send-only plan without pcap" {
  let report = native_live_plan_policy_report_from_json(
    live_plan_json(
      adapter="raw-socket",
      status="needs-interface",
      mode="send-only",
      selected_interface="<RAW_SOCKET_INTERFACE_NAME>",
      selected_known=false,
      candidates=[],
      pcap=false,
      tshark=false,
    ),
  )
  assert_true(report.passes())
  assert_eq(report.adapter, "raw-socket")
  assert_eq(report.interface_placeholder, "<RAW_SOCKET_INTERFACE_NAME>")
}

///|
test "native live plan policy accepts explicitly allowed unlisted interface" {
  let requirement : NativeLivePlanPolicyRequirement = {
    require_ready: false,
    allow_unlisted_interface: true,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
  let report = native_live_plan_policy_report_from_json(
    live_plan_json(
      adapter="raw-socket",
      status="ready-unlisted-interface",
      mode="send-only",
      selected_interface="eth9",
      selected_known=false,
      candidates=[candidate_json("eth0")],
      pcap=false,
      tshark=false,
    ),
    requirement~,
  )
  assert_true(report.passes())
}

///|
test "native live plan policy rejects live execution flag" {
  let report = native_live_plan_policy_report_from_json(
    ready_plan_json().replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.no_live_policy_failure_count > 0)
}

///|
test "native live plan policy rejects missing base policy flag" {
  let report = native_live_plan_policy_report_from_json(
    ready_plan_json().replace(
      old="\"require_live_evidence_fields\":true",
      new="\"require_live_evidence_fields\":false",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.readiness_policy_failure_count > 0)
}

///|
test "native live plan policy rejects ready selected interface outside candidates" {
  let report = native_live_plan_policy_report_from_json(
    live_plan_json(
      adapter="npcap",
      status="ready",
      mode="send-capture",
      selected_interface="npf-b",
      selected_known=true,
      candidates=[candidate_json("npf-a")],
      pcap=true,
      tshark=true,
    ),
  )
  assert_true(!report.passes())
  assert_true(report.interface_policy_failure_count > 0)
}

///|
test "native live plan policy rejects unlisted interface by default" {
  let report = native_live_plan_policy_report_from_json(
    live_plan_json(
      adapter="raw-socket",
      status="ready-unlisted-interface",
      mode="send-only",
      selected_interface="eth9",
      selected_known=false,
      candidates=[candidate_json("eth0")],
      pcap=false,
      tshark=false,
    ),
  )
  assert_true(!report.passes())
  assert_true(report.interface_policy_failure_count > 0)
}

///|
test "native live plan policy rejects require ready on placeholder plan" {
  let report = native_live_plan_policy_report_from_json(
    live_plan_json(
      adapter="npcap",
      status="needs-interface",
      mode="send-capture",
      selected_interface="<NPF_INTERFACE_NAME>",
      selected_known=false,
      candidates=[candidate_json("npf-a")],
      pcap=true,
      tshark=true,
    ),
    requirement=native_live_plan_ready_requirement(),
  )
  assert_true(!report.passes())
  assert_true(report.interface_policy_failure_count > 0)
}

///|
test "native live plan policy rejects capture-only runner with send flag" {
  let report = native_live_plan_policy_report_from_json(
    live_plan_json(
      adapter="npcap",
      status="ready",
      mode="capture-only",
      selected_interface="npf-a",
      selected_known=true,
      candidates=[candidate_json("npf-a")],
      pcap=true,
      tshark=true,
    ).replace(old="\"-AllowCapture\"", new="\"-AllowSend\",\"-AllowCapture\""),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native live plan policy rejects missing checker command" {
  let report = native_live_plan_policy_report_from_json(
    ready_plan_json().replace(
      old="\"name\":\"native live manifest checker\"",
      new="\"name\":\"native live manifest checker typo\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native live plan policy rejects missing pcap gate when required" {
  let requirement : NativeLivePlanPolicyRequirement = {
    require_ready: false,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: false,
  }
  let report = native_live_plan_policy_report_from_json(
    live_plan_json(
      adapter="raw-socket",
      status="needs-interface",
      mode="send-only",
      selected_interface="<RAW_SOCKET_INTERFACE_NAME>",
      selected_known=false,
      candidates=[],
      pcap=false,
      tshark=false,
    ),
    requirement~,
  )
  assert_true(!report.passes())
  assert_true(report.pcap_policy_failure_count > 0)
}

///|
test "native live plan policy rejects command pcap flag drift" {
  let report = native_live_plan_policy_report_from_json(
    ready_plan_json().replace(
      old="\"-CheckPcapArtifacts\"",
      new="\"-CheckPcapArtifactsTypo\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.pcap_policy_failure_count > 0)
}

///|
test "native live plan policy rejects missing path evidence fields" {
  let report = native_live_plan_policy_report_from_json(
    ready_plan_json().replace(
      old="\"command_text_sha256\":\"sha\"",
      new="\"command_text_sha256\":\"\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.path_shape_failure_count > 0)
}

///|
test "native live plan file fact policy accepts matching hashes and command text" {
  let report = native_live_plan_file_fact_policy_report_from_json(
    ready_plan_json(),
    live_plan_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_live_plan_file_fact_policy_schema())
  assert_eq(report.plan_schema, native_live_plan_policy_schema())
  assert_eq(report.status, "ready")
  assert_eq(report.adapter, "npcap")
  assert_eq(report.command_count, 2)
  assert_eq(report.command_text_line_count, 2)
  assert_eq(report.path_hash_fact_mismatch_count, 0)
  assert_eq(report.readiness_summary_fact_mismatch_count, 0)
  assert_eq(report.preflight_manifest_fact_mismatch_count, 0)
  assert_eq(report.command_text_line_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.opens_live_nic)
  assert_true(!report.live_io_evidence)
}

///|
test "native live plan file fact policy rejects stale command text hash" {
  let report = native_live_plan_file_fact_policy_report_from_json(
    ready_plan_json(),
    live_plan_file_facts(command_text_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_eq(report.path_hash_fact_mismatch_count, 1)
  assert_eq(report.command_text_line_mismatch_count, 0)
}

///|
test "native live plan file fact policy rejects readiness adapter drift" {
  let report = native_live_plan_file_fact_policy_report_from_json(
    ready_plan_json(),
    live_plan_file_facts(readiness_summary_adapter="raw-socket"),
  )
  assert_true(!report.passes())
  assert_eq(report.readiness_summary_fact_mismatch_count, 1)
  assert_eq(report.path_hash_fact_mismatch_count, 0)
}

///|
test "native live plan file fact policy rejects preflight live attempt" {
  let report = native_live_plan_file_fact_policy_report_from_json(
    ready_plan_json(),
    live_plan_file_facts(preflight_manifest_live_attempt_permitted=true),
  )
  assert_true(!report.passes())
  assert_eq(report.preflight_manifest_fact_mismatch_count, 1)
}

///|
test "native live plan file fact policy rejects command text line drift" {
  let report = native_live_plan_file_fact_policy_report_from_json(
    ready_plan_json(),
    live_plan_file_facts(command_text_lines=[
      "powershell native live preflight", "powershell native live manifest checker typo",
    ]),
  )
  assert_true(!report.passes())
  assert_eq(report.command_text_line_count, 2)
  assert_eq(report.command_text_line_mismatch_count, 1)
}

///|
fn ready_plan_json() -> String {
  live_plan_json(
    adapter="npcap",
    status="ready",
    mode="send-capture",
    selected_interface="npf-a",
    selected_known=true,
    candidates=[candidate_json("npf-a")],
    pcap=true,
    tshark=true,
  )
}

///|
fn live_plan_file_facts(
  readiness_summary_sha256? : String = "sha",
  readiness_summary_schema? : String = "lockwire.native-readiness-gate.v1",
  readiness_summary_status? : String = "passed",
  readiness_summary_adapter? : String = "npcap",
  readiness_manifest_sha256? : String = "sha",
  preflight_manifest_schema? : String = "lockwire.native-live-preflight.v1",
  preflight_manifest_run_status? : String = "passed",
  preflight_manifest_adapter? : String = "npcap",
  preflight_manifest_live_attempt_permitted? : Bool = false,
  discovery_stdout_sha256? : String = "sha",
  command_text_sha256? : String = "sha",
  command_text_lines? : Array[String] = [
    "powershell native live preflight", "powershell native live manifest checker",
  ],
) -> NativeLivePlanFileFacts {
  {
    readiness_summary_sha256,
    readiness_summary_schema,
    readiness_summary_status,
    readiness_summary_adapter,
    readiness_manifest_sha256,
    preflight_manifest_schema,
    preflight_manifest_run_status,
    preflight_manifest_adapter,
    preflight_manifest_live_attempt_permitted,
    discovery_stdout_sha256,
    command_text_sha256,
    command_text_lines,
  }
}

///|
fn live_plan_json(
  adapter~ : String,
  status~ : String,
  mode~ : String,
  selected_interface~ : String,
  selected_known~ : Bool,
  candidates~ : Array[String],
  pcap~ : Bool,
  tshark~ : Bool,
) -> String {
  let placeholder = if adapter == "raw-socket" {
    "<RAW_SOCKET_INTERFACE_NAME>"
  } else {
    "<NPF_INTERFACE_NAME>"
  }
  "{" +
  "\"schema\":\"lockwire.native-live-evidence-plan.v1\"," +
  "\"generated_at_utc\":\"2026-07-03T00:00:00Z\"," +
  "\"status\":\"\{status}\"," +
  "\"adapter\":\"\{adapter}\"," +
  "\"mode\":\"\{mode}\"," +
  "\"interface_placeholder\":\"\{placeholder}\"," +
  "\"executes_live_io\":false," +
  "\"readiness_summary_path\":\"_build/readiness/readiness-summary.json\"," +
  "\"readiness_summary_sha256\":\"sha\"," +
  "\"readiness_manifest_path\":\"_build/readiness/preflight-manifest.json\"," +
  "\"readiness_manifest_sha256\":\"sha\"," +
  "\"discovery_stdout_path\":\"_build/readiness/discovery.stdout.txt\"," +
  "\"discovery_stdout_sha256\":\"sha\"," +
  "\"candidate_interfaces\":[\{candidates.join(",")}]," +
  "\"selected_interface\":\"\{json_escape(selected_interface)}\"," +
  "\"selected_interface_known\":\{bool_json(selected_known)}," +
  "\"live_out_dir\":\"_build/live\"," +
  "\"live_manifest_path\":\"_build/live/preflight-manifest.json\"," +
  "\"plan_path\":\"_build/live/plans/live-evidence-plan.json\"," +
  "\"command_text_path\":\"_build/live/plans/live-evidence-plan.commands.txt\"," +
  "\"command_text_sha256\":\"sha\"," +
  "\"policy\":{" +
  "\"require_live_attempt\":true," +
  "\"require_environment_snapshot\":true," +
  "\"require_live_evidence_fields\":true," +
  "\"require_pcap_artifact_checks\":\{bool_json(pcap)}," +
  "\"require_pcap_tshark_checks\":\{bool_json(tshark)}" +
  "}," +
  "\"commands\":[" +
  runner_command_json(adapter~, selected_interface~, mode~, pcap~, tshark~) +
  "," +
  checker_command_json(pcap~, tshark~) +
  "]," +
  "\"warnings\":[]" +
  "}"
}

///|
fn candidate_json(name : String) -> String {
  "{\"index\":0,\"name\":\"\{json_escape(name)}\",\"description\":\"Ethernet\",\"likely_physical\":true}"
}

///|
fn runner_command_json(
  adapter~ : String,
  selected_interface~ : String,
  mode~ : String,
  pcap~ : Bool,
  tshark~ : Bool,
) -> String {
  let mode_args = if mode == "send-capture" {
    ["-AllowSend", "-AllowCapture"]
  } else if mode == "capture-only" {
    ["-AllowCapture"]
  } else {
    ["-AllowSend"]
  }
  command_json(
    name="native live preflight",
    may_open=true,
    args=[
        "-ExecutionPolicy", "Bypass", "-File", "scripts\\native-live-preflight.ps1",
        "-Adapter", adapter, "-InterfaceName", selected_interface, "-OutDir", "_build/live",
      ] +
      mode_args +
      runner_pcap_args(pcap, tshark),
  )
}

///|
fn checker_command_json(pcap~ : Bool, tshark~ : Bool) -> String {
  command_json(
    name="native live manifest checker",
    may_open=false,
    args=[
        "-ExecutionPolicy", "Bypass", "-File", "scripts\\check-native-preflight-manifest.ps1",
        "-ManifestPath", "_build/live/preflight-manifest.json", "-RootDir", "C:/repo",
        "-RequireLiveAttempt", "-RequireEnvironmentSnapshot", "-RequireLiveEvidenceFields",
      ] +
      checker_pcap_args(pcap, tshark),
  )
}

///|
fn command_json(
  name~ : String,
  may_open~ : Bool,
  args~ : Array[String],
) -> String {
  "{\"name\":\"\{name}\"," +
  "\"may_open_nic_when_run\":\{bool_json(may_open)}," +
  "\"command\":\"powershell \{name}\"," +
  "\"args\":[\{string_array_json(args)}]}"
}

///|
fn runner_pcap_args(pcap : Bool, tshark : Bool) -> Array[String] {
  (if pcap { ["-CheckPcapArtifacts"] } else { [] }) +
  (if tshark { ["-CheckPcapWithTShark"] } else { [] })
}

///|
fn checker_pcap_args(pcap : Bool, tshark : Bool) -> Array[String] {
  (if pcap { ["-RequirePcapArtifactChecks"] } else { [] }) +
  (if tshark { ["-RequirePcapTSharkChecks"] } else { [] })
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
