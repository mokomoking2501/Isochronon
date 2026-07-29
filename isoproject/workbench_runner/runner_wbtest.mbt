///|
fn runner_test_stores() -> (
  WorkbenchRunnerStore,
  @runtime.WorkbenchRuntimeStore,
  @contract_monitor.WorkbenchContractMonitorStore,
  @protocol_monitor.WorkbenchProtocolMonitorStore,
) {
  let project = @project.iso_project_fixture()
  (
    WorkbenchRunnerStore::new(project),
    @runtime.WorkbenchRuntimeStore::new(project),
    @contract_monitor.workbench_axis_contract_monitor_store(project),
    @protocol_monitor.WorkbenchProtocolMonitorStore::new(project),
  )
}

///|
fn runner_test_start(
  store : WorkbenchRunnerStore,
  protocol_store : @protocol_monitor.WorkbenchProtocolMonitorStore,
  seed? : Int = 23,
  variant? : String = "nominal",
  pace_ms? : Int = 1,
) -> WorkbenchRunnerSession raise {
  let outcome = store.start(
    @shared.WorkbenchRunnerStartRequest::make(
      project_id="iso.demo.axis",
      seed~,
      variant~,
      pace_ms~,
    ),
    protocol_store,
  )
  assert_eq(outcome.response.status, "accepted")
  assert_eq(outcome.response.http_status, 202)
  guard outcome.session is Some(session) else {
    abort("accepted runner start did not return a session")
  }
  session
}

///|
fn runner_test_execute_to_completion(
  store : WorkbenchRunnerStore,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  contract_store : @contract_monitor.WorkbenchContractMonitorStore,
  protocol_store : @protocol_monitor.WorkbenchProtocolMonitorStore,
  session : WorkbenchRunnerSession,
) -> WorkbenchRunnerExecution raise {
  assert_true(store.mark_running(session, runtime_store))
  let execution = workbench_runner_execute(session)
  assert_true(store.mark_executed(session, execution))
  for index in 0..<execution.event_count() {
    assert_true(store.record_trace_event(session, execution, index))
  }
  assert_true(
    store.complete(
      session, execution, runtime_store, contract_store, protocol_store,
    ),
  )
  execution
}

///|
test "runner starts idle and rejects malformed or incompatible requests" {
  let (store, _, _, protocol_store) = runner_test_stores()
  let initial = store.resource()
  assert_eq(initial.status, "idle")
  assert_eq(initial.project_revision, 1)
  assert_true(initial.compatible_project)
  assert_eq(initial.adapter, "cia402-scenario-loop")
  assert_true(initial.passes_no_live_boundary())
  let invalid = store.start(
    @shared.WorkbenchRunnerStartRequest::make(
      project_id="wrong-project",
      project_revision=0,
      seed=-1,
      variant="unknown",
      pace_ms=0,
    ),
    protocol_store,
  )
  assert_eq(invalid.response.status, "validation-error")
  assert_eq(invalid.response.http_status, 422)
  assert_eq(invalid.response.issue_count, 5)
  assert_true(invalid.session is None)
  assert_true(store.resource() == initial)
  assert_true(@shared.workbench_runner_start_request_from_json("{") is None)
  let invalid_json = workbench_runner_invalid_json_response(store)
  assert_eq(invalid_json.status, "invalid-json")
  assert_eq(invalid_json.http_status, 400)
  assert_true(invalid_json.passes_no_live_boundary())
}

