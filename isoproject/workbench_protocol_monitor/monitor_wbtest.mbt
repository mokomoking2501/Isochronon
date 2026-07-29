///|
fn protocol_monitor_runtime_snapshot(
  project : @project.IsoProject,
  source_session_id : String,
  source_id? : String = "cia402-deterministic-runner",
  sequence? : Int = 1,
) -> @runtime.WorkbenchRuntimeSnapshot raise {
  let runtime = @runtime.WorkbenchRuntimeStore::new(project)
  let response = runtime.ingest(
    @runtime.WorkbenchRuntimeObservationRequest::make(
      project_id=project.id,
      source_id~,
      source_kind="simulation",
      source_session_id~,
      source_status="connected",
      sequence~,
      observed_at_ns="100",
      tasks=[
        @runtime.WorkbenchRuntimeTaskInput::make(
          task_id="fast-cycle",
          status="stopped",
          cycle_count=8,
        ),
      ],
    ),
  )
  assert_eq(response.status, "accepted")
  runtime.snapshot()
}

///|
fn apply_scenario_trace(
  store : WorkbenchProtocolMonitorStore,
  trace : @trace.TraceLog,
  runtime_sequence? : Int = 1,
  monitor_sequence? : Int = 1,
  source_session_id? : String = "cia402-project-1-session-1-seed-42",
) -> WorkbenchProtocolMonitorApplyResult raise {
  let project = @project.iso_project_fixture()
  store.evaluate(
    source_id="cia402-deterministic-runner",
    source_session_id~,
    runtime_sequence~,
    monitor_sequence~,
    runtime_snapshot=protocol_monitor_runtime_snapshot(
      project,
      source_session_id,
      sequence=runtime_sequence,
    ),
    trace~,
  )
}

///|
fn copy_trace(trace : @trace.TraceLog) -> @trace.TraceLog {
  let copy = @trace.TraceLog::new()
  for event in trace.events {
    copy.append(event)
  }
  copy
}

///|
fn source_event(
  template : @trace.TraceEvent,
  event_id : Int,
  label : String,
  direction : @trace.TraceDirection,
  payload_digest : Int?,
) -> @trace.TraceEvent {
  { ..template, event_id, direction, payload_digest, label }
}

///|
fn resource_has_violation_reason(
  resource : WorkbenchProtocolMonitorResource,
  token : String,
) -> Bool {
  resource.violations.any(violation => violation.reason.contains(token))
}

///|
test "protocol monitor starts with a ready explicit mapping plan" {
  let store = WorkbenchProtocolMonitorStore::new(@project.iso_project_fixture())
  let resource = store.resource()
  assert_true(store.is_ready())
  assert_eq(resource.status, "not-observed")
  assert_eq(resource.project_revision, 1)
  assert_eq(resource.adapter_manifest_registry_status, "valid")
  assert_eq(resource.adapter_manifest_count, 1)
  assert_eq(resource.valid_adapter_manifest_count, 1)
  assert_eq(resource.adapter_manifest_provider_count, 1)
  assert_eq(resource.adapter_manifest_issue_count, 0)
  assert_true(resource.adapter_binding_digest.length() > 0)
  assert_eq(resource.adapter_binding_count, 1)
  assert_eq(resource.valid_adapter_binding_count, 1)
  assert_eq(resource.invalid_adapter_binding_count, 0)
  assert_eq(resource.adapter_binding_issue_count, 0)
  assert_eq(
    resource.adapter_bindings[0].id,
    "axis-control-cia402-runtime-adapter",
  )
  assert_eq(
    resource.adapter_bindings[0].mapping_id,
    "axis-control-cia402-axis-authority",
  )
  assert_eq(resource.manifest_id, "cia402-deterministic-runtime-adapter")
  assert_eq(
    resource.manifest_provider_id,
    "mokomoking2501/fieldbus_core/cia402_scenario_loop",
  )
  assert_true(resource.manifest_digest.length() > 0)
  assert_eq(resource.project_binding_id, "axis-control-cia402-runtime-adapter")
  assert_eq(resource.provider_slot_id, "cia402-scenario-provider")
  assert_eq(resource.session_epochs[0].manifest_id, resource.manifest_id)
  assert_eq(
    resource.session_epochs[0].project_binding_id,
    resource.project_binding_id,
  )
  assert_eq(
    resource.session_epochs[0].provider_slot_id,
    resource.provider_slot_id,
  )
  assert_eq(resource.mapping_rule_count, 9)
  assert_eq(resource.expected_global_edge_count, 4)
  assert_eq(resource.monitor_count, 2)
  assert_eq(resource.missing_global_edge_count, 4)
  assert_true(!resource.evaluation_performed)
  assert_true(resource.passes_no_live_boundary())
}

