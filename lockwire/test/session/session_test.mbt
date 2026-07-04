///|
test "native session policy accepts no-live needs-interface session" {
  let report = native_session_policy_report_from_json(valid_session_json())
  assert_eq(report.parse_error_count, 0)
  assert_true(report.passes())
  assert_eq(report.schema, native_session_policy_schema())
  assert_eq(report.status, "needs-interface")
  assert_eq(report.pipeline_status, "passed")
  assert_eq(report.adapter, "npcap")
  assert_eq(report.command_count, 4)
  assert_eq(report.artifact_count, 10)
  assert_eq(report.no_live_policy_failure_count, 0)
  assert_eq(report.command_shape_failure_count, 0)
  assert_eq(report.artifact_shape_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "native session policy rejects live execution flag in command args" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"-RequireNoLiveExecution\"",
      new="\"-AllowLiveExecution\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.no_live_policy_failure_count, 1)
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native session policy rejects confirm interface in command args" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"-Adapter\",\"npcap\"",
      new="\"-Adapter\",\"npcap\",\"-ConfirmInterfaceName\",\"npf0\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.no_live_policy_failure_count, 1)
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native session policy rejects unready session when ready is required" {
  let report = native_session_policy_report_from_json(
    valid_session_json(),
    requirement=native_session_ready_requirement(),
  )
  assert_true(!report.passes())
  assert_eq(report.ready_policy_failure_count, 1)
}

///|
test "native session policy rejects negative npcap min interface requirement" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"min_npcap_interface_count\":1",
      new="\"min_npcap_interface_count\":-1",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.ready_policy_failure_count, 1)
}

///|
test "native session policy rejects negative raw socket min interface requirement" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"min_raw_socket_interface_count\":0",
      new="\"min_raw_socket_interface_count\":-1",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.ready_policy_failure_count, 1)
}

///|
test "native session policy rejects conflicting ready and unlisted flags" {
  let report = native_session_policy_report_from_json(
    valid_session_json()
    .replace(old="\"require_ready\":false", new="\"require_ready\":true")
    .replace(
      old="\"allow_unlisted_interface\":false",
      new="\"allow_unlisted_interface\":true",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.ready_policy_failure_count, 1)
}

///|
test "native session policy can allow failed pipeline summary" {
  let requirement : NativeSessionPolicyRequirement = {
    allow_failed_pipeline: true,
    require_ready: false,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: false,
    require_pcap_tshark_checks: false,
  }
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"pipeline_status\":\"passed\"",
      new="\"pipeline_status\":\"failed\"",
    ),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.pipeline_status, "failed")
  assert_eq(report.pipeline_policy_failure_count, 0)
}

///|
test "native session policy rejects invalid pipeline status" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"schema\":\"lockwire.native-live-evidence-session.v1\",\"status\":\"needs-interface\",\"pipeline_status\":\"passed\"",
      new="\"schema\":\"lockwire.native-live-evidence-session.v1\",\"status\":\"needs-interface\",\"pipeline_status\":\"stale\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.pipeline_status, "stale")
  assert_true(report.schema_error_count > 0)
}

///|
test "native session policy rejects invalid session status" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"schema\":\"lockwire.native-live-evidence-session.v1\",\"status\":\"needs-interface\"",
      new="\"schema\":\"lockwire.native-live-evidence-session.v1\",\"status\":\"stale\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.status, "stale")
  assert_true(report.schema_error_count > 0)
}

///|
test "native session policy rejects required command exit failure" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"name\":\"native live evidence bundle checker\",\"exit_code\":0",
      new="\"name\":\"native live evidence bundle checker\",\"exit_code\":1",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.command_count, 4)
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native session policy rejects missing required command record" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="," +
        command_json(
          "native guarded live evidence checker",
          "scripts\\check-native-live-evidence-guarded-run.ps1",
          ["-RequireNoLiveExecution"],
        ),
      new="",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.command_count, 3)
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native session policy rejects required command script drift" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old=command_json(
        "native guarded live evidence checker",
        "scripts\\check-native-live-evidence-guarded-run.ps1",
        ["-RequireNoLiveExecution"],
      ),
      new=command_json(
        "native guarded live evidence checker",
        "scripts\\wrong-guarded-checker.ps1",
        ["-RequireNoLiveExecution"],
      ),
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.command_count, 4)
  assert_true(report.command_shape_failure_count > 0)
}

