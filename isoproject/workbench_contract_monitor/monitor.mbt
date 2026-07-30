///|
/// Runner-fed Object Contract monitor store for the IsoProject workbench.

///|
const TRACE_EVENT_CAPACITY : Int = 256

///|
const TIMEOUT_ACTION_CAPACITY : Int = 64

///|
pub struct WorkbenchContractMonitorStore {
  priv project_id : String
  priv asset_id : String
  priv asset_configured : Bool
  priv contracts : @contract.ContractSet
  priv protocol : @protocol.GlobalProtocol
  priv bindings : Array[@adapter.ResolvedProviderBinding]
  priv mut current : WorkbenchContractMonitorResource
}

///|
pub fn WorkbenchContractMonitorStore::new(
  project : @project.IsoProject,
  asset_id~ : String,
  contracts~ : @contract.ContractSet,
  protocol~ : @protocol.GlobalProtocol,
  bindings~ : Array[@adapter.ResolvedProviderBinding],
) -> WorkbenchContractMonitorStore {
  {
    project_id: project.id,
    asset_id,
    asset_configured: project_has_contract_asset(project, asset_id),
    contracts,
    protocol,
    bindings: bindings.copy(),
    current: initial_monitor_resource(project.id, asset_id, contracts, bindings),
  }
}

///|
pub fn workbench_axis_contract_monitor_store(
  project : @project.IsoProject,
) -> WorkbenchContractMonitorStore {
  WorkbenchContractMonitorStore::new(
    project,
    asset_id="axis-object-contracts",
    contracts=@contract.axis_authority_contracts(),
    protocol=@protocol.axis_authority_protocol(),
    bindings=workbench_axis_contract_bindings(),
  )
}

///|
fn workbench_axis_contract_bindings() -> Array[@adapter.ResolvedProviderBinding] {
  let controller = try! @protocol.role(name="controller")
  let drive = try! @protocol.role(name="drive")
  [
    workbench_contract_binding(
      "axis.lifecycle",
      "axis.lifecycle.enable",
      @trace.TxDirection,
      controller,
      @adapter.FixedState("enabled"),
    ),
    workbench_contract_binding(
      "axis.statusword",
      "axis.statusword.ack",
      @trace.RxDirection,
      drive,
      @adapter.BlobInteger,
    ),
    workbench_contract_binding(
      "axis.target_position",
      "axis.target_position.command",
      @trace.TxDirection,
      controller,
      @adapter.BlobInteger,
    ),
    workbench_contract_binding(
      "axis.actual_position",
      "axis.actual_position.signal",
      @trace.RxDirection,
      drive,
      @adapter.BlobInteger,
    ),
  ]
}

///|
fn workbench_contract_binding(
  contract_id : String,
  label : String,
  direction : @trace.RunDirection,
  producer : @protocol.Role,
  value_source : @adapter.ProviderValueSource,
) -> @adapter.ResolvedProviderBinding {
  try! @adapter.ResolvedProviderBinding::new(
    contract_id=try! @contract.ContractId::new(contract_id),
    binding_id="workbench." + label,
    provider_id="provider.workbench-runner",
    medium_id="trace",
    label~,
    direction~,
    producer~,
    address="normalized:" + contract_id,
    codec="workbench.logical-value.v1",
    value_source~,
  )
}

///|
pub fn WorkbenchContractMonitorStore::resource(
  self : WorkbenchContractMonitorStore,
) -> WorkbenchContractMonitorResource {
  copy_monitor_resource(self.current)
}

