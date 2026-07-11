///|
fn backend_contract_trace_event(
  event_id : Int,
  label : String,
  direction : String,
  node_id? : String = "controller",
  vtime_ns? : String = "0",
  raw_ns? : String = "0",
  payload_digest? : Int,
  parent_id? : Int,
) -> @contract_monitor.WorkbenchContractTraceEventInput {
  {
    event_id,
    parent_id,
    vtime_ns,
    clock_domain: "sim",
    raw_ns,
    node_id,
    medium_id: "trace",
    channel_id: None,
    direction,
    payload_digest,
    rng_step: event_id,
    seed: 42,
    backend: "sim-native",
    label,
  }
}

///|
fn backend_positive_contract_request(
  monitor_sequence : Int,
) -> @contract_monitor.WorkbenchContractTraceRequest {
  @contract_monitor.WorkbenchContractTraceRequest::make(
    project_id="iso.demo.axis",
    asset_id="axis-object-contracts",
    source_id="runner",
    source_session_id="session-1",
    runtime_sequence=1,
    monitor_sequence~,
    observed_at_ns=monitor_sequence.to_string() + "000000",
    events=[
      backend_contract_trace_event(1, "axis.lifecycle.enable", "tx"),
      backend_contract_trace_event(
        2,
        "axis.statusword.ack",
        "rx",
        vtime_ns="100",
        raw_ns="100",
        payload_digest=10,
        parent_id=1,
      ),
      backend_contract_trace_event(
        3,
        "axis.target_position.command",
        "tx",
        vtime_ns="200",
        raw_ns="200",
        payload_digest=123,
        parent_id=2,
      ),
      backend_contract_trace_event(
        4,
        "axis.actual_position.signal",
        "rx",
        vtime_ns="300",
        raw_ns="300",
        payload_digest=120,
        parent_id=3,
      ),
    ],
  )
}

///|
fn accept_backend_runtime(store : @runtime.WorkbenchRuntimeStore) -> Unit {
  let request = @runtime.WorkbenchRuntimeObservationRequest::make(
    project_id="iso.demo.axis",
    source_id="runner",
    source_kind="simulation",
    source_session_id="session-1",
    source_status="connected",
    sequence=1,
    observed_at_ns="1000000",
    tasks=[
      @runtime.WorkbenchRuntimeTaskInput::make(
        task_id="fast-cycle",
        status="running",
        cycle_count=12,
        last_period_ns="1000000",
        max_jitter_ns="500",
        observation_age_ns="1000",
      ),
    ],
  )
  if store.ingest(request).status != "accepted" {
    abort("backend runtime fixture was not accepted")
  }
}

///|
test "plan endpoint preserves no-live boundary" {
  let body = workbench_backend_plan_text(workbench_backend_config())
  assert_true(body.contains("schema=isoproject.workbench-backend.plan-api.v1"))
  assert_true(body.contains("schema=isoproject.workbench-server-plan.v1"))
  assert_true(body.contains("server_executes_live_io_now=false"))
  assert_true(body.contains("live_evidence_claim=false"))
}

///|
test "backend dispatch and browser bootstrap use the shared API inventory" {
  let manifest = @shared.workbench_api_contract_manifest()
  assert_true(manifest.passes_no_live_boundary())
  let contract_js = workbench_backend_contract_js()
  assert_true(contract_js.contains("IsoProjectWorkbenchApiContract"))
  assert_true(contract_js.contains("IsoProjectWorkbenchApiRequests"))
  assert_true(contract_js.contains("projectActivate"))
  assert_true(contract_js.contains("commissioningReportGenerate"))
  assert_true(contract_js.contains("offlineArtifactBundleGenerate"))
  let manifest_text = @shared.workbench_api_contract_manifest_json()
  assert_true(manifest_text.contains("\"endpoint_count\":33"))
  assert_true(manifest_text.contains("\"id\":\"project-activate\""))
  assert_true(manifest_text.contains("\"id\":\"project-artifact-import\""))
  assert_true(manifest_text.contains("\"server_opens_nic_now\":false"))
  let get : @http.Request = {
    meth: Get,
    path: @shared.ProjectTree.path(),
    headers: {},
  }
  let post : @http.Request = {
    meth: Post,
    path: @shared.RuntimeRunnerStart.path(),
    headers: {},
  }
  assert_eq(workbench_backend_http_method(get), "GET")
  assert_eq(workbench_backend_http_method(post), "POST")
  assert_true(
    @shared.workbench_api_endpoint_for_request(
      workbench_backend_http_method(get),
      get.path,
    )
    is Some(@shared.ProjectTree),
  )
  assert_true(
    @shared.workbench_api_endpoint_for_request(
      workbench_backend_http_method(post),
      post.path,
    )
    is Some(@shared.RuntimeRunnerStart),
  )
  assert_true(workbench_backend_api_status_allowed(@shared.ProjectPreview, 413))
  assert_false(
    workbench_backend_api_status_allowed(@shared.ProjectPreview, 409),
  )
  assert_true(
    workbench_backend_api_status_allowed(@shared.ProjectArtifactImport, 413),
  )
  assert_true(
    workbench_backend_api_status_allowed(@shared.RuntimeRunnerStream, 101),
  )
  assert_true(
    @shared.workbench_api_endpoint_for_request(
      "POST", "/api/commissioning/reports",
    )
    is Some(@shared.CommissioningReportGenerate),
  )
  assert_true(
    @shared.workbench_api_endpoint_for_request(
      "GET", "/api/commissioning/reports/export?project_revision=1&sequence=7&source_session_id=session-1",
    )
    is Some(@shared.CommissioningReportExport),
  )
  assert_true(
    @shared.workbench_api_endpoint_for_request(
      "POST", "/api/commissioning/artifacts/verify",
    )
    is Some(@shared.CommissioningArtifactBundleVerify),
  )
  assert_true(
    @shared.workbench_api_endpoint_for_request(
      "POST", "/api/project/document/import-artifact",
    )
    is Some(@shared.ProjectArtifactImport),
  )
  assert_eq(
    runner_stream_query_text(
      "/api/commissioning/artifacts/export?bundle_integrity_digest=123%3A45&source_session_id=session%2Fone",
      "bundle_integrity_digest",
    ),
    "123:45",
  )
  assert_eq(
    runner_stream_query_text(
      "/api/commissioning/artifacts/export?bundle_integrity_digest=123%3A45&source_session_id=session%2Fone",
      "source_session_id",
    ),
    "session/one",
  )
  assert_true(workbench_frontend_js.contains("method: endpoint.http_method"))
  assert_true(
    workbench_frontend_js.contains(
      "headers[\"Content-Type\"] = endpoint.request_media_type",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "endpoint.status_codes.includes(response.status)",
    ),
  )
  assert_false(workbench_frontend_js.contains("method: \"POST\""))
}

