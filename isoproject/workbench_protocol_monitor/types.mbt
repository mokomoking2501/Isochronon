///|
/// Typed runtime Protocol Contract monitor resources for E13.

///|
pub(all) struct WorkbenchProtocolMappingRuleResource {
  id : String
  source_label : String
  source_direction : String
  source_payload_digest : Int?
  classification : String
  global_step_index : Int
  protocol_label : String
  object_id : String
  from_role : String
  from_device_id : String
  to_role : String
  to_device_id : String
  terminal_label : String
  reason : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolSourceEventResource {
  source_index : Int
  event_id : Int
  source_label : String
  source_direction : String
  source_payload_digest : Int?
  classification : String
  mapping_rule_id : String
  global_step_index : Int
  protocol_label : String
  object_id : String
  projected_observation_count : Int
  reason : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolRoleMonitorResource {
  application_id : String
  asset_id : String
  protocol_id : String
  role : String
  device_id : String
  trace_node_id : String
  expected_step_count : Int
  matched_step_count : Int
  observation_count : Int
  terminal_observation_count : Int
  violation_count : Int
  status : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolViolationResource {
  application_id : String
  asset_id : String
  protocol_id : String
  role : String
  device_id : String
  event_id : Int?
  expected_label : String
  observed_label : String
  reason : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolSessionEpochResource {
  mapping_id : String
  application_id : String
  asset_id : String
  protocol_id : String
  source_adapter_id : String
  status : String
  source_session_id : String
  runtime_sequence : Int
  monitor_sequence : Int
  source_event_count : Int
  covered_global_edge_count : Int
  missing_global_edge_count : Int
  duplicate_global_edge_count : Int
  terminal_source_event_count : Int
  mapping_gap_count : Int
  monitor_count : Int
  passing_monitor_count : Int
  failing_monitor_count : Int
  violation_count : Int
  evaluation_performed : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolMonitorResource {
  schema : String
  status : String
  project_id : String
  project_revision : Int
  catalog_status : String
  project_session_count : Int
  catalog_mapping_count : Int
  ready_mapping_count : Int
  invalid_mapping_count : Int
  catalog_mapping_rule_count : Int
  catalog_issue_count : Int
  mapping_id : String
  application_id : String
  asset_id : String
  protocol_id : String
  source_adapter_id : String
  source_id : String
  source_session_id : String
  runtime_sequence : Int
  monitor_sequence : Int
  static_plan_ready : Bool
  session_count : Int
  expected_global_edge_count : Int
  projection_count : Int
  ready_projection_count : Int
  mapping_rule_count : Int
  source_event_count : Int
  classified_source_event_count : Int
  exchange_source_event_count : Int
  covered_global_edge_count : Int
  missing_global_edge_count : Int
  duplicate_global_edge_count : Int
  terminal_source_event_count : Int
  ignored_source_event_count : Int
  recovery_source_event_count : Int
  mapping_gap_count : Int
  exchange_projected_observation_count : Int
  terminal_projected_observation_count : Int
  monitor_count : Int
  passing_monitor_count : Int
  failing_monitor_count : Int
  violation_count : Int
  terminal_epoch_policy : String
  evaluation_performed : Bool
  runner_reported : Bool
  protocol_executed : Bool
  trace_source_verified : Bool
  provider_runtime_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  mapping_rules : Array[WorkbenchProtocolMappingRuleResource]
  mapping_plans : Array[WorkbenchProtocolMappingPlanResource]
  catalog_issues : Array[WorkbenchProtocolMappingCatalogIssue]
  session_epochs : Array[WorkbenchProtocolSessionEpochResource]
  source_events : Array[WorkbenchProtocolSourceEventResource]
  role_monitors : Array[WorkbenchProtocolRoleMonitorResource]
  violations : Array[WorkbenchProtocolViolationResource]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProtocolMonitorResource::to_json_text(
  self : WorkbenchProtocolMonitorResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchProtocolMonitorResource::passes_no_live_boundary(
  self : WorkbenchProtocolMonitorResource,
) -> Bool {
  let gap_events = self.source_events.filter(event => {
    event.classification == "unmapped" || event.classification == "ambiguous"
  })
  let exchange_events = self.source_events.filter(event => {
    event.classification == "exchange"
  })
  let terminal_events = self.source_events.filter(event => {
    event.classification == "terminal"
  })
  let ignored_events = self.source_events.filter(event => {
    event.classification.has_prefix("ignored-")
  })
  self.schema == @shared.RuntimeProtocols.response_schema() &&
  self.project_id.length() > 0 &&
  self.project_revision > 0 &&
  (self.catalog_status == "valid" || self.catalog_status == "invalid") &&
  self.project_session_count >= 0 &&
  self.catalog_mapping_count == self.mapping_plans.length() &&
  (if self.catalog_status == "valid" {
    self.catalog_mapping_count == self.session_epochs.length()
  } else {
    self.session_epochs.is_empty()
  }) &&
  self.ready_mapping_count ==
  self.mapping_plans.filter(plan => plan.status == "ready").length() &&
  self.invalid_mapping_count ==
  self.catalog_mapping_count - self.ready_mapping_count &&
  self.catalog_mapping_rule_count ==
  self.mapping_plans.fold(init=0, (sum, plan) => sum + plan.mapping_rule_count) &&
  self.catalog_issue_count == self.catalog_issues.length() &&
  self.mapping_plans.all(plan => protocol_mapping_plan_valid(plan)) &&
  self.catalog_issues.all(issue => protocol_mapping_catalog_issue_valid(issue)) &&
  protocol_session_epochs_valid(self.session_epochs) &&
  protocol_monitor_catalog_state_valid(self) &&
  self.session_count >= 0 &&
  self.expected_global_edge_count >= 0 &&
  self.projection_count >= 0 &&
  self.ready_projection_count >= 0 &&
  self.ready_projection_count <= self.projection_count &&
  self.mapping_rule_count == self.mapping_rules.length() &&
  self.source_event_count == self.source_events.length() &&
  self.classified_source_event_count ==
  self.source_event_count - self.mapping_gap_count &&
  self.exchange_source_event_count == exchange_events.length() &&
  self.terminal_source_event_count == terminal_events.length() &&
  self.ignored_source_event_count == ignored_events.length() &&
  self.recovery_source_event_count ==
  self.source_events
  .filter(event => event.classification == "ignored-recovery")
  .length() &&
  self.mapping_gap_count == gap_events.length() &&
  self.covered_global_edge_count >= 0 &&
  self.covered_global_edge_count <= self.expected_global_edge_count &&
  self.missing_global_edge_count ==
  self.expected_global_edge_count - self.covered_global_edge_count &&
  self.duplicate_global_edge_count >= 0 &&
  self.exchange_projected_observation_count ==
  self.exchange_source_event_count * 2 &&
  self.terminal_projected_observation_count ==
  self.terminal_source_event_count * self.monitor_count &&
  self.monitor_count == self.role_monitors.length() &&
  self.monitor_count == self.projection_count &&
  self.passing_monitor_count ==
  self.role_monitors.filter(monitor => monitor.status == "pass").length() &&
  self.failing_monitor_count ==
  self.role_monitors.filter(monitor => monitor.status == "fail").length() &&
  self.violation_count == self.violations.length() &&
  self.violation_count ==
  self.role_monitors.fold(init=0, (sum, monitor) => {
    sum + monitor.violation_count
  }) &&
  (!self.static_plan_ready || mapping_rules_valid(self.mapping_rules)) &&
  source_events_valid(self.source_events) &&
  role_monitors_valid(self.role_monitors) &&
  self.evaluation_performed == self.runner_reported &&
  self.evaluation_performed == self.protocol_executed &&
  !self.trace_source_verified &&
  !self.provider_runtime_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim &&
  (if self.evaluation_performed {
    self.static_plan_ready &&
    self.catalog_status == "valid" &&
    self.mapping_id.length() > 0 &&
    self.application_id.length() > 0 &&
    self.asset_id.length() > 0 &&
    self.protocol_id.length() > 0 &&
    self.source_adapter_id.length() > 0 &&
    self.source_id == self.source_adapter_id &&
    self.source_session_id.length() > 0 &&
    self.runtime_sequence > 0 &&
    self.monitor_sequence > 0 &&
    (
      self.status == "pass" ||
      self.status == "fail" ||
      self.status == "mapping-error"
    )
  } else {
    self.status ==
    (if self.static_plan_ready { "not-observed" } else { "not-ready" }) &&
    self.source_id.is_empty() &&
    self.source_session_id.is_empty() &&
    self.runtime_sequence == 0 &&
    self.monitor_sequence == 0 &&
    self.source_event_count == 0 &&
    self.covered_global_edge_count == 0 &&
    self.duplicate_global_edge_count == 0 &&
    self.exchange_projected_observation_count == 0 &&
    self.terminal_projected_observation_count == 0 &&
    self.violation_count == 0
  }) &&
  selected_mapping_resource_valid(self)
}

///|
fn selected_mapping_resource_valid(
  resource : WorkbenchProtocolMonitorResource,
) -> Bool {
  if resource.catalog_status == "invalid" {
    !resource.static_plan_ready &&
    resource.mapping_id.is_empty() &&
    resource.mapping_rules.is_empty() &&
    resource.role_monitors.is_empty() &&
    resource.session_epochs.is_empty() &&
    resource.terminal_epoch_policy.is_empty()
  } else if resource.mapping_plans.is_empty() {
    !resource.static_plan_ready &&
    resource.mapping_id.is_empty() &&
    resource.mapping_rules.is_empty() &&
    resource.role_monitors.is_empty() &&
    resource.terminal_epoch_policy.is_empty()
  } else {
    let matches = resource.mapping_plans.filter(plan => {
      plan.id == resource.mapping_id
    })
    matches.length() == 1 &&
    matches[0].application_id == resource.application_id &&
    matches[0].asset_id == resource.asset_id &&
    matches[0].protocol_id == resource.protocol_id &&
    matches[0].source_adapter_id == resource.source_adapter_id &&
    matches[0].terminal_epoch_policy == resource.terminal_epoch_policy &&
    matches[0].mapping_rule_count == resource.mapping_rule_count &&
    matches[0].rules == resource.mapping_rules &&
    resource.session_epochs.any(epoch => {
      epoch.mapping_id == resource.mapping_id &&
      epoch.status == resource.status &&
      epoch.source_session_id == resource.source_session_id &&
      epoch.runtime_sequence == resource.runtime_sequence &&
      epoch.monitor_sequence == resource.monitor_sequence &&
      epoch.violation_count == resource.violation_count &&
      epoch.evaluation_performed == resource.evaluation_performed
    })
  }
}

///|
fn protocol_monitor_catalog_state_valid(
  resource : WorkbenchProtocolMonitorResource,
) -> Bool {
  if resource.catalog_status == "valid" {
    resource.catalog_issue_count == 0 &&
    resource.catalog_mapping_count == resource.project_session_count &&
    resource.ready_mapping_count == resource.catalog_mapping_count &&
    resource.invalid_mapping_count == 0 &&
    protocol_mapping_plans_unique(resource.mapping_plans) &&
    resource.mapping_plans.all(plan => plan.status == "ready") &&
    resource.session_epochs.length() == resource.mapping_plans.length() &&
    protocol_epochs_match_plans(resource.session_epochs, resource.mapping_plans)
  } else {
    resource.catalog_issue_count > 0 && resource.session_epochs.is_empty()
  }
}

///|
fn protocol_epochs_match_plans(
  epochs : ArrayView[WorkbenchProtocolSessionEpochResource],
  plans : ArrayView[WorkbenchProtocolMappingPlanResource],
) -> Bool {
  if epochs.length() != plans.length() {
    return false
  }
  for index, epoch in epochs {
    let plan = plans[index]
    if epoch.mapping_id != plan.id ||
      epoch.application_id != plan.application_id ||
      epoch.asset_id != plan.asset_id ||
      epoch.protocol_id != plan.protocol_id ||
      epoch.source_adapter_id != plan.source_adapter_id ||
      epoch.covered_global_edge_count + epoch.missing_global_edge_count !=
      plan.expected_global_edge_count ||
      epoch.monitor_count != plan.projection_count ||
      (if epoch.evaluation_performed {
        !epoch.source_session_id.has_prefix(plan.source_session_prefix) ||
        epoch.source_session_id.length() <= plan.source_session_prefix.length() ||
        epoch.passing_monitor_count + epoch.failing_monitor_count !=
        epoch.monitor_count
      } else {
        epoch.status != "not-observed" ||
        epoch.covered_global_edge_count != 0 ||
        epoch.missing_global_edge_count != plan.expected_global_edge_count ||
        epoch.duplicate_global_edge_count != 0 ||
        epoch.terminal_source_event_count != 0 ||
        epoch.mapping_gap_count != 0 ||
        epoch.passing_monitor_count != 0 ||
        epoch.failing_monitor_count != 0 ||
        epoch.violation_count != 0
      }) {
      return false
    }
  }
  true
}

///|
fn protocol_session_epochs_valid(
  epochs : ArrayView[WorkbenchProtocolSessionEpochResource],
) -> Bool {
  let ids : Array[String] = []
  for epoch in epochs {
    if epoch.mapping_id.is_empty() ||
      ids.contains(epoch.mapping_id) ||
      epoch.runtime_sequence < 0 ||
      epoch.monitor_sequence < 0 ||
      epoch.source_event_count < 0 ||
      epoch.covered_global_edge_count < 0 ||
      epoch.missing_global_edge_count < 0 ||
      epoch.duplicate_global_edge_count < 0 ||
      epoch.terminal_source_event_count < 0 ||
      epoch.mapping_gap_count < 0 ||
      epoch.monitor_count < 0 ||
      epoch.passing_monitor_count < 0 ||
      epoch.failing_monitor_count < 0 ||
      epoch.passing_monitor_count + epoch.failing_monitor_count >
      epoch.monitor_count ||
      epoch.violation_count < 0 {
      return false
    }
    if epoch.evaluation_performed {
      if epoch.application_id.is_empty() ||
        epoch.asset_id.is_empty() ||
        epoch.protocol_id.is_empty() ||
        epoch.source_adapter_id.is_empty() ||
        epoch.source_session_id.is_empty() ||
        epoch.runtime_sequence <= 0 ||
        epoch.monitor_sequence <= 0 ||
        !(epoch.status == "pass" ||
        epoch.status == "fail" ||
        epoch.status == "mapping-error") {
        return false
      }
    } else if !epoch.source_session_id.is_empty() ||
      epoch.runtime_sequence != 0 ||
      epoch.monitor_sequence != 0 ||
      !(epoch.status == "not-observed" || epoch.status == "not-ready") {
      return false
    }
    ids.push(epoch.mapping_id)
  }
  true
}

///|
pub(all) struct WorkbenchProtocolMonitorApplyResult {
  status : String
  applied : Bool
  issues : Array[String]
  resource : WorkbenchProtocolMonitorResource
} derive(Eq, Debug)

///|
fn mapping_rules_valid(
  rules : ArrayView[WorkbenchProtocolMappingRuleResource],
) -> Bool {
  let ids : Array[String] = []
  let selectors : Array[String] = []
  for rule in rules {
    if rule.id.length() == 0 ||
      ids.contains(rule.id) ||
      selectors.contains(selector_key(rule)) ||
      rule.source_label.length() == 0 ||
      rule.source_direction.length() == 0 ||
      !valid_mapping_classification(rule.classification) {
      return false
    }
    if rule.classification == "exchange" {
      if rule.global_step_index < 0 ||
        rule.protocol_label.length() == 0 ||
        rule.object_id.length() == 0 ||
        rule.from_role.length() == 0 ||
        rule.from_device_id.length() == 0 ||
        rule.to_role.length() == 0 ||
        rule.to_device_id.length() == 0 ||
        !rule.terminal_label.is_empty() {
        return false
      }
    } else if rule.classification == "terminal" {
      if rule.global_step_index != -1 ||
        rule.terminal_label.length() == 0 ||
        !rule.protocol_label.is_empty() ||
        !rule.object_id.is_empty() ||
        !mapping_rule_endpoint_fields_empty(rule) {
        return false
      }
    } else if rule.global_step_index != -1 ||
      !rule.protocol_label.is_empty() ||
      !rule.object_id.is_empty() ||
      !rule.terminal_label.is_empty() ||
      !mapping_rule_endpoint_fields_empty(rule) {
      return false
    }
    ids.push(rule.id)
    selectors.push(selector_key(rule))
  }
  true
}

///|
fn mapping_rule_endpoint_fields_empty(
  rule : WorkbenchProtocolMappingRuleResource,
) -> Bool {
  rule.from_role.is_empty() &&
  rule.from_device_id.is_empty() &&
  rule.to_role.is_empty() &&
  rule.to_device_id.is_empty()
}

///|
fn source_events_valid(
  events : ArrayView[WorkbenchProtocolSourceEventResource],
) -> Bool {
  let ids : Array[Int] = []
  for index, event in events {
    if event.source_index != index ||
      event.event_id <= 0 ||
      ids.contains(event.event_id) ||
      event.source_label.length() == 0 ||
      event.source_direction.length() == 0 ||
      !valid_source_classification(event.classification) ||
      event.projected_observation_count < 0 {
      return false
    }
    if event.classification == "exchange" {
      if event.global_step_index < 0 ||
        event.protocol_label.length() == 0 ||
        event.object_id.length() == 0 ||
        event.projected_observation_count != 2 {
        return false
      }
    } else if event.classification == "terminal" {
      if event.global_step_index != -1 ||
        event.protocol_label.length() == 0 ||
        event.projected_observation_count <= 0 {
        return false
      }
    } else if event.projected_observation_count != 0 {
      return false
    }
    ids.push(event.event_id)
  }
  true
}

///|
fn role_monitors_valid(
  monitors : ArrayView[WorkbenchProtocolRoleMonitorResource],
) -> Bool {
  monitors.all(monitor => {
    monitor.application_id.length() > 0 &&
    monitor.asset_id.length() > 0 &&
    monitor.protocol_id.length() > 0 &&
    monitor.role.length() > 0 &&
    (
      (
        monitor.device_id.length() > 0 &&
        monitor.trace_node_id == monitor.device_id
      ) ||
      (
        monitor.status == "not-ready" &&
        monitor.device_id.is_empty() &&
        monitor.trace_node_id.is_empty()
      )
    ) &&
    monitor.expected_step_count > 0 &&
    monitor.matched_step_count >= 0 &&
    monitor.matched_step_count <= monitor.expected_step_count &&
    monitor.observation_count >= 0 &&
    monitor.terminal_observation_count >= 0 &&
    monitor.violation_count >= 0 &&
    (
      monitor.status == "not-observed" ||
      monitor.status == "not-ready" ||
      monitor.status == "pass" ||
      monitor.status == "fail"
    )
  })
}

///|
fn valid_mapping_classification(value : String) -> Bool {
  value == "exchange" ||
  value == "terminal" ||
  value == "ignored-configuration" ||
  value == "ignored-recovery" ||
  value == "ignored-fault-metadata"
}

///|
fn valid_source_classification(value : String) -> Bool {
  valid_mapping_classification(value) ||
  value == "unmapped" ||
  value == "ambiguous"
}
