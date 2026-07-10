///|
/// Workbench server deployment contract for IsoProject E5A.
///
/// This package models the resource routes and Windows/Npcap live gate that a
/// later native HTTP server must implement. It does not listen on a port, spawn
/// background work, open a NIC, or claim live evidence.

///|
pub fn package_id() -> String {
  "isoproject/workbench_server"
}

///|
pub(all) enum WorkbenchRouteKind {
  Interfaces
  ProjectTree
  TaskMonitor
  ProfinetDeviceScan
  MoonEcatDeviceScan
  LiveCommissioning
  OnlineDiagnostics
  EvidencePackage
} derive(Eq, Debug)

///|
pub fn WorkbenchRouteKind::label(self : WorkbenchRouteKind) -> String {
  match self {
    Interfaces => "interfaces"
    ProjectTree => "project-tree"
    TaskMonitor => "task-monitor"
    ProfinetDeviceScan => "profinet-device-scan"
    MoonEcatDeviceScan => "moonecat-device-scan"
    LiveCommissioning => "live-commissioning"
    OnlineDiagnostics => "online-diagnostics"
    EvidencePackage => "evidence-package"
  }
}

///|
pub(all) struct WorkbenchServerConfig {
  host : String
  port : Int
  adapter : String
  interface_name : String
  confirm_interface_name : String
  allow_live : Bool
  artifact_dir : String
} derive(Eq, Debug)

///|
pub fn WorkbenchServerConfig::make(
  host? : String = "127.0.0.1",
  port? : Int = 8765,
  adapter? : String = "windows-npcap",
  interface_name? : String = "",
  confirm_interface_name? : String = "",
  allow_live? : Bool = false,
  artifact_dir? : String = "_build/isoproject-workbench",
) -> WorkbenchServerConfig {
  {
    host,
    port,
    adapter,
    interface_name,
    confirm_interface_name,
    allow_live,
    artifact_dir,
  }
}

///|
pub(all) struct WorkbenchRoute {
  http_method : String
  path : String
  route_kind : WorkbenchRouteKind
  summary : String
  command_preview : String
  requires_live_permission : Bool
  requires_npcap_interface : Bool
  produces_artifact : Bool
  may_open_nic_when_invoked : Bool
} derive(Eq, Debug)

///|
pub(all) struct WorkbenchServerPlan {
  schema : String
  config : WorkbenchServerConfig
  routes : Array[WorkbenchRoute]
  route_count : Int
  live_route_count : Int
  npcap_route_count : Int
  live_gate_satisfied : Bool
  exact_interface_confirmed : Bool
  server_executes_live_io_now : Bool
  may_open_nic_when_route_invoked : Bool
  live_evidence_claim : Bool
  deployment_status : String
  blocker : String?
} derive(Eq, Debug)

///|
pub fn WorkbenchServerPlan::passes_contract(self : WorkbenchServerPlan) -> Bool {
  self.route_count == self.routes.length() &&
  self.route_count == 8 &&
  self.live_route_count == count_live_routes(self.routes) &&
  self.npcap_route_count == count_npcap_routes(self.routes) &&
  !self.server_executes_live_io_now &&
  !self.live_evidence_claim &&
  self.routes.all(fn(route) {
    !route.may_open_nic_when_invoked ||
    (self.live_gate_satisfied && route.requires_live_permission)
  })
}

///|
pub fn WorkbenchServerPlan::live_ready(self : WorkbenchServerPlan) -> Bool {
  self.deployment_status == "live-ready"
}

///|
pub fn workbench_server_config(
  host? : String = "127.0.0.1",
  port? : Int = 8765,
  adapter? : String = "windows-npcap",
  interface_name? : String = "",
  confirm_interface_name? : String = "",
  allow_live? : Bool = false,
  artifact_dir? : String = "_build/isoproject-workbench",
) -> WorkbenchServerConfig {
  WorkbenchServerConfig::make(
    host~,
    port~,
    adapter~,
    interface_name~,
    confirm_interface_name~,
    allow_live~,
    artifact_dir~,
  )
}

///|
pub fn workbench_server_plan(
  config? : WorkbenchServerConfig = WorkbenchServerConfig::make(),
) -> WorkbenchServerPlan {
  let live_gate = workbench_live_gate_satisfied(config)
  let exact = exact_interface_confirmed(config)
  let routes = workbench_routes(config, live_gate)
  {
    schema: "isoproject.workbench-server-plan.v1",
    config,
    routes,
    route_count: routes.length(),
    live_route_count: count_live_routes(routes),
    npcap_route_count: count_npcap_routes(routes),
    live_gate_satisfied: live_gate,
    exact_interface_confirmed: exact,
    server_executes_live_io_now: false,
    may_open_nic_when_route_invoked: live_gate,
    live_evidence_claim: false,
    deployment_status: deployment_status(config, live_gate, exact),
    blocker: deployment_blocker(config, live_gate, exact),
  }
}

