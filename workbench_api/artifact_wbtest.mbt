///|
fn artifact_boundary_fixture() -> ArtifactReadModel {
  let digest = digest_fixture()
  {
    schema: "isochronon.workbench.artifact.v2",
    available: true,
    artifact_digest: Some(digest),
    session_id: Some("session-1"),
    runnable_digest: Some(digest),
    composition_digest: digest,
    terminal_kind: Some("completed"),
    complete: true,
    provider_contributions: [
      {
        provider_id: "provider",
        manifest_id: "manifest",
        manifest_revision: 1,
        manifest_digest: digest,
        provider_bundle_digest: digest,
        runner_id: "runner",
        deployment_id: "deployment",
        task_binding_id: "task-binding",
        protocol_role_binding_id: "protocol-role",
        project_backend_id: "project-backend",
        lockwire_backend_id: "lockwire-backend",
        run_configuration_digest: digest,
        runnable_digest: digest,
        plan_digest: digest,
        poll_count: 1,
        trace_digest: digest,
        trace_event_count: 1,
        trace_terminal: "committed",
        trace_loss_count: 0,
      },
    ],
    conformance_verdicts: [
      {
        provider_id: "provider",
        protocol_id: "protocol",
        status: "pass",
        passes: true,
        trace_digest: digest,
        evidence_count: 1,
        violation_count: 0,
      },
    ],
    report: Some({
      summary: "complete",
      provider_count: 1,
      passing_conformance_count: 1,
      failing_conformance_count: 0,
      trace_event_count: 1,
      loss_count: 0,
    }),
    timeline: Some({
      event_count: 1,
      items: [
        {
          provider_id: "provider",
          trace_digest: digest,
          event_id: 1L,
          at_ns: 1L,
          kind: "session-open",
          direction: "meta",
          detail: "opened",
        },
      ],
    }),
    assurance: Some({ assessments: [], claims: [], grants: [], permit: None }),
  }
}

///|
test "artifact codec binds terminal trace verdict timeline and assurance" {
  let valid = artifact_boundary_fixture()
  assert_eq(
    try! decode_artifact_response(encode_artifact_response(valid)),
    valid,
  )
  let contribution = valid.provider_contributions[0]
  assert_false(
    {
      ..valid,
      provider_contributions: [{ ..contribution, manifest_revision: 0 }],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..valid,
      provider_contributions: [{ ..contribution, trace_event_count: -1 }],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..valid,
      provider_contributions: [{ ..contribution, trace_terminal: "aborted" }],
    }.passes_boundary(),
  )
  let verdict = valid.conformance_verdicts[0]
  assert_false(
    { ..valid, conformance_verdicts: [{ ..verdict, violation_count: 1 }] }.passes_boundary(),
  )
  assert_false(
    {
      ..valid,
      conformance_verdicts: [{ ..verdict, status: "unknown", passes: false }],
    }.passes_boundary(),
  )
  guard valid.timeline is Some(timeline) else {
    fail("fixture timeline missing")
  }
  assert_false(
    {
      ..valid,
      timeline: Some({
        ..timeline,
        items: [{ ..timeline.items[0], trace_digest: "f".repeat(64) }],
      }),
    }.passes_boundary(),
  )
}

///|
test "cancelled artifact accepts only aborted or incomplete traces" {
  let valid = artifact_boundary_fixture()
  let contribution = valid.provider_contributions[0]
  assert_false(
    {
      ..valid,
      terminal_kind: Some("cancelled"),
      complete: false,
      provider_contributions: [{ ..contribution, trace_terminal: "aborted" }],
    }.passes_boundary(),
  )
  guard valid.report is Some(report) else { fail("fixture report missing") }
  let verdict = valid.conformance_verdicts[0]
  let cancelled = {
    ..valid,
    terminal_kind: Some("cancelled"),
    complete: false,
    provider_contributions: [{ ..contribution, trace_terminal: "aborted" }],
    conformance_verdicts: [
      { ..verdict, status: "fail", passes: false, violation_count: 1 },
    ],
    report: Some({
      ..report,
      passing_conformance_count: 0,
      failing_conformance_count: 1,
    }),
  }
  assert_true(cancelled.passes_boundary())
  assert_false(
    {
      ..cancelled,
      provider_contributions: [{ ..contribution, trace_terminal: "committed" }],
    }.passes_boundary(),
  )
  assert_false(
    {
      ..valid,
      conformance_verdicts: [{ ..verdict, status: "incomplete", passes: false }],
      report: Some({
        ..report,
        passing_conformance_count: 0,
        failing_conformance_count: 1,
      }),
    }.passes_boundary(),
  )
}

///|
test "scoped assurance rejects invalid and cross-runnable projections" {
  let valid = artifact_boundary_fixture()
  let digest = digest_fixture()
  guard valid.assurance is Some(assurance) else {
    fail("fixture assurance missing")
  }
  let with_grant = {
    ..valid,
    assurance: Some({
      ..assurance,
      grants: [
        {
          grant_digest: digest,
          policy_digest: digest,
          runnable_digest: digest,
          operation: "run",
          environment: "fixture",
          expires_at_ns: 100L,
        },
      ],
    }),
  }
  assert_true(with_grant.passes_boundary())
  assert_false(
    {
      ..with_grant,
      assurance: Some({
        ..assurance,
        grants: [
          {
            grant_digest: digest,
            policy_digest: digest,
            runnable_digest: "f".repeat(64),
            operation: "run",
            environment: "fixture",
            expires_at_ns: 100L,
          },
        ],
      }),
    }.passes_boundary(),
  )
}