///|
test "nominal source trace projects two observations per exchange and passes roles" {
  let store = WorkbenchProtocolMonitorStore::new(@project.iso_project_fixture())
  let scenario = @scenario.run_cia402_scenario(seed=42)
  let result = apply_scenario_trace(store, scenario.trace)
  assert_true(result.applied)
  let resource = result.resource
  assert_eq(resource.status, "pass")
  assert_eq(resource.source_event_count, 8)
  assert_eq(resource.classified_source_event_count, 8)
  assert_eq(resource.exchange_source_event_count, 4)
  assert_eq(resource.covered_global_edge_count, 4)
  assert_eq(resource.missing_global_edge_count, 0)
  assert_eq(resource.duplicate_global_edge_count, 0)
  assert_eq(resource.terminal_source_event_count, 1)
  assert_eq(resource.ignored_source_event_count, 3)
  assert_eq(resource.recovery_source_event_count, 2)
  assert_eq(resource.exchange_projected_observation_count, 8)
  assert_eq(resource.terminal_projected_observation_count, 2)
  assert_eq(resource.passing_monitor_count, 2)
  assert_eq(resource.violation_count, 0)
  assert_true(
    resource.role_monitors.all(monitor => {
      monitor.expected_step_count == 4 &&
      monitor.matched_step_count == 4 &&
      monitor.observation_count == 5 &&
      monitor.terminal_observation_count == 1
    }),
  )
  assert_true(resource.passes_no_live_boundary())
}

///|
test "out of order source exchange reaches real ProtocolMonitor violations" {
  let store = WorkbenchProtocolMonitorStore::new(@project.iso_project_fixture())
  let scenario = @scenario.run_cia402_scenario(
    seed=42,
    variant=@scenario.OutOfOrderStatus,
  )
  let result = apply_scenario_trace(store, scenario.trace)
  assert_true(result.applied)
  assert_eq(result.resource.status, "fail")
  assert_eq(result.resource.mapping_gap_count, 0)
  assert_eq(result.resource.covered_global_edge_count, 4)
  assert_true(result.resource.failing_monitor_count > 0)
  assert_true(
    resource_has_violation_reason(
      result.resource,
      "unexpected protocol message",
    ),
  )
  assert_true(result.resource.passes_no_live_boundary())
}

///|
test "terminal closes AxisAuthority while reset belongs to recovery epoch" {
  let store = WorkbenchProtocolMonitorStore::new(@project.iso_project_fixture())
  let scenario = @scenario.run_cia402_scenario(
    seed=42,
    variant=@scenario.InjectedFault,
  )
  assert_false(scenario.passes())
  let result = apply_scenario_trace(store, scenario.trace)
  assert_true(result.applied)
  assert_eq(result.resource.status, "pass")
  assert_eq(result.resource.source_event_count, 9)
  assert_eq(result.resource.ignored_source_event_count, 4)
  assert_eq(result.resource.recovery_source_event_count, 2)
  assert_true(
    result.resource.source_events.any(event => {
      event.mapping_rule_id == "fault-drop-metadata" &&
      event.classification == "ignored-fault-metadata"
    }),
  )
  assert_true(result.resource.passes_no_live_boundary())
}

