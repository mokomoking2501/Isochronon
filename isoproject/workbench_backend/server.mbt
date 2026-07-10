///|
/// Native HTTP backend for IsoProject engineering workbench E5B.
///
/// This server exposes the E5A workbench plan, E5C1 read-only project/task
/// resources, a browser shell, and explicit no-live refusal endpoints. It
/// starts a localhost listener, but it does not enumerate Npcap, open a NIC,
/// execute live routes, or claim live evidence.

///|
struct WorkbenchBackendConfig {
  workbench_config : @workbench.WorkbenchServerConfig
} derive(Eq, Debug)

///|
fn workbench_backend_config(
  host? : String = "127.0.0.1",
  port? : Int = 8765,
  adapter? : String = "windows-npcap",
  interface_name? : String = "",
  confirm_interface_name? : String = "",
  allow_live? : Bool = false,
  artifact_dir? : String = "_build/isoproject-workbench",
) -> WorkbenchBackendConfig {
  {
    workbench_config: @workbench.workbench_server_config(
      host~,
      port~,
      adapter~,
      interface_name~,
      confirm_interface_name~,
      allow_live~,
      artifact_dir~,
    ),
  }
}

///|
fn workbench_backend_addr(config : WorkbenchBackendConfig) -> String {
  "\{config.workbench_config.host}:\{config.workbench_config.port}"
}

///|
fn workbench_backend_project_tree_json() -> String {
  @view.workbench_project_tree_resource(@project.iso_project_fixture()).to_json_text()
}

///|
fn workbench_backend_tasks_json() -> String {
  @view.workbench_task_resource(@project.iso_project_fixture()).to_json_text()
}

///|
fn workbench_backend_plan_text(config : WorkbenchBackendConfig) -> String {
  let plan = @workbench.workbench_server_plan(config=config.workbench_config)
  "schema=isoproject.workbench-backend.plan-api.v1 endpoint=/api/workbench/plan status=ok\n" +
  join_lines(@workbench.workbench_server_plan_lines(plan))
}

///|
fn workbench_backend_interfaces_text(config : WorkbenchBackendConfig) -> String {
  let plan = @workbench.workbench_server_plan(config=config.workbench_config)
  let command_preview = match route_command_preview(plan, "/api/interfaces") {
    Some(command) => command
    None => "moon run --target native lockwire/cmd/main -- npcap-list-ifaces"
  }
  "schema=isoproject.workbench-backend.interfaces.v1 endpoint=/api/interfaces status=planned\n" +
  "boundary server_executes_live_io_now=false server_opens_nic_now=false live_evidence_claim=false\n" +
  "handoff owner=lockwire command_preview=\{command_preview}\n" +
  "note=E5B does not enumerate Npcap interfaces; use the handoff command for live interface evidence\n"
}

///|
fn workbench_backend_live_route_refusal_text(
  config : WorkbenchBackendConfig,
) -> String {
  let plan = @workbench.workbench_server_plan(config=config.workbench_config)
  "schema=isoproject.workbench-backend.live-route.v1 endpoint=/api/workbench/live-route status=refused http_status=403\n" +
  "reason=E5B native server exposes plan and refusal only; live route execution remains deferred\n" +
  "deployment_status=\{plan.deployment_status} allow_live=\{bool_text(plan.config.allow_live)} live_gate_satisfied=\{bool_text(plan.live_gate_satisfied)}\n" +
  "boundary server_executes_live_io_now=false server_route_may_open_nic_now=false live_evidence_claim=false\n"
}

///|
fn workbench_backend_not_found_text(path : String) -> String {
  "schema=isoproject.workbench-backend.error.v1 status=not-found path=\{path}\n"
}

