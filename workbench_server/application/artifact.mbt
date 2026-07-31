///|
fn terminal_label(terminal : RunArtifactTerminal) -> String {
  match terminal {
    ArtifactCompleted => "completed"
    ArtifactCancelled => "cancelled"
    ArtifactFailed => "failed"
  }
}

///|
fn contribution_view(
  contribution : @provider_contracts.RunnerArtifactContribution,
) -> @workbench_api.ProviderContributionView {
  let trace = contribution.trace()
  {
    provider_id: contribution.provider_id().value(),
    manifest_id: contribution.manifest_id().value(),
    manifest_revision: contribution.manifest_revision(),
    manifest_digest: contribution.manifest_digest(),
    provider_bundle_digest: contribution.provider_bundle_digest(),
    runner_id: contribution.runner_id().value(),
    deployment_id: contribution.deployment_id(),
    task_binding_id: contribution.task_binding_id(),
    protocol_role_binding_id: contribution.protocol_role_binding_id(),
    project_backend_id: contribution.project_backend_id().value(),
    lockwire_backend_id: contribution.lockwire_backend_id().value(),
    run_configuration_digest: contribution.run_configuration_digest(),
    runnable_digest: contribution.runnable_revision_digest(),
    plan_digest: contribution.run_profile_plan_digest(),
    poll_count: contribution.poll_count(),
    trace_digest: trace.digest_hex(),
    trace_event_count: trace.event_count(),
    trace_terminal: trace.terminal().kind().label(),
    trace_loss_count: trace.terminal().loss_count(),
  }
}

///|
fn verdict_view(
  provider_id : String,
  verdict : @isoconformance.ConformanceVerdict,
) -> @workbench_api.ConformanceVerdictView {
  {
    provider_id,
    protocol_id: verdict.protocol_id(),
    status: verdict.status().label(),
    passes: verdict.passes(),
    trace_digest: verdict.trace_digest(),
    evidence_count: verdict.evidence().length(),
    violation_count: verdict.violations().length(),
  }
}

///|
fn trace_wire(
  contribution : @provider_contracts.RunnerArtifactContribution,
) -> TraceArtifactWire {
  trace_wire_from_trace(
    contribution.provider_id().value(),
    contribution.deployment_id(),
    contribution.task_binding_id(),
    contribution.protocol_role_binding_id(),
    contribution.trace(),
  )
}

///|
fn trace_wire_from_trace(
  provider_id : String,
  deployment_id : String,
  task_binding_id : String,
  protocol_role_binding_id : String,
  trace : @trace.RunTraceArtifact,
) -> TraceArtifactWire {
  let header = trace.header()
  let events = trace
    .events()
    .map(event => {
      event_id: event.event_id(),
      parent_id: event.parent_id(),
      at_ns: event.at().ns(),
      clock_domain: event.at().domain().name(),
      kind: event.kind().label(),
      backend_mode: event.backend_mode().label(),
      lease_id: event.lease_id(),
      blob_digest: event.blob_digest().map(digest => digest.to_hex()),
      source: event.source(),
      medium: event.medium(),
      channel_id: event.channel_id().map(channel => channel.value()),
      direction: event.direction().label(),
      observed_ns: event.observed_ns(),
      detail: event.detail(),
    })
  {
    provider_id,
    deployment_id,
    task_binding_id,
    protocol_role_binding_id,
    trace_digest: trace.digest_hex(),
    session_id: header.session_id(),
    session_generation: header.session_generation(),
    configuration_digest: header.configuration_digest().to_hex(),
    backend_id: header.backend_id(),
    backend_mode: header.backend_mode().label(),
    clock_domain: header.clock_domain().name(),
    decorator_order: header.decorator_order().map(stage => stage.label()),
    canonical_octets: trace
    .canonical_bytes()
    .to_array()
    .map(byte => byte.to_int()),
    blobs: trace
    .blobs()
    .map(blob => {
      digest: blob.digest_hex(),
      octets: blob.bytes().to_array().map(byte => byte.to_int()),
    }),
    events,
    terminal_kind: trace.terminal().kind().label(),
    terminal_reason: trace.terminal().reason(),
    loss_count: trace.terminal().loss_count(),
  }
}

///|
fn conformance_wire(
  summary : @workbench_api.ConformanceVerdictView,
  verdict : @isoconformance.ConformanceVerdict,
) -> ConformanceVerdictWire {
  {
    summary,
    evidence: verdict
    .evidence()
    .map(item => {
      event_id: item.event_id,
      contract_id: item.contract_id,
      interaction_label: item.interaction_label,
      timeout_action: item.timeout_action,
    }),
    violations: verdict
    .violations()
    .map(item => {
      kind: item.kind.label(),
      event_id: item.event_id,
      contract_id: item.contract_id,
      role: item.role,
      message: item.message,
    }),
    timeout_actions: verdict
    .timeout_action_evaluations()
    .map(item => {
      trigger_event_id: item.trigger_event_id,
      contract_id: item.contract_id,
      expected_action: item.expected_action,
      observed_action: item.observed_action,
      status: item.status.label(),
    }),
    checked_object_fact_count: verdict.checked_object_fact_count(),
    checked_interaction_fact_count: verdict.checked_interaction_fact_count(),
    checked_timeout_action_fact_count: verdict.checked_timeout_action_fact_count(),
    matched_interaction_count: verdict.matched_interaction_count(),
  }
}