///|
pub fn WorkbenchContractMonitorStore::ingest(
  self : WorkbenchContractMonitorStore,
  request : WorkbenchContractTraceRequest,
  runtime_snapshot : @runtime.WorkbenchRuntimeSnapshot,
) -> WorkbenchContractMonitorIngestResponse {
  let issues = validate_contract_trace_request(self, request, runtime_snapshot)
  if !issues.is_empty() {
    return monitor_ingest_response(
      "validation-error",
      422,
      self.current.monitor_sequence,
      0,
      issues,
      false,
    )
  }
  if request.monitor_sequence <= self.current.monitor_sequence {
    return monitor_ingest_response(
      "stale-sequence",
      409,
      self.current.monitor_sequence,
      0,
      [
        "monitor_sequence must be strictly greater than current sequence " +
        self.current.monitor_sequence.to_string(),
      ],
      false,
    )
  }
  let log = trace_log_from_inputs(request.events)
  let normalized_base = @adapter.normalize_run(
    trace=log,
    contracts=self.contracts,
    protocol=self.protocol,
    bindings=self.bindings,
  ) catch {
    error =>
      return monitor_ingest_response(
        "normalization-error",
        422,
        self.current.monitor_sequence,
        0,
        ["provider normalization rejected input: \{Repr(error)}"],
        false,
      )
  }
  let timeout_action_facts = normalize_timeout_action_facts(
    request.timeout_actions,
  ) catch {
    error =>
      return monitor_ingest_response(
        "normalization-error",
        422,
        self.current.monitor_sequence,
        0,
        ["timeout action normalization rejected input: \{Repr(error)}"],
        false,
      )
  }
  let normalized = @isoconformance.NormalizedRun::new(
    trace=log,
    objects=normalized_base.object_observations(),
    interactions=normalized_base.interaction_observations(),
    timeout_actions=timeout_action_facts,
  ) catch {
    error =>
      return monitor_ingest_response(
        "normalization-error",
        422,
        self.current.monitor_sequence,
        0,
        ["normalized conformance facts rejected input: \{Repr(error)}"],
        false,
      )
  }
  let checker = @isoconformance.ConformanceChecker::new(
    contracts=self.contracts,
    protocol=self.protocol,
  ) catch {
    error =>
      return monitor_ingest_response(
        "normalization-error",
        422,
        self.current.monitor_sequence,
        0,
        ["conformance specification rejected: \{Repr(error)}"],
        false,
      )
  }
  let verdict = checker.evaluate(normalized)
  self.current = monitored_resource(
    request,
    self.contracts,
    self.bindings,
    log,
    normalized,
    verdict,
  )
  monitor_ingest_response(
    "accepted",
    202,
    request.monitor_sequence,
    request.monitor_sequence,
    [],
    true,
  )
}

///|
pub fn workbench_contract_trace_request_from_json(
  text : String,
) -> WorkbenchContractTraceRequest? {
  let json = @json.parse(text[:]) catch { _ => return None }
  normalize_contract_trace_optional_null_fields(json)
  Some(@json.from_json(json)) catch {
    _ => None
  }
}

///|
pub fn workbench_contract_monitor_invalid_json_response(
  current_monitor_sequence : Int,
) -> WorkbenchContractMonitorIngestResponse {
  monitor_ingest_response(
    "invalid-json",
    400,
    current_monitor_sequence,
    0,
    ["request body is not valid WorkbenchContractTraceRequest JSON"],
    false,
  )
}

///|
fn normalize_contract_trace_optional_null_fields(json : Json) -> Unit {
  guard json is Object(root) else { return }
  guard root.get("events") is Some(Array(events)) else { return }
  for item in events {
    guard item is Object(event) else { continue }
    for field in ["parent_id", "channel_id", "payload_digest"] {
      if event.get(field) is Some(Null) {
        event.remove(field)
      }
    }
  }
}

///|
fn validate_contract_trace_request(
  store : WorkbenchContractMonitorStore,
  request : WorkbenchContractTraceRequest,
  runtime_snapshot : @runtime.WorkbenchRuntimeSnapshot,
) -> Array[String] {
  let issues : Array[String] = []
  if request.project_id != store.project_id {
    issues.push("project_id does not match current workbench project")
  }
  if request.asset_id != store.asset_id {
    issues.push("asset_id does not match current ObjectContractSet")
  }
  if !store.asset_configured {
    issues.push("ObjectContractSet asset is not registered by the project")
  }
  if !valid_atom(request.source_id, 128) {
    issues.push("source_id must be a non-empty bounded identifier")
  }
  if !valid_atom(request.source_session_id, 128) {
    issues.push("source_session_id must be a non-empty bounded identifier")
  }
  if request.runtime_sequence <= 0 {
    issues.push("runtime_sequence must be positive")
  }
  if request.monitor_sequence <= 0 {
    issues.push("monitor_sequence must be positive")
  }
  if decimal_int64(request.observed_at_ns) is None {
    issues.push("observed_at_ns must be a non-negative decimal Int64 string")
  }
  validate_runtime_binding(issues, request, runtime_snapshot)
  validate_trace_events(issues, request.events)
  validate_timeout_action_inputs(issues, request.timeout_actions)
  issues
}

