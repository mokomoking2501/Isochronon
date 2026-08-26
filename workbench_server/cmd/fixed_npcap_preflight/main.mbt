///|
priv enum FixedNpcapPreflightCliCommand {
  RunPreflight
  ShowHelp
  RejectArguments
}

///|
let fixed_npcap_preflight_help : String =
  #|Usage: fixed_npcap_preflight
  #|       fixed_npcap_preflight --help
  #|
  #|The default command only observes the fixed Windows interface, verifies fixed
  #|Npcap/dumpcap/tshark identities and resolves an immutable binding/catalog.
  #|It never opens an adapter, starts capture, launches a tool or transmits a frame.

///|
fn fixed_npcap_preflight_cli_command(
  args : Array[String],
) -> FixedNpcapPreflightCliCommand {
  match args {
    [_] => RunPreflight
    [_, "--help"] => ShowHelp
    _ => RejectArguments
  }
}

///|
fn fixed_npcap_preflight_cli_error() -> String {
  let text =
    #|{"schema":"isochronon.fixed-npcap-preflight-cli.v1","status":"error","detail":"expected no arguments or exactly --help","adapter_opened":false,"capture_started":false,"frames_transmitted":false,"live_evidence":false}
  text
}

///|
fn main {
  match fixed_npcap_preflight_cli_command(@env.args()) {
    ShowHelp => println(fixed_npcap_preflight_help)
    RejectArguments => {
      println(fixed_npcap_preflight_cli_error())
      @sys.exit(2)
    }
    RunPreflight => {
      let result = @preflight.run_fixed_npcap_preflight() catch {
        error => {
          let text =
            #|{"schema":"isochronon.fixed-npcap-preflight-cli.v1","status":"error","detail":"preflight construction failed","adapter_opened":false,"capture_started":false,"frames_transmitted":false,"live_evidence":false}
          println(text)
          let _ = error
          @sys.exit(2)
          return
        }
      }
      println(result.artifact().canonical_json())
      if !result.is_ready() {
        @sys.exit(1)
      }
    }
  }
}
