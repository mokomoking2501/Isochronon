///|
/// Declarative runtime mapping catalog and compiled plan resources for E14.

///|
pub(all) struct WorkbenchProtocolMappingDefinition {
  id : String
  application_id : String
  asset_id : String
  protocol_id : String
  trace_source_id : String
  source_session_namespace : String
  terminal_epoch_policy : String
  rules : Array[WorkbenchProtocolMappingRuleResource]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProtocolMappingDefinition::copy(
  self : WorkbenchProtocolMappingDefinition,
) -> WorkbenchProtocolMappingDefinition {
  { ..self, rules: self.rules.copy() }
}

///|
pub struct WorkbenchProtocolMappingCatalog {
  priv definitions : Array[WorkbenchProtocolMappingDefinition]
}

///|
pub fn WorkbenchProtocolMappingCatalog::new() -> WorkbenchProtocolMappingCatalog {
  { definitions: [] }
}

///|
pub fn WorkbenchProtocolMappingCatalog::with_mapping(
  self : WorkbenchProtocolMappingCatalog,
  mapping : WorkbenchProtocolMappingDefinition,
) -> WorkbenchProtocolMappingCatalog {
  let definitions = self.definitions.map(definition => definition.copy())
  definitions.push(mapping.copy())
  { definitions, }
}

///|
pub fn WorkbenchProtocolMappingCatalog::entries(
  self : WorkbenchProtocolMappingCatalog,
) -> Array[WorkbenchProtocolMappingDefinition] {
  self.definitions.map(definition => definition.copy())
}

///|
pub(all) struct WorkbenchProtocolMappingCatalogIssue {
  severity : String
  code : String
  mapping_id : String
  target_kind : String
  target_id : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolMappingPlanResource {
  id : String
  manifest_id : String
  manifest_provider_id : String
  manifest_digest : String
  manifest_bundle_asset_id : String
  manifest_source_package_id : String
  manifest_source_symbol : String
  workbench_composition_generation : Int
  manifest_bundle_catalog_digest : String
  manifest_bundle_resolution_digest : String
  project_binding_id : String
  provider_slot_id : String
  application_id : String
  asset_id : String
  protocol_id : String
  trace_source_id : String
  source_session_prefix : String
  terminal_epoch_policy : String
  status : String
  expected_global_edge_count : Int
  covered_global_edge_count : Int
  projection_count : Int
  mapping_rule_count : Int
  issue_count : Int
  rules : Array[WorkbenchProtocolMappingRuleResource]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProtocolMappingPlanResource::copy(
  self : WorkbenchProtocolMappingPlanResource,
) -> WorkbenchProtocolMappingPlanResource {
  { ..self, rules: self.rules.copy() }
}

///|
pub(all) struct WorkbenchProtocolMappingCatalogAssessment {
  schema : String
  status : String
  project_id : String
  project_revision : Int
  project_session_count : Int
  mapped_session_count : Int
  unmapped_session_count : Int
  mapping_count : Int
  ready_mapping_count : Int
  invalid_mapping_count : Int
  mapping_rule_count : Int
  issue_count : Int
  declaration_checked : Bool
  provider_runtime_verified : Bool
  trace_source_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  plans : Array[WorkbenchProtocolMappingPlanResource]
  issues : Array[WorkbenchProtocolMappingCatalogIssue]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProtocolMappingCatalogAssessment::copy(
  self : WorkbenchProtocolMappingCatalogAssessment,
) -> WorkbenchProtocolMappingCatalogAssessment {
  {
    ..self,
    plans: self.plans.map(plan => plan.copy()),
    issues: self.issues.copy(),
  }
}

///|
pub fn WorkbenchProtocolMappingCatalogAssessment::passes_no_live_boundary(
  self : WorkbenchProtocolMappingCatalogAssessment,
) -> Bool {
  let expected_status = if self.issue_count == 0 { "valid" } else { "invalid" }
  self.schema == "isoproject.workbench.protocol-mapping-catalog.v1" &&
  self.status == expected_status &&
  self.project_id.length() > 0 &&
  self.project_revision > 0 &&
  self.project_session_count >= 0 &&
  self.mapped_session_count >= 0 &&
  self.mapped_session_count <= self.project_session_count &&
  self.unmapped_session_count ==
  self.project_session_count - self.mapped_session_count &&
  self.mapping_count == self.plans.length() &&
  self.ready_mapping_count ==
  self.plans.filter(plan => plan.status == "ready").length() &&
  self.invalid_mapping_count == self.mapping_count - self.ready_mapping_count &&
  self.mapping_rule_count ==
  self.plans.fold(init=0, (sum, plan) => sum + plan.mapping_rule_count) &&
  self.issue_count == self.issues.length() &&
  self.plans.all(plan => protocol_mapping_plan_valid(plan)) &&
  self.issues.all(issue => protocol_mapping_catalog_issue_valid(issue)) &&
  protocol_mapping_plans_sorted(self.plans) &&
  protocol_mapping_catalog_issues_sorted(self.issues) &&
  self.declaration_checked &&
  !self.provider_runtime_verified &&
  !self.trace_source_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim &&
  (if self.status == "valid" {
    self.mapping_count == self.project_session_count &&
    self.ready_mapping_count == self.mapping_count &&
    self.mapped_session_count == self.project_session_count &&
    protocol_mapping_plans_unique(self.plans)
  } else {
    true
  })
}

///|
fn protocol_mapping_plan_valid(
  plan : WorkbenchProtocolMappingPlanResource,
) -> Bool {
  plan.id.length() > 0 &&
  plan.expected_global_edge_count >= 0 &&
  plan.covered_global_edge_count >= 0 &&
  plan.covered_global_edge_count <= plan.expected_global_edge_count &&
  plan.projection_count >= 0 &&
  plan.mapping_rule_count == plan.rules.length() &&
  plan.issue_count >= 0 &&
  (
    (
      plan.manifest_id.is_empty() &&
      plan.manifest_provider_id.is_empty() &&
      plan.manifest_digest.is_empty() &&
      plan.manifest_bundle_asset_id.is_empty() &&
      plan.manifest_source_package_id.is_empty() &&
      plan.manifest_source_symbol.is_empty() &&
      plan.workbench_composition_generation == 0 &&
      plan.manifest_bundle_catalog_digest.is_empty() &&
      plan.manifest_bundle_resolution_digest.is_empty() &&
      plan.project_binding_id.is_empty() &&
      plan.provider_slot_id.is_empty()
    ) ||
    (
      plan.manifest_id.length() > 0 &&
      plan.manifest_provider_id.length() > 0 &&
      plan.manifest_digest.length() > 0 &&
      plan.project_binding_id.length() > 0 &&
      plan.provider_slot_id.length() > 0 &&
      (
        (
          plan.manifest_bundle_asset_id.is_empty() &&
          plan.manifest_source_package_id.is_empty() &&
          plan.manifest_source_symbol.is_empty() &&
          plan.workbench_composition_generation == 0 &&
          plan.manifest_bundle_catalog_digest.is_empty() &&
          plan.manifest_bundle_resolution_digest.is_empty()
        ) ||
        (
          plan.manifest_bundle_asset_id.length() > 0 &&
          plan.manifest_source_package_id.length() > 0 &&
          plan.manifest_source_symbol.length() > 0 &&
          plan.workbench_composition_generation > 0 &&
          plan.manifest_bundle_catalog_digest.length() > 0 &&
          plan.manifest_bundle_resolution_digest.length() > 0
        )
      )
    )
  ) &&
  (
    (plan.status == "ready" && plan.issue_count == 0) ||
    (plan.status == "invalid" && plan.issue_count > 0)
  ) &&
  (if plan.status == "ready" {
    plan.application_id.length() > 0 &&
    plan.asset_id.length() > 0 &&
    plan.protocol_id.length() > 0 &&
    plan.trace_source_id.length() > 0 &&
    plan.source_session_prefix.length() > 0 &&
    plan.terminal_epoch_policy.length() > 0 &&
    plan.expected_global_edge_count > 0 &&
    plan.covered_global_edge_count == plan.expected_global_edge_count &&
    plan.projection_count > 0 &&
    mapping_rules_valid(plan.rules)
  } else {
    true
  })
}

///|
fn protocol_mapping_plans_sorted(
  plans : ArrayView[WorkbenchProtocolMappingPlanResource],
) -> Bool {
  for index in 1..<plans.length() {
    if protocol_mapping_plan_key(plans[index - 1]) >
      protocol_mapping_plan_key(plans[index]) {
      return false
    }
  }
  true
}

///|
fn protocol_mapping_catalog_issues_sorted(
  issues : ArrayView[WorkbenchProtocolMappingCatalogIssue],
) -> Bool {
  for index in 1..<issues.length() {
    if catalog_issue_key(issues[index - 1]) > catalog_issue_key(issues[index]) {
      return false
    }
  }
  true
}

///|
fn protocol_mapping_plans_unique(
  plans : ArrayView[WorkbenchProtocolMappingPlanResource],
) -> Bool {
  for index, plan in plans {
    for other_index, other in plans {
      if index != other_index &&
        (
          plan.id == other.id ||
          plan.trace_source_id == other.trace_source_id ||
          (
            plan.application_id == other.application_id &&
            plan.asset_id == other.asset_id
          )
        ) {
        return false
      }
    }
  }
  true
}

///|
fn protocol_mapping_plan_key(
  plan : WorkbenchProtocolMappingPlanResource,
) -> String {
  key_part(plan.manifest_provider_id) +
  key_part(plan.manifest_id) +
  key_part(plan.project_binding_id) +
  key_part(plan.application_id) +
  key_part(plan.asset_id) +
  key_part(plan.trace_source_id) +
  key_part(plan.id)
}

///|
fn protocol_mapping_catalog_issue_valid(
  issue : WorkbenchProtocolMappingCatalogIssue,
) -> Bool {
  issue.severity == "error" &&
  issue.code.length() > 0 &&
  issue.target_kind.length() > 0 &&
  issue.target_id.length() > 0 &&
  issue.message.length() > 0
}