///|
test "unknown missing and duplicate source mappings fail closed" {
  let nominal = @scenario.run_cia402_scenario(seed=42).trace

  let unknown_store = WorkbenchProtocolMonitorStore::new(
    @project.iso_project_fixture(),
  )
  let unknown = copy_trace(nominal)
  unknown.append(
    source_event(
      nominal.events[nominal.events.length() - 1],
      90,
      "unknown.profile.event",
      @trace.Meta,
      None,
    ),
  )
  let unknown_result = apply_scenario_trace(unknown_store, unknown)
  assert_eq(unknown_result.resource.status, "mapping-error")
  assert_eq(unknown_result.resource.mapping_gap_count, 1)
  assert_true(unknown_result.resource.passes_no_live_boundary())

  let missing_store = WorkbenchProtocolMonitorStore::new(
    @project.iso_project_fixture(),
  )
  let missing = @trace.TraceLog::new()
  for event in nominal.events {
    if !(event.label == "cia402.target_position.write" &&
      event.payload_digest == Some(607_000)) {
      missing.append(event)
    }
  }
  let missing_result = apply_scenario_trace(missing_store, missing)
  assert_eq(missing_result.resource.status, "mapping-error")
  assert_eq(missing_result.resource.missing_global_edge_count, 1)
  assert_true(resource_has_violation_reason(missing_result.resource, "missing"))

  let duplicate_store = WorkbenchProtocolMonitorStore::new(
    @project.iso_project_fixture(),
  )
  let duplicate = copy_trace(nominal)
  duplicate.append(
    source_event(
      nominal.events[3],
      91,
      "cia402.target_position.write",
      @trace.Tx,
      Some(607_000),
    ),
  )
  let duplicate_result = apply_scenario_trace(duplicate_store, duplicate)
  assert_eq(duplicate_result.resource.status, "mapping-error")
  assert_eq(duplicate_result.resource.duplicate_global_edge_count, 1)
  assert_true(
    resource_has_violation_reason(
      duplicate_result.resource,
      "after terminal label",
    ),
  )

  let missing_terminal_store = WorkbenchProtocolMonitorStore::new(
    @project.iso_project_fixture(),
  )
  let missing_terminal = @trace.TraceLog::new()
  for event in nominal.events {
    if event.label != "cia402.fault.detected" {
      missing_terminal.append(event)
    }
  }
  let missing_terminal_result = apply_scenario_trace(
    missing_terminal_store, missing_terminal,
  )
  assert_eq(missing_terminal_result.resource.status, "mapping-error")
  assert_eq(missing_terminal_result.resource.terminal_source_event_count, 0)

  let duplicate_terminal_store = WorkbenchProtocolMonitorStore::new(
    @project.iso_project_fixture(),
  )
  let duplicate_terminal = copy_trace(nominal)
  let terminal_events = nominal.events.filter(event => {
    event.label == "cia402.fault.detected"
  })
  guard terminal_events.length() == 1 else {
    abort("nominal trace did not contain the terminal event")
  }
  let terminal = terminal_events[0]
  duplicate_terminal.append({ ..terminal, event_id: 92 })
  let duplicate_terminal_result = apply_scenario_trace(
    duplicate_terminal_store, duplicate_terminal,
  )
  assert_eq(duplicate_terminal_result.resource.status, "mapping-error")
  assert_eq(duplicate_terminal_result.resource.terminal_source_event_count, 2)
}

///|
test "device identity violation is preserved by role monitor projection" {
  let store = WorkbenchProtocolMonitorStore::new(@project.iso_project_fixture())
  let trace = @scenario.run_cia402_scenario(seed=42).trace
  let mapped = classify_source_events(
    trace,
    store.plans[0].rules,
    store.plans[0].projection_count,
  )
  let logs = build_role_local_logs(
    store.assessment,
    store.plans[0],
    trace,
    mapped,
  )
  let first = logs[0].events[0]
  logs[0].events[0] = { ..first, node_id: "wrong-device" }
  let (monitors, violations) = evaluate_role_local_logs(
    store.assessment,
    store.plans[0],
    logs,
  )
  assert_true(monitors.any(monitor => monitor.status == "fail"))
  assert_true(
    violations.any(violation => {
      violation.reason == "unexpected protocol message"
    }),
  )
}

