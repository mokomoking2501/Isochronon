///|
/// Explicit CiA 402 source trace to AxisAuthority role-observation projection.

///|
const SOURCE_EVENT_CAPACITY : Int = 256

///|
pub struct WorkbenchProtocolMonitorStore {
  priv project_id : String
  priv project_revision : Int
  priv assessment : @binding.ProtocolSessionCapabilityAssessment
  priv manifest_bundle_assessment : WorkbenchProtocolAdapterManifestBundleAssessment?
  priv manifest_assessment : WorkbenchProtocolAdapterManifestRegistryAssessment?
  priv catalog_assessment : WorkbenchProtocolMappingCatalogAssessment
  priv plans : Array[WorkbenchProtocolMappingPlanResource]
  priv mut currents : Array[WorkbenchProtocolMonitorResource]
  priv mut current_index : Int
}

///|
pub fn WorkbenchProtocolMonitorStore::new(
  project : @project.IsoProject,
  project_revision? : Int = 1,
  manifest_bundle_catalog? : WorkbenchProtocolAdapterManifestBundleCatalog = default_workbench_protocol_adapter_manifest_bundle_catalog(),
) -> WorkbenchProtocolMonitorStore {
  let manifest_bundle_assessment = resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    project_revision~,
    catalog=manifest_bundle_catalog,
  ).assessment()
  let manifest_assessment = manifest_bundle_assessment.registry
  make_protocol_monitor_store(
    project,
    project_revision,
    manifest_assessment.catalog,
    Some(manifest_assessment),
    Some(manifest_bundle_assessment),
  )
}

///|
/// Explicit E14 compatibility path for callers that still own code-built catalogs.
pub fn WorkbenchProtocolMonitorStore::new_with_catalog(
  project : @project.IsoProject,
  catalog : WorkbenchProtocolMappingCatalog,
  project_revision? : Int = 1,
) -> WorkbenchProtocolMonitorStore {
  let catalog_assessment = compile_workbench_protocol_mapping_catalog(
    project,
    project_revision~,
    catalog~,
  )
  make_protocol_monitor_store(
    project,
    project_revision,
    catalog_assessment,
    None,
    None,
  )
}

///|
fn make_protocol_monitor_store(
  project : @project.IsoProject,
  project_revision : Int,
  catalog_assessment : WorkbenchProtocolMappingCatalogAssessment,
  manifest_assessment : WorkbenchProtocolAdapterManifestRegistryAssessment?,
  manifest_bundle_assessment : WorkbenchProtocolAdapterManifestBundleAssessment?,
) -> WorkbenchProtocolMonitorStore {
  let assessment = @binding.assess_protocol_session_capabilities(project)
  let plans = catalog_assessment.plans.map(plan => plan.copy())
  let registry_ready = match manifest_assessment {
    Some(value) => value.status == "valid"
    None => true
  }
  let bundle_ready = match manifest_bundle_assessment {
    Some(value) => value.status == "valid"
    None => true
  }
  let manifest_ready = registry_ready && bundle_ready
  let currents = if manifest_ready && catalog_assessment.status == "valid" {
    plans.map(plan => {
      initial_protocol_monitor_resource(
        project.id,
        project_revision,
        assessment,
        plan,
      )
    })
  } else {
    []
  }
  {
    project_id: project.id,
    project_revision,
    assessment,
    manifest_bundle_assessment,
    manifest_assessment,
    catalog_assessment,
    plans,
    currents,
    current_index: 0,
  }
}

///|
pub fn workbench_protocol_monitor_plan_ready(
  project : @project.IsoProject,
  manifest_bundle_catalog? : WorkbenchProtocolAdapterManifestBundleCatalog = default_workbench_protocol_adapter_manifest_bundle_catalog(),
) -> Bool {
  let assessment = resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    catalog=manifest_bundle_catalog,
  ).assessment()
  assessment.status == "valid" &&
  assessment.registry.catalog.ready_mapping_count > 0
}

///|
pub fn workbench_protocol_monitor_fixture_resource(
  project_revision? : Int = 1,
) -> WorkbenchProtocolMonitorResource {
  WorkbenchProtocolMonitorStore::new(
    @project.iso_project_fixture(),
    project_revision~,
  ).resource()
}

///|
pub fn WorkbenchProtocolMonitorStore::is_ready(
  self : WorkbenchProtocolMonitorStore,
) -> Bool {
  self.execution_ready() &&
  !self.plans.is_empty() &&
  self.plans.all(plan => plan.status == "ready")
}

///|
pub fn WorkbenchProtocolMonitorStore::resource(
  self : WorkbenchProtocolMonitorStore,
) -> WorkbenchProtocolMonitorResource {
  let base = if self.currents.is_empty() {
    invalid_protocol_monitor_resource(self.project_id, self.project_revision)
  } else {
    self.currents[self.current_index]
  }
  decorate_protocol_monitor_resource(self, base)
}

///|
pub fn WorkbenchProtocolMonitorStore::resource_for_mapping(
  self : WorkbenchProtocolMonitorStore,
  mapping_id : String,
) -> WorkbenchProtocolMonitorResource? {
  let indexes = mapping_indexes_by_id(self.plans, mapping_id)
  if self.execution_ready() &&
    indexes.length() == 1 &&
    indexes[0] < self.currents.length() {
    Some(decorate_protocol_monitor_resource(self, self.currents[indexes[0]]))
  } else {
    None
  }
}

