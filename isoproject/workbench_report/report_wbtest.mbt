///|
fn report_test_stores(
  project_revision? : Int = 1,
) -> (
  @project.IsoProject,
  WorkbenchCommissioningReportStore,
  @runner.WorkbenchRunnerStore,
  @runtime.WorkbenchRuntimeStore,
  @contract_monitor.WorkbenchContractMonitorStore,
  @protocol_monitor.WorkbenchProtocolMonitorStore,
) {
  let project = @project.iso_project_fixture()
  (
    project,
    WorkbenchCommissioningReportStore::new(
      project_id=project.id,
      project_revision~,
    ),
    @runner.WorkbenchRunnerStore::new(project, project_revision~),
    @runtime.WorkbenchRuntimeStore::new(project),
    @contract_monitor.workbench_axis_contract_monitor_store(project),
    @protocol_monitor.WorkbenchProtocolMonitorStore::new(
      project,
      project_revision~,
    ),
  )
}

///|
fn complete_report_test_session(
  runner_store : @runner.WorkbenchRunnerStore,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  contract_store : @contract_monitor.WorkbenchContractMonitorStore,
  protocol_store : @protocol_monitor.WorkbenchProtocolMonitorStore,
  project_revision : Int,
  seed : Int,
  variant? : String = "nominal",
) -> @runner.WorkbenchRunnerResource raise {
  let outcome = runner_store.start(
    @shared.WorkbenchRunnerStartRequest::make(
      project_id="iso.demo.axis",
      project_revision~,
      seed~,
      variant~,
      pace_ms=1,
    ),
    protocol_store,
  )
  guard outcome.session is Some(session) else {
    abort("report test runner did not create a session")
  }
  assert_true(runner_store.mark_running(session, runtime_store))
  let execution = @runner.workbench_runner_execute(session)
  assert_true(runner_store.mark_executed(session, execution))
  for index in 0..<execution.event_count() {
    assert_true(runner_store.record_trace_event(session, execution, index))
  }
  assert_true(
    runner_store.complete(
      session, execution, runtime_store, contract_store, protocol_store,
    ),
  )
  runner_store.resource()
}

///|
fn report_test_request(
  runner : @runner.WorkbenchRunnerResource,
) -> @shared.WorkbenchCommissioningReportGenerateRequest {
  @shared.WorkbenchCommissioningReportGenerateRequest::make(
    project_id=runner.project_id,
    project_revision=runner.project_revision,
    source_session_id=runner.source_session_id,
  )
}

///|
fn report_test_export_text(
  store : WorkbenchCommissioningReportStore,
  report : WorkbenchCommissioningReport,
) -> String {
  match
    store.lookup_export(
      report.project_revision,
      report.report_sequence,
      report.runner_session_id,
    ) {
    Found(_, text) => text
    StaleContext => abort("report test export lookup was stale")
    NotFound => abort("report test export lookup was missing")
  }
}

///|
test "report collection starts empty and invalid JSON is non-mutating" {
  let (_, report_store, _, _, _, _) = report_test_stores()
  let initial = report_store.collection()
  assert_eq(initial.status, "empty")
  assert_eq(initial.report_count, 0)
  assert_eq(initial.next_report_sequence, 1)
  assert_true(initial.current is None)
  assert_true(initial.passes_no_live_boundary())
  let invalid = workbench_commissioning_report_invalid_json_response(
    report_store,
  )
  assert_eq(invalid.status, "invalid-json")
  assert_eq(invalid.http_status, 400)
  assert_eq(invalid.resource.report_count, 0)
  assert_true(invalid.passes_no_live_boundary())
  let revision_two = WorkbenchCommissioningReportStore::new(
    project_id="iso.demo.axis",
    project_revision=2,
  )
  assert_true(revision_two.lookup_export(1, 1, "old-session") is StaleContext)
}

///|
test "active runner is not report-ready" {
  let (
    project,
    report_store,
    runner_store,
    runtime_store,
    contract_store,
    protocol_store,
  ) = report_test_stores()
  let outcome = runner_store.start(
    @shared.WorkbenchRunnerStartRequest::make(
      project_id=project.id,
      project_revision=1,
      seed=51,
      pace_ms=1,
    ),
    protocol_store,
  )
  guard outcome.session is Some(session) else {
    abort("report test runner did not create an active session")
  }
  let response = report_store.generate(
    @shared.WorkbenchCommissioningReportGenerateRequest::make(
      project_id=project.id,
      project_revision=1,
      source_session_id=session.id(),
    ),
    project,
    runner_store.resource(),
    runtime_store.snapshot(),
    runtime_store.evidence(),
    contract_store.resource(),
    protocol_store.resource(),
  )
  assert_eq(response.status, "not-ready")
  assert_eq(response.http_status, 422)
  assert_eq(response.resource.report_count, 0)
}

