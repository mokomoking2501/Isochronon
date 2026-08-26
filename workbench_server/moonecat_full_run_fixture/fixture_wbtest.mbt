///|
test "no-live full-run fixture CLI report spans every pre-run mode" {
  for mode in [@model.Simulation, Replay, Fault, Native] {
    let report = try! run_moonecat_full_run_fixture(mode)
    @debug.assert_eq(report.mode(), mode)
    @debug.assert_eq(report.terminal(), "completed")
    @debug.assert_eq(
      report.session_id().contains(report.program_digest()),
      true,
    )
    @debug.assert_eq(report.program_digest().length(), 64)
    @debug.assert_eq(report.run_configuration_digest().length(), 64)
    @debug.assert_eq(report.permit_digest().length(), 64)
    @debug.assert_eq(report.cycle_count(), 8)
    @debug.assert_eq(report.assessment_count(), 9)
    @debug.assert_eq(report.link_terminal(), true)
    @debug.assert_eq(report.bundle_digest().length(), 64)
    @debug.assert_eq(report.provider_artifact_digest().length(), 64)
    @debug.assert_eq(report.trace_artifact_digest().length(), 64)
    assert_true(report.lifecycle_log().contains("capture-finish"))
    assert_true(report.lifecycle_log().contains("lease-release"))
    assert_true(report.text().contains("program=" + report.program_digest()))
    assert_true(
      report.text().contains("config=" + report.run_configuration_digest()),
    )
    assert_true(report.text().contains("permit=" + report.permit_digest()))
    assert_true(report.text().contains("live_connected=false"))
    assert_true(report.text().contains("runtime_verified=false"))
    assert_true(report.text().contains("physical_output_verified=false"))
    assert_true(report.text().contains("wire_timing_verified=false"))
  }
}

///|
fn moonecat_verification_workbench_application() -> @application.WorkbenchApplication {
  let app = try! @composition.default_workbench_application()
  let registration = try! @composition.moonecat_full_run_verification_registration(launch_fn=server_nonce => {
      execute_moonecat_full_run_fixture(@model.Native, run_nonce=server_nonce) catch {
        InvalidMoonEcatFullRunFixture(detail) =>
          raise @application.InvalidApplicationState(
            "fixture launch: " + detail,
          )
      }
    },
  )
  ignore(try! app.install_ethercat_verification(registration))
  app
}

///|
fn moonecat_verification_action_request(
  surface : @workbench_api.EtherCatWorkbenchReadModel,
  request_id : String,
) -> @workbench_api.EtherCatActionRequest {
  {
    schema: "isochronon.workbench.ethercat-action.v1",
    request_id,
    action: @workbench_api.EtherCatVerifyRun,
    expected_project_revision_digest: surface.project_revision_digest,
    expected_runnable_digest: surface.runnable_digest,
    expected_operation_digest: surface.run_control.operation_digest,
    target_identity: surface.target_identity,
    device_node_id: None,
    object_index: None,
    object_subindex: None,
    input_digest: None,
    permit_digest: None,
    grant_digest: None,
  }
}

///|
test "Workbench installs exact project and executes fresh server-owned verification" {
  let app = moonecat_verification_workbench_application()
  let surface = try! app.ethercat()
  assert_true(surface.active_project_selected)
  @debug.assert_eq(surface.actions.length(), 15)
  guard surface.actions.filter(action => {
      action.action == @workbench_api.EtherCatVerifyRun
    })
    is [verification_action] else {
    fail("expected one verification action")
  }
  assert_true(verification_action.enabled)
  @debug.assert_eq(verification_action.blocked_reason, None)
  @debug.assert_eq(app.project().assignments.length(), 0)
  try
    app.start({
      schema: "isochronon.workbench.start-run.v1",
      session_id: "wrong-production-entry",
      expected_activated_digest: app.project().activated_digest,
    })
  catch {
    @application.InvalidApplicationState(detail) =>
      assert_true(detail.contains("Production StartRun"))
    error => fail("unexpected Production StartRun error: \{Repr(error)}")
  } noraise {
    _ => fail("operation-only project entered Production StartRun")
  }
  let response = try! app.submit_ethercat_action(
    moonecat_verification_action_request(surface, "workbench-verify-1"),
  )
  @debug.assert_eq(response.disposition, @workbench_api.EtherCatActionCompleted)
  assert_true(response.executed)
  @debug.assert_eq(response.gates.length(), 12)
  assert_true(response.gates.all(gate => gate.passed))
  guard response.session_id is Some(session_id) &&
    response.artifact_digest is Some(bundle_digest) else {
    fail("verification response lost terminal identity")
  }
  let verification = app.verification()
  assert_true(verification.available)
  @debug.assert_eq(verification.authorization_status, "accepted")
  @debug.assert_eq(verification.session_id, Some(session_id))
  @debug.assert_eq(verification.bundle_digest, Some(bundle_digest))
  @debug.assert_eq(verification.terminal, Some("completed"))
  @debug.assert_eq(verification.failure_stage, None)
  @debug.assert_eq(verification.assessments.length(), 9)
  @debug.assert_eq(
    verification.assessments.map(assessment => assessment.operation),
    [
      "cia402.safe-output-effect", "lockwire.windows-npcap.link-io", "moonecat.base-coe",
      "moonecat.cyclic-rxpdo", "moonecat.cyclic-txpdo", "moonecat.cyclic-wkc", "moonecat.dc-register-configuration",
      "moonecat.dc-register-lock", "moonecat.esm-op",
    ],
  )
  assert_true(
    verification.assessments.all(assessment => assessment.status == "incomplete"),
  )
  @debug.assert_eq(verification.claims.length(), 0)
  assert_true(
    verification.evidence_artifacts.any(artifact => {
      artifact.owner == @isochronon_provider.isochronon_provider_package_id()
    }),
  )
  assert_true(
    verification.evidence_artifacts.any(artifact => {
      artifact.owner == "lockwire.trace"
    }),
  )
}