///|
pub fn WorkbenchProtocolMonitorStore::reset(
  self : WorkbenchProtocolMonitorStore,
) -> Unit {
  self.currents = if self.execution_ready() {
    self.plans.map(plan => {
      initial_protocol_monitor_resource(
        self.project_id,
        self.project_revision,
        self.assessment,
        plan,
      )
    })
  } else {
    []
  }
  self.current_index = 0
}

///|
pub fn WorkbenchProtocolMonitorStore::reset_mapping(
  self : WorkbenchProtocolMonitorStore,
  mapping_id : String,
) -> Bool {
  let indexes = mapping_indexes_by_id(self.plans, mapping_id)
  if !self.execution_ready() ||
    indexes.length() != 1 ||
    indexes[0] >= self.currents.length() {
    return false
  }
  let index = indexes[0]
  self.currents[index] = initial_protocol_monitor_resource(
    self.project_id,
    self.project_revision,
    self.assessment,
    self.plans[index],
  )
  true
}

///|
pub fn WorkbenchProtocolMonitorStore::evaluate(
  self : WorkbenchProtocolMonitorStore,
  source_id~ : String,
  source_session_id~ : String,
  runtime_sequence~ : Int,
  monitor_sequence~ : Int,
  runtime_snapshot~ : @runtime.WorkbenchRuntimeSnapshot,
  trace~ : @trace.RunTraceArtifact,
) -> WorkbenchProtocolMonitorApplyResult {
  let indexes = mapping_indexes_by_source_adapter(self.plans, source_id)
  if !self.execution_ready() || indexes.length() != 1 {
    return {
      status: "validation-error",
      applied: false,
      issues: [
        if !self.execution_ready() {
          "project protocol adapter manifest registry or mapping catalog is not ready"
        } else {
          "source_id does not select exactly one protocol mapping"
        },
      ],
      resource: self.resource(),
    }
  }
  let index = indexes[0]
  let plan = self.plans[index]
  let current = self.currents[index]
  let issues = validate_evaluation_request(
    self, plan, source_id, source_session_id, runtime_sequence, monitor_sequence,
    runtime_snapshot, trace,
  )
  if !issues.is_empty() {
    return {
      status: "validation-error",
      applied: false,
      issues,
      resource: self.resource(),
    }
  }
  if current.evaluation_performed &&
    source_session_id != current.source_session_id {
    return {
      status: "stale-session",
      applied: false,
      issues: ["source_session_id does not match the current monitor epoch"],
      resource: self.resource(),
    }
  }
  if current.evaluation_performed &&
    runtime_sequence <= current.runtime_sequence {
    return {
      status: "stale-runtime-sequence",
      applied: false,
      issues: [
        "runtime_sequence must be strictly greater than current sequence " +
        current.runtime_sequence.to_string(),
      ],
      resource: self.resource(),
    }
  }
  if monitor_sequence <= current.monitor_sequence {
    return {
      status: "stale-sequence",
      applied: false,
      issues: [
        "monitor_sequence must be strictly greater than current sequence " +
        current.monitor_sequence.to_string(),
      ],
      resource: self.resource(),
    }
  }
  let source_events = classify_source_events(
    trace,
    plan.rules,
    plan.projection_count,
  )
  let local_logs = build_role_local_logs(
    self.assessment,
    plan,
    trace,
    source_events,
  )
  let (role_monitors, violations) = evaluate_role_local_logs(
    self.assessment,
    plan,
    local_logs,
  )
  self.currents[index] = evaluated_protocol_monitor_resource(
    self, plan, source_id, source_session_id, runtime_sequence, monitor_sequence,
    source_events, role_monitors, violations,
  )
  self.current_index = index
  { status: "accepted", applied: true, issues: [], resource: self.resource() }
}

///|
fn WorkbenchProtocolMonitorStore::execution_ready(
  self : WorkbenchProtocolMonitorStore,
) -> Bool {
  self.catalog_assessment.status == "valid" &&
  (match self.manifest_assessment {
    Some(value) => value.status == "valid"
    None => true
  }) &&
  (match self.manifest_bundle_assessment {
    Some(value) => value.status == "valid"
    None => true
  })
}

///|
fn validate_evaluation_request(
  store : WorkbenchProtocolMonitorStore,
  plan : WorkbenchProtocolMappingPlanResource,
  source_id : String,
  source_session_id : String,
  runtime_sequence : Int,
  monitor_sequence : Int,
  runtime_snapshot : @runtime.WorkbenchRuntimeSnapshot,
  trace : @trace.RunTraceArtifact,
) -> Array[String] {
  let issues : Array[String] = []
  if plan.status != "ready" {
    issues.push("project protocol monitor plan is not ready")
  }
  if source_id != plan.trace_source_id {
    issues.push("source_id is not supported by the protocol mapping catalog")
  }
  if !source_session_id.has_prefix(plan.source_session_prefix) ||
    source_session_id.length() <= plan.source_session_prefix.length() {
    issues.push("source_session_id does not match current project revision")
  }
  if runtime_sequence <= 0 {
    issues.push("runtime_sequence must be positive")
  }
  if monitor_sequence <= 0 {
    issues.push("monitor_sequence must be positive")
  }
  if runtime_snapshot.project_id != store.project_id {
    issues.push("runtime project does not match protocol monitor store")
  }
  if runtime_snapshot.source_id != source_id {
    issues.push("runtime source_id does not match protocol monitor request")
  }
  if runtime_snapshot.source_session_id != source_session_id {
    issues.push(
      "runtime source_session_id does not match protocol monitor request",
    )
  }
  if runtime_snapshot.sequence != runtime_sequence {
    issues.push("runtime_sequence does not match runtime snapshot")
  }
  if !runtime_snapshot.runner_reported ||
    runtime_snapshot.source_status != "connected" ||
    !runtime_snapshot.passes_no_evidence_boundary() {
    issues.push("runtime snapshot is not a connected no-evidence runner source")
  }
  validate_source_trace(issues, trace)
  issues
}