///|
fn validate_runtime_binding(
  issues : Array[String],
  request : WorkbenchContractTraceRequest,
  runtime_snapshot : @runtime.WorkbenchRuntimeSnapshot,
) -> Unit {
  if runtime_snapshot.project_id != request.project_id {
    issues.push("runtime snapshot project does not match request")
  }
  if !runtime_snapshot.runner_reported || runtime_snapshot.sequence <= 0 {
    issues.push("runtime snapshot has not been observed")
  }
  if runtime_snapshot.source_status != "connected" {
    issues.push("runtime source must be connected")
  }
  if runtime_snapshot.source_id != request.source_id {
    issues.push("source_id does not match current runtime source")
  }
  if runtime_snapshot.source_session_id != request.source_session_id {
    issues.push("source_session_id does not match current runtime source")
  }
  if runtime_snapshot.sequence != request.runtime_sequence {
    issues.push("runtime_sequence does not match current runtime snapshot")
  }
  if !runtime_snapshot.passes_no_evidence_boundary() {
    issues.push("runtime snapshot violates no-evidence boundary")
  }
}

///|
fn validate_trace_events(
  issues : Array[String],
  events : ArrayView[WorkbenchContractTraceEventInput],
) -> Unit {
  if events.is_empty() {
    issues.push("trace event batch must not be empty")
  }
  if events.length() > TRACE_EVENT_CAPACITY {
    issues.push("trace-event-capacity-exceeded")
  }
  let seen : Array[Int] = []
  let mut previous_time = -9223372036854775807L
  let mut previous_event_id = 0
  let expected_clock_domain = events.get(0).map(event => event.clock_domain)
  let expected_backend_mode = match events.get(0) {
    Some(event) => backend_from_label(event.backend)
    None => None
  }
  let expected_seed = events.get(0).map(event => event.seed)
  for event in events {
    if event.event_id <= 0 {
      issues.push("invalid-event-id:" + event.event_id.to_string())
    } else if seen.contains(event.event_id) {
      issues.push("duplicate-event:" + event.event_id.to_string())
    }
    if event.event_id <= previous_event_id {
      issues.push(
        "event-id-must-be-strictly-increasing:" + event.event_id.to_string(),
      )
    } else {
      previous_event_id = event.event_id
    }
    match event.parent_id {
      Some(parent_id) if parent_id <= 0 =>
        issues.push("invalid-parent-id:" + event.event_id.to_string())
      Some(parent_id) if !seen.contains(parent_id) =>
        issues.push(
          "parent-must-reference-earlier-event:" + event.event_id.to_string(),
        )
      _ => ()
    }
    let vtime = decimal_int64(event.vtime_ns)
    let raw = decimal_int64(event.raw_ns)
    if vtime is None {
      issues.push("invalid-vtime-ns:" + event.event_id.to_string())
    }
    if raw is None {
      issues.push("invalid-raw-ns:" + event.event_id.to_string())
    }
    match (vtime, raw) {
      (Some(vtime), Some(raw)) if raw < vtime =>
        issues.push("raw-ns-precedes-vtime:" + event.event_id.to_string())
      (Some(vtime), _) if vtime < previous_time =>
        issues.push("vtime-must-be-monotonic:" + event.event_id.to_string())
      (Some(vtime), _) => previous_time = vtime
      _ => ()
    }
    if !valid_atom(event.clock_domain, 128) {
      issues.push("invalid-clock-domain:" + event.event_id.to_string())
    }
    if expected_clock_domain != Some(event.clock_domain) {
      issues.push("mixed-clock-domain:" + event.event_id.to_string())
    }
    if !valid_atom(event.node_id, 128) {
      issues.push("invalid-node-id:" + event.event_id.to_string())
    }
    if !valid_atom(event.medium_id, 128) {
      issues.push("invalid-medium-id:" + event.event_id.to_string())
    }
    if !valid_atom(event.label, 256) {
      issues.push("invalid-label:" + event.event_id.to_string())
    }
    if trace_direction_from_label(event.direction) is None {
      issues.push("invalid-direction:" + event.event_id.to_string())
    }
    match backend_from_label(event.backend) {
      None => issues.push("invalid-backend:" + event.event_id.to_string())
      Some(mode) if expected_backend_mode != Some(mode) =>
        issues.push("mixed-backend-mode:" + event.event_id.to_string())
      _ => ()
    }
    if expected_seed != Some(event.seed) {
      issues.push("mixed-seed:" + event.event_id.to_string())
    }
    match event.channel_id {
      Some(channel_id) if channel_id < 0 =>
        issues.push("invalid-channel-id:" + event.event_id.to_string())
      _ => ()
    }
    if event.rng_step < 0 {
      issues.push("invalid-rng-step:" + event.event_id.to_string())
    }
    if event.event_id > 0 && !seen.contains(event.event_id) {
      seen.push(event.event_id)
    }
  }
}

