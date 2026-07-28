///|
/// Provider handoff evidence policy extracted from the PowerShell manifest
/// checker into MoonBit tests.
///
/// This package validates the provider-owned handoff seam. It does not read
/// files, execute shell commands, open NICs, or replace live artifact hashes.

///|
pub fn package_id() -> String {
  "fieldbus_core/provider_handoff_evidence"
}

///|
pub fn provider_handoff_evidence_schema() -> String {
  "fieldbus_core.provider-handoff-evidence-policy.v1"
}

///|
pub fn provider_handoff_manifest_schema() -> String {
  "fieldbus_core.provider-harness-handoff-manifest.v1"
}

///|
pub fn provider_handoff_manifest_digest_fact_policy_schema() -> String {
  "fieldbus_core.provider-harness-handoff-manifest-digest-fact-policy.v1"
}

///|
pub fn provider_handoff_manifest_file_fact_policy_schema() -> String {
  "fieldbus_core.provider-harness-handoff-manifest-file-fact-policy.v1"
}

///|
pub fn provider_harness_live_run_plan_schema() -> String {
  "fieldbus_core.provider-harness-live-run-plan.v1"
}

///|
pub(all) suberror ProviderHandoffManifestPolicyError {
  ParseFailed(String)
  MissingField(String)
  InvalidField(String, String)
} derive(Debug)

///|
pub(all) struct ProviderHandoffEvidenceReport {
  schema : String
  status : String
  provider_harness_boundary : String
  protocol_stack_dependency : String
  provider_count : Int
  handoff_count : Int
  evidence_slot_count : Int
  live_default_open_allowed_count : Int
  lockwire_dependency_count : Int
  live_evidence_present_count : Int
  provider_boundary_failure_count : Int
  blank_capability_count : Int
  blank_binding_count : Int
  blank_evidence_slot_count : Int
  canonical_line_count : Int
  policy_digest : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ProviderHandoffManifestPolicyReport {
  schema : String
  status : String
  provider_harness_boundary : String
  protocol_stack_dependency : String
  provider_count : Int
  provider_array_count : Int
  handoff_count : Int
  handoff_array_count : Int
  evidence_slot_count : Int
  executes_live_io : Bool
  may_open_device_now : Bool
  provider_name_coverage_count : Int
  provider_policy_failure_count : Int
  handoff_policy_failure_count : Int
  parse_error_count : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ProviderHandoffManifestDigestFacts {
  stdout_sha256 : String
  commands_text_sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct ProviderHandoffManifestDigestFactPolicyReport {
  schema : String
  manifest_schema : String
  provider_filter : String
  target : String
  provider_count : Int
  handoff_count : Int
  evidence_slot_count : Int
  digest_source_field_count : Int
  digest_source_shape_failure_count : Int
  digest_source_mismatch_count : Int
  cross_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_manifest_digest_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ProviderHandoffManifestFileFact {
  label : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
} derive(Eq, Debug)

///|
pub(all) struct ProviderHandoffManifestCommandStreamFact {
  stream : String
  path : String
  present : Bool
  bytes : Int
  sha256 : String
  lines : Array[String]
} derive(Eq, Debug)

///|
pub(all) struct ProviderHandoffManifestFileFacts {
  commands_text_fact : ProviderHandoffManifestFileFact
  commands_text_lines : Array[String]
  stdout_fact : ProviderHandoffManifestCommandStreamFact
  stderr_fact : ProviderHandoffManifestCommandStreamFact
  artifact_facts : Array[ProviderHandoffManifestFileFact]
} derive(Eq, Debug)

///|
pub(all) struct ProviderHandoffManifestFileFactPolicyReport {
  schema : String
  manifest_schema : String
  status : String
  command_exit_code : Int
  provider_count : Int
  handoff_count : Int
  artifact_count : Int
  expected_command_stream_fact_count : Int
  command_stream_fact_count : Int
  artifact_fact_count : Int
  commands_text_file_fact_mismatch_count : Int
  commands_text_line_count : Int
  commands_text_line_mismatch_count : Int
  command_stream_fact_mismatch_count : Int
  stdout_line_mismatch_count : Int
  artifact_file_fact_mismatch_count : Int
  parse_error_count : Int
  replaces_file_reading : Bool
  replaces_stdout_file_reading : Bool
  replaces_file_sha256 : Bool
  replaces_manifest_digest_sha256 : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessLiveRunRequest {
  provider : String
  handoff_command : String
  target : String
  interface_name : String
  allow_live_execution : Bool
  confirm_interface_name : String
  artifact_dir : String
} derive(Eq, Debug)

///|
pub(all) struct ProviderHarnessLiveRunPlanReport {
  schema : String
  status : String
  provider : String
  handoff_command : String
  target : String
  interface_name : String
  confirm_interface_name : String
  artifact_dir : String
  provider_selection_count : Int
  handoff_selection_count : Int
  capability : String
  required_binding_id : String
  provider_harness_entry : String
  manual_evidence_slot : String
  target_supported : Bool
  concrete_interface : Bool
  exact_confirmation_required : Bool
  exact_confirmation_matched : Bool
  live_execution_requested : Bool
  live_execution_authorized : Bool
  executes_live_io_now : Bool
  may_open_device_when_run : Bool
  no_live_default : Bool
  provider_harness_boundary_ok : Bool
  protocol_stack_dependency : String
  lockwire_dependency_count : Int
  command_count : Int
  artifact_slot_count : Int
  policy_failure_count : Int
  replaces_shell_execution : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug)

///|
struct ProviderHarnessLiveRunCandidate {
  provider : String
  command : String
  capability : String
  required_binding_id : String
  provider_harness_entry : String
  manual_evidence_slot : String
  live_open_default_allowed : Bool
  lockwire_dependency_present : Bool
} derive(Eq, Debug)

///|
pub(all) struct MultitargetBottomLayerEvidenceReport {
  schema : String
  status : String
  target_count : Int
  windows_target_count : Int
  linux_target_count : Int
  stm32_threadx_target_count : Int
  host_no_live_plan_ready_count : Int
  embedded_blocked_target_count : Int
  live_locked_count : Int
  live_evidence_present_count : Int
  driver_reference_failure_count : Int
  hal_reference_failure_count : Int
  os_reference_failure_count : Int
  reactor_reference_failure_count : Int
  threadx_requirement_count : Int
  threadx_blocked_requirement_count : Int
  threadx_live_evidence_present_count : Int
  threadx_missing_hook_reference_count : Int
  expected_shell_command_log_count : Int
  canonical_line_count : Int
  policy_digest : Int
  replaces_shell_execution : Bool
  replaces_file_sha256 : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn provider_harness_live_run_request(
  provider : String,
  handoff_command : String,
  target : String,
  interface_name : String,
  allow_live_execution : Bool,
  confirm_interface_name : String,
  artifact_dir : String,
) -> ProviderHarnessLiveRunRequest {
  {
    provider,
    handoff_command,
    target,
    interface_name,
    allow_live_execution,
    confirm_interface_name,
    artifact_dir,
  }
}

///|
pub fn provider_harness_live_run_plan_report(
  request : ProviderHarnessLiveRunRequest,
) -> ProviderHarnessLiveRunPlanReport {
  let candidate = provider_harness_live_run_candidate(
    request.provider,
    request.handoff_command,
  )
  let provider_selection_count = if provider_known(request.provider) {
    1
  } else {
    0
  }
  let handoff_selection_count = if candidate is Some(_) { 1 } else { 0 }
  let capability = candidate_capability(candidate)
  let binding = candidate_binding(candidate)
  let entry = candidate_entry(candidate)
  let evidence_slot = candidate_evidence_slot(candidate)
  let target_supported = if candidate is Some(_) {
    target_supported_by_binding(request.target, binding)
  } else {
    false
  }
  let concrete_interface = concrete_live_interface_name(request.interface_name)
  let exact_required = request.allow_live_execution
  let exact_matched = request.allow_live_execution &&
    concrete_interface &&
    request.confirm_interface_name == request.interface_name
  let live_authorized = request.allow_live_execution &&
    handoff_selection_count == 1 &&
    target_supported &&
    concrete_interface &&
    exact_matched &&
    !candidate_live_default_allowed(candidate) &&
    !candidate_lockwire_dependency_present(candidate)
  let boundary_ok = entry.has_prefix("fieldbus_core/")
  let lockwire_dependency_count = bool_count(
    candidate_lockwire_dependency_present(candidate),
  )
  let live_gate_failure_count = if request.allow_live_execution {
    bool_count(!concrete_interface) + bool_count(!exact_matched)
  } else {
    0
  }
  let policy_failure_count = bool_count(provider_selection_count != 1) +
    bool_count(handoff_selection_count != 1) +
    bool_count(!target_supported) +
    bool_count(!boundary_ok) +
    lockwire_dependency_count +
    bool_count(candidate_live_default_allowed(candidate)) +
    live_gate_failure_count
  {
    schema: provider_harness_live_run_plan_schema(),
    status: provider_harness_live_run_status(
      request, handoff_selection_count, target_supported, concrete_interface, exact_matched,
    ),
    provider: request.provider,
    handoff_command: request.handoff_command,
    target: request.target,
    interface_name: request.interface_name,
    confirm_interface_name: request.confirm_interface_name,
    artifact_dir: request.artifact_dir,
    provider_selection_count,
    handoff_selection_count,
    capability,
    required_binding_id: binding,
    provider_harness_entry: entry,
    manual_evidence_slot: evidence_slot,
    target_supported,
    concrete_interface,
    exact_confirmation_required: exact_required,
    exact_confirmation_matched: exact_matched,
    live_execution_requested: request.allow_live_execution,
    live_execution_authorized: live_authorized,
    executes_live_io_now: false,
    may_open_device_when_run: live_authorized,
    no_live_default: !request.allow_live_execution,
    provider_harness_boundary_ok: boundary_ok,
    protocol_stack_dependency: "none",
    lockwire_dependency_count,
    command_count: if candidate is Some(_) {
      2
    } else {
      0
    },
    artifact_slot_count: if evidence_slot != "" {
      1
    } else {
      0
    },
    policy_failure_count,
    replaces_shell_execution: false,
    live_evidence_claim: false,
  }
}

///|
pub fn provider_handoff_evidence_report() -> ProviderHandoffEvidenceReport {
  let moonecat_report = @moonecat.moonecat_live_command_ownership_report()
  let profinet_report = @profinet.profinet_lockwire_io_binding_report()
  let moonecat_handoffs = @moonecat.moonecat_live_command_handoffs()
  let profinet_dcp = @profinet.profinet_dcp_live_command_handoffs()
  let profinet_helper = @profinet.profinet_helper_live_command_handoffs()
  let profinet_rt_pcap = @profinet.profinet_rt_pcap_live_command_handoffs()
  let profinet_root = @profinet.profinet_root_facade_native_handoffs()
  let canonical = provider_handoff_evidence_lines()
  let handoff_count = moonecat_handoffs.length() +
    profinet_dcp.length() +
    profinet_helper.length() +
    profinet_rt_pcap.length() +
    profinet_root.length()
  {
    schema: provider_handoff_evidence_schema(),
    status: "handoff-manifest-ready",
    provider_harness_boundary: "fieldbus_core/*_harness",
    protocol_stack_dependency: "none",
    provider_count: 2,
    handoff_count,
    evidence_slot_count: count_moonecat_handoffs_where(moonecat_handoffs, fn(
      handoff,
    ) {
      handoff.manual_evidence_slot != ""
    }) +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      handoff.manual_evidence_slot != ""
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      handoff.manual_evidence_slot != ""
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      handoff.manual_evidence_slot != ""
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      handoff.manual_evidence_slot != ""
    }),
    live_default_open_allowed_count: moonecat_report.live_default_open_allowed_count +
    profinet_report.live_default_open_allowed_count +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      handoff.live_open_default_allowed
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      handoff.live_open_default_allowed
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      handoff.live_open_default_allowed
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      handoff.live_open_default_allowed
    }),
    lockwire_dependency_count: moonecat_report.lockwire_dependency_in_moonecat_count +
    profinet_report.direct_profinet_import_count +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      handoff.lockwire_dependency_in_profinet
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      handoff.lockwire_dependency_in_profinet
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      handoff.lockwire_dependency_in_profinet
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      handoff.lockwire_dependency_in_profinet
    }),
    live_evidence_present_count: bool_count(
      moonecat_report.live_evidence_present,
    ) +
    bool_count(profinet_report.live_evidence_present),
    provider_boundary_failure_count: count_moonecat_handoffs_where(
      moonecat_handoffs,
      fn(handoff) {
        !handoff.provider_harness_entry.has_prefix("fieldbus_core/")
      },
    ) +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      !handoff.provider_harness_entry.has_prefix("fieldbus_core/")
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      !handoff.provider_harness_entry.has_prefix("fieldbus_core/")
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      !handoff.provider_harness_entry.has_prefix("fieldbus_core/")
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      !handoff.provider_harness_entry.has_prefix("fieldbus_core/")
    }),
    blank_capability_count: count_moonecat_handoffs_where(moonecat_handoffs, fn(
      handoff,
    ) {
      handoff.capability == ""
    }) +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      handoff.capability == ""
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      handoff.capability == ""
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      handoff.capability == ""
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      handoff.capability == ""
    }),
    blank_binding_count: count_moonecat_handoffs_where(moonecat_handoffs, fn(
      handoff,
    ) {
      handoff.required_binding_id == ""
    }) +
    count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
      handoff.required_binding_id == ""
    }) +
    count_profinet_handoffs_where(profinet_helper, fn(handoff) {
      handoff.required_binding_id == ""
    }) +
    count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
      handoff.required_binding_id == ""
    }) +
    count_profinet_handoffs_where(profinet_root, fn(handoff) {
      handoff.required_binding_id == ""
    }),
    blank_evidence_slot_count: handoff_count -
    (
      count_moonecat_handoffs_where(moonecat_handoffs, fn(handoff) {
        handoff.manual_evidence_slot != ""
      }) +
      count_profinet_handoffs_where(profinet_dcp, fn(handoff) {
        handoff.manual_evidence_slot != ""
      }) +
      count_profinet_handoffs_where(profinet_helper, fn(handoff) {
        handoff.manual_evidence_slot != ""
      }) +
      count_profinet_handoffs_where(profinet_rt_pcap, fn(handoff) {
        handoff.manual_evidence_slot != ""
      }) +
      count_profinet_handoffs_where(profinet_root, fn(handoff) {
        handoff.manual_evidence_slot != ""
      })
    ),
    canonical_line_count: canonical.length(),
    policy_digest: stable_lines_digest(canonical),
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn provider_handoff_manifest_policy_report_from_json(
  text : String,
) -> ProviderHandoffManifestPolicyReport {
  provider_handoff_manifest_policy_report_from_json_unchecked(text) catch {
    _ => provider_handoff_manifest_policy_error_report()
  }
}

