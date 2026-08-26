///|
let index_html : String =
  #|<!doctype html>
  #|<html lang="en">
  #|<head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Isochronon Workbench</title></head>
  #|<body><noscript>Isochronon Workbench requires JavaScript.</noscript><script src="/frontend.js"></script></body>
  #|</html>

///|
priv enum RequestText {
  RequestBody(String)
  RequestTooLarge
  RequestInvalidUtf8
}

///|
async fn read_request_text(body : &@io.Reader, capacity : Int) -> RequestText {
  let limit = capacity + 1
  let buffer = FixedArray::make(limit, b'0')
  let mut received = 0
  while received < limit {
    let count = body.read(buffer, offset=received, max_len=limit - received)
    if count == 0 {
      break
    }
    received = received + count
  }
  if received > capacity {
    return RequestTooLarge
  }
  let bytes = buffer.unsafe_reinterpret_as_bytes()[:received]
  let text = @utf8.decode(bytes) catch { _ => return RequestInvalidUtf8 }
  RequestBody(text)
}

///|
fn route_path(path : String) -> String {
  match path.split_once("?") {
    Some((head, _)) => head.to_owned()
    None => path
  }
}

///|
fn cursor_from_path(path : String) -> Int64 {
  let marker = "cursor="
  let index = path.find(marker)
  match index {
    None => 1L
    Some(offset) => {
      let text = path[offset + marker.length():]
      let mut value = 0L
      for char in text {
        if char < '0' || char > '9' {
          return 1L
        }
        value = value * 10L + (char.to_int() - '0'.to_int()).to_int64()
      }
      if value > 0L {
        value
      } else {
        1L
      }
    }
  }
}

///|
async fn send_content(
  conn : @http.ServerConnection,
  status : Int,
  reason : String,
  content_type : String,
  body : String,
) -> Unit {
  conn
  ..send_response(status, reason, extra_headers={
    "Cache-Control": "no-store",
    "Content-Type": content_type,
    "X-Content-Type-Options": "nosniff",
  })
  ..write(body)
  .end_response()
}

///|
async fn send_frontend(conn : @http.ServerConnection) -> Unit {
  conn
  ..send_response(200, "OK", extra_headers={
    "Cache-Control": "no-cache",
    "Content-Encoding": "gzip",
    "Content-Type": "text/javascript; charset=utf-8",
    "Vary": "Accept-Encoding",
    "X-Content-Type-Options": "nosniff",
  })
  ..write(embedded_workbench_frontend_js_gz)
  .end_response()
}

///|
async fn send_error(
  conn : @http.ServerConnection,
  status : Int,
  code : String,
  message : String,
) -> Unit {
  send_content(
    conn,
    status,
    if status == 400 {
      "Bad Request"
    } else if status == 404 {
      "Not Found"
    } else if status == 409 {
      "Conflict"
    } else if status == 413 {
      "Content Too Large"
    } else if status == 422 {
      "Unprocessable Content"
    } else {
      "Internal Server Error"
    },
    "application/json; charset=utf-8",
    @api.encode_error_response({
      schema: "isochronon.workbench.error.v1",
      code,
      message,
    }),
  )
}

///|
async fn request_body_or_error(
  body : &@io.Reader,
  conn : @http.ServerConnection,
) -> String? {
  match read_request_text(body, 1_048_576) {
    RequestBody(text) => Some(text)
    RequestTooLarge => {
      send_error(
        conn, 413, "request-too-large", "request exceeds 1048576 bytes",
      )
      None
    }
    RequestInvalidUtf8 => {
      send_error(conn, 400, "invalid-utf8", "request body is not UTF-8")
      None
    }
  }
}

///|
async fn send_application_error(
  conn : @http.ServerConnection,
  error : @application.WorkbenchApplicationError,
) -> Unit {
  match error {
    @application.ProjectRejected(messages) =>
      send_error(conn, 422, "project-rejected", messages.join("; "))
    @application.RevisionConflict(_, _) =>
      send_error(conn, 409, "revision-conflict", "\{Repr(error)}")
    @application.SessionConflict(_) =>
      send_error(conn, 409, "session-conflict", "\{Repr(error)}")
    @application.SessionNotFound(_) =>
      send_error(conn, 409, "session-not-found", "\{Repr(error)}")
    @application.InvalidApplicationState(_) =>
      send_error(conn, 409, "invalid-state", "\{Repr(error)}")
    _ => send_error(conn, 500, "application-error", "\{Repr(error)}")
  }
}

