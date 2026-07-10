///|
test "JS frontend member imports the shared API contract" {
  let text = frontend_contract_manifest_text()
  assert_true(text.contains("isoproject.workbench.api-contract.v1"))
  assert_true(text.contains("\"endpoint_count\":25"))
  assert_true(text.contains("\"id\":\"project-activate\""))
  assert_true(text.contains("\"id\":\"runtime-runner-stream\""))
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
}
