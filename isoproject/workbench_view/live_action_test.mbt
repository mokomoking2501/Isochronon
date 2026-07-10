///|
test "live actions refuse default no-live requests without opening NIC" {
  let kinds : Array[WorkbenchLiveActionKind] = [
    ProfinetScan,
    MoonEcatScan,
    LiveCommissioning,
    DiagnosticsCapture,
  ]
  for kind in kinds {
    let response = workbench_live_action_response(
      kind,
      @shared.WorkbenchLiveActionRequest::make(),
    )
    assert_eq(response.status, "refused")
    assert_eq(response.http_status, 403)
    assert_eq(response.gate_status, "no-live")
    assert_true(!response.command_handoff_ready)
    assert_true(!response.server_opens_nic_now)
    assert_true(response.passes_no_execution_boundary())
  }
}

///|
test "live action gate reports missing bad and mismatched interfaces" {
  let missing = workbench_live_action_response(
    ProfinetScan,
    @shared.WorkbenchLiveActionRequest::make(allow_live=true),
  )
  assert_eq(missing.http_status, 422)
  assert_eq(missing.gate_status, "blocked-missing-interface")
  assert_true(missing.passes_no_execution_boundary())
  let bad_shape = workbench_live_action_response(
    MoonEcatScan,
    @shared.WorkbenchLiveActionRequest::make(
      allow_live=true,
      interface_name="NPF_PLACEHOLDER",
      confirm_interface_name="NPF_PLACEHOLDER",
    ),
  )
  assert_eq(bad_shape.gate_status, "blocked-npcap-interface")
  assert_true(bad_shape.passes_no_execution_boundary())
  let bad_adapter = workbench_live_action_response(
    ProfinetScan,
    @shared.WorkbenchLiveActionRequest::make(
      adapter="linux-raw",
      allow_live=true,
      interface_name="\\Device\\NPF_{ADAPTER}",
      confirm_interface_name="\\Device\\NPF_{ADAPTER}",
    ),
  )
  assert_eq(bad_adapter.gate_status, "blocked-adapter")
  assert_true(bad_adapter.passes_no_execution_boundary())
  let mismatch = workbench_live_action_response(
    DiagnosticsCapture,
    @shared.WorkbenchLiveActionRequest::make(
      allow_live=true,
      interface_name="\\Device\\NPF_{ONE}",
      confirm_interface_name="\\Device\\NPF_{TWO}",
    ),
  )
  assert_eq(mismatch.gate_status, "blocked-interface-confirmation")
  assert_true(mismatch.passes_no_execution_boundary())
}

///|
test "exact confirmation prepares all handoffs but does not execute them" {
  let iface = "\\Device\\NPF_{E5C2_TEST}"
  let expected : Array[(WorkbenchLiveActionKind, String)] = [
    (ProfinetScan, "profinet-live-scan"),
    (MoonEcatScan, "moonecat-live-scan"),
    (LiveCommissioning, "harness-exec"),
    (DiagnosticsCapture, "npcap-capture-pcap"),
  ]
  for item in expected {
    let (kind, command_token) = item
    let response = workbench_live_action_response(
      kind,
      @shared.WorkbenchLiveActionRequest::make(
        allow_live=true,
        interface_name=iface,
        confirm_interface_name=iface,
        artifact_dir="_build/e5c2",
      ),
    )
    assert_eq(response.status, "handoff-ready")
    assert_eq(response.http_status, 202)
    assert_eq(response.action, kind.label())
    assert_eq(response.path, kind.path())
    assert_true(response.command_handoff_ready)
    assert_true(response.route_may_open_nic_when_executed)
    assert_true(response.command_preview.contains(command_token))
    assert_true(response.command_preview.contains(iface))
    assert_true(!response.server_executes_live_io_now)
    assert_true(!response.server_opens_nic_now)
    assert_true(!response.live_evidence_claim)
    assert_true(response.passes_no_execution_boundary())
  }
}

///|
test "shared live action validation participates in the domain gate" {
  let iface = "\\Device\\NPF_{VALIDATION}"
  let response = workbench_live_action_response(
    DiagnosticsCapture,
    @shared.WorkbenchLiveActionRequest::make(
      allow_live=true,
      interface_name=iface,
      confirm_interface_name=iface,
      artifact_dir="",
    ),
  )
  assert_eq(response.status, "blocked")
  assert_eq(response.http_status, 422)
  assert_eq(response.gate_status, "blocked-validation")
  assert_true(response.blocker is Some(text) && text.contains("artifact_dir"))
  assert_true(response.passes_no_execution_boundary())
}

///|
test "live action request JSON roundtrips and invalid JSON stays no execution" {
  let request = @shared.WorkbenchLiveActionRequest::make(
    allow_live=true,
    interface_name="\\Device\\NPF_{JSON_TEST}",
    confirm_interface_name="\\Device\\NPF_{JSON_TEST}",
    artifact_dir="_build/json-test",
  )
  assert_true(
    @shared.workbench_live_action_request_from_json(request.to_json_text()) ==
    Some(request),
  )
  assert_true(@shared.workbench_live_action_request_from_json("{") is None)
  let invalid = workbench_live_action_invalid_json_response(LiveCommissioning)
  assert_eq(invalid.status, "invalid-json")
  assert_eq(invalid.http_status, 400)
  assert_true(invalid.passes_no_execution_boundary())
}

///|
test "observed interface context remains a no-execution handoff" {
  let iface = "\\Device\\NPF_{OBSERVED}"
  let response = workbench_live_action_response(
    ProfinetScan,
    @shared.WorkbenchLiveActionRequest::make(
      allow_live=true,
      interface_name=iface,
      confirm_interface_name=iface,
    ),
  ).with_interfaces_observed(true)
  assert_true(response.interfaces_observed)
  assert_true(response.command_handoff_ready)
  assert_true(response.passes_no_execution_boundary())
  assert_false(response.server_opens_nic_now)
  assert_false(response.server_executes_live_io_now)
  assert_false(response.live_evidence_claim)
}
