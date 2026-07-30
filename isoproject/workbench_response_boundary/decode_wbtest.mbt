///|
test "typed response boundary accepts canonical shared manifest" {
  let text = @shared.workbench_api_contract_manifest_json()
  let decoded = workbench_decode_state_response("workbench-contract", 200, text)
  assert_true(decoded.accepted)
  assert_true(decoded.state_write_allowed)
  assert_eq(decoded.canonical_json, text)
  assert_true(decoded.passes_no_live_boundary())
}

///|
test "typed response boundary accepts library declaration and rejects verification flip" {
  let resource = @libraries.workbench_library_registry_fixture_resource(1)
  let accepted = workbench_decode_state_response(
    "project-libraries",
    200,
    resource.to_json_text(),
  )
  assert_true(accepted.accepted)
  assert_true(accepted.state_write_allowed)
  assert_eq(accepted.canonical_json, resource.to_json_text())
  let flipped = { ..resource, workspace_package_verified: true }
  let rejected = workbench_decode_state_response(
    "project-libraries",
    200,
    flipped.to_json_text(),
  )
  assert_false(rejected.accepted)
  assert_true(rejected.issues == ["response-boundary-mismatch"])
}

///|
test "typed response boundary accepts run plans and rejects execution flip" {
  let resource = @run_plans.workbench_run_plan_fixture_resource(1)
  let accepted = workbench_decode_state_response(
    "project-run-plans",
    200,
    resource.to_json_text(),
  )
  assert_true(accepted.accepted)
  assert_true(accepted.state_write_allowed)
  assert_eq(accepted.canonical_json, resource.to_json_text())
  let flipped = { ..resource, runtime_executed: true }
  let rejected = workbench_decode_state_response(
    "project-run-plans",
    200,
    flipped.to_json_text(),
  )
  assert_false(rejected.accepted)
  assert_true(rejected.issues == ["response-boundary-mismatch"])
}

///|
test "typed response boundary accepts project validation and rejects binding flip" {
  let resource = @validation.workbench_project_validation_fixture_resource(1)
  let accepted = workbench_decode_state_response(
    "project-validation",
    200,
    resource.to_json_text(),
  )
  assert_true(accepted.accepted)
  assert_true(accepted.state_write_allowed)
  assert_eq(accepted.canonical_json, resource.to_json_text())
  let bindings = resource.bindings.copy()
  bindings[0] = { ..bindings[0], status: "missing-target" }
  let rejected = workbench_decode_state_response(
    "project-validation",
    200,
    { ..resource, bindings, }.to_json_text(),
  )
  assert_false(rejected.accepted)
  assert_true(rejected.issues == ["response-boundary-mismatch"])
}

///|
test "typed response boundary accepts capabilities and rejects derived or live flips" {
  let resource = @capabilities.workbench_capability_matrix_fixture_resource(1)
  let accepted = workbench_decode_state_response(
    "project-capabilities",
    200,
    resource.to_json_text(),
  )
  assert_true(accepted.accepted)
  assert_true(accepted.state_write_allowed)
  assert_eq(accepted.canonical_json, resource.to_json_text())
  let devices = resource.devices.copy()
  devices[0] = { ..devices[0], e2_strength: "logical-quantile" }
  let derived_rejected = workbench_decode_state_response(
    "project-capabilities",
    200,
    { ..resource, devices, }.to_json_text(),
  )
  assert_false(derived_rejected.accepted)
  let live_rejected = workbench_decode_state_response(
    "project-capabilities",
    200,
    { ..resource, capability_verified: true }.to_json_text(),
  )
  assert_false(live_rejected.accepted)
}

///|
test "typed response boundary accepts contract requirements and rejects assessment flip" {
  let resource = @contract_requirements.workbench_contract_requirement_fixture_resource(
    1,
  )
  let accepted = workbench_decode_state_response(
    "project-contract-requirements",
    200,
    resource.to_json_text(),
  )
  assert_true(accepted.accepted)
  assert_true(accepted.state_write_allowed)
  assert_eq(accepted.canonical_json, resource.to_json_text())
  let assessment = { ..resource.assessment, requirement_count: 99 }
  let rejected = workbench_decode_state_response(
    "project-contract-requirements",
    200,
    { ..resource, assessment, }.to_json_text(),
  )
  assert_false(rejected.accepted)
  let live_rejected = workbench_decode_state_response(
    "project-contract-requirements",
    200,
    { ..resource, source_files_verified: true }.to_json_text(),
  )
  assert_false(live_rejected.accepted)
}