///|
pub fn provider_handoff_manifest_digest_fact_policy_report_from_json(
  text : String,
  facts : ProviderHandoffManifestDigestFacts,
) -> ProviderHandoffManifestDigestFactPolicyReport {
  provider_handoff_manifest_digest_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => provider_handoff_manifest_digest_fact_policy_error_report()
  }
}

///|
pub fn provider_handoff_manifest_file_fact_policy_report_from_json(
  text : String,
  facts : ProviderHandoffManifestFileFacts,
) -> ProviderHandoffManifestFileFactPolicyReport {
  provider_handoff_manifest_file_fact_policy_report_from_json_unchecked(
    text, facts,
  ) catch {
    _ => provider_handoff_manifest_file_fact_policy_error_report()
  }
}

///|
/// Decode the runner-collected file facts JSON the thin ps1 wrapper writes
/// (commands-text fact + lines, stdout/stderr stream facts, artifact facts)
/// into the structured `ProviderHandoffManifestFileFacts` the file-fact oracle
/// consumes. The ps1 owns file reading and SHA256; this only unmarshals the
/// structured facts. Lenient: a missing or malformed field degrades to an empty
/// fact so the oracle reports a mismatch rather than aborting.
pub fn provider_handoff_manifest_file_facts_from_json(
  text : String,
) -> ProviderHandoffManifestFileFacts {
  provider_handoff_manifest_file_facts_from_json_unchecked(text) catch {
    _ => provider_manifest_file_facts_empty()
  }
}

///|
fn provider_handoff_manifest_file_facts_from_json_unchecked(
  text : String,
) -> ProviderHandoffManifestFileFacts raise ProviderHandoffManifestPolicyError {
  let parsed = @json.parse(text[:]) catch {
    _ => raise ProviderHandoffManifestPolicyError::ParseFailed("file_facts")
  }
  match parsed {
    {
      "commands_text_fact": cmd_json,
      "commands_text_lines": cmd_lines_json,
      "stdout_fact": stdout_json,
      "stderr_fact": stderr_json,
      "artifact_facts": artifact_json,
      ..
    } =>
      {
        commands_text_fact: provider_manifest_file_fact_from_json(
          cmd_json, "commands-text",
        ),
        commands_text_lines: provider_manifest_json_string_array(cmd_lines_json),
        stdout_fact: provider_manifest_command_stream_fact_from_json(
          stdout_json, "stdout",
        ),
        stderr_fact: provider_manifest_command_stream_fact_from_json(
          stderr_json, "stderr",
        ),
        artifact_facts: provider_manifest_artifact_facts_from_json(
          artifact_json,
        ),
      }
    _ => provider_manifest_file_facts_empty()
  }
}

