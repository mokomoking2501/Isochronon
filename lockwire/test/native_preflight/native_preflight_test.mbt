///|
test "native preflight manifest policy accepts no-live dry-run manifest" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_preflight_manifest_schema())
  assert_eq(report.target, "native")
  assert_eq(report.command_count, 7)
  assert_eq(report.command_array_count, 7)
  assert_eq(report.executed_command_count, 7)
  assert_eq(report.actual_executed_command_count, 7)
  assert_eq(report.passed_command_count, 7)
  assert_eq(report.actual_passed_command_count, 7)
  assert_eq(report.failed_command_count, 0)
  assert_eq(report.may_open_nic_command_count, 0)
  assert_eq(report.required_command_failure_count, 0)
  assert_eq(report.command_shape_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "native preflight manifest policy rejects live attempt under no-live requirement" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json().replace(
      old="\"live_attempt_permitted\":false",
      new="\"live_attempt_permitted\":true",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.no_live_policy_failure_count, 1)
}

///|
test "native preflight manifest policy rejects command count mismatch" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json().replace(
      old="\"command_count\":7",
      new="\"command_count\":6",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.command_count, 6)
  assert_eq(report.command_array_count, 7)
  assert_true(report.command_count_failure_count > 0)
}

///|
test "native preflight manifest policy rejects npcap dry-run allow flag" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json().replace(
      old="\"--timeout-ms\",\"100\",\"--ethertype\"",
      new="\"--timeout-ms\",\"100\",\"--allow-send\",\"--ethertype\"",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.command_shape_failure_count, 1)
}

///|
test "native preflight manifest policy rejects missing raw interface discovery" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json().replace(
      old="\"name\":\"raw socket interface discovery\"",
      new="\"name\":\"raw socket interface discovery stale\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.required_command_failure_count > 0)
}

///|
test "native preflight manifest policy rejects planned discovery command" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json().replace(
      old=command_json(
        2,
        "npcap interface discovery",
        "npcap-list-ifaces",
        "npcap-list-ifaces",
        [],
      ),
      new=planned_command_json(
        2,
        "npcap interface discovery",
        "npcap-list-ifaces",
        "npcap-list-ifaces",
        [],
      ),
    ),
  )
  assert_true(!report.passes())
  assert_true(report.required_command_failure_count > 0)
  assert_eq(report.command_state_failure_count, 0)
}