///|
async fn handle_request_locked(
  app : @application.WorkbenchApplication,
  request : @http.Request,
  body : &@io.Reader,
  conn : @http.ServerConnection,
) -> Unit {
  let path = route_path(request.path)
  if request.meth == Get && path == "/" {
    send_content(conn, 200, "OK", "text/html; charset=utf-8", index_html)
    return
  }
  if request.meth == Get && path == "/frontend.js" {
    send_frontend(conn)
    return
  }
  if request.meth == Get && path == "/api/project" {
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_project_response(app.project()),
    )
    return
  }
  if request.meth == Get && path == "/api/run" {
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_run_response(app.run(cursor=cursor_from_path(request.path))),
    )
    return
  }
  if request.meth == Get && path == "/api/artifact" {
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_artifact_response(app.artifact()),
    )
    return
  }
  if request.meth == Get && path == "/api/host" {
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_host_response(app.host(listener_bound=true)),
    )
    return
  }
  if request.meth == Get && path == "/api/verification" {
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_verification_response(app.verification()),
    )
    return
  }
  if request.meth == Get && path == "/api/production-admission" {
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_production_admission_response(app.production_admission()),
    )
    return
  }
  if request.meth == Get && path == "/api/ethercat" {
    let response = app.ethercat() catch {
      error => {
        send_application_error(conn, error)
        return
      }
    }
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_ethercat_response(response),
    )
    return
  }
  if request.meth == Post && path == "/api/ethercat/action" {
    guard request_body_or_error(body, conn) is Some(text) else { return }
    let decoded = @api.decode_ethercat_action_request(text) catch {
      error => {
        send_error(conn, 400, "invalid-request", "\{Repr(error)}")
        return
      }
    }
    let response = app.submit_ethercat_action(decoded) catch {
      error => {
        send_application_error(conn, error)
        return
      }
    }
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_ethercat_action_response(response),
    )
    return
  }
  if request.meth == Post && path == "/api/project/replace" {
    guard request_body_or_error(body, conn) is Some(text) else { return }
    let decoded = @api.decode_replace_project_request(text) catch {
      error => {
        send_error(conn, 400, "invalid-request", "\{Repr(error)}")
        return
      }
    }
    let response = app.replace_project(decoded) catch {
      error => {
        send_application_error(conn, error)
        return
      }
    }
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_project_response(response),
    )
    return
  }
  if request.meth == Post && path == "/api/run/start" {
    guard request_body_or_error(body, conn) is Some(text) else { return }
    let decoded = @api.decode_start_request(text) catch {
      error => {
        send_error(conn, 400, "invalid-request", "\{Repr(error)}")
        return
      }
    }
    let response = app.start(decoded) catch {
      error => {
        send_application_error(conn, error)
        return
      }
    }
    send_content(
      conn,
      202,
      "Accepted",
      "application/json; charset=utf-8",
      @api.encode_run_response(response),
    )
    return
  }
  if request.meth == Post && path == "/api/run/poll" {
    guard request_body_or_error(body, conn) is Some(text) else { return }
    let decoded = @api.decode_poll_request(text) catch {
      error => {
        send_error(conn, 400, "invalid-request", "\{Repr(error)}")
        return
      }
    }
    let response = app.poll(decoded) catch {
      error => {
        send_application_error(conn, error)
        return
      }
    }
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_run_response(response),
    )
    return
  }
  if request.meth == Post && path == "/api/run/cancel" {
    guard request_body_or_error(body, conn) is Some(text) else { return }
    let decoded = @api.decode_cancel_request(text) catch {
      error => {
        send_error(conn, 400, "invalid-request", "\{Repr(error)}")
        return
      }
    }
    let response = app.cancel(decoded) catch {
      error => {
        send_application_error(conn, error)
        return
      }
    }
    send_content(
      conn,
      200,
      "OK",
      "application/json; charset=utf-8",
      @api.encode_run_response(response),
    )
    return
  }
  send_error(conn, 404, "not-found", "no exact Workbench route for " + path)
}

///|
async fn handle_request(
  app : @application.WorkbenchApplication,
  mutex : @async.Mutex,
  request : @http.Request,
  body : &@io.Reader,
  conn : @http.ServerConnection,
) -> Unit {
  mutex.acquire()
  defer mutex.release()
  handle_request_locked(app, request, body, conn)
}

///|
fn parse_option(
  args : Array[String],
  name : String,
  default : String,
) -> String {
  for index in 0..<args.length() {
    if args[index] == name && index + 1 < args.length() {
      return args[index + 1]
    }
  }
  default
}

