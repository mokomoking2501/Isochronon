///|
fn runtime_store_fixture() -> WorkbenchRuntimeStore {
  WorkbenchRuntimeStore::new(@project.iso_project_fixture())
}

///|
fn task_input_fixture(
  task_id? : String = "fast-cycle",
  status? : String = "running",
  cycle_count? : Int = 42,
  last_period_ns? : String? = Some("1000000"),
  max_jitter_ns? : String? = Some("1200"),
  deadline_miss_count? : Int = 1,
  observation_age_ns? : String? = Some("3000"),
  error_message? : String = "",
) -> WorkbenchRuntimeTaskInput {
  {
    task_id,
    status,
    cycle_count,
    last_period_ns,
    max_jitter_ns,
    deadline_miss_count,
    observation_age_ns,
    error_message,
  }
}

///|
fn runtime_request(
  sequence : Int,
  tasks : Array[WorkbenchRuntimeTaskInput],
  project_id? : String = "iso.demo.axis",
  source_status? : String = "connected",
  diagnostics? : Array[WorkbenchRuntimeDiagnosticInput] = [],
  artifacts? : Array[WorkbenchRuntimeArtifactInput] = [],
) -> WorkbenchRuntimeObservationRequest {
  WorkbenchRuntimeObservationRequest::make(
    project_id~,
    source_id="sim-runner",
    source_kind="simulation",
    source_session_id="session-1",
    source_status~,
    sequence~,
    observed_at_ns=sequence.to_string() + "000000",
    tasks~,
    diagnostics~,
    artifacts~,
  )
}

///|
fn running_request(sequence : Int) -> WorkbenchRuntimeObservationRequest {
  runtime_request(sequence, [task_input_fixture()])
}

///|
fn populated_request(sequence : Int) -> WorkbenchRuntimeObservationRequest {
  runtime_request(
    sequence,
    [task_input_fixture()],
    diagnostics=[
      WorkbenchRuntimeDiagnosticInput::make(
        id="diag-current",
        severity="info",
        code="runner-current",
        task_id="fast-cycle",
        message="current runner observation",
        observed_at_ns=sequence.to_string() + "000000",
      ),
    ],
    artifacts=[
      WorkbenchRuntimeArtifactInput::make(
        id="trace-current",
        kind="trace",
        status="reported",
        route="_build/runtime/trace-current.json",
      ),
    ],
  )
}

///|
fn disconnected_request(sequence : Int) -> WorkbenchRuntimeObservationRequest {
  runtime_request(
    sequence,
    [
      task_input_fixture(
        status="not-observed",
        cycle_count=0,
        last_period_ns=None,
        max_jitter_ns=None,
        deadline_miss_count=0,
        observation_age_ns=None,
      ),
    ],
    source_status="disconnected",
  )
}

///|
fn response_has_issue(
  response : WorkbenchRuntimeIngestResponse,
  token : String,
) -> Bool {
  response.issues.any(fn(issue) { issue.contains(token) })
}

///|
test "runtime store starts configured and not observed" {
  let store = runtime_store_fixture()
  let snapshot = store.snapshot()
  assert_eq(snapshot.schema, "isoproject.workbench.runtime-snapshot.v1")
  assert_eq(snapshot.project_id, "iso.demo.axis")
  assert_eq(snapshot.sequence, 0)
  assert_eq(snapshot.source_status, "disconnected")
  assert_eq(snapshot.task_count, 1)
  assert_eq(snapshot.not_observed_count, 1)
  assert_eq(snapshot.tasks[0].task_id, "fast-cycle")
  assert_true(snapshot.tasks[0].configured_period_ns == Some("1000000"))
  assert_true(snapshot.tasks[0].configured_deadline_ns == Some("1000000"))
  assert_true(!snapshot.runner_reported)
  assert_true(snapshot.passes_no_evidence_boundary())
  assert_true(store.diagnostics().passes_no_evidence_boundary())
  assert_true(store.evidence().passes_no_evidence_boundary())
  let resources = store.resources()
  assert_eq(resources.sequence, 0)
  assert_true(resources.passes_no_evidence_boundary())
}