///|
test "typed response boundary accepts protocol sessions and rejects assessment flip" {
  let resource = @protocol_sessions.workbench_protocol_session_fixture_resource(
    1,
  )
  let accepted = workbench_decode_state_response(
    "project-protocol-sessions",
    200,
    resource.to_json_text(),
  )
  assert_true(accepted.accepted)
  assert_true(accepted.state_write_allowed)
  assert_eq(accepted.canonical_json, resource.to_json_text())
  let assessment = { ..resource.assessment, message_edge_count: 99 }
  let rejected = workbench_decode_state_response(
    "project-protocol-sessions",
    200,
    { ..resource, assessment, }.to_json_text(),
  )
  assert_false(rejected.accepted)
  let live_rejected = workbench_decode_state_response(
    "project-protocol-sessions",
    200,
    { ..resource, provider_runtime_verified: true }.to_json_text(),
  )
  assert_false(live_rejected.accepted)
  let executed_rejected = workbench_decode_state_response(
    "project-protocol-sessions",
    200,
    {
      ..resource,
      assessment: { ..resource.assessment, protocol_executed: true },
    }.to_json_text(),
  )
  assert_false(executed_rejected.accepted)
}

///|
test "typed response boundary accepts protocol runtime and rejects execution flip" {
  let resource = @protocol_monitor.workbench_protocol_monitor_fixture_resource()
  let accepted = workbench_decode_state_response(
    "runtime-protocols",
    200,
    resource.to_json_text(),
  )
  assert_true(accepted.accepted)
  assert_true(accepted.state_write_allowed)
  assert_eq(accepted.canonical_json, resource.to_json_text())
  let rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, protocol_executed: true }.to_json_text(),
  )
  assert_false(rejected.accepted)
  let count_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, mapping_rule_count: 99 }.to_json_text(),
  )
  assert_false(count_rejected.accepted)
  let catalog_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, catalog_mapping_count: 2 }.to_json_text(),
  )
  assert_false(catalog_rejected.accepted)
  let selected_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, mapping_id: "wrong-mapping" }.to_json_text(),
  )
  assert_false(selected_rejected.accepted)
  let status_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, catalog_status: "invalid" }.to_json_text(),
  )
  assert_false(status_rejected.accepted)
  let registry_digest_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, adapter_manifest_registry_digest: "tampered-registry-digest" }.to_json_text(),
  )
  assert_false(registry_digest_rejected.accepted)
  let selected_manifest_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, manifest_id: "wrong-manifest" }.to_json_text(),
  )
  assert_false(selected_manifest_rejected.accepted)
  let selected_binding_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, project_binding_id: "wrong-binding" }.to_json_text(),
  )
  assert_false(selected_binding_rejected.accepted)
  let binding_digest_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, adapter_binding_digest: "tampered-binding-digest" }.to_json_text(),
  )
  assert_false(binding_digest_rejected.accepted)
  let torn_bindings = resource.adapter_bindings.copy()
  torn_bindings[0] = { ..torn_bindings[0], mapping_id: "wrong-mapping" }
  let binding_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, adapter_bindings: torn_bindings }.to_json_text(),
  )
  assert_false(binding_rejected.accepted)
  let tampered_epochs = resource.session_epochs.copy()
  tampered_epochs[0] = {
    ..tampered_epochs[0],
    project_binding_id: "tampered-binding",
  }
  let epoch_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    { ..resource, session_epochs: tampered_epochs }.to_json_text(),
  )
  assert_false(epoch_rejected.accepted)
  let duplicate_rules = resource.mapping_rules.copy()
  duplicate_rules[1] = {
    ..duplicate_rules[1],
    source_label: duplicate_rules[0].source_label,
    source_direction: duplicate_rules[0].source_direction,
    source_payload_digest: duplicate_rules[0].source_payload_digest,
  }
  let duplicate_plans = resource.mapping_plans.copy()
  duplicate_plans[0] = { ..duplicate_plans[0], rules: duplicate_rules.copy() }
  let selector_rejected = workbench_decode_state_response(
    "runtime-protocols",
    200,
    {
      ..resource,
      mapping_rules: duplicate_rules,
      mapping_plans: duplicate_plans,
    }.to_json_text(),
  )
  assert_false(selector_rejected.accepted)
}