///|
test "readonly project and task resources preserve not observed boundary" {
  let fixture = workbench_backend_project()
  let project = workbench_backend_project_tree_json(fixture)
  let tasks = workbench_backend_tasks_json(fixture)
  assert_true(project.contains("isoproject.workbench.project-tree.v1"))
  assert_true(project.contains("\"project_id\":\"iso.demo.axis\""))
  assert_true(project.contains("\"live_observed\":false"))
  assert_true(tasks.contains("isoproject.workbench.tasks.v1"))
  assert_true(tasks.contains("\"runtime_status\":\"not-observed\""))
  assert_true(tasks.contains("\"running_count\":0"))
  assert_true(tasks.contains("\"live_observed\":false"))
}

///|
test "runtime resources start not observed and unverified" {
  let store = workbench_backend_runtime_store(workbench_backend_project())
  let snapshot = store.snapshot()
  let diagnostics = store.diagnostics()
  let evidence = store.evidence()
  let resources = store.resources()
  assert_eq(snapshot.project_id, "iso.demo.axis")
  assert_eq(snapshot.sequence, 0)
  assert_eq(snapshot.not_observed_count, 1)
  assert_true(snapshot.passes_no_evidence_boundary())
  assert_true(diagnostics.passes_no_evidence_boundary())
  assert_true(evidence.passes_no_evidence_boundary())
  assert_true(resources.passes_no_evidence_boundary())
  assert_eq(resources.sequence, 0)
  assert_true(snapshot.to_json_text().contains("runtime_observation_verified"))
  assert_true(evidence.to_json_text().contains("\"verified_count\":0"))
}

///|
test "contract monitor starts configured not observed and unverified" {
  let store = workbench_backend_contract_monitor_store(
    workbench_backend_project(),
  )
  let resource = store.resource()
  assert_eq(resource.status, "not-observed")
  assert_eq(resource.project_id, "iso.demo.axis")
  assert_eq(resource.asset_id, "axis-object-contracts")
  assert_eq(resource.object_count, 4)
  assert_eq(resource.binding_count, 5)
  assert_eq(resource.covered_object_count, 0)
  assert_true(
    resource.objects.any(object => {
      object.id == "axis.target_position" &&
      object.timeout_action == "hold_last"
    }),
  )
  assert_true(resource.passes_no_live_boundary())
}

///|
test "runner resource starts idle and stream cursor is bounded" {
  let store = workbench_backend_runner_store(workbench_backend_project(), 1)
  let resource = store.resource()
  assert_eq(resource.status, "idle")
  assert_eq(resource.project_id, "iso.demo.axis")
  assert_eq(resource.adapter, "cia402-scenario-loop")
  assert_eq(resource.project_revision, 1)
  assert_true(resource.passes_no_live_boundary())
  assert_eq(runner_stream_cursor("/api/runtime/runner/stream"), 0)
  assert_eq(runner_stream_cursor("/api/runtime/runner/stream?after=17"), 17)
  assert_eq(
    runner_stream_cursor("/api/runtime/runner/stream?ignored=x&after=29&tail=y"),
    29,
  )
  assert_eq(runner_stream_cursor("/api/runtime/runner/stream?after=-1"), 0)
  assert_eq(runner_stream_cursor("/api/runtime/runner/stream?after=bad"), 0)
  assert_eq(
    runner_stream_revision("/api/runtime/runner/stream?after=17&revision=3"),
    3,
  )
  assert_eq(runner_stream_revision("/api/runtime/runner/stream"), 0)
}