///|
fn validate_source_trace(
  issues : Array[String],
  trace : @trace.RunTraceArtifact,
) -> Unit {
  if trace.event_count() == 0 {
    issues.push("source trace must not be empty")
  }
  if trace.event_count() > SOURCE_EVENT_CAPACITY {
    issues.push("source-event-capacity-exceeded")
  }
  let ids : Array[Int64] = []
  for event in trace.events() {
    if event.event_id() <= 0L {
      issues.push("invalid-source-event-id:" + event.event_id().to_string())
    } else if ids.contains(event.event_id()) {
      issues.push("duplicate-source-event-id:" + event.event_id().to_string())
    } else {
      ids.push(event.event_id())
    }
    if event.detail().is_empty() {
      issues.push("empty-source-event-label:" + event.event_id().to_string())
    }
  }
  if !@trace.TraceChecker::new(trace).passes() {
    issues.push("source trace violates canonical journal invariants")
  }
}

///|
pub fn WorkbenchProtocolMonitorStore::evaluate_cia402_scenario(
  self : WorkbenchProtocolMonitorStore,
  source_id~ : String,
  source_session_id~ : String,
  runtime_sequence~ : Int,
  monitor_sequence~ : Int,
  runtime_snapshot~ : @runtime.WorkbenchRuntimeSnapshot,
  scenario~ : @scenario.Cia402ScenarioReport,
) -> WorkbenchProtocolMonitorApplyResult {
  self.evaluate(
    source_id~,
    source_session_id~,
    runtime_sequence~,
    monitor_sequence~,
    runtime_snapshot~,
    trace=scenario.trace,
  )
}

///|
fn classify_source_events(
  trace : @trace.RunTraceArtifact,
  rules : ArrayView[WorkbenchProtocolMappingRuleResource],
  projection_count : Int,
) -> Array[WorkbenchProtocolSourceEventResource] {
  let events : Array[WorkbenchProtocolSourceEventResource] = []
  for source_index, event in trace.events() {
    let matches = rules.filter(rule => {
      source_event_matches_rule(trace, event, rule)
    })
    if matches.length() == 1 {
      let rule = matches[0]
      events.push({
        source_index,
        event_id: event.event_id().to_int(),
        source_label: event.detail(),
        source_direction: event.direction().label(),
        source_payload_digest: trace.event_blob_int(event),
        classification: rule.classification,
        mapping_rule_id: rule.id,
        global_step_index: rule.global_step_index,
        protocol_label: if rule.classification == "terminal" {
          rule.terminal_label
        } else {
          rule.protocol_label
        },
        object_id: rule.object_id,
        projected_observation_count: if rule.classification == "exchange" {
          2
        } else if rule.classification == "terminal" {
          projection_count
        } else {
          0
        },
        reason: rule.reason,
      })
    } else {
      events.push({
        source_index,
        event_id: event.event_id().to_int(),
        source_label: event.detail(),
        source_direction: event.direction().label(),
        source_payload_digest: trace.event_blob_int(event),
        classification: if matches.is_empty() {
          "unmapped"
        } else {
          "ambiguous"
        },
        mapping_rule_id: "",
        global_step_index: -1,
        protocol_label: "",
        object_id: "",
        projected_observation_count: 0,
        reason: if matches.is_empty() {
          "no exact protocol runtime mapping rule"
        } else {
          "multiple protocol runtime mapping rules matched"
        },
      })
    }
  }
  events
}

///|
fn source_event_matches_rule(
  trace : @trace.RunTraceArtifact,
  event : @trace.RunEvent,
  rule : WorkbenchProtocolMappingRuleResource,
) -> Bool {
  event.detail() == rule.source_label &&
  event.direction().label() == rule.source_direction &&
  trace.event_blob_int(event) == rule.source_payload_digest
}

///|
fn build_role_local_logs(
  assessment : @binding.ProtocolSessionCapabilityAssessment,
  plan : WorkbenchProtocolMappingPlanResource,
  source_trace : @trace.RunTraceArtifact,
  source_events : ArrayView[WorkbenchProtocolSourceEventResource],
) -> Array[@trace.RunTraceArtifact] {
  let projections = assessment.projections.filter(projection => {
    projection.application_id == plan.application_id &&
    projection.asset_id == plan.asset_id
  })
  let edges = assessment.edges.filter(edge => {
    edge.application_id == plan.application_id && edge.asset_id == plan.asset_id
  })
  let recorders : Array[@trace.TraceRecorder] = []
  for index in 0..<projections.length() {
    recorders.push(
      @trace.TraceRecorder::fixture(
        seed=9_000 + index,
        backend_mode=source_trace.header().backend_mode(),
        source="protocol-role-projection",
      ),
    )
  }
  for source_index, mapped in source_events {
    guard source_trace.event_at(source_index) is Some(source) else { continue }
    if mapped.classification == "exchange" {
      guard find_edge_by_index(edges, mapped.global_step_index) is Some(edge) else {
        continue
      }
      append_projected_exchange(
        projections,
        recorders,
        source_trace,
        source,
        edge.from_role,
        edge.from_device_id,
        @trace.TxDirection,
        edge.to_role,
        edge.to_device_id,
        @trace.RxDirection,
        edge.label,
      )
    } else if mapped.classification == "terminal" {
      for index, projection in projections {
        project_trace_event(
          recorders[index],
          source_trace,
          source,
          node_id=projection.trace_node_id,
          direction=@trace.FaultDirection,
          label=mapped.protocol_label,
        )
      }
    }
  }
  recorders.map(recorder => try! recorder.finish_committed())
}

