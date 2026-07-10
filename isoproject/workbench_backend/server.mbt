///|
/// Native HTTP backend for the IsoProject engineering workbench.
///
/// This server exposes the E5A workbench plan, E5C1 read-only project/task
/// resources, the browser shell, E5C2 typed live-action handoffs, and the E5C3A
/// runner-reported runtime observation store, the E5C4 Object Contract monitor,
/// the E5C3B1 local deterministic runner stream, and E5C5 bounded Npcap
/// interface discovery. It starts a localhost listener and enumerates host
/// interface names, but it does not run a handoff command, open a NIC, execute
/// live I/O, scan devices, capture frames, verify a runtime or trace source, or
/// claim live evidence.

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
fn workbench_backend_project() -> @project.IsoProject {
  @project.iso_project_fixture()
}

///|
fn workbench_backend_runtime_store() -> @runtime.WorkbenchRuntimeStore {
  @runtime.WorkbenchRuntimeStore::new(workbench_backend_project())
}

///|
fn workbench_backend_contract_monitor_store() -> @contract_monitor.WorkbenchContractMonitorStore {
  @contract_monitor.workbench_axis_contract_monitor_store(
    workbench_backend_project(),
  )
}

///|
fn workbench_backend_runner_store() -> @runner.WorkbenchRunnerStore {
  @runner.WorkbenchRunnerStore::new(workbench_backend_project())
}

///|
fn workbench_backend_interface_store() -> @interfaces.WorkbenchInterfaceDiscoveryStore {
  @interfaces.WorkbenchInterfaceDiscoveryStore::new()
}

///|
fn workbench_backend_project_tree_json() -> String {
  @view.workbench_project_tree_resource(workbench_backend_project()).to_json_text()
}

///|
fn workbench_backend_tasks_json() -> String {
  @view.workbench_task_resource(workbench_backend_project()).to_json_text()
}

///|
fn workbench_backend_plan_text(config : WorkbenchBackendConfig) -> String {
  let plan = @workbench.workbench_server_plan(config=config.workbench_config)
  "schema=isoproject.workbench-backend.plan-api.v1 endpoint=/api/workbench/plan status=ok\n" +
  join_lines(@workbench.workbench_server_plan_lines(plan))
}

///|
fn workbench_backend_interfaces_json(
  interface_store : @interfaces.WorkbenchInterfaceDiscoveryStore,
) -> String {
  interface_store.snapshot().to_json_text()
}

