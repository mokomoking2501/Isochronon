///|
/// Deterministic runner session, actual scenario adapter, and replay journal.

///|
const RUNNER_JOURNAL_CAPACITY : Int = 64

///|
pub fn runner_journal_capacity() -> Int {
  RUNNER_JOURNAL_CAPACITY
}

///|
priv enum RunnerVariant {
  Nominal
  StaleCommand
  OutOfOrderStatus
  InjectedFault
}

///|
pub struct WorkbenchRunnerSession {
  priv project_id : String
  priv project_revision : Int
  priv source_id : String
  priv source_session_id : String
  priv session_sequence : Int
  priv seed : Int
  priv variant : RunnerVariant
  priv pace_ms : Int
}

///|
pub fn WorkbenchRunnerSession::id(self : WorkbenchRunnerSession) -> String {
  self.source_session_id
}

///|
pub fn WorkbenchRunnerSession::pace_ms(self : WorkbenchRunnerSession) -> Int {
  self.pace_ms
}

///|
pub fn WorkbenchRunnerSession::project_revision(
  self : WorkbenchRunnerSession,
) -> Int {
  self.project_revision
}

///|
pub(all) struct WorkbenchRunnerStartOutcome {
  response : WorkbenchRunnerActionResponse
  session : WorkbenchRunnerSession?
}

///|
pub struct WorkbenchRunnerExecution {
  priv report : @scenario_runner.Cia402ScenarioReport
}

///|
pub fn WorkbenchRunnerExecution::event_count(
  self : WorkbenchRunnerExecution,
) -> Int {
  self.report.trace.event_count()
}

///|
pub struct WorkbenchRunnerStore {
  priv project_id : String
  priv project_revision : Int
  priv workbench_composition_generation : Int
  priv manifest_bundle_catalog_digest : String
  priv manifest_bundle_resolution_digest : String
  priv compatible_project : Bool
  priv protocol_monitor_ready : Bool
  priv mut status : String
  priv mut source_id : String
  priv mut source_session_id : String
  priv mut session_sequence : Int
  priv mut seed : Int
  priv mut variant : String
  priv mut pace_ms : Int
  priv mut actual_runner_executed : Bool
  priv mut trace_event_count : Int
  priv mut scenario_conformance_status : String
  priv mut scenario_failure_source : String
  priv mut scenario_failure_event_id : Int?
  priv mut scenario_failure_reason : String
  priv mut project_contract_status : String
  priv mut project_contract_violation_count : Int
  priv mut project_protocol_status : String
  priv mut protocol_mapping_id : String
  priv mut protocol_manifest_id : String
  priv mut protocol_manifest_provider_id : String
  priv mut protocol_manifest_digest : String
  priv mut protocol_manifest_bundle_asset_id : String
  priv mut protocol_manifest_source_package_id : String
  priv mut protocol_manifest_source_symbol : String
  priv mut protocol_adapter_binding_id : String
  priv mut protocol_provider_slot_id : String
  priv mut protocol_application_id : String
  priv mut protocol_asset_id : String
  priv mut protocol_trace_source_id : String
  priv mut project_protocol_violation_count : Int
  priv mut protocol_mapping_gap_count : Int
  priv mut runtime_sequence : Int
  priv mut monitor_sequence : Int
  priv mut protocol_monitor_sequence : Int
  priv mut stream_sequence : Int
  priv mut session_first_sequence : Int
  priv mut dropped_event_count : Int
  priv journal : Array[WorkbenchRunnerEvent]
}

