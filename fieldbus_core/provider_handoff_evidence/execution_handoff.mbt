///|
/// Provider live execution handoff command policy.
///
/// This turns an already validated provider run plan into a provider-owned CLI
/// argv template. It still does not spawn a process or open a NIC; the shell
/// runner/operator remains the execution layer.

///|
pub fn provider_harness_live_execution_handoff_schema() -> String {
  "fieldbus_core.provider-harness-live-execution-handoff.v1"
}

///|
pub(all) struct ProviderHarnessLiveExecutionHandoffReport {
  schema : String
  status : String
  plan_schema : String
  plan_status : String
  provider : String
  handoff_command : String
  target : String
  provider_cli_package : String
  provider_interface_flag : String
  provider_interface_required : Bool
  provider_backend_arg : String
  interface_name : String
  executable : String
  argv : Array[String]
  argv_count : Int
  command_text : String
  provider_arg_count : Int
  provider_args_required : Bool
  artifact_dir : String
  manual_evidence_slot : String
  live_execution_authorized : Bool
  may_open_device_when_run : Bool
  executes_live_io_now : Bool
  requires_external_runner : Bool
  protocol_stack_dependency : String
  provider_harness_boundary_ok : Bool
  policy_failure_count : Int
  replaces_shell_execution : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug)

///|
pub fn provider_harness_live_execution_handoff_report(
  plan : ProviderHarnessLiveRunPlanReport,
  provider_args : Array[String],
) -> ProviderHarnessLiveExecutionHandoffReport {
  let cli_package = provider_cli_package(plan.provider)
  let interface_required = provider_command_uses_interface(
    plan.provider,
    plan.handoff_command,
  )
  let cli_available = provider_command_has_cli(
    plan.provider,
    plan.handoff_command,
  )
  let interface_flag = provider_interface_flag(
    plan.provider,
    interface_required,
  )
  let backend_arg = provider_backend_arg(plan.provider, plan.target)
  let args_required = provider_command_requires_extra_args(
    plan.provider,
    plan.handoff_command,
  )
  let status = provider_execution_handoff_status(
    plan, cli_available, provider_args,
  )
  let may_open = status == "live-command-ready" &&
    plan.live_execution_authorized
  let argv = provider_execution_handoff_argv(
    plan, cli_package, interface_flag, interface_required, backend_arg, provider_args,
  )
  let policy_failure_count = count_provider_execution_policy_failures(
    plan, cli_package, cli_available, interface_flag, interface_required, status,
    args_required, provider_args,
  )
  {
    schema: provider_harness_live_execution_handoff_schema(),
    status,
    plan_schema: plan.schema,
    plan_status: plan.status,
    provider: plan.provider,
    handoff_command: plan.handoff_command,
    target: plan.target,
    provider_cli_package: cli_package,
    provider_interface_flag: interface_flag,
    provider_interface_required: interface_required,
    provider_backend_arg: backend_arg,
    interface_name: provider_execution_interface_name(
      plan.interface_name,
      interface_required,
    ),
    executable: "moon",
    argv,
    argv_count: argv.length(),
    command_text: provider_execution_command_text(argv),
    provider_arg_count: provider_args.length(),
    provider_args_required: args_required,
    artifact_dir: plan.artifact_dir,
    manual_evidence_slot: plan.manual_evidence_slot,
    live_execution_authorized: plan.live_execution_authorized,
    may_open_device_when_run: may_open,
    executes_live_io_now: false,
    requires_external_runner: true,
    protocol_stack_dependency: plan.protocol_stack_dependency,
    provider_harness_boundary_ok: plan.provider_harness_boundary_ok,
    policy_failure_count,
    replaces_shell_execution: false,
    live_evidence_claim: false,
  }
}

