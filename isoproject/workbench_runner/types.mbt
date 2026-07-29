///|
/// Typed API and read-model resources for the E5C3B1 deterministic runner.

///|
pub(all) struct WorkbenchRunnerEvent {
  schema : String
  project_revision : Int
  stream_sequence : Int
  session_id : String
  kind : String
  status : String
  message : String
  event_id : Int?
  label : String
  direction : String
  vtime_ns : String
  raw_ns : String
  actual_runner_executed : Bool
  scenario_conformance_status : String
  project_contract_status : String
  project_protocol_status : String
  protocol_mapping_id : String
  protocol_manifest_id : String
  protocol_manifest_provider_id : String
  protocol_manifest_digest : String
  protocol_manifest_bundle_asset_id : String
  protocol_manifest_source_package_id : String
  protocol_manifest_source_symbol : String
  workbench_composition_generation : Int
  manifest_bundle_catalog_digest : String
  manifest_bundle_resolution_digest : String
  protocol_adapter_binding_id : String
  protocol_provider_slot_id : String
  protocol_application_id : String
  protocol_asset_id : String
  protocol_trace_source_id : String
  runtime_sequence : Int
  monitor_sequence : Int
  protocol_monitor_sequence : Int
  project_protocol_violation_count : Int
  protocol_mapping_gap_count : Int
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRunnerEvent::to_json_text(
  self : WorkbenchRunnerEvent,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRunnerEvent::passes_no_live_boundary(
  self : WorkbenchRunnerEvent,
) -> Bool {
  self.stream_sequence > 0 &&
  self.project_revision > 0 &&
  self.workbench_composition_generation > 0 &&
  self.manifest_bundle_catalog_digest.length() > 0 &&
  self.manifest_bundle_resolution_digest.length() > 0 &&
  self.session_id.length() > 0 &&
  self.protocol_monitor_sequence >= 0 &&
  self.project_protocol_violation_count >= 0 &&
  self.protocol_mapping_gap_count >= 0 &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  !self.live_evidence_claim &&
  (if self.protocol_monitor_sequence > 0 {
    valid_runner_protocol_status(self.project_protocol_status) &&
    self.protocol_mapping_id.length() > 0 &&
    self.protocol_manifest_id.length() > 0 &&
    self.protocol_manifest_provider_id.length() > 0 &&
    self.protocol_manifest_digest.length() > 0 &&
    self.protocol_manifest_bundle_asset_id.length() > 0 &&
    self.protocol_manifest_source_package_id.length() > 0 &&
    self.protocol_manifest_source_symbol.length() > 0 &&
    self.protocol_adapter_binding_id.length() > 0 &&
    self.protocol_provider_slot_id.length() > 0 &&
    self.protocol_application_id.length() > 0 &&
    self.protocol_asset_id.length() > 0 &&
    self.protocol_trace_source_id.length() > 0
  } else {
    self.project_protocol_status == "not-observed" &&
    self.project_protocol_violation_count == 0 &&
    self.protocol_mapping_gap_count == 0 &&
    self.protocol_mapping_id.is_empty() &&
    self.protocol_manifest_id.is_empty() &&
    self.protocol_manifest_provider_id.is_empty() &&
    self.protocol_manifest_digest.is_empty() &&
    self.protocol_manifest_bundle_asset_id.is_empty() &&
    self.protocol_manifest_source_package_id.is_empty() &&
    self.protocol_manifest_source_symbol.is_empty() &&
    self.protocol_adapter_binding_id.is_empty() &&
    self.protocol_provider_slot_id.is_empty() &&
    self.protocol_application_id.is_empty() &&
    self.protocol_asset_id.is_empty() &&
    self.protocol_trace_source_id.is_empty()
  })
}

///|
pub(all) struct WorkbenchRunnerResource {
  schema : String
  status : String
  project_id : String
  project_revision : Int
  compatible_project : Bool
  protocol_monitor_ready : Bool
  adapter : String
  source_id : String
  source_session_id : String
  session_sequence : Int
  seed : Int
  variant : String
  pace_ms : Int
  actual_runner_executed : Bool
  trace_event_count : Int
  scenario_conformance_status : String
  scenario_failure_source : String
  scenario_failure_event_id : Int?
  scenario_failure_reason : String
  project_contract_status : String
  project_contract_violation_count : Int
  project_protocol_status : String
  protocol_mapping_id : String
  protocol_manifest_id : String
  protocol_manifest_provider_id : String
  protocol_manifest_digest : String
  protocol_manifest_bundle_asset_id : String
  protocol_manifest_source_package_id : String
  protocol_manifest_source_symbol : String
  workbench_composition_generation : Int
  manifest_bundle_catalog_digest : String
  manifest_bundle_resolution_digest : String
  protocol_adapter_binding_id : String
  protocol_provider_slot_id : String
  protocol_application_id : String
  protocol_asset_id : String
  protocol_trace_source_id : String
  project_protocol_violation_count : Int
  protocol_mapping_gap_count : Int
  runtime_sequence : Int
  monitor_sequence : Int
  protocol_monitor_sequence : Int
  journal_capacity : Int
  retained_event_count : Int
  session_first_sequence : Int
  oldest_stream_sequence : Int
  newest_stream_sequence : Int
  dropped_event_count : Int
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRunnerResource::to_json_text(
  self : WorkbenchRunnerResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRunnerResource::is_terminal(
  self : WorkbenchRunnerResource,
) -> Bool {
  self.status == "idle" ||
  self.status == "completed" ||
  self.status == "failed" ||
  self.status == "stopped"
}

///|
pub fn WorkbenchRunnerResource::passes_no_live_boundary(
  self : WorkbenchRunnerResource,
) -> Bool {
  self.journal_capacity == runner_journal_capacity() &&
  self.project_revision > 0 &&
  self.workbench_composition_generation > 0 &&
  self.manifest_bundle_catalog_digest.length() > 0 &&
  self.manifest_bundle_resolution_digest.length() > 0 &&
  self.retained_event_count >= 0 &&
  self.retained_event_count <= self.journal_capacity &&
  self.dropped_event_count >= 0 &&
  self.project_protocol_violation_count >= 0 &&
  self.protocol_mapping_gap_count >= 0 &&
  self.protocol_monitor_sequence >= 0 &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  !self.live_evidence_claim &&
  (
    self.status == "idle" ||
    (
      self.source_id == "cia402-deterministic-runner" &&
      self.source_session_id.length() > 0 &&
      self.session_sequence > 0 &&
      self.session_first_sequence > 0 &&
      self.oldest_stream_sequence >= self.session_first_sequence &&
      self.newest_stream_sequence >= self.oldest_stream_sequence
    )
  ) &&
  (
    !self.actual_runner_executed ||
    (
      self.trace_event_count > 0 &&
      self.scenario_conformance_status != "not-evaluated"
    )
  ) &&
  (
    self.protocol_monitor_sequence == 0 ||
    (
      self.protocol_monitor_ready &&
      self.actual_runner_executed &&
      valid_runner_protocol_status(self.project_protocol_status) &&
      self.source_id == self.protocol_trace_source_id &&
      self.protocol_mapping_id.length() > 0 &&
      self.protocol_manifest_id.length() > 0 &&
      self.protocol_manifest_provider_id.length() > 0 &&
      self.protocol_manifest_digest.length() > 0 &&
      self.protocol_manifest_bundle_asset_id.length() > 0 &&
      self.protocol_manifest_source_package_id.length() > 0 &&
      self.protocol_manifest_source_symbol.length() > 0 &&
      self.protocol_adapter_binding_id.length() > 0 &&
      self.protocol_provider_slot_id.length() > 0 &&
      self.protocol_application_id.length() > 0 &&
      self.protocol_asset_id.length() > 0 &&
      self.protocol_trace_source_id.length() > 0
    )
  ) &&
  (if self.protocol_monitor_sequence == 0 {
    self.project_protocol_status == "not-observed" &&
    self.project_protocol_violation_count == 0 &&
    self.protocol_mapping_gap_count == 0 &&
    self.protocol_mapping_id.is_empty() &&
    self.protocol_manifest_id.is_empty() &&
    self.protocol_manifest_provider_id.is_empty() &&
    self.protocol_manifest_digest.is_empty() &&
    self.protocol_manifest_bundle_asset_id.is_empty() &&
    self.protocol_manifest_source_package_id.is_empty() &&
    self.protocol_manifest_source_symbol.is_empty() &&
    self.protocol_adapter_binding_id.is_empty() &&
    self.protocol_provider_slot_id.is_empty() &&
    self.protocol_application_id.is_empty() &&
    self.protocol_asset_id.is_empty() &&
    self.protocol_trace_source_id.is_empty()
  } else {
    true
  })
}

///|
fn valid_runner_protocol_status(value : String) -> Bool {
  value == "pass" || value == "fail" || value == "mapping-error"
}

///|
pub(all) struct WorkbenchRunnerEventPage {
  schema : String
  project_revision : Int
  session_id : String
  requested_after_sequence : Int
  next_sequence : Int
  gap_count : Int
  terminal : Bool
  event_count : Int
  events : Array[WorkbenchRunnerEvent]
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRunnerEventPage::to_json_text(
  self : WorkbenchRunnerEventPage,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRunnerEventPage::passes_no_live_boundary(
  self : WorkbenchRunnerEventPage,
) -> Bool {
  self.requested_after_sequence >= 0 &&
  self.project_revision > 0 &&
  self.next_sequence >= self.requested_after_sequence &&
  self.gap_count >= 0 &&
  self.event_count == self.events.length() &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  !self.live_evidence_claim &&
  self.events.all(event => {
    event.project_revision == self.project_revision &&
    event.passes_no_live_boundary()
  })
}

///|
pub(all) struct WorkbenchRunnerGap {
  schema : String
  project_revision : Int
  session_id : String
  requested_after_sequence : Int
  next_available_sequence : Int
  gap_count : Int
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRunnerEventPage::gap_frame(
  self : WorkbenchRunnerEventPage,
) -> WorkbenchRunnerGap? {
  if self.gap_count == 0 {
    return None
  }
  let next_available_sequence = if self.events.is_empty() {
    self.next_sequence + 1
  } else {
    self.events[0].stream_sequence
  }
  Some({
    schema: @shared.RuntimeRunnerStream.response_schema(index=1),
    project_revision: self.project_revision,
    session_id: self.session_id,
    requested_after_sequence: self.requested_after_sequence,
    next_available_sequence,
    gap_count: self.gap_count,
    runtime_observation_verified: false,
    trace_source_verified: false,
    live_evidence_claim: false,
  })
}

///|
pub fn WorkbenchRunnerGap::to_json_text(self : WorkbenchRunnerGap) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRunnerGap::passes_no_live_boundary(
  self : WorkbenchRunnerGap,
) -> Bool {
  self.session_id.length() > 0 &&
  self.project_revision > 0 &&
  self.requested_after_sequence >= 0 &&
  self.next_available_sequence > self.requested_after_sequence &&
  self.gap_count > 0 &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  !self.live_evidence_claim
}

///|
pub(all) struct WorkbenchRunnerActionResponse {
  schema : String
  status : String
  http_status : Int
  issue_count : Int
  issues : Array[String]
  resource : WorkbenchRunnerResource
  actual_runner_executed : Bool
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRunnerActionResponse::to_json_text(
  self : WorkbenchRunnerActionResponse,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRunnerActionResponse::passes_no_live_boundary(
  self : WorkbenchRunnerActionResponse,
) -> Bool {
  self.issue_count == self.issues.length() &&
  self.actual_runner_executed == self.resource.actual_runner_executed &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  !self.live_evidence_claim &&
  self.resource.passes_no_live_boundary()
}
