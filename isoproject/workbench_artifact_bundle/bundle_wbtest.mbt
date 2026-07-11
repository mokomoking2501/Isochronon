///|
fn bundle_test_sources(
  project_revision? : Int = 1,
  seed? : Int = 73,
) -> (
  @project.IsoProject,
  @document.WorkbenchProjectDocumentResource,
  @report.WorkbenchCommissioningReportExport,
  String,
) {
  let project = @project.iso_project_fixture()
  let base_document = @document.WorkbenchProjectDocumentStore::new(project).current()
  let document = { ..base_document, project_revision, }
  let plan = @plan.iso_project_run_test_plan(project, seed~)
  let report : @report.WorkbenchCommissioningReport = {
    schema: "isoproject.workbench.commissioning-report.v1",
    status: "offline-pass",
    report_sequence: 1,
    report_digest: "",
    project_id: project.id,
    project_revision,
    plan_id: plan.plan_id,
    plan_seed: plan.seed,
    plan_digest_state: plan.digest.state_digest.to_string(),
    plan_digest_events: plan.digest.event_count,
    profile_count: plan.profile_count(),
    runner_status: "completed",
    runner_session_id: "bundle-test-session-1",
    runner_session_sequence: 1,
    runner_variant: "nominal",
    actual_runner_executed: true,
    scenario_conformance_status: "PASS",
    scenario_failure_reason: "",
    project_contract_status: "PASS",
    project_contract_violation_count: 0,
    runtime_status: "completed",
    runtime_source_id: "bundle-test-runner",
    runtime_source_status: "terminal",
    runtime_sequence: 2,
    runtime_task_count: 1,
    runtime_failed_count: 0,
    runtime_artifact_count: 0,
    runtime_reported_artifact_count: 0,
    runtime_blocked_artifact_count: 0,
    runtime_verified_artifact_count: 0,
    contract_status: "PASS",
    contract_monitor_sequence: 1,
    contract_covered_object_count: 4,
    contract_violation_count: 0,
    timeout_action_evaluation_count: 0,
    timeout_action_matched_count: 0,
    base_present_count: 10,
    base_missing_count: 1,
    base_blocked_count: 4,
    timeline_artifact_slot_count: 1,
    evidence_slots: [],
    offline_acceptance_passed: true,
    commissioning_complete: false,
    runner_reported: true,
    runtime_observation_verified: false,
    trace_source_verified: false,
    pcap_tshark_evidence: false,
    device_interop_evidence: false,
    certification_evidence: false,
    live_evidence_claim: false,
  }
  let unsigned_payload : @report.WorkbenchCommissioningReportExport = {
    schema: "isoproject.workbench.commissioning-report-export.v1",
    report,
    base_commissioning_report_text: "schema=isoproject.commissioning-report.v1\nno_live_io=true\nlive_execution_attempted=false\n",
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
  let payload = {
    ..unsigned_payload,
    report: {
      ..unsigned_payload.report,
      report_digest: bundle_test_report_digest(unsigned_payload.to_json_text()),
    },
  }
  (project, document, payload, payload.to_json_text())
}

///|
fn bundle_test_report_digest(text : String) -> String {
  let mut digest = @core.SimDigest::empty(seed=5_508).mix(text.length())
  for char in text {
    digest = digest.mix(char.to_int())
  }
  digest.state_digest.to_string() + ":" + digest.event_count.to_string()
}

///|
fn bundle_test_request(
  payload : @report.WorkbenchCommissioningReportExport,
) -> @shared.WorkbenchOfflineArtifactBundleGenerateRequest {
  let report = payload.report
  @shared.WorkbenchOfflineArtifactBundleGenerateRequest::make(
    project_id=report.project_id,
    project_revision=report.project_revision,
    report_sequence=report.report_sequence,
    source_session_id=report.runner_session_id,
    report_digest=report.report_digest,
  )
}

///|
fn bundle_test_export_text(
  store : WorkbenchOfflineArtifactBundleStore,
  resource : WorkbenchOfflineArtifactBundleResource,
) -> (WorkbenchOfflineArtifactBundle, String) {
  match
    store.lookup_export(
      resource.project_revision,
      resource.report_sequence,
      resource.source_session_id,
      resource.bundle_integrity_digest,
    ) {
    Found(bundle, text) => (bundle, text)
    StaleContext => abort("bundle test export was stale")
    NotFound => abort("bundle test export was missing")
  }
}

///|
fn bundle_test_large_text(byte_count : Int) -> String {
  let builder = StringBuilder::new()
  for _ in 0..<byte_count {
    builder.write_char('x')
  }
  builder.to_string()
}

///|
test "bundle store starts empty and invalid generate is non-mutating" {
  let store = WorkbenchOfflineArtifactBundleStore::new(
    project_id="iso.demo.axis",
    project_revision=1,
  )
  let initial = store.resource()
  assert_eq(initial.status, "empty")
  assert_true(initial.passes_no_live_boundary())
  let invalid = workbench_offline_artifact_bundle_invalid_generate_json_response(
    store,
  )
  assert_eq(invalid.status, "invalid-json")
  assert_eq(invalid.http_status, 400)
  assert_eq(invalid.resource.status, "empty")
}

///|
test "generation is deterministic idempotent and context-bound" {
  let (project, document, report_export, report_text) = bundle_test_sources()
  let request = bundle_test_request(report_export)
  let store = WorkbenchOfflineArtifactBundleStore::new(
    project_id=project.id,
    project_revision=1,
  )
  let created = store.generate(
    request, document, project, report_export, report_text,
  )
  assert_eq(created.status, "created")
  assert_eq(created.http_status, 201)
  assert_true(created.created)
  assert_true(created.resource.integrity_verified)
  assert_true(created.resource.passes_no_live_boundary())
  let (bundle, text) = bundle_test_export_text(store, created.resource)
  assert_true(bundle.passes_no_live_boundary())
  assert_eq(bundle.manifest.member_count, 3)
  assert_eq(bundle.manifest.members[0].path, "project/project.json")
  assert_eq(bundle.manifest.members[1].path, "plan/run-test-plan.txt")
  assert_eq(
    bundle.manifest.members[2].path,
    "reports/commissioning-report.json",
  )
  assert_true(text.contains("isoproject.workbench.offline-artifact-bundle.v1"))
  let repeated = store.generate(
    request, document, project, report_export, report_text,
  )
  assert_eq(repeated.status, "idempotent")
  assert_eq(repeated.http_status, 200)
  let store_again = WorkbenchOfflineArtifactBundleStore::new(
    project_id=project.id,
    project_revision=1,
  )
  let created_again = store_again.generate(
    request, document, project, report_export, report_text,
  )
  let (_, text_again) = bundle_test_export_text(
    store_again,
    created_again.resource,
  )
  assert_eq(text_again, text)
  assert_true(
    store.lookup_export(1, 1, report_export.report.runner_session_id, "wrong")
    is StaleContext,
  )
}

///|
test "roundtrip verification is pure and rejects tampering" {
  let (project, document, report_export, report_text) = bundle_test_sources()
  let store = WorkbenchOfflineArtifactBundleStore::new(
    project_id=project.id,
    project_revision=1,
  )
  let created = store.generate(
    bundle_test_request(report_export),
    document,
    project,
    report_export,
    report_text,
  )
  let (bundle, text) = bundle_test_export_text(store, created.resource)
  let verified = store.verify(text, document, project)
  assert_eq(verified.status, "verified")
  assert_eq(verified.http_status, 200)
  assert_true(verified.integrity_verified)
  let before = store.resource()
  let tampered = {
    ..bundle,
    payload: {
      ..bundle.payload,
      run_test_plan_text: bundle.payload.run_test_plan_text + "tampered\n",
    },
  }
  let rejected = store.verify(tampered.to_json_text(), document, project)
  assert_eq(rejected.status, "tampered")
  assert_eq(rejected.http_status, 422)
  assert_false(rejected.integrity_verified)
  assert_true(store.resource() == before)
}

///|
test "valid old revision bundle is stale against a new project revision" {
  let (project, document, report_export, report_text) = bundle_test_sources()
  let old_store = WorkbenchOfflineArtifactBundleStore::new(
    project_id=project.id,
    project_revision=1,
  )
  let created = old_store.generate(
    bundle_test_request(report_export),
    document,
    project,
    report_export,
    report_text,
  )
  let (_, text) = bundle_test_export_text(old_store, created.resource)
  let new_store = WorkbenchOfflineArtifactBundleStore::new(
    project_id=project.id,
    project_revision=2,
  )
  assert_true(
    new_store.lookup_export(1, 1, "bundle-test-session-1", "old-digest")
    is StaleContext,
  )
  let new_document = { ..document, project_revision: 2 }
  let stale = new_store.verify(text, new_document, project)
  assert_eq(stale.status, "stale-context")
  assert_eq(stale.http_status, 409)
  assert_eq(new_store.resource().status, "empty")
}

///|
test "verify distinguishes malformed and oversized input" {
  let (project, document, _, _) = bundle_test_sources()
  let store = WorkbenchOfflineArtifactBundleStore::new(
    project_id=project.id,
    project_revision=1,
  )
  let malformed = store.verify("{", document, project)
  assert_eq(malformed.status, "invalid-json")
  assert_eq(malformed.http_status, 400)
  let oversized = store.verify(
    bundle_test_large_text(
      workbench_offline_artifact_bundle_wire_byte_capacity() + 1,
    ),
    document,
    project,
  )
  assert_eq(oversized.status, "too-large")
  assert_eq(oversized.http_status, 413)
}

///|
test "export clone does not expose store-owned member arrays" {
  let (project, document, report_export, report_text) = bundle_test_sources()
  let store = WorkbenchOfflineArtifactBundleStore::new(
    project_id=project.id,
    project_revision=1,
  )
  let created = store.generate(
    bundle_test_request(report_export),
    document,
    project,
    report_export,
    report_text,
  )
  let (bundle, _) = bundle_test_export_text(store, created.resource)
  bundle.manifest.members.clear()
  let (after, _) = bundle_test_export_text(store, created.resource)
  assert_eq(after.manifest.members.length(), 3)
}