///|
test "stale provenance is rejected without mutation and reset clears epoch" {
  let project = @project.iso_project_fixture()
  let store = WorkbenchProtocolMonitorStore::new(project, project_revision=2)
  let initial = store.resource()
  let trace = @scenario.run_cia402_scenario(seed=42).trace
  let stale = store.evaluate(
    source_id="cia402-deterministic-runner",
    source_session_id="cia402-project-1-session-1-seed-42",
    runtime_sequence=1,
    monitor_sequence=1,
    runtime_snapshot=protocol_monitor_runtime_snapshot(
      project, "cia402-project-1-session-1-seed-42",
    ),
    trace~,
  )
  assert_false(stale.applied)
  assert_eq(stale.status, "validation-error")
  assert_true(store.resource() == initial)

  let empty_session_suffix = store.evaluate(
    source_id="cia402-deterministic-runner",
    source_session_id="cia402-project-2-session-",
    runtime_sequence=1,
    monitor_sequence=1,
    runtime_snapshot=protocol_monitor_runtime_snapshot(
      project, "cia402-project-2-session-",
    ),
    trace~,
  )
  assert_false(empty_session_suffix.applied)
  assert_eq(empty_session_suffix.status, "validation-error")
  assert_true(store.resource() == initial)

  let accepted = store.evaluate(
    source_id="cia402-deterministic-runner",
    source_session_id="cia402-project-2-session-1-seed-42",
    runtime_sequence=1,
    monitor_sequence=1,
    runtime_snapshot=protocol_monitor_runtime_snapshot(
      project, "cia402-project-2-session-1-seed-42",
    ),
    trace~,
  )
  assert_true(accepted.applied)
  let stale_runtime = store.evaluate(
    source_id="cia402-deterministic-runner",
    source_session_id="cia402-project-2-session-1-seed-42",
    runtime_sequence=1,
    monitor_sequence=2,
    runtime_snapshot=protocol_monitor_runtime_snapshot(
      project, "cia402-project-2-session-1-seed-42",
    ),
    trace~,
  )
  assert_eq(stale_runtime.status, "stale-runtime-sequence")
  assert_false(stale_runtime.applied)
  let stale_monitor = store.evaluate(
    source_id="cia402-deterministic-runner",
    source_session_id="cia402-project-2-session-1-seed-42",
    runtime_sequence=2,
    monitor_sequence=1,
    runtime_snapshot=protocol_monitor_runtime_snapshot(
      project,
      "cia402-project-2-session-1-seed-42",
      sequence=2,
    ),
    trace~,
  )
  assert_eq(stale_monitor.status, "stale-sequence")
  assert_false(stale_monitor.applied)
  let stale_session = store.evaluate(
    source_id="cia402-deterministic-runner",
    source_session_id="cia402-project-2-session-2-seed-43",
    runtime_sequence=2,
    monitor_sequence=2,
    runtime_snapshot=protocol_monitor_runtime_snapshot(
      project,
      "cia402-project-2-session-2-seed-43",
      sequence=2,
    ),
    trace~,
  )
  assert_eq(stale_session.status, "stale-session")
  assert_false(stale_session.applied)
  assert_true(store.resource() == accepted.resource)
  store.reset()
  assert_eq(store.resource().status, "not-observed")
  assert_eq(store.resource().monitor_sequence, 0)
  assert_true(store.resource().passes_no_live_boundary())
}

///|
test "incomplete role plan remains typed but refuses execution" {
  let project = @project.iso_project_fixture()
  let app = project.applications[0]
  let changed = {
    ..project,
    applications: [{ ..app, protocol_role_bindings: [] }],
  }
  let store = WorkbenchProtocolMonitorStore::new(changed)
  assert_false(store.is_ready())
  assert_eq(store.resource().status, "not-ready")
  assert_true(store.resource().passes_no_live_boundary())
  let result = apply_scenario_trace(
    store,
    @scenario.run_cia402_scenario(seed=42).trace,
  )
  assert_false(result.applied)
  assert_eq(result.status, "validation-error")
}

///|
test "resource arrays are defensive across reads" {
  let store = WorkbenchProtocolMonitorStore::new(@project.iso_project_fixture())
  let first = store.resource()
  first.mapping_rules.clear()
  first.adapter_bindings.clear()
  first.adapter_binding_issues.clear()
  first.role_monitors.clear()
  let second = store.resource()
  assert_eq(second.mapping_rule_count, 9)
  assert_eq(second.adapter_bindings.length(), 1)
  assert_eq(second.role_monitors.length(), 2)
  assert_true(second.passes_no_live_boundary())
}