///|
fn build_bundle(
  session_id~ : String,
  runnable~ : @activation.RunnableRevision,
  composition_digest~ : String,
  terminal~ : RunArtifactTerminal,
  complete~ : Bool,
  completed_assignment_count~ : Int,
  events~ : Array[@workbench_api.RunStreamEvent],
  contributions~ : Array[@provider_contracts.RunnerArtifactContribution],
  verdicts~ : Array[@isoconformance.ConformanceVerdict],
) -> RunArtifactBundle raise WorkbenchApplicationError {
  if contributions.length() == 0 ||
    contributions.length() != verdicts.length() ||
    completed_assignment_count < 0 ||
    completed_assignment_count > contributions.length() {
    raise InvalidApplicationState(
      "artifact requires one conformance verdict per provider contribution",
    )
  }
  let contribution_views = contributions.map(contribution_view)
  let verdict_views : Array[@workbench_api.ConformanceVerdictView] = []
  for index, verdict in verdicts {
    let contribution = contributions[index]
    if verdict.trace_digest() != contribution.trace().digest_hex() {
      raise InvalidApplicationState(
        "conformance verdict does not belong to its provider trace",
      )
    }
    verdict_views.push(
      verdict_view(contribution.provider_id().value(), verdict),
    )
  }
  let runnable_digest = runnable.pin().digest_hex()
  let activated_digest = runnable.activated().pin().digest_hex()
  if contribution_views.any(view => view.runnable_digest != runnable_digest) {
    raise InvalidApplicationState("provider contribution changed runnable pin")
  }
  let traces = contributions.map(trace_wire)
  let conformance_verdicts : Array[ConformanceVerdictWire] = []
  for index, verdict in verdicts {
    conformance_verdicts.push(conformance_wire(verdict_views[index], verdict))
  }
  let wire : RunArtifactBundleWire = {
    schema: "isochronon.workbench.run-artifact-bundle.v1",
    session_id,
    activated_digest,
    runnable_digest,
    composition_digest,
    completed_assignment_count,
    terminal_kind: terminal_label(terminal),
    complete,
    events: events.copy(),
    provider_contributions: contribution_views,
    traces,
    conformance_verdicts,
  }
  let text = wire.to_json().stringify()
  let canonical = @isocontent.CanonicalBytes::new(
    RunArtifactBundleContent,
    schema_version=1,
    @utf8.encode(text),
  ) catch {
    error => raise InvalidApplicationState("\{Repr(error)}")
  }
  {
    session_id,
    activated_digest,
    runnable_digest,
    composition_digest,
    completed_assignment_count,
    terminal,
    complete,
    contributions: contributions.copy(),
    contribution_views,
    verdicts: verdicts.copy(),
    verdict_views,
    canonical_bytes: canonical.bytes(),
    digest: canonical.digest().to_hex(),
  }
}

///|
fn artifact_projection(
  bundle : RunArtifactBundle,
) -> @workbench_api.ArtifactReadModel {
  let timeline_items : Array[@workbench_api.TimelineItem] = []
  let mut trace_event_count = 0
  let mut loss_count = 0
  for contribution in bundle.contributions {
    let provider_id = contribution.provider_id().value()
    let trace = contribution.trace()
    trace_event_count = trace_event_count + trace.event_count()
    loss_count = loss_count + trace.terminal().loss_count()
    for event in trace.events() {
      timeline_items.push({
        provider_id,
        trace_digest: trace.digest_hex(),
        event_id: event.event_id(),
        at_ns: event.at().ns(),
        kind: event.kind().label(),
        direction: event.direction().label(),
        detail: event.detail(),
      })
    }
  }
  timeline_items.sort_by((left, right) => {
    if left.at_ns < right.at_ns {
      -1
    } else if left.at_ns > right.at_ns {
      1
    } else if left.provider_id < right.provider_id {
      -1
    } else if left.provider_id > right.provider_id {
      1
    } else if left.event_id < right.event_id {
      -1
    } else if left.event_id > right.event_id {
      1
    } else {
      0
    }
  })
  let passing = bundle.verdict_views.filter(verdict => verdict.passes).length()
  let evidence_items : Array[@workbench_api.EvidenceItem] = bundle.verdict_views.map(verdict => {
      provider_id: verdict.provider_id,
      level: "contract-tested",
      trace_digest: verdict.trace_digest,
      conformance_status: verdict.status,
      device_verified: false,
      live_evidence: false,
    },
  )
  {
    schema: "isochronon.workbench.artifact.v1",
    available: true,
    artifact_digest: Some(bundle.digest),
    session_id: Some(bundle.session_id),
    runnable_digest: Some(bundle.runnable_digest),
    composition_digest: bundle.composition_digest,
    terminal_kind: Some(terminal_label(bundle.terminal)),
    complete: bundle.complete,
    provider_contributions: bundle.contribution_views.copy(),
    conformance_verdicts: bundle.verdict_views.copy(),
    report: Some({
      summary: "\{terminal_label(bundle.terminal)} with \{bundle.contributions.length()} provider contributions",
      provider_count: bundle.contributions.length(),
      passing_conformance_count: passing,
      failing_conformance_count: bundle.verdict_views.length() - passing,
      trace_event_count,
      loss_count,
    }),
    timeline: Some({
      event_count: timeline_items.length(),
      items: timeline_items,
    }),
    evidence: Some({
      highest_level: "contract-tested",
      items: evidence_items,
      opens_nic: false,
      device_connected: false,
      pcap_verified: false,
      tshark_verified: false,
      ieee_802_1as_verified: false,
      live_evidence_claim: false,
    }),
  }
}