///|
pub fn ProviderHarnessLiveExecutionHandoffReport::passes(
  self : ProviderHarnessLiveExecutionHandoffReport,
) -> Bool {
  self.schema == provider_harness_live_execution_handoff_schema() &&
  (
    self.status == "dry-run-command-ready" ||
    self.status == "live-command-ready"
  ) &&
  self.plan_schema == provider_harness_live_run_plan_schema() &&
  (
    self.plan_status == "dry-run-plan-ready" ||
    self.plan_status == "live-run-authorized"
  ) &&
  self.provider_cli_package != "" &&
  (
    (self.provider_interface_required && self.provider_interface_flag != "") ||
    (!self.provider_interface_required && self.provider_interface_flag == "")
  ) &&
  self.executable == "moon" &&
  self.argv_count == self.argv.length() &&
  self.argv_count >= 5 &&
  self.command_text != "" &&
  self.protocol_stack_dependency == "none" &&
  self.provider_harness_boundary_ok &&
  self.policy_failure_count == 0 &&
  !self.executes_live_io_now &&
  self.requires_external_runner &&
  !self.replaces_shell_execution &&
  !self.live_evidence_claim &&
  (
    (
      self.status == "dry-run-command-ready" &&
      !self.live_execution_authorized &&
      !self.may_open_device_when_run
    ) ||
    (
      self.status == "live-command-ready" &&
      self.live_execution_authorized &&
      self.may_open_device_when_run
    )
  )
}

///|
pub fn provider_harness_live_execution_handoff_lines(
  report : ProviderHarnessLiveExecutionHandoffReport,
) -> Array[String] {
  [
    "schema=\{report.schema} status=\{report.status} provider=\{report.provider} handoff=\{report.handoff_command} target=\{report.target}",
    "command executable=\{report.executable} argv_count=\{report.argv_count} text=\{report.command_text}",
    "provider package=\{report.provider_cli_package} interface_flag=\{report.provider_interface_flag} interface_required=\{bool_text(report.provider_interface_required)} backend_arg=\{report.provider_backend_arg} provider_args_required=\{bool_text(report.provider_args_required)} provider_arg_count=\{report.provider_arg_count}",
    "execution live_authorized=\{bool_text(report.live_execution_authorized)} executes_live_io_now=\{bool_text(report.executes_live_io_now)} may_open_device_when_run=\{bool_text(report.may_open_device_when_run)} requires_external_runner=\{bool_text(report.requires_external_runner)}",
    "boundary protocol_stack_dependency=\{report.protocol_stack_dependency} provider_harness_boundary_ok=\{bool_text(report.provider_harness_boundary_ok)} live_evidence_claim=\{bool_text(report.live_evidence_claim)} policy_failure_count=\{report.policy_failure_count}",
    "artifacts manual_evidence_slot=\{report.manual_evidence_slot} artifact_dir=\{report.artifact_dir}",
  ]
}

///|
fn provider_execution_handoff_status(
  plan : ProviderHarnessLiveRunPlanReport,
  cli_available : Bool,
  provider_args : ArrayView[String],
) -> String {
  if !plan.passes() {
    "blocked-plan"
  } else if !cli_available {
    "blocked-provider-cli-unavailable"
  } else if !plan.live_execution_authorized {
    "dry-run-command-ready"
  } else if provider_command_requires_extra_args(
      plan.provider,
      plan.handoff_command,
    ) &&
    provider_args.length() == 0 {
    "blocked-missing-provider-args"
  } else {
    "live-command-ready"
  }
}

///|
fn count_provider_execution_policy_failures(
  plan : ProviderHarnessLiveRunPlanReport,
  cli_package : String,
  cli_available : Bool,
  interface_flag : String,
  interface_required : Bool,
  status : String,
  provider_args_required : Bool,
  provider_args : ArrayView[String],
) -> Int {
  bool_count(!plan.passes()) +
  bool_count(!cli_available) +
  bool_count(cli_package == "") +
  bool_count(interface_required && interface_flag == "") +
  bool_count(!interface_required && interface_flag != "") +
  bool_count(status == "blocked-plan") +
  bool_count(status == "blocked-provider-cli-unavailable") +
  bool_count(status == "blocked-missing-provider-args") +
  bool_count(
    provider_args_required &&
    plan.live_execution_authorized &&
    provider_args.length() == 0,
  ) +
  bool_count(plan.executes_live_io_now) +
  bool_count(plan.protocol_stack_dependency != "none") +
  bool_count(!plan.provider_harness_boundary_ok) +
  bool_count(plan.live_evidence_claim)
}