///|
pub fn WorkbenchRunnerStore::new(
  project : @project.IsoProject,
  project_revision? : Int = 1,
  manifest_bundle_catalog? : @protocol_monitor.WorkbenchProtocolAdapterManifestBundleCatalog = @protocol_monitor.default_workbench_protocol_adapter_manifest_bundle_catalog(),
) -> WorkbenchRunnerStore {
  let manifest_bundle = @protocol_monitor.resolve_workbench_protocol_adapter_manifest_bundle(
    project,
    project_revision~,
    catalog=manifest_bundle_catalog,
  ).assessment()
  let protocol_monitor_ready = manifest_bundle.status == "valid" &&
    manifest_bundle.registry.catalog.ready_mapping_count > 0
  {
    project_id: project.id,
    project_revision,
    workbench_composition_generation: manifest_bundle.workbench_composition_generation,
    manifest_bundle_catalog_digest: manifest_bundle.catalog_digest,
    manifest_bundle_resolution_digest: manifest_bundle.resolution_digest,
    compatible_project: project.tasks.length() == 1 &&
    project.tasks[0].id == "fast-cycle" &&
    protocol_monitor_ready,
    protocol_monitor_ready,
    status: "idle",
    source_id: "",
    source_session_id: "",
    session_sequence: 0,
    seed: 0,
    variant: "nominal",
    pace_ms: 20,
    actual_runner_executed: false,
    trace_event_count: 0,
    scenario_conformance_status: "not-evaluated",
    scenario_failure_source: "",
    scenario_failure_event_id: None,
    scenario_failure_reason: "",
    project_contract_status: "not-observed",
    project_contract_violation_count: 0,
    project_protocol_status: "not-observed",
    protocol_mapping_id: "",
    protocol_manifest_id: "",
    protocol_manifest_provider_id: "",
    protocol_manifest_digest: "",
    protocol_manifest_bundle_asset_id: "",
    protocol_manifest_source_package_id: "",
    protocol_manifest_source_symbol: "",
    protocol_adapter_binding_id: "",
    protocol_provider_slot_id: "",
    protocol_application_id: "",
    protocol_asset_id: "",
    protocol_trace_source_id: "",
    project_protocol_violation_count: 0,
    protocol_mapping_gap_count: 0,
    runtime_sequence: 0,
    monitor_sequence: 0,
    protocol_monitor_sequence: 0,
    stream_sequence: 0,
    session_first_sequence: 0,
    dropped_event_count: 0,
    journal: [],
  }
}