///|
test "project preview content length preflight is bounded" {
  let at_capacity : @http.Request = {
    meth: Post,
    path: "/api/project/document/preview",
    headers: { "content-length": "65536" },
  }
  let above_capacity : @http.Request = {
    meth: Post,
    path: "/api/project/document/preview",
    headers: { "content-length": "65537" },
  }
  let chunked : @http.Request = {
    meth: Post,
    path: "/api/project/document/preview",
    headers: { "transfer-encoding": "chunked" },
  }
  assert_false(request_declared_body_exceeds(at_capacity, 65_536))
  assert_true(request_declared_body_exceeds(above_capacity, 65_536))
  assert_false(request_declared_body_exceeds(chunked, 65_536))
}

///|
async test "project preview reader stops at capacity plus one" {
  @async.with_task_group(root => {
    let (reader, writer) = @io.pipe()
    defer reader.close()
    root.spawn_bg(() => {
      defer writer.close()
      writer.write(b"abcd")
    })
    match read_bounded_request_text(reader, 4) {
      Text(text) => assert_eq(text, "abcd")
      _ => abort("at-capacity request was not retained")
    }
  })
  @async.with_task_group(root => {
    let (reader, writer) = @io.pipe()
    defer reader.close()
    root.spawn_bg(() => {
      defer writer.close()
      writer.write(b"abcde")
    })
    match read_bounded_request_text(reader, 4) {
      TooLarge(observed) => assert_eq(observed, 5)
      _ => abort("capacity-plus-one request was not rejected")
    }
  })
  @async.with_task_group(root => {
    let (reader, writer) = @io.pipe()
    defer reader.close()
    defer writer.close()
    root.spawn_bg(() => writer.write(b"abcde"))
    match read_bounded_request_text(reader, 4) {
      TooLarge(observed) => assert_eq(observed, 5)
      _ =>
        abort("stalled oversized request did not return at capacity plus one")
    }
  })
}

///|
test "runtime handler maps invalid validation accepted and stale states" {
  let store = workbench_backend_runtime_store(workbench_backend_project())
  let invalid = workbench_runtime_response_from_text(store, "{")
  assert_eq(invalid.http_status, 400)
  assert_eq(invalid.status, "invalid-json")
  let invalid_source = @runtime.WorkbenchRuntimeObservationRequest::make(
    project_id="iso.demo.axis",
    source_id="runner",
    source_kind="simulation",
    source_session_id="session-1",
    source_status="connected",
    sequence=1,
    observed_at_ns="1000000",
    tasks=[
      @runtime.WorkbenchRuntimeTaskInput::make(
        task_id="fast-cycle",
        status="not-observed",
      ),
    ],
  )
  let validation = workbench_runtime_response_from_text(
    store,
    invalid_source.to_json_text(),
  )
  assert_eq(validation.http_status, 422)
  assert_eq(validation.status, "validation-error")
  let request = @runtime.WorkbenchRuntimeObservationRequest::make(
    project_id="iso.demo.axis",
    source_id="runner",
    source_kind="simulation",
    source_session_id="session-1",
    source_status="connected",
    sequence=1,
    observed_at_ns="1000000",
    tasks=[
      @runtime.WorkbenchRuntimeTaskInput::make(
        task_id="fast-cycle",
        status="running",
        cycle_count=12,
        last_period_ns="1000000",
        max_jitter_ns="500",
        observation_age_ns="1000",
      ),
    ],
    diagnostics=[
      @runtime.WorkbenchRuntimeDiagnosticInput::make(
        id="backend-diag",
        severity="info",
        code="runner-connected",
        task_id="fast-cycle",
        message="runner observation accepted",
        observed_at_ns="999000",
      ),
    ],
    artifacts=[
      @runtime.WorkbenchRuntimeArtifactInput::make(
        id="backend-trace",
        kind="trace",
        status="reported",
        route="_build/runtime/backend-trace.json",
      ),
    ],
  )
  let accepted = workbench_runtime_response_from_text(
    store,
    request.to_json_text(),
  )
  assert_eq(accepted.http_status, 202)
  assert_eq(accepted.status, "accepted")
  assert_eq(store.snapshot().running_count, 1)
  assert_eq(store.diagnostics().event_count, 1)
  assert_eq(store.evidence().reported_count, 1)
  assert_true(store.snapshot().passes_no_evidence_boundary())
  assert_true(store.evidence().passes_no_evidence_boundary())
  let before = store.resources()
  let invalid_after_state = workbench_runtime_response_from_text(store, "{")
  assert_eq(invalid_after_state.http_status, 400)
  assert_true(store.resources() == before)
  let validation_after_state = workbench_runtime_response_from_text(
    store,
    invalid_source.to_json_text(),
  )
  assert_eq(validation_after_state.http_status, 422)
  assert_true(store.resources() == before)
  let stale = workbench_runtime_response_from_text(
    store,
    request.to_json_text(),
  )
  assert_eq(stale.http_status, 409)
  assert_eq(stale.status, "stale-sequence")
  assert_true(store.resources() == before)
}