///|
test "nominal runner executes actual scenario and binds runtime plus contracts" {
  let (store, runtime_store, contract_store, protocol_store) = runner_test_stores()
  let session = runner_test_start(store, protocol_store, seed=31)
  let starting = store.resource()
  assert_eq(starting.status, "starting")
  assert_eq(starting.project_revision, 1)
  assert_eq(session.project_revision(), 1)
  assert_true(
    starting.source_session_id.has_prefix("cia402-project-1-session-"),
  )
  assert_true(!starting.actual_runner_executed)
  assert_true(starting.source_session_id == session.id())
  let conflict = store.start(
    @shared.WorkbenchRunnerStartRequest::make(
      project_id="iso.demo.axis",
      seed=32,
      pace_ms=1,
    ),
    protocol_store,
  )
  assert_eq(conflict.response.status, "session-conflict")
  assert_eq(conflict.response.http_status, 409)
  assert_true(conflict.session is None)
  assert_eq(store.resource().source_session_id, session.id())

  let execution = runner_test_execute_to_completion(
    store, runtime_store, contract_store, protocol_store, session,
  )
  let resource = store.resource()
  assert_eq(resource.status, "completed")
  assert_true(resource.actual_runner_executed)
  assert_eq(resource.trace_event_count, execution.event_count())
  assert_eq(resource.scenario_conformance_status, "pass")
  assert_eq(resource.project_contract_status, "pass")
  assert_eq(resource.project_contract_violation_count, 0)
  assert_eq(resource.project_protocol_status, "pass")
  assert_eq(resource.protocol_mapping_id, "axis-control-cia402-axis-authority")
  assert_eq(
    resource.protocol_manifest_id,
    "cia402-deterministic-runtime-adapter",
  )
  assert_eq(
    resource.protocol_manifest_provider_id,
    "mokomoking2501/fieldbus_core/cia402_scenario_loop",
  )
  assert_true(resource.protocol_manifest_digest.length() > 0)
  assert_eq(
    resource.protocol_manifest_bundle_asset_id,
    "cia402-deterministic-runtime-adapter-manifest",
  )
  assert_eq(
    resource.protocol_manifest_source_package_id,
    "mokomoking2501/fieldbus_core/cia402_scenario_loop",
  )
  assert_eq(
    resource.protocol_manifest_source_symbol,
    "cia402_protocol_runtime_adapter_manifest_asset",
  )
  assert_eq(resource.workbench_composition_generation, 1)
  assert_true(resource.manifest_bundle_catalog_digest.length() > 0)
  assert_true(resource.manifest_bundle_resolution_digest.length() > 0)
  assert_eq(
    resource.protocol_adapter_binding_id,
    "axis-control-cia402-runtime-adapter",
  )
  assert_eq(resource.protocol_provider_slot_id, "cia402-scenario-provider")
  assert_eq(resource.protocol_application_id, "axis-control")
  assert_eq(resource.protocol_asset_id, "cia402-enable-fault-reset")
  assert_eq(resource.protocol_trace_source_id, "cia402-deterministic-runner")
  assert_eq(resource.project_protocol_violation_count, 0)
  assert_eq(resource.protocol_mapping_gap_count, 0)
  assert_eq(resource.runtime_sequence, 2)
  assert_eq(resource.monitor_sequence, 1)
  assert_eq(resource.protocol_monitor_sequence, 1)
  assert_true(resource.passes_no_live_boundary())

  let runtime = runtime_store.snapshot()
  assert_eq(runtime.source_id, resource.source_id)
  assert_eq(runtime.source_session_id, resource.source_session_id)
  assert_eq(runtime.sequence, resource.runtime_sequence)
  assert_eq(runtime.tasks[0].status, "stopped")
  assert_true(runtime.passes_no_evidence_boundary())
  let contract = contract_store.resource()
  assert_eq(contract.source_id, resource.source_id)
  assert_eq(contract.source_session_id, resource.source_session_id)
  assert_eq(contract.runtime_sequence, resource.runtime_sequence)
  assert_eq(contract.monitor_sequence, resource.monitor_sequence)
  assert_true(contract.passes_no_live_boundary())
  let protocol = protocol_store.resource()
  assert_eq(protocol.source_id, resource.source_id)
  assert_eq(protocol.source_session_id, resource.source_session_id)
  assert_eq(protocol.runtime_sequence, resource.runtime_sequence)
  assert_eq(protocol.monitor_sequence, resource.protocol_monitor_sequence)
  assert_eq(protocol.status, resource.project_protocol_status)
  assert_eq(protocol.mapping_id, resource.protocol_mapping_id)
  assert_eq(protocol.manifest_id, resource.protocol_manifest_id)
  assert_eq(
    protocol.manifest_provider_id,
    resource.protocol_manifest_provider_id,
  )
  assert_eq(protocol.manifest_digest, resource.protocol_manifest_digest)
  assert_eq(
    protocol.manifest_bundle_asset_id,
    resource.protocol_manifest_bundle_asset_id,
  )
  assert_eq(
    protocol.manifest_source_package_id,
    resource.protocol_manifest_source_package_id,
  )
  assert_eq(
    protocol.manifest_source_symbol,
    resource.protocol_manifest_source_symbol,
  )
  assert_eq(protocol.project_binding_id, resource.protocol_adapter_binding_id)
  assert_eq(protocol.provider_slot_id, resource.protocol_provider_slot_id)
  assert_eq(protocol.application_id, resource.protocol_application_id)
  assert_eq(protocol.asset_id, resource.protocol_asset_id)
  assert_eq(protocol.trace_source_id, resource.protocol_trace_source_id)
  assert_true(protocol.passes_no_live_boundary())
}

