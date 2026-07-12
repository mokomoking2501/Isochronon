///|
test "API contract inventory is unique complete and no-live" {
  let manifest = workbench_api_contract_manifest()
  assert_true(manifest.passes_no_live_boundary())
  let ids : Array[String] = []
  let routes : Array[String] = []
  for endpoint in manifest.endpoints {
    assert_false(ids.contains(endpoint.id))
    ids.push(endpoint.id)
    let route = endpoint.http_method + " " + endpoint.path
    assert_false(routes.contains(route))
    routes.push(route)
    assert_true(!endpoint.status_codes.is_empty())
    if endpoint.request_media_type.length() > 0 {
      assert_eq(endpoint.http_method, "POST")
    }
  }
  assert_eq(ids.length(), 40)
  assert_true(ids.contains("workbench-contract"))
  assert_true(ids.contains("project-activate"))
  assert_true(ids.contains("project-artifact-import"))
  assert_true(ids.contains("runtime-runner-stream"))
  assert_true(ids.contains("runtime-protocols"))
  assert_true(ids.contains("commissioning-reports"))
  assert_true(ids.contains("commissioning-report-generate"))
  assert_true(ids.contains("commissioning-report-export"))
  assert_true(ids.contains("commissioning-artifacts"))
  assert_true(ids.contains("commissioning-artifact-generate"))
  assert_true(ids.contains("commissioning-artifact-export"))
  assert_true(ids.contains("commissioning-artifact-verify"))
  assert_true(ids.contains("diagnostics-capture"))
  assert_true(ids.contains("project-libraries"))
  assert_true(ids.contains("project-run-plans"))
  assert_true(ids.contains("project-validation"))
  assert_true(ids.contains("project-capabilities"))
  assert_true(ids.contains("project-contract-requirements"))
  assert_true(ids.contains("project-protocol-sessions"))
  assert_true(
    WorkbenchApiEndpoint::ProjectActivate.contract().request_fields ==
    ["preview_sequence", "preview_digest"],
  )
  assert_true(
    WorkbenchApiEndpoint::RuntimeRunnerStart.contract().request_fields ==
    ["project_id", "project_revision", "seed", "variant", "pace_ms"],
  )
  assert_true(
    WorkbenchApiEndpoint::DiagnosticsCapture.contract().request_fields ==
    [
      "adapter", "interface_name", "confirm_interface_name", "allow_live", "artifact_dir",
    ],
  )
  assert_true(WorkbenchApiEndpoint::ProjectPreview.accepts_status(413))
  assert_false(WorkbenchApiEndpoint::ProjectPreview.accepts_status(409))
  assert_true(WorkbenchApiEndpoint::ProjectArtifactImport.accepts_status(200))
  assert_true(WorkbenchApiEndpoint::ProjectArtifactImport.accepts_status(413))
  assert_false(WorkbenchApiEndpoint::ProjectArtifactImport.accepts_status(409))
  assert_true(WorkbenchApiEndpoint::RuntimeRunnerStream.accepts_status(101))
  assert_true(
    WorkbenchApiEndpoint::CommissioningReportGenerate.accepts_status(201),
  )
  assert_true(
    WorkbenchApiEndpoint::CommissioningReportExport.accepts_status(404),
  )
  assert_true(
    WorkbenchApiEndpoint::CommissioningReportExport.accepts_status(409),
  )
  assert_true(
    WorkbenchApiEndpoint::CommissioningArtifactBundleGenerate.accepts_status(
      413,
    ),
  )
  assert_true(
    WorkbenchApiEndpoint::CommissioningArtifactBundleVerify.accepts_status(422),
  )
}

///|
test "API request lookup strips query without accepting unknown routes" {
  assert_true(
    workbench_api_endpoint_for_request(
      "GET", "/api/runtime/runner/stream?after=7&revision=2",
    )
    is Some(RuntimeRunnerStream),
  )
  assert_true(
    workbench_api_endpoint_for_request("POST", "/api/interfaces/refresh")
    is Some(InterfacesRefresh),
  )
  assert_true(
    workbench_api_endpoint_for_request(
      "POST", "/api/project/document/import-artifact",
    )
    is Some(ProjectArtifactImport),
  )
  assert_true(
    workbench_api_endpoint_for_request("GET", "/api/interfaces/refresh") is None,
  )
  assert_true(workbench_api_endpoint_for_request("GET", "/api/missing") is None)
}