///|
test "typed response boundary rejects unknown endpoint and undeclared status" {
  let text = @shared.workbench_api_contract_manifest_json()
  let unknown = workbench_decode_state_response("missing", 200, text)
  assert_false(unknown.accepted)
  assert_true(unknown.issues == ["unknown-endpoint"])
  let wrong_status = workbench_decode_state_response(
    "workbench-contract", 201, text,
  )
  assert_false(wrong_status.accepted)
  assert_true(wrong_status.issues == ["undeclared-http-status"])
}

///|
test "typed response boundary rejects missing field wrong type and no-live flip" {
  let text = @shared.workbench_api_contract_manifest_json()
  let missing = workbench_decode_state_response("workbench-contract", 200, "{}")
  assert_false(missing.accepted)
  let wrong_type = workbench_decode_state_response(
    "workbench-contract",
    200,
    text.replace(old="\"endpoint_count\":40", new="\"endpoint_count\":\"40\""),
  )
  assert_false(wrong_type.accepted)
  let manifest = @shared.workbench_api_contract_manifest()
  let no_live_flip = { ..manifest, server_opens_nic_now: true }
  let flipped = workbench_decode_state_response(
    "workbench-contract",
    200,
    no_live_flip.to_json_text(),
  )
  assert_false(flipped.accepted)
  assert_true(flipped.issues == ["response-boundary-mismatch"])
}

///|
test "typed runner stream accepts event and gap but rejects malformed frame" {
  let event : @runner.WorkbenchRunnerEvent = {
    schema: @shared.RuntimeRunnerStream.response_schema(),
    project_revision: 1,
    stream_sequence: 1,
    session_id: "session-1",
    kind: "lifecycle",
    status: "running",
    message: "runner started",
    event_id: None,
    label: "",
    direction: "",
    vtime_ns: "0",
    raw_ns: "0",
    actual_runner_executed: true,
    scenario_conformance_status: "not-evaluated",
    project_contract_status: "not-evaluated",
    project_protocol_status: "not-observed",
    protocol_mapping_id: "",
    protocol_manifest_id: "",
    protocol_manifest_provider_id: "",
    protocol_manifest_digest: "",
    protocol_manifest_bundle_asset_id: "",
    protocol_manifest_source_package_id: "",
    protocol_manifest_source_symbol: "",
    workbench_composition_generation: 1,
    manifest_bundle_catalog_digest: "fixture-catalog-digest",
    manifest_bundle_resolution_digest: "fixture-resolution-digest",
    protocol_adapter_binding_id: "",
    protocol_provider_slot_id: "",
    protocol_application_id: "",
    protocol_asset_id: "",
    protocol_trace_source_id: "",
    runtime_sequence: 0,
    monitor_sequence: 0,
    protocol_monitor_sequence: 0,
    project_protocol_violation_count: 0,
    protocol_mapping_gap_count: 0,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
  let decoded_event = workbench_decode_state_response(
    "runtime-runner-stream",
    101,
    event.to_json_text(),
  )
  assert_true(decoded_event.accepted)
  let gap : @runner.WorkbenchRunnerGap = {
    schema: @shared.RuntimeRunnerStream.response_schema(index=1),
    project_revision: 1,
    session_id: "session-1",
    requested_after_sequence: 1,
    next_available_sequence: 3,
    gap_count: 1,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
  let decoded_gap = workbench_decode_state_response(
    "runtime-runner-stream",
    101,
    gap.to_json_text(),
  )
  assert_true(decoded_gap.accepted)
  let malformed = workbench_decode_state_response(
    "runtime-runner-stream", 101, "{\"schema\":\"bad\"}",
  )
  assert_false(malformed.accepted)
}

///|
test "typed attachment error is readable but cannot enter state" {
  let error : @report.WorkbenchCommissioningReportExportError = {
    schema: @shared.CommissioningReportExport.response_schema(index=1),
    status: "not-found",
    http_status: 404,
    report_sequence: 1,
    issues: ["report not found"],
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
  let decoded = workbench_decode_state_response(
    "commissioning-report-export",
    404,
    error.to_json_text(),
  )
  assert_true(decoded.accepted)
  assert_false(decoded.state_write_allowed)
  assert_true(decoded.passes_no_live_boundary())
}
