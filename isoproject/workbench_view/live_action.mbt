///|
/// Typed live-action handoff contracts for the engineering workbench.
///
/// A handoff-ready response exposes the E5A command preview but never executes
/// it. The native backend remains a no-execution planning surface in E5C2.

///|
pub(all) enum WorkbenchLiveActionKind {
  ProfinetScan
  MoonEcatScan
  LiveCommissioning
  DiagnosticsCapture
} derive(Eq, Debug)

///|
pub fn WorkbenchLiveActionKind::label(self : WorkbenchLiveActionKind) -> String {
  match self {
    ProfinetScan => "profinet-scan"
    MoonEcatScan => "moonecat-scan"
    LiveCommissioning => "live-commissioning"
    DiagnosticsCapture => "diagnostics-capture"
  }
}

///|
fn WorkbenchLiveActionKind::endpoint(
  self : WorkbenchLiveActionKind,
) -> @shared.WorkbenchApiEndpoint {
  match self {
    ProfinetScan => @shared.ProfinetScan
    MoonEcatScan => @shared.MoonEcatScan
    LiveCommissioning => @shared.LiveCommissioning
    DiagnosticsCapture => @shared.DiagnosticsCapture
  }
}

///|
pub fn WorkbenchLiveActionKind::path(self : WorkbenchLiveActionKind) -> String {
  self.endpoint().path()
}

///|
pub(all) struct WorkbenchLiveActionResponse {
  schema : String
  status : String
  http_status : Int
  action : String
  path : String
  gate_status : String
  adapter : String
  interface_name : String
  confirm_interface_name : String
  allow_live : Bool
  live_gate_satisfied : Bool
  exact_interface_confirmed : Bool
  interfaces_observed : Bool
  command_handoff_ready : Bool
  command_preview : String
  route_may_open_nic_when_executed : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  artifact_dir : String
  blocker : String?
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchLiveActionResponse::to_json_text(
  self : WorkbenchLiveActionResponse,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchLiveActionResponse::passes_no_execution_boundary(
  self : WorkbenchLiveActionResponse,
) -> Bool {
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim &&
  self.command_handoff_ready ==
  (
    self.status == "handoff-ready" &&
    self.http_status == 202 &&
    self.live_gate_satisfied
  ) &&
  (!self.route_may_open_nic_when_executed || self.live_gate_satisfied)
}

///|
/// Attaches exact-name host inventory context without changing the handoff gate
/// or claiming that a NIC was opened.
pub fn WorkbenchLiveActionResponse::with_interfaces_observed(
  self : WorkbenchLiveActionResponse,
  interfaces_observed : Bool,
) -> WorkbenchLiveActionResponse {
  { ..self, interfaces_observed, }
}

///|
pub fn workbench_live_action_response(
  kind : WorkbenchLiveActionKind,
  request : @shared.WorkbenchLiveActionRequest,
) -> WorkbenchLiveActionResponse {
  let config = @workbench.workbench_server_config(
    adapter=request.adapter,
    interface_name=request.interface_name,
    confirm_interface_name=request.confirm_interface_name,
    allow_live=request.allow_live,
    artifact_dir=request.artifact_dir,
  )
  let plan = @workbench.workbench_server_plan(config~)
  let route = route_for_path(plan, kind.path())
  let route_found = route is Some(_)
  let request_issues = @shared.workbench_live_action_request_issues(request)
  let handoff_ready = plan.live_gate_satisfied &&
    route_found &&
    request_issues.is_empty()
  let status = if handoff_ready {
    "handoff-ready"
  } else if !request.allow_live {
    "refused"
  } else {
    "blocked"
  }
  let http_status = if handoff_ready {
    202
  } else if !request.allow_live {
    403
  } else {
    422
  }
  let blocker = if handoff_ready {
    None
  } else if !request.allow_live {
    Some("allow_live must be true before a live action handoff is prepared")
  } else if !route_found {
    Some("workbench action route is not present in the E5A server plan")
  } else if !plan.live_gate_satisfied {
    plan.blocker
  } else if !request_issues.is_empty() {
    Some(join_live_action_issues(request_issues))
  } else {
    plan.blocker
  }
  {
    schema: kind.endpoint().response_schema(),
    status,
    http_status,
    action: kind.label(),
    path: kind.path(),
    gate_status: if plan.live_gate_satisfied && !request_issues.is_empty() {
      "blocked-validation"
    } else {
      plan.deployment_status
    },
    adapter: request.adapter,
    interface_name: request.interface_name,
    confirm_interface_name: request.confirm_interface_name,
    allow_live: request.allow_live,
    live_gate_satisfied: plan.live_gate_satisfied,
    exact_interface_confirmed: plan.exact_interface_confirmed,
    interfaces_observed: false,
    command_handoff_ready: handoff_ready,
    command_preview: match route {
      Some(route) => route.command_preview
      None => ""
    },
    route_may_open_nic_when_executed: match route {
      Some(route) => route.may_open_nic_when_invoked
      None => false
    },
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    artifact_dir: request.artifact_dir,
    blocker,
  }
}

///|
fn join_live_action_issues(issues : ArrayView[String]) -> String {
  let mut text = ""
  for index in 0..<issues.length() {
    if index > 0 {
      text += ", "
    }
    text += issues[index]
  }
  text
}

///|
pub fn workbench_live_action_invalid_json_response(
  kind : WorkbenchLiveActionKind,
) -> WorkbenchLiveActionResponse {
  {
    schema: kind.endpoint().response_schema(),
    status: "invalid-json",
    http_status: 400,
    action: kind.label(),
    path: kind.path(),
    gate_status: "invalid-request",
    adapter: "",
    interface_name: "",
    confirm_interface_name: "",
    allow_live: false,
    live_gate_satisfied: false,
    exact_interface_confirmed: false,
    interfaces_observed: false,
    command_handoff_ready: false,
    command_preview: "",
    route_may_open_nic_when_executed: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    artifact_dir: "",
    blocker: Some("request body is not valid WorkbenchLiveActionRequest JSON"),
  }
}

///|
fn route_for_path(
  plan : @workbench.WorkbenchServerPlan,
  path : String,
) -> @workbench.WorkbenchRoute? {
  for route in plan.routes {
    if route.path == path {
      return Some(route)
    }
  }
  None
}