///|
fn provider_manifest_file_fact_from_json(
  json : Json,
  default_label : String,
) -> ProviderHandoffManifestFileFact {
  match json {
    {
      "label": label,
      "path": path,
      "present": present,
      "bytes": bytes,
      "sha256": sha256,
      ..
    } =>
      {
        label: provider_manifest_json_string(label),
        path: provider_manifest_json_string(path),
        present: provider_manifest_json_bool(present),
        bytes: provider_manifest_json_int(bytes),
        sha256: provider_manifest_json_string(sha256),
      }
    _ =>
      { label: default_label, path: "", present: false, bytes: 0, sha256: "" }
  }
}

///|
fn provider_manifest_command_stream_fact_from_json(
  json : Json,
  default_stream : String,
) -> ProviderHandoffManifestCommandStreamFact {
  match json {
    {
      "stream": stream,
      "path": path,
      "present": present,
      "bytes": bytes,
      "sha256": sha256,
      "lines": lines,
      ..
    } =>
      {
        stream: provider_manifest_json_string(stream),
        path: provider_manifest_json_string(path),
        present: provider_manifest_json_bool(present),
        bytes: provider_manifest_json_int(bytes),
        sha256: provider_manifest_json_string(sha256),
        lines: provider_manifest_json_string_array(lines),
      }
    _ =>
      {
        stream: default_stream,
        path: "",
        present: false,
        bytes: 0,
        sha256: "",
        lines: [],
      }
  }
}

///|
fn provider_manifest_artifact_facts_from_json(
  json : Json,
) -> Array[ProviderHandoffManifestFileFact] {
  match json {
    Array(items) => {
      let facts : Array[ProviderHandoffManifestFileFact] = []
      for item in items {
        facts.push(provider_manifest_file_fact_from_json(item, ""))
      }
      facts
    }
    _ => []
  }
}

///|
fn provider_manifest_file_facts_empty() -> ProviderHandoffManifestFileFacts {
  {
    commands_text_fact: {
      label: "commands-text",
      path: "",
      present: false,
      bytes: 0,
      sha256: "",
    },
    commands_text_lines: [],
    stdout_fact: {
      stream: "stdout",
      path: "",
      present: false,
      bytes: 0,
      sha256: "",
      lines: [],
    },
    stderr_fact: {
      stream: "stderr",
      path: "",
      present: false,
      bytes: 0,
      sha256: "",
      lines: [],
    },
    artifact_facts: [],
  }
}

///|
fn provider_manifest_json_string(json : Json) -> String {
  @json.from_json(json) catch {
    _ => ""
  }
}

///|
fn provider_manifest_json_int(json : Json) -> Int {
  @json.from_json(json) catch {
    _ => 0
  }
}

///|
fn provider_manifest_json_bool(json : Json) -> Bool {
  match json {
    True => true
    False => false
    _ => @json.from_json(json) catch { _ => false }
  }
}

///|
fn provider_manifest_json_string_array(json : Json) -> Array[String] {
  match json {
    Array(items) => {
      let values : Array[String] = []
      for item in items {
        values.push(provider_manifest_json_string(item))
      }
      values
    }
    _ => []
  }
}