///|
fn parse_unique_composition_selector(
  args : Array[String],
) -> String raise @application.WorkbenchApplicationError {
  let mut selected : String? = None
  for index in 0..<args.length() {
    if args[index] == "--composition" {
      if selected is Some(_) ||
        index + 1 >= args.length() ||
        args[index + 1].has_prefix("--") {
        raise @application.InvalidApplicationState(
          "--composition requires exactly one explicit value",
        )
      }
      selected = Some(args[index + 1])
    }
  }
  selected.unwrap_or("default")
}

///|
fn is_loopback_host(host : String) -> Bool {
  host == "127.0.0.1"
}

///|
fn workbench_application_for_composition(
  selector : String,
) -> @application.WorkbenchApplication raise @application.WorkbenchApplicationError {
  let app = @composition.default_workbench_application()
  match selector {
    "default" => app
    "moonecat-full-run-verification" => {
      let registration = @composition.moonecat_full_run_verification_registration(launch_fn=server_nonce => {
          @full_run_fixture.execute_moonecat_full_run_fixture(
            @model.Native,
            run_nonce=server_nonce,
          ) catch {
            @full_run_fixture.InvalidMoonEcatFullRunFixture(detail) =>
              raise @application.InvalidApplicationState(
                "MoonECAT no-live verification launch: " + detail,
              )
          }
        },
      )
      ignore(app.install_ethercat_verification(registration))
      app
    }
    _ =>
      raise @application.InvalidApplicationState(
        "unknown Workbench composition selector",
      )
  }
}

///|
fn native_launch_option(
  args : Array[String],
  name : String,
) -> String raise @application.WorkbenchApplicationError {
  let matches : Array[String] = []
  for index in 0..<args.length() {
    if args[index] == name {
      if index + 1 >= args.length() || args[index + 1].has_prefix("--") {
        raise @application.InvalidApplicationState(
          "native full-run startup option requires one value: " + name,
        )
      }
      matches.push(args[index + 1])
    }
  }
  guard matches is [value] else {
    raise @application.InvalidApplicationState(
      "native full-run startup option must occur exactly once: " + name,
    )
  }
  value
}

///|
fn native_launch_authorization(
  args : Array[String],
) -> @full_run_native.MoonEcatFullRunNativeOperatorAuthorization raise @application.WorkbenchApplicationError {
  let value_options = [
    "--host", "--port", "--evidence-snapshot", "--composition", "--operator-id",
    "--procedure-digest", "--confirmation-digest", "--oracle-id", "--oracle-revision",
    "--oracle-binding-digest", "--manifest-digest", "--grant", "--permit", "--oracle-path",
  ]
  let flag_options = [
    "--execute-once", "--emergency-stop-verified", "--axis-mechanically-secured",
    "--load-path-safe", "--personnel-clear",
  ]
  let mut cursor = 1
  while cursor < args.length() {
    if flag_options.contains(args[cursor]) {
      cursor = cursor + 1
    } else if value_options.contains(args[cursor]) {
      if cursor + 1 >= args.length() || args[cursor + 1].has_prefix("--") {
        raise @application.InvalidApplicationState(
          "native full-run startup option is missing its value",
        )
      }
      cursor = cursor + 2
    } else {
      raise @application.InvalidApplicationState(
        "unknown native full-run server startup argument",
      )
    }
  }
  for
    name in [
      "--execute-once", "--emergency-stop-verified", "--axis-mechanically-secured",
      "--load-path-safe", "--personnel-clear",
    ] {
    if args.filter(value => value == name).length() != 1 {
      raise @application.InvalidApplicationState(
        "native full-run startup flag must occur exactly once: " + name,
      )
    }
  }
  for forbidden in ["--manifest-digest", "--grant", "--permit", "--oracle-path"] {
    if args.contains(forbidden) {
      raise @application.InvalidApplicationState(
        "client/runtime authority option is forbidden for native Workbench",
      )
    }
  }
  let revision_text = native_launch_option(args, "--oracle-revision")
  let revision = @string.parse_int(revision_text[:]) catch {
    _ =>
      raise @application.InvalidApplicationState(
        "native full-run oracle revision is not an integer",
      )
  }
  if revision.to_string() != revision_text {
    raise @application.InvalidApplicationState(
      "native full-run oracle revision is not canonical",
    )
  }
  @full_run_native.MoonEcatFullRunNativeOperatorAuthorization::new(
    operator_id=native_launch_option(args, "--operator-id"),
    procedure_digest=native_launch_option(args, "--procedure-digest"),
    confirmation_evidence_digest=native_launch_option(
      args, "--confirmation-digest",
    ),
    oracle_id=native_launch_option(args, "--oracle-id"),
    oracle_revision=revision,
    oracle_binding_digest=native_launch_option(args, "--oracle-binding-digest"),
    emergency_stop_verified=true,
    axis_mechanically_secured=true,
    load_path_safe=true,
    personnel_clear=true,
  ) catch {
    error =>
      raise @application.InvalidApplicationState(
        "native full-run operator authorization: \{Repr(error)}",
      )
  }
}