///|
fn find_edge_by_index(
  edges : ArrayView[@binding.ProtocolMessageEdgeCapability],
  step_index : Int,
) -> @binding.ProtocolMessageEdgeCapability? {
  for edge in edges {
    if edge.step_index == step_index {
      return Some(edge)
    }
  }
  None
}

///|
fn append_projected_exchange(
  projections : ArrayView[@binding.ProtocolRoleProjectionAssessment],
  recorders : Array[@trace.TraceRecorder],
  source_trace : @trace.RunTraceArtifact,
  source : @trace.RunEvent,
  sender_role : String,
  sender_device : String,
  sender_direction : @trace.RunDirection,
  receiver_role : String,
  receiver_device : String,
  receiver_direction : @trace.RunDirection,
  label : String,
) -> Unit {
  for index, projection in projections {
    if projection.role == sender_role && projection.device_id == sender_device {
      project_trace_event(
        recorders[index],
        source_trace,
        source,
        node_id=sender_device,
        direction=sender_direction,
        label~,
      )
    } else if projection.role == receiver_role &&
      projection.device_id == receiver_device {
      project_trace_event(
        recorders[index],
        source_trace,
        source,
        node_id=receiver_device,
        direction=receiver_direction,
        label~,
      )
    }
  }
}

///|
fn project_trace_event(
  recorder : @trace.TraceRecorder,
  source_trace : @trace.RunTraceArtifact,
  source : @trace.RunEvent,
  node_id~ : String,
  direction~ : @trace.RunDirection,
  label~ : String,
) -> Unit {
  let blob_digest = match source_trace.event_blob_text(source) {
    Some(text) => Some(try! recorder.record_text_blob(text))
    None => None
  }
  ignore(
    try! recorder.record(
      parent_id=None,
      at=source.at(),
      kind=match direction {
        @trace.TxDirection => @trace.TxSubmitted
        @trace.RxDirection => @trace.RxPolled
        @trace.FaultDirection => @trace.FaultDecision
        @trace.MetaDirection | @trace.ProbeDirection =>
          @trace.ScenarioTransition
      },
      backend_mode=source.backend_mode(),
      lease_id=None,
      blob_digest~,
      source=node_id,
      medium=source.medium(),
      channel_id=source.channel_id(),
      direction~,
      observed_ns=source.observed_ns(),
      detail=label,
    ),
  )
}

///|
fn evaluate_role_local_logs(
  assessment : @binding.ProtocolSessionCapabilityAssessment,
  plan : WorkbenchProtocolMappingPlanResource,
  logs : ArrayView[@trace.RunTraceArtifact],
) -> (
  Array[WorkbenchProtocolRoleMonitorResource],
  Array[WorkbenchProtocolViolationResource],
) {
  let monitors : Array[WorkbenchProtocolRoleMonitorResource] = []
  let violations : Array[WorkbenchProtocolViolationResource] = []
  let projections = assessment.projections.filter(projection => {
    projection.application_id == plan.application_id &&
    projection.asset_id == plan.asset_id
  })
  for index, projection in projections {
    let local_protocol = local_protocol_from_assessment(assessment, projection)
    let report = @protocol.ProtocolMonitor::new(local_protocol~)
      .bind_trace_node_id(projection.trace_node_id)
      .check_trace(logs[index])
    for violation in report.violations {
      violations.push({
        application_id: projection.application_id,
        asset_id: projection.asset_id,
        protocol_id: projection.protocol_id,
        role: projection.role,
        device_id: projection.device_id,
        event_id: violation.event_id,
        expected_label: violation.expected_label.unwrap_or(""),
        observed_label: violation.observed_label,
        reason: violation.reason,
      })
    }
    monitors.push({
      application_id: projection.application_id,
      asset_id: projection.asset_id,
      protocol_id: projection.protocol_id,
      role: projection.role,
      device_id: projection.device_id,
      trace_node_id: projection.trace_node_id,
      expected_step_count: projection.step_count,
      matched_step_count: report.matched_steps,
      observation_count: logs[index].event_count(),
      terminal_observation_count: count_terminal_observations(
        logs[index],
        projection.terminal_labels,
      ),
      violation_count: report.violations.length(),
      status: if report.passes() {
        "pass"
      } else {
        "fail"
      },
    })
  }
  (monitors, violations)
}