///|
test "accepted runtime snapshot updates task diagnostics and unverified evidence" {
  let store = runtime_store_fixture()
  let request = runtime_request(
    1,
    [task_input_fixture()],
    diagnostics=[
      WorkbenchRuntimeDiagnosticInput::make(
        id="diag-1",
        severity="warning",
        code="deadline-near",
        task_id="fast-cycle",
        message="deadline margin below configured threshold",
        observed_at_ns="999000",
      ),
      WorkbenchRuntimeDiagnosticInput::make(
        id="diag-2",
        severity="info",
        code="runner-connected",
        message="simulation runner attached",
        observed_at_ns="998000",
      ),
    ],
    artifacts=[
      WorkbenchRuntimeArtifactInput::make(
        id="trace-current",
        kind="trace",
        status="reported",
        route="_build/runtime/trace.json",
        sha256="0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
      ),
      WorkbenchRuntimeArtifactInput::make(
        id="pcap-live",
        kind="pcap",
        status="blocked",
        blocker_id="E5V-WORKBENCH-LIVE-EVIDENCE",
      ),
      WorkbenchRuntimeArtifactInput::make(
        id="run-report",
        kind="run-report",
        status="missing",
      ),
    ],
  )
  let response = store.ingest(request)
  assert_eq(response.status, "accepted")
  assert_eq(response.http_status, 202)
  assert_eq(response.current_sequence, 1)
  assert_true(response.runner_reported)
  assert_true(response.passes_no_evidence_boundary())
  let snapshot = store.snapshot()
  assert_eq(snapshot.running_count, 1)
  assert_eq(snapshot.diagnostic_count, 2)
  assert_eq(snapshot.artifact_count, 3)
  assert_eq(snapshot.tasks[0].cycle_count, 42)
  assert_true(snapshot.tasks[0].last_period_ns == Some("1000000"))
  assert_true(snapshot.passes_no_evidence_boundary())
  let diagnostics = store.diagnostics()
  assert_eq(diagnostics.event_count, 2)
  assert_eq(diagnostics.info_count, 1)
  assert_eq(diagnostics.warning_count, 1)
  assert_true(diagnostics.passes_no_evidence_boundary())
  let evidence = store.evidence()
  assert_eq(evidence.reported_count, 1)
  assert_eq(evidence.missing_count, 1)
  assert_eq(evidence.blocked_count, 1)
  assert_eq(evidence.verified_count, 0)
  assert_true(evidence.passes_no_evidence_boundary())
  snapshot.tasks.clear()
  diagnostics.events.clear()
  evidence.artifacts.clear()
  assert_eq(store.snapshot().task_count, 1)
  assert_eq(store.diagnostics().event_count, 2)
  assert_eq(store.evidence().artifact_count, 3)
  let resources = store.resources()
  assert_eq(resources.sequence, 1)
  assert_eq(resources.diagnostics.event_count, 2)
  assert_eq(resources.evidence.artifact_count, 3)
  assert_true(resources.passes_no_evidence_boundary())
}

///|
test "stale sequence is rejected without changing current resources" {
  let store = runtime_store_fixture()
  assert_eq(store.ingest(populated_request(2)).status, "accepted")
  let before = store.resources()
  let stale = store.ingest(running_request(1))
  assert_eq(stale.status, "stale-sequence")
  assert_eq(stale.http_status, 409)
  assert_eq(stale.current_sequence, 2)
  assert_eq(stale.applied_sequence, 0)
  assert_true(response_has_issue(stale, "strictly greater"))
  assert_true(stale.passes_no_evidence_boundary())
  assert_true(store.resources() == before)
}

