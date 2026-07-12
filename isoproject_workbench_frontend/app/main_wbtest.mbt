///|
test "JS frontend member imports the shared API contract" {
  let text = frontend_contract_manifest_text()
  assert_true(text.contains("isoproject.workbench.api-contract.v1"))
  assert_true(text.contains("\"endpoint_count\":40"))
  assert_true(text.contains("\"id\":\"project-artifact-import\""))
  assert_true(text.contains("\"id\":\"project-libraries\""))
  assert_true(text.contains("\"id\":\"project-run-plans\""))
  assert_true(text.contains("\"id\":\"project-validation\""))
  assert_true(text.contains("\"id\":\"project-capabilities\""))
  assert_true(text.contains("\"id\":\"project-contract-requirements\""))
  assert_true(text.contains("\"id\":\"project-protocol-sessions\""))
  assert_true(text.contains("\"id\":\"project-activate\""))
  assert_true(text.contains("\"id\":\"runtime-runner-stream\""))
  assert_true(text.contains("\"id\":\"runtime-protocols\""))
  assert_true(text.contains("isoproject.workbench.protocol-monitor.v4"))
  assert_true(text.contains("\"id\":\"commissioning-report-export\""))
  assert_true(text.contains("\"id\":\"commissioning-artifact-verify\""))
  assert_true(text.contains("\"server_opens_nic_now\":false"))
  assert_true(text.contains("\"live_evidence_claim\":false"))
  assert_true(
    frontend_project_activate_request_text(7, "preview-digest").contains(
      "\"preview_digest\":\"preview-digest\"",
    ),
  )
  assert_true(
    frontend_runner_start_request_text("iso.demo.axis", 3, 42, "nominal", 20).contains(
      "\"project_revision\":3",
    ),
  )
  assert_true(
    frontend_live_action_request_text(
      "windows-npcap", "", "", false, "_build/isoproject-workbench",
    ).contains("\"allow_live\":false"),
  )
  assert_true(
    frontend_commissioning_report_generate_request_text(
      "iso.demo.axis", 3, "cia402-project-3-session-2",
    ).contains("\"source_session_id\":\"cia402-project-3-session-2\""),
  )
  assert_true(
    frontend_offline_artifact_bundle_generate_request_text(
      "iso.demo.axis", 3, 2, "cia402-project-3-session-2", "report-digest-2",
    ).contains("\"report_digest\":\"report-digest-2\""),
  )
}

///|
test "JS frontend member exposes the typed response boundary" {
  let accepted = frontend_decode_response_text(
    "workbench-contract",
    200,
    frontend_contract_manifest_text(),
  )
  assert_true(accepted.contains("\"accepted\":true"))
  assert_true(accepted.contains("\"state_write_allowed\":true"))
  let rejected = frontend_decode_response_text("workbench-contract", 200, "{}")
  assert_true(rejected.contains("\"accepted\":false"))
  assert_true(rejected.contains("\"typed-decode-failed\""))
}

///|
test "JS frontend member owns the complete workbench document" {
  assert_true(workbench_document_html.contains("<style>"))
  assert_true(workbench_document_html.contains("class=\"workbench\""))
  assert_true(workbench_document_html.contains("id=\"project-tree\""))
  assert_true(workbench_document_html.contains("id=\"project-editor\""))
  assert_true(workbench_document_html.contains("id=\"project-import\""))
  assert_true(workbench_document_html.contains("id=\"task-body\""))
  assert_true(
    workbench_document_html.contains("id=\"validation-binding-body\""),
  )
  assert_true(workbench_document_html.contains("id=\"capability-device-body\""))
  assert_true(
    workbench_document_html.contains("id=\"contract-requirement-body\""),
  )
  assert_true(workbench_document_html.contains("id=\"protocol-edge-body\""))
  assert_true(
    workbench_document_html.contains("id=\"protocol-projection-body\""),
  )
  assert_true(
    workbench_document_html.contains("id=\"protocol-local-step-body\""),
  )
  assert_true(
    workbench_document_html.contains("id=\"protocol-runtime-rule-body\""),
  )
  assert_true(
    workbench_document_html.contains("id=\"protocol-runtime-manifest-body\""),
  )
  assert_true(
    workbench_document_html.contains(
      "id=\"protocol-runtime-manifest-issue-body\"",
    ),
  )
  assert_true(
    workbench_document_html.contains("id=\"protocol-runtime-binding-body\""),
  )
  assert_true(
    workbench_document_html.contains(
      "id=\"protocol-runtime-binding-issue-body\"",
    ),
  )
  assert_true(
    workbench_document_html.contains("id=\"library-adapter-binding-body\""),
  )
  assert_true(
    workbench_document_html.contains("id=\"protocol-runtime-plan-body\""),
  )
  assert_true(
    workbench_document_html.contains("id=\"protocol-runtime-epoch-body\""),
  )
  assert_true(
    workbench_document_html.contains(
      "id=\"protocol-runtime-catalog-issue-body\"",
    ),
  )
  assert_true(
    workbench_document_html.contains("id=\"protocol-runtime-event-body\""),
  )
  assert_true(
    workbench_document_html.contains("id=\"protocol-runtime-role-body\""),
  )
  assert_true(
    workbench_document_html.contains("data-monitor-view=\"protocols\""),
  )
  assert_true(workbench_document_html.contains("id=\"library-asset-body\""))
  assert_true(workbench_document_html.contains("id=\"run-plan-profile-body\""))
  assert_true(workbench_document_html.contains("id=\"runner-event-body\""))
  assert_true(workbench_document_html.contains("id=\"report-body\""))
  assert_true(workbench_document_html.contains("id=\"live-interface\""))
  assert_true(
    workbench_document_html.contains("data-action-endpoint=\"profinet-scan\""),
  )
  assert_true(workbench_document_html.contains("height: 100vh"))
  assert_false(workbench_document_html.contains("/workbench-contract.js"))
  assert_false(workbench_document_html.contains("/workbench.js"))
  assert_false(workbench_document_available())
}