///|
test "Workbench rejects replay and stale verification intent before relaunch" {
  let app = moonecat_verification_workbench_application()
  let surface = try! app.ethercat()
  let request = moonecat_verification_action_request(
    surface, "workbench-verify-replay",
  )
  let first = try! app.submit_ethercat_action(request)
  let first_verification = app.verification()
  let replay = try! app.submit_ethercat_action(request)
  @debug.assert_eq(replay.disposition, @workbench_api.EtherCatActionBlocked)
  assert_false(replay.executed)
  assert_true(
    replay.gates.any(gate => gate.gate == "request-replay" && !gate.passed),
  )
  @debug.assert_eq(
    app.verification().bundle_digest,
    first_verification.bundle_digest,
  )
  let stale = {
    ..request,
    request_id: "workbench-verify-stale",
    expected_project_revision_digest: "0".repeat(64),
  }
  let stale_response = try! app.submit_ethercat_action(stale)
  @debug.assert_eq(
    stale_response.disposition,
    @workbench_api.EtherCatActionBlocked,
  )
  assert_true(
    stale_response.gates.any(gate => {
      gate.gate == "project-revision" && !gate.passed
    }),
  )
  let second = try! app.submit_ethercat_action(
    moonecat_verification_action_request(surface, "workbench-verify-2"),
  )
  @debug.assert_eq(second.disposition, @workbench_api.EtherCatActionCompleted)
  assert_true(second.session_id != first.session_id)
  assert_true(second.artifact_digest != first.artifact_digest)
}

///|
test "default Workbench keeps verification disabled without startup registration" {
  let app = try! @composition.default_workbench_application()
  let surface = try! app.ethercat()
  let response = try! app.submit_ethercat_action(
    moonecat_verification_action_request(surface, "default-verify-blocked"),
  )
  @debug.assert_eq(response.disposition, @workbench_api.EtherCatActionBlocked)
  assert_true(
    response.gates.any(gate => {
      gate.gate == "verification-registration" && !gate.passed
    }),
  )
  assert_false(app.verification().available)
}

///|
test "project replacement disables the installed verification without hot switching" {
  let app = moonecat_verification_workbench_application()
  let exact_surface = try! app.ethercat()
  let replaced = try! app.replace_project({
    schema: "isochronon.workbench.replace-project.v1",
    expected_revision: 1L,
    preset_id: "selected",
    canonical_project_document: @document.project_document_to_canonical_json(
      @composition.default_project(),
    ),
  })
  @debug.assert_eq(replaced.revision, 2L)
  let surface = try! app.ethercat()
  assert_false(surface.active_project_selected)
  let response = try! app.submit_ethercat_action(
    moonecat_verification_action_request(
      exact_surface, "verification-after-project-replacement",
    ),
  )
  @debug.assert_eq(response.disposition, @workbench_api.EtherCatActionBlocked)
  assert_true(
    response.gates.any(gate => gate.gate == "active-project" && !gate.passed),
  )
  assert_false(response.executed)
}

///|
test "failed server launch is bounded and still consumes the one-time request id" {
  let app = try! @composition.default_workbench_application()
  let registration = try! @composition.moonecat_full_run_verification_registration(launch_fn=_ => {
      raise @application.InvalidApplicationState("x".repeat(5_000))
    },
  )
  let surface = try! app.install_ethercat_verification(registration)
  let request = moonecat_verification_action_request(
    surface, "failed-verification-launch",
  )
  let response = try! app.submit_ethercat_action(request)
  assert_true(response.passes_boundary())
  @debug.assert_eq(response.disposition, @workbench_api.EtherCatActionFailed)
  assert_false(response.executed)
  guard response.gates.last() is Some(failure_gate) else {
    fail("failed launch lost its gate")
  }
  @debug.assert_eq(failure_gate.gate, "launch-result")
  assert_true(failure_gate.detail.contains("digest="))
  assert_true(@utf8.encode(failure_gate.detail).length() <= 1_024)
  let replay = try! app.submit_ethercat_action(request)
  @debug.assert_eq(replay.disposition, @workbench_api.EtherCatActionBlocked)
  assert_true(
    replay.gates.any(gate => gate.gate == "request-replay" && !gate.passed),
  )
}

///|
test "replayed terminal session is rejected while retaining its evidence" {
  let app = try! @composition.default_workbench_application()
  let registration = try! @composition.moonecat_full_run_verification_registration(launch_fn=_ => {
      execute_moonecat_full_run_fixture(
        @model.Native,
        run_nonce="replayed-terminal-result",
      ) catch {
        InvalidMoonEcatFullRunFixture(detail) =>
          raise @application.InvalidApplicationState(detail)
      }
    },
  )
  let surface = try! app.install_ethercat_verification(registration)
  let first = try! app.submit_ethercat_action(
    moonecat_verification_action_request(surface, "first-terminal-session"),
  )
  @debug.assert_eq(first.disposition, @workbench_api.EtherCatActionCompleted)
  let replayed = try! app.submit_ethercat_action(
    moonecat_verification_action_request(surface, "second-terminal-session"),
  )
  assert_true(replayed.passes_boundary())
  @debug.assert_eq(replayed.disposition, @workbench_api.EtherCatActionFailed)
  assert_true(replayed.executed)
  @debug.assert_eq(replayed.session_id, first.session_id)
  @debug.assert_eq(replayed.artifact_digest, first.artifact_digest)
  assert_true(
    replayed.gates.any(gate => gate.gate == "session-freshness" && !gate.passed),
  )
}