///|
test "contract monitor handler binds runtime and preserves accepted state" {
  let fixture = workbench_backend_project()
  let runtime_store = workbench_backend_runtime_store(fixture)
  let monitor_store = workbench_backend_contract_monitor_store(fixture)
  let invalid = workbench_contract_monitor_response_from_text(
    monitor_store, runtime_store, "{",
  )
  assert_eq(invalid.http_status, 400)
  let request = backend_positive_contract_request(1)
  let before_runtime = workbench_contract_monitor_response_from_text(
    monitor_store,
    runtime_store,
    request.to_json_text(),
  )
  assert_eq(before_runtime.http_status, 422)
  assert_true(
    before_runtime.issues.any(issue => {
      issue.contains("runtime snapshot has not been observed")
    }),
  )
  accept_backend_runtime(runtime_store)
  let accepted = workbench_contract_monitor_response_from_text(
    monitor_store,
    runtime_store,
    request.to_json_text(),
  )
  assert_eq(accepted.http_status, 202)
  assert_eq(accepted.status, "accepted")
  assert_eq(monitor_store.resource().status, "pass")
  assert_eq(monitor_store.resource().covered_object_count, 4)
  let populated = monitor_store.resource()
  let invalid_after = workbench_contract_monitor_response_from_text(
    monitor_store, runtime_store, "{",
  )
  assert_eq(invalid_after.http_status, 400)
  assert_true(monitor_store.resource() == populated)
  let stale = workbench_contract_monitor_response_from_text(
    monitor_store,
    runtime_store,
    request.to_json_text(),
  )
  assert_eq(stale.http_status, 409)
  assert_true(monitor_store.resource() == populated)
  let violating = @contract_monitor.WorkbenchContractTraceRequest::make(
    project_id="iso.demo.axis",
    asset_id="axis-object-contracts",
    source_id="runner",
    source_session_id="session-1",
    runtime_sequence=1,
    monitor_sequence=2,
    observed_at_ns="2000000",
    events=[
      backend_contract_trace_event(
        9,
        "axis.target_position.command",
        "tx",
        node_id="remote",
        raw_ns="2000001",
        payload_digest=1000001,
      ),
    ],
    timeout_actions=[
      @contract_monitor.WorkbenchContractTimeoutActionInput::make(
        object_id="axis.target_position",
        trigger_event_id=9,
        action="hold_last",
      ),
    ],
  )
  let evaluated = workbench_contract_monitor_response_from_text(
    monitor_store,
    runtime_store,
    violating.to_json_text(),
  )
  assert_eq(evaluated.http_status, 202)
  let resource = monitor_store.resource()
  assert_eq(resource.status, "fail")
  assert_eq(resource.violation_count, 4)
  assert_eq(resource.timeout_action_matched_count, 1)
  assert_true(resource.passes_no_live_boundary())
}

///|
test "project activation replaces every project-dependent backend store" {
  let state = WorkbenchBackendProjectState::new(workbench_backend_project())
  let current = state.document_store.current()
  assert_eq(current.project_revision, 1)
  accept_backend_runtime(state.runtime_store)
  let monitor_response = state.contract_monitor_store.ingest(
    backend_positive_contract_request(1),
    state.runtime_store.snapshot(),
  )
  assert_eq(monitor_response.status, "accepted")
  assert_eq(state.runtime_store.snapshot().sequence, 1)
  assert_eq(state.contract_monitor_store.resource().monitor_sequence, 1)

  let preview = state.document_store.preview(current.document_text)
  assert_eq(preview.status, "preview-ready")
  let activated = state.activate(
    @shared.WorkbenchProjectActivateRequest::make(
      preview_sequence=preview.preview_sequence,
      preview_digest=preview.document_digest,
    ),
    "",
  )
  assert_eq(activated.status, "activated")
  assert_eq(activated.current.project_revision, 2)
  assert_true(activated.project_tree_reset)
  assert_true(activated.runtime_store_reset)
  assert_true(activated.contract_monitor_reset)
  assert_true(activated.runner_store_reset)
  assert_true(activated.report_store_reset)
  assert_true(activated.artifact_bundle_store_reset)
  assert_eq(state.runtime_store.snapshot().sequence, 0)
  assert_eq(state.runtime_store.snapshot().project_id, "iso.demo.axis")
  assert_eq(state.contract_monitor_store.resource().monitor_sequence, 0)
  assert_eq(state.runner_store.resource().project_revision, 2)
  assert_eq(state.runner_store.resource().status, "idle")
  assert_eq(state.report_store.collection().project_revision, 2)
  assert_eq(state.report_store.collection().report_count, 0)
  assert_eq(state.artifact_bundle_store.resource().project_revision, 2)
  assert_eq(state.artifact_bundle_store.resource().status, "empty")
  assert_true(
    workbench_backend_project_tree_json(state.document_store.project()).contains(
      "\"project_id\":\"iso.demo.axis\"",
    ),
  )

  let invalid = @document.workbench_project_activation_invalid_json_response(
    state.document_store,
  )
  assert_eq(invalid.status, "invalid-json")
  assert_eq(invalid.http_status, 400)
  assert_eq(invalid.current.project_revision, 2)
  assert_true(invalid.passes_no_live_boundary())
}

