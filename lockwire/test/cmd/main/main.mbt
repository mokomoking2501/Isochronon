///|
/// Unified oracle-check entry point for D77 script thinning.
///
/// Transitional checker PowerShell scripts (check-native-pcap-tshark.ps1,
/// check-native-pcap-artifact.ps1, ...) keep only their external actions
/// (invoke tshark, read a pcap file, compute SHA256) and delegate the
/// schema/field/policy validation to the MoonBit oracle packages
/// (lockwire/test/tshark, lockwire/test/pcap, ...). This command is the
/// single dispatch surface those scripts call:
///
///   moon run lockwire/test/cmd/main -- oracle-check \
///     --oracle tshark-fields --fields-file <path> \
///     [--ether-type 0x88b5] [--min-packets N] [--allow-empty]
///   moon run lockwire/test/cmd/main -- oracle-check \
///     --oracle pcap-artifact --pcap-path <path> \
///     [--ether-type 0x88b5] [--min-packets N] [--allow-empty]
///
/// Output is a single `oracle_check=PASS|FAIL ...` line mirroring the
/// checker-script summary contract, so the thin ps1 wrappers can pipe it
/// straight through. Exit is via `return` (no process exit code); the ps1
/// wrapper parses the `oracle_check=` status line.

///|
fn main {
  let args = @env.args()
  if args.length() >= 2 && args[1] == "oracle-check" {
    let oracle = parse_text_option(args, "--oracle", default="")
    match oracle {
      "tshark-fields" => run_tshark_fields_oracle(args)
      "pcap-artifact" => run_pcap_artifact_oracle(args)
      _ =>
        println(
          "oracle_check=FAIL reason=unknown-oracle oracle=\{oracle} expected=tshark-fields|pcap-artifact",
        )
    }
    return
  }
  println(
    "usage: moon run lockwire/test/cmd/main -- oracle-check --oracle <name> ...",
  )
  println("oracles: tshark-fields, pcap-artifact")
}

///|
fn run_tshark_fields_oracle(args : Array[String]) -> Unit {
  let fields_file = parse_text_option(args, "--fields-file", default="")
  if fields_file == "" {
    println("oracle_check=FAIL reason=missing-fields-file oracle=tshark-fields")
    return
  }
  let text = @fs.read_file_to_string(fields_file) catch {
    _ =>
      return println(
        "oracle_check=FAIL reason=read-failed oracle=tshark-fields file=\{fields_file}",
      )
  }
  let requirement = build_tshark_requirement(args)
  let report = @tshark.tshark_fields_policy_report_from_text(text, requirement~)
  let status = if report.passes() { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=tshark-fields schema=\{@tshark.tshark_fields_policy_schema()}",
  )
  println(
    "frame_count=\{report.frame_count} total_frame_bytes=\{report.total_frame_bytes} ether_type_matches=\{report.ether_type_matches}",
  )
  println(
    "min_packets=\{report.min_packets} required_ether_type=\{report.required_ether_type} allow_empty=\{report.allow_empty}",
  )
  println(
    "parse_error_count=\{report.parse_error_count} requirement_error_count=\{report.requirement_error_count}",
  )
  if !report.passes() {
    @sys.exit(1)
  }
}

///|
fn run_pcap_artifact_oracle(args : Array[String]) -> Unit {
  let pcap_path = parse_text_option(args, "--pcap-path", default="")
  if pcap_path == "" {
    println("oracle_check=FAIL reason=missing-pcap-path oracle=pcap-artifact")
    return
  }
  let bytes = @fs.read_file_to_bytes(pcap_path) catch {
    _ =>
      return println(
        "oracle_check=FAIL reason=read-failed oracle=pcap-artifact file=\{pcap_path}",
      )
  }
  let requirement = build_pcap_requirement(args)
  let report = @pcap.pcap_artifact_policy_report_from_bytes(bytes, requirement~)
  let status = if report.passes() { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=pcap-artifact schema=\{@pcap.pcap_artifact_policy_schema()}",
  )
  println(
    "pcap_path=\{pcap_path} file_bytes=\{report.file_bytes} packet_count=\{report.packet_count}",
  )
  println(
    "linktype=\{report.linktype} ether_type_matches=\{report.ether_type_matches}",
  )
  println(
    "header_error_count=\{report.header_error_count} packet_error_count=\{report.packet_error_count} requirement_error_count=\{report.requirement_error_count}",
  )
  if !report.passes() {
    @sys.exit(1)
  }
}

///|
fn build_tshark_requirement(
  args : Array[String],
) -> @tshark.TSharkFieldsRequirement {
  let ether_type = parse_int_option(args, "--ether-type", -1)
  let min_packets = parse_int_option(args, "--min-packets", 1)
  let allow_empty = has_flag(args, "--allow-empty")
  if ether_type >= 0 {
    @tshark.tshark_fields_ether_type_requirement(ether_type)
  } else {
    let base = @tshark.tshark_fields_default_requirement()
    { ..base, min_packets, allow_empty }
  }
}

///|
fn build_pcap_requirement(
  args : Array[String],
) -> @pcap.PcapArtifactRequirement {
  let ether_type = parse_int_option(args, "--ether-type", -1)
  let min_packets = parse_int_option(args, "--min-packets", 1)
  let allow_empty = has_flag(args, "--allow-empty")
  if ether_type >= 0 {
    let base = @pcap.pcap_artifact_ethernet_requirement(ether_type)
    { ..base, min_packets, allow_empty }
  } else {
    let base = @pcap.pcap_artifact_default_requirement()
    { ..base, min_packets, allow_empty }
  }
}

// ─── minimal arg helpers (mirror fieldbus_core/cmd/main) ───────────────────

///|
fn parse_text_option(
  args : ArrayView[String],
  name : String,
  default? : String = "",
) -> String {
  let mut i = 0
  while i < args.length() - 1 {
    if args[i] == name {
      return args[i + 1]
    }
    i += 1
  }
  default
}

///|
fn parse_int_option(
  args : ArrayView[String],
  name : String,
  default : Int,
) -> Int {
  let s = parse_text_option(args, name, default="")
  if s == "" {
    return default
  }
  match parse_int_hex(s) {
    Some(n) => n
    None => default
  }
}

///|
fn parse_int_hex(s : String) -> Int? {
  Some(@string.parse_int(s, base=0)) catch {
    _ => None
  }
}

///|
fn has_flag(args : ArrayView[String], name : String) -> Bool {
  let mut i = 0
  while i < args.length() {
    if args[i] == name {
      return true
    }
    i += 1
  }
  false
}
