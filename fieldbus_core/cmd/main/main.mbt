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
  if args.length() >= 2 && args[1] == "harness-run-plan" {
    let provider = parse_text_option(args, "--provider", default="")
    let handoff = parse_text_option(
      args,
      "--handoff",
      default=parse_text_option(args, "--command", default=""),
    )
    let target = parse_text_option(args, "--target", default="windows-npcap")
    let iface = parse_text_option(
      args,
      "--interface",
      default=parse_text_option(args, "--iface", default=""),
    )
    let confirm = parse_text_option(
      args,
      "--confirm-interface",
      default=parse_text_option(args, "--confirm", default=""),
    )
    let artifact_dir = parse_text_option(
      args,
      "--artifact-dir",
      default="_build/provider-harness-live",
    )
    let allow_live = has_flag(args, "--allow-live") ||
      has_flag(args, "--allow-live-execution")
    for
      line in provider_harness_run_plan_lines(
        provider, handoff, target, iface, allow_live, confirm, artifact_dir,
      ) {
      println(line)
    }
    return
  }
  if args.length() >= 2 && args[1] == "harness-exec" {
    let provider = parse_text_option(args, "--provider", default="")
    let handoff = parse_text_option(
      args,
      "--handoff",
      default=parse_text_option(args, "--command", default=""),
    )
    let target = parse_text_option(args, "--target", default="windows-npcap")
    let iface = parse_text_option(
      args,
      "--interface",
      default=parse_text_option(args, "--iface", default=""),
    )
    let confirm = parse_text_option(
      args,
      "--confirm-interface",
      default=parse_text_option(args, "--confirm", default=""),
    )
    let artifact_dir = parse_text_option(
      args,
      "--artifact-dir",
      default="_build/provider-harness-live",
    )
    let allow_live = has_flag(args, "--allow-live") ||
      has_flag(args, "--allow-live-execution")
    for
      line in provider_harness_run_command_lines(
        provider,
        handoff,
        target,
        iface,
        allow_live,
        confirm,
        artifact_dir,
        parse_repeated_text_option(args, "--provider-arg"),
      ) {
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
pub fn provider_harness_run_plan_lines(
  provider : String,
  handoff : String,
  target : String,
  interface_name : String,
  allow_live_execution : Bool,
  confirm_interface_name : String,
  artifact_dir : String,
) -> Array[String] {
  let request = @evidence.provider_harness_live_run_request(
    provider, handoff, target, interface_name, allow_live_execution, confirm_interface_name,
    artifact_dir,
  )
  @evidence.provider_harness_live_run_plan_lines(
    @evidence.provider_harness_live_run_plan_report(request),
  )
}

///|
pub fn provider_harness_run_command_lines(
  provider : String,
  handoff : String,
  target : String,
  interface_name : String,
  allow_live_execution : Bool,
  confirm_interface_name : String,
  artifact_dir : String,
  provider_args : Array[String],
) -> Array[String] {
  let request = @evidence.provider_harness_live_run_request(
    provider, handoff, target, interface_name, allow_live_execution, confirm_interface_name,
    artifact_dir,
  )
  let plan = @evidence.provider_harness_live_run_plan_report(request)
  @evidence.provider_harness_live_execution_handoff_lines(
    @evidence.provider_harness_live_execution_handoff_report(
      plan, provider_args,
    ),
  )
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
  println(
    "  - harness-run-plan --provider moonecat|profinet --handoff <command> [--target windows-npcap|linux-raw] [--interface <name>] [--allow-live --confirm-interface <name>]",
  )
  println(
    "  - harness-exec --provider moonecat|profinet --handoff <command> [--target windows-npcap|linux-raw] [--interface <name>] [--allow-live --confirm-interface <name>] [--provider-arg <arg> ...]",
  )
  println(
    "default: no-live inventory/plan/command template only; does not open NIC",
  )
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
fn has_flag(args : Array[String], name : String) -> Bool {
  args.any(fn(arg) { arg == name })
}

///|
fn parse_repeated_text_option(
  args : Array[String],
  name : String,
) -> Array[String] {
  let values : Array[String] = []
  for i in 0..<args.length() {
    if args[i] == name && i + 1 < args.length() {
      values.push(args[i + 1])
    }
  }
  values
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
