///|
test "external workspace consumes only concrete Workbench API types" {
  assert_true(typed_client_contract_gate())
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
test "artifact codec rejects broken verdict report and evidence correlation" {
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
  guard artifact.evidence is Some(evidence) else {
    fail("fixture evidence missing")
  }
  let wrong_items = evidence.items.copy()
  wrong_items[0] = { ..wrong_items[0], trace_digest: digest_b() }
  let wrong_evidence = {
    ..artifact,
    evidence: Some({ ..evidence, items: wrong_items }),
  }
  try
    @api.decode_artifact_response(@api.encode_artifact_response(wrong_evidence))
  catch {
    @api.InvalidBoundary("artifact") => ()
    error => fail("unexpected evidence correlation error: \{Repr(error)}")
  } noraise {
    _ => fail("artifact with mismatched evidence was accepted")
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
  guard base_artifact.evidence is Some(evidence) else {
    fail("fixture evidence missing")
  }
  let evidence_items = evidence.items.copy()
  evidence_items[1] = { ..evidence_items[1], provider_id: "provider.moonecat" }
  let artifact = {
    ..base_artifact,
    provider_contributions: contributions,
    conformance_verdicts: verdicts,
    timeline: Some({ ..timeline, items: timeline_items }),
    evidence: Some({ ..evidence, items: evidence_items }),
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