///|
fn validate_timeout_action_inputs(
  issues : Array[String],
  actions : ArrayView[WorkbenchContractTimeoutActionInput],
) -> Unit {
  if actions.length() > TIMEOUT_ACTION_CAPACITY {
    issues.push("timeout-action-capacity-exceeded")
  }
  let seen : Array[String] = []
  for action in actions {
    if !valid_atom(action.object_id, 256) {
      issues.push("invalid-timeout-action-object")
    }
    if action.trigger_event_id <= 0 {
      issues.push(
        "invalid-timeout-action-event:" + action.trigger_event_id.to_string(),
      )
    }
    if !valid_atom(action.action, 128) ||
      timeout_policy_from_label(action.action) is None {
      issues.push("invalid-timeout-action-value:" + action.object_id)
    }
    let key = action.trigger_event_id.to_string() + "\u{0}" + action.object_id
    if seen.contains(key) {
      issues.push(
        "duplicate-timeout-action:" +
        action.trigger_event_id.to_string() +
        ":" +
        action.object_id,
      )
    } else {
      seen.push(key)
    }
  }
}

///|
fn normalize_timeout_action_facts(
  actions : ArrayView[WorkbenchContractTimeoutActionInput],
) -> Array[@isoconformance.TimeoutActionObservation] raise @isoconformance.ConformanceError {
  actions.map(action => {
    guard timeout_policy_from_label(action.action) is Some(policy) else {
      raise @isoconformance.ConformanceError::InvalidFact(
        "invalid timeout action policy",
      )
    }
    @isoconformance.TimeoutActionObservation::new(
      trigger_event_id=action.trigger_event_id.to_int64(),
      contract_id=@contract.ContractId::new(action.object_id) catch {
        _ =>
          raise @isoconformance.ConformanceError::InvalidFact(
            "invalid timeout action contract identity",
          )
      },
      action=policy,
    )
  })
}

///|
fn timeout_policy_from_label(value : String) -> @contract.TimeoutPolicy? {
  match value {
    "none" => Some(@contract.NoTimeoutAction)
    "hold_last" => Some(@contract.HoldLast)
    "reject" => Some(@contract.Reject)
    _ => {
      let prefix = "transition_to:"
      if value.has_prefix(prefix) && value.length() > prefix.length() {
        Some(
          @contract.TimeoutPolicy::transition_to(
            value[prefix.length():].to_owned(),
          ),
        ) catch {
          _ => None
        }
      } else {
        None
      }
    }
  }
}