///|
pub fn WorkbenchRunnerStore::resource(
  self : WorkbenchRunnerStore,
) -> WorkbenchRunnerResource {
  let retained = current_session_events(self)
  let oldest = if retained.is_empty() {
    self.session_first_sequence
  } else {
    retained[0].stream_sequence
  }
  let newest = if retained.is_empty() {
    self.session_first_sequence
  } else {
    retained[retained.length() - 1].stream_sequence
  }
  {
    schema: @shared.RuntimeRunner.response_schema(),
    status: self.status,
    project_id: self.project_id,
    project_revision: self.project_revision,
    workbench_composition_generation: self.workbench_composition_generation,
    manifest_bundle_catalog_digest: self.manifest_bundle_catalog_digest,
    manifest_bundle_resolution_digest: self.manifest_bundle_resolution_digest,
    compatible_project: self.compatible_project,
    protocol_monitor_ready: self.protocol_monitor_ready,
    adapter: "cia402-scenario-loop",
    source_id: self.source_id,
    source_session_id: self.source_session_id,
    session_sequence: self.session_sequence,
    seed: self.seed,
    variant: self.variant,
    pace_ms: self.pace_ms,
    actual_runner_executed: self.actual_runner_executed,
    trace_event_count: self.trace_event_count,
    scenario_conformance_status: self.scenario_conformance_status,
    scenario_failure_source: self.scenario_failure_source,
    scenario_failure_event_id: self.scenario_failure_event_id,
    scenario_failure_reason: self.scenario_failure_reason,
    project_contract_status: self.project_contract_status,
    project_contract_violation_count: self.project_contract_violation_count,
    project_protocol_status: self.project_protocol_status,
    protocol_mapping_id: self.protocol_mapping_id,
    protocol_manifest_id: self.protocol_manifest_id,
    protocol_manifest_provider_id: self.protocol_manifest_provider_id,
    protocol_manifest_digest: self.protocol_manifest_digest,
    protocol_manifest_bundle_asset_id: self.protocol_manifest_bundle_asset_id,
    protocol_manifest_source_package_id: self.protocol_manifest_source_package_id,
    protocol_manifest_source_symbol: self.protocol_manifest_source_symbol,
    protocol_adapter_binding_id: self.protocol_adapter_binding_id,
    protocol_provider_slot_id: self.protocol_provider_slot_id,
    protocol_application_id: self.protocol_application_id,
    protocol_asset_id: self.protocol_asset_id,
    protocol_trace_source_id: self.protocol_trace_source_id,
    project_protocol_violation_count: self.project_protocol_violation_count,
    protocol_mapping_gap_count: self.protocol_mapping_gap_count,
    runtime_sequence: self.runtime_sequence,
    monitor_sequence: self.monitor_sequence,
    protocol_monitor_sequence: self.protocol_monitor_sequence,
    journal_capacity: RUNNER_JOURNAL_CAPACITY,
    retained_event_count: retained.length(),
    session_first_sequence: self.session_first_sequence,
    oldest_stream_sequence: oldest,
    newest_stream_sequence: newest,
    dropped_event_count: self.dropped_event_count,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
}

///|
pub fn WorkbenchRunnerStore::start(
  self : WorkbenchRunnerStore,
  request : @shared.WorkbenchRunnerStartRequest,
  protocol_monitor_store : @protocol_monitor.WorkbenchProtocolMonitorStore,
) -> WorkbenchRunnerStartOutcome {
  let issues = validate_runner_start(self, request, protocol_monitor_store)
  if !issues.is_empty() {
    return {
      response: runner_action_response(self, "validation-error", 422, issues),
      session: None,
    }
  }
  if runner_status_is_active(self.status) {
    return {
      response: runner_action_response(self, "session-conflict", 409, [
        "runner session is already starting or running",
      ]),
      session: None,
    }
  }
  guard runner_variant_from_label(request.variant) is Some(variant) else {
    panic()
  }
  self.session_sequence += 1
  self.status = "starting"
  self.source_id = "cia402-deterministic-runner"
  self.source_session_id = "cia402-project-" +
    self.project_revision.to_string() +
    "-session-" +
    self.session_sequence.to_string() +
    "-seed-" +
    request.seed.to_string()
  self.seed = request.seed
  self.variant = request.variant
  self.pace_ms = request.pace_ms
  self.actual_runner_executed = false
  self.trace_event_count = 0
  self.scenario_conformance_status = "not-evaluated"
  self.scenario_failure_source = ""
  self.scenario_failure_event_id = None
  self.scenario_failure_reason = ""
  self.project_contract_status = "not-observed"
  self.project_contract_violation_count = 0
  self.project_protocol_status = "not-observed"
  self.protocol_mapping_id = ""
  self.protocol_manifest_id = ""
  self.protocol_manifest_provider_id = ""
  self.protocol_manifest_digest = ""
  self.protocol_manifest_bundle_asset_id = ""
  self.protocol_manifest_source_package_id = ""
  self.protocol_manifest_source_symbol = ""
  self.protocol_adapter_binding_id = ""
  self.protocol_provider_slot_id = ""
  self.protocol_application_id = ""
  self.protocol_asset_id = ""
  self.protocol_trace_source_id = ""
  self.project_protocol_violation_count = 0
  self.protocol_mapping_gap_count = 0
  self.runtime_sequence = 0
  self.monitor_sequence = 0
  self.protocol_monitor_sequence = 0
  protocol_monitor_store.reset()
  self.dropped_event_count = 0
  self.session_first_sequence = self.stream_sequence + 1
  let session = WorkbenchRunnerSession::{
    project_id: request.project_id,
    project_revision: request.project_revision,
    source_id: self.source_id,
    source_session_id: self.source_session_id,
    session_sequence: self.session_sequence,
    seed: request.seed,
    variant,
    pace_ms: request.pace_ms,
  }
  append_runner_event(
    self,
    kind="lifecycle",
    status="starting",
    message="deterministic runner session accepted",
  )
  {
    response: runner_action_response(self, "accepted", 202, []),
    session: Some(session),
  }
}

///|
pub fn workbench_runner_execute(
  session : WorkbenchRunnerSession,
) -> WorkbenchRunnerExecution {
  let variant = match session.variant {
    Nominal => @scenario_runner.Nominal
    StaleCommand => @scenario_runner.StaleCommand
    OutOfOrderStatus => @scenario_runner.OutOfOrderStatus
    InjectedFault => @scenario_runner.InjectedFault
  }
  {
    report: @scenario_runner.run_cia402_scenario(
      seed=session.seed,
      backend=@core.SimulationMode,
      variant~,
    ),
  }
}

///|
pub fn WorkbenchRunnerStore::mark_running(
  self : WorkbenchRunnerStore,
  session : WorkbenchRunnerSession,
  runtime_store : @runtime.WorkbenchRuntimeStore,
) -> Bool {
  guard runner_session_matches_active(self, session) else { return false }
  let request = runner_runtime_request(
    self,
    runtime_store.snapshot().sequence + 1,
    "connected",
    "running",
    0,
    "",
    "runner-session-started",
    "deterministic scenario runner entered running state",
    "info",
  )
  let response = runtime_store.ingest(request)
  if response.status != "accepted" {
    mark_runner_failed(
      self,
      "runtime start observation rejected: " + response.issues.join(", "),
    )
    return false
  }
  self.runtime_sequence = response.current_sequence
  self.status = "running"
  append_runner_event(
    self,
    kind="lifecycle",
    status="running",
    message="runtime source connected and scenario execution started",
  )
  true
}

///|
pub fn WorkbenchRunnerStore::mark_executed(
  self : WorkbenchRunnerStore,
  session : WorkbenchRunnerSession,
  execution : WorkbenchRunnerExecution,
) -> Bool {
  guard runner_session_matches_active(self, session) else { return false }
  self.actual_runner_executed = true
  self.trace_event_count = execution.report.trace.event_count()
  self.scenario_conformance_status = if execution.report.conformance.passes() {
    "pass"
  } else {
    "fail"
  }
  match execution.report.conformance.violations().get(0) {
    Some(failure) => {
      self.scenario_failure_source = failure.kind.label()
      self.scenario_failure_event_id = failure.event_id.map(id => id.to_int())
      self.scenario_failure_reason = failure.message
    }
    None => {
      self.scenario_failure_source = ""
      self.scenario_failure_event_id = None
      self.scenario_failure_reason = ""
    }
  }
  append_runner_event(
    self,
    kind="execution",
    status="executed",
    message=execution.report.conformance_summary(),
  )
  true
}

///|
pub fn WorkbenchRunnerStore::record_trace_event(
  self : WorkbenchRunnerStore,
  session : WorkbenchRunnerSession,
  execution : WorkbenchRunnerExecution,
  index : Int,
) -> Bool {
  guard runner_session_matches_active(self, session) else { return false }
  if index < 0 || index >= execution.report.trace.event_count() {
    return false
  }
  guard execution.report.trace.event_at(index) is Some(event) else {
    return false
  }
  append_runner_event(
    self,
    kind="trace",
    status="observed",
    message="scenario trace event " + event.event_id().to_string(),
    event~,
  )
  true
}

///|
pub fn WorkbenchRunnerStore::complete(
  self : WorkbenchRunnerStore,
  session : WorkbenchRunnerSession,
  execution : WorkbenchRunnerExecution,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  contract_store : @contract_monitor.WorkbenchContractMonitorStore,
  protocol_monitor_store : @protocol_monitor.WorkbenchProtocolMonitorStore,
) -> Bool {
  guard runner_session_matches_active(self, session) else { return false }
  if !runner_protocol_monitor_composition_matches(
      self,
      protocol_monitor_store.resource(),
    ) {
    mark_runner_failed(
      self, "protocol monitor composition does not match runner composition",
    )
    return false
  }
  let scenario_passes = execution.report.passes()
  let final_status = if scenario_passes { "stopped" } else { "failed" }
  let error_message = if scenario_passes {
    ""
  } else {
    execution.report.conformance_summary()
  }
  let observed_at_ns = execution_observed_at_ns(execution)
  let runtime_request = runner_runtime_request(
    self,
    runtime_store.snapshot().sequence + 1,
    "connected",
    final_status,
    execution.report.trace.event_count(),
    error_message,
    if scenario_passes {
      "runner-session-completed"
    } else {
      "runner-conformance-failed"
    },
    execution.report.conformance_summary(),
    if scenario_passes {
      "info"
    } else {
      "error"
    },
    observed_at_ns~,
  )
  let runtime_response = runtime_store.ingest(runtime_request)
  if runtime_response.status != "accepted" {
    mark_runner_failed(
      self,
      "runtime completion observation rejected: " +
      runtime_response.issues.join(", "),
    )
    return false
  }
  self.runtime_sequence = runtime_response.current_sequence
  append_runner_event(
    self,
    kind="runtime",
    status="applied",
    message="final runtime observation accepted",
  )
  let contract_request = @contract_monitor.WorkbenchContractTraceRequest::make(
    project_id=self.project_id,
    asset_id="axis-object-contracts",
    source_id=self.source_id,
    source_session_id=self.source_session_id,
    runtime_sequence=self.runtime_sequence,
    monitor_sequence=contract_store.resource().monitor_sequence + 1,
    observed_at_ns~,
    events=project_contract_trace_inputs(execution.report.trace),
  )
  let contract_response = contract_store.ingest(
    contract_request,
    runtime_store.snapshot(),
  )
  if contract_response.status != "accepted" {
    mark_runner_failed(
      self,
      "contract observation rejected: " + contract_response.issues.join(", "),
    )
    return false
  }
  let contract_resource = contract_store.resource()
  self.monitor_sequence = contract_resource.monitor_sequence
  self.project_contract_status = contract_resource.status
  self.project_contract_violation_count = contract_resource.violation_count
  append_runner_event(
    self,
    kind="contract",
    status=contract_resource.status,
    message="project contract monitor evaluated projected scenario trace",
  )
  let protocol_response = protocol_monitor_store.evaluate_cia402_scenario(
    source_id=self.source_id,
    source_session_id=self.source_session_id,
    runtime_sequence=self.runtime_sequence,
    monitor_sequence=protocol_monitor_store.resource().monitor_sequence + 1,
    runtime_snapshot=runtime_store.snapshot(),
    scenario=execution.report,
  )
  if !protocol_response.applied {
    mark_runner_failed(
      self,
      "protocol observation rejected: " + protocol_response.issues.join(", "),
    )
    return false
  }
  let protocol_resource = protocol_response.resource
  self.protocol_monitor_sequence = protocol_resource.monitor_sequence
  self.project_protocol_status = protocol_resource.status
  self.protocol_mapping_id = protocol_resource.mapping_id
  self.protocol_manifest_id = protocol_resource.manifest_id
  self.protocol_manifest_provider_id = protocol_resource.manifest_provider_id
  self.protocol_manifest_digest = protocol_resource.manifest_digest
  self.protocol_manifest_bundle_asset_id = protocol_resource.manifest_bundle_asset_id
  self.protocol_manifest_source_package_id = protocol_resource.manifest_source_package_id
  self.protocol_manifest_source_symbol = protocol_resource.manifest_source_symbol
  self.protocol_adapter_binding_id = protocol_resource.project_binding_id
  self.protocol_provider_slot_id = protocol_resource.provider_slot_id
  self.protocol_application_id = protocol_resource.application_id
  self.protocol_asset_id = protocol_resource.asset_id
  self.protocol_trace_source_id = protocol_resource.trace_source_id
  self.project_protocol_violation_count = protocol_resource.violation_count
  self.protocol_mapping_gap_count = protocol_resource.mapping_gap_count +
    protocol_resource.missing_global_edge_count +
    protocol_resource.duplicate_global_edge_count
  append_runner_event(
    self,
    kind="protocol",
    status=protocol_resource.status,
    message="project protocol monitors evaluated device-bound role traces",
  )
  self.status = if scenario_passes { "completed" } else { "failed" }
  append_runner_event(
    self,
    kind="lifecycle",
    status=self.status,
    message=if scenario_passes {
      "deterministic runner session completed"
    } else {
      "deterministic runner session failed conformance"
    },
  )
  true
}

///|
pub fn WorkbenchRunnerStore::stop(
  self : WorkbenchRunnerStore,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  protocol_monitor_store : @protocol_monitor.WorkbenchProtocolMonitorStore,
) -> WorkbenchRunnerActionResponse {
  if !runner_status_is_active(self.status) {
    return runner_action_response(self, "not-running", 200, [
      "runner session is not active",
    ])
  }
  let request = runner_runtime_request(
    self,
    runtime_store.snapshot().sequence + 1,
    "disconnected",
    "not-observed",
    0,
    "",
    "",
    "",
    "info",
  )
  let response = runtime_store.ingest(request)
  if response.status != "accepted" {
    mark_runner_failed(
      self,
      "runtime stop observation rejected: " + response.issues.join(", "),
    )
    return runner_action_response(self, "stop-failed", 422, response.issues)
  }
  self.runtime_sequence = response.current_sequence
  self.status = "stopped"
  self.project_protocol_status = "not-observed"
  self.protocol_mapping_id = ""
  self.protocol_manifest_id = ""
  self.protocol_manifest_provider_id = ""
  self.protocol_manifest_digest = ""
  self.protocol_manifest_bundle_asset_id = ""
  self.protocol_manifest_source_package_id = ""
  self.protocol_manifest_source_symbol = ""
  self.protocol_adapter_binding_id = ""
  self.protocol_provider_slot_id = ""
  self.protocol_application_id = ""
  self.protocol_asset_id = ""
  self.protocol_trace_source_id = ""
  self.project_protocol_violation_count = 0
  self.protocol_mapping_gap_count = 0
  self.protocol_monitor_sequence = 0
  protocol_monitor_store.reset()
  append_runner_event(
    self,
    kind="lifecycle",
    status="stopped",
    message="runner task cancelled and runtime source disconnected",
  )
  runner_action_response(self, "stopped", 202, [])
}

///|
pub fn WorkbenchRunnerStore::fail_if_active(
  self : WorkbenchRunnerStore,
  session : WorkbenchRunnerSession,
  runtime_store : @runtime.WorkbenchRuntimeStore,
  message : String,
) -> Unit {
  guard runner_session_matches_active(self, session) else { return }
  let response = runtime_store.ingest(
    runner_runtime_request(
      self,
      runtime_store.snapshot().sequence + 1,
      "failed",
      "failed",
      0,
      message,
      "runner-task-failed",
      message,
      "error",
    ),
  )
  if response.status == "accepted" {
    self.runtime_sequence = response.current_sequence
  }
  mark_runner_failed(self, message)
}

///|
pub fn WorkbenchRunnerStore::session_is_active(
  self : WorkbenchRunnerStore,
  session : WorkbenchRunnerSession,
) -> Bool {
  runner_session_matches_active(self, session)
}

///|
pub fn WorkbenchRunnerStore::events_after(
  self : WorkbenchRunnerStore,
  session_id : String,
  after_sequence : Int,
) -> WorkbenchRunnerEventPage {
  let requested = if after_sequence < 0 { 0 } else { after_sequence }
  let retained = self.journal.filter(event => event.session_id == session_id)
  let session_first = if session_id == self.source_session_id {
    self.session_first_sequence
  } else if retained.is_empty() {
    requested + 1
  } else {
    retained[0].stream_sequence
  }
  let oldest = if retained.is_empty() {
    session_first
  } else {
    retained[0].stream_sequence
  }
  let expected = if requested + 1 < session_first {
    session_first
  } else {
    requested + 1
  }
  let gap_count = if oldest > expected { oldest - expected } else { 0 }
  let events = retained.filter(event => event.stream_sequence > requested)
  let next_sequence = if events.is_empty() {
    if gap_count > 0 {
      oldest - 1
    } else {
      requested
    }
  } else {
    events[events.length() - 1].stream_sequence
  }
  {
    schema: "isoproject.workbench.runner-event-page.v1",
    project_revision: self.project_revision,
    session_id,
    requested_after_sequence: requested,
    next_sequence,
    gap_count,
    terminal: session_id != self.source_session_id ||
    self.resource().is_terminal(),
    event_count: events.length(),
    events: events.copy(),
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
}

///|
pub fn workbench_runner_invalid_json_response(
  store : WorkbenchRunnerStore,
) -> WorkbenchRunnerActionResponse {
  runner_action_response(store, "invalid-json", 400, [
    "request body is not valid WorkbenchRunnerStartRequest JSON",
  ])
}

///|
fn validate_runner_start(
  store : WorkbenchRunnerStore,
  request : @shared.WorkbenchRunnerStartRequest,
  protocol_monitor_store : @protocol_monitor.WorkbenchProtocolMonitorStore,
) -> Array[String] {
  let issues = @shared.workbench_runner_start_request_issues(request)
  if request.project_id != store.project_id {
    issues.push("project_id does not match current workbench project")
  }
  if request.project_revision > 0 &&
    request.project_revision != store.project_revision {
    issues.push("project_revision does not match current workbench project")
  }
  if !store.compatible_project {
    issues.push("deterministic runner requires exactly the fast-cycle task")
  }
  if !store.protocol_monitor_ready {
    issues.push(
      "deterministic runner requires a ready project protocol monitor plan",
    )
  }
  if !runner_protocol_monitor_composition_matches(
      store,
      protocol_monitor_store.resource(),
    ) {
    issues.push(
      "protocol monitor composition does not match runner composition",
    )
  }
  issues
}

///|
fn runner_protocol_monitor_composition_matches(
  store : WorkbenchRunnerStore,
  monitor : @protocol_monitor.WorkbenchProtocolMonitorResource,
) -> Bool {
  monitor.project_id == store.project_id &&
  monitor.project_revision == store.project_revision &&
  monitor.manifest_bundle_status == "valid" &&
  monitor.static_plan_ready &&
  monitor.workbench_composition_generation ==
  store.workbench_composition_generation &&
  monitor.manifest_bundle_catalog_digest == store.manifest_bundle_catalog_digest &&
  monitor.manifest_bundle_resolution_digest ==
  store.manifest_bundle_resolution_digest
}

///|
fn runner_variant_from_label(label : String) -> RunnerVariant? {
  match label {
    "nominal" => Some(Nominal)
    "stale-command" => Some(StaleCommand)
    "out-of-order-status" => Some(OutOfOrderStatus)
    "injected-fault" => Some(InjectedFault)
    _ => None
  }
}

///|
fn runner_runtime_request(
  store : WorkbenchRunnerStore,
  sequence : Int,
  source_status : String,
  task_status : String,
  cycle_count : Int,
  error_message : String,
  diagnostic_code : String,
  diagnostic_message : String,
  diagnostic_severity : String,
  observed_at_ns? : String = "0",
) -> @runtime.WorkbenchRuntimeObservationRequest {
  let diagnostics : Array[@runtime.WorkbenchRuntimeDiagnosticInput] = []
  if diagnostic_code.length() > 0 {
    diagnostics.push(
      @runtime.WorkbenchRuntimeDiagnosticInput::make(
        id="runner-" +
          store.session_sequence.to_string() +
          "-" +
          diagnostic_code,
        severity=diagnostic_severity,
        code=diagnostic_code,
        task_id="fast-cycle",
        message=diagnostic_message,
        observed_at_ns~,
      ),
    )
  }
  @runtime.WorkbenchRuntimeObservationRequest::make(
    project_id=store.project_id,
    source_id=store.source_id,
    source_kind="simulation",
    source_session_id=store.source_session_id,
    source_status~,
    sequence~,
    observed_at_ns~,
    tasks=[
      @runtime.WorkbenchRuntimeTaskInput::make(
        task_id="fast-cycle",
        status=task_status,
        cycle_count~,
        error_message~,
      ),
    ],
    diagnostics~,
  )
}

///|
fn execution_observed_at_ns(execution : WorkbenchRunnerExecution) -> String {
  let mut observed = 0L
  for event in execution.report.trace.events() {
    let event_observed = event.observed_ns().unwrap_or(event.at().ns())
    if event_observed > observed {
      observed = event_observed
    }
  }
  observed.to_string()
}

///|
fn project_contract_trace_inputs(
  trace : @trace.RunTraceArtifact,
) -> Array[@contract_monitor.WorkbenchContractTraceEventInput] {
  let inputs : Array[@contract_monitor.WorkbenchContractTraceEventInput] = []
  let mut enable_projected = false
  for event in trace.events() {
    let payload_digest = trace.event_blob_int(event)
    let mut label = event.detail()
    let mut direction = event.direction().label()
    if event.direction() == @trace.FaultDirection ||
      event.detail() == "cia402.fault.detected" {
      label = "axis.lifecycle.fault"
      direction = "fault"
    } else if event.detail() == "cia402.controlword.write" &&
      payload_digest == Some(0x0006) &&
      !enable_projected {
      label = "axis.lifecycle.enable"
      direction = "tx"
      enable_projected = true
    } else if event.detail() == "cia402.statusword.read" {
      label = "axis.statusword.ack"
      direction = "rx"
    } else if event.detail() == "cia402.target_position.write" {
      label = "axis.target_position.command"
      direction = "tx"
    } else if event.detail() == "cia402.actual_position.read" {
      label = "axis.actual_position.signal"
      direction = "rx"
    }
    inputs.push({
      event_id: event.event_id().to_int(),
      parent_id: event.parent_id().map(id => id.to_int()),
      vtime_ns: event.at().ns().to_string(),
      clock_domain: event.at().domain().name(),
      raw_ns: event.observed_ns().unwrap_or(event.at().ns()).to_string(),
      node_id: event.source(),
      medium_id: event.medium(),
      channel_id: match event.channel_id() {
        Some(channel) => Some(channel.value())
        None => None
      },
      direction,
      payload_digest,
      rng_step: event.event_id().to_int(),
      seed: 0,
      backend: trace.header().backend_mode().label(),
      label,
    })
  }
  inputs
}

///|
fn append_runner_event(
  store : WorkbenchRunnerStore,
  kind~ : String,
  status~ : String,
  message~ : String,
  event? : @trace.RunEvent,
) -> Unit {
  store.stream_sequence += 1
  let entry : WorkbenchRunnerEvent = {
    schema: @shared.RuntimeRunnerStream.response_schema(),
    project_revision: store.project_revision,
    workbench_composition_generation: store.workbench_composition_generation,
    manifest_bundle_catalog_digest: store.manifest_bundle_catalog_digest,
    manifest_bundle_resolution_digest: store.manifest_bundle_resolution_digest,
    stream_sequence: store.stream_sequence,
    session_id: store.source_session_id,
    kind,
    status,
    message,
    event_id: match event {
      Some(event) => Some(event.event_id().to_int())
      None => None
    },
    label: match event {
      Some(event) => event.detail()
      None => ""
    },
    direction: match event {
      Some(event) => event.direction().label()
      None => ""
    },
    vtime_ns: match event {
      Some(event) => event.at().ns().to_string()
      None => "0"
    },
    raw_ns: match event {
      Some(event) => event.observed_ns().unwrap_or(event.at().ns()).to_string()
      None => "0"
    },
    actual_runner_executed: store.actual_runner_executed,
    scenario_conformance_status: store.scenario_conformance_status,
    project_contract_status: store.project_contract_status,
    project_protocol_status: store.project_protocol_status,
    protocol_mapping_id: store.protocol_mapping_id,
    protocol_manifest_id: store.protocol_manifest_id,
    protocol_manifest_provider_id: store.protocol_manifest_provider_id,
    protocol_manifest_digest: store.protocol_manifest_digest,
    protocol_manifest_bundle_asset_id: store.protocol_manifest_bundle_asset_id,
    protocol_manifest_source_package_id: store.protocol_manifest_source_package_id,
    protocol_manifest_source_symbol: store.protocol_manifest_source_symbol,
    protocol_adapter_binding_id: store.protocol_adapter_binding_id,
    protocol_provider_slot_id: store.protocol_provider_slot_id,
    protocol_application_id: store.protocol_application_id,
    protocol_asset_id: store.protocol_asset_id,
    protocol_trace_source_id: store.protocol_trace_source_id,
    runtime_sequence: store.runtime_sequence,
    monitor_sequence: store.monitor_sequence,
    protocol_monitor_sequence: store.protocol_monitor_sequence,
    project_protocol_violation_count: store.project_protocol_violation_count,
    protocol_mapping_gap_count: store.protocol_mapping_gap_count,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
  store.journal.push(entry)
  if store.journal.length() > RUNNER_JOURNAL_CAPACITY {
    let removed = store.journal.remove(0)
    if removed.session_id == store.source_session_id {
      store.dropped_event_count += 1
    }
  }
}

///|
fn current_session_events(
  store : WorkbenchRunnerStore,
) -> Array[WorkbenchRunnerEvent] {
  if store.source_session_id.length() == 0 {
    []
  } else {
    store.journal.filter(event => event.session_id == store.source_session_id)
  }
}

///|
fn runner_action_response(
  store : WorkbenchRunnerStore,
  status : String,
  http_status : Int,
  issues : Array[String],
) -> WorkbenchRunnerActionResponse {
  let resource = store.resource()
  {
    schema: @shared.RuntimeRunnerStart.response_schema(),
    status,
    http_status,
    issue_count: issues.length(),
    issues,
    resource,
    actual_runner_executed: resource.actual_runner_executed,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  }
}

///|
fn runner_status_is_active(status : String) -> Bool {
  status == "starting" || status == "running"
}

///|
fn runner_session_matches_active(
  store : WorkbenchRunnerStore,
  session : WorkbenchRunnerSession,
) -> Bool {
  runner_status_is_active(store.status) &&
  store.source_session_id == session.source_session_id &&
  store.session_sequence == session.session_sequence &&
  store.project_id == session.project_id &&
  store.project_revision == session.project_revision &&
  store.source_id == session.source_id
}

///|
fn mark_runner_failed(store : WorkbenchRunnerStore, message : String) -> Unit {
  store.status = "failed"
  store.scenario_failure_reason = message
  append_runner_event(store, kind="lifecycle", status="failed", message~)
}
