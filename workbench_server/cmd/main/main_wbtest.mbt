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