///|
fn workbench_application_for_startup(
  selector : String,
  args : Array[String],
) -> @application.WorkbenchApplication raise @application.WorkbenchApplicationError {
  if selector != "moonecat-full-run-native-verification" {
    return workbench_application_for_composition(selector)
  }
  let authorization = native_launch_authorization(args)
  let app = @composition.default_workbench_application()
  install_single_use_native_verification(app, server_nonce => {
    let prepared = @full_run_native.prepare_moonecat_full_run_native_execution(
      run_nonce=server_nonce,
      authorization~,
    ) catch {
      error =>
        raise @application.InvalidApplicationState(
          "native full-run preparation: \{Repr(error)}",
        )
    }
    prepared.execute_once() catch {
      error =>
        raise @application.InvalidApplicationState(
          "native full-run execute-once: \{Repr(error)}",
        )
    }
  })
}

///|
fn install_single_use_native_verification(
  app : @application.WorkbenchApplication,
  launch_fn : (String) -> @verification_run.VerificationRunResult raise @application.WorkbenchApplicationError,
) -> @application.WorkbenchApplication raise @application.WorkbenchApplicationError {
  let mut launch_consumed = false
  let registration = @composition.moonecat_full_run_verification_registration(launch_fn=server_nonce => {
    if launch_consumed {
      raise @application.InvalidApplicationState(
        "native full-run Workbench launch is already consumed",
      )
    }
    launch_consumed = true
    launch_fn(server_nonce)
  })
  ignore(app.install_ethercat_verification(registration))
  app
}

///|
async fn main {
  let args = @env.args()
  let host = parse_option(args, "--host", "127.0.0.1")
  let port = parse_option(args, "--port", "8765")
  let evidence_snapshot = parse_option(args, "--evidence-snapshot", "none")
  let composition_selector = parse_unique_composition_selector(args) catch {
    error => {
      println(
        "schema=isochronon.workbench-server.start.v1 status=failed error=\{Repr(error)}",
      )
      return
    }
  }
  if !is_loopback_host(host) {
    println(
      "schema=isochronon.workbench-server.start.v1 status=failed error=host-must-be-127.0.0.1",
    )
    return
  }
  if ["moonecat-full-run-verification", "moonecat-full-run-native-verification"].contains(
      composition_selector,
    ) &&
    evidence_snapshot != "none" {
    println(
      "schema=isochronon.workbench-server.start.v1 status=failed error=verification-composition-rejects-evidence-snapshot",
    )
    return
  }
  let address = host + ":" + port
  let app = workbench_application_for_startup(composition_selector, args) catch {
    error => {
      println(
        "schema=isochronon.workbench-server.start.v1 status=failed error=\{Repr(error)}",
      )
      return
    }
  }
  match evidence_snapshot {
    "none" => ()
    "ar7vf-fixed" => {
      let projection = @e5v_evidence.load_ar7vf_fixed_projection() catch {
        error => {
          println(
            "schema=isochronon.workbench-server.start.v1 status=failed error=evidence-snapshot-rejected detail=\{Repr(error)}",
          )
          return
        }
      }
      app.observe_stored_verification(projection) catch {
        error => {
          println(
            "schema=isochronon.workbench-server.start.v1 status=failed error=evidence-projection-rejected detail=\{Repr(error)}",
          )
          return
        }
      }
    }
    value => {
      println(
        "schema=isochronon.workbench-server.start.v1 status=failed error=unknown-evidence-snapshot value=\{value}",
      )
      return
    }
  }
  let mutex = @async.Mutex()
  let server = @http.Server(@socket.Addr::parse(address), reuse_addr=true, headers={
    "Server": "isochronon-workbench-server",
  })
  println(
    "schema=isochronon.workbench-server.start.v1 status=listening addr=http://\{address} assurance_projection=scoped evidence_snapshot=\{evidence_snapshot} composition=\{composition_selector}",
  )
  @async.with_task_group(_root => {
    server.run_forever((request, body, conn) => {
      handle_request(app, mutex, request, body, conn)
    })
  }) catch {
    error =>
      println(
        "schema=isochronon.workbench-server.stop.v1 status=terminated error=\{Repr(error)}",
      )
  }
}