///|
fn trace_log_from_inputs(
  inputs : ArrayView[WorkbenchContractTraceEventInput],
) -> @trace.RunTraceArtifact {
  let first = inputs[0]
  let backend_mode = backend_from_label(first.backend).unwrap_or(
    @core.SimulationMode,
  )
  let clock_domain = @clock.DomainId::new(name=first.clock_domain)
  let trace = @trace.RunTrace::new(
    try! @trace.RunTraceHeader::new(
      session_id="workbench-contract-monitor-" + first.seed.to_string(),
      session_generation=1L,
      configuration_digest=@trace.run_configuration_digest(
        @utf8.encode(
          "seed=" +
          first.seed.to_string() +
          "|backend=" +
          first.backend +
          "|clock=" +
          first.clock_domain,
        ),
      ),
      backend_id="workbench-contract-monitor." + first.backend,
      backend_mode~,
      clock_domain~,
      decorator_order=@trace.fixed_trace_decorator_order(),
    ),
  )
  for input in inputs {
    let blob_digest = match input.payload_digest {
      Some(value) =>
        Some(try! trace.record_blob(@utf8.encode(value.to_string())))
      None => None
    }
    try! trace.append(
      try! @trace.RunEvent::new(
        event_id=input.event_id.to_int64(),
        parent_id=match input.parent_id {
          Some(parent_id) => Some(parent_id.to_int64())
          None => None
        },
        at=@clock.DomainInstant::new(
          domain=@clock.DomainId::new(name=input.clock_domain),
          ns=decimal_int64_or_zero(input.vtime_ns),
        ),
        kind=run_event_kind_from_direction(
          trace_direction_from_label(input.direction).unwrap_or(
            @trace.MetaDirection,
          ),
        ),
        backend_mode~,
        lease_id=None,
        blob_digest~,
        source=input.node_id,
        medium=input.medium_id,
        channel_id=match input.channel_id {
          Some(channel_id) => Some(@core.ChannelId(channel_id))
          None => None
        },
        direction=trace_direction_from_label(input.direction).unwrap_or(
          @trace.MetaDirection,
        ),
        observed_ns=Some(decimal_int64_or_zero(input.raw_ns)),
        detail=input.label,
      ),
    )
  }
  try! trace.finish(
    try! @trace.RunTraceTerminal::new(
      kind=@trace.Committed,
      reason="workbench-contract-monitor",
      loss_count=0,
    ),
  )
  try! trace.artifact()
}

///|
fn monitored_resource(
  request : WorkbenchContractTraceRequest,
  contracts : @contract.ContractSet,
  bindings : ArrayView[@adapter.ResolvedProviderBinding],
  log : @trace.RunTraceArtifact,
  normalized : @isoconformance.NormalizedRun,
  verdict : @isoconformance.ConformanceVerdict,
) -> WorkbenchContractMonitorResource {
  let conformance_violations = verdict.violations()
  let object_violations = conformance_violations.filter(is_object_violation)
  let timeout_actions = timeout_action_resources(
    verdict.timeout_action_evaluations(),
  )
  let objects = contracts
    .contracts()
    .map(object => {
      object_resource(
        object,
        bindings,
        normalized.object_observations(),
        object_violations,
        timeout_actions,
      )
    })
  let violations = object_violations.map(violation => {
    kind: violation.kind.label(),
    object_id: violation.contract_id.unwrap_or(""),
    event_id: violation.event_id.map(value => value.to_int()),
    reason: violation.message,
  })
  let monitorable_object_count = objects
    .filter(object => object.binding_count > 0)
    .length()
  let covered_object_count = objects
    .filter(object => object.binding_count > 0 && object.matched_event_count > 0)
    .length()
  let matched_trace_event_count = normalized.object_observations().length()
  let timeout_action_matched_count = timeout_actions
    .filter(action => action.status == "matched")
    .length()
  let timeout_action_missing_count = timeout_actions
    .filter(action => action.status == "missing")
    .length()
  let timeout_action_mismatch_count = timeout_actions
    .filter(action => action.status == "mismatch")
    .length()
  let timeout_action_duplicate_count = timeout_actions
    .filter(action => action.status == "duplicate")
    .length()
  let timeout_action_orphan_count = timeout_actions
    .filter(action => action.status == "orphan")
    .length()
  let action_issue_count = timeout_action_missing_count +
    timeout_action_mismatch_count +
    timeout_action_duplicate_count +
    timeout_action_orphan_count
  let status = if !violations.is_empty() || action_issue_count > 0 {
    "fail"
  } else if monitorable_object_count == 0 ||
    covered_object_count < monitorable_object_count {
    "partial"
  } else {
    "pass"
  }
  {
    schema: @shared.RuntimeContracts.response_schema(),
    status,
    project_id: request.project_id,
    asset_id: request.asset_id,
    source_id: request.source_id,
    source_session_id: request.source_session_id,
    runtime_sequence: request.runtime_sequence,
    monitor_sequence: request.monitor_sequence,
    observed_at_ns: request.observed_at_ns,
    object_count: objects.length(),
    monitorable_object_count,
    covered_object_count,
    uncovered_object_count: monitorable_object_count - covered_object_count,
    binding_count: count_bindings(objects),
    trace_event_count: log.event_count(),
    matched_trace_event_count,
    unmatched_trace_event_count: log.event_count() - matched_trace_event_count,
    checked_event_count: normalized.object_observations().length(),
    violation_count: violations.length(),
    timeout_action_observation_count: request.timeout_actions.length(),
    timeout_action_evaluation_count: timeout_actions.length(),
    timeout_action_matched_count,
    timeout_action_missing_count,
    timeout_action_mismatch_count,
    timeout_action_duplicate_count,
    timeout_action_orphan_count,
    runner_reported: true,
    evaluation_performed: true,
    trace_source_verified: false,
    live_evidence_claim: false,
    objects,
    violations,
    timeout_actions,
  }
}