///|
pub fn workbench_server_plan_lines(plan : WorkbenchServerPlan) -> Array[String] {
  let lines : Array[String] = []
  lines.push(
    "schema=\{plan.schema} status=\{plan.deployment_status} host=\{plan.config.host} port=\{plan.config.port} adapter=\{plan.config.adapter} route_count=\{plan.route_count} live_route_count=\{plan.live_route_count} npcap_route_count=\{plan.npcap_route_count}",
  )
  lines.push(
    "gate allow_live=\{bool_text(plan.config.allow_live)} interface=\{interface_or_placeholder(plan.config)} confirm_interface=\{confirm_or_placeholder(plan.config)} live_gate_satisfied=\{bool_text(plan.live_gate_satisfied)} exact_interface_confirmed=\{bool_text(plan.exact_interface_confirmed)}",
  )
  lines.push(
    "boundary server_executes_live_io_now=\{bool_text(plan.server_executes_live_io_now)} may_open_nic_when_route_invoked=\{bool_text(plan.may_open_nic_when_route_invoked)} live_evidence_claim=\{bool_text(plan.live_evidence_claim)} artifact_dir=\{plan.config.artifact_dir}",
  )
  match plan.blocker {
    Some(blocker) => lines.push("blocker=\{blocker}")
    None => lines.push("blocker=none")
  }
  for route in plan.routes {
    lines.push(workbench_route_line(route))
  }
  lines
}

///|
pub fn workbench_live_gate_satisfied(config : WorkbenchServerConfig) -> Bool {
  config.allow_live &&
  adapter_is_windows_npcap(config.adapter) &&
  npcap_interface_name_shape(config.interface_name) &&
  exact_interface_confirmed(config)
}

///|
pub fn exact_interface_confirmed(config : WorkbenchServerConfig) -> Bool {
  config.interface_name.trim().length() > 0 &&
  config.interface_name == config.confirm_interface_name
}

///|
fn workbench_routes(
  config : WorkbenchServerConfig,
  live_gate : Bool,
) -> Array[WorkbenchRoute] {
  [
    route(
      @shared.Interfaces.contract().http_method,
      @shared.Interfaces.path(),
      Interfaces,
      "Enumerate Windows/Npcap interfaces through Lockwire.",
      "moon run --target native lockwire/cmd/main -- npcap-list-ifaces",
      false,
      false,
      false,
      false,
    ),
    route(
      @shared.ProjectTree.contract().http_method,
      @shared.ProjectTree.path(),
      ProjectTree,
      "Serve the IsoProject visual engineering tree from the headless model.",
      "moon test isoproject --target wasm-gc --filter isoproject",
      false,
      false,
      false,
      false,
    ),
    route(
      @shared.Tasks.contract().http_method,
      @shared.Tasks.path(),
      TaskMonitor,
      "Expose run/test plan task status and artifact slots.",
      "moon test isoproject/plan --target wasm-gc",
      false,
      false,
      false,
      false,
    ),
    route(
      @shared.ProfinetScan.contract().http_method,
      @shared.ProfinetScan.path(),
      ProfinetDeviceScan,
      "Run PROFINET DCP scan through IsoProject provider live adapter.",
      profinet_scan_command(config, live_gate),
      true,
      true,
      false,
      live_gate,
    ),
    route(
      @shared.MoonEcatScan.contract().http_method,
      @shared.MoonEcatScan.path(),
      MoonEcatDeviceScan,
      "Run MoonECAT scan through IsoProject provider live adapter.",
      moonecat_scan_command(config, live_gate),
      true,
      true,
      false,
      live_gate,
    ),
    route(
      @shared.LiveCommissioning.contract().http_method,
      @shared.LiveCommissioning.path(),
      LiveCommissioning,
      "Execute provider harness live commissioning handoff under exact interface confirmation.",
      provider_harness_command(config, live_gate),
      true,
      true,
      true,
      live_gate,
    ),
    route(
      @shared.DiagnosticsCapture.contract().http_method,
      @shared.DiagnosticsCapture.path(),
      OnlineDiagnostics,
      "Capture a PROFINET pcap artifact through Lockwire Npcap diagnostics.",
      npcap_capture_command(config, live_gate),
      true,
      true,
      true,
      live_gate,
    ),
    route(
      @shared.RuntimeEvidence.contract().http_method,
      @shared.RuntimeEvidence.path(),
      EvidencePackage,
      "Serve runner-reported runtime evidence status without collecting new live evidence.",
      "moon test isoproject/workbench_runtime --target wasm-gc",
      false,
      false,
      true,
      false,
    ),
  ]
}

///|
fn route(
  http_method : String,
  path : String,
  route_kind : WorkbenchRouteKind,
  summary : String,
  command_preview : String,
  requires_live_permission : Bool,
  requires_npcap_interface : Bool,
  produces_artifact : Bool,
  may_open_nic_when_invoked : Bool,
) -> WorkbenchRoute {
  {
    http_method,
    path,
    route_kind,
    summary,
    command_preview,
    requires_live_permission,
    requires_npcap_interface,
    produces_artifact,
    may_open_nic_when_invoked,
  }
}