///|
test "runtime ingest rejects wrong project and incomplete duplicate task inventory" {
  let store = runtime_store_fixture()
  let wrong_project = runtime_request(
    1,
    [task_input_fixture()],
    project_id="other-project",
  )
  let wrong = store.ingest(wrong_project)
  assert_eq(wrong.http_status, 422)
  assert_true(response_has_issue(wrong, "project_id"))
  let missing = runtime_request(1, [])
  let missing_response = store.ingest(missing)
  assert_true(response_has_issue(missing_response, "tasks must cover"))
  assert_true(response_has_issue(missing_response, "missing-task:fast-cycle"))
  let duplicate = runtime_request(1, [
    task_input_fixture(),
    task_input_fixture(),
  ])
  let duplicate_response = store.ingest(duplicate)
  assert_true(
    response_has_issue(duplicate_response, "duplicate-task:fast-cycle"),
  )
  let unknown = runtime_request(1, [task_input_fixture(task_id="unknown-task")])
  let unknown_response = store.ingest(unknown)
  assert_true(response_has_issue(unknown_response, "unknown-task"))
  assert_eq(store.snapshot().sequence, 0)
}

///|
test "runtime ingest validates source status task status and metrics" {
  let store = runtime_store_fixture()
  let connected_unobserved = runtime_request(1, [
    task_input_fixture(
      status="not-observed",
      cycle_count=0,
      last_period_ns=None,
      max_jitter_ns=None,
      deadline_miss_count=0,
      observation_age_ns=None,
    ),
  ])
  assert_true(
    response_has_issue(
      store.ingest(connected_unobserved),
      "connected-source-has-not-observed-task",
    ),
  )
  let disconnected_running = runtime_request(
    1,
    [task_input_fixture()],
    source_status="disconnected",
  )
  assert_true(
    response_has_issue(
      store.ingest(disconnected_running),
      "disconnected-source-has-observed-task",
    ),
  )
  let failed_running = runtime_request(
    1,
    [task_input_fixture()],
    source_status="failed",
  )
  assert_true(
    response_has_issue(
      store.ingest(failed_running),
      "failed-source-has-invalid-task-status",
    ),
  )
  let bad_metrics = runtime_request(1, [
    task_input_fixture(
      cycle_count=-1,
      last_period_ns=Some("1.0"),
      deadline_miss_count=-1,
    ),
  ])
  let bad = store.ingest(bad_metrics)
  assert_true(response_has_issue(bad, "negative-cycle-count"))
  assert_true(response_has_issue(bad, "invalid-last-period-ns"))
  assert_true(response_has_issue(bad, "negative-deadline-miss-count"))
}

///|
test "failed task requires error while non failed task rejects error text" {
  let store = runtime_store_fixture()
  let failed_without_error = runtime_request(
    1,
    [task_input_fixture(status="failed")],
    source_status="failed",
  )
  assert_true(
    response_has_issue(
      store.ingest(failed_without_error),
      "failed-task-requires-error-message",
    ),
  )
  let running_with_error = runtime_request(1, [
    task_input_fixture(error_message="unexpected"),
  ])
  assert_true(
    response_has_issue(
      store.ingest(running_with_error),
      "non-failed-task-has-error-message",
    ),
  )
  let failed = runtime_request(
    1,
    [
      task_input_fixture(
        status="failed",
        error_message="runner stopped after deadline failure",
      ),
    ],
    source_status="failed",
  )
  let accepted = store.ingest(failed)
  assert_eq(accepted.status, "accepted")
  assert_eq(store.snapshot().failed_count, 1)
}

