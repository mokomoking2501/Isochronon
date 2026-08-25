///|
test "full-run fixture CLI accepts only exact no-live command shapes" {
  let default_command = try! parse_full_run_fixture_command([
    "moonecat_full_run_fixture",
  ])
  guard default_command is Run(@model.Simulation) else {
    fail("default mode changed")
  }
  let replay_command = try! parse_full_run_fixture_command([
    "moonecat_full_run_fixture", "--mode", "replay",
  ])
  guard replay_command is Run(@model.Replay) else {
    fail("replay mode changed")
  }
  let fault_command = try! parse_full_run_fixture_command([
    "moonecat_full_run_fixture", "--mode", "fault",
  ])
  guard fault_command is Run(@model.Fault) else { fail("fault mode changed") }
  let native_command = try! parse_full_run_fixture_command([
    "moonecat_full_run_fixture", "--mode", "native-contract",
  ])
  guard native_command is Run(@model.Native) else {
    fail("native-contract mode changed")
  }
  let help_command = try! parse_full_run_fixture_command([
    "moonecat_full_run_fixture", "--help",
  ])
  guard help_command is Help else { fail("help command changed") }
  assert_true(full_run_fixture_help.contains("does not open Npcap"))
}

///|
test "full-run fixture CLI rejects unknown missing and extra arguments" {
  for
    args in [
      ["moonecat_full_run_fixture", "--unknown"],
      ["moonecat_full_run_fixture", "--mode"],
      ["moonecat_full_run_fixture", "--mode", "live"],
      ["moonecat_full_run_fixture", "--mode", "simulation", "extra"],
    ] {
    try parse_full_run_fixture_command(args) catch {
      InvalidArguments(_) => ()
    } noraise {
      _ => fail("invalid CLI arguments were accepted")
    }
  }
}