///|
fn local_protocol_from_assessment(
  assessment : @binding.ProtocolSessionCapabilityAssessment,
  projection : @binding.ProtocolRoleProjectionAssessment,
) -> @protocol.LocalProtocol {
  let local_steps = assessment.local_steps.filter(step => {
    step.application_id == projection.application_id &&
    step.asset_id == projection.asset_id &&
    step.protocol_id == projection.protocol_id &&
    step.role == projection.role
  })
  local_steps.sort_by((left, right) => {
    left.local_step_index.compare(right.local_step_index)
  })
  {
    protocol_id: projection.protocol_id,
    role: @protocol.role(name=projection.role),
    steps: local_steps.map(step => {
      index: step.global_step_index,
      direction: if step.direction == "send" {
        @protocol.Send
      } else {
        @protocol.Receive
      },
      label: step.label,
      peer: @protocol.role(name=step.peer_role),
      object_id: step.object_id,
    }),
    terminal_labels: projection.terminal_labels.copy(),
  }
}

///|
fn count_terminal_observations(
  log : @trace.RunTraceArtifact,
  terminal_labels : ArrayView[String],
) -> Int {
  log
  .events()
  .filter(event => terminal_labels.contains(event.detail()))
  .length()
}

///|
fn evaluated_protocol_monitor_resource(
  store : WorkbenchProtocolMonitorStore,
  plan : WorkbenchProtocolMappingPlanResource,
  source_id : String,
  source_session_id : String,
  runtime_sequence : Int,
  monitor_sequence : Int,
  source_events : Array[WorkbenchProtocolSourceEventResource],
  role_monitors : Array[WorkbenchProtocolRoleMonitorResource],
  violations : Array[WorkbenchProtocolViolationResource],
) -> WorkbenchProtocolMonitorResource {
  let covered = count_covered_global_edges(
    store.assessment,
    plan,
    source_events,
  )
  let duplicates = count_duplicate_global_edges(
    store.assessment,
    plan,
    source_events,
  )
  let gaps = source_events
    .filter(event => {
      event.classification == "unmapped" || event.classification == "ambiguous"
    })
    .length()
  let terminal_count = source_events
    .filter(event => event.classification == "terminal")
    .length()
  let mapping_error = gaps > 0 ||
    covered != plan.expected_global_edge_count ||
    duplicates > 0 ||
    terminal_count != 1
  let failing = role_monitors
    .filter(monitor => monitor.status == "fail")
    .length()
  let status = if mapping_error {
    "mapping-error"
  } else if failing > 0 {
    "fail"
  } else {
    "pass"
  }
  {
    schema: @shared.RuntimeProtocols.response_schema(),
    status,
    project_id: store.project_id,
    project_revision: store.project_revision,
    adapter_manifest_registry_status: "",
    adapter_manifest_registry_digest: "",
    manifest_bundle_status: "",
    workbench_composition_generation: plan.workbench_composition_generation,
    manifest_bundle_catalog_digest: plan.manifest_bundle_catalog_digest,
    manifest_bundle_resolution_digest: plan.manifest_bundle_resolution_digest,
    adapter_manifest_count: 0,
    valid_adapter_manifest_count: 0,
    invalid_adapter_manifest_count: 0,
    adapter_manifest_provider_count: 0,
    adapter_manifest_issue_count: 0,
    adapter_binding_digest: "",
    adapter_binding_count: 0,
    valid_adapter_binding_count: 0,
    invalid_adapter_binding_count: 0,
    adapter_binding_issue_count: 0,
    catalog_status: "",
    project_session_count: 0,
    catalog_mapping_count: 0,
    ready_mapping_count: 0,
    invalid_mapping_count: 0,
    catalog_mapping_rule_count: 0,
    catalog_issue_count: 0,
    mapping_id: plan.id,
    manifest_id: plan.manifest_id,
    manifest_provider_id: plan.manifest_provider_id,
    manifest_digest: plan.manifest_digest,
    manifest_bundle_asset_id: plan.manifest_bundle_asset_id,
    manifest_source_package_id: plan.manifest_source_package_id,
    manifest_source_symbol: plan.manifest_source_symbol,
    project_binding_id: plan.project_binding_id,
    provider_slot_id: plan.provider_slot_id,
    application_id: plan.application_id,
    asset_id: plan.asset_id,
    protocol_id: plan.protocol_id,
    trace_source_id: plan.trace_source_id,
    source_id,
    source_session_id,
    runtime_sequence,
    monitor_sequence,
    static_plan_ready: plan.status == "ready",
    session_count: 1,
    expected_global_edge_count: plan.expected_global_edge_count,
    projection_count: plan.projection_count,
    ready_projection_count: plan.projection_count,
    mapping_rule_count: plan.mapping_rule_count,
    source_event_count: source_events.length(),
    classified_source_event_count: source_events.length() - gaps,
    exchange_source_event_count: source_events
    .filter(event => event.classification == "exchange")
    .length(),
    covered_global_edge_count: covered,
    missing_global_edge_count: plan.expected_global_edge_count - covered,
    duplicate_global_edge_count: duplicates,
    terminal_source_event_count: terminal_count,
    ignored_source_event_count: source_events
    .filter(event => event.classification.has_prefix("ignored-"))
    .length(),
    recovery_source_event_count: source_events
    .filter(event => event.classification == "ignored-recovery")
    .length(),
    mapping_gap_count: gaps,
    exchange_projected_observation_count: source_events
    .filter(event => event.classification == "exchange")
    .length() *
    2,
    terminal_projected_observation_count: terminal_count *
    role_monitors.length(),
    monitor_count: role_monitors.length(),
    passing_monitor_count: role_monitors
    .filter(monitor => monitor.status == "pass")
    .length(),
    failing_monitor_count: failing,
    violation_count: violations.length(),
    terminal_epoch_policy: plan.terminal_epoch_policy,
    evaluation_performed: true,
    runner_reported: true,
    protocol_executed: true,
    trace_source_verified: false,
    provider_runtime_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    mapping_rules: plan.rules.copy(),
    adapter_manifests: [],
    adapter_manifest_issues: [],
    adapter_bindings: [],
    adapter_binding_issues: [],
    mapping_plans: [],
    catalog_issues: [],
    session_epochs: [],
    source_events,
    role_monitors,
    violations,
  }
}

