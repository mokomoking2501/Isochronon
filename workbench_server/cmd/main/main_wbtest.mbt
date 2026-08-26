///|
test "workbench server is fixed to IPv4 loopback" {
  assert_true(is_loopback_host("127.0.0.1"))
  assert_false(is_loopback_host("0.0.0.0"))
  assert_false(is_loopback_host("localhost"))
  assert_false(is_loopback_host("::1"))
}

///|
test "server composition selector installs EtherCAT verification only when explicit" {
  let default_app = try! workbench_application_for_composition("default")
  assert_false((try! default_app.ethercat()).active_project_selected)
  let verification_app = try! workbench_application_for_composition(
    "moonecat-full-run-verification",
  )
  let surface = try! verification_app.ethercat()
  assert_true(surface.active_project_selected)
  assert_true(
    surface.actions.any(action => {
      action.action == @api.EtherCatVerifyRun && action.enabled
    }),
  )
  try workbench_application_for_composition("unknown") catch {
    @application.InvalidApplicationState(detail) =>
      assert_true(detail.contains("unknown Workbench composition"))
    error => fail("unexpected selector error: \{Repr(error)}")
  } noraise {
    _ => fail("unknown Workbench composition selector was accepted")
  }
}

///|
test "composition startup option is unique and never defaults on malformed input" {
  @debug.assert_eq(try! parse_unique_composition_selector([]), "default")
  @debug.assert_eq(
    try! parse_unique_composition_selector([
      "--composition", "moonecat-full-run-verification",
    ]),
    "moonecat-full-run-verification",
  )
  for
    malformed in [
      ["--composition"],
      ["--composition", "--port", "8765"],
      ["--composition", "default", "--composition", "default"],
    ] {
    try parse_unique_composition_selector(malformed) catch {
      @application.InvalidApplicationState(detail) =>
        assert_true(detail.contains("exactly one"))
      error => fail("unexpected composition parser error: \{Repr(error)}")
    } noraise {
      _ => fail("malformed composition selector was accepted")
    }
  }
}

///|
fn main_native_digest(char : Char) -> String {
  let builder = StringBuilder()
  for _ in 0..<64 {
    builder.write_char(char)
  }
  builder.to_string()
}

///|
fn main_native_startup_args() -> Array[String] {
  [
    "main",
    "--composition",
    "moonecat-full-run-native-verification",
    "--execute-once",
    "--operator-id",
    "operator-1",
    "--procedure-digest",
    main_native_digest('a'),
    "--confirmation-digest",
    main_native_digest('b'),
    "--oracle-id",
    "oracle.motion-sensor-1",
    "--oracle-revision",
    "1",
    "--oracle-binding-digest",
    main_native_digest('c'),
    "--emergency-stop-verified",
    "--axis-mechanically-secured",
    "--load-path-safe",
    "--personnel-clear",
  ]
}

///|
test "native Workbench registration is startup-owned and installed before listen" {
  let args = main_native_startup_args()
  let app = try! workbench_application_for_startup(
    "moonecat-full-run-native-verification", args,
  )
  let surface = try! app.ethercat()
  assert_true(surface.active_project_selected)
  assert_true(
    surface.actions.any(action => {
      action.action == @api.EtherCatVerifyRun && action.enabled
    }),
  )
  let missing = main_native_startup_args()
  ignore(missing.pop())
  try
    workbench_application_for_startup(
      "moonecat-full-run-native-verification", missing,
    )
  catch {
    @application.InvalidApplicationState(_) => ()
    error => fail("unexpected incomplete startup error: \{Repr(error)}")
  } noraise {
    _ => fail("native Workbench accepted incomplete safety startup")
  }
  let client = main_native_startup_args()
  client.push("--manifest-digest")
  client.push(main_native_digest('d'))
  try
    workbench_application_for_startup(
      "moonecat-full-run-native-verification", client,
    )
  catch {
    @application.InvalidApplicationState(detail) =>
      assert_true(detail.contains("forbidden"))
    error => fail("unexpected client authority error: \{Repr(error)}")
  } noraise {
    _ => fail("native Workbench accepted client manifest authority")
  }
}

///|
fn main_native_verification_request(
  surface : @api.EtherCatWorkbenchReadModel,
  request_id : String,
) -> @api.EtherCatActionRequest {
  {
    schema: "isochronon.workbench.ethercat-action.v1",
    request_id,
    action: @api.EtherCatVerifyRun,
    expected_project_revision_digest: surface.project_revision_digest,
    expected_runnable_digest: surface.runnable_digest,
    expected_operation_digest: surface.run_control.operation_digest,
    target_identity: surface.target_identity,
    device_node_id: None,
    object_index: None,
    object_subindex: None,
    permit_digest: None,
    grant_digest: None,
    input_digest: None,
  }
}

///|
test "native Workbench handoff invokes server launch once and rejects a second intent" {
  let app = try! @composition.default_workbench_application()
  let mut calls = 0
  let installed = try! install_single_use_native_verification(app, _ => {
    calls = calls + 1
    raise @application.InvalidApplicationState("safe fixture stop")
  })
  let surface = try! installed.ethercat()
  let first = try! installed.submit_ethercat_action(
    main_native_verification_request(surface, "native-handoff-first"),
  )
  @debug.assert_eq(first.disposition, @api.EtherCatActionFailed)
  @debug.assert_eq(calls, 1)
  let second = try! installed.submit_ethercat_action(
    main_native_verification_request(surface, "native-handoff-second"),
  )
  @debug.assert_eq(second.disposition, @api.EtherCatActionFailed)
  @debug.assert_eq(calls, 1)
  assert_true(
    second.gates.any(gate => {
      gate.gate == "launch-result" && gate.detail.contains("already consumed")
    }),
  )
}