///|
fn initial_monitor_resource(
  project_id : String,
  asset_id : String,
  contracts : @contract.ContractSet,
  bindings : ArrayView[@adapter.ResolvedProviderBinding],
) -> WorkbenchContractMonitorResource {
  let no_observations : Array[@isoconformance.ObjectObservation] = []
  let no_violations : Array[@isoconformance.ConformanceViolation] = []
  let no_actions : Array[WorkbenchContractTimeoutActionResource] = []
  let objects = contracts
    .contracts()
    .map(object => {
      object_resource(
        object, bindings, no_observations, no_violations, no_actions,
      )
    })
  let monitorable_object_count = objects
    .filter(object => object.binding_count > 0)
    .length()
  {
    schema: @shared.RuntimeContracts.response_schema(),
    status: "not-observed",
    project_id,
    asset_id,
    source_id: "",
    source_session_id: "",
    runtime_sequence: 0,
    monitor_sequence: 0,
    observed_at_ns: "0",
    object_count: objects.length(),
    monitorable_object_count,
    covered_object_count: 0,
    uncovered_object_count: monitorable_object_count,
    binding_count: count_bindings(objects),
    trace_event_count: 0,
    matched_trace_event_count: 0,
    unmatched_trace_event_count: 0,
    checked_event_count: 0,
    violation_count: 0,
    timeout_action_observation_count: 0,
    timeout_action_evaluation_count: 0,
    timeout_action_matched_count: 0,
    timeout_action_missing_count: 0,
    timeout_action_mismatch_count: 0,
    timeout_action_duplicate_count: 0,
    timeout_action_orphan_count: 0,
    runner_reported: false,
    evaluation_performed: false,
    trace_source_verified: false,
    live_evidence_claim: false,
    objects,
    violations: [],
    timeout_actions: [],
  }
}