///|
async fn handle_workbench_request(
  config : WorkbenchBackendConfig,
  request : @http.Request,
  conn : @http.ServerConnection,
) -> Unit {
  match (request.meth, request.path) {
    (Get, "/") =>
      send_content(
        conn, 200, "OK", "text/html; charset=utf-8", workbench_index_html,
      )
    (Get, "/workbench.js") =>
      send_content(
        conn, 200, "OK", "text/javascript; charset=utf-8", workbench_frontend_js,
      )
    (Get, "/api/workbench/plan") =>
      send_text(conn, 200, "OK", workbench_backend_plan_text(config))
    (Get, "/api/interfaces") =>
      send_text(conn, 200, "OK", workbench_backend_interfaces_text(config))
    (Get, "/api/project/tree") =>
      send_content(
        conn,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_project_tree_json(),
      )
    (Get, "/api/tasks") =>
      send_content(
        conn,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_tasks_json(),
      )
    (Post, "/api/workbench/live-route") =>
      send_text(
        conn,
        403,
        "Forbidden",
        workbench_backend_live_route_refusal_text(config),
      )
    _ =>
      send_text(
        conn,
        404,
        "NotFound",
        workbench_backend_not_found_text(request.path),
      )
  }
}

///|
async fn send_text(
  conn : @http.ServerConnection,
  code : Int,
  reason : String,
  body : String,
) -> Unit {
  send_content(conn, code, reason, "text/plain; charset=utf-8", body)
}

///|
async fn send_content(
  conn : @http.ServerConnection,
  code : Int,
  reason : String,
  content_type : String,
  body : String,
) -> Unit {
  conn
  ..send_response(code, reason, extra_headers={
    "Cache-Control": "no-store",
    "Content-Type": content_type,
    "X-Content-Type-Options": "nosniff",
  })
  ..write(body)
  .end_response()
}

///|
fn route_command_preview(
  plan : @workbench.WorkbenchServerPlan,
  path : String,
) -> String? {
  for route in plan.routes {
    if route.path == path {
      return Some(route.command_preview)
    }
  }
  None
}

///|
fn join_lines(lines : Array[String]) -> String {
  let mut text = ""
  for i in 0..<lines.length() {
    text = text + lines[i] + "\n"
  }
  text
}

///|
fn parse_backend_config(args : Array[String]) -> WorkbenchBackendConfig {
  let host = parse_text_option(args, "--host", default="127.0.0.1")
  let port = parse_int_option(args, "--port", 8765)
  let adapter = parse_text_option(args, "--adapter", default="windows-npcap")
  let iface = parse_text_option(
    args,
    "--iface",
    default=parse_text_option(args, "--interface", default=""),
  )
  let confirm = parse_text_option(
    args,
    "--confirm-interface",
    default=parse_text_option(args, "--confirm", default=""),
  )
  let artifact_dir = parse_text_option(
    args,
    "--artifact-dir",
    default="_build/isoproject-workbench",
  )
  workbench_backend_config(
    host~,
    port~,
    adapter~,
    interface_name=iface,
    confirm_interface_name=confirm,
    allow_live=has_flag(args, "--allow-live"),
    artifact_dir~,
  )
}

///|
fn parse_int_option(args : Array[String], name : String, default : Int) -> Int {
  for i in 0..<args.length() {
    if args[i] == name && i + 1 < args.length() {
      return parse_positive_int_text(args[i + 1])
    }
  }
  default
}

///|
fn parse_positive_int_text(text : String) -> Int {
  if text == "" {
    return 0
  }
  let bytes = @utf8.encode(text)
  let mut value = 0
  for ch in bytes {
    if ch < b'0' || ch > b'9' {
      return 0
    }
    value = value * 10 + ch.to_int() - b'0'.to_int()
  }
  value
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
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}

///|
async fn main {
  let config = parse_backend_config(@env.args())
  let addr = workbench_backend_addr(config)
  let server = @http.Server::new(@socket.Addr::parse(addr), reuse_addr=true, headers={
    "Server": "isoproject-workbench-backend",
  })
  println(
    "schema=isoproject.workbench-backend.start.v1 status=listening addr=http://\{addr}",
  )
  server.run_forever((request, _body, conn) => {
    handle_workbench_request(config, request, conn)
  }) catch {
    err =>
      println(
        "schema=isoproject.workbench-backend.stop.v1 status=terminated error=\{err}",
      )
  }
}