///|
fn provider_execution_handoff_argv(
  plan : ProviderHarnessLiveRunPlanReport,
  cli_package : String,
  interface_flag : String,
  interface_required : Bool,
  backend_arg : String,
  provider_args : ArrayView[String],
) -> Array[String] {
  let argv : Array[String] = [
    "moon",
    "run",
    cli_package,
    "--",
    plan.handoff_command,
  ]
  if backend_arg != "" {
    argv.push("--backend")
    argv.push(backend_arg)
  }
  if interface_required {
    argv.push(interface_flag)
    argv.push(
      provider_execution_interface_name(plan.interface_name, interface_required),
    )
  }
  for arg in provider_args {
    argv.push(arg)
  }
  argv
}

///|
fn provider_execution_command_text(argv : ArrayView[String]) -> String {
  let parts : Array[String] = []
  for arg in argv {
    parts.push(provider_execution_shell_arg(arg))
  }
  parts.join(" ")
}

///|
fn provider_execution_shell_arg(arg : String) -> String {
  if provider_execution_arg_needs_quote(arg) {
    "'" + arg.replace(old="'", new="''") + "'"
  } else {
    arg
  }
}

///|
fn provider_execution_arg_needs_quote(arg : String) -> Bool {
  arg == "" ||
  arg.contains(" ") ||
  arg.contains("\\") ||
  arg.contains("{") ||
  arg.contains("}") ||
  arg.contains("<") ||
  arg.contains(">")
}

///|
fn provider_execution_interface_name(
  name : String,
  interface_required : Bool,
) -> String {
  if !interface_required {
    ""
  } else if name == "" {
    "<INTERFACE_NAME>"
  } else {
    name
  }
}

///|
fn provider_cli_package(provider : String) -> String {
  if provider == "moonecat" {
    "MoonECAT/cmd/main"
  } else if provider == "profinet" {
    "profinet_master/cmd/main"
  } else {
    ""
  }
}

///|
fn provider_interface_flag(
  provider : String,
  interface_required : Bool,
) -> String {
  if !interface_required {
    ""
  } else if provider == "moonecat" {
    "--if"
  } else if provider == "profinet" {
    "--iface"
  } else {
    ""
  }
}

///|
fn provider_backend_arg(provider : String, target : String) -> String {
  if provider != "moonecat" {
    ""
  } else if target == "windows-npcap" {
    "native-windows-npcap"
  } else if target == "linux-raw" {
    "native-linux-raw"
  } else {
    "native"
  }
}

///|
fn provider_command_requires_extra_args(
  provider : String,
  command : String,
) -> Bool {
  if provider == "moonecat" {
    command == "read-sii" ||
    command == "state" ||
    command == "diagnosis" ||
    command == "od" ||
    command == "startup-trace"
  } else if provider == "profinet" {
    command != "scan" &&
    command != "lldp-capture" &&
    command != "alarm-listen" &&
    command != "scan_dcp_devices" &&
    command != "scan_dcp_devices_text"
  } else {
    true
  }
}

///|
fn provider_command_uses_interface(provider : String, command : String) -> Bool {
  if provider == "moonecat" {
    command != "list-if"
  } else if provider == "profinet" {
    command != "rpc-probe" &&
    command != "snmp-get" &&
    !provider_command_is_root_facade(command)
  } else {
    false
  }
}

///|
fn provider_command_has_cli(provider : String, command : String) -> Bool {
  if provider == "moonecat" {
    true
  } else if provider == "profinet" {
    !provider_command_is_root_facade(command)
  } else {
    false
  }
}

///|
fn provider_command_is_root_facade(command : String) -> Bool {
  command == "scan_dcp_devices" ||
  command == "scan_dcp_devices_text" ||
  command == "live_get_dcp_response" ||
  command == "live_set_station_name" ||
  command == "live_set_ip_parameters" ||
  command == "validate_scanned_devices_against_gsd_file_with_timings" ||
  command == "validate_live_set_name_against_gsd_file" ||
  command == "validate_live_set_ip_against_gsd_file"
}
