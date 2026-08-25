///|
priv enum FullRunFixtureCommand {
  Run(@model.RunMode)
  Help
}

///|
priv suberror FullRunFixtureCliError {
  InvalidArguments(String)
}

///|
let full_run_fixture_help : String =
  #|Usage: moonecat_full_run_fixture [--mode MODE]
  #|       moonecat_full_run_fixture --help
  #|
  #|MODE: simulation | replay | fault | native-contract
  #|All modes are deterministic no-live fixtures; native-contract does not open Npcap.

///|
fn parse_full_run_fixture_command(
  args : Array[String],
) -> FullRunFixtureCommand raise FullRunFixtureCliError {
  match args {
    [_] => Run(@model.Simulation)
    [_, "--help"] => Help
    [_, "--mode", value] =>
      Run(
        match value {
          "simulation" => @model.Simulation
          "replay" => @model.Replay
          "fault" => @model.Fault
          "native-contract" => @model.Native
          _ =>
            raise InvalidArguments(
              "mode must be simulation, replay, fault or native-contract",
            )
        },
      )
    _ =>
      raise InvalidArguments(
        "expected no arguments, --help, or exactly --mode MODE",
      )
  }
}

///|
fn main {
  let command = parse_full_run_fixture_command(@env.args()) catch {
    InvalidArguments(detail) => abort(detail + "\n" + full_run_fixture_help)
  }
  match command {
    Help => println(full_run_fixture_help)
    Run(mode) => {
      let report = @fixture.run_moonecat_full_run_fixture(mode) catch {
        @fixture.InvalidMoonEcatFullRunFixture(detail) =>
          abort("MoonECAT full-run fixture failed: " + detail)
      }
      println(report.text())
    }
  }
}