///|
fn profinet_scan_command(
  config : WorkbenchServerConfig,
  live_gate : Bool,
) -> String {
  "moon run --target native isoproject/cmd/main -- profinet-live-scan --backend npcap --iface " +
  quoted_arg(interface_or_placeholder(config)) +
  " --timeout-ms 3000" +
  live_flag(live_gate)
}

///|
fn moonecat_scan_command(
  config : WorkbenchServerConfig,
  live_gate : Bool,
) -> String {
  "moon run --target native isoproject/cmd/main -- moonecat-live-scan --backend npcap --iface " +
  quoted_arg(interface_or_placeholder(config)) +
  " --timeout-ms 1000" +
  live_flag(live_gate)
}

///|
fn provider_harness_command(
  config : WorkbenchServerConfig,
  live_gate : Bool,
) -> String {
  "moon run --target native fieldbus_core/cmd/main -- harness-exec --provider profinet --handoff scan --target windows-npcap --iface " +
  quoted_arg(interface_or_placeholder(config)) +
  " --confirm-interface " +
  quoted_arg(confirm_or_placeholder(config)) +
  " --artifact-dir " +
  quoted_arg(config.artifact_dir) +
  live_flag(live_gate)
}

///|
fn npcap_capture_command(
  config : WorkbenchServerConfig,
  live_gate : Bool,
) -> String {
  "moon run --target native lockwire/cmd/main -- npcap-capture-pcap --iface " +
  quoted_arg(interface_or_placeholder(config)) +
  " --out " +
  quoted_arg(config.artifact_dir + "/workbench-diagnostics.pcap") +
  " --timeout-ms 100 --filter \"ether proto 0x8892\"" +
  capture_flag(live_gate)
}

///|
fn deployment_status(
  config : WorkbenchServerConfig,
  live_gate : Bool,
  exact : Bool,
) -> String {
  if live_gate {
    "live-ready"
  } else if !config.allow_live {
    "no-live"
  } else if !adapter_is_windows_npcap(config.adapter) {
    "blocked-adapter"
  } else if config.interface_name.trim().length() == 0 {
    "blocked-missing-interface"
  } else if !npcap_interface_name_shape(config.interface_name) {
    "blocked-npcap-interface"
  } else if !exact {
    "blocked-interface-confirmation"
  } else {
    "blocked-live-gate"
  }
}

///|
fn deployment_blocker(
  config : WorkbenchServerConfig,
  live_gate : Bool,
  exact : Bool,
) -> String? {
  if live_gate || !config.allow_live {
    None
  } else if !adapter_is_windows_npcap(config.adapter) {
    Some("adapter must be windows-npcap")
  } else if config.interface_name.trim().length() == 0 {
    Some("interface_name is required before live routes may open Npcap")
  } else if !npcap_interface_name_shape(config.interface_name) {
    Some("interface_name must be a concrete Windows Npcap device path")
  } else if !exact {
    Some("confirm_interface_name must exactly match interface_name")
  } else {
    Some("live gate not satisfied")
  }
}

///|
fn workbench_route_line(route : WorkbenchRoute) -> String {
  "route method=\{route.http_method} path=\{route.path} kind=\{route.route_kind.label()} requires_live=\{bool_text(route.requires_live_permission)} requires_npcap_interface=\{bool_text(route.requires_npcap_interface)} produces_artifact=\{bool_text(route.produces_artifact)} may_open_nic_when_invoked=\{bool_text(route.may_open_nic_when_invoked)} command_preview=\{route.command_preview}"
}

///|
fn count_live_routes(routes : ArrayView[WorkbenchRoute]) -> Int {
  let mut count = 0
  for route in routes {
    if route.requires_live_permission {
      count += 1
    }
  }
  count
}

///|
fn count_npcap_routes(routes : ArrayView[WorkbenchRoute]) -> Int {
  let mut count = 0
  for route in routes {
    if route.requires_npcap_interface {
      count += 1
    }
  }
  count
}

///|
fn adapter_is_windows_npcap(adapter : String) -> Bool {
  adapter == "windows-npcap" || adapter == "npcap"
}

///|
fn npcap_interface_name_shape(interface_name : String) -> Bool {
  interface_name.has_prefix("\\Device\\NPF_")
}

///|
fn interface_or_placeholder(config : WorkbenchServerConfig) -> String {
  if config.interface_name.trim().length() > 0 {
    config.interface_name
  } else {
    "<NPF_INTERFACE_NAME>"
  }
}

///|
fn confirm_or_placeholder(config : WorkbenchServerConfig) -> String {
  if config.confirm_interface_name.trim().length() > 0 {
    config.confirm_interface_name
  } else {
    "<CONFIRM_INTERFACE_NAME>"
  }
}

///|
fn live_flag(live_gate : Bool) -> String {
  if live_gate {
    " --allow-live"
  } else {
    ""
  }
}

///|
fn capture_flag(live_gate : Bool) -> String {
  if live_gate {
    " --allow-capture"
  } else {
    ""
  }
}

///|
fn quoted_arg(value : String) -> String {
  "\"" + value + "\""
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
