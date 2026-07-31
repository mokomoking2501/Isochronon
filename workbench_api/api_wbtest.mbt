///|
fn digest_fixture() -> String {
  "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
}

///|
test "project response uses a concrete strict codec" {
  let digest = digest_fixture()
  let value : ProjectReadModel = {
    schema: "isochronon.workbench.project.v1",
    project_id: "p",
    project_name: "Project",
    revision: 1L,
    document_digest: digest,
    inspection_digest: digest,
    activated_digest: digest,
    runnable_digest: Some(digest),
    preset_id: "selected",
    plan_digest: digest,
    composition_digest: digest,
    activation_state: ProjectRunnable,
    assignments: [
      {
        deployment_id: "d",
        task_binding_id: "t",
        protocol_role_binding_id: "role",
        provider_id: "provider",
        runner_id: "runner",
        backend_id: "backend",
      },
    ],
    rejection_messages: [],
  }
  let text = encode_project_response(value)
  let decoded = try! decode_project_response(text)
  assert_eq(decoded, value)
  try decode_project_response(text + " ") catch {
    NonCanonicalJson => ()
    error => fail("unexpected whitespace decode error: \{Repr(error)}")
  } noraise {
    _ => fail("non-canonical whitespace was accepted")
  }
  let reordered = text.replace_all(
    old="{\"schema\":\"isochronon.workbench.project.v1\",\"project_id\":\"p\"",
    new="{\"project_id\":\"p\",\"schema\":\"isochronon.workbench.project.v1\"",
  )
  assert_true(reordered != text)
  try decode_project_response(reordered) catch {
    NonCanonicalJson => ()
    error => fail("unexpected reordered decode error: \{Repr(error)}")
  } noraise {
    _ => fail("non-canonical key order was accepted")
  }
  let with_extra = text.replace_all(
    old="\"rejection_messages\":[]}",
    new="\"rejection_messages\":[],\"extra\":true}",
  )
  try decode_project_response(with_extra) catch {
    NonCanonicalJson => ()
    error => fail("unexpected decode error: \{Repr(error)}")
  } noraise {
    _ => fail("response with an extra field was accepted")
  }
  assert_false(
    { ..value, assignments: [value.assignments[0], value.assignments[0]] }.passes_boundary(),
  )
  assert_false(
    {
      ..value,
      activation_state: ProjectRejected,
      rejection_messages: ["rejected"],
    }.passes_boundary(),
  )
}

///|
test "host and artifact boundaries cannot claim live evidence" {
  let digest = digest_fixture()
  let host : HostReadModel = {
    schema: "isochronon.workbench.host.v1",
    service: "workbench-server",
    composition_generation: 1L,
    composition_digest: digest,
    provider_catalog_digest: digest,
    provider_count: 1,
    backend_count: 1,
    providers: [
      {
        provider_id: "provider",
        runner_ids: ["runner"],
        selected_by_project: true,
      },
    ],
    listener_bound: false,
    opens_nic: false,
    device_connected: false,
    pcap_verified: false,
    tshark_verified: false,
    ieee_802_1as_verified: false,
    live_evidence_claim: false,
  }
  assert_true(
    (try! decode_host_response(encode_host_response(host))).passes_boundary(),
  )
  assert_false(
    {
      ..host,
      providers: [host.providers[0], host.providers[0]],
      provider_count: 2,
    }.passes_boundary(),
  )
  let invalid = { ..host, opens_nic: true }
  try decode_host_response(encode_host_response(invalid)) catch {
    InvalidBoundary("host") => ()
    error => fail("unexpected host boundary error: \{Repr(error)}")
  } noraise {
    _ => fail("live host claim was accepted")
  }
}

///|
test "requests are route-specific and strict" {
  let request : StartRunRequest = {
    schema: "isochronon.workbench.start-run.v1",
    session_id: "session-1",
    expected_activated_digest: digest_fixture(),
  }
  assert_eq(try! decode_start_request(encode_start_request(request)), request)
  let poll : PollRunRequest = {
    schema: "isochronon.workbench.poll-run.v1",
    session_id: "session-1",
  }
  assert_eq(try! decode_poll_request(encode_poll_request(poll)), poll)
}

///|
test "run state and stream identity must be internally consistent" {
  let digest = digest_fixture()
  let completed : RunReadModel = {
    schema: "isochronon.workbench.run.v1",
    state: RunCompleted,
    session_id: Some("session-1"),
    runnable_digest: Some(digest),
    composition_digest: digest,
    assignment_count: 1,
    completed_assignment_count: 1,
    next_cursor: 3L,
    retained_from: 1L,
    dropped_before_cursor: 0,
    events: [
      {
        sequence: 1L,
        kind: "provider-stopped",
        provider_id: Some("provider"),
        detail: "committed",
        terminal: false,
      },
      {
        sequence: 2L,
        kind: "session-completed",
        provider_id: None,
        detail: "terminal",
        terminal: true,
      },
    ],
    terminal_artifact_digest: Some(digest),
    failure: None,
  }
  assert_true(
    (try! decode_run_response(encode_run_response(completed))).passes_boundary(),
  )
  let missing_artifact = { ..completed, terminal_artifact_digest: None }
  try decode_run_response(encode_run_response(missing_artifact)) catch {
    InvalidBoundary("run") => ()
    error => fail("unexpected run boundary error: \{Repr(error)}")
  } noraise {
    _ => fail("terminal run without artifact was accepted")
  }
  let reversed = {
    ..completed,
    events: [completed.events[1], completed.events[0]],
  }
  try decode_run_response(encode_run_response(reversed)) catch {
    InvalidBoundary("run") => ()
    error => fail("unexpected stream boundary error: \{Repr(error)}")
  } noraise {
    _ => fail("non-monotonic stream was accepted")
  }
  let active_with_terminal = {
    ..completed,
    state: RunActive,
    completed_assignment_count: 0,
    terminal_artifact_digest: None,
  }
  assert_false(active_with_terminal.passes_boundary())
  let event_after_terminal : RunStreamEvent = {
    sequence: 3L,
    kind: "late-event",
    provider_id: None,
    detail: "invalid after terminal",
    terminal: false,
  }
  assert_false(
    {
      ..completed,
      next_cursor: 4L,
      events: [completed.events[0], completed.events[1], event_after_terminal],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      events: [
        completed.events[0],
        { ..completed.events[1], kind: "session-failed" },
      ],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      state: RunIdle,
      session_id: None,
      runnable_digest: None,
      assignment_count: 0,
      completed_assignment_count: 0,
      terminal_artifact_digest: None,
    }.passes_boundary(),
  )
}
