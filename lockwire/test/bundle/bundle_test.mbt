///|
test "native bundle policy accepts no-live needs-interface bundle" {
  let report = native_bundle_policy_report_from_json(valid_bundle_json())
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, native_bundle_policy_schema())
  assert_eq(report.status, "needs-interface")
  assert_eq(report.pipeline_status, "passed")
  assert_eq(report.adapter, "npcap")
  assert_eq(report.command_count, 3)
  assert_eq(report.artifact_count, 10)
  assert_eq(report.readiness_status, "passed")
  assert_eq(report.readiness_manifest_run_status, "passed")
  assert_true(!report.readiness_live_attempt_permitted)
  assert_eq(report.live_plan_status, "needs-interface")
  assert_eq(report.component_status_failure_count, 0)
  assert_eq(report.command_shape_failure_count, 0)
  assert_eq(report.artifact_shape_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "native bundle policy rejects ready requirement for needs-interface bundle" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json(),
    requirement=native_bundle_ready_requirement(),
  )
  assert_true(!report.passes())
  assert_eq(report.ready_policy_failure_count, 1)
}

///|
test "native bundle policy rejects live execution summary flag" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"executes_live_io\":false",
      new="\"executes_live_io\":true",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.no_live_policy_failure_count, 1)
}

///|
test "native bundle policy rejects readiness live attempt in summary" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"live_attempt_permitted\":false",
      new="\"live_attempt_permitted\":true",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.component_status_failure_count, 1)
}

///|
test "native bundle policy rejects readiness status drift in summary" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"status\":\"passed\",\"manifest_run_status\":\"passed\"",
      new="\"status\":\"failed\",\"manifest_run_status\":\"passed\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.component_status_failure_count, 1)
}

///|
test "native bundle policy rejects live plan status drift in summary" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"live_plan\":{\"out_dir\":\"_build/bundle/live\",\"status\":\"needs-interface\"",
      new="\"live_plan\":{\"out_dir\":\"_build/bundle/live\",\"status\":\"ready\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.component_status_failure_count, 1)
}

///|
test "native bundle policy rejects negative npcap min interface requirement" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"min_npcap_interface_count\":1",
      new="\"min_npcap_interface_count\":-1",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.ready_policy_failure_count, 1)
}

///|
test "native bundle policy rejects negative raw socket min interface requirement" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"min_raw_socket_interface_count\":0",
      new="\"min_raw_socket_interface_count\":-1",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.ready_policy_failure_count, 1)
}

///|
test "native bundle policy rejects missing required command name" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"name\":\"native live evidence plan checker\"",
      new="\"name\":\"unexpected command\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native bundle policy rejects failed required command record" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"name\":\"native live evidence plan\",\"exit_code\":0",
      new="\"name\":\"native live evidence plan\",\"exit_code\":1",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native bundle policy rejects missing required command record" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="{\"name\":\"native live evidence plan\",\"exit_code\":0,\"stdout_path\":\"_build/bundle/native live evidence plan.stdout.txt\",\"stdout_bytes\":1,\"stdout_sha256\":\"sha\",\"stderr_path\":\"_build/bundle/native live evidence plan.stderr.txt\",\"stderr_bytes\":0,\"stderr_sha256\":\"sha\"},",
      new="",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.command_count, 2)
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native bundle policy rejects missing required artifact label" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"label\":\"live_evidence_plan_check_stderr\"",
      new="\"label\":\"duplicate_plan_check_stderr\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "native bundle policy rejects missing required artifact record" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="{\"label\":\"readiness_manifest\",\"path\":\"_build/bundle/readiness_manifest\",\"present\":true,\"bytes\":1,\"sha256\":\"sha\"},",
      new="",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.artifact_count, 9)
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "native bundle policy rejects duplicate required artifact label" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"label\":\"readiness_manifest\",\"path\":\"_build/bundle/readiness_manifest\"",
      new="\"label\":\"readiness_summary\",\"path\":\"_build/bundle/readiness_manifest\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.artifact_count, 10)
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "native bundle policy accepts ready bundle with pcap and tshark gates" {
  let requirement : NativeBundlePolicyRequirement = {
    allow_failed_pipeline: false,
    require_ready: true,
    allow_unlisted_interface: false,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: true,
  }
  let report = native_bundle_policy_report_from_json(
    ready_bundle_json_with_pcap_and_tshark(),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.status, "ready")
  assert_true(report.selected_interface_known)
  assert_true(report.ready_to_execute_live_plan)
  assert_true(report.policy_requires_pcap_artifact_checks)
  assert_true(report.policy_requires_pcap_tshark_checks)
}