///|
test "native session policy rejects missing required artifact record" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="," + artifact_json("session_guarded_check_stderr"),
      new="",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.artifact_count, 9)
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "native session policy rejects missing required artifact label" {
  let report = native_session_policy_report_from_json(
    valid_session_json().replace(
      old="\"label\":\"session_guarded_check_stderr\"",
      new="\"label\":\"duplicate_guarded_check_stderr\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_shape_failure_count > 0)
}

///|
test "native session policy accepts ready session with pcap and tshark gates" {
  let requirement : NativeSessionPolicyRequirement = {
    allow_failed_pipeline: false,
    require_ready: true,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: true,
  }
  let report = native_session_policy_report_from_json(
    ready_session_json_with_pcap_and_tshark(),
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
test "native session policy rejects missing pcap checker command gate" {
  let requirement : NativeSessionPolicyRequirement = {
    allow_failed_pipeline: false,
    require_ready: false,
    allow_unlisted_interface: false,
    require_no_live_execution: true,
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: false,
  }
  let report = native_session_policy_report_from_json(
    valid_session_json(),
    requirement~,
  )
  assert_true(!report.passes())
  assert_true(report.pcap_policy_failure_count > 0)
}

///|
test "native session stdout marker policy accepts required pass markers" {
  let report = native_session_stdout_marker_policy_report([
    stdout_record("session_bundle_check_stdout", "bundle_check=PASS\n"),
    stdout_record("session_guarded_check_stdout", "guarded_run_check=PASS\n"),
  ])
  assert_true(report.passes())
  assert_eq(report.schema, native_session_stdout_marker_policy_schema())
  assert_eq(report.record_count, 2)
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 0)
  assert_true(!report.replaces_stdout_file_read)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "native session stdout marker policy rejects missing bundle pass marker" {
  let report = native_session_stdout_marker_policy_report([
    stdout_record("session_bundle_check_stdout", "bundle_check=FAIL\n"),
    stdout_record("session_guarded_check_stdout", "guarded_run_check=PASS\n"),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.marker_failure_count, 1)
}

///|
test "native session stdout marker policy rejects missing guarded stdout record" {
  let report = native_session_stdout_marker_policy_report([
    stdout_record("session_bundle_check_stdout", "bundle_check=PASS\n"),
  ])
  assert_true(!report.passes())
  assert_eq(report.required_record_failure_count, 1)
  assert_eq(report.marker_failure_count, 0)
}

///|
test "native session file fact policy accepts matching file and downstream facts" {
  let report = native_session_file_fact_policy_report_from_json(
    valid_session_json(),
    session_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_session_file_fact_policy_schema())
  assert_eq(report.session_schema, native_session_policy_schema())
  assert_eq(report.status, "needs-interface")
  assert_eq(report.pipeline_status, "passed")
  assert_eq(report.command_count, 4)
  assert_eq(report.artifact_count, 10)
  assert_eq(report.artifact_fact_count, 10)
  assert_eq(report.command_stream_fact_count, 8)
  assert_eq(report.artifact_file_fact_mismatch_count, 0)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.bundle_fact_mismatch_count, 0)
  assert_eq(report.guarded_fact_mismatch_count, 0)
  assert_eq(report.downstream_stdout_marker_failure_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.opens_live_nic)
  assert_true(!report.live_io_evidence)
}

///|
test "native session file fact policy rejects artifact hash drift" {
  let report = native_session_file_fact_policy_report_from_json(
    valid_session_json(),
    session_file_facts(artifact_sha256="stale-sha"),
  )
  assert_true(!report.passes())
  assert_true(report.artifact_file_fact_mismatch_count > 0)
}

///|
test "native session file fact policy rejects command stream fact drift" {
  let report = native_session_file_fact_policy_report_from_json(
    valid_session_json(),
    session_file_facts(command_stdout_bytes=2),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "native session file fact policy rejects bundle status drift" {
  let report = native_session_file_fact_policy_report_from_json(
    valid_session_json(),
    session_file_facts(bundle_status="ready"),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_fact_mismatch_count > 0)
}

///|
test "native session file fact policy rejects bundle readiness drift" {
  let report = native_session_file_fact_policy_report_from_json(
    valid_session_json(),
    session_file_facts(bundle_ready_to_execute_live_plan=true),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_fact_mismatch_count > 0)
}

///|
test "native session file fact policy rejects bundle selected interface drift" {
  let report = native_session_file_fact_policy_report_from_json(
    valid_session_json(),
    session_file_facts(bundle_selected_interface_known=true),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_fact_mismatch_count > 0)
}

///|
test "native session file fact policy rejects bundle candidate count drift" {
  let report = native_session_file_fact_policy_report_from_json(
    valid_session_json(),
    session_file_facts(bundle_candidate_interface_count=2),
  )
  assert_true(!report.passes())
  assert_true(report.bundle_fact_mismatch_count > 0)
}

///|
test "native session file fact policy rejects guarded live mode drift" {
  let report = native_session_file_fact_policy_report_from_json(
    valid_session_json(),
    session_file_facts(guarded_mode="live-execution"),
  )
  assert_true(!report.passes())
  assert_true(report.guarded_fact_mismatch_count > 0)
}

///|
test "native session file fact policy rejects guarded planned command count drift" {
  let report = native_session_file_fact_policy_report_from_json(
    valid_session_json(),
    session_file_facts(guarded_planned_command_count=3),
  )
  assert_true(!report.passes())
  assert_true(report.guarded_fact_mismatch_count > 0)
}

///|
test "native session file fact policy rejects missing downstream pass markers" {
  let report = native_session_file_fact_policy_report_from_json(
    valid_session_json(),
    session_file_facts(
      bundle_check_stdout_contains_pass=false,
      guarded_check_stdout_contains_pass=false,
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.downstream_stdout_marker_failure_count, 2)
}

///|
fn valid_session_json() -> String {
  session_json(status="needs-interface", ready=false, pcap=false, tshark=false)
}

///|
fn ready_session_json_with_pcap_and_tshark() -> String {
  session_json(status="ready", ready=true, pcap=true, tshark=true)
}

///|
fn session_json(
  status~ : String,
  ready~ : Bool,
  pcap~ : Bool,
  tshark~ : Bool,
) -> String {
  let selected_known = ready
  let ready_plan = ready
  "{" +
  "\"schema\":\"lockwire.native-live-evidence-session.v1\"," +
  "\"status\":\"\{status}\"," +
  "\"pipeline_status\":\"passed\"," +
  "\"executes_live_io\":false," +
  "\"workspace_root\":\"C:/repo\"," +
  "\"out_dir\":\"_build/session\"," +
  "\"summary_path\":\"_build/session/native-live-evidence-session-summary.json\"," +
  "\"adapter\":\"npcap\"," +
  "\"mode\":\"send-capture\"," +
  "\"selected_interface\":\"\{if ready { "npf0" } else { "" }}\"," +
  "\"selected_interface_known\":\{bool_json(selected_known)}," +
  "\"candidate_interface_count\":\{if ready { 1 } else { 1 }}," +
  "\"ready_to_execute_live_plan\":\{bool_json(ready_plan)}," +
  "\"require_ready\":false," +
  "\"allow_unlisted_interface\":false," +
  "\"policy\":{" +
  "\"require_pcap_artifact_checks\":\{bool_json(pcap)}," +
  "\"require_pcap_tshark_checks\":\{bool_json(tshark)}," +
  "\"min_npcap_interface_count\":1," +
  "\"min_raw_socket_interface_count\":0" +
  "}," +
  "\"bundle\":{" +
  "\"summary_path\":\"_build/session/bundle/bundle-summary.json\"," +
  "\"status\":\"\{status}\"," +
  "\"pipeline_status\":\"passed\"," +
  "\"executes_live_io\":false" +
  "}," +
  "\"guarded_run\":{" +
  "\"summary_path\":\"_build/session/guarded-run/guarded-live-run-summary.json\"," +
  "\"status\":\"passed\"," +
  "\"mode\":\"dry-run\"," +
  "\"executes_live_io\":false," +
  "\"planned_command_count\":2" +
  "}," +
  "\"commands\":[" +
  command_json(
    "native live evidence bundle",
    "scripts\\native-live-evidence-bundle.ps1",
    ["-Adapter", "npcap"] + ready_arg(ready),
  ) +
  "," +
  command_json(
    "native live evidence bundle checker",
    "scripts\\check-native-live-evidence-bundle.ps1",
    ready_arg(ready) + pcap_arg(pcap) + tshark_arg(tshark),
  ) +
  "," +
  command_json(
    "native guarded live evidence dry-run",
    "scripts\\run-native-live-evidence-bundle.ps1",
    ready_arg(ready) + pcap_arg(pcap) + tshark_arg(tshark),
  ) +
  "," +
  command_json(
    "native guarded live evidence checker",
    "scripts\\check-native-live-evidence-guarded-run.ps1",
    ["-RequireNoLiveExecution"] +
    ready_bundle_arg(ready) +
    pcap_arg(pcap) +
    tshark_arg(tshark),
  ) +
  "]," +
  "\"artifacts\":[" +
  artifact_json("bundle_summary") +
  "," +
  artifact_json("guarded_run_summary") +
  "," +
  artifact_json("session_bundle_stdout") +
  "," +
  artifact_json("session_bundle_stderr") +
  "," +
  artifact_json("session_bundle_check_stdout") +
  "," +
  artifact_json("session_bundle_check_stderr") +
  "," +
  artifact_json("session_guarded_run_stdout") +
  "," +
  artifact_json("session_guarded_run_stderr") +
  "," +
  artifact_json("session_guarded_check_stdout") +
  "," +
  artifact_json("session_guarded_check_stderr") +
  "]" +
  "}"
}

///|
fn command_json(name : String, file : String, extra : Array[String]) -> String {
  let escaped_file = file.replace(old="\\", new="\\\\")
  "{\"name\":\"\{name}\"," +
  "\"exit_code\":0," +
  "\"executes_live_io\":false," +
  "\"args\":[\"-ExecutionPolicy\",\"Bypass\",\"-File\",\"\{escaped_file}\"\{extra_args_json(extra)}]," +
  "\"stdout_path\":\"_build/session/\{name}.stdout.txt\"," +
  "\"stdout_bytes\":1," +
  "\"stdout_sha256\":\"sha\"," +
  "\"stderr_path\":\"_build/session/\{name}.stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"sha\"}"
}

///|
fn artifact_json(label : String) -> String {
  "{\"label\":\"\{label}\"," +
  "\"path\":\"_build/session/\{label}\"," +
  "\"present\":true," +
  "\"bytes\":1," +
  "\"sha256\":\"sha\"}"
}

///|
fn stdout_record(label : String, stdout : String) -> NativeSessionStdoutRecord {
  { label, stdout }
}

///|
fn session_file_facts(
  artifact_sha256? : String = "sha",
  command_stdout_bytes? : Int = 1,
  command_stdout_sha256? : String = "sha",
  bundle_status? : String = "needs-interface",
  guarded_status? : String = "passed",
  guarded_mode? : String = "dry-run",
  bundle_ready_to_execute_live_plan? : Bool = false,
  bundle_selected_interface_known? : Bool = false,
  bundle_candidate_interface_count? : Int = 1,
  guarded_planned_command_count? : Int = 2,
  bundle_check_stdout_contains_pass? : Bool = true,
  guarded_check_stdout_contains_pass? : Bool = true,
) -> NativeSessionFileFacts {
  {
    artifact_facts: artifact_file_facts(artifact_sha256),
    command_stream_facts: command_stream_facts(
      command_stdout_bytes, command_stdout_sha256,
    ),
    bundle_schema: "lockwire.native-live-evidence-bundle.v1",
    bundle_status,
    bundle_pipeline_status: "passed",
    bundle_executes_live_io: false,
    bundle_adapter: "npcap",
    bundle_ready_to_execute_live_plan,
    bundle_selected_interface_known,
    bundle_candidate_interface_count,
    guarded_schema: "lockwire.native-live-evidence-guarded-run.v1",
    guarded_status,
    guarded_mode,
    guarded_executes_live_io: false,
    guarded_planned_command_count,
    bundle_check_stdout_contains_pass,
    guarded_check_stdout_contains_pass,
  }
}

///|
fn artifact_file_facts(sha256 : String) -> Array[NativeSessionArtifactFileFact] {
  [
    artifact_file_fact("bundle_summary", sha256),
    artifact_file_fact("guarded_run_summary", sha256),
    artifact_file_fact("session_bundle_stdout", sha256),
    artifact_file_fact("session_bundle_stderr", sha256),
    artifact_file_fact("session_bundle_check_stdout", sha256),
    artifact_file_fact("session_bundle_check_stderr", sha256),
    artifact_file_fact("session_guarded_run_stdout", sha256),
    artifact_file_fact("session_guarded_run_stderr", sha256),
    artifact_file_fact("session_guarded_check_stdout", sha256),
    artifact_file_fact("session_guarded_check_stderr", sha256),
  ]
}

///|
fn artifact_file_fact(
  label : String,
  sha256 : String,
) -> NativeSessionArtifactFileFact {
  { label, path: "_build/session/\{label}", present: true, bytes: 1, sha256 }
}

///|
fn command_stream_facts(
  stdout_bytes : Int,
  stdout_sha256 : String,
) -> Array[NativeSessionCommandStreamFact] {
  [
    command_stream_fact(
      "native live evidence bundle", "stdout", stdout_bytes, stdout_sha256,
    ),
    command_stream_fact("native live evidence bundle", "stderr", 0, "sha"),
    command_stream_fact(
      "native live evidence bundle checker", "stdout", stdout_bytes, stdout_sha256,
    ),
    command_stream_fact(
      "native live evidence bundle checker", "stderr", 0, "sha",
    ),
    command_stream_fact(
      "native guarded live evidence dry-run", "stdout", stdout_bytes, stdout_sha256,
    ),
    command_stream_fact(
      "native guarded live evidence dry-run", "stderr", 0, "sha",
    ),
    command_stream_fact(
      "native guarded live evidence checker", "stdout", stdout_bytes, stdout_sha256,
    ),
    command_stream_fact(
      "native guarded live evidence checker", "stderr", 0, "sha",
    ),
  ]
}

///|
fn command_stream_fact(
  command_name : String,
  stream : String,
  bytes : Int,
  sha256 : String,
) -> NativeSessionCommandStreamFact {
  {
    command_name,
    stream,
    path: "_build/session/\{command_name}.\{stream}.txt",
    present: true,
    bytes,
    sha256,
  }
}

///|
fn ready_arg(ready : Bool) -> Array[String] {
  if ready {
    ["-RequireReady"]
  } else {
    []
  }
}

///|
fn ready_bundle_arg(ready : Bool) -> Array[String] {
  if ready {
    ["-RequireReadyBundle"]
  } else {
    []
  }
}

///|
fn pcap_arg(enabled : Bool) -> Array[String] {
  if enabled {
    ["-RequirePcapArtifactChecks"]
  } else {
    []
  }
}

///|
fn tshark_arg(enabled : Bool) -> Array[String] {
  if enabled {
    ["-RequirePcapTSharkChecks"]
  } else {
    []
  }
}

///|
fn extra_args_json(args : ArrayView[String]) -> String {
  let mut text = ""
  for arg in args {
    text = text + ",\"\{arg}\""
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