///|
fn object_resource(
  object : @contract.ObjectContract,
  bindings : ArrayView[@adapter.ResolvedProviderBinding],
  observations : ArrayView[@isoconformance.ObjectObservation],
  violations : ArrayView[@isoconformance.ConformanceViolation],
  timeout_actions : ArrayView[WorkbenchContractTimeoutActionResource],
) -> WorkbenchObjectContractResource {
  let object_bindings = bindings.filter(binding => {
    binding.contract_id() == object.id()
  })
  let matched_event_count = observations
    .filter(observation => observation.contract_id() == object.id())
    .length()
  let violation_count = violations
    .filter(violation => violation.contract_id == Some(object.id().value()))
    .length()
  let timeout_action_issue_count = timeout_actions
    .filter(action => {
      action.object_id == object.id().value() && action.status != "matched"
    })
    .length()
  let temporal = object.temporal()
  {
    id: object.id().value(),
    kind: object.kind().label(),
    schema: object.schema().label(),
    period_ns: None,
    max_age_ns: optional_int64_text(temporal.freshness_ns()),
    deadline_ns: optional_int64_text(temporal.timeout_ns()),
    valid_for_ns: validity_ns_text(temporal.validity()),
    authority: object.authority().label(),
    min_payload_digest: None,
    max_payload_digest: None,
    timeout_action: temporal.timeout_action().label(),
    binding_count: object_bindings.length(),
    matched_event_count,
    violation_count,
    timeout_action_issue_count,
    status: if object_bindings.is_empty() {
      "unbound"
    } else if matched_event_count == 0 {
      "not-observed"
    } else if violation_count > 0 || timeout_action_issue_count > 0 {
      "violated"
    } else {
      "pass"
    },
    bindings: object_bindings.map(binding_resource),
  }
}

///|
fn binding_resource(
  binding : @adapter.ResolvedProviderBinding,
) -> WorkbenchContractBindingResource {
  {
    binding_id: binding.binding_id(),
    kind: "provider-binding",
    medium_id: binding.medium_id(),
    label: binding.label(),
    direction: match binding.direction() {
      Some(direction) => direction.label()
      None => "any"
    },
    index: None,
    subindex: None,
    channel: binding.codec(),
    key: binding.address(),
    authority: binding.producer().label(),
  }
}

///|
fn is_object_violation(
  violation : @isoconformance.ConformanceViolation,
) -> Bool {
  match violation.kind {
    @isoconformance.UnknownContract
    | @isoconformance.ObjectSchema
    | @isoconformance.ObjectConstraint
    | @isoconformance.Authority
    | @isoconformance.Freshness
    | @isoconformance.Timeout
    | @isoconformance.Validity => true
    _ => false
  }
}

///|
fn timeout_action_resources(
  evaluations : ArrayView[@isoconformance.TimeoutActionEvaluation],
) -> Array[WorkbenchContractTimeoutActionResource] {
  evaluations.map(evaluation => {
    object_id: evaluation.contract_id,
    trigger_event_id: evaluation.trigger_event_id.to_int(),
    expected_action: evaluation.expected_action,
    observed_action: evaluation.observed_action,
    observation_count: if evaluation.status
      is @isoconformance.TimeoutActionMissing {
      0
    } else {
      1
    },
    status: evaluation.status.label(),
  })
}

///|
fn validity_ns_text(value : @contract.ValidityPolicy) -> String? {
  match value {
    @contract.ValidFor(duration_ns) => Some(duration_ns.to_string())
    @contract.AlwaysValid | @contract.UntilReplaced => None
  }
}

///|
fn count_bindings(objects : ArrayView[WorkbenchObjectContractResource]) -> Int {
  let mut count = 0
  for object in objects {
    count += object.binding_count
  }
  count
}

///|
fn project_has_contract_asset(
  project : @project.IsoProject,
  asset_id : String,
) -> Bool {
  project.libraries.assets.any(asset => {
    asset.id == asset_id && asset.kind == @project.ObjectContractSet
  })
}

