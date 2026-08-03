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
test "host boundary contains composition facts without global assurance flags" {
  let digest = digest_fixture()
  let host : HostReadModel = {
    schema: "isochronon.workbench.host.v2",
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
  let invalid = { ..host, backend_count: 0 }
  try decode_host_response(encode_host_response(invalid)) catch {
    InvalidBoundary("host") => ()
    error => fail("unexpected host boundary error: \{Repr(error)}")
  } noraise {
    _ => fail("invalid host composition was accepted")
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
test "production admission boundary is read-only bounded and exact" {
  let digest = digest_fixture()
  let unavailable : ProductionAdmissionReadModel = {
    schema: "isochronon.workbench.production-admission.v1",
    available: false,
    status: "not-observed",
    receipt_digest: None,
    provider_operation_id: None,
    backend_id: None,
    resolved_backend_binding_digest: None,
    run_configuration_digest: None,
    target_identity: None,
    permit_nonce: None,
    admitted_at_ns: None,
    grant_claim_digests: [],
    grant: None,
    permit: None,
  }
  assert_eq(
    try! decode_production_admission_response(
      encode_production_admission_response(unavailable),
    ),
    unavailable,
  )
  let admitted : ProductionAdmissionReadModel = {
    schema: "isochronon.workbench.production-admission.v1",
    available: true,
    status: "admitted",
    receipt_digest: Some(digest),
    provider_operation_id: Some("provider.inspect-identity"),
    backend_id: Some("native.npcap"),
    resolved_backend_binding_digest: Some(digest),
    run_configuration_digest: Some(digest),
    target_identity: Some("windows-npcap.i226v-2"),
    permit_nonce: Some("production-permit-1"),
    admitted_at_ns: Some(100L),
    grant_claim_digests: ["a".repeat(64), "b".repeat(64)],
    grant: Some({
      grant_digest: digest,
      policy_digest: digest,
      runnable_digest: digest,
      operation: "moonecat.inspect-bus-identity",
      environment: "windows-npcap.i226v-2",
      expires_at_ns: 200L,
    }),
    permit: Some({
      permit_digest: digest,
      purpose: "production-run",
      effects: ["open-external-interface", "transmit-external-data"],
      expires_at_ns: 300L,
      consumed: true,
    }),
  }
  assert_eq(
    try! decode_production_admission_response(
      encode_production_admission_response(admitted),
    ),
    admitted,
  )
  assert_false(
    { ..admitted, grant_claim_digests: ["b".repeat(64), "a".repeat(64)] }.passes_boundary(),
  )
  assert_false(
    {
      ..admitted,
      permit: admitted.permit.map(value => { ..value, consumed: false }),
    }.passes_boundary(),
  )
  assert_false(
    {
      ..admitted,
      permit: admitted.permit.map(value => {
        ..value,
        effects: ["unbounded-external-effect"],
      }),
    }.passes_boundary(),
  )
}

///|
test "verification boundary separates authorization run assessment and claim" {
  let digest = "a".repeat(64)
  let claim_digest = "b".repeat(64)
  let subject_digest = "c".repeat(64)
  let unavailable : VerificationRunReadModel = {
    schema: "isochronon.workbench.verification-run.v3",
    available: false,
    session_id: None,
    authorization_status: "not-observed",
    permit_digest: None,
    runnable_digest: None,
    operation_id: None,
    target_identity: None,
    terminal: None,
    failure_stage: None,
    failure_detail: None,
    bundle_digest: None,
    assessments: [],
    claims: [],
    evidence_artifacts: [],
    interface_evidence: None,
    capture_evidence: None,
    related_grants: [],
    stages: [],
  }
  assert_eq(
    try! decode_verification_response(encode_verification_response(unavailable)),
    unavailable,
  )
  let completed : VerificationRunReadModel = {
    schema: "isochronon.workbench.verification-run.v3",
    available: true,
    session_id: Some("verification-session"),
    authorization_status: "accepted",
    permit_digest: Some(digest),
    runnable_digest: Some(digest),
    operation_id: Some("inspect-bus-identity"),
    target_identity: Some("windows-npcap.i226v-2"),
    terminal: Some("completed"),
    failure_stage: None,
    failure_detail: None,
    bundle_digest: Some(digest),
    assessments: [
      {
        assessment_digest: digest,
        status: "passed",
        subject_digest,
        operation: "moonecat.inspect-bus-identity",
        environment: "windows-npcap.i226v-2",
        verifier_id: "verifier.primary",
        policy_id: "policy.moonecat.identity",
        policy_revision: 1,
      },
    ],
    claims: [
      {
        claim_digest,
        subject_digest,
        operation: "moonecat.inspect-bus-identity",
        environment: "windows-npcap.i226v-2",
        verifier_id: "verifier.primary",
        policy_id: "policy.moonecat.identity",
        policy_revision: 1,
        expires_at_ns: 1_000L,
      },
    ],
    evidence_artifacts: [
      {
        owner: "lockwire.capture.pcapng",
        schema_id: "lockwire.pcapng-capture.v1",
        digest: "d".repeat(64),
        octets: 2736,
      },
      {
        owner: "lockwire.native.npcap.environment",
        schema_id: "isochronon.ar7v.windows-npcap-environment.v1",
        digest: "e".repeat(64),
        octets: 1071,
      },
      {
        owner: "lockwire.trace",
        schema_id: "lockwire.run-trace-artifact.v2",
        digest: "f".repeat(64),
        octets: 46311,
      },
    ],
    interface_evidence: Some({
      evidence_digest: "e".repeat(64),
      target_identity: "windows-npcap.i226v-2",
      interface_name: "\\Device\\NPF_fixture",
      interface_guid: "{fixture-guid}",
      interface_index: 14,
      current_mac: "c8:ff:bf:03:53:af",
      permanent_mac: "c8:ff:bf:03:53:af",
      link_up: true,
      transmit_speed_bps: 100_000_000L,
      receive_speed_bps: 100_000_000L,
      reobserved_at_ns: 100L,
    }),
    capture_evidence: Some({
      capture_digest: "d".repeat(64),
      trace_digest: "f".repeat(64),
      mapping_digest: "8".repeat(64),
      packet_count: 24,
      trace_event_count: 48,
      mapped_io_event_count: 24,
      zero_loss: true,
      all_packets_consumed: true,
    }),
    related_grants: [
      {
        grant_digest: "9".repeat(64),
        policy_digest: "7".repeat(64),
        runnable_digest: digest,
        operation: "moonecat.inspect-bus-identity",
        environment: "windows-npcap.i226v-2",
        claim_digests: [claim_digest],
        issued_at_ns: 100L,
        expires_at_ns: 200L,
      },
    ],
    stages: [
      {
        stage: "admission",
        disposition: "completed",
        detail: "permit-consumed-and-lease-acquired",
      },
      {
        stage: "capture-start",
        disposition: "completed",
        detail: "capture-started",
      },
      {
        stage: "environment-sample",
        disposition: "completed",
        detail: "environment-sampled",
      },
      {
        stage: "capture-ready",
        disposition: "completed",
        detail: "capture-ready",
      },
      {
        stage: "backend-open",
        disposition: "completed",
        detail: "backend-opened",
      },
      {
        stage: "provider-operation",
        disposition: "completed",
        detail: "provider-operation-completed",
      },
      {
        stage: "backend-terminal",
        disposition: "completed",
        detail: "backend-terminal-and-closed",
      },
      {
        stage: "capture-finalize",
        disposition: "completed",
        detail: "capture-finalized",
      },
    ],
  }
  assert_true(completed.passes_boundary())
  let second_subject = "d".repeat(64)
  let second_assessment : VerificationAssessmentView = {
    assessment_digest: "e".repeat(64),
    status: "passed",
    subject_digest: second_subject,
    operation: "lockwire.windows-npcap.link-io",
    environment: "windows-npcap.i226v-2",
    verifier_id: "verifier.primary",
    policy_id: "policy.moonecat.identity",
    policy_revision: 1,
  }
  let second_claim : VerificationClaimView = {
    claim_digest: "f".repeat(64),
    subject_digest: second_subject,
    operation: "lockwire.windows-npcap.link-io",
    environment: "windows-npcap.i226v-2",
    verifier_id: "verifier.primary",
    policy_id: "policy.moonecat.identity",
    policy_revision: 1,
    expires_at_ns: 1_000L,
  }
  let multi_scope = {
    ..completed,
    assessments: [completed.assessments[0], second_assessment],
    claims: [completed.claims[0], second_claim],
  }
  assert_true(multi_scope.passes_boundary())
  assert_false(
    {
      ..multi_scope,
      assessments: [second_assessment, completed.assessments[0]],
    }.passes_boundary(),
  )
  assert_false(
    { ..multi_scope, claims: [second_claim, completed.claims[0]] }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      terminal: Some("incomplete"),
      failure_stage: Some("capture-finalize"),
      failure_detail: Some("capture cleanup failed"),
    }.passes_boundary(),
  )
  assert_false(
    { ..completed, authorization_status: "verified" }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      evidence_artifacts: completed.evidence_artifacts.copy().rev(),
    }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      capture_evidence: completed.capture_evidence.map(value => {
        ..value,
        zero_loss: false,
      }),
    }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      assessments: [{ ..completed.assessments[0], status: "failed" }],
    }.passes_boundary(),
  )
  assert_false(
    { ..completed, stages: [completed.stages[0], completed.stages[0]] }.passes_boundary(),
  )
  assert_true(
    {
      ..completed,
      terminal: Some("incomplete"),
      failure_stage: Some("capture-finalize"),
      failure_detail: Some("capture cleanup failed"),
      assessments: [{ ..completed.assessments[0], status: "incomplete" }],
      claims: [],
      related_grants: [],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      claims: [
        { ..completed.claims[0], operation: "lockwire.windows-npcap.link-io" },
      ],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      assessments: [completed.assessments[0], completed.assessments[0]],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      assessments: [{ ..completed.assessments[0], operation: "x".repeat(257) }],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      related_grants: [
        { ..completed.related_grants[0], environment: "x".repeat(257) },
      ],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      stages: [
        { ..completed.stages[0], detail: "x".repeat(1025) },
        ..completed.stages[1:],
      ],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..completed,
      terminal: Some("incomplete"),
      failure_stage: Some("unknown-stage"),
      failure_detail: Some("failed"),
      assessments: [{ ..completed.assessments[0], status: "incomplete" }],
      claims: [],
      related_grants: [],
    }.passes_boundary(),
  )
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