///|
test "completed session creates one deterministic idempotent export" {
  let (
    project,
    report_store,
    runner_store,
    runtime_store,
    contract_store,
    protocol_store,
  ) = report_test_stores()
  let runner = complete_report_test_session(
    runner_store, runtime_store, contract_store, protocol_store, 1, 73,
  )
  let request = report_test_request(runner)
  let created = report_store.generate(
    request,
    project,
    runner,
    runtime_store.snapshot(),
    runtime_store.evidence(),
    contract_store.resource(),
    protocol_store.resource(),
  )
  assert_eq(created.status, "created")
  assert_eq(created.http_status, 201)
  assert_true(created.created)
  assert_false(created.idempotent)
  assert_eq(created.resource.report_count, 1)
  assert_true(
    created.resource.current is Some(report) &&
    report.status == "offline-pass" &&
    report.runner_session_id == runner.source_session_id &&
    report.runtime_sequence == runner.runtime_sequence &&
    report.contract_monitor_sequence == runner.monitor_sequence &&
    report.protocol_monitor_sequence == runner.protocol_monitor_sequence &&
    report.project_protocol_status == "pass" &&
    report.protocol_mapping_id == runner.protocol_mapping_id &&
    report.protocol_manifest_id == runner.protocol_manifest_id &&
    report.protocol_manifest_provider_id == runner.protocol_manifest_provider_id &&
    report.protocol_manifest_digest == runner.protocol_manifest_digest &&
    report.protocol_manifest_bundle_asset_id ==
    runner.protocol_manifest_bundle_asset_id &&
    report.protocol_manifest_source_package_id ==
    runner.protocol_manifest_source_package_id &&
    report.protocol_manifest_source_symbol ==
    runner.protocol_manifest_source_symbol &&
    report.workbench_composition_generation ==
    runner.workbench_composition_generation &&
    report.manifest_bundle_catalog_digest ==
    runner.manifest_bundle_catalog_digest &&
    report.manifest_bundle_resolution_digest ==
    runner.manifest_bundle_resolution_digest &&
    report.protocol_adapter_binding_id == runner.protocol_adapter_binding_id &&
    report.protocol_provider_slot_id == runner.protocol_provider_slot_id &&
    report.protocol_application_id == runner.protocol_application_id &&
    report.protocol_asset_id == runner.protocol_asset_id &&
    report.protocol_trace_source_id == runner.protocol_trace_source_id &&
    report.passes_no_live_boundary(),
  )
  guard created.resource.current is Some(created_report) else {
    abort("created report resource has no current report")
  }
  let first_text = report_test_export_text(report_store, created_report)
  assert_true(
    first_text.contains("isoproject.workbench.commissioning-report-export.v2") &&
    first_text.contains("schema=isoproject.commissioning-report.v1"),
  )
  assert_true(
    report_store.lookup_export(1, 1, runner.source_session_id)
    is Found(payload, _) &&
    payload.passes_no_live_boundary() &&
    payload.passes_report_integrity(),
  )
  match report_store.lookup_export(1, 1, runner.source_session_id) {
    Found(payload, _) => {
      let tampered = {
        ..payload,
        report: { ..payload.report, runtime_sequence: 99 },
      }
      assert_false(tampered.passes_report_integrity())
      assert_false(tampered.passes_no_live_boundary())
    }
    _ => abort("report integrity test export was unavailable")
  }
  assert_true(
    report_store.lookup_export(2, 1, runner.source_session_id) is StaleContext,
  )
  assert_true(report_store.lookup_export(1, 1, "wrong-session") is StaleContext)
  let idempotent = report_store.generate(
    request,
    project,
    runner,
    runtime_store.snapshot(),
    runtime_store.evidence(),
    contract_store.resource(),
    protocol_store.resource(),
  )
  assert_eq(idempotent.status, "idempotent")
  assert_eq(idempotent.http_status, 200)
  assert_false(idempotent.created)
  assert_true(idempotent.idempotent)
  assert_eq(idempotent.resource.report_count, 1)
  assert_true(
    report_test_export_text(report_store, created_report) == first_text,
  )

  let (
    project_again,
    report_store_again,
    runner_again,
    runtime_again,
    contract_again,
    protocol_again,
  ) = report_test_stores()
  let repeated_runner = complete_report_test_session(
    runner_again, runtime_again, contract_again, protocol_again, 1, 73,
  )
  let repeated = report_store_again.generate(
    report_test_request(repeated_runner),
    project_again,
    repeated_runner,
    runtime_again.snapshot(),
    runtime_again.evidence(),
    contract_again.resource(),
    protocol_again.resource(),
  )
  assert_eq(repeated.http_status, 201)
  guard repeated.resource.current is Some(repeated_report) else {
    abort("repeated report resource has no current report")
  }
  assert_true(
    report_test_export_text(report_store_again, repeated_report) == first_text,
  )
}