///|
fn initial_protocol_monitor_resource(
  project_id : String,
  project_revision : Int,
  assessment : @binding.ProtocolSessionCapabilityAssessment,
  plan : WorkbenchProtocolMappingPlanResource,
) -> WorkbenchProtocolMonitorResource {
  let projections = assessment.projections.filter(projection => {
    projection.application_id == plan.application_id &&
    projection.asset_id == plan.asset_id
  })
  let static_plan_ready = plan.status == "ready"
  {
    schema: @shared.RuntimeProtocols.response_schema(),
    status: if static_plan_ready {
      "not-observed"
    } else {
      "not-ready"
    },
    project_id,
    project_revision,
    adapter_manifest_registry_status: "",
    adapter_manifest_registry_digest: "",
    manifest_bundle_status: "",
    workbench_composition_generation: plan.workbench_composition_generation,
    manifest_bundle_catalog_digest: plan.manifest_bundle_catalog_digest,
    manifest_bundle_resolution_digest: plan.manifest_bundle_resolution_digest,
    adapter_manifest_count: 0,
    valid_adapter_manifest_count: 0,
    invalid_adapter_manifest_count: 0,
    adapter_manifest_provider_count: 0,
    adapter_manifest_issue_count: 0,
    adapter_binding_digest: "",
    adapter_binding_count: 0,
    valid_adapter_binding_count: 0,
    invalid_adapter_binding_count: 0,
    adapter_binding_issue_count: 0,
    catalog_status: "",
    project_session_count: 0,
    catalog_mapping_count: 0,
    ready_mapping_count: 0,
    invalid_mapping_count: 0,
    catalog_mapping_rule_count: 0,
    catalog_issue_count: 0,
    mapping_id: plan.id,
    manifest_id: plan.manifest_id,
    manifest_provider_id: plan.manifest_provider_id,
    manifest_digest: plan.manifest_digest,
    manifest_bundle_asset_id: plan.manifest_bundle_asset_id,
    manifest_source_package_id: plan.manifest_source_package_id,
    manifest_source_symbol: plan.manifest_source_symbol,
    project_binding_id: plan.project_binding_id,
    provider_slot_id: plan.provider_slot_id,
    application_id: plan.application_id,
    asset_id: plan.asset_id,
    protocol_id: plan.protocol_id,
    trace_source_id: plan.trace_source_id,
    source_id: "",
    source_session_id: "",
    runtime_sequence: 0,
    monitor_sequence: 0,
    static_plan_ready,
    session_count: 1,
    expected_global_edge_count: plan.expected_global_edge_count,
    projection_count: plan.projection_count,
    ready_projection_count: if static_plan_ready {
      plan.projection_count
    } else {
      0
    },
    mapping_rule_count: plan.mapping_rule_count,
    source_event_count: 0,
    classified_source_event_count: 0,
    exchange_source_event_count: 0,
    covered_global_edge_count: 0,
    missing_global_edge_count: plan.expected_global_edge_count,
    duplicate_global_edge_count: 0,
    terminal_source_event_count: 0,
    ignored_source_event_count: 0,
    recovery_source_event_count: 0,
    mapping_gap_count: 0,
    exchange_projected_observation_count: 0,
    terminal_projected_observation_count: 0,
    monitor_count: projections.length(),
    passing_monitor_count: 0,
    failing_monitor_count: 0,
    violation_count: 0,
    terminal_epoch_policy: plan.terminal_epoch_policy,
    evaluation_performed: false,
    runner_reported: false,
    protocol_executed: false,
    trace_source_verified: false,
    provider_runtime_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    mapping_rules: plan.rules.copy(),
    adapter_manifests: [],
    adapter_manifest_issues: [],
    adapter_bindings: [],
    adapter_binding_issues: [],
    mapping_plans: [],
    catalog_issues: [],
    session_epochs: [],
    source_events: [],
    role_monitors: projections.map(projection => {
      application_id: projection.application_id,
      asset_id: projection.asset_id,
      protocol_id: projection.protocol_id,
      role: projection.role,
      device_id: projection.device_id,
      trace_node_id: projection.trace_node_id,
      expected_step_count: projection.step_count,
      matched_step_count: 0,
      observation_count: 0,
      terminal_observation_count: 0,
      violation_count: 0,
      status: if static_plan_ready {
        "not-observed"
      } else {
        "not-ready"
      },
    }),
    violations: [],
  }
}