///|
test "native bundle policy can allow failed pipeline summary" {
  let requirement : NativeBundlePolicyRequirement = {
    allow_failed_pipeline: true,
    require_ready: false,
    allow_unlisted_interface: false,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"pipeline_status\":\"passed\"",
      new="\"pipeline_status\":\"failed\"",
    ),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.pipeline_status, "failed")
  assert_eq(report.command_shape_failure_count, 0)
}

///|
test "native bundle policy rejects invalid pipeline status" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"pipeline_status\":\"passed\"",
      new="\"pipeline_status\":\"stale\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.pipeline_status, "stale")
  assert_true(report.schema_error_count > 0)
}

///|
test "native bundle policy rejects invalid bundle status" {
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json().replace(
      old="\"status\":\"needs-interface\"",
      new="\"status\":\"stale\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.status, "stale")
  assert_true(report.schema_error_count > 0)
}

///|
test "native bundle policy rejects missing pcap checker policy" {
  let requirement : NativeBundlePolicyRequirement = {
    allow_failed_pipeline: false,
    require_ready: false,
    allow_unlisted_interface: false,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: false,
  }
  let report = native_bundle_policy_report_from_json(
    valid_bundle_json(),
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.pcap_policy_failure_count, 1)
}

///|
test "native bundle stdout marker policy accepts plan check pass marker" {
  let report = native_bundle_stdout_marker_policy_report([
    stdout_record("live_evidence_plan_check_stdout", "plan_check=PASS\n"),
  ])
  assert_true(report.passes())
  assert_eq(report.schema, native_bundle_stdout_marker_policy_schema())
  assert_eq(report.record_count, 1)
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 0)
  assert_true(!report.replaces_stdout_file_read)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "native bundle stdout marker policy rejects missing plan check pass marker" {
  let report = native_bundle_stdout_marker_policy_report([
    stdout_record("live_evidence_plan_check_stdout", "plan_check=FAIL\n"),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 1)
}

///|
test "native bundle stdout marker policy rejects missing plan check stdout record" {
  let report = native_bundle_stdout_marker_policy_report([
    stdout_record("live_evidence_plan_stdout", "plan_status=needs-interface\n"),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 1)
  assert_eq(report.marker_failure_count, 0)
}

///|
test "native bundle file fact policy accepts matching file and component facts" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_bundle_file_fact_policy_schema())
  assert_eq(report.bundle_schema, native_bundle_policy_schema())
  assert_eq(report.status, "needs-interface")
  assert_eq(report.pipeline_status, "passed")
  assert_eq(report.command_count, 3)
  assert_eq(report.artifact_count, 10)
  assert_eq(report.artifact_fact_count, 10)
  assert_eq(report.command_stream_fact_count, 6)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.readiness_summary_fact_mismatch_count, 0)
  assert_eq(report.readiness_manifest_fact_mismatch_count, 0)
  assert_eq(report.live_plan_fact_mismatch_count, 0)
  assert_eq(report.plan_check_stdout_marker_failure_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.opens_live_nic)
  assert_true(!report.live_io_evidence)
}

///|
test "native bundle file fact policy rejects artifact hash drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects command stream fact drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(command_stdout_bytes=2),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects readiness manifest live attempt" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(readiness_manifest_live_attempt_permitted=true),
  )
  assert_true(!report.passes())
  assert_true(report.readiness_manifest_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects readiness summary schema drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(readiness_summary_schema="stale.schema.v1"),
  )
  assert_true(!report.passes())
  assert_true(report.readiness_summary_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects readiness summary status drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(readiness_summary_status="failed"),
  )
  assert_true(!report.passes())
  assert_true(report.readiness_summary_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects readiness manifest schema drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(readiness_manifest_schema="stale.schema.v1"),
  )
  assert_true(!report.passes())
  assert_true(report.readiness_manifest_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects readiness manifest status drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(readiness_manifest_run_status="failed"),
  )
  assert_true(!report.passes())
  assert_true(report.readiness_manifest_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects live plan status drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(live_plan_status="ready"),
  )
  assert_true(!report.passes())
  assert_true(report.live_plan_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects live plan live-io drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(live_plan_executes_live_io=true),
  )
  assert_true(!report.passes())
  assert_true(report.live_plan_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects live plan adapter drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(live_plan_adapter="raw-socket"),
  )
  assert_true(!report.passes())
  assert_true(report.live_plan_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects live plan candidate count drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(live_plan_candidate_interface_count=2),
  )
  assert_true(!report.passes())
  assert_true(report.live_plan_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects live plan selected interface drift" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(live_plan_selected_interface_known=true),
  )
  assert_true(!report.passes())
  assert_true(report.live_plan_fact_mismatch_count > 0)
}