///|
fn backend_artifact_import_test_text(supported : Bool) -> String {
  let bundle : @artifact_bundle.WorkbenchOfflineArtifactBundle = {
    schema: if supported {
      "isoproject.workbench.offline-artifact-bundle.v1"
    } else {
      "unsupported.bundle.v1"
    },
    manifest: {
      schema: "isoproject.workbench.offline-artifact-manifest.v1",
      project_id: "iso.detached",
      project_revision: 7,
      project_document_digest: "digest",
      plan_id: "plan",
      plan_seed: 1,
      report_sequence: 1,
      report_digest: "report",
      source_session_id: "session",
      bundle_sequence: 1,
      member_count: 0,
      payload_byte_count: 0,
      bundle_integrity_digest: "bundle",
      members: [],
      commissioning_complete: false,
      runtime_observation_verified: false,
      trace_source_verified: false,
      live_evidence_claim: false,
    },
    payload: {
      project_document_text: "",
      run_test_plan_text: "",
      commissioning_report_export_text: "",
    },
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
  }
  bundle.to_json_text()
}

///|
test "all rejected artifact imports preserve the latest project preview" {
  let state = WorkbenchBackendProjectState::new(workbench_backend_project())
  let active = state.document_store.current()
  let preview = state.document_store.preview(active.document_text)
  assert_true(preview.activation_ready)
  let rejected = [
    ("{", "invalid-json", 400),
    (backend_artifact_import_test_text(false), "unsupported-schema", 422),
    (backend_artifact_import_test_text(true), "tampered", 422),
  ]
  for item in rejected {
    let (text, status, http_status) = item
    let response = workbench_project_artifact_import_response(
      state.document_store,
      text,
    )
    assert_eq(response.status, status)
    assert_eq(response.http_status, http_status)
    assert_true(response.preview is None)
    assert_true(response.passes_no_live_boundary())
  }
  let oversized = workbench_project_artifact_import_too_large_response(
    state.document_store,
  )
  assert_eq(oversized.status, "too-large")
  assert_eq(oversized.http_status, 413)
  assert_true(oversized.preview is None)
  assert_true(oversized.passes_no_live_boundary())
  let activated = state.document_store.activate(
    @shared.WorkbenchProjectActivateRequest::make(
      preview_sequence=preview.preview_sequence,
      preview_digest=preview.document_digest,
    ),
  )
  assert_true(activated.response.activated)
}