///|
test "stale request or torn terminal resources do not create a report" {
  let (
    project,
    report_store,
    runner_store,
    runtime_store,
    contract_store,
    protocol_store,
  ) = report_test_stores()
  let runner = complete_report_test_session(
    runner_store, runtime_store, contract_store, protocol_store, 1, 74,
  )
  let stale = report_store.generate(
    @shared.WorkbenchCommissioningReportGenerateRequest::make(
      project_id=project.id,
      project_revision=2,
      source_session_id=runner.source_session_id,
    ),
    project,
    runner,
    runtime_store.snapshot(),
    runtime_store.evidence(),
    contract_store.resource(),
    protocol_store.resource(),
  )
  assert_eq(stale.status, "stale-context")
  assert_eq(stale.http_status, 409)
  let torn_runtime = {
    ..runtime_store.snapshot(),
    sequence: runner.runtime_sequence + 1,
  }
  let torn = report_store.generate(
    report_test_request(runner),
    project,
    runner,
    torn_runtime,
    runtime_store.evidence(),
    contract_store.resource(),
    protocol_store.resource(),
  )
  assert_eq(torn.status, "stale-context")
  assert_eq(torn.http_status, 409)
  let torn_protocol = {
    ..protocol_store.resource(),
    mapping_id: "wrong-mapping",
  }
  let torn_mapping = report_store.generate(
    report_test_request(runner),
    project,
    runner,
    runtime_store.snapshot(),
    runtime_store.evidence(),
    contract_store.resource(),
    torn_protocol,
  )
  assert_eq(torn_mapping.status, "not-ready")
  assert_eq(torn_mapping.http_status, 422)
  let torn_manifest = {
    ..protocol_store.resource(),
    manifest_digest: "wrong-manifest-digest",
  }
  let torn_manifest_result = report_store.generate(
    report_test_request(runner),
    project,
    runner,
    runtime_store.snapshot(),
    runtime_store.evidence(),
    contract_store.resource(),
    torn_manifest,
  )
  assert_eq(torn_manifest_result.status, "not-ready")
  assert_eq(torn_manifest_result.http_status, 422)
  assert_eq(report_store.collection().report_count, 0)
}

///|
test "scenario violation is exported as offline fail without live trust" {
  let (
    project,
    report_store,
    runner_store,
    runtime_store,
    contract_store,
    protocol_store,
  ) = report_test_stores()
  let runner = complete_report_test_session(
    runner_store,
    runtime_store,
    contract_store,
    protocol_store,
    1,
    75,
    variant="injected-fault",
  )
  assert_eq(runner.status, "failed")
  assert_true(runner.actual_runner_executed)
  assert_true(runner.runtime_sequence > 0)
  assert_true(runner.monitor_sequence > 0)
  let internal_failure = report_store.generate(
    report_test_request(runner),
    project,
    { ..runner, status: "failed", monitor_sequence: 0 },
    runtime_store.snapshot(),
    runtime_store.evidence(),
    contract_store.resource(),
    protocol_store.resource(),
  )
  assert_eq(internal_failure.status, "not-ready")
  assert_eq(internal_failure.http_status, 422)
  assert_eq(internal_failure.resource.report_count, 0)
  let response = report_store.generate(
    report_test_request(runner),
    project,
    runner,
    runtime_store.snapshot(),
    runtime_store.evidence(),
    contract_store.resource(),
    protocol_store.resource(),
  )
  assert_eq(response.http_status, 201)
  assert_true(
    response.resource.current is Some(report) &&
    report.status == "offline-fail" &&
    !report.commissioning_complete &&
    !report.runtime_observation_verified &&
    !report.trace_source_verified &&
    !report.live_evidence_claim,
  )
}

///|
test "report history is bounded newest-first and defensively copied" {
  let (
    project,
    report_store,
    runner_store,
    runtime_store,
    contract_store,
    protocol_store,
  ) = report_test_stores()
  for index in 0..<17 {
    let runner = complete_report_test_session(
      runner_store,
      runtime_store,
      contract_store,
      protocol_store,
      1,
      100 + index,
    )
    let response = report_store.generate(
      report_test_request(runner),
      project,
      runner,
      runtime_store.snapshot(),
      runtime_store.evidence(),
      contract_store.resource(),
      protocol_store.resource(),
    )
    assert_eq(response.http_status, 201)
  }
  let collection = report_store.collection()
  assert_eq(collection.report_count, 16)
  assert_eq(collection.dropped_report_count, 1)
  assert_eq(collection.next_report_sequence, 18)
  assert_eq(collection.reports[0].report_sequence, 17)
  assert_eq(collection.reports[15].report_sequence, 2)
  assert_true(report_store.lookup_export(1, 1, "missing") is NotFound)
  let retained = collection.reports[15]
  assert_true(
    report_store.lookup_export(
      retained.project_revision,
      retained.report_sequence,
      retained.runner_session_id,
    )
    is Found(_, _),
  )
  collection.reports.clear()
  match collection.current {
    Some(current) => current.evidence_slots.clear()
    None => abort("bounded report history unexpectedly has no current report")
  }
  let after_mutation = report_store.collection()
  assert_eq(after_mutation.report_count, 16)
  assert_true(
    after_mutation.current is Some(current) &&
    !current.evidence_slots.is_empty() &&
    current.passes_no_live_boundary(),
  )
}