///|
test "failure variants preserve scenario runtime and project verdict separation" {
  for variant in ["stale-command", "out-of-order-status", "injected-fault"] {
    let (store, runtime_store, contract_store, protocol_store) = runner_test_stores()
    let session = runner_test_start(store, protocol_store, seed=41, variant~)
    ignore(
      runner_test_execute_to_completion(
        store, runtime_store, contract_store, protocol_store, session,
      ),
    )
    let resource = store.resource()
    assert_eq(resource.status, "failed")
    assert_true(resource.actual_runner_executed)
    assert_eq(resource.scenario_conformance_status, "fail")
    assert_true(resource.scenario_failure_source.length() > 0)
    assert_true(resource.scenario_failure_reason.length() > 0)
    assert_true(resource.project_contract_status != "not-observed")
    assert_true(resource.project_protocol_status != "not-observed")
    if variant == "out-of-order-status" {
      assert_eq(resource.project_protocol_status, "fail")
      assert_true(resource.project_protocol_violation_count > 0)
    } else {
      assert_eq(resource.project_protocol_status, "pass")
    }
    assert_eq(runtime_store.snapshot().tasks[0].status, "failed")
    assert_true(
      runtime_store.diagnostics().events.any(event => {
        event.code == "runner-conformance-failed"
      }),
    )
    assert_true(resource.passes_no_live_boundary())
  }
}

///|
test "stop restart and stale session callbacks cannot corrupt current state" {
  let (store, runtime_store, _, protocol_store) = runner_test_stores()
  let first = runner_test_start(store, protocol_store, seed=51)
  assert_true(store.mark_running(first, runtime_store))
  let stopped = store.stop(runtime_store, protocol_store)
  assert_eq(stopped.status, "stopped")
  assert_eq(stopped.http_status, 202)
  assert_eq(store.resource().status, "stopped")
  assert_eq(runtime_store.snapshot().source_status, "disconnected")

  assert_eq(protocol_store.resource().status, "not-observed")
  let second = runner_test_start(store, protocol_store, seed=52)
  assert_true(first.id() != second.id())
  assert_true(!store.mark_running(first, runtime_store))
  assert_true(store.mark_running(second, runtime_store))
  assert_eq(store.resource().source_session_id, second.id())
  assert_eq(store.resource().status, "running")
  let stopped_again = store.stop(runtime_store, protocol_store)
  assert_eq(stopped_again.status, "stopped")
  let idempotent = store.stop(runtime_store, protocol_store)
  assert_eq(idempotent.status, "not-running")
  assert_eq(idempotent.http_status, 200)
  assert_eq(store.resource().source_session_id, second.id())
}

