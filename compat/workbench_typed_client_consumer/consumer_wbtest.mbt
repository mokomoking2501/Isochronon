///|
test "external workspace consumes only concrete Workbench API types" {
  assert_true(typed_client_contract_gate())
  let production : @api.ProductionAdmissionReadModel = {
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
    try! @api.decode_production_admission_response(
      @api.encode_production_admission_response(production),
    ),
    production,
  )
  let verification : @api.VerificationRunReadModel = {
    schema: "isochronon.workbench.verification-run.v3",
    available: true,
    session_id: Some("external-e5v-session"),
    authorization_status: "accepted",
    permit_digest: Some(digest_a()),
    runnable_digest: Some(digest_e()),
    operation_id: Some("inspect-bus-identity"),
    target_identity: Some("windows-npcap.i226v-2"),
    terminal: Some("completed"),
    failure_stage: None,
    failure_detail: None,
    bundle_digest: Some(digest_b()),
    assessments: [
      {
        assessment_digest: digest_c(),
        status: "passed",
        subject_digest: digest_e(),
        operation: "moonecat.inspect-bus-identity",
        environment: "windows-npcap.i226v-2",
        verifier_id: "verifier.primary",
        policy_id: "policy.identity",
        policy_revision: 1,
      },
    ],
    claims: [
      {
        claim_digest: digest_d(),
        subject_digest: digest_e(),
        operation: "moonecat.inspect-bus-identity",
        environment: "windows-npcap.i226v-2",
        verifier_id: "verifier.primary",
        policy_id: "policy.identity",
        policy_revision: 1,
        expires_at_ns: 200L,
      },
    ],
    evidence_artifacts: [
      {
        owner: "lockwire.capture.pcapng",
        schema_id: "lockwire.pcapng-capture.v1",
        digest: digest_a(),
        octets: 2736,
      },
      {
        owner: "lockwire.native.npcap.environment",
        schema_id: "isochronon.ar7v.windows-npcap-environment.v1",
        digest: digest_b(),
        octets: 1071,
      },
      {
        owner: "lockwire.trace",
        schema_id: "lockwire.run-trace-artifact.v2",
        digest: digest_c(),
        octets: 46311,
      },
    ],
    interface_evidence: Some({
      evidence_digest: digest_b(),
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
      capture_digest: digest_a(),
      trace_digest: digest_c(),
      mapping_digest: digest_d(),
      packet_count: 24,
      trace_event_count: 125,
      mapped_io_event_count: 36,
      zero_loss: true,
      all_packets_consumed: true,
    }),
    related_grants: [
      {
        grant_digest: digest_e(),
        policy_digest: digest_a(),
        runnable_digest: digest_e(),
        operation: "moonecat.inspect-bus-identity",
        environment: "windows-npcap.i226v-2",
        claim_digests: [digest_d()],
        issued_at_ns: 100L,
        expires_at_ns: 200L,
      },
    ],
    stages: [
      { stage: "admission", disposition: "completed", detail: "accepted" },
      { stage: "capture-start", disposition: "completed", detail: "started" },
      {
        stage: "environment-sample",
        disposition: "completed",
        detail: "sampled",
      },
      { stage: "capture-ready", disposition: "completed", detail: "ready" },
      { stage: "backend-open", disposition: "completed", detail: "opened" },
      {
        stage: "provider-operation",
        disposition: "completed",
        detail: "executed",
      },
      { stage: "backend-terminal", disposition: "completed", detail: "closed" },
      {
        stage: "capture-finalize",
        disposition: "completed",
        detail: "finalized",
      },
    ],
  }
  assert_eq(
    try! @api.decode_verification_response(
      @api.encode_verification_response(verification),
    ),
    verification,
  )
}

///|
test "concrete codecs reject unknown fields and wrong route shapes" {
  let project_text = @api.encode_project_response(project_fixture())
  let project_with_extra = project_text.replace_all(
    old="\"rejection_messages\":[]}",
    new="\"rejection_messages\":[],\"extra\":true}",
  )
  try @api.decode_project_response(project_with_extra) catch {
    @api.NonCanonicalJson => ()
    error => fail("unexpected strict response error: \{Repr(error)}")
  } noraise {
    _ => fail("response with an unknown field was accepted")
  }
  let encoded = @api.encode_poll_request(poll_fixture())
  let with_extra = encoded.replace_all(
    old="\"session_id\":\"external-session\"}",
    new="\"session_id\":\"external-session\",\"extra\":true}",
  )
  try @api.decode_poll_request(with_extra) catch {
    @api.NonCanonicalJson => ()
    error => fail("unexpected strict request error: \{Repr(error)}")
  } noraise {
    _ => fail("request with an unknown field was accepted")
  }
  try
    @api.decode_poll_request(@api.encode_cancel_request(cancel_fixture()))
  catch {
    @api.NonCanonicalJson => ()
    error => fail("unexpected cross-route error: \{Repr(error)}")
  } noraise {
    _ => fail("cancel request was accepted by the poll codec")
  }
}