///|
test "browser shell loads runtime object contract and live action controls" {
  assert_true(workbench_index_html.contains("IsoProject Workbench"))
  assert_true(workbench_index_html.contains("id=\"project-tree\""))
  assert_true(workbench_index_html.contains("id=\"project-editor\""))
  assert_true(workbench_index_html.contains("id=\"project-open\""))
  assert_true(workbench_index_html.contains("id=\"project-import\""))
  assert_true(workbench_index_html.contains("id=\"project-artifact-file\""))
  assert_true(workbench_index_html.contains("id=\"project-import-source\""))
  assert_true(workbench_index_html.contains("id=\"project-import-context\""))
  assert_true(workbench_index_html.contains("id=\"project-preview\""))
  assert_true(workbench_index_html.contains("id=\"project-activate\""))
  assert_true(workbench_index_html.contains("id=\"project-lint\""))
  assert_true(workbench_index_html.contains("id=\"task-body\""))
  assert_true(workbench_index_html.contains("id=\"artifact-generate\""))
  assert_true(workbench_index_html.contains("id=\"artifact-download\""))
  assert_true(workbench_index_html.contains("id=\"artifact-verify\""))
  assert_true(workbench_index_html.contains("id=\"artifact-file\""))
  assert_true(workbench_index_html.contains("src=\"/workbench-contract.js\""))
  assert_true(workbench_index_html.contains("src=\"/workbench.js\""))
  assert_true(workbench_frontend_js.contains("IsoProjectWorkbenchApiContract"))
  assert_true(workbench_frontend_js.contains("function apiEndpoint"))
  assert_true(workbench_frontend_js.contains("IsoProjectWorkbenchApiRequests"))
  assert_true(workbench_frontend_js.contains("API_REQUESTS.projectActivate"))
  assert_true(workbench_frontend_js.contains("API_REQUESTS.runnerStart"))
  assert_true(workbench_frontend_js.contains("API_REQUESTS.liveAction"))
  assert_true(
    workbench_frontend_js.contains("API_REQUESTS.commissioningReportGenerate"),
  )
  assert_true(
    workbench_frontend_js.contains("API_REQUESTS.offlineArtifactBundleGenerate"),
  )
  assert_true(workbench_frontend_js.contains("fetchArtifacts()"))
  assert_true(workbench_frontend_js.contains("applyArtifacts(artifacts"))
  assert_true(
    workbench_frontend_js.contains(
      "resource.bundle_sequence < state.artifacts.bundle_sequence",
    ),
  )
  assert_true(
    workbench_frontend_js.contains("OPERATION_GUARDS.artifactCurrent"),
  )
  assert_true(
    workbench_frontend_js.contains(
      "if (!commissioningReportOperationCurrent(operationEpoch, reportIdentity)) return;\n    const value = await response.json();\n    if (!commissioningReportOperationCurrent(operationEpoch, reportIdentity)) return",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "const blob = await response.blob();\n    if (!offlineArtifactOperationCurrent(operationEpoch, identity)) return",
    ),
  )
  assert_true(workbench_frontend_js.contains("if (file.size > 262144)"))
  assert_true(
    workbench_frontend_js.contains(
      "} catch (error) {\n    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;\n    state.runtimeError = true",
    ),
  )
  assert_true(workbench_frontend_js.contains("projectEpoch"))
  assert_true(
    workbench_frontend_js.contains(
      "OPERATION_GUARDS.epochCurrent(state.projectEpoch, expectedEpoch)",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "resource.next_report_sequence < state.reports.next_report_sequence",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "project_revision: String(current.project_revision)",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "source_session_id: current.runner_session_id",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "state.loading || state.interfaceLoading || state.projectDocumentBusy",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "const blob = await response.blob();\n    if (!commissioningReportOperationCurrent(operationEpoch, reportIdentity)) return",
    ),
  )
  assert_true(workbench_frontend_js.contains("fetchResource(\"project-tree\")"))
  assert_true(workbench_frontend_js.contains("apiFetch(\"project-preview\""))
  assert_true(
    workbench_frontend_js.contains("apiFetch(\"project-artifact-import\""),
  )
  assert_true(workbench_frontend_js.contains("apiFetch(\"project-activate\""))
  assert_true(
    workbench_frontend_js.contains(
      "if (file.size > 262144) {\n    setStatus(\"Offline artifact bundle exceeds the 262144-byte import limit\"",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "const text = await readProjectFile(file);\n    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return;\n    const response = await apiFetch(\"project-artifact-import\"",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "const value = await response.json();\n    if (!OPERATION_GUARDS.epochCurrent(state.projectEpoch, operationEpoch)) return",
    ),
  )
  assert_true(workbench_frontend_js.contains("state.projectImport = null"))
  assert_true(workbench_frontend_js.contains("readProjectFile"))
  assert_true(
    workbench_frontend_js.contains("state.projectDocument.project_revision"),
  )
  assert_false(workbench_frontend_js.contains("preview_sequence:"))
  assert_false(workbench_frontend_js.contains("interface_name:"))
  assert_true(workbench_frontend_js.contains("&revision=${revision}"))
  assert_true(
    workbench_frontend_js.contains(
      "value.project_revision !== state.projectDocument?.project_revision",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "const revisionChanged = state.runner?.project_revision !== resource.project_revision",
    ),
  )
  assert_true(workbench_frontend_js.contains("fetchResource(\"tasks\")"))
  assert_true(
    workbench_frontend_js.contains("fetchResource(\"runtime-resources\")"),
  )
  assert_false(workbench_frontend_js.contains("/api/runtime/snapshot"))
  assert_false(workbench_frontend_js.contains("/api/runtime/diagnostics"))
  assert_false(workbench_frontend_js.contains("/api/runtime/evidence"))
  assert_true(workbench_frontend_js.contains("runtime_status"))
  assert_true(workbench_index_html.contains("Not observed"))
  assert_true(workbench_index_html.contains("id=\"live-interface\""))
  assert_true(workbench_index_html.contains("id=\"live-confirm\""))
  assert_true(workbench_index_html.contains("id=\"allow-live\""))
  assert_true(workbench_index_html.contains("id=\"npcap-interface-options\""))
  assert_true(workbench_index_html.contains("id=\"refresh-interfaces\""))
  assert_true(
    workbench_index_html.contains("id=\"interface-discovery-status\""),
  )
  assert_true(workbench_index_html.contains("id=\"interface-discovery-count\""))
  assert_true(
    workbench_index_html.contains("id=\"interface-discovery-sequence\""),
  )
  assert_true(workbench_frontend_js.contains("fetchResource(\"interfaces\")"))
  assert_true(workbench_frontend_js.contains("apiPath(\"interfaces-refresh\")"))
  assert_true(
    workbench_frontend_js.contains("interface discovery boundary mismatch"),
  )
  assert_true(workbench_frontend_js.contains("selectedInterfaceObserved()"))
  assert_true(
    workbench_frontend_js.contains(
      "if (state.loading || state.interfaceLoading || state.actionBusy) return",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "Sequence is process-local; mutual exclusion handles in-process refresh ordering",
    ),
  )
  assert_false(
    workbench_frontend_js.contains("incomingSequence >= currentSequence"),
  )
  assert_true(
    workbench_index_html.contains("data-action-endpoint=\"profinet-scan\""),
  )
  assert_true(
    workbench_index_html.contains("data-action-endpoint=\"moonecat-scan\""),
  )
  assert_true(
    workbench_index_html.contains("data-action-endpoint=\"live-commissioning\""),
  )
  assert_true(
    workbench_index_html.contains(
      "data-action-endpoint=\"diagnostics-capture\"",
    ),
  )
  assert_true(workbench_frontend_js.contains("actionBusy"))
  assert_true(workbench_frontend_js.contains("AbortController"))
  assert_true(workbench_frontend_js.contains("timed out after"))
  assert_true(workbench_frontend_js.contains("command_handoff_ready"))
  assert_true(workbench_frontend_js.contains("server_opens_nic_now"))
  assert_true(workbench_frontend_js.contains("live_evidence_claim"))
  assert_true(workbench_index_html.contains("data-monitor-view=\"tasks\""))
  assert_true(workbench_index_html.contains("data-monitor-view=\"objects\""))
  assert_true(workbench_index_html.contains("data-monitor-view=\"runner\""))
  assert_true(
    workbench_index_html.contains("data-monitor-view=\"diagnostics\""),
  )
  assert_true(workbench_index_html.contains("data-monitor-view=\"evidence\""))
  assert_true(workbench_index_html.contains("data-monitor-view=\"reports\""))
  assert_true(workbench_index_html.contains("id=\"diagnostic-body\""))
  assert_true(workbench_index_html.contains("id=\"evidence-body\""))
  assert_true(workbench_index_html.contains("id=\"report-body\""))
  assert_true(workbench_index_html.contains("id=\"report-generate\""))
  assert_true(workbench_index_html.contains("id=\"report-download\""))
  assert_true(
    workbench_frontend_js.contains("apiFetch(\"commissioning-report-generate\""),
  )
  assert_true(
    workbench_frontend_js.contains("apiFetch(\"commissioning-report-export\""),
  )
  assert_true(workbench_frontend_js.contains("URL.createObjectURL"))
  assert_true(workbench_index_html.contains("id=\"contract-object-body\""))
  assert_true(workbench_index_html.contains("id=\"contract-violation-body\""))
  assert_true(workbench_index_html.contains("id=\"contract-action-body\""))
  assert_true(workbench_index_html.contains("id=\"contract-binding-count\""))
  assert_true(workbench_index_html.contains("id=\"contract-trace-count\""))
  assert_true(workbench_index_html.contains("id=\"contract-checked-count\""))
  assert_true(workbench_index_html.contains("id=\"contract-action-detail\""))
  assert_true(workbench_index_html.contains("id=\"contract-monitor-sequence\""))
  assert_true(workbench_index_html.contains("id=\"contract-trust\""))
  assert_true(workbench_index_html.contains("id=\"runner-seed\""))
  assert_true(workbench_index_html.contains("id=\"runner-variant\""))
  assert_true(workbench_index_html.contains("id=\"runner-pace\""))
  assert_true(workbench_index_html.contains("id=\"runner-start\""))
  assert_true(workbench_index_html.contains("id=\"runner-stop\""))
  assert_true(workbench_index_html.contains("id=\"runner-event-body\""))
  assert_true(workbench_index_html.contains("height: 100vh"))
  assert_true(
    workbench_index_html.contains(
      ".workbench { height: auto; grid-template-rows: auto auto 34px; }",
    ),
  )
  assert_true(workbench_index_html.contains("id=\"runtime-source-status\""))
  assert_true(workbench_index_html.contains("id=\"runtime-observed-at\""))
  assert_true(
    workbench_frontend_js.contains("runtime resource sequence mismatch"),
  )
  assert_true(workbench_frontend_js.contains("window.setInterval"))
  assert_true(
    workbench_frontend_js.contains("fetchResource(\"runtime-runner\")"),
  )
  assert_true(workbench_frontend_js.contains("runtime-runner-start"))
  assert_true(workbench_frontend_js.contains("runtime-runner-stop"))
  assert_true(
    workbench_frontend_js.contains("apiPath(\"runtime-runner-stream\")"),
  )
  assert_true(
    workbench_frontend_js.contains("apiSchema(\"runtime-runner-stream\", 1)"),
  )
  assert_true(
    workbench_frontend_js.contains("apiSchema(\"runtime-runner-stream\", 0)"),
  )
  assert_true(workbench_frontend_js.contains("actual_runner_executed"))
  assert_true(workbench_frontend_js.contains("function runnerNeedsStream"))
  assert_true(
    workbench_frontend_js.contains(
      "if (state.runnerCursor < resource.newest_stream_sequence) return true",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "if (runnerNeedsStream()) window.setTimeout(connectRunnerStream, 250)",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "runnerIsActive(resource) && !state.runnerStreamTerminal",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "[\"completed\", \"failed\", \"stopped\"].includes(value.status)",
    ),
  )
  assert_true(workbench_frontend_js.contains("runnerSocketOpenCount += 1"))
  assert_true(workbench_frontend_js.contains("observation_age_ns"))
  assert_true(
    workbench_frontend_js.contains("fetchResource(\"runtime-contracts\")"),
  )
  assert_false(workbench_frontend_js.contains("/api/"))
  assert_false(workbench_frontend_js.contains("isoproject.workbench."))
  assert_true(workbench_frontend_js.contains("stale-runtime"))
  assert_true(workbench_frontend_js.contains("timeout_action"))
  assert_true(workbench_frontend_js.contains("trace_source_verified"))
  assert_true(workbench_frontend_js.contains("matched_trace_event_count"))
  assert_true(workbench_frontend_js.contains("unmatched_trace_event_count"))
  assert_true(workbench_frontend_js.contains("checked_event_count"))
  assert_true(
    workbench_frontend_js.contains("timeout_action_observation_count"),
  )
  assert_true(
    workbench_frontend_js.contains(
      "contract monitor does not match project resource",
    ),
  )
  assert_true(
    workbench_frontend_js.contains(
      "Runtime sequence ${resources.runtime.sequence} / contract monitor ${contractMonitor.monitor_sequence}",
    ),
  )
  assert_true(workbench_frontend_js.contains("textContent"))
}