///|
test "runner rejects mixed protocol monitor composition before state propagation" {
  let project = @project.iso_project_fixture()
  let catalog_v2 = @protocol_monitor.default_workbench_protocol_adapter_manifest_bundle_catalog(
    workbench_composition_generation=2,
  )
  let mismatched_protocol_store = @protocol_monitor.WorkbenchProtocolMonitorStore::new(
    project,
    manifest_bundle_catalog=catalog_v2,
  )
  let start_store = WorkbenchRunnerStore::new(project)
  let initial = start_store.resource()
  let rejected = start_store.start(
    @shared.WorkbenchRunnerStartRequest::make(
      project_id=project.id,
      seed=57,
      pace_ms=1,
    ),
    mismatched_protocol_store,
  )
  assert_eq(rejected.response.status, "validation-error")
  assert_eq(rejected.response.http_status, 422)
  assert_true(
    rejected.response.issues.contains(
      "protocol monitor composition does not match runner composition",
    ),
  )
  assert_true(rejected.session is None)
  assert_eq(start_store.resource(), initial)

  let (complete_store, runtime_store, contract_store, matching_protocol_store) = runner_test_stores()
  let session = runner_test_start(
    complete_store,
    matching_protocol_store,
    seed=58,
  )
  assert_true(complete_store.mark_running(session, runtime_store))
  let execution = workbench_runner_execute(session)
  assert_true(complete_store.mark_executed(session, execution))
  let runtime_sequence_before = runtime_store.snapshot().sequence
  assert_false(
    complete_store.complete(
      session, execution, runtime_store, contract_store, mismatched_protocol_store,
    ),
  )
  let resource = complete_store.resource()
  assert_eq(resource.status, "failed")
  assert_eq(resource.workbench_composition_generation, 1)
  assert_eq(resource.protocol_monitor_sequence, 0)
  assert_true(resource.protocol_manifest_bundle_asset_id.is_empty())
  assert_eq(runtime_store.snapshot().sequence, runtime_sequence_before)
  assert_eq(contract_store.resource().monitor_sequence, 0)
  assert_eq(mismatched_protocol_store.resource().monitor_sequence, 0)
  assert_true(resource.passes_no_live_boundary())
}

///|
test "bounded journal reports gaps and supports independent cursors" {
  let (store, _, _, protocol_store) = runner_test_stores()
  let session = runner_test_start(store, protocol_store, seed=61)
  for index in 0..<70 {
    append_runner_event(
      store,
      kind="test",
      status="retained",
      message="journal event " + index.to_string(),
    )
  }
  let resource = store.resource()
  assert_eq(resource.journal_capacity, 64)
  assert_eq(resource.retained_event_count, 64)
  assert_eq(resource.dropped_event_count, 7)
  assert_eq(resource.oldest_stream_sequence, 8)
  assert_eq(resource.newest_stream_sequence, 71)
  let first_reader = store.events_after(session.id(), 0)
  let second_reader = store.events_after(session.id(), 0)
  assert_true(first_reader == second_reader)
  assert_eq(first_reader.gap_count, 7)
  assert_eq(first_reader.event_count, 64)
  assert_eq(first_reader.next_sequence, 71)
  assert_eq(first_reader.project_revision, 1)
  assert_true(first_reader.events.all(event => event.project_revision == 1))
  assert_true(first_reader.passes_no_live_boundary())
  guard first_reader.gap_frame() is Some(gap) else {
    abort("evicted cursor did not produce a gap frame")
  }
  assert_eq(gap.next_available_sequence, 8)
  assert_eq(gap.project_revision, 1)
  assert_eq(gap.gap_count, 7)
  assert_true(gap.passes_no_live_boundary())
  let caught_up = store.events_after(session.id(), 71)
  assert_eq(caught_up.gap_count, 0)
  assert_eq(caught_up.event_count, 0)
  assert_true(caught_up.gap_frame() is None)
}

///|
test "runner revision rejects stale starts and scopes session identity" {
  let project = @project.iso_project_fixture()
  let store = WorkbenchRunnerStore::new(project, project_revision=7)
  let protocol_store = @protocol_monitor.WorkbenchProtocolMonitorStore::new(
    project,
    project_revision=7,
  )
  let stale = store.start(
    @shared.WorkbenchRunnerStartRequest::make(
      project_id="iso.demo.axis",
      project_revision=6,
      seed=71,
      pace_ms=1,
    ),
    protocol_store,
  )
  assert_eq(stale.response.status, "validation-error")
  assert_eq(stale.response.issue_count, 1)
  assert_true(stale.session is None)
  let accepted = store.start(
    @shared.WorkbenchRunnerStartRequest::make(
      project_id="iso.demo.axis",
      project_revision=7,
      seed=72,
      pace_ms=1,
    ),
    protocol_store,
  )
  guard accepted.session is Some(session) else {
    abort("revision-bound runner start did not return a session")
  }
  assert_eq(session.project_revision(), 7)
  assert_true(session.id().has_prefix("cia402-project-7-session-"))
  assert_eq(accepted.response.resource.project_revision, 7)
  assert_true(accepted.response.passes_no_live_boundary())
}