///|
fn invalid_protocol_monitor_resource(
  project_id : String,
  project_revision : Int,
) -> WorkbenchProtocolMonitorResource {
  {
    schema: @shared.RuntimeProtocols.response_schema(),
    status: "not-ready",
    project_id,
    project_revision,
    adapter_manifest_registry_status: "invalid",
    adapter_manifest_registry_digest: "",
    manifest_bundle_status: "invalid",
    workbench_composition_generation: 0,
    manifest_bundle_catalog_digest: "",
    manifest_bundle_resolution_digest: "",
    adapter_manifest_count: 0,
    valid_adapter_manifest_count: 0,
    invalid_adapter_manifest_count: 0,
    adapter_manifest_provider_count: 0,
    adapter_manifest_issue_count: 0,
    adapter_binding_digest: "",
    adapter_binding_count: 0,
    valid_adapter_binding_count: 0,
    invalid_adapter_binding_count: 0,
    adapter_binding_issue_count: 0,
    catalog_status: "invalid",
    project_session_count: 0,
    catalog_mapping_count: 0,
    ready_mapping_count: 0,
    invalid_mapping_count: 0,
    catalog_mapping_rule_count: 0,
    catalog_issue_count: 0,
    mapping_id: "",
    manifest_id: "",
    manifest_provider_id: "",
    manifest_digest: "",
    manifest_bundle_asset_id: "",
    manifest_source_package_id: "",
    manifest_source_symbol: "",
    project_binding_id: "",
    provider_slot_id: "",
    application_id: "",
    asset_id: "",
    protocol_id: "",
    trace_source_id: "",
    source_id: "",
    source_session_id: "",
    runtime_sequence: 0,
    monitor_sequence: 0,
    static_plan_ready: false,
    session_count: 0,
    expected_global_edge_count: 0,
    projection_count: 0,
    ready_projection_count: 0,
    mapping_rule_count: 0,
    source_event_count: 0,
    classified_source_event_count: 0,
    exchange_source_event_count: 0,
    covered_global_edge_count: 0,
    missing_global_edge_count: 0,
    duplicate_global_edge_count: 0,
    terminal_source_event_count: 0,
    ignored_source_event_count: 0,
    recovery_source_event_count: 0,
    mapping_gap_count: 0,
    exchange_projected_observation_count: 0,
    terminal_projected_observation_count: 0,
    monitor_count: 0,
    passing_monitor_count: 0,
    failing_monitor_count: 0,
    violation_count: 0,
    terminal_epoch_policy: "",
    evaluation_performed: false,
    runner_reported: false,
    protocol_executed: false,
    trace_source_verified: false,
    provider_runtime_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    mapping_rules: [],
    adapter_manifests: [],
    adapter_manifest_issues: [],
    adapter_bindings: [],
    adapter_binding_issues: [],
    mapping_plans: [],
    catalog_issues: [],
    session_epochs: [],
    source_events: [],
    role_monitors: [],
    violations: [],
  }
}

///|
fn decorate_protocol_monitor_resource(
  store : WorkbenchProtocolMonitorStore,
  resource : WorkbenchProtocolMonitorResource,
) -> WorkbenchProtocolMonitorResource {
  let result = copy_protocol_monitor_resource(resource)
  let manifest_status = match store.manifest_assessment {
    Some(value) => value.status
    None => "legacy-direct-catalog"
  }
  let manifest_digest = match store.manifest_assessment {
    Some(value) => value.registry_digest
    None => ""
  }
  let bundle_status = match store.manifest_bundle_assessment {
    Some(value) => value.status
    None => "legacy-direct-catalog"
  }
  let workbench_composition_generation = match
    store.manifest_bundle_assessment {
    Some(value) => value.workbench_composition_generation
    None => 0
  }
  let manifest_bundle_catalog_digest = match store.manifest_bundle_assessment {
    Some(value) => value.catalog_digest
    None => ""
  }
  let manifest_bundle_resolution_digest = match
    store.manifest_bundle_assessment {
    Some(value) => value.resolution_digest
    None => ""
  }
  let manifests = match store.manifest_assessment {
    Some(value) => value.manifests.copy()
    None => []
  }
  let manifest_issues = match store.manifest_assessment {
    Some(value) => value.issues.copy()
    None => []
  }
  let binding_digest = match store.manifest_assessment {
    Some(value) => value.binding_digest
    None => ""
  }
  let bindings = match store.manifest_assessment {
    Some(value) => value.bindings.copy()
    None => []
  }
  let binding_issues = match store.manifest_assessment {
    Some(value) => value.binding_issues.copy()
    None => []
  }
  {
    ..result,
    adapter_manifest_registry_status: manifest_status,
    adapter_manifest_registry_digest: manifest_digest,
    manifest_bundle_status: bundle_status,
    workbench_composition_generation,
    manifest_bundle_catalog_digest,
    manifest_bundle_resolution_digest,
    adapter_manifest_count: manifests.length(),
    valid_adapter_manifest_count: manifests
    .filter(item => item.status == "valid")
    .length(),
    invalid_adapter_manifest_count: manifests
    .filter(item => item.status == "invalid")
    .length(),
    adapter_manifest_provider_count: manifest_provider_count(manifests),
    adapter_manifest_issue_count: manifest_issues.length(),
    adapter_binding_digest: binding_digest,
    adapter_binding_count: bindings.length(),
    valid_adapter_binding_count: bindings
    .filter(item => item.status == "valid")
    .length(),
    invalid_adapter_binding_count: bindings
    .filter(item => item.status == "invalid")
    .length(),
    adapter_binding_issue_count: binding_issues.length(),
    catalog_status: if store.execution_ready() {
      "valid"
    } else {
      "invalid"
    },
    project_session_count: store.catalog_assessment.project_session_count,
    catalog_mapping_count: store.catalog_assessment.mapping_count,
    ready_mapping_count: store.catalog_assessment.ready_mapping_count,
    invalid_mapping_count: store.catalog_assessment.invalid_mapping_count,
    catalog_mapping_rule_count: store.catalog_assessment.mapping_rule_count,
    catalog_issue_count: store.catalog_assessment.issue_count,
    adapter_manifests: manifests,
    adapter_manifest_issues: manifest_issues,
    adapter_bindings: bindings,
    adapter_binding_issues: binding_issues,
    mapping_plans: store.plans.map(plan => plan.copy()),
    catalog_issues: store.catalog_assessment.issues.copy(),
    session_epochs: store.currents.map(current => {
      session_epoch_resource(current)
    }),
  }
}