///|
test "shared project activation DTO validates and round trips" {
  let request = WorkbenchProjectActivateRequest::make(
    preview_sequence=7,
    preview_digest="simdigest-1-2",
  )
  assert_true(workbench_project_activate_request_issues(request).is_empty())
  assert_true(
    workbench_project_activate_request_from_json(request.to_json_text())
    is Some(parsed) &&
    parsed == request,
  )
  assert_eq(
    workbench_project_activate_request_issues({
      preview_sequence: 0,
      preview_digest: "",
    }).length(),
    2,
  )
}

///|
test "shared runner DTO owns static browser and backend validation" {
  let valid = WorkbenchRunnerStartRequest::make(
    project_id="iso.demo.axis",
    project_revision=3,
    seed=42,
  )
  assert_true(workbench_runner_start_request_issues(valid).is_empty())
  assert_true(
    workbench_runner_start_request_from_json(valid.to_json_text())
    is Some(parsed) &&
    parsed == valid,
  )
  let invalid = WorkbenchRunnerStartRequest::make(
    project_id="",
    project_revision=0,
    seed=-1,
    variant="unsupported",
    pace_ms=0,
  )
  assert_eq(workbench_runner_start_request_issues(invalid).length(), 5)
}

///|
test "shared live action DTO separates no-live from armed shape checks" {
  let no_live = WorkbenchLiveActionRequest::make()
  assert_true(workbench_live_action_request_issues(no_live).is_empty())
  let iface = "\\Device\\NPF_{SHARED_TEST}"
  let ready = WorkbenchLiveActionRequest::make(
    interface_name=iface,
    confirm_interface_name=iface,
    allow_live=true,
  )
  assert_true(workbench_live_action_request_issues(ready).is_empty())
  assert_true(
    workbench_live_action_request_from_json(ready.to_json_text())
    is Some(parsed) &&
    parsed == ready,
  )
  let blocked = WorkbenchLiveActionRequest::make(
    interface_name=iface,
    confirm_interface_name="other",
    allow_live=true,
  )
  assert_eq(workbench_live_action_request_issues(blocked).length(), 1)
}

///|
test "shared commissioning report DTO binds project revision and session" {
  let request = WorkbenchCommissioningReportGenerateRequest::make(
    project_id="iso.demo.axis",
    project_revision=3,
    source_session_id="cia402-project-3-session-2",
  )
  assert_true(
    workbench_commissioning_report_generate_request_issues(request).is_empty(),
  )
  assert_true(
    workbench_commissioning_report_generate_request_from_json(
      request.to_json_text(),
    )
    is Some(parsed) &&
    parsed == request,
  )
  assert_eq(
    workbench_commissioning_report_generate_request_issues({
      project_id: "",
      project_revision: 0,
      source_session_id: "",
    }).length(),
    3,
  )
}

///|
test "shared offline artifact DTO binds report identity" {
  let request = WorkbenchOfflineArtifactBundleGenerateRequest::make(
    project_id="iso.demo.axis",
    project_revision=3,
    report_sequence=2,
    source_session_id="cia402-project-3-session-2",
    report_digest="report-digest-2",
  )
  assert_true(
    workbench_offline_artifact_bundle_generate_request_issues(request).is_empty(),
  )
  assert_true(
    workbench_offline_artifact_bundle_generate_request_from_json(
      request.to_json_text(),
    )
    is Some(parsed) &&
    parsed == request,
  )
  assert_eq(
    workbench_offline_artifact_bundle_generate_request_issues({
      project_id: "",
      project_revision: 0,
      report_sequence: 0,
      source_session_id: "",
      report_digest: "",
    }).length(),
    5,
  )
}