///|
test "live action handler maps invalid no-live blocked and handoff states" {
  let interface_snapshot = workbench_backend_interface_store().snapshot()
  let invalid = workbench_live_action_response_from_text(
    @view.ProfinetScan,
    "{",
    interface_snapshot,
  )
  assert_eq(invalid.http_status, 400)
  assert_eq(invalid.status, "invalid-json")
  assert_true(invalid.passes_no_execution_boundary())
  let no_live = workbench_live_action_response_from_text(
    @view.MoonEcatScan,
    @shared.WorkbenchLiveActionRequest::make().to_json_text(),
    interface_snapshot,
  )
  assert_eq(no_live.http_status, 403)
  assert_eq(no_live.status, "refused")
  assert_true(no_live.passes_no_execution_boundary())
  let blocked = workbench_live_action_response_from_text(
    @view.DiagnosticsCapture,
    @shared.WorkbenchLiveActionRequest::make(allow_live=true).to_json_text(),
    interface_snapshot,
  )
  assert_eq(blocked.http_status, 422)
  assert_eq(blocked.gate_status, "blocked-missing-interface")
  assert_true(blocked.passes_no_execution_boundary())
  let iface = if interface_snapshot.interfaces.is_empty() {
    "\\Device\\NPF_{BACKEND_TEST}"
  } else {
    interface_snapshot.interfaces[0].name
  }
  let ready = workbench_live_action_response_from_text(
    @view.LiveCommissioning,
    @shared.WorkbenchLiveActionRequest::make(
      allow_live=true,
      interface_name=iface,
      confirm_interface_name=iface,
    ).to_json_text(),
    interface_snapshot,
  )
  assert_eq(ready.http_status, 202)
  assert_eq(ready.status, "handoff-ready")
  assert_true(ready.command_preview.contains("harness-exec"))
  assert_true(ready.route_may_open_nic_when_executed)
  assert_true(!ready.server_opens_nic_now)
  assert_eq(ready.interfaces_observed, interface_snapshot.contains_exact(iface))
  assert_true(ready.passes_no_execution_boundary())
}