///|
fn monitor_ingest_response(
  status : String,
  http_status : Int,
  current_monitor_sequence : Int,
  applied_monitor_sequence : Int,
  issues : Array[String],
  accepted : Bool,
) -> WorkbenchContractMonitorIngestResponse {
  {
    schema: @shared.RuntimeContractObservations.response_schema(),
    status,
    http_status,
    current_monitor_sequence,
    applied_monitor_sequence,
    issue_count: issues.length(),
    issues,
    runner_reported: accepted,
    evaluation_performed: accepted,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
}

///|
fn trace_direction_from_label(label : String) -> @trace.RunDirection? {
  match label {
    "tx" => Some(@trace.TxDirection)
    "rx" => Some(@trace.RxDirection)
    "fault" => Some(@trace.FaultDirection)
    "probe" => Some(@trace.ProbeDirection)
    "tick" | "charge" | "process" | "resource" | "meta" =>
      Some(@trace.MetaDirection)
    _ => None
  }
}

///|
fn run_event_kind_from_direction(
  direction : @trace.RunDirection,
) -> @trace.RunEventKind {
  match direction {
    @trace.TxDirection => @trace.TxSubmitted
    @trace.RxDirection => @trace.RxPolled
    @trace.FaultDirection => @trace.FaultDecision
    @trace.MetaDirection | @trace.ProbeDirection => @trace.ScenarioTransition
  }
}

///|
fn backend_from_label(label : String) -> @core.BackendMode? {
  match label {
    "simulation" | "sim-native" | "sim-wasm" => Some(@core.SimulationMode)
    "replay" => Some(@core.ReplayMode)
    "native" | "real-linux" | "real-embedded" => Some(@core.NativeMode)
    _ => None
  }
}

///|
fn decimal_int64(text : String) -> Int64? {
  if text.length() == 0 || text.length() > 19 {
    return None
  }
  for byte in @utf8.encode(text) {
    if byte < b'0' || byte > b'9' {
      return None
    }
  }
  Some(@string.parse_int64(text[:])) catch {
    _ => None
  }
}

///|
fn decimal_int64_or_zero(text : String) -> Int64 {
  decimal_int64(text).unwrap_or(0L)
}

///|
fn valid_atom(text : String, max_length : Int) -> Bool {
  text.trim().length() > 0 &&
  text.length() <= max_length &&
  !text.contains("\n") &&
  !text.contains("\r")
}

///|
fn optional_int64_text(value : Int64?) -> String? {
  match value {
    Some(value) => Some(value.to_string())
    None => None
  }
}

///|
fn copy_monitor_resource(
  resource : WorkbenchContractMonitorResource,
) -> WorkbenchContractMonitorResource {
  {
    schema: resource.schema,
    status: resource.status,
    project_id: resource.project_id,
    asset_id: resource.asset_id,
    source_id: resource.source_id,
    source_session_id: resource.source_session_id,
    runtime_sequence: resource.runtime_sequence,
    monitor_sequence: resource.monitor_sequence,
    observed_at_ns: resource.observed_at_ns,
    object_count: resource.object_count,
    monitorable_object_count: resource.monitorable_object_count,
    covered_object_count: resource.covered_object_count,
    uncovered_object_count: resource.uncovered_object_count,
    binding_count: resource.binding_count,
    trace_event_count: resource.trace_event_count,
    matched_trace_event_count: resource.matched_trace_event_count,
    unmatched_trace_event_count: resource.unmatched_trace_event_count,
    checked_event_count: resource.checked_event_count,
    violation_count: resource.violation_count,
    timeout_action_observation_count: resource.timeout_action_observation_count,
    timeout_action_evaluation_count: resource.timeout_action_evaluation_count,
    timeout_action_matched_count: resource.timeout_action_matched_count,
    timeout_action_missing_count: resource.timeout_action_missing_count,
    timeout_action_mismatch_count: resource.timeout_action_mismatch_count,
    timeout_action_duplicate_count: resource.timeout_action_duplicate_count,
    timeout_action_orphan_count: resource.timeout_action_orphan_count,
    runner_reported: resource.runner_reported,
    evaluation_performed: resource.evaluation_performed,
    trace_source_verified: resource.trace_source_verified,
    live_evidence_claim: resource.live_evidence_claim,
    objects: resource.objects.map(object => {
      id: object.id,
      kind: object.kind,
      schema: object.schema,
      period_ns: object.period_ns,
      max_age_ns: object.max_age_ns,
      deadline_ns: object.deadline_ns,
      valid_for_ns: object.valid_for_ns,
      authority: object.authority,
      min_payload_digest: object.min_payload_digest,
      max_payload_digest: object.max_payload_digest,
      timeout_action: object.timeout_action,
      binding_count: object.binding_count,
      matched_event_count: object.matched_event_count,
      violation_count: object.violation_count,
      timeout_action_issue_count: object.timeout_action_issue_count,
      status: object.status,
      bindings: object.bindings.copy(),
    }),
    violations: resource.violations.copy(),
    timeout_actions: resource.timeout_actions.copy(),
  }
}