///|
fn workbench_backend_refresh_interfaces_json(
  interface_store : @interfaces.WorkbenchInterfaceDiscoveryStore,
) -> String {
  interface_store.refresh().to_json_text()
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
  root : @async.TaskGroup[Unit],
  config : WorkbenchBackendConfig,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  contract_monitor_store : @contract_monitor.WorkbenchContractMonitorStore,
  runner_store : @runner.WorkbenchRunnerStore,
  interface_store : @interfaces.WorkbenchInterfaceDiscoveryStore,
  runner_task_slot : Ref[@async.Task[Unit]?],
  request : @http.Request,
  body : &@io.Reader,
  conn : @http.ServerConnection,
) -> Unit {
  if request.meth == Get &&
    request.path.has_prefix("/api/runtime/runner/stream") {
    respond_runner_stream(request, conn, runner_store)
    return
  }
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
      send_content(
        conn,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_interfaces_json(interface_store),
      )
    (Post, "/api/interfaces/refresh") =>
      send_content(
        conn,
        200,
        "OK",
        "application/json; charset=utf-8",
        workbench_backend_refresh_interfaces_json(interface_store),
      )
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
    (Get, "/api/runtime") =>
      send_content(
        conn,
        200,
        "OK",
        "application/json; charset=utf-8",
        runtime_store.resources().to_json_text(),
      )
    (Get, "/api/runtime/snapshot") =>
      send_content(
        conn,
        200,
        "OK",
        "application/json; charset=utf-8",
        runtime_store.snapshot().to_json_text(),
      )
    (Get, "/api/runtime/diagnostics") =>
      send_content(
        conn,
        200,
        "OK",
        "application/json; charset=utf-8",
        runtime_store.diagnostics().to_json_text(),
      )
    (Get, "/api/runtime/evidence") =>
      send_content(
        conn,
        200,
        "OK",
        "application/json; charset=utf-8",
        runtime_store.evidence().to_json_text(),
      )
    (Get, "/api/runtime/contracts") =>
      send_content(
        conn,
        200,
        "OK",
        "application/json; charset=utf-8",
        contract_monitor_store.resource().to_json_text(),
      )
    (Get, "/api/runtime/runner") =>
      send_content(
        conn,
        200,
        "OK",
        "application/json; charset=utf-8",
        runner_store.resource().to_json_text(),
      )
    (Post, "/api/runtime/runner/start") =>
      respond_runner_start(
        root, conn, runner_store, runner_task_slot, runtime_store, contract_monitor_store,
        body,
      )
    (Post, "/api/runtime/runner/stop") =>
      respond_runner_stop(conn, runner_store, runner_task_slot, runtime_store)
    (Post, "/api/runtime/observations") =>
      respond_runtime_observation(conn, runtime_store, body)
    (Post, "/api/runtime/contracts/observations") =>
      respond_contract_monitor_observation(
        conn, contract_monitor_store, runtime_store, body,
      )
    (Post, "/api/provider/profinet/scan") =>
      respond_live_action(conn, @view.ProfinetScan, interface_store, body)
    (Post, "/api/provider/moonecat/scan") =>
      respond_live_action(conn, @view.MoonEcatScan, interface_store, body)
    (Post, "/api/commissioning/live") =>
      respond_live_action(conn, @view.LiveCommissioning, interface_store, body)
    (Post, "/api/diagnostics/capture") =>
      respond_live_action(conn, @view.DiagnosticsCapture, interface_store, body)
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
async fn respond_runner_start(
  root : @async.TaskGroup[Unit],
  conn : @http.ServerConnection,
  runner_store : @runner.WorkbenchRunnerStore,
  runner_task_slot : Ref[@async.Task[Unit]?],
  runtime_store : @runtime.WorkbenchRuntimeStore,
  contract_monitor_store : @contract_monitor.WorkbenchContractMonitorStore,
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  let outcome = match
    @runner.workbench_runner_start_request_from_json(raw_body) {
    Some(request) => runner_store.start(request)
    None => {
      let response = @runner.workbench_runner_invalid_json_response(
        runner_store,
      )
      send_runner_action(conn, response)
      return
    }
  }
  match outcome.session {
    Some(session) => {
      match runner_task_slot.val {
        Some(previous) => previous.cancel()
        None => ()
      }
      let task = root.spawn(no_wait=true, allow_failure=true, () => {
        try {
          guard runner_store.mark_running(session, runtime_store) else {
            return
          }
          let execution = @runner.workbench_runner_execute(session)
          guard runner_store.mark_executed(session, execution) else { return }
          for index in 0..<execution.event_count() {
            @async.sleep(session.pace_ms())
            guard runner_store.record_trace_event(session, execution, index) else {
              return
            }
          }
          ignore(
            runner_store.complete(
              session, execution, runtime_store, contract_monitor_store,
            ),
          )
        } catch {
          error =>
            runner_store.fail_if_active(
              session,
              runtime_store,
              "runner task failed: " + to_repr(error).to_string(),
            )
        }
      })
      runner_task_slot.val = Some(task)
    }
    None => ()
  }
  send_runner_action(conn, outcome.response)
}

///|
async fn respond_runner_stop(
  conn : @http.ServerConnection,
  runner_store : @runner.WorkbenchRunnerStore,
  runner_task_slot : Ref[@async.Task[Unit]?],
  runtime_store : @runtime.WorkbenchRuntimeStore,
) -> Unit {
  let response = runner_store.stop(runtime_store)
  if response.status == "stopped" {
    match runner_task_slot.val {
      Some(task) => task.cancel()
      None => ()
    }
    runner_task_slot.val = None
  }
  send_runner_action(conn, response)
}

///|
async fn send_runner_action(
  conn : @http.ServerConnection,
  response : @runner.WorkbenchRunnerActionResponse,
) -> Unit {
  send_content(
    conn,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
async fn respond_runner_stream(
  request : @http.Request,
  conn : @http.ServerConnection,
  runner_store : @runner.WorkbenchRunnerStore,
) -> Unit {
  let session_id = runner_store.resource().source_session_id
  if session_id.length() == 0 {
    send_content(
      conn, 409, "Conflict", "application/json; charset=utf-8", "{\"schema\":\"isoproject.workbench.runner-stream-error.v1\",\"status\":\"no-session\",\"live_evidence_claim\":false}",
    )
    return
  }
  let ws = @websocket.Conn::from_http_server(request, conn)
  defer ws.close()
  let mut cursor = runner_stream_cursor(request.path)
  try {
    for ;; {
      let page = runner_store.events_after(session_id, cursor)
      match page.gap_frame() {
        Some(gap) => ws.send_text(gap.to_json_text())
        None => ()
      }
      for event in page.events {
        ws.send_text(event.to_json_text())
      }
      cursor = page.next_sequence
      if page.terminal {
        ws.send_close() catch {
          _ => ()
        }
        return
      }
      @async.sleep(25)
    }
  } catch {
    _ => ws.send_close() catch { _ => () }
  }
}

///|
fn runner_stream_cursor(path : String) -> Int {
  let path_parts = path.split("?").to_array()
  if path_parts.length() < 2 {
    return 0
  }
  for field in path_parts[1].split("&") {
    let pair = field.split("=").to_array()
    if pair.length() == 2 && pair[0] == "after" {
      return parse_positive_int_text(pair[1].to_owned())
    }
  }
  0
}

///|
async fn respond_runtime_observation(
  conn : @http.ServerConnection,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  let response = workbench_runtime_response_from_text(runtime_store, raw_body)
  send_content(
    conn,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
fn workbench_runtime_response_from_text(
  runtime_store : @runtime.WorkbenchRuntimeStore,
  raw_body : String,
) -> @runtime.WorkbenchRuntimeIngestResponse {
  match @runtime.workbench_runtime_observation_request_from_json(raw_body) {
    Some(request) => runtime_store.ingest(request)
    None =>
      @runtime.workbench_runtime_invalid_json_response(
        runtime_store.snapshot().sequence,
      )
  }
}

///|
async fn respond_contract_monitor_observation(
  conn : @http.ServerConnection,
  contract_monitor_store : @contract_monitor.WorkbenchContractMonitorStore,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  let response = workbench_contract_monitor_response_from_text(
    contract_monitor_store, runtime_store, raw_body,
  )
  send_content(
    conn,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
fn workbench_contract_monitor_response_from_text(
  contract_monitor_store : @contract_monitor.WorkbenchContractMonitorStore,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  raw_body : String,
) -> @contract_monitor.WorkbenchContractMonitorIngestResponse {
  match @contract_monitor.workbench_contract_trace_request_from_json(raw_body) {
    Some(request) =>
      contract_monitor_store.ingest(request, runtime_store.snapshot())
    None =>
      @contract_monitor.workbench_contract_monitor_invalid_json_response(
        contract_monitor_store.resource().monitor_sequence,
      )
  }
}

///|
async fn respond_live_action(
  conn : @http.ServerConnection,
  kind : @view.WorkbenchLiveActionKind,
  interface_store : @interfaces.WorkbenchInterfaceDiscoveryStore,
  body : &@io.Reader,
) -> Unit {
  let raw_body = body.read_all().text() catch { _ => "" }
  let response = workbench_live_action_response_from_text(
    kind,
    raw_body,
    interface_store.snapshot(),
  )
  send_content(
    conn,
    response.http_status,
    http_reason(response.http_status),
    "application/json; charset=utf-8",
    response.to_json_text(),
  )
}

///|
fn workbench_live_action_response_from_text(
  kind : @view.WorkbenchLiveActionKind,
  raw_body : String,
  interface_snapshot : @interfaces.WorkbenchInterfaceDiscoverySnapshot,
) -> @view.WorkbenchLiveActionResponse {
  match @view.workbench_live_action_request_from_json(raw_body) {
    Some(request) =>
      @view.workbench_live_action_response(kind, request).with_interfaces_observed(
        interface_snapshot.contains_exact(request.interface_name),
      )
    None => @view.workbench_live_action_invalid_json_response(kind)
  }
}

///|
fn http_reason(status : Int) -> String {
  match status {
    202 => "Accepted"
    400 => "Bad Request"
    409 => "Conflict"
    403 => "Forbidden"
    422 => "Unprocessable Entity"
    _ => "Error"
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
  let runtime_store = workbench_backend_runtime_store()
  let contract_monitor_store = workbench_backend_contract_monitor_store()
  let runner_store = workbench_backend_runner_store()
  let interface_store = workbench_backend_interface_store()
  let runner_task_slot : Ref[@async.Task[Unit]?] = Ref(None)
  let addr = workbench_backend_addr(config)
  let server = @http.Server::new(@socket.Addr::parse(addr), reuse_addr=true, headers={
    "Server": "isoproject-workbench-backend",
  })
  println(
    "schema=isoproject.workbench-backend.start.v1 status=listening addr=http://\{addr}",
  )
  @async.with_task_group(root => {
    server.run_forever((request, body, conn) => {
      handle_workbench_request(
        root, config, runtime_store, contract_monitor_store, runner_store, interface_store,
        runner_task_slot, request, body, conn,
      )
    })
  }) catch {
    err =>
      println(
        "schema=isoproject.workbench-backend.stop.v1 status=terminated error=\{err}",
      )
  }
}