///|
test "interfaces endpoint snapshot is read-only and refresh is explicit" {
  let store = workbench_backend_interface_store()
  let initial = store.snapshot()
  let first_get = workbench_backend_interfaces_json(store)
  let second_get = workbench_backend_interfaces_json(store)
  assert_eq(first_get, second_get)
  assert_eq(store.snapshot().sequence, initial.sequence)
  assert_true(first_get.contains("isoproject.workbench.npcap-interfaces.v1"))
  assert_true(initial.passes_no_open_boundary())
  let refreshed = workbench_backend_refresh_interfaces_json(store)
  let after = store.snapshot()
  assert_eq(after.sequence, initial.sequence + 1)
  assert_true(after.passes_no_open_boundary())
  assert_eq(refreshed, after.to_json_text())
}

///|
test "live route endpoint refuses even when plan is live ready" {
  let iface = "\\Device\\NPF_{ISOCHRONON_TEST}"
  let body = workbench_backend_live_route_refusal_text(
    workbench_backend_config(
      allow_live=true,
      interface_name=iface,
      confirm_interface_name=iface,
    ),
  )
  assert_true(body.contains("status=refused"))
  assert_true(body.contains("http_status=403"))
  assert_true(body.contains("deployment_status=live-ready"))
  assert_true(body.contains("server_route_may_open_nic_now=false"))
}

///|
test "backend config parses same live flags as CLI plan" {
  let config = parse_backend_config([
    "workbench_backend", "--host", "127.0.0.1", "--port", "8787", "--adapter", "npcap",
    "--iface", "\\Device\\NPF_{ISOCHRONON_TEST}", "--confirm-interface", "\\Device\\NPF_{ISOCHRONON_TEST}",
    "--artifact-dir", "_build/e5b", "--allow-live",
  ])
  assert_eq(config.workbench_config.port, 8787)
  assert_eq(config.workbench_config.adapter, "npcap")
  assert_true(config.workbench_config.allow_live)
  assert_eq(config.workbench_config.artifact_dir, "_build/e5b")
}