///|
fn count_covered_global_edges(
  assessment : @binding.ProtocolSessionCapabilityAssessment,
  plan : WorkbenchProtocolMappingPlanResource,
  events : ArrayView[WorkbenchProtocolSourceEventResource],
) -> Int {
  assessment.edges
  .filter(edge => {
    edge.application_id == plan.application_id &&
    edge.asset_id == plan.asset_id &&
    events.any(event => {
      event.classification == "exchange" &&
      event.global_step_index == edge.step_index
    })
  })
  .length()
}

///|
fn count_duplicate_global_edges(
  assessment : @binding.ProtocolSessionCapabilityAssessment,
  plan : WorkbenchProtocolMappingPlanResource,
  events : ArrayView[WorkbenchProtocolSourceEventResource],
) -> Int {
  let mut count = 0
  for
    edge in assessment.edges.filter(edge => {
      edge.application_id == plan.application_id &&
      edge.asset_id == plan.asset_id
    }) {
    let matches = events
      .filter(event => {
        event.classification == "exchange" &&
        event.global_step_index == edge.step_index
      })
      .length()
    if matches > 1 {
      count += matches - 1
    }
  }
  count
}

///|
fn session_epoch_resource(
  resource : WorkbenchProtocolMonitorResource,
) -> WorkbenchProtocolSessionEpochResource {
  {
    mapping_id: resource.mapping_id,
    manifest_id: resource.manifest_id,
    manifest_provider_id: resource.manifest_provider_id,
    manifest_digest: resource.manifest_digest,
    manifest_bundle_asset_id: resource.manifest_bundle_asset_id,
    manifest_source_package_id: resource.manifest_source_package_id,
    manifest_source_symbol: resource.manifest_source_symbol,
    workbench_composition_generation: resource.workbench_composition_generation,
    manifest_bundle_catalog_digest: resource.manifest_bundle_catalog_digest,
    manifest_bundle_resolution_digest: resource.manifest_bundle_resolution_digest,
    project_binding_id: resource.project_binding_id,
    provider_slot_id: resource.provider_slot_id,
    application_id: resource.application_id,
    asset_id: resource.asset_id,
    protocol_id: resource.protocol_id,
    trace_source_id: resource.trace_source_id,
    status: resource.status,
    source_session_id: resource.source_session_id,
    runtime_sequence: resource.runtime_sequence,
    monitor_sequence: resource.monitor_sequence,
    source_event_count: resource.source_event_count,
    covered_global_edge_count: resource.covered_global_edge_count,
    missing_global_edge_count: resource.missing_global_edge_count,
    duplicate_global_edge_count: resource.duplicate_global_edge_count,
    terminal_source_event_count: resource.terminal_source_event_count,
    mapping_gap_count: resource.mapping_gap_count,
    monitor_count: resource.monitor_count,
    passing_monitor_count: resource.passing_monitor_count,
    failing_monitor_count: resource.failing_monitor_count,
    violation_count: resource.violation_count,
    evaluation_performed: resource.evaluation_performed,
  }
}

///|
fn mapping_indexes_by_id(
  plans : ArrayView[WorkbenchProtocolMappingPlanResource],
  mapping_id : String,
) -> Array[Int] {
  let indexes : Array[Int] = []
  for index, plan in plans {
    if plan.id == mapping_id {
      indexes.push(index)
    }
  }
  indexes
}

///|
fn mapping_indexes_by_source_adapter(
  plans : ArrayView[WorkbenchProtocolMappingPlanResource],
  trace_source_id : String,
) -> Array[Int] {
  let indexes : Array[Int] = []
  for index, plan in plans {
    if plan.trace_source_id == trace_source_id {
      indexes.push(index)
    }
  }
  indexes
}

///|
fn copy_protocol_monitor_resource(
  resource : WorkbenchProtocolMonitorResource,
) -> WorkbenchProtocolMonitorResource {
  {
    ..resource,
    mapping_rules: resource.mapping_rules.copy(),
    adapter_manifests: resource.adapter_manifests.copy(),
    adapter_manifest_issues: resource.adapter_manifest_issues.copy(),
    adapter_bindings: resource.adapter_bindings.copy(),
    adapter_binding_issues: resource.adapter_binding_issues.copy(),
    mapping_plans: resource.mapping_plans.map(plan => plan.copy()),
    catalog_issues: resource.catalog_issues.copy(),
    session_epochs: resource.session_epochs.copy(),
    source_events: resource.source_events.copy(),
    role_monitors: resource.role_monitors.copy(),
    violations: resource.violations.copy(),
  }
}