///|
test "native bundle file fact policy rejects missing plan check pass marker fact" {
  let report = native_bundle_file_fact_policy_report_from_json(
    valid_bundle_json(),
    bundle_file_facts(plan_check_stdout_contains_pass=false),
  )
  assert_true(!report.passes())
  assert_eq(report.plan_check_stdout_marker_failure_count, 1)
}

///|
fn valid_bundle_json() -> String {
  bundle_json(status="needs-interface", ready=false, pcap=false, tshark=false)
}

///|
fn ready_bundle_json_with_pcap_and_tshark() -> String {
  bundle_json(status="ready", ready=true, pcap=true, tshark=true)
}

///|
fn bundle_json(
  status~ : String,
  ready~ : Bool,
  pcap~ : Bool,
  tshark~ : Bool,
) -> String {
  "{" +
  "\"schema\":\"lockwire.native-live-evidence-bundle.v1\"," +
  "\"status\":\"\{status}\"," +
  "\"pipeline_status\":\"passed\"," +
  "\"executes_live_io\":false," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/bundle\"," +
  "\"summary_path\":\"_build/bundle/bundle-summary.json\"," +
  "\"adapter\":\"npcap\"," +
  "\"mode\":\"send-capture\"," +
  "\"selected_interface\":\"\{if ready { "npf0" } else { "" }}\"," +
  "\"selected_interface_known\":\{bool_json(ready)}," +
  "\"candidate_interface_count\":1," +
  "\"ready_to_execute_live_plan\":\{bool_json(ready)}," +
  "\"require_ready\":false," +
  "\"allow_unlisted_interface\":false," +
  "\"policy\":{" +
  "\"require_pcap_artifact_checks\":\{bool_json(pcap)}," +
  "\"require_pcap_tshark_checks\":\{bool_json(tshark)}," +
  "\"min_npcap_interface_count\":1," +
  "\"min_raw_socket_interface_count\":0" +
  "}," +
  "\"readiness\":{" +
  "\"out_dir\":\"_build/bundle/readiness\"," +
  "\"status\":\"passed\"," +
  "\"manifest_run_status\":\"passed\"," +
  "\"live_attempt_permitted\":false" +
  "}," +
  "\"live_plan\":{" +
  "\"out_dir\":\"_build/bundle/live\"," +
  "\"status\":\"\{status}\"," +
  "\"path\":\"_build/bundle/live/plans/live-evidence-plan.json\"," +
  "\"command_text_path\":\"_build/bundle/live/plans/live-evidence-plan.commands.txt\"," +
  "\"live_manifest_path\":\"_build/bundle/live/preflight-manifest.json\"" +
  "}," +
  "\"commands\":[" +
  command_json("native no-live readiness gate") +
  "," +
  command_json("native live evidence plan") +
  "," +
  command_json("native live evidence plan checker") +
  "]," +
  "\"artifacts\":[" +
  artifact_json("readiness_summary") +
  "," +
  artifact_json("readiness_manifest") +
  "," +
  artifact_json("live_evidence_plan") +
  "," +
  artifact_json("live_evidence_commands") +
  "," +
  artifact_json("readiness_gate_stdout") +
  "," +
  artifact_json("readiness_gate_stderr") +
  "," +
  artifact_json("live_evidence_plan_stdout") +
  "," +
  artifact_json("live_evidence_plan_stderr") +
  "," +
  artifact_json("live_evidence_plan_check_stdout") +
  "," +
  artifact_json("live_evidence_plan_check_stderr") +
  "]" +
  "}"
}