///|
test "multi session monitor epochs execute and reset independently" {
  let manifest = protocol_multi_session_adapter_manifest()
  let project = protocol_project_bound_to_manifest(
    protocol_mapping_multi_session_project(),
    manifest,
  )
  let store = WorkbenchProtocolMonitorStore::new(
    project,
    project_revision=2,
    manifest_bundle_catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new().with_asset(
      @manifest_asset.ProtocolAdapterManifestAsset::make(
        asset_id="multi-session-monitor-manifest",
        provider_id=manifest.provider_id,
        manifest_id=manifest.manifest_id,
        manifest_digest=manifest.manifest_digest,
        text=manifest.to_json_text(),
        source_package_id=manifest.provider_id,
        source_symbol="multi_session_monitor_manifest",
      ),
    ),
  )
  let initial = store.resource()
  assert_true(store.is_ready())
  assert_eq(initial.catalog_status, "valid")
  assert_eq(initial.adapter_manifest_registry_status, "valid")
  assert_eq(initial.adapter_manifest_count, 1)
  assert_eq(initial.adapter_manifest_provider_count, 1)
  assert_eq(initial.adapter_manifest_issue_count, 0)
  assert_eq(initial.adapter_binding_count, 2)
  assert_eq(initial.valid_adapter_binding_count, 2)
  assert_eq(initial.adapter_binding_issue_count, 0)
  assert_eq(initial.project_session_count, 2)
  assert_eq(initial.catalog_mapping_count, 2)
  assert_eq(initial.ready_mapping_count, 2)
  assert_eq(initial.catalog_mapping_rule_count, 18)
  assert_eq(initial.session_epochs.length(), 2)
  assert_true(
    initial.session_epochs.all(epoch => epoch.status == "not-observed"),
  )

  let trace = @scenario.run_cia402_scenario(seed=42).trace
  let first_session = "cia402-project-2-session-1-seed-42"
  let first = store.evaluate(
    source_id="cia402-deterministic-runner",
    source_session_id=first_session,
    runtime_sequence=1,
    monitor_sequence=1,
    runtime_snapshot=protocol_monitor_runtime_snapshot(
      project,
      first_session,
      sequence=1,
    ),
    trace~,
  )
  assert_true(first.applied)
  assert_eq(first.resource.mapping_id, "axis-control-cia402-axis-authority")
  assert_eq(first.resource.status, "pass")

  let shadow_source = "cia402-shadow-deterministic-runner"
  let shadow_session = "cia402-shadow-project-2-session-1-seed-42"
  let shadow = store.evaluate(
    source_id=shadow_source,
    source_session_id=shadow_session,
    runtime_sequence=1,
    monitor_sequence=1,
    runtime_snapshot=protocol_monitor_runtime_snapshot(
      project,
      shadow_session,
      source_id=shadow_source,
      sequence=1,
    ),
    trace~,
  )
  assert_true(shadow.applied)
  assert_eq(shadow.resource.mapping_id, "axis-shadow-cia402-axis-authority")
  assert_eq(shadow.resource.application_id, "axis-shadow-control")
  assert_eq(shadow.resource.asset_id, "cia402-shadow-session")
  assert_eq(shadow.resource.status, "pass")
  assert_eq(
    shadow.resource.session_epochs
    .filter(epoch => epoch.status == "pass")
    .length(),
    2,
  )
  assert_true(shadow.resource.passes_no_live_boundary())

  guard store.resource_for_mapping("axis-control-cia402-axis-authority")
    is Some(first_resource) else {
    abort("first mapping resource was not retained")
  }
  assert_eq(first_resource.status, "pass")
  assert_eq(first_resource.monitor_sequence, 1)
  assert_true(store.reset_mapping("axis-control-cia402-axis-authority"))
  guard store.resource_for_mapping("axis-control-cia402-axis-authority")
    is Some(first_reset) else {
    abort("first mapping resource disappeared after reset")
  }
  guard store.resource_for_mapping("axis-shadow-cia402-axis-authority")
    is Some(shadow_retained) else {
    abort("shadow mapping resource disappeared after independent reset")
  }
  assert_eq(first_reset.status, "not-observed")
  assert_eq(first_reset.monitor_sequence, 0)
  assert_eq(shadow_retained.status, "pass")
  assert_eq(shadow_retained.monitor_sequence, 1)
  store.reset()
  assert_true(
    store.resource().session_epochs.all(epoch => epoch.status == "not-observed"),
  )
}

