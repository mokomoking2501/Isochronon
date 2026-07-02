///|
fn main {
  let args = @env.args()
  if args.length() >= 2 && args[1] == "harness-handoffs" {
    let provider = parse_text_option(args, "--provider", default="all")
    for line in provider_handoff_lines(provider) {
      println(line)
    }
    return
  }
  print_help()
}

///|
pub fn provider_handoff_lines(provider : String) -> Array[String] {
  let lines : Array[String] = []
  if provider == "all" || provider == "moonecat" {
    append_moonecat_handoffs(lines)
  }
  if provider == "all" || provider == "profinet" {
    append_profinet_handoffs(lines)
  }
  if lines.length() == 0 {
    lines.push(
      "error unknown-provider=\{provider} allowed=all|moonecat|profinet",
    )
  }
  lines
}

///|
fn append_moonecat_handoffs(lines : Array[String]) -> Unit {
  let report = @moonecat.moonecat_live_command_ownership_report()
  lines.push(
    "provider=moonecat handoffs=\{report.handoff_count} live_default_open_allowed_count=\{report.live_default_open_allowed_count} lockwire_dependency_count=\{report.lockwire_dependency_in_moonecat_count} live_evidence_present=\{bool_text(report.live_evidence_present)}",
  )
  for handoff in @moonecat.moonecat_live_command_handoffs() {
    lines.push(
      "handoff provider=moonecat command=\{handoff.command} capability=\{handoff.capability} binding=\{handoff.required_binding_id} evidence=\{handoff.manual_evidence_slot} entry=\{handoff.provider_harness_entry}",
    )
  }
}

///|
fn append_profinet_handoffs(lines : Array[String]) -> Unit {
  let report = @profinet.profinet_lockwire_io_binding_report()
  lines.push(
    "provider=profinet bindings=\{report.binding_count} legacy_deletion_candidates=\{report.legacy_package_deletion_candidate_count} live_default_open_allowed_count=\{report.live_default_open_allowed_count} lockwire_dependency_count=\{report.direct_profinet_import_count} live_evidence_present=\{bool_text(report.live_evidence_present)}",
  )
  append_profinet_group(
    lines,
    "dcp",
    @profinet.profinet_dcp_live_command_handoffs(),
  )
  append_profinet_group(
    lines,
    "helper",
    @profinet.profinet_helper_live_command_handoffs(),
  )
  append_profinet_group(
    lines,
    "rt-pcap",
    @profinet.profinet_rt_pcap_live_command_handoffs(),
  )
  append_profinet_group(
    lines,
    "root-facade",
    @profinet.profinet_root_facade_native_handoffs(),
  )
}

///|
fn append_profinet_group(
  lines : Array[String],
  group : String,
  handoffs : ArrayView[@profinet.ProfinetLiveCommandHandoff],
) -> Unit {
  for handoff in handoffs {
    lines.push(
      "handoff provider=profinet group=\{group} command=\{handoff.command} capability=\{handoff.capability} binding=\{handoff.required_binding_id} evidence=\{handoff.manual_evidence_slot} entry=\{handoff.provider_harness_entry}",
    )
  }
}

///|
fn print_help() -> Unit {
  println("afate/fieldbus_core provider harness")
  println("commands:")
  println("  - harness-handoffs [--provider all|moonecat|profinet]")
  println("default: no-live handoff inventory only; does not open NIC")
}

///|
fn parse_text_option(
  args : Array[String],
  name : String,
  default~ : String,
) -> String {
  for i in 0..<args.length() {
    if args[i] == name && i + 1 < args.length() {
      return args[i + 1]
    }
  }
  default
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