///|
fn provider_handoff_manifest_policy_report_from_json_unchecked(
  text : String,
) -> ProviderHandoffManifestPolicyReport raise ProviderHandoffManifestPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise ProviderHandoffManifestPolicyError::ParseFailed(err.to_string())
  }
  let providers = json_required_array(parsed, "providers")
  let handoffs = json_required_array(parsed, "handoffs")
  {
    schema: json_required_string(parsed, "schema"),
    status: json_required_string(parsed, "status"),
    provider_harness_boundary: json_required_string(
      parsed, "provider_harness_boundary",
    ),
    protocol_stack_dependency: json_required_string(
      parsed, "protocol_stack_dependency",
    ),
    provider_count: json_required_int(parsed, "provider_count"),
    provider_array_count: providers.length(),
    handoff_count: json_required_int(parsed, "handoff_count"),
    handoff_array_count: handoffs.length(),
    evidence_slot_count: json_required_int(parsed, "evidence_slot_count"),
    executes_live_io: json_required_bool(parsed, "executes_live_io"),
    may_open_device_now: json_required_bool(parsed, "may_open_device_now"),
    provider_name_coverage_count: count_provider_manifest_name_coverage(
      providers,
    ),
    provider_policy_failure_count: count_provider_manifest_policy_failures(
      providers,
    ),
    handoff_policy_failure_count: count_handoff_manifest_policy_failures(
      handoffs,
    ),
    parse_error_count: 0,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
fn provider_handoff_manifest_digest_fact_policy_report_from_json_unchecked(
  text : String,
  facts : ProviderHandoffManifestDigestFacts,
) -> ProviderHandoffManifestDigestFactPolicyReport raise ProviderHandoffManifestPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise ProviderHandoffManifestPolicyError::ParseFailed(err.to_string())
  }
  let command = json_required_object(parsed, "command")
  let source = json_required_object(parsed, "digest_source")
  let providers = json_required_array(parsed, "providers")
  let handoffs = json_required_array(parsed, "handoffs")
  {
    schema: provider_handoff_manifest_digest_fact_policy_schema(),
    manifest_schema: json_required_string(parsed, "schema"),
    provider_filter: json_required_string(parsed, "provider_filter"),
    target: json_required_string(parsed, "target"),
    provider_count: json_required_int(parsed, "provider_count"),
    handoff_count: json_required_int(parsed, "handoff_count"),
    evidence_slot_count: json_required_int(parsed, "evidence_slot_count"),
    digest_source_field_count: provider_handoff_manifest_digest_source_field_count(
      source,
    ),
    digest_source_shape_failure_count: count_provider_handoff_manifest_digest_source_shape_failures(
      parsed, command, providers, handoffs, source,
    ),
    digest_source_mismatch_count: bool_count(
      provider_handoff_manifest_actual_digest_source(source) !=
      provider_handoff_manifest_expected_digest_source(
        parsed, command, providers, handoffs,
      ),
    ),
    cross_file_fact_mismatch_count: count_provider_handoff_manifest_cross_file_fact_mismatches(
      parsed, command, facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_manifest_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
fn provider_handoff_manifest_file_fact_policy_report_from_json_unchecked(
  text : String,
  facts : ProviderHandoffManifestFileFacts,
) -> ProviderHandoffManifestFileFactPolicyReport raise ProviderHandoffManifestPolicyError {
  let parsed = @json.parse(text[:]) catch {
    err =>
      raise ProviderHandoffManifestPolicyError::ParseFailed(err.to_string())
  }
  let command = json_required_object(parsed, "command")
  let providers = json_required_array(parsed, "providers")
  let handoffs = json_required_array(parsed, "handoffs")
  let artifacts = json_required_array(parsed, "artifacts")
  {
    schema: provider_handoff_manifest_file_fact_policy_schema(),
    manifest_schema: json_required_string(parsed, "schema"),
    status: json_required_string(parsed, "status"),
    command_exit_code: json_int_or_default(command, "exit_code", -1),
    provider_count: providers.length(),
    handoff_count: handoffs.length(),
    artifact_count: artifacts.length(),
    expected_command_stream_fact_count: 2,
    command_stream_fact_count: 2,
    artifact_fact_count: facts.artifact_facts.length(),
    commands_text_file_fact_mismatch_count: count_provider_manifest_commands_text_file_fact_mismatches(
      parsed,
      facts.commands_text_fact,
    ),
    commands_text_line_count: facts.commands_text_lines.length(),
    commands_text_line_mismatch_count: count_provider_manifest_commands_text_line_mismatches(
      parsed,
      command,
      facts.commands_text_lines,
    ),
    command_stream_fact_mismatch_count: count_provider_manifest_command_stream_fact_mismatches(
      command, facts,
    ),
    stdout_line_mismatch_count: count_provider_manifest_stdout_line_mismatches(
      providers,
      handoffs,
      facts.stdout_fact.lines,
    ),
    artifact_file_fact_mismatch_count: count_provider_manifest_artifact_file_fact_mismatches(
      artifacts,
      facts.artifact_facts,
    ),
    parse_error_count: 0,
    replaces_file_reading: false,
    replaces_stdout_file_reading: false,
    replaces_file_sha256: false,
    replaces_manifest_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn provider_handoff_manifest_policy_error_report() -> ProviderHandoffManifestPolicyReport {
  {
    schema: "",
    status: "",
    provider_harness_boundary: "",
    protocol_stack_dependency: "",
    provider_count: 0,
    provider_array_count: 0,
    handoff_count: 0,
    handoff_array_count: 0,
    evidence_slot_count: 0,
    executes_live_io: false,
    may_open_device_now: false,
    provider_name_coverage_count: 0,
    provider_policy_failure_count: 0,
    handoff_policy_failure_count: 0,
    parse_error_count: 1,
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn provider_handoff_manifest_digest_fact_policy_error_report() -> ProviderHandoffManifestDigestFactPolicyReport {
  {
    schema: provider_handoff_manifest_digest_fact_policy_schema(),
    manifest_schema: "",
    provider_filter: "",
    target: "",
    provider_count: 0,
    handoff_count: 0,
    evidence_slot_count: 0,
    digest_source_field_count: 0,
    digest_source_shape_failure_count: 0,
    digest_source_mismatch_count: 0,
    cross_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_manifest_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn provider_handoff_manifest_file_fact_policy_error_report() -> ProviderHandoffManifestFileFactPolicyReport {
  {
    schema: provider_handoff_manifest_file_fact_policy_schema(),
    manifest_schema: "",
    status: "",
    command_exit_code: -1,
    provider_count: 0,
    handoff_count: 0,
    artifact_count: 0,
    expected_command_stream_fact_count: 0,
    command_stream_fact_count: 0,
    artifact_fact_count: 0,
    commands_text_file_fact_mismatch_count: 0,
    commands_text_line_count: 0,
    commands_text_line_mismatch_count: 0,
    command_stream_fact_mismatch_count: 0,
    stdout_line_mismatch_count: 0,
    artifact_file_fact_mismatch_count: 0,
    parse_error_count: 1,
    replaces_file_reading: false,
    replaces_stdout_file_reading: false,
    replaces_file_sha256: false,
    replaces_manifest_digest_sha256: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn multitarget_bottom_layer_evidence_report(
  seed? : Int = 757,
) -> MultitargetBottomLayerEvidenceReport {
  let readiness = @driver.link_readiness_matrix_report(seed~)
  let targets = @driver.link_readiness_targets()
  let threadx = @hal.threadx_evidence_plan_report()
  let canonical = multitarget_bottom_layer_evidence_lines(seed~)
  {
    schema: "lockwire.multitarget-link-evidence-policy.v1",
    status: "handoff-suite-ready",
    target_count: readiness.target_count,
    windows_target_count: readiness.windows_target_count,
    linux_target_count: readiness.linux_target_count,
    stm32_threadx_target_count: readiness.stm32_threadx_target_count,
    host_no_live_plan_ready_count: count_readiness_targets_where(targets, fn(
      target,
    ) {
      !target.is_embedded() && target.no_live_plan_ready
    }),
    embedded_blocked_target_count: count_readiness_targets_where(targets, fn(
      target,
    ) {
      target.is_embedded() &&
      target.requires_threadx &&
      target.requires_bsp &&
      target.requires_hardware &&
      target.live_validation_locked &&
      !target.no_live_plan_ready &&
      !target.live_evidence_present
    }),
    live_locked_count: readiness.live_locked_count,
    live_evidence_present_count: bool_count(readiness.live_evidence_present),
    driver_reference_failure_count: readiness.driver_reference_failure_count,
    hal_reference_failure_count: readiness.hal_reference_failure_count,
    os_reference_failure_count: readiness.os_reference_failure_count,
    reactor_reference_failure_count: readiness.reactor_reference_failure_count,
    threadx_requirement_count: threadx.requirement_count,
    threadx_blocked_requirement_count: threadx.blocked_count,
    threadx_live_evidence_present_count: threadx.live_evidence_present_count,
    threadx_missing_hook_reference_count: threadx.missing_hook_reference_count,
    expected_shell_command_log_count: 8,
    canonical_line_count: canonical.length(),
    policy_digest: stable_lines_digest(canonical),
    replaces_shell_execution: false,
    replaces_file_sha256: false,
    live_io_evidence: false,
  }
}

///|
pub fn ProviderHandoffEvidenceReport::passes(
  self : ProviderHandoffEvidenceReport,
) -> Bool {
  self.schema == provider_handoff_evidence_schema() &&
  self.status == "handoff-manifest-ready" &&
  self.provider_harness_boundary == "fieldbus_core/*_harness" &&
  self.protocol_stack_dependency == "none" &&
  self.provider_count == 2 &&
  self.handoff_count == 42 &&
  self.evidence_slot_count == self.handoff_count &&
  self.live_default_open_allowed_count == 0 &&
  self.lockwire_dependency_count == 0 &&
  self.live_evidence_present_count == 0 &&
  self.provider_boundary_failure_count == 0 &&
  self.blank_capability_count == 0 &&
  self.blank_binding_count == 0 &&
  self.blank_evidence_slot_count == 0 &&
  self.canonical_line_count == self.provider_count + self.handoff_count &&
  self.policy_digest > 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn ProviderHandoffManifestPolicyReport::passes(
  self : ProviderHandoffManifestPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == provider_handoff_manifest_schema() &&
  self.status == "handoff-manifest-ready" &&
  self.provider_harness_boundary == "fieldbus_core/*_harness" &&
  self.protocol_stack_dependency == "none" &&
  self.provider_count == self.provider_array_count &&
  self.handoff_count == self.handoff_array_count &&
  self.evidence_slot_count == self.handoff_count &&
  !self.executes_live_io &&
  !self.may_open_device_now &&
  self.provider_name_coverage_count == 2 &&
  self.provider_policy_failure_count == 0 &&
  self.handoff_policy_failure_count == 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn ProviderHandoffManifestDigestFactPolicyReport::passes(
  self : ProviderHandoffManifestDigestFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == provider_handoff_manifest_digest_fact_policy_schema() &&
  self.manifest_schema == provider_handoff_manifest_schema() &&
  self.provider_filter != "" &&
  self.target != "" &&
  self.provider_count >= 1 &&
  self.handoff_count >= 1 &&
  self.evidence_slot_count == self.handoff_count &&
  self.digest_source_field_count == 10 &&
  self.digest_source_shape_failure_count == 0 &&
  self.digest_source_mismatch_count == 0 &&
  self.cross_file_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_manifest_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn ProviderHandoffManifestFileFactPolicyReport::passes(
  self : ProviderHandoffManifestFileFactPolicyReport,
) -> Bool {
  self.parse_error_count == 0 &&
  self.schema == provider_handoff_manifest_file_fact_policy_schema() &&
  self.manifest_schema == provider_handoff_manifest_schema() &&
  self.status == "handoff-manifest-ready" &&
  self.command_exit_code == 0 &&
  self.provider_count >= 1 &&
  self.handoff_count >= 1 &&
  self.artifact_count == 3 &&
  self.command_stream_fact_count == self.expected_command_stream_fact_count &&
  self.artifact_fact_count == self.artifact_count &&
  self.commands_text_file_fact_mismatch_count == 0 &&
  self.commands_text_line_count == 1 &&
  self.commands_text_line_mismatch_count == 0 &&
  self.command_stream_fact_mismatch_count == 0 &&
  self.stdout_line_mismatch_count == 0 &&
  self.artifact_file_fact_mismatch_count == 0 &&
  !self.replaces_file_reading &&
  !self.replaces_stdout_file_reading &&
  !self.replaces_file_sha256 &&
  !self.replaces_manifest_digest_sha256 &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
pub fn ProviderHarnessLiveRunPlanReport::passes(
  self : ProviderHarnessLiveRunPlanReport,
) -> Bool {
  self.schema == provider_harness_live_run_plan_schema() &&
  (self.status == "dry-run-plan-ready" || self.status == "live-run-authorized") &&
  self.provider_selection_count == 1 &&
  self.handoff_selection_count == 1 &&
  self.target_supported &&
  self.provider_harness_boundary_ok &&
  self.protocol_stack_dependency == "none" &&
  self.lockwire_dependency_count == 0 &&
  self.command_count == 2 &&
  self.artifact_slot_count == 1 &&
  self.policy_failure_count == 0 &&
  !self.executes_live_io_now &&
  !self.replaces_shell_execution &&
  !self.live_evidence_claim &&
  (
    (
      !self.live_execution_requested &&
      self.no_live_default &&
      !self.live_execution_authorized &&
      !self.may_open_device_when_run
    ) ||
    (
      self.live_execution_requested &&
      !self.no_live_default &&
      self.concrete_interface &&
      self.exact_confirmation_required &&
      self.exact_confirmation_matched &&
      self.live_execution_authorized &&
      self.may_open_device_when_run
    )
  )
}

///|
pub fn MultitargetBottomLayerEvidenceReport::passes(
  self : MultitargetBottomLayerEvidenceReport,
) -> Bool {
  self.schema == "lockwire.multitarget-link-evidence-policy.v1" &&
  self.status == "handoff-suite-ready" &&
  self.target_count == 3 &&
  self.windows_target_count == 1 &&
  self.linux_target_count == 1 &&
  self.stm32_threadx_target_count == 1 &&
  self.host_no_live_plan_ready_count == 2 &&
  self.embedded_blocked_target_count == 1 &&
  self.live_locked_count == self.target_count &&
  self.live_evidence_present_count == 0 &&
  self.driver_reference_failure_count == 0 &&
  self.hal_reference_failure_count == 0 &&
  self.os_reference_failure_count == 0 &&
  self.reactor_reference_failure_count == 0 &&
  self.threadx_requirement_count == 10 &&
  self.threadx_blocked_requirement_count == self.threadx_requirement_count &&
  self.threadx_live_evidence_present_count == 0 &&
  self.threadx_missing_hook_reference_count == 0 &&
  self.expected_shell_command_log_count == 8 &&
  self.canonical_line_count == self.target_count + 1 &&
  self.policy_digest > 0 &&
  !self.replaces_shell_execution &&
  !self.replaces_file_sha256 &&
  !self.live_io_evidence
}

///|
pub fn provider_handoff_evidence_lines() -> Array[String] {
  let lines : Array[String] = []
  append_moonecat_lines(lines)
  append_profinet_lines(lines)
  lines
}

///|
pub fn provider_harness_live_run_plan_lines(
  report : ProviderHarnessLiveRunPlanReport,
) -> Array[String] {
  let lines : Array[String] = []
  lines.push(
    "schema=\{report.schema} status=\{report.status} provider=\{report.provider} handoff=\{report.handoff_command} target=\{report.target}",
  )
  lines.push(
    "entry=\{report.provider_harness_entry} capability=\{report.capability} binding=\{report.required_binding_id}",
  )
  lines.push(
    "execution live_requested=\{bool_text(report.live_execution_requested)} live_authorized=\{bool_text(report.live_execution_authorized)} executes_live_io_now=\{bool_text(report.executes_live_io_now)} may_open_device_when_run=\{bool_text(report.may_open_device_when_run)} exact_confirmation_required=\{bool_text(report.exact_confirmation_required)} exact_confirmation_matched=\{bool_text(report.exact_confirmation_matched)}",
  )
  lines.push(
    "boundary protocol_stack_dependency=\{report.protocol_stack_dependency} provider_harness_boundary_ok=\{bool_text(report.provider_harness_boundary_ok)} lockwire_dependency_count=\{report.lockwire_dependency_count} live_evidence_claim=\{bool_text(report.live_evidence_claim)}",
  )
  lines.push(
    "artifacts manual_evidence_slot=\{report.manual_evidence_slot} artifact_dir=\{report.artifact_dir} command_count=\{report.command_count} artifact_slot_count=\{report.artifact_slot_count}",
  )
  if report.policy_failure_count != 0 {
    lines.push(
      "policy failure_count=\{report.policy_failure_count} provider_selection_count=\{report.provider_selection_count} handoff_selection_count=\{report.handoff_selection_count} target_supported=\{bool_text(report.target_supported)} concrete_interface=\{bool_text(report.concrete_interface)}",
    )
  }
  lines
}

///|
pub fn multitarget_bottom_layer_evidence_lines(
  seed? : Int = 757,
) -> Array[String] {
  let lines : Array[String] = []
  let readiness = @driver.link_readiness_matrix_report(seed~)
  for target in @driver.link_readiness_targets() {
    lines.push(
      "target=\{target.kind.label()} id=\{target.id} host_os=\{target.host_os} raw=\{bool_text(target.supports_raw_frame)} udp=\{bool_text(target.supports_udp)} pcap=\{bool_text(target.supports_pcap_artifact)} frame_pool=\{bool_text(target.supports_frame_pool)} live_locked=\{bool_text(target.live_validation_locked)} no_live_plan_ready=\{bool_text(target.no_live_plan_ready)} live_evidence_present=\{bool_text(target.live_evidence_present)}",
    )
  }
  let threadx = @hal.threadx_evidence_plan_report()
  lines.push(
    "threadx requirements=\{threadx.requirement_count} blocked=\{threadx.blocked_count} live_evidence_present=\{threadx.live_evidence_present_count} missing_hook_reference=\{threadx.missing_hook_reference_count} readiness_digest=\{readiness.digest.state_digest}",
  )
  lines
}

///|
pub fn stable_lines_digest(lines : ArrayView[String]) -> Int {
  let mut digest = 17L
  let modulus = 2_147_483_647L
  for line in lines {
    let bytes = @utf8.encode(line)
    for byte in bytes {
      digest = (digest * 31L + Int64::from_int(byte.to_int())) % modulus
    }
    digest = (digest * 31L + 10L) % modulus
  }
  digest.to_int()
}

///|
fn count_readiness_targets_where(
  targets : ArrayView[@driver.LinkReadinessTarget],
  predicate : (@driver.LinkReadinessTarget) -> Bool,
) -> Int {
  let mut count = 0
  for target in targets {
    if predicate(target) {
      count += 1
    }
  }
  count
}

///|
fn count_provider_manifest_name_coverage(providers : ArrayView[Json]) -> Int {
  let mut moonecat = false
  let mut profinet = false
  for provider in providers {
    let name = json_string_or_empty(provider, "provider")
    if name == "moonecat" {
      moonecat = true
    } else if name == "profinet" {
      profinet = true
    }
  }
  bool_count(moonecat) + bool_count(profinet)
}

///|
fn count_provider_manifest_policy_failures(providers : ArrayView[Json]) -> Int {
  let mut count = 0
  for provider in providers {
    let live_default = json_int_or_default(
      provider, "live_default_open_allowed_count", -1,
    )
    let lockwire_dependency = json_int_or_default(
      provider, "lockwire_dependency_count", -1,
    )
    let live_evidence = json_bool_or_default(
      provider, "live_evidence_present", true,
    )
    if live_default != 0 || lockwire_dependency != 0 || live_evidence {
      count += 1
    }
  }
  count
}

///|
fn count_handoff_manifest_policy_failures(handoffs : ArrayView[Json]) -> Int {
  let mut count = 0
  for handoff in handoffs {
    let provider = json_string_or_empty(handoff, "provider")
    let command = json_string_or_empty(handoff, "command")
    let capability = json_string_or_empty(handoff, "capability")
    let binding = json_string_or_empty(handoff, "required_binding_id")
    let evidence = json_string_or_empty(handoff, "manual_evidence_slot")
    let entry = json_string_or_empty(handoff, "provider_harness_entry")
    if (provider != "moonecat" && provider != "profinet") ||
      command == "" ||
      capability == "" ||
      binding == "" ||
      evidence == "" ||
      !entry.has_prefix("fieldbus_core/") {
      count += 1
    }
  }
  count
}

///|
fn provider_handoff_manifest_expected_digest_source(
  manifest : Json,
  command : Json,
  providers : ArrayView[Json],
  handoffs : ArrayView[Json],
) -> String {
  "{" +
  "\"schema\":\{json_compact_string(provider_handoff_manifest_schema())}," +
  "\"provider_filter\":\{json_compact_string(json_string_or_empty(manifest, "provider_filter"))}," +
  "\"target\":\{json_compact_string(json_string_or_empty(manifest, "target"))}," +
  "\"provider_count\":\{json_int_or_default(manifest, "provider_count", -1)}," +
  "\"handoff_count\":\{json_int_or_default(manifest, "handoff_count", -1)}," +
  "\"evidence_slot_count\":\{json_int_or_default(manifest, "evidence_slot_count", -1)}," +
  "\"stdout_sha256\":\{json_compact_string(json_string_or_empty(command, "stdout_sha256"))}," +
  "\"commands_text_sha256\":\{json_compact_string(json_string_or_empty(manifest, "commands_text_sha256"))}," +
  "\"provider_lines\":\{json_compact_string_array(provider_manifest_summary_lines(providers))}," +
  "\"handoff_lines\":\{json_compact_string_array(provider_manifest_handoff_lines(handoffs))}" +
  "}"
}

///|
fn provider_handoff_manifest_actual_digest_source(source : Json) -> String {
  "{" +
  "\"schema\":\{json_compact_string(json_string_or_empty(source, "schema"))}," +
  "\"provider_filter\":\{json_compact_string(json_string_or_empty(source, "provider_filter"))}," +
  "\"target\":\{json_compact_string(json_string_or_empty(source, "target"))}," +
  "\"provider_count\":\{json_int_or_default(source, "provider_count", -1)}," +
  "\"handoff_count\":\{json_int_or_default(source, "handoff_count", -1)}," +
  "\"evidence_slot_count\":\{json_int_or_default(source, "evidence_slot_count", -1)}," +
  "\"stdout_sha256\":\{json_compact_string(json_string_or_empty(source, "stdout_sha256"))}," +
  "\"commands_text_sha256\":\{json_compact_string(json_string_or_empty(source, "commands_text_sha256"))}," +
  "\"provider_lines\":\{json_compact_string_array(json_string_array_or_empty(source, "provider_lines"))}," +
  "\"handoff_lines\":\{json_compact_string_array(json_string_array_or_empty(source, "handoff_lines"))}" +
  "}"
}

///|
fn provider_handoff_manifest_digest_source_field_count(source : Json) -> Int {
  let mut count = 0
  for
    field in [
      "schema", "provider_filter", "target", "stdout_sha256", "commands_text_sha256",
    ] {
    if json_string_or_empty(source, field) != "" {
      count += 1
    }
  }
  for field in ["provider_count", "handoff_count", "evidence_slot_count"] {
    if json_int_or_default(source, field, -1) >= 0 {
      count += 1
    }
  }
  if json_array_length_or_default(source, "provider_lines", -1) >= 0 {
    count += 1
  }
  if json_array_length_or_default(source, "handoff_lines", -1) >= 0 {
    count += 1
  }
  count
}

///|
fn count_provider_handoff_manifest_digest_source_shape_failures(
  manifest : Json,
  command : Json,
  providers : ArrayView[Json],
  handoffs : ArrayView[Json],
  source : Json,
) -> Int {
  let mut count = 0
  if json_string_or_empty(manifest, "schema") !=
    provider_handoff_manifest_schema() {
    count += 1
  }
  if json_string_or_empty(manifest, "provider_filter") == "" ||
    json_string_or_empty(manifest, "target") == "" ||
    json_string_or_empty(manifest, "commands_text_sha256") == "" ||
    json_string_or_empty(command, "stdout_sha256") == "" ||
    json_string_or_empty(manifest, "manifest_digest") == "" {
    count += 1
  }
  if json_int_or_default(manifest, "provider_count", -1) != providers.length() ||
    json_int_or_default(manifest, "handoff_count", -1) != handoffs.length() ||
    json_int_or_default(manifest, "evidence_slot_count", -1) !=
    handoffs.length() {
    count += 1
  }
  if provider_manifest_summary_lines(providers).any(fn(line) { line == "" }) ||
    provider_manifest_handoff_lines(handoffs).any(fn(line) { line == "" }) {
    count += 1
  }
  if provider_handoff_manifest_digest_source_field_count(source) != 10 {
    count += 1
  }
  count
}

///|
fn count_provider_handoff_manifest_cross_file_fact_mismatches(
  manifest : Json,
  command : Json,
  facts : ProviderHandoffManifestDigestFacts,
) -> Int {
  let mut count = 0
  count += bool_count(
    facts.stdout_sha256 == "" ||
    facts.stdout_sha256 != json_string_or_empty(command, "stdout_sha256"),
  )
  count += bool_count(
    facts.commands_text_sha256 == "" ||
    facts.commands_text_sha256 !=
    json_string_or_empty(manifest, "commands_text_sha256"),
  )
  count
}

///|
fn count_provider_manifest_commands_text_file_fact_mismatches(
  manifest : Json,
  fact : ProviderHandoffManifestFileFact,
) -> Int {
  let mut count = 0
  if fact.label != "commands-text" {
    count += 1
  }
  if fact.path == "" ||
    fact.path != json_string_or_empty(manifest, "commands_text_path") {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes <= 0 {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(manifest, "commands_text_sha256") {
    count += 1
  }
  count
}

///|
fn count_provider_manifest_commands_text_line_mismatches(
  manifest : Json,
  command : Json,
  lines : ArrayView[String],
) -> Int {
  let mut count = 0
  let expected = expected_provider_manifest_command_line(manifest)
  if lines.length() != 1 {
    count += 1
  }
  if expected == "" {
    count += 1
  }
  if json_string_or_empty(command, "command_text") != expected {
    count += 1
  }
  if lines.length() > 0 && lines[0] != expected {
    count += 1
  }
  count
}

///|
fn expected_provider_manifest_command_line(manifest : Json) -> String {
  let target = json_string_or_empty(manifest, "target")
  let provider = json_string_or_empty(manifest, "provider_filter")
  if target == "" || provider == "" {
    ""
  } else {
    "moon run fieldbus_core/cmd/main --target \{target} -- harness-handoffs --provider \{provider}"
  }
}

///|
fn count_provider_manifest_command_stream_fact_mismatches(
  command : Json,
  facts : ProviderHandoffManifestFileFacts,
) -> Int {
  count_provider_manifest_command_stream_fact_mismatch(
    command,
    facts.stdout_fact,
    "stdout",
  ) +
  count_provider_manifest_command_stream_fact_mismatch(
    command,
    facts.stderr_fact,
    "stderr",
  )
}

///|
fn count_provider_manifest_command_stream_fact_mismatch(
  command : Json,
  fact : ProviderHandoffManifestCommandStreamFact,
  stream : String,
) -> Int {
  let path_field = if stream == "stdout" {
    "stdout_path"
  } else {
    "stderr_path"
  }
  let bytes_field = if stream == "stdout" {
    "stdout_bytes"
  } else {
    "stderr_bytes"
  }
  let sha_field = if stream == "stdout" {
    "stdout_sha256"
  } else {
    "stderr_sha256"
  }
  let mut count = 0
  if fact.stream != stream {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(command, path_field) {
    count += 1
  }
  if !fact.present {
    count += 1
  }
  if fact.bytes != json_int_or_default(command, bytes_field, -1) {
    count += 1
  }
  if fact.sha256 == "" ||
    fact.sha256 != json_string_or_empty(command, sha_field) {
    count += 1
  }
  count
}

///|
fn count_provider_manifest_stdout_line_mismatches(
  providers : ArrayView[Json],
  handoffs : ArrayView[Json],
  stdout_lines : ArrayView[String],
) -> Int {
  let mut count = 0
  for provider in providers {
    if !string_lines_contain(
        stdout_lines,
        json_string_or_empty(provider, "summary_line"),
      ) {
      count += 1
    }
  }
  for handoff in handoffs {
    if !string_lines_contain(
        stdout_lines,
        json_string_or_empty(handoff, "line"),
      ) {
      count += 1
    }
  }
  count
}

///|
fn count_provider_manifest_artifact_file_fact_mismatches(
  artifacts : ArrayView[Json],
  facts : ArrayView[ProviderHandoffManifestFileFact],
) -> Int {
  let mut count = 0
  for artifact in artifacts {
    let label = json_string_or_empty(artifact, "label")
    if count_provider_manifest_artifact_fact(facts, label) != 1 {
      count += 1
    } else {
      match provider_manifest_artifact_fact_by_label(facts, label) {
        Some(fact) =>
          count += count_provider_manifest_artifact_file_fact_mismatch(
            artifact, fact,
          )
        None => count += 1
      }
    }
  }
  for fact in facts {
    if count_provider_manifest_artifact_label(artifacts, fact.label) != 1 {
      count += 1
    }
  }
  count
}

///|
fn count_provider_manifest_artifact_file_fact_mismatch(
  artifact : Json,
  fact : ProviderHandoffManifestFileFact,
) -> Int {
  let present = json_bool_or_default(artifact, "present", false)
  let mut count = 0
  if fact.label != json_string_or_empty(artifact, "label") {
    count += 1
  }
  if fact.path == "" || fact.path != json_string_or_empty(artifact, "path") {
    count += 1
  }
  if !present || fact.present != present {
    count += 1
  }
  if present {
    if fact.bytes != json_int_or_default(artifact, "bytes", -1) {
      count += 1
    }
    if fact.sha256 == "" ||
      fact.sha256 != json_string_or_empty(artifact, "sha256") {
      count += 1
    }
  } else if fact.bytes != 0 || fact.sha256 != "" {
    count += 1
  }
  count
}

///|
fn count_provider_manifest_artifact_fact(
  facts : ArrayView[ProviderHandoffManifestFileFact],
  label : String,
) -> Int {
  let mut count = 0
  for fact in facts {
    if fact.label == label {
      count += 1
    }
  }
  count
}

///|
fn count_provider_manifest_artifact_label(
  artifacts : ArrayView[Json],
  label : String,
) -> Int {
  let mut count = 0
  for artifact in artifacts {
    if json_string_or_empty(artifact, "label") == label {
      count += 1
    }
  }
  count
}

///|
fn provider_manifest_artifact_fact_by_label(
  facts : ArrayView[ProviderHandoffManifestFileFact],
  label : String,
) -> ProviderHandoffManifestFileFact? {
  for fact in facts {
    if fact.label == label {
      return Some(fact)
    }
  }
  None
}

///|
fn provider_harness_live_run_status(
  request : ProviderHarnessLiveRunRequest,
  handoff_selection_count : Int,
  target_supported : Bool,
  concrete_interface : Bool,
  exact_matched : Bool,
) -> String {
  if !provider_known(request.provider) || handoff_selection_count != 1 {
    "blocked-provider-handoff"
  } else if !target_supported {
    "blocked-target"
  } else if !request.allow_live_execution {
    "dry-run-plan-ready"
  } else if !concrete_interface {
    "blocked-live-interface"
  } else if !exact_matched {
    "blocked-live-confirmation"
  } else {
    "live-run-authorized"
  }
}

///|
fn provider_harness_live_run_candidate(
  provider : String,
  command : String,
) -> ProviderHarnessLiveRunCandidate? {
  if provider == "moonecat" {
    for handoff in @moonecat.moonecat_live_command_handoffs() {
      if handoff.command == command {
        return Some({
          provider,
          command,
          capability: handoff.capability,
          required_binding_id: handoff.required_binding_id,
          provider_harness_entry: handoff.provider_harness_entry,
          manual_evidence_slot: handoff.manual_evidence_slot,
          live_open_default_allowed: handoff.live_open_default_allowed,
          lockwire_dependency_present: handoff.lockwire_dependency_in_moonecat,
        })
      }
    }
  }
  if provider == "profinet" {
    match profinet_handoff_candidate(command) {
      Some(handoff) =>
        return Some({
          provider,
          command,
          capability: handoff.capability,
          required_binding_id: handoff.required_binding_id,
          provider_harness_entry: handoff.provider_harness_entry,
          manual_evidence_slot: handoff.manual_evidence_slot,
          live_open_default_allowed: handoff.live_open_default_allowed,
          lockwire_dependency_present: handoff.lockwire_dependency_in_profinet,
        })
      None => ()
    }
  }
  None
}

///|
fn profinet_handoff_candidate(
  command : String,
) -> @profinet.ProfinetLiveCommandHandoff? {
  match
    profinet_handoff_candidate_in(
      command,
      @profinet.profinet_dcp_live_command_handoffs(),
    ) {
    Some(handoff) => return Some(handoff)
    None => ()
  }
  match
    profinet_handoff_candidate_in(
      command,
      @profinet.profinet_helper_live_command_handoffs(),
    ) {
    Some(handoff) => return Some(handoff)
    None => ()
  }
  match
    profinet_handoff_candidate_in(
      command,
      @profinet.profinet_rt_pcap_live_command_handoffs(),
    ) {
    Some(handoff) => return Some(handoff)
    None => ()
  }
  profinet_handoff_candidate_in(
    command,
    @profinet.profinet_root_facade_native_handoffs(),
  )
}

///|
fn profinet_handoff_candidate_in(
  command : String,
  handoffs : ArrayView[@profinet.ProfinetLiveCommandHandoff],
) -> @profinet.ProfinetLiveCommandHandoff? {
  for handoff in handoffs {
    if handoff.command == command {
      return Some(handoff)
    }
  }
  None
}

///|
fn provider_known(provider : String) -> Bool {
  provider == "moonecat" || provider == "profinet"
}

///|
fn target_supported_by_binding(target : String, binding : String) -> Bool {
  if target == "windows-npcap" {
    binding.contains("windows") || binding.contains("npcap")
  } else if target == "linux-raw" {
    binding.contains("linux") ||
    binding.contains("raw_socket") ||
    binding.contains("af_packet") ||
    binding.contains("posix")
  } else {
    false
  }
}

///|
fn concrete_live_interface_name(name : String) -> Bool {
  name != "" && !name.contains("<") && !name.contains(">")
}

///|
fn candidate_capability(candidate : ProviderHarnessLiveRunCandidate?) -> String {
  match candidate {
    Some(value) => value.capability
    None => ""
  }
}

///|
fn candidate_binding(candidate : ProviderHarnessLiveRunCandidate?) -> String {
  match candidate {
    Some(value) => value.required_binding_id
    None => ""
  }
}

///|
fn candidate_entry(candidate : ProviderHarnessLiveRunCandidate?) -> String {
  match candidate {
    Some(value) => value.provider_harness_entry
    None => ""
  }
}

///|
fn candidate_evidence_slot(
  candidate : ProviderHarnessLiveRunCandidate?,
) -> String {
  match candidate {
    Some(value) => value.manual_evidence_slot
    None => ""
  }
}

///|
fn candidate_live_default_allowed(
  candidate : ProviderHarnessLiveRunCandidate?,
) -> Bool {
  match candidate {
    Some(value) => value.live_open_default_allowed
    None => false
  }
}

///|
fn candidate_lockwire_dependency_present(
  candidate : ProviderHarnessLiveRunCandidate?,
) -> Bool {
  match candidate {
    Some(value) => value.lockwire_dependency_present
    None => false
  }
}

///|
fn string_lines_contain(lines : ArrayView[String], expected : String) -> Bool {
  if expected == "" {
    return false
  }
  for line in lines {
    if line == expected {
      return true
    }
  }
  false
}

///|
fn provider_manifest_summary_lines(
  providers : ArrayView[Json],
) -> Array[String] {
  let lines : Array[String] = []
  for provider in providers {
    lines.push(json_string_or_empty(provider, "summary_line"))
  }
  lines
}

///|
fn provider_manifest_handoff_lines(handoffs : ArrayView[Json]) -> Array[String] {
  let lines : Array[String] = []
  for handoff in handoffs {
    lines.push(json_string_or_empty(handoff, "line"))
  }
  lines
}

///|
fn json_compact_string_array(values : ArrayView[String]) -> String {
  let encoded : Array[String] = []
  for value in values {
    encoded.push(json_compact_string(value))
  }
  "[" + encoded.join(",") + "]"
}

///|
fn json_compact_string(value : String) -> String {
  "\"" +
  value
  .replace(old="\\", new="\\\\")
  .replace(old="\"", new="\\\"")
  .replace(old="\r", new="\\r")
  .replace(old="\n", new="\\n") +
  "\""
}

///|
fn json_string_or_empty(json : Json, field : String) -> String {
  match (json_optional_string(json, field) catch { _ => None }) {
    Some(value) => value
    None => ""
  }
}

///|
fn json_int_or_default(json : Json, field : String, default : Int) -> Int {
  match (json_optional_int(json, field) catch { _ => None }) {
    Some(value) => value
    None => default
  }
}

///|
fn json_bool_or_default(json : Json, field : String, default : Bool) -> Bool {
  match (json_optional_bool(json, field) catch { _ => None }) {
    Some(value) => value
    None => default
  }
}

///|
fn json_string_array_or_empty(json : Json, field : String) -> Array[String] {
  let values : Array[String] = []
  match json_optional_array(json, field) {
    Some(items) =>
      for item in items {
        values.push(decode_json_string(item, field) catch { _ => "" })
      }
    None => ()
  }
  values
}

///|
fn json_array_length_or_default(
  json : Json,
  field : String,
  default : Int,
) -> Int {
  match json_optional_array(json, field) {
    Some(values) => values.length()
    None => default
  }
}

///|
fn json_required_object(
  json : Json,
  field : String,
) -> Json raise ProviderHandoffManifestPolicyError {
  match (field, json) {
    ("command", { "command": Object(_) as value, .. }) => value
    ("digest_source", { "digest_source": Object(_) as value, .. }) => value
    _ => raise ProviderHandoffManifestPolicyError::MissingField(field)
  }
}

///|
fn json_required_array(
  json : Json,
  field : String,
) -> Array[Json] raise ProviderHandoffManifestPolicyError {
  match json_optional_array(json, field) {
    Some(values) => values
    None => raise ProviderHandoffManifestPolicyError::MissingField(field)
  }
}

///|
fn json_optional_array(json : Json, field : String) -> Array[Json]? {
  match (field, json) {
    ("providers", { "providers": Array(values), .. }) => Some(values)
    ("handoffs", { "handoffs": Array(values), .. }) => Some(values)
    ("artifacts", { "artifacts": Array(values), .. }) => Some(values)
    ("provider_lines", { "provider_lines": Array(values), .. }) => Some(values)
    ("handoff_lines", { "handoff_lines": Array(values), .. }) => Some(values)
    _ => None
  }
}

///|
fn json_required_string(
  json : Json,
  field : String,
) -> String raise ProviderHandoffManifestPolicyError {
  match json_optional_string(json, field) {
    Some(value) => value
    None => raise ProviderHandoffManifestPolicyError::MissingField(field)
  }
}

///|
fn json_optional_string(
  json : Json,
  field : String,
) -> String? raise ProviderHandoffManifestPolicyError {
  match (field, json) {
    ("schema", { "schema": value, .. }) =>
      Some(decode_json_string(value, field))
    ("status", { "status": value, .. }) =>
      Some(decode_json_string(value, field))
    ("provider_harness_boundary", { "provider_harness_boundary": value, .. }) =>
      Some(decode_json_string(value, field))
    ("protocol_stack_dependency", { "protocol_stack_dependency": value, .. }) =>
      Some(decode_json_string(value, field))
    ("provider_filter", { "provider_filter": value, .. }) =>
      Some(decode_json_string(value, field))
    ("target", { "target": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_sha256", { "commands_text_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("commands_text_path", { "commands_text_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("manifest_digest", { "manifest_digest": value, .. }) =>
      Some(decode_json_string(value, field))
    ("digest_source", { "digest_source": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stdout_path", { "stdout_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stdout_sha256", { "stdout_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_path", { "stderr_path": value, .. }) =>
      Some(decode_json_string(value, field))
    ("stderr_sha256", { "stderr_sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("label", { "label": value, .. }) => Some(decode_json_string(value, field))
    ("path", { "path": value, .. }) => Some(decode_json_string(value, field))
    ("sha256", { "sha256": value, .. }) =>
      Some(decode_json_string(value, field))
    ("summary_line", { "summary_line": value, .. }) =>
      Some(decode_json_string(value, field))
    ("line", { "line": value, .. }) => Some(decode_json_string(value, field))
    ("provider", { "provider": value, .. }) =>
      Some(decode_json_string(value, field))
    ("command", { "command": value, .. }) =>
      Some(decode_json_string(value, field))
    ("command_text", { "command_text": value, .. }) =>
      Some(decode_json_string(value, field))
    ("capability", { "capability": value, .. }) =>
      Some(decode_json_string(value, field))
    ("required_binding_id", { "required_binding_id": value, .. }) =>
      Some(decode_json_string(value, field))
    ("manual_evidence_slot", { "manual_evidence_slot": value, .. }) =>
      Some(decode_json_string(value, field))
    ("provider_harness_entry", { "provider_harness_entry": value, .. }) =>
      Some(decode_json_string(value, field))
    _ => None
  }
}

///|
fn json_required_int(
  json : Json,
  field : String,
) -> Int raise ProviderHandoffManifestPolicyError {
  match json_optional_int(json, field) {
    Some(value) => value
    None => raise ProviderHandoffManifestPolicyError::MissingField(field)
  }
}

///|
fn json_optional_int(
  json : Json,
  field : String,
) -> Int? raise ProviderHandoffManifestPolicyError {
  match (field, json) {
    ("provider_count", { "provider_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("handoff_count", { "handoff_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("evidence_slot_count", { "evidence_slot_count": value, .. }) =>
      Some(decode_json_int(value, field))
    ("exit_code", { "exit_code": value, .. }) =>
      Some(decode_json_int(value, field))
    ("stdout_bytes", { "stdout_bytes": value, .. }) =>
      Some(decode_json_int(value, field))
    ("stderr_bytes", { "stderr_bytes": value, .. }) =>
      Some(decode_json_int(value, field))
    ("bytes", { "bytes": value, .. }) => Some(decode_json_int(value, field))
    (
      "live_default_open_allowed_count",
      { "live_default_open_allowed_count": value, .. },
    ) => Some(decode_json_int(value, field))
    ("lockwire_dependency_count", { "lockwire_dependency_count": value, .. }) =>
      Some(decode_json_int(value, field))
    _ => None
  }
}

///|
fn json_required_bool(
  json : Json,
  field : String,
) -> Bool raise ProviderHandoffManifestPolicyError {
  match json_optional_bool(json, field) {
    Some(value) => value
    None => raise ProviderHandoffManifestPolicyError::MissingField(field)
  }
}

///|
fn json_optional_bool(
  json : Json,
  field : String,
) -> Bool? raise ProviderHandoffManifestPolicyError {
  match (field, json) {
    ("executes_live_io", { "executes_live_io": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("may_open_device_now", { "may_open_device_now": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("live_evidence_present", { "live_evidence_present": value, .. }) =>
      Some(decode_json_bool(value, field))
    ("present", { "present": value, .. }) =>
      Some(decode_json_bool(value, field))
    _ => None
  }
}

///|
fn decode_json_string(
  json : Json,
  field : String,
) -> String raise ProviderHandoffManifestPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ProviderHandoffManifestPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_int(
  json : Json,
  field : String,
) -> Int raise ProviderHandoffManifestPolicyError {
  @json.from_json(json) catch {
    _ =>
      raise ProviderHandoffManifestPolicyError::InvalidField(
        field,
        json.stringify(),
      )
  }
}

///|
fn decode_json_bool(
  json : Json,
  field : String,
) -> Bool raise ProviderHandoffManifestPolicyError {
  match json {
    True => true
    False => false
    String("true") => true
    String("false") => false
    _ =>
      @json.from_json(json) catch {
        _ =>
          raise ProviderHandoffManifestPolicyError::InvalidField(
            field,
            json.stringify(),
          )
      }
  }
}

///|
fn append_moonecat_lines(lines : Array[String]) -> Unit {
  let report = @moonecat.moonecat_live_command_ownership_report()
  lines.push(
    "provider=moonecat handoffs=\{report.handoff_count} live_default_open_allowed_count=\{report.live_default_open_allowed_count} lockwire_dependency_count=\{report.lockwire_dependency_in_moonecat_count} live_evidence_present=\{bool_text(report.live_evidence_present)}",
  )
  for handoff in @moonecat.moonecat_live_command_handoffs() {
    lines.push(
      "handoff provider=moonecat command=\{handoff.command} capability=\{handoff.capability} binding=\{handoff.required_binding_id} evidence=\{handoff.manual_evidence_slot} entry=\{handoff.provider_harness_entry}",
    )
  }
}

///|
fn append_profinet_lines(lines : Array[String]) -> Unit {
  let report = @profinet.profinet_lockwire_io_binding_report()
  lines.push(
    "provider=profinet bindings=\{report.binding_count} legacy_deletion_candidates=\{report.legacy_package_deletion_candidate_count} live_default_open_allowed_count=\{report.live_default_open_allowed_count} lockwire_dependency_count=\{report.direct_profinet_import_count} live_evidence_present=\{bool_text(report.live_evidence_present)}",
  )
  append_profinet_group_lines(
    lines,
    "dcp",
    @profinet.profinet_dcp_live_command_handoffs(),
  )
  append_profinet_group_lines(
    lines,
    "helper",
    @profinet.profinet_helper_live_command_handoffs(),
  )
  append_profinet_group_lines(
    lines,
    "rt-pcap",
    @profinet.profinet_rt_pcap_live_command_handoffs(),
  )
  append_profinet_group_lines(
    lines,
    "root-facade",
    @profinet.profinet_root_facade_native_handoffs(),
  )
}

///|
fn append_profinet_group_lines(
  lines : Array[String],
  group : String,
  handoffs : ArrayView[@profinet.ProfinetLiveCommandHandoff],
) -> Unit {
  for handoff in handoffs {
    lines.push(
      "handoff provider=profinet group=\{group} command=\{handoff.command} capability=\{handoff.capability} binding=\{handoff.required_binding_id} evidence=\{handoff.manual_evidence_slot} entry=\{handoff.provider_harness_entry}",
    )
  }
}

///|
fn count_moonecat_handoffs_where(
  handoffs : ArrayView[@moonecat.MoonEcatLiveCommandHandoff],
  predicate : (@moonecat.MoonEcatLiveCommandHandoff) -> Bool,
) -> Int {
  let mut count = 0
  for handoff in handoffs {
    if predicate(handoff) {
      count += 1
    }
  }
  count
}

///|
fn count_profinet_handoffs_where(
  handoffs : ArrayView[@profinet.ProfinetLiveCommandHandoff],
  predicate : (@profinet.ProfinetLiveCommandHandoff) -> Bool,
) -> Int {
  let mut count = 0
  for handoff in handoffs {
    if predicate(handoff) {
      count += 1
    }
  }
  count
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