///|
test "native preflight manifest policy rejects discovery command shape drift" {
  let report = native_preflight_manifest_policy_report_from_json(
    valid_native_preflight_manifest_json().replace(
      old="\"name\":\"raw socket interface discovery\",\"may_open_nic\":false",
      new="\"name\":\"raw socket interface discovery\",\"may_open_nic\":true",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.command_shape_failure_count, 1)
}

///|
test "native preflight manifest policy can require live attempt explicitly" {
  let requirement : NativePreflightPolicyRequirement = {
    require_no_live_attempt: false,
    require_live_attempt: true,
    allow_failed_commands: false,
    require_udp_loopback_smoke: false,
    require_npcap_interface_discovery: false,
    require_npcap_no_live_dry_runs: false,
    require_raw_socket_interface_discovery: false,
    require_raw_socket_no_live_dry_runs: false,
  }
  let report = native_preflight_manifest_policy_report_from_json(
    live_native_preflight_manifest_json(),
    requirement~,
  )
  assert_eq(report.parse_error_count, 0)
  assert_eq(report.contradictory_requirement_count, 0)
  assert_eq(report.no_live_policy_failure_count, 0)
  assert_eq(report.live_policy_failure_count, 0)
  assert_eq(report.command_count_failure_count, 0)
  assert_eq(report.command_state_failure_count, 0)
  assert_eq(report.required_command_failure_count, 0)
  assert_eq(report.command_shape_failure_count, 0)
  assert_true(report.passes())
  assert_true(report.live_attempt_permitted)
  assert_eq(report.may_open_nic_command_count, 1)
}

///|
test "native preflight stdout policy accepts required no-live tokens" {
  let report = native_preflight_stdout_token_policy_report(
    valid_stdout_records(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_preflight_stdout_token_policy_schema())
  assert_eq(report.record_count, 8)
  assert_eq(report.may_open_nic_record_count, 1)
  assert_eq(report.required_record_failure_count, 0)
  assert_eq(report.stdout_token_failure_count, 0)
  assert_eq(report.interface_count_policy_failure_count, 0)
  assert_eq(report.live_evidence_policy_failure_count, 0)
  assert_true(!report.replaces_stdout_file_read)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "native preflight stdout policy rejects missing udp loopback token" {
  let records = valid_stdout_records()
  records[0] = stdout_record(
    "udp loopback smoke",
    [],
    false,
    "loopback_smoke_passed=true timeout_is_benign=true local_loopback_evidence=true",
  )
  let report = native_preflight_stdout_token_policy_report(records)
  assert_true(!report.passes())
  assert_eq(report.stdout_token_failure_count, 1)
}

///|
test "native preflight stdout policy rejects npcap interface count below minimum" {
  let requirement = native_preflight_stdout_default_requirement()
  let stricter : NativePreflightStdoutPolicyRequirement = {
    require_udp_loopback_smoke: requirement.require_udp_loopback_smoke,
    require_npcap_interface_discovery: requirement.require_npcap_interface_discovery,
    min_npcap_interface_count: 3,
    require_npcap_no_live_dry_runs: requirement.require_npcap_no_live_dry_runs,
    require_raw_socket_interface_discovery: requirement.require_raw_socket_interface_discovery,
    min_raw_socket_interface_count: requirement.min_raw_socket_interface_count,
    require_raw_socket_no_live_dry_runs: requirement.require_raw_socket_no_live_dry_runs,
    require_live_evidence_fields: requirement.require_live_evidence_fields,
  }
  let report = native_preflight_stdout_token_policy_report(
    valid_stdout_records(),
    requirement=stricter,
  )
  assert_true(!report.passes())
  assert_eq(report.interface_count_policy_failure_count, 1)
}

///|
test "native preflight stdout policy rejects negative npcap interface minimum" {
  let requirement = native_preflight_stdout_default_requirement()
  let invalid : NativePreflightStdoutPolicyRequirement = {
    require_udp_loopback_smoke: requirement.require_udp_loopback_smoke,
    require_npcap_interface_discovery: requirement.require_npcap_interface_discovery,
    min_npcap_interface_count: -1,
    require_npcap_no_live_dry_runs: requirement.require_npcap_no_live_dry_runs,
    require_raw_socket_interface_discovery: requirement.require_raw_socket_interface_discovery,
    min_raw_socket_interface_count: requirement.min_raw_socket_interface_count,
    require_raw_socket_no_live_dry_runs: requirement.require_raw_socket_no_live_dry_runs,
    require_live_evidence_fields: requirement.require_live_evidence_fields,
  }
  let report = native_preflight_stdout_token_policy_report(
    valid_stdout_records(),
    requirement=invalid,
  )
  assert_true(!report.passes())
  assert_eq(report.interface_count_policy_failure_count, 1)
}

///|
test "native preflight stdout policy rejects negative raw socket interface minimum" {
  let requirement = native_preflight_stdout_default_requirement()
  let invalid : NativePreflightStdoutPolicyRequirement = {
    require_udp_loopback_smoke: requirement.require_udp_loopback_smoke,
    require_npcap_interface_discovery: requirement.require_npcap_interface_discovery,
    min_npcap_interface_count: requirement.min_npcap_interface_count,
    require_npcap_no_live_dry_runs: requirement.require_npcap_no_live_dry_runs,
    require_raw_socket_interface_discovery: requirement.require_raw_socket_interface_discovery,
    min_raw_socket_interface_count: -1,
    require_raw_socket_no_live_dry_runs: requirement.require_raw_socket_no_live_dry_runs,
    require_live_evidence_fields: requirement.require_live_evidence_fields,
  }
  let report = native_preflight_stdout_token_policy_report(
    valid_stdout_records(),
    requirement=invalid,
  )
  assert_true(!report.passes())
  assert_eq(report.interface_count_policy_failure_count, 1)
}

///|
test "native preflight stdout policy requires interface count after command token" {
  let records = valid_stdout_records()
  records[1] = stdout_record(
    "npcap interface discovery",
    ["npcap-list-ifaces"],
    false,
    "npcap-list-ifaces runtime_available=true count=2 listing_supported=true live_capture_evidence=false label=native.npcap.interface-list",
  )
  let report = native_preflight_stdout_token_policy_report(records)
  assert_true(!report.passes())
  assert_eq(report.interface_count_policy_failure_count, 1)
}

///|
test "native preflight stdout policy rejects missing live evidence token" {
  let records = valid_stdout_records()
  records[7] = stdout_record(
    "npcap send smoke",
    ["npcap-send-smoke", "--iface", "npf0", "--allow-send"],
    true,
    "live_send_evidence=false",
  )
  let requirement = stdout_requirement_with_live_fields()
  let report = native_preflight_stdout_token_policy_report(
    records,
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.live_evidence_policy_failure_count, 1)
}

///|
test "native preflight stdout policy derives raw socket live tokens from allow flags" {
  let records = [
    stdout_record(
      "raw socket manual smoke",
      ["raw-socket-smoke", "--iface", "eth0", "--allow-send", "--allow-capture"],
      true,
      "live_send_evidence=true live_capture_evidence=true live_roundtrip_evidence=true",
    ),
  ]
  let requirement : NativePreflightStdoutPolicyRequirement = {
    require_udp_loopback_smoke: false,
    require_npcap_interface_discovery: false,
    min_npcap_interface_count: 0,
    require_npcap_no_live_dry_runs: false,
    require_raw_socket_interface_discovery: false,
    min_raw_socket_interface_count: 0,
    require_raw_socket_no_live_dry_runs: false,
    require_live_evidence_fields: true,
  }
  let report = native_preflight_stdout_token_policy_report(
    records,
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.live_evidence_policy_failure_count, 0)
}

///|
test "native preflight stdout policy accepts npcap live evidence token matrix" {
  let records = [
    stdout_record(
      "npcap live capture smoke",
      ["npcap-capture-smoke", "--iface", "npf0", "--allow-capture"],
      true,
      "live_capture_evidence=true",
    ),
    stdout_record(
      "npcap capture pcap artifact",
      ["npcap-capture-pcap", "--iface", "npf0", "--allow-capture"],
      true,
      "live_capture_evidence=true artifact_evidence=true",
    ),
    stdout_record(
      "npcap capture frame pool",
      ["npcap-capture-frame-pool", "--iface", "npf0", "--allow-capture"],
      true,
      "live_capture_evidence=true frame_pool_evidence=true live_frame_pool_evidence=true",
    ),
    stdout_record(
      "npcap send smoke",
      ["npcap-send-smoke", "--iface", "npf0", "--allow-send"],
      true,
      "live_send_evidence=true",
    ),
    stdout_record(
      "npcap send capture roundtrip smoke",
      [
        "npcap-roundtrip-smoke", "--iface", "npf0", "--allow-send", "--allow-capture",
      ],
      true,
      "live_send_evidence=true live_capture_evidence=true live_roundtrip_evidence=true",
    ),
    stdout_record(
      "npcap roundtrip pcap artifact",
      [
        "npcap-roundtrip-pcap", "--iface", "npf0", "--allow-send", "--allow-capture",
      ],
      true,
      "live_roundtrip_evidence=true artifact_evidence=true live_roundtrip_pcap_evidence=true",
    ),
  ]
  let requirement = live_evidence_only_requirement()
  let report = native_preflight_stdout_token_policy_report(
    records,
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.record_count, 6)
  assert_eq(report.may_open_nic_record_count, 6)
  assert_eq(report.live_evidence_policy_failure_count, 0)
}

///|
test "native preflight stdout policy rejects missing npcap pcap evidence token" {
  let records = [
    stdout_record(
      "npcap roundtrip pcap artifact",
      [
        "npcap-roundtrip-pcap", "--iface", "npf0", "--allow-send", "--allow-capture",
      ],
      true,
      "live_roundtrip_evidence=true artifact_evidence=true",
    ),
  ]
  let requirement = live_evidence_only_requirement()
  let report = native_preflight_stdout_token_policy_report(
    records,
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.live_evidence_policy_failure_count, 1)
}

///|
test "native preflight stdout policy accepts raw socket live pcap token matrix" {
  let records = [
    stdout_record(
      "raw socket manual smoke",
      ["raw-socket-smoke", "--iface", "eth0", "--allow-send"],
      true,
      "live_send_evidence=true",
    ),
    stdout_record(
      "raw socket manual smoke",
      ["raw-socket-smoke", "--iface", "eth0", "--allow-capture"],
      true,
      "live_capture_evidence=true",
    ),
    stdout_record(
      "raw socket roundtrip pcap artifact",
      [
        "raw-socket-roundtrip-pcap", "--iface", "eth0", "--allow-send", "--allow-capture",
      ],
      true,
      "live_send_evidence=true live_capture_evidence=true live_roundtrip_evidence=true artifact_evidence=true live_roundtrip_pcap_evidence=true",
    ),
  ]
  let requirement = live_evidence_only_requirement()
  let report = native_preflight_stdout_token_policy_report(
    records,
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.may_open_nic_record_count, 3)
  assert_eq(report.live_evidence_policy_failure_count, 0)
}

///|
test "native preflight stdout policy rejects unknown may-open live evidence command" {
  let records = [
    stdout_record(
      "custom live smoke",
      ["custom-live-smoke", "--iface", "npf0", "--allow-send"],
      true,
      "live_send_evidence=true",
    ),
  ]
  let requirement = live_evidence_only_requirement()
  let report = native_preflight_stdout_token_policy_report(
    records,
    requirement~,
  )
  assert_true(!report.passes())
  assert_eq(report.live_evidence_policy_failure_count, 1)
}

///|
test "native preflight file fact policy accepts matching stream and checker facts" {
  let report = native_preflight_file_fact_policy_report_from_json(
    valid_native_preflight_file_fact_manifest_json(),
    native_preflight_file_facts(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_preflight_file_fact_policy_schema())
  assert_eq(report.manifest_schema, native_preflight_manifest_schema())
  assert_eq(report.run_status, "passed")
  assert_eq(report.command_count, 8)
  assert_eq(report.executed_command_count, 8)
  assert_eq(report.expected_command_stream_fact_count, 16)
  assert_eq(report.command_stream_fact_count, 16)
  assert_eq(report.command_stream_fact_mismatch_count, 0)
  assert_eq(report.pcap_artifact_check_failure_count, 0)
  assert_eq(report.pcap_tshark_check_failure_count, 0)
  assert_eq(report.pcap_tshark_oracle_report_count, 1)
  assert_eq(report.pcap_tshark_oracle_policy_failure_count, 0)
  assert_eq(report.pcap_checker_command_shape_failure_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_stdout_file_read)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_tshark_oracle)
  assert_true(!report.live_io_evidence)
}

///|
test "native preflight file fact policy rejects command stream fact drift" {
  let report = native_preflight_file_fact_policy_report_from_json(
    valid_native_preflight_file_fact_manifest_json(),
    native_preflight_file_facts(stdout_bytes=2),
  )
  assert_true(!report.passes())
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "native preflight file fact policy rejects missing command stream facts" {
  let report = native_preflight_file_fact_policy_report_from_json(
    valid_native_preflight_file_fact_manifest_json(),
    { command_stream_facts: [], pcap_tshark_oracle_reports: [] },
  )
  assert_true(!report.passes())
  assert_eq(report.expected_command_stream_fact_count, 16)
  assert_eq(report.command_stream_fact_count, 0)
  assert_true(report.command_stream_fact_mismatch_count > 0)
}

///|
test "native preflight file fact policy rejects missing pcap artifact gate" {
  let report = native_preflight_file_fact_policy_report_from_json(
    valid_native_preflight_file_fact_manifest_json().replace(
      old="\"pcap_artifact_check_requested\":true",
      new="\"pcap_artifact_check_requested\":false",
    ),
    native_preflight_file_facts(),
  )
  assert_true(!report.passes())
  assert_true(report.pcap_artifact_check_failure_count > 0)
}

///|
test "native preflight file fact policy rejects pcap checker command shape drift" {
  let report = native_preflight_file_fact_policy_report_from_json(
    valid_native_preflight_file_fact_manifest_json().replace(
      old="\"-RequireEtherType\"",
      new="\"-MissingEtherType\"",
    ),
    native_preflight_file_facts(),
  )
  assert_true(!report.passes())
  assert_true(report.pcap_checker_command_shape_failure_count > 0)
}

///|
test "native preflight file fact policy rejects planned pcap artifact checker" {
  let report = native_preflight_file_fact_policy_report_from_json(
    valid_native_preflight_file_fact_manifest_json().replace(
      old="\"executed\":true,\"exit_code\":0,\"status\":\"passed\",\"stdout_path\":\"logs/7.stdout.txt\"",
      new="\"executed\":false,\"status\":\"planned\",\"stdout_path\":\"logs/7.stdout.txt\"",
    ),
    native_preflight_file_facts(),
  )
  assert_true(!report.passes())
  assert_true(report.pcap_artifact_check_failure_count > 0)
}

///|
test "native preflight file fact policy rejects failed pcap tshark checker" {
  let report = native_preflight_file_fact_policy_report_from_json(
    valid_native_preflight_file_fact_manifest_json().replace(
      old="\"exit_code\":0,\"status\":\"passed\",\"stdout_path\":\"logs/8.stdout.txt\"",
      new="\"exit_code\":1,\"status\":\"failed\",\"stdout_path\":\"logs/8.stdout.txt\"",
    ),
    native_preflight_file_facts(),
  )
  assert_true(!report.passes())
  assert_true(report.pcap_tshark_check_failure_count > 0)
}

///|
test "native preflight file fact policy rejects missing pcap tshark oracle report" {
  let report = native_preflight_file_fact_policy_report_from_json(
    valid_native_preflight_file_fact_manifest_json(),
    native_preflight_file_facts_with_oracle_reports([]),
  )
  assert_true(!report.passes())
  assert_eq(report.pcap_tshark_oracle_report_count, 0)
  assert_eq(report.pcap_tshark_oracle_policy_failure_count, 1)
}

///|
test "native preflight file fact policy rejects failing pcap tshark oracle report" {
  let reports = [failing_pcap_tshark_oracle_report()]
  let report = native_preflight_file_fact_policy_report_from_json(
    valid_native_preflight_file_fact_manifest_json(),
    native_preflight_file_facts_with_oracle_reports(reports),
  )
  assert_true(!report.passes())
  assert_eq(report.pcap_tshark_oracle_report_count, 1)
  assert_eq(report.pcap_tshark_oracle_policy_failure_count, 1)
}

///|
test "native preflight file fact policy allows missing pcap tshark oracle when not required" {
  let requirement : NativePreflightFileFactRequirement = {
    require_pcap_artifact_checks: true,
    require_pcap_tshark_checks: false,
  }
  let report = native_preflight_file_fact_policy_report_from_json(
    valid_native_preflight_file_fact_manifest_json(),
    native_preflight_file_facts_with_oracle_reports([]),
    requirement~,
  )
  assert_true(report.passes())
  assert_eq(report.pcap_tshark_oracle_report_count, 0)
  assert_eq(report.pcap_tshark_oracle_policy_failure_count, 0)
}

///|
test "native preflight environment policy accepts matching snapshot facts" {
  let report = native_preflight_environment_policy_report_from_json(
    valid_native_preflight_environment_manifest_json(),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_preflight_environment_policy_schema())
  assert_eq(report.manifest_schema, native_preflight_manifest_schema())
  assert_eq(
    report.snapshot_schema,
    native_preflight_environment_snapshot_schema(),
  )
  assert_eq(report.tool_command_count, 3)
  assert_eq(report.git_status_line_count, 2)
  assert_eq(report.actual_git_status_line_count, 2)
  assert_true(report.git_dirty)
  assert_true(report.actual_git_dirty)
  assert_eq(report.required_field_failure_count, 0)
  assert_eq(report.git_status_fact_mismatch_count, 0)
  assert_eq(report.snapshot_error_count, 0)
  assert_eq(report.tool_command_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "native preflight environment policy rejects snapshot schema drift" {
  let report = native_preflight_environment_policy_report_from_json(
    valid_native_preflight_environment_manifest_json().replace(
      old="\"snapshot_schema\":\"lockwire.native-live-preflight.environment.v1\"",
      new="\"snapshot_schema\":\"stale.environment.v1\"",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.required_field_failure_count > 0)
}

///|
test "native preflight environment policy rejects git dirty drift" {
  let report = native_preflight_environment_policy_report_from_json(
    valid_native_preflight_environment_manifest_json().replace(
      old="\"git_dirty\":true",
      new="\"git_dirty\":false",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.git_status_fact_mismatch_count, 1)
}

///|
test "native preflight environment policy rejects snapshot errors" {
  let report = native_preflight_environment_policy_report_from_json(
    valid_native_preflight_environment_manifest_json().replace(
      old="\"snapshot_errors\":[]",
      new="\"snapshot_errors\":[\"moon version failed\"]",
    ),
  )
  assert_true(!report.passes())
  assert_eq(report.snapshot_error_count, 1)
}

///|
test "native preflight environment policy rejects failed tool command" {
  let report = native_preflight_environment_policy_report_from_json(
    valid_native_preflight_environment_manifest_json().replace(
      old="\"exit_code\":0",
      new="\"exit_code\":1",
    ),
  )
  assert_true(!report.passes())
  assert_true(report.tool_command_failure_count > 0)
}

///|
fn valid_native_preflight_manifest_json() -> String {
  "{" +
  "\"schema\":\"lockwire.native-live-preflight.v1\"," +
  "\"run_status\":\"passed\"," +
  "\"target\":\"native\"," +
  "\"udp_loopback_smoke_included\":true," +
  "\"live_attempt_permitted\":false," +
  "\"command_count\":7," +
  "\"executed_command_count\":7," +
  "\"passed_command_count\":7," +
  "\"failed_command_count\":0," +
  "\"may_open_nic_command_count\":0," +
  "\"commands\":[" +
  command_json(
    1,
    "udp loopback smoke",
    "udp-loopback-smoke",
    "udp-loopback-smoke",
    [],
  ) +
  "," +
  command_json(
    2,
    "npcap interface discovery",
    "npcap-list-ifaces",
    "npcap-list-ifaces",
    [],
  ) +
  "," +
  command_json(
    3,
    "npcap send dry-run without interface or allow flag",
    "npcap-send-smoke",
    "npcap-send-smoke",
    ["--timeout-ms", "100", "--ethertype", "0x88b5"],
  ) +
  "," +
  command_json(
    4,
    "npcap roundtrip dry-run without interface or allow flags",
    "npcap-roundtrip-smoke",
    "npcap-roundtrip-smoke",
    ["--timeout-ms", "100", "--attempts", "3"],
  ) +
  "," +
  command_json(
    5,
    "npcap capture artifact dry-run without interface or allow flag",
    "npcap-capture-pcap",
    "npcap-capture-pcap",
    ["--out", "capture.pcap", "--timeout-ms", "100"],
  ) +
  "," +
  command_json(
    6,
    "raw socket interface discovery",
    "raw-socket-list-ifaces",
    "raw-socket-list-ifaces",
    [],
  ) +
  "," +
  command_json(
    7,
    "raw socket dry-run without interface or allow flags",
    "raw-socket-smoke",
    "raw-socket-smoke",
    ["--timeout-ms", "100", "--attempts", "3"],
  ) +
  "]" +
  "}"
}

///|
fn live_native_preflight_manifest_json() -> String {
  "{" +
  "\"schema\":\"lockwire.native-live-preflight.v1\"," +
  "\"run_status\":\"passed\"," +
  "\"target\":\"native\"," +
  "\"udp_loopback_smoke_included\":true," +
  "\"live_attempt_permitted\":true," +
  "\"command_count\":1," +
  "\"executed_command_count\":1," +
  "\"passed_command_count\":1," +
  "\"failed_command_count\":0," +
  "\"may_open_nic_command_count\":1," +
  "\"commands\":[" +
  live_command_json(
    1,
    "npcap send smoke",
    "npcap-send-smoke",
    "npcap-send-smoke",
    ["--iface", "manual-iface", "--allow-send"],
  ) +
  "]" +
  "}"
}

///|
fn valid_native_preflight_file_fact_manifest_json() -> String {
  "{" +
  "\"schema\":\"lockwire.native-live-preflight.v1\"," +
  "\"run_status\":\"passed\"," +
  "\"target\":\"native\"," +
  "\"udp_loopback_smoke_included\":true," +
  "\"pcap_artifact_check_requested\":true," +
  "\"pcap_artifact_checker\":\"scripts/check-native-pcap-artifact.ps1\"," +
  "\"pcap_tshark_check_requested\":true," +
  "\"pcap_tshark_checker\":\"scripts/check-native-pcap-tshark.ps1\"," +
  "\"live_attempt_permitted\":false," +
  "\"command_count\":8," +
  "\"executed_command_count\":8," +
  "\"passed_command_count\":8," +
  "\"failed_command_count\":0," +
  "\"may_open_nic_command_count\":0," +
  "\"commands\":[" +
  file_fact_command_json(
    1,
    "udp loopback smoke",
    "moon run lockwire/cmd/main -- udp-loopback-smoke",
    "udp-loopback-smoke",
    [],
  ) +
  "," +
  file_fact_command_json(
    2,
    "npcap interface discovery",
    "moon run lockwire/cmd/main -- npcap-list-ifaces",
    "npcap-list-ifaces",
    [],
  ) +
  "," +
  file_fact_command_json(
    3,
    "npcap send dry-run without interface or allow flag",
    "moon run lockwire/cmd/main -- npcap-send-smoke",
    "npcap-send-smoke",
    ["--timeout-ms", "100", "--ethertype", "0x88b5"],
  ) +
  "," +
  file_fact_command_json(
    4,
    "npcap roundtrip dry-run without interface or allow flags",
    "moon run lockwire/cmd/main -- npcap-roundtrip-smoke",
    "npcap-roundtrip-smoke",
    ["--timeout-ms", "100", "--attempts", "3"],
  ) +
  "," +
  file_fact_command_json(
    5,
    "npcap capture artifact dry-run without interface or allow flag",
    "moon run lockwire/cmd/main -- npcap-capture-pcap",
    "npcap-capture-pcap",
    ["--out", "capture.pcap", "--timeout-ms", "100"],
  ) +
  "," +
  file_fact_command_json(
    6,
    "raw socket dry-run without interface or allow flags",
    "moon run lockwire/cmd/main -- raw-socket-smoke",
    "raw-socket-smoke",
    ["--timeout-ms", "100", "--attempts", "3"],
  ) +
  "," +
  file_fact_command_json(
    7,
    "pcap artifact checker",
    "powershell -File scripts/check-native-pcap-artifact.ps1",
    "powershell",
    [
      "-File", "scripts/check-native-pcap-artifact.ps1", "-PcapPath", "capture.pcap",
      "-RequireEtherType", "0x88b5",
    ],
  ) +
  "," +
  file_fact_command_json(
    8,
    "pcap tshark checker",
    "powershell -File scripts/check-native-pcap-tshark.ps1",
    "powershell",
    [
      "-File", "scripts/check-native-pcap-tshark.ps1", "-PcapPath", "capture.pcap",
      "-RequireEtherType", "0x88b5",
    ],
  ) +
  "]" +
  "}"
}

///|
fn valid_native_preflight_environment_manifest_json() -> String {
  "{" +
  "\"schema\":\"lockwire.native-live-preflight.v1\"," +
  "\"run_status\":\"passed\"," +
  "\"environment\":{" +
  "\"snapshot_schema\":\"lockwire.native-live-preflight.environment.v1\"," +
  "\"workspace_root\":\"C:/Users/afate/Repos/Isochronon\"," +
  "\"host_os\":\"Windows\"," +
  "\"powershell_version\":\"7.5.0\"," +
  "\"git_commit\":\"bdc238d\"," +
  "\"git_status_sha256\":\"git-status-sha\"," +
  "\"moon_version\":\"moon 0.1.0\"," +
  "\"git_dirty\":true," +
  "\"git_status_line_count\":2," +
  "\"git_status_short\":[\" M TASKS.md\",\"?? MoonECAT/\"]," +
  "\"snapshot_errors\":[]," +
  "\"tool_commands\":[" +
  environment_tool_command_json("git commit", "git rev-parse HEAD") +
  "," +
  environment_tool_command_json("git status", "git status --short") +
  "," +
  environment_tool_command_json("moon version", "moon --version") +
  "]" +
  "}" +
  "}"
}

///|
fn environment_tool_command_json(name : String, command : String) -> String {
  "{\"name\":\"\{name}\",\"command\":\"\{command}\",\"exit_code\":0}"
}

///|
fn command_json(
  index : Int,
  name : String,
  command : String,
  first_arg : String,
  rest : Array[String],
) -> String {
  command_json_with_may_open(index, name, command, first_arg, rest, false)
}

///|
fn live_command_json(
  index : Int,
  name : String,
  command : String,
  first_arg : String,
  rest : Array[String],
) -> String {
  command_json_with_may_open(index, name, command, first_arg, rest, true)
}

///|
fn planned_command_json(
  index : Int,
  name : String,
  command : String,
  first_arg : String,
  rest : Array[String],
) -> String {
  "{\"index\":\{index}," +
  "\"name\":\"\{name}\"," +
  "\"may_open_nic\":false," +
  "\"command\":\"moon run lockwire/cmd/main -- \{command}\"," +
  "\"args\":[\"\{first_arg}\"\{extra_args_json(rest)}]," +
  "\"executed\":false," +
  "\"status\":\"planned\"}"
}

///|
fn file_fact_command_json(
  index : Int,
  name : String,
  command : String,
  first_arg : String,
  rest : Array[String],
) -> String {
  "{\"index\":\{index}," +
  "\"name\":\"\{name}\"," +
  "\"may_open_nic\":false," +
  "\"command\":\"\{command}\"," +
  "\"args\":[\"\{first_arg}\"\{extra_args_json(rest)}]," +
  "\"executed\":true," +
  "\"exit_code\":0," +
  "\"status\":\"passed\"," +
  "\"stdout_path\":\"logs/\{index}.stdout.txt\"," +
  "\"stdout_bytes\":100," +
  "\"stdout_sha256\":\"stdout-sha\"," +
  "\"stderr_path\":\"logs/\{index}.stderr.txt\"," +
  "\"stderr_bytes\":0," +
  "\"stderr_sha256\":\"stderr-sha\"}"
}

///|
fn command_json_with_may_open(
  index : Int,
  name : String,
  command : String,
  first_arg : String,
  rest : Array[String],
  may_open : Bool,
) -> String {
  "{\"index\":\{index}," +
  "\"name\":\"\{name}\"," +
  "\"may_open_nic\":\{bool_json(may_open)}," +
  "\"command\":\"moon run lockwire/cmd/main -- \{command}\"," +
  "\"args\":[\"\{first_arg}\"\{extra_args_json(rest)}]," +
  "\"executed\":true," +
  "\"exit_code\":0," +
  "\"status\":\"passed\"}"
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

///|
fn valid_stdout_records() -> Array[NativePreflightStdoutRecord] {
  [
    stdout_record(
      "udp loopback smoke",
      ["udp-loopback-smoke"],
      false,
      "loopback_smoke_passed=true timeout_is_benign=true local_loopback_evidence=true live_nic_evidence=false",
    ),
    stdout_record(
      "npcap interface discovery",
      ["npcap-list-ifaces"],
      false,
      "npcap-list-ifaces count=2 runtime_available=true listing_supported=true live_capture_evidence=false label=native.npcap.interface-list",
    ),
    stdout_record(
      "raw socket interface discovery",
      ["raw-socket-list-ifaces"],
      false,
      "raw-socket-list-ifaces count=0 surface_implemented=false listing_supported=false live_capture_evidence=false label=native.raw-socket.interface-list",
    ),
    stdout_record(
      "npcap send dry-run without interface or allow flag",
      ["npcap-send-smoke"],
      false,
      "iface=<missing> allow_send=false attempted_open=false opened=false send_attempted=false live_send_evidence=false label=native.npcap.manual-send-smoke",
    ),
    stdout_record(
      "npcap roundtrip dry-run without interface or allow flags",
      ["npcap-roundtrip-smoke"],
      false,
      "iface=<missing> allow_send=false allow_capture=false attempted_open=false opened=false filter_attempted=false filter_configured=false send_attempted=false capture_attempted=false matched=false live_send_evidence=false live_capture_evidence=false live_roundtrip_evidence=false label=native.npcap.send-capture-roundtrip",
    ),
    stdout_record(
      "npcap capture artifact dry-run without interface or allow flag",
      ["npcap-capture-pcap"],
      false,
      "iface=<missing> allow_capture=false attempted_open=false opened=false filter_attempted=false filter_configured=false capture_attempted=false pcap_write_attempted=false artifact_evidence=false live_capture_evidence=false label=native.npcap.capture-pcap-artifact",
    ),
    stdout_record(
      "raw socket dry-run without interface or allow flags",
      ["raw-socket-smoke"],
      false,
      "iface=<missing> allow_send=false allow_capture=false attempted_open=false opened=false send_attempted=false capture_attempted=false matched=false live_send_evidence=false live_capture_evidence=false live_roundtrip_evidence=false label=native.raw-socket.manual-smoke",
    ),
    stdout_record(
      "npcap send smoke",
      ["npcap-send-smoke", "--iface", "npf0", "--allow-send"],
      true,
      "live_send_evidence=true",
    ),
  ]
}

///|
fn native_preflight_file_facts(
  stdout_bytes? : Int = 100,
  stderr_sha256? : String = "stderr-sha",
) -> NativePreflightFileFacts {
  native_preflight_file_facts_with_oracle_reports(
    [valid_pcap_tshark_oracle_report()],
    stdout_bytes~,
    stderr_sha256~,
  )
}

///|
fn native_preflight_file_facts_with_oracle_reports(
  reports : Array[@tshark.PcapTSharkOraclePolicyReport],
  stdout_bytes? : Int = 100,
  stderr_sha256? : String = "stderr-sha",
) -> NativePreflightFileFacts {
  let facts : Array[NativePreflightCommandStreamFact] = []
  add_preflight_stream_facts(
    facts, 1, "udp loopback smoke", stdout_bytes, stderr_sha256,
  )
  add_preflight_stream_facts(
    facts, 2, "npcap interface discovery", stdout_bytes, stderr_sha256,
  )
  add_preflight_stream_facts(
    facts, 3, "npcap send dry-run without interface or allow flag", stdout_bytes,
    stderr_sha256,
  )
  add_preflight_stream_facts(
    facts, 4, "npcap roundtrip dry-run without interface or allow flags", stdout_bytes,
    stderr_sha256,
  )
  add_preflight_stream_facts(
    facts, 5, "npcap capture artifact dry-run without interface or allow flag", stdout_bytes,
    stderr_sha256,
  )
  add_preflight_stream_facts(
    facts, 6, "raw socket dry-run without interface or allow flags", stdout_bytes,
    stderr_sha256,
  )
  add_preflight_stream_facts(
    facts, 7, "pcap artifact checker", stdout_bytes, stderr_sha256,
  )
  add_preflight_stream_facts(
    facts, 8, "pcap tshark checker", stdout_bytes, stderr_sha256,
  )
  { command_stream_facts: facts, pcap_tshark_oracle_reports: reports }
}

///|
fn valid_pcap_tshark_oracle_report() -> @tshark.PcapTSharkOraclePolicyReport {
  pcap_tshark_oracle_report_with_frame_bytes(16)
}

///|
fn failing_pcap_tshark_oracle_report() -> @tshark.PcapTSharkOraclePolicyReport {
  pcap_tshark_oracle_report_with_frame_bytes(18)
}

///|
fn pcap_tshark_oracle_report_with_frame_bytes(
  frame_bytes : Int,
) -> @tshark.PcapTSharkOraclePolicyReport {
  {
    schema: @tshark.pcap_tshark_oracle_policy_schema(),
    pcap_schema: "lockwire.pcap-artifact-policy.v1",
    fields_schema: @tshark.tshark_fields_policy_schema(),
    checker_schema: @tshark.tshark_checker_stdout_policy_schema(),
    pcap_packet_count: 1,
    tshark_frame_count: 1,
    pcap_captured_bytes: 16,
    pcap_original_bytes: 16,
    tshark_total_frame_bytes: frame_bytes,
    pcap_ether_type_matches: 1,
    tshark_ether_type_matches: 1,
    required_ether_type: 0x88b5,
    pcap_policy_failure_count: 0,
    fields_policy_failure_count: 0,
    checker_stdout_policy_failure_count: 0,
    count_alignment_failure_count: 0,
    byte_alignment_failure_count: if frame_bytes == 16 {
      0
    } else {
      1
    },
    ether_type_alignment_failure_count: 0,
    replaces_pcap_file_read: false,
    replaces_tshark_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
fn add_preflight_stream_facts(
  facts : Array[NativePreflightCommandStreamFact],
  index : Int,
  name : String,
  stdout_bytes : Int,
  stderr_sha256 : String,
) -> Unit {
  facts.push(
    preflight_stream_fact(
      index,
      name,
      "stdout",
      "logs/\{index}.stdout.txt",
      stdout_bytes,
      "stdout-sha",
    ),
  )
  facts.push(
    preflight_stream_fact(
      index,
      name,
      "stderr",
      "logs/\{index}.stderr.txt",
      0,
      stderr_sha256,
    ),
  )
}

///|
fn preflight_stream_fact(
  index : Int,
  name : String,
  stream : String,
  path : String,
  bytes : Int,
  sha256 : String,
) -> NativePreflightCommandStreamFact {
  {
    command_index: index,
    command_name: name,
    stream,
    path,
    present: true,
    bytes,
    sha256,
  }
}

///|
fn stdout_record(
  name : String,
  args : Array[String],
  may_open_nic : Bool,
  stdout : String,
) -> NativePreflightStdoutRecord {
  { name, args, may_open_nic, stdout }
}

///|
fn live_evidence_only_requirement() -> NativePreflightStdoutPolicyRequirement {
  {
    require_udp_loopback_smoke: false,
    require_npcap_interface_discovery: false,
    min_npcap_interface_count: 0,
    require_npcap_no_live_dry_runs: false,
    require_raw_socket_interface_discovery: false,
    min_raw_socket_interface_count: 0,
    require_raw_socket_no_live_dry_runs: false,
    require_live_evidence_fields: true,
  }
}

///|
fn stdout_requirement_with_live_fields() -> NativePreflightStdoutPolicyRequirement {
  let base = native_preflight_stdout_default_requirement()
  {
    require_udp_loopback_smoke: base.require_udp_loopback_smoke,
    require_npcap_interface_discovery: base.require_npcap_interface_discovery,
    min_npcap_interface_count: base.min_npcap_interface_count,
    require_npcap_no_live_dry_runs: base.require_npcap_no_live_dry_runs,
    require_raw_socket_interface_discovery: base.require_raw_socket_interface_discovery,
    min_raw_socket_interface_count: base.min_raw_socket_interface_count,
    require_raw_socket_no_live_dry_runs: base.require_raw_socket_no_live_dry_runs,
    require_live_evidence_fields: true,
  }
}