///|
test "runtime ingest bounds and validates diagnostics and artifact facts" {
  let store = runtime_store_fixture()
  let request = runtime_request(
    1,
    [task_input_fixture()],
    diagnostics=[
      WorkbenchRuntimeDiagnosticInput::make(
        id="diag",
        severity="fatal",
        code="bad",
        task_id="other-task",
        message="invalid event",
        observed_at_ns="bad-time",
      ),
    ],
    artifacts=[
      WorkbenchRuntimeArtifactInput::make(
        id="artifact",
        kind="pcap",
        status="reported",
        sha256="bad-hash",
      ),
      WorkbenchRuntimeArtifactInput::make(
        id="blocked",
        kind="device",
        status="blocked",
      ),
    ],
  )
  let invalid = store.ingest(request)
  assert_true(response_has_issue(invalid, "invalid-diagnostic-severity"))
  assert_true(response_has_issue(invalid, "unknown-diagnostic-task"))
  assert_true(response_has_issue(invalid, "invalid-diagnostic-time"))
  assert_true(response_has_issue(invalid, "invalid-artifact-sha256"))
  assert_true(response_has_issue(invalid, "reported-artifact-requires-route"))
  assert_true(response_has_issue(invalid, "blocked-artifact-requires-blocker"))
  let events : Array[WorkbenchRuntimeDiagnosticInput] = []
  for i in 0..<65 {
    events.push(
      WorkbenchRuntimeDiagnosticInput::make(
        id="diag-" + i.to_string(),
        severity="info",
        code="sample",
        message="sample",
        observed_at_ns=i.to_string(),
      ),
    )
  }
  let too_many = runtime_request(1, [task_input_fixture()], diagnostics=events)
  assert_true(
    response_has_issue(store.ingest(too_many), "diagnostic-capacity-exceeded"),
  )
  let artifacts : Array[WorkbenchRuntimeArtifactInput] = []
  for i in 0..<33 {
    artifacts.push(
      WorkbenchRuntimeArtifactInput::make(
        id="artifact-" + i.to_string(),
        kind="other",
        status="missing",
      ),
    )
  }
  let too_many_artifacts = runtime_request(
    1,
    [task_input_fixture()],
    artifacts~,
  )
  assert_true(
    response_has_issue(
      store.ingest(too_many_artifacts),
      "artifact-capacity-exceeded",
    ),
  )
}

///|
test "connected runtime may transition to explicit disconnected not observed" {
  let store = runtime_store_fixture()
  assert_eq(store.ingest(running_request(1)).status, "accepted")
  let disconnected = store.ingest(disconnected_request(2))
  assert_eq(disconnected.status, "accepted")
  let snapshot = store.snapshot()
  assert_eq(snapshot.status, "not-observed")
  assert_eq(snapshot.source_status, "disconnected")
  assert_eq(snapshot.not_observed_count, 1)
  assert_true(snapshot.runner_reported)
  assert_true(snapshot.passes_no_evidence_boundary())
}

///|
test "runtime observation JSON roundtrips and invalid JSON stays unverified" {
  let request = running_request(7)
  assert_true(
    workbench_runtime_observation_request_from_json(request.to_json_text()) ==
    Some(request),
  )
  assert_true(workbench_runtime_observation_request_from_json("{") is None)
  let invalid = workbench_runtime_invalid_json_response(6)
  assert_eq(invalid.status, "invalid-json")
  assert_eq(invalid.http_status, 400)
  assert_eq(invalid.current_sequence, 6)
  assert_true(invalid.passes_no_evidence_boundary())
}

///|
test "runtime request decodes PowerShell compact JSON with null metrics" {
  let text =
    #|{"project_id":"iso.demo.axis","diagnostics":[],"observed_at_ns":"1000000","source_id":"api-smoke-runner","source_session_id":"api-smoke-session","artifacts":[],"source_kind":"simulation","sequence":1,"tasks":[{"observation_age_ns":null,"max_jitter_ns":null,"task_id":"fast-cycle","error_message":"","last_period_ns":null,"cycle_count":0,"status":"not-observed","deadline_miss_count":0}],"source_status":"connected"}
    #|
  guard workbench_runtime_observation_request_from_json(text) is Some(request) else {
    abort("compact JSON decode failed")
  }
  assert_eq(request.project_id, "iso.demo.axis")
  assert_eq(request.tasks.length(), 1)
  assert_true(request.tasks[0].last_period_ns is None)
}