///|
test "artifact codec rejects broken verdict report and assurance scope" {
  let artifact = artifact_fixture()
  let wrong_verdicts = artifact.conformance_verdicts.copy()
  wrong_verdicts[0] = { ..wrong_verdicts[0], trace_digest: digest_b() }
  let wrong_verdict = { ..artifact, conformance_verdicts: wrong_verdicts }
  try
    @api.decode_artifact_response(@api.encode_artifact_response(wrong_verdict))
  catch {
    @api.InvalidBoundary("artifact") => ()
    error => fail("unexpected verdict correlation error: \{Repr(error)}")
  } noraise {
    _ => fail("artifact with a mismatched verdict trace was accepted")
  }
  guard artifact.report is Some(report) else { fail("fixture report missing") }
  let wrong_report = {
    ..artifact,
    report: Some({ ..report, provider_count: 1 }),
  }
  try
    @api.decode_artifact_response(@api.encode_artifact_response(wrong_report))
  catch {
    @api.InvalidBoundary("artifact") => ()
    error => fail("unexpected report correlation error: \{Repr(error)}")
  } noraise {
    _ => fail("artifact with a mismatched report count was accepted")
  }
  guard artifact.assurance is Some(assurance) else {
    fail("fixture assurance missing")
  }
  let wrong_assurance = {
    ..artifact,
    assurance: Some({
      ..assurance,
      grants: [
        {
          grant_digest: digest_a(),
          policy_digest: digest_b(),
          runnable_digest: digest_e(),
          operation: "run",
          environment: "fixture",
          expires_at_ns: 100L,
        },
      ],
    }),
  }
  try
    @api.decode_artifact_response(
      @api.encode_artifact_response(wrong_assurance),
    )
  catch {
    @api.InvalidBoundary("artifact") => ()
    error => fail("unexpected assurance scope error: \{Repr(error)}")
  } noraise {
    _ => fail("artifact with a cross-runnable grant was accepted")
  }
}

///|
test "external client rejects cross-model and timeline correlation drift" {
  let project = project_fixture()
  let run = run_fixture()
  let artifact = artifact_fixture()
  let host = host_fixture()
  assert_true(read_models_correlate(project, run, artifact, host))
  assert_false(
    read_models_correlate(
      project,
      { ..run, composition_digest: digest_e() },
      artifact,
      host,
    ),
  )
  let drifted_contributions = artifact.provider_contributions.copy()
  drifted_contributions[0] = {
    ..drifted_contributions[0],
    project_backend_id: "composition.other",
  }
  let backend_drift = {
    ..artifact,
    provider_contributions: drifted_contributions,
  }
  assert_true(
    (try! @api.decode_artifact_response(
      @api.encode_artifact_response(backend_drift),
    )).passes_boundary(),
  )
  assert_false(read_models_correlate(project, run, backend_drift, host))
  guard artifact.timeline is Some(timeline) else {
    fail("fixture timeline missing")
  }
  let wrong_items = timeline.items.copy()
  wrong_items[0] = { ..wrong_items[0], provider_id: "provider.unknown" }
  let wrong_timeline_artifact = {
    ..artifact,
    timeline: Some({ ..timeline, items: wrong_items }),
  }
  try
    @api.decode_artifact_response(
      @api.encode_artifact_response(wrong_timeline_artifact),
    )
  catch {
    @api.InvalidBoundary("artifact") => ()
    error => fail("unexpected timeline correlation error: \{Repr(error)}")
  } noraise {
    _ => fail("artifact with a mismatched timeline provider was accepted")
  }
  assert_false(
    read_models_correlate(project, run, wrong_timeline_artifact, host),
  )
}

///|
test "external client accepts multiple assignments owned by one provider" {
  let base_project = project_fixture()
  let assignments = base_project.assignments.copy()
  assignments[1] = {
    ..assignments[1],
    provider_id: "provider.moonecat",
    runner_id: "runner.moonecat",
  }
  let project = { ..base_project, assignments, }
  let base_artifact = artifact_fixture()
  let contributions = base_artifact.provider_contributions.copy()
  contributions[1] = {
    ..contributions[1],
    provider_id: "provider.moonecat",
    runner_id: "runner.moonecat",
  }
  let verdicts = base_artifact.conformance_verdicts.copy()
  verdicts[1] = { ..verdicts[1], provider_id: "provider.moonecat" }
  guard base_artifact.timeline is Some(timeline) else {
    fail("fixture timeline missing")
  }
  let timeline_items = timeline.items.copy()
  timeline_items[1] = { ..timeline_items[1], provider_id: "provider.moonecat" }
  let artifact = {
    ..base_artifact,
    provider_contributions: contributions,
    conformance_verdicts: verdicts,
    timeline: Some({ ..timeline, items: timeline_items }),
  }
  let base_host = host_fixture()
  let providers = base_host.providers.copy()
  providers[1] = { ..providers[1], selected_by_project: false }
  let host = { ..base_host, providers, }
  assert_true(
    (try! @api.decode_artifact_response(@api.encode_artifact_response(artifact))).passes_boundary(),
  )
  assert_true(read_models_correlate(project, run_fixture(), artifact, host))
}