///|
fn command_json(name : String) -> String {
  "{\"name\":\"\{name}\"," +
  "\"exit_code\":0," +
  "\"stdout_path\":\"_build/bundle/\{name}.stdout.txt\"," +
  "\"stdout_bytes\":1," +
  "\"stdout_sha256\":\"sha\"," +
  "\"stderr_path\":\"_build/bundle/\{name}.stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha\"}"
}

///|
fn artifact_json(label : String) -> String {
  "{\"label\":\"\{label}\"," +
  "\"path\":\"_build/bundle/\{label}\"," +
  "\"present\":true," +
  "\"bytes\":1," +
  "\"sha256\":\"sha\"}"
}

///|
fn stdout_record(label : String, stdout : String) -> NativeBundleStdoutRecord {
  { label, stdout }
}

///|
fn bundle_file_facts(
  artifact_sha256? : String = "sha",
  command_stdout_bytes? : Int = 1,
  command_stdout_sha256? : String = "sha",
  readiness_summary_schema? : String = "lockwire.native-readiness-gate.v1",
  readiness_summary_status? : String = "passed",
  readiness_manifest_schema? : String = "lockwire.native-live-preflight.v1",
  readiness_manifest_run_status? : String = "passed",
  readiness_manifest_live_attempt_permitted? : Bool = false,
  live_plan_executes_live_io? : Bool = false,
  live_plan_adapter? : String = "npcap",
  live_plan_status? : String = "needs-interface",
  live_plan_candidate_interface_count? : Int = 1,
  live_plan_selected_interface_known? : Bool = false,
  plan_check_stdout_contains_pass? : Bool = true,
) -> NativeBundleFileFacts {
  {
    artifact_facts: artifact_file_facts(artifact_sha256),
    command_stream_facts: command_stream_facts(
      command_stdout_bytes, command_stdout_sha256,
    ),
    readiness_summary_schema,
    readiness_summary_status,
    readiness_manifest_schema,
    readiness_manifest_run_status,
    readiness_manifest_live_attempt_permitted,
    live_plan_schema: "lockwire.native-live-evidence-plan.v1",
    live_plan_executes_live_io,
    live_plan_adapter,
    live_plan_status,
    live_plan_candidate_interface_count,
    live_plan_selected_interface_known,
    plan_check_stdout_contains_pass,
  }
}

///|
fn artifact_file_facts(sha256 : String) -> Array[NativeBundleArtifactFileFact] {
  [
    artifact_file_fact("readiness_summary", sha256),
    artifact_file_fact("readiness_manifest", sha256),
    artifact_file_fact("live_evidence_plan", sha256),
    artifact_file_fact("live_evidence_commands", sha256),
    artifact_file_fact("readiness_gate_stdout", sha256),
    artifact_file_fact("readiness_gate_stderr", sha256),
    artifact_file_fact("live_evidence_plan_stdout", sha256),
    artifact_file_fact("live_evidence_plan_stderr", sha256),
    artifact_file_fact("live_evidence_plan_check_stdout", sha256),
    artifact_file_fact("live_evidence_plan_check_stderr", sha256),
  ]
}

///|
fn artifact_file_fact(
  label : String,
  sha256 : String,
) -> NativeBundleArtifactFileFact {
  { label, path: "_build/bundle/\{label}", present: true, bytes: 1, sha256 }
}

///|
fn command_stream_facts(
  stdout_bytes : Int,
  stdout_sha256 : String,
) -> Array[NativeBundleCommandStreamFact] {
  [
    command_stream_fact(
      "native no-live readiness gate", "stdout", stdout_bytes, stdout_sha256,
    ),
    command_stream_fact("native no-live readiness gate", "stderr", 0, "sha"),
    command_stream_fact(
      "native live evidence plan", "stdout", stdout_bytes, stdout_sha256,
    ),
    command_stream_fact("native live evidence plan", "stderr", 0, "sha"),
    command_stream_fact(
      "native live evidence plan checker", "stdout", stdout_bytes, stdout_sha256,
    ),
    command_stream_fact("native live evidence plan checker", "stderr", 0, "sha"),
  ]
}

///|
fn command_stream_fact(
  command_name : String,
  stream : String,
  bytes : Int,
  sha256 : String,
) -> NativeBundleCommandStreamFact {
  {
    command_name,
    stream,
    path: "_build/bundle/\{command_name}.\{stream}.txt",
    present: true,
    bytes,
    sha256,
  }
}

///|
fn bool_json(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