///|
test "invalid or ambiguous catalog prevents monitor execution" {
  let project = protocol_mapping_multi_session_project()
  let incomplete = WorkbenchProtocolMonitorStore::new_with_catalog(
    project,
    default_workbench_protocol_mapping_catalog(),
  )
  assert_false(incomplete.is_ready())
  assert_eq(incomplete.resource().catalog_status, "invalid")
  assert_eq(
    incomplete.resource().adapter_manifest_registry_status,
    "legacy-direct-catalog",
  )
  let session = "cia402-project-1-session-1-seed-42"
  let refused = incomplete.evaluate(
    source_id="cia402-deterministic-runner",
    source_session_id=session,
    runtime_sequence=1,
    monitor_sequence=1,
    runtime_snapshot=protocol_monitor_runtime_snapshot(project, session),
    trace=@scenario.run_cia402_scenario(seed=42).trace,
  )
  assert_false(refused.applied)
  assert_eq(refused.status, "validation-error")
  assert_true(incomplete.resource().session_epochs.is_empty())
  assert_true(incomplete.resource().passes_no_live_boundary())
}

///|
test "invalid provider manifest prevents executable epochs even with valid mappings" {
  let source = cia402_protocol_runtime_adapter_manifest()
  let store = WorkbenchProtocolMonitorStore::new(
    @project.iso_project_fixture(),
    manifest_bundle_catalog=WorkbenchProtocolAdapterManifestBundleCatalog::new().with_asset(
      @manifest_asset.ProtocolAdapterManifestAsset::make(
        asset_id="tampered-monitor-manifest",
        provider_id=source.provider_id,
        manifest_id=source.manifest_id,
        manifest_digest=source.manifest_digest,
        text={ ..source, manifest_digest: "tampered" }.to_json_text(),
        source_package_id=source.provider_id,
        source_symbol="tampered_monitor_manifest",
      ),
    ),
  )
  let resource = store.resource()
  assert_false(store.is_ready())
  assert_eq(resource.status, "not-ready")
  assert_eq(resource.catalog_status, "invalid")
  assert_eq(resource.adapter_manifest_registry_status, "invalid")
  assert_eq(resource.adapter_manifest_count, 1)
  assert_eq(resource.invalid_adapter_manifest_count, 1)
  assert_eq(resource.catalog_mapping_count, 1)
  assert_eq(resource.catalog_issue_count, 0)
  assert_true(resource.adapter_manifest_issue_count > 0)
  assert_eq(resource.adapter_binding_count, 1)
  assert_eq(resource.invalid_adapter_binding_count, 1)
  assert_true(resource.adapter_binding_issue_count > 0)
  assert_true(resource.session_epochs.is_empty())
  assert_true(
    resource.adapter_manifest_issues.any(issue => {
      issue.code == "manifest-digest-mismatch"
    }),
  )
  assert_true(resource.passes_no_live_boundary())
}

///|
test "duplicate mapping ids remain inspectable without executable epochs" {
  let source = cia402_axis_authority_mapping_definition()
  let store = WorkbenchProtocolMonitorStore::new_with_catalog(
    @project.iso_project_fixture(),
    WorkbenchProtocolMappingCatalog::new()
    .with_mapping(source)
    .with_mapping({
      ..source,
      trace_source_id: "duplicate-id-adapter",
      source_session_namespace: "duplicate-id",
    }),
  )
  let resource = store.resource()
  assert_false(store.is_ready())
  assert_eq(resource.status, "not-ready")
  assert_eq(resource.catalog_status, "invalid")
  assert_eq(resource.catalog_mapping_count, 2)
  assert_true(resource.session_epochs.is_empty())
  assert_true(
    resource.catalog_issues.any(issue => issue.code == "duplicate-mapping-id"),
  )
  assert_true(resource.passes_no_live_boundary())
}
