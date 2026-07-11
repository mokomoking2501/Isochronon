///|
/// Typed request and read-model contracts for E5C4 object monitoring.

///|
pub(all) struct WorkbenchContractTraceEventInput {
  event_id : Int
  parent_id : Int?
  vtime_ns : String
  clock_domain : String
  raw_ns : String
  node_id : String
  medium_id : String
  channel_id : Int?
  direction : String
  payload_digest : Int?
  rng_step : Int
  seed : Int
  backend : String
  label : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchContractTraceEventInput::make(
  event_id~ : Int,
  parent_id? : Int,
  vtime_ns~ : String,
  clock_domain? : String = "sim",
  raw_ns~ : String,
  node_id~ : String,
  medium_id? : String = "trace",
  channel_id? : Int,
  direction~ : String,
  payload_digest? : Int,
  rng_step? : Int = 0,
  seed? : Int = 0,
  backend? : String = "sim-native",
  label~ : String,
) -> WorkbenchContractTraceEventInput {
  {
    event_id,
    parent_id,
    vtime_ns,
    clock_domain,
    raw_ns,
    node_id,
    medium_id,
    channel_id,
    direction,
    payload_digest,
    rng_step,
    seed,
    backend,
    label,
  }
}

///|
pub(all) struct WorkbenchContractTimeoutActionInput {
  object_id : String
  trigger_event_id : Int
  action : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchContractTimeoutActionInput::make(
  object_id~ : String,
  trigger_event_id~ : Int,
  action~ : String,
) -> WorkbenchContractTimeoutActionInput {
  { object_id, trigger_event_id, action }
}

///|
pub(all) struct WorkbenchContractTraceRequest {
  project_id : String
  asset_id : String
  source_id : String
  source_session_id : String
  runtime_sequence : Int
  monitor_sequence : Int
  observed_at_ns : String
  events : Array[WorkbenchContractTraceEventInput]
  timeout_actions : Array[WorkbenchContractTimeoutActionInput]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchContractTraceRequest::make(
  project_id~ : String,
  asset_id~ : String,
  source_id~ : String,
  source_session_id~ : String,
  runtime_sequence~ : Int,
  monitor_sequence~ : Int,
  observed_at_ns~ : String,
  events~ : Array[WorkbenchContractTraceEventInput],
  timeout_actions? : Array[WorkbenchContractTimeoutActionInput] = [],
) -> WorkbenchContractTraceRequest {
  {
    project_id,
    asset_id,
    source_id,
    source_session_id,
    runtime_sequence,
    monitor_sequence,
    observed_at_ns,
    events,
    timeout_actions,
  }
}

///|
pub fn WorkbenchContractTraceRequest::to_json_text(
  self : WorkbenchContractTraceRequest,
) -> String {
  self.to_json().stringify()
}

///|
pub(all) struct WorkbenchContractBindingResource {
  binding_id : String
  kind : String
  medium_id : String
  label : String
  direction : String
  index : String?
  subindex : String?
  channel : String
  key : String
  authority : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchObjectContractResource {
  id : String
  kind : String
  schema : String
  period_ns : String?
  max_age_ns : String?
  deadline_ns : String?
  valid_for_ns : String?
  authority : String
  min_payload_digest : Int?
  max_payload_digest : Int?
  timeout_action : String
  binding_count : Int
  matched_event_count : Int
  violation_count : Int
  timeout_action_issue_count : Int
  status : String
  bindings : Array[WorkbenchContractBindingResource]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchContractViolationResource {
  kind : String
  object_id : String
  event_id : Int?
  reason : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchContractTimeoutActionResource {
  object_id : String
  trigger_event_id : Int
  expected_action : String
  observed_action : String
  observation_count : Int
  status : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchContractMonitorResource {
  schema : String
  status : String
  project_id : String
  asset_id : String
  source_id : String
  source_session_id : String
  runtime_sequence : Int
  monitor_sequence : Int
  observed_at_ns : String
  object_count : Int
  monitorable_object_count : Int
  covered_object_count : Int
  uncovered_object_count : Int
  binding_count : Int
  trace_event_count : Int
  matched_trace_event_count : Int
  unmatched_trace_event_count : Int
  checked_event_count : Int
  violation_count : Int
  timeout_action_observation_count : Int
  timeout_action_evaluation_count : Int
  timeout_action_matched_count : Int
  timeout_action_missing_count : Int
  timeout_action_mismatch_count : Int
  timeout_action_duplicate_count : Int
  timeout_action_orphan_count : Int
  runner_reported : Bool
  evaluation_performed : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
  objects : Array[WorkbenchObjectContractResource]
  violations : Array[WorkbenchContractViolationResource]
  timeout_actions : Array[WorkbenchContractTimeoutActionResource]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchContractMonitorResource::to_json_text(
  self : WorkbenchContractMonitorResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchContractMonitorResource::passes_no_live_boundary(
  self : WorkbenchContractMonitorResource,
) -> Bool {
  self.object_count == self.objects.length() &&
  self.monitorable_object_count ==
  self.covered_object_count + self.uncovered_object_count &&
  self.trace_event_count ==
  self.matched_trace_event_count + self.unmatched_trace_event_count &&
  self.violation_count == self.violations.length() &&
  self.timeout_action_evaluation_count == self.timeout_actions.length() &&
  self.timeout_action_evaluation_count ==
  self.timeout_action_matched_count +
  self.timeout_action_missing_count +
  self.timeout_action_mismatch_count +
  self.timeout_action_duplicate_count +
  self.timeout_action_orphan_count &&
  self.runner_reported == self.evaluation_performed &&
  !self.trace_source_verified &&
  !self.live_evidence_claim &&
  (
    self.status != "pass" ||
    (
      self.evaluation_performed &&
      self.trace_event_count > 0 &&
      self.monitorable_object_count > 0 &&
      self.covered_object_count == self.monitorable_object_count &&
      self.violation_count == 0 &&
      self.timeout_action_missing_count == 0 &&
      self.timeout_action_mismatch_count == 0 &&
      self.timeout_action_duplicate_count == 0 &&
      self.timeout_action_orphan_count == 0
    )
  )
}

///|
pub(all) struct WorkbenchContractMonitorIngestResponse {
  schema : String
  status : String
  http_status : Int
  current_monitor_sequence : Int
  applied_monitor_sequence : Int
  issue_count : Int
  issues : Array[String]
  runner_reported : Bool
  evaluation_performed : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchContractMonitorIngestResponse::to_json_text(
  self : WorkbenchContractMonitorIngestResponse,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchContractMonitorIngestResponse::passes_no_live_boundary(
  self : WorkbenchContractMonitorIngestResponse,
) -> Bool {
  self.issue_count == self.issues.length() &&
  self.runner_reported == (self.status == "accepted") &&
  self.evaluation_performed == (self.status == "accepted") &&
  !self.trace_source_verified &&
  !self.live_evidence_claim
}
