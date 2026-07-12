///|
/// Compile explicit runtime adapter mappings against E12 project protocol plans.

///|
pub fn default_workbench_protocol_mapping_catalog() -> WorkbenchProtocolMappingCatalog {
  WorkbenchProtocolMappingCatalog::new().with_mapping(
    cia402_axis_authority_mapping_definition(),
  )
}

///|
pub fn cia402_axis_authority_mapping_definition() -> WorkbenchProtocolMappingDefinition {
  {
    id: "axis-control-cia402-axis-authority",
    application_id: "axis-control",
    asset_id: "cia402-enable-fault-reset",
    protocol_id: "AxisAuthority",
    source_adapter_id: "cia402-deterministic-runner",
    source_session_namespace: "cia402",
    terminal_epoch_policy: "terminal-closes-axis-authority;reset-begins-next-recovery-epoch",
    rules: cia402_axis_authority_mapping_rules(),
  }
}

///|
pub fn compile_workbench_protocol_mapping_catalog(
  project : @project.IsoProject,
  project_revision? : Int = 1,
  catalog? : WorkbenchProtocolMappingCatalog = default_workbench_protocol_mapping_catalog(),
) -> WorkbenchProtocolMappingCatalogAssessment {
  let protocol_assessment = @binding.assess_protocol_session_capabilities(
    project,
  )
  let definitions = catalog.entries()
  definitions.sort_by((left, right) => {
    mapping_definition_key(left).compare(mapping_definition_key(right))
  })
  let issues : Array[WorkbenchProtocolMappingCatalogIssue] = []
  if project_revision <= 0 {
    push_catalog_issue(
      issues,
      code="invalid-project-revision",
      mapping_id="",
      target_kind="project",
      target_id=project.id,
      message="project revision must be positive",
    )
  }
  if !protocol_assessment.passes_static_boundary() ||
    protocol_assessment.status != "valid" {
    push_catalog_issue(
      issues,
      code="project-protocol-assessment-invalid",
      mapping_id="",
      target_kind="project",
      target_id=project.id,
      message="project protocol sessions must pass the E12 static boundary",
    )
  }
  append_catalog_identity_issues(definitions, issues)
  append_project_session_coverage_issues(
    protocol_assessment, definitions, issues,
  )
  for definition in definitions {
    validate_mapping_definition(
      project, protocol_assessment, definition, issues,
    )
  }
  issues.sort_by((left, right) => {
    catalog_issue_key(left).compare(catalog_issue_key(right))
  })
  let plans = definitions.map(definition => {
    mapping_plan_resource(
      definition, protocol_assessment, project_revision, issues,
    )
  })
  let mapped_session_count = protocol_assessment.sessions
    .filter(session => {
      definitions
      .filter(definition => mapping_targets_session(definition, session))
      .length() ==
      1
    })
    .length()
  let ready_mapping_count = plans
    .filter(plan => plan.status == "ready")
    .length()
  let status = if issues.is_empty() { "valid" } else { "invalid" }
  {
    schema: "isoproject.workbench.protocol-mapping-catalog.v1",
    status,
    project_id: project.id,
    project_revision,
    project_session_count: protocol_assessment.session_binding_count,
    mapped_session_count,
    unmapped_session_count: protocol_assessment.session_binding_count -
    mapped_session_count,
    mapping_count: plans.length(),
    ready_mapping_count,
    invalid_mapping_count: plans.length() - ready_mapping_count,
    mapping_rule_count: plans.fold(init=0, (sum, plan) => {
      sum + plan.mapping_rule_count
    }),
    issue_count: issues.length(),
    declaration_checked: true,
    provider_runtime_verified: false,
    trace_source_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    plans,
    issues,
  }
}

///|
fn append_catalog_identity_issues(
  definitions : ArrayView[WorkbenchProtocolMappingDefinition],
  issues : Array[WorkbenchProtocolMappingCatalogIssue],
) -> Unit {
  for index, definition in definitions {
    let mapping_id = display_mapping_id(definition.id)
    if definition.id.is_empty() {
      push_catalog_issue(
        issues,
        code="empty-mapping-id",
        mapping_id~,
        target_kind="mapping",
        target_id=mapping_id,
        message="runtime mapping id must not be empty",
      )
    }
    for other_index in (index + 1)..<definitions.length() {
      let other = definitions[other_index]
      if definition.id == other.id {
        push_catalog_issue(
          issues,
          code="duplicate-mapping-id",
          mapping_id~,
          target_kind="mapping",
          target_id=mapping_id,
          message="runtime mapping id is declared more than once",
        )
      }
      if mapping_target_key(definition) == mapping_target_key(other) {
        push_catalog_issue(
          issues,
          code="duplicate-session-mapping",
          mapping_id~,
          target_kind="protocol-session",
          target_id=mapping_target_key(definition),
          message="project protocol session has more than one runtime mapping",
        )
      }
      if !definition.source_adapter_id.is_empty() &&
        definition.source_adapter_id == other.source_adapter_id {
        push_catalog_issue(
          issues,
          code="ambiguous-source-adapter",
          mapping_id~,
          target_kind="source-adapter",
          target_id=definition.source_adapter_id,
          message="source adapter must select exactly one project protocol mapping",
        )
        if mapping_target_key(definition) != mapping_target_key(other) &&
          definitions_share_selector(definition, other) {
          push_catalog_issue(
            issues,
            code="cross-session-selector-leakage",
            mapping_id~,
            target_kind="source-adapter",
            target_id=definition.source_adapter_id,
            message="the same source adapter selector cannot target multiple sessions",
          )
        }
      }
    }
  }
}

///|
fn append_project_session_coverage_issues(
  assessment : @binding.ProtocolSessionCapabilityAssessment,
  definitions : ArrayView[WorkbenchProtocolMappingDefinition],
  issues : Array[WorkbenchProtocolMappingCatalogIssue],
) -> Unit {
  for session in assessment.sessions {
    let matches = definitions.filter(definition => {
      mapping_targets_session(definition, session)
    })
    if matches.is_empty() {
      push_catalog_issue(
        issues,
        code="unmapped-project-protocol-session",
        mapping_id="",
        target_kind="protocol-session",
        target_id=session_target_key(session.application_id, session.asset_id),
        message="project protocol session has no explicit runtime mapping",
      )
    } else if matches.length() > 1 {
      push_catalog_issue(
        issues,
        code="ambiguous-project-protocol-session",
        mapping_id=display_mapping_id(matches[0].id),
        target_kind="protocol-session",
        target_id=session_target_key(session.application_id, session.asset_id),
        message="project protocol session resolves to multiple runtime mappings",
      )
    }
  }
}

///|
fn validate_mapping_definition(
  project : @project.IsoProject,
  assessment : @binding.ProtocolSessionCapabilityAssessment,
  definition : WorkbenchProtocolMappingDefinition,
  issues : Array[WorkbenchProtocolMappingCatalogIssue],
) -> Unit {
  let mapping_id = display_mapping_id(definition.id)
  if definition.application_id.is_empty() || definition.asset_id.is_empty() {
    push_catalog_issue(
      issues,
      code="invalid-mapping-target",
      mapping_id~,
      target_kind="mapping",
      target_id=mapping_id,
      message="mapping application_id and asset_id must not be empty",
    )
  }
  if definition.protocol_id.is_empty() {
    push_catalog_issue(
      issues,
      code="empty-mapping-protocol-id",
      mapping_id~,
      target_kind="mapping",
      target_id=mapping_id,
      message="mapping protocol_id must not be empty",
    )
  }
  if definition.source_adapter_id.is_empty() {
    push_catalog_issue(
      issues,
      code="empty-source-adapter-id",
      mapping_id~,
      target_kind="source-adapter",
      target_id=mapping_id,
      message="mapping source adapter id must not be empty",
    )
  }
  if definition.source_session_namespace.is_empty() {
    push_catalog_issue(
      issues,
      code="empty-source-session-namespace",
      mapping_id~,
      target_kind="source-session",
      target_id=mapping_id,
      message="mapping source session namespace must not be empty",
    )
  }
  if definition.terminal_epoch_policy.is_empty() {
    push_catalog_issue(
      issues,
      code="missing-terminal-epoch-policy",
      mapping_id~,
      target_kind="terminal-policy",
      target_id=mapping_id,
      message="mapping must declare a terminal epoch policy",
    )
  }
  let sessions = assessment.sessions.filter(session => {
    mapping_targets_session(definition, session)
  })
  if sessions.is_empty() {
    push_catalog_issue(
      issues,
      code="unknown-mapping-session",
      mapping_id~,
      target_kind="protocol-session",
      target_id=mapping_target_key(definition),
      message="mapping target does not resolve to a project protocol session",
    )
    return
  }
  if sessions.length() > 1 {
    push_catalog_issue(
      issues,
      code="ambiguous-mapping-session",
      mapping_id~,
      target_kind="protocol-session",
      target_id=mapping_target_key(definition),
      message="mapping target resolves to multiple project protocol sessions",
    )
    return
  }
  let session = sessions[0]
  if definition.protocol_id != session.protocol_id {
    push_catalog_issue(
      issues,
      code="mapping-protocol-id-mismatch",
      mapping_id~,
      target_kind="protocol-session",
      target_id=mapping_target_key(definition),
      message="mapping protocol_id does not match the resolved project session",
    )
  }
  let edges = assessment.edges.filter(edge => {
    edge.application_id == definition.application_id &&
    edge.asset_id == definition.asset_id
  })
  let roles = assessment.roles.filter(role => {
    role.application_id == definition.application_id &&
    role.asset_id == definition.asset_id
  })
  let projections = assessment.projections.filter(projection => {
    projection.application_id == definition.application_id &&
    projection.asset_id == definition.asset_id
  })
  validate_mapping_rules(project, definition, edges, roles, projections, issues)
}

///|
fn validate_mapping_rules(
  project : @project.IsoProject,
  definition : WorkbenchProtocolMappingDefinition,
  edges : ArrayView[@binding.ProtocolMessageEdgeCapability],
  roles : ArrayView[@binding.ProtocolRoleCapabilityBinding],
  projections : ArrayView[@binding.ProtocolRoleProjectionAssessment],
  issues : Array[WorkbenchProtocolMappingCatalogIssue],
) -> Unit {
  let mapping_id = display_mapping_id(definition.id)
  for index, rule in definition.rules {
    let rule_target = mapping_id + ":" + display_rule_id(rule.id, index)
    if rule.id.is_empty() {
      push_catalog_issue(
        issues,
        code="empty-mapping-rule-id",
        mapping_id~,
        target_kind="mapping-rule",
        target_id=rule_target,
        message="mapping rule id must not be empty",
      )
    }
    if definition.rules.filter(other => other.id == rule.id).length() > 1 {
      push_catalog_issue(
        issues,
        code="duplicate-mapping-rule-id",
        mapping_id~,
        target_kind="mapping-rule",
        target_id=rule_target,
        message="mapping rule id is declared more than once",
      )
    }
    if rule.source_label.is_empty() ||
      !valid_source_direction(rule.source_direction) {
      push_catalog_issue(
        issues,
        code="invalid-source-selector",
        mapping_id~,
        target_kind="mapping-rule",
        target_id=rule_target,
        message="mapping selector requires label and a supported direction",
      )
    }
    if !valid_mapping_classification(rule.classification) {
      push_catalog_issue(
        issues,
        code="invalid-mapping-classification",
        mapping_id~,
        target_kind="mapping-rule",
        target_id=rule_target,
        message="mapping rule classification is not supported",
      )
      continue
    }
    if definition.rules
      .filter(other => selector_key(other) == selector_key(rule))
      .length() >
      1 {
      push_catalog_issue(
        issues,
        code="duplicate-source-selector",
        mapping_id~,
        target_kind="mapping-rule",
        target_id=rule_target,
        message="mapping selector must be unique within one session",
      )
    }
    if rule.classification == "exchange" {
      validate_exchange_rule(
        project, mapping_id, rule_target, rule, edges, roles, issues,
      )
    } else if rule.classification == "terminal" {
      if rule.global_step_index != -1 ||
        rule.terminal_label.is_empty() ||
        !rule.protocol_label.is_empty() ||
        !rule.object_id.is_empty() ||
        !mapping_endpoint_fields_empty(rule) {
        push_catalog_issue(
          issues,
          code="invalid-terminal-rule-shape",
          mapping_id~,
          target_kind="mapping-rule",
          target_id=rule_target,
          message="terminal rule must only declare selector and terminal label",
        )
      }
      if !projections.all(projection => {
          projection.terminal_labels.contains(rule.terminal_label)
        }) {
        push_catalog_issue(
          issues,
          code="unknown-terminal-label",
          mapping_id~,
          target_kind="mapping-rule",
          target_id=rule_target,
          message="terminal label is not declared by every role projection",
        )
      }
    } else if rule.global_step_index != -1 ||
      !rule.protocol_label.is_empty() ||
      !rule.object_id.is_empty() ||
      !rule.terminal_label.is_empty() ||
      !mapping_endpoint_fields_empty(rule) {
      push_catalog_issue(
        issues,
        code="invalid-ignored-rule-shape",
        mapping_id~,
        target_kind="mapping-rule",
        target_id=rule_target,
        message="ignored rule must not declare protocol edge or endpoint fields",
      )
    }
  }
  for edge in edges {
    let count = definition.rules
      .filter(rule => {
        rule.classification == "exchange" &&
        rule.global_step_index == edge.step_index
      })
      .length()
    if count == 0 {
      push_catalog_issue(
        issues,
        code="missing-global-edge-mapping",
        mapping_id~,
        target_kind="protocol-edge",
        target_id=mapping_id + ":" + edge.step_index.to_string(),
        message="project protocol edge has no runtime exchange mapping",
      )
    } else if count > 1 {
      push_catalog_issue(
        issues,
        code="duplicate-global-edge-mapping",
        mapping_id~,
        target_kind="protocol-edge",
        target_id=mapping_id + ":" + edge.step_index.to_string(),
        message="project protocol edge has more than one runtime exchange mapping",
      )
    }
  }
  let terminal_count = definition.rules
    .filter(rule => rule.classification == "terminal")
    .length()
  if terminal_count != 1 {
    push_catalog_issue(
      issues,
      code="terminal-rule-cardinality",
      mapping_id~,
      target_kind="terminal-policy",
      target_id=mapping_id,
      message="mapping must declare exactly one terminal rule",
    )
  }
}

///|
fn validate_exchange_rule(
  project : @project.IsoProject,
  mapping_id : String,
  rule_target : String,
  rule : WorkbenchProtocolMappingRuleResource,
  edges : ArrayView[@binding.ProtocolMessageEdgeCapability],
  roles : ArrayView[@binding.ProtocolRoleCapabilityBinding],
  issues : Array[WorkbenchProtocolMappingCatalogIssue],
) -> Unit {
  let matches = edges.filter(edge => edge.step_index == rule.global_step_index)
  if matches.length() != 1 {
    push_catalog_issue(
      issues,
      code="unknown-global-edge-index",
      mapping_id~,
      target_kind="mapping-rule",
      target_id=rule_target,
      message="exchange rule global edge index does not resolve exactly once",
    )
    return
  }
  let edge = matches[0]
  if rule.protocol_label != edge.label {
    push_catalog_issue(
      issues,
      code="mapping-label-mismatch",
      mapping_id~,
      target_kind="mapping-rule",
      target_id=rule_target,
      message="exchange label does not match the project protocol edge",
    )
  }
  if rule.object_id != edge.object_id {
    push_catalog_issue(
      issues,
      code="mapping-object-mismatch",
      mapping_id~,
      target_kind="mapping-rule",
      target_id=rule_target,
      message="exchange object does not match the project protocol edge",
    )
  }
  validate_endpoint(
    project,
    roles,
    mapping_id,
    rule_target,
    "from",
    rule.from_role,
    rule.from_device_id,
    edge.from_role,
    edge.from_device_id,
    issues,
  )
  validate_endpoint(
    project,
    roles,
    mapping_id,
    rule_target,
    "to",
    rule.to_role,
    rule.to_device_id,
    edge.to_role,
    edge.to_device_id,
    issues,
  )
  if !rule.terminal_label.is_empty() {
    push_catalog_issue(
      issues,
      code="exchange-declares-terminal-label",
      mapping_id~,
      target_kind="mapping-rule",
      target_id=rule_target,
      message="exchange rule must not declare a terminal label",
    )
  }
}

///|
fn validate_endpoint(
  project : @project.IsoProject,
  roles : ArrayView[@binding.ProtocolRoleCapabilityBinding],
  mapping_id : String,
  rule_target : String,
  side : String,
  role : String,
  device_id : String,
  expected_role : String,
  expected_device_id : String,
  issues : Array[WorkbenchProtocolMappingCatalogIssue],
) -> Unit {
  if !roles.any(binding => binding.role == role) {
    push_catalog_issue(
      issues,
      code="unknown-" + side + "-role",
      mapping_id~,
      target_kind="mapping-rule",
      target_id=rule_target,
      message="exchange endpoint role is not declared by the project session",
    )
  }
  if !project.device_tree.contains_device(device_id) {
    push_catalog_issue(
      issues,
      code="unknown-" + side + "-device",
      mapping_id~,
      target_kind="mapping-rule",
      target_id=rule_target,
      message="exchange endpoint device is not declared by the project",
    )
  }
  if role != expected_role || device_id != expected_device_id {
    push_catalog_issue(
      issues,
      code="mapping-" + side + "-endpoint-mismatch",
      mapping_id~,
      target_kind="mapping-rule",
      target_id=rule_target,
      message="exchange endpoint does not match the project protocol edge",
    )
  }
}

///|
fn mapping_plan_resource(
  definition : WorkbenchProtocolMappingDefinition,
  assessment : @binding.ProtocolSessionCapabilityAssessment,
  project_revision : Int,
  issues : ArrayView[WorkbenchProtocolMappingCatalogIssue],
) -> WorkbenchProtocolMappingPlanResource {
  let mapping_id = display_mapping_id(definition.id)
  let mapping_issues = issues.filter(issue => issue.mapping_id == mapping_id)
  let edges = assessment.edges.filter(edge => {
    edge.application_id == definition.application_id &&
    edge.asset_id == definition.asset_id
  })
  let projections = assessment.projections.filter(projection => {
    projection.application_id == definition.application_id &&
    projection.asset_id == definition.asset_id
  })
  let covered = edges
    .filter(edge => {
      definition.rules
      .filter(rule => {
        rule.classification == "exchange" &&
        rule.global_step_index == edge.step_index
      })
      .length() ==
      1
    })
    .length()
  {
    id: mapping_id,
    application_id: definition.application_id,
    asset_id: definition.asset_id,
    protocol_id: definition.protocol_id,
    source_adapter_id: definition.source_adapter_id,
    source_session_prefix: source_session_prefix(
      definition.source_session_namespace,
      project_revision,
    ),
    terminal_epoch_policy: definition.terminal_epoch_policy,
    status: if mapping_issues.is_empty() {
      "ready"
    } else {
      "invalid"
    },
    expected_global_edge_count: edges.length(),
    covered_global_edge_count: covered,
    projection_count: projections.length(),
    mapping_rule_count: definition.rules.length(),
    issue_count: mapping_issues.length(),
    rules: definition.rules.copy(),
  }
}

///|
fn source_session_prefix(
  session_namespace : String,
  project_revision : Int,
) -> String {
  session_namespace + "-project-" + project_revision.to_string() + "-session-"
}

///|
fn mapping_targets_session(
  definition : WorkbenchProtocolMappingDefinition,
  session : @binding.ProtocolSessionBindingAssessment,
) -> Bool {
  definition.application_id == session.application_id &&
  definition.asset_id == session.asset_id
}

///|
fn mapping_endpoint_fields_empty(
  rule : WorkbenchProtocolMappingRuleResource,
) -> Bool {
  rule.from_role.is_empty() &&
  rule.from_device_id.is_empty() &&
  rule.to_role.is_empty() &&
  rule.to_device_id.is_empty()
}

///|
fn valid_source_direction(value : String) -> Bool {
  value == "tx" || value == "rx" || value == "fault" || value == "meta"
}

///|
fn definitions_share_selector(
  left : WorkbenchProtocolMappingDefinition,
  right : WorkbenchProtocolMappingDefinition,
) -> Bool {
  left.rules.any(left_rule => {
    right.rules.any(right_rule => {
      selector_key(left_rule) == selector_key(right_rule)
    })
  })
}

///|
fn selector_key(rule : WorkbenchProtocolMappingRuleResource) -> String {
  key_part(rule.source_label) +
  key_part(rule.source_direction) +
  key_part(
    match rule.source_payload_digest {
      Some(value) => "some:" + value.to_string()
      None => "none"
    },
  )
}

///|
fn mapping_definition_key(
  definition : WorkbenchProtocolMappingDefinition,
) -> String {
  mapping_target_key(definition) +
  key_part(definition.source_adapter_id) +
  key_part(definition.id)
}

///|
fn mapping_target_key(
  definition : WorkbenchProtocolMappingDefinition,
) -> String {
  session_target_key(definition.application_id, definition.asset_id)
}

///|
fn session_target_key(application_id : String, asset_id : String) -> String {
  key_part(application_id) + key_part(asset_id)
}

///|
fn catalog_issue_key(issue : WorkbenchProtocolMappingCatalogIssue) -> String {
  key_part(issue.mapping_id) +
  key_part(issue.target_kind) +
  key_part(issue.target_id) +
  key_part(issue.code) +
  key_part(issue.message)
}

///|
fn key_part(value : String) -> String {
  value.length().to_string() + ":" + value
}

///|
fn display_mapping_id(value : String) -> String {
  if value.is_empty() {
    "<empty-mapping-id>"
  } else {
    value
  }
}

///|
fn display_rule_id(value : String, index : Int) -> String {
  if value.is_empty() {
    "<empty-rule-" + index.to_string() + ">"
  } else {
    value
  }
}

///|
fn push_catalog_issue(
  issues : Array[WorkbenchProtocolMappingCatalogIssue],
  code~ : String,
  mapping_id~ : String,
  target_kind~ : String,
  target_id~ : String,
  message~ : String,
) -> Unit {
  issues.push({
    severity: "error",
    code,
    mapping_id,
    target_kind,
    target_id,
    message,
  })
}

///|
fn cia402_axis_authority_mapping_rules() -> Array[
  WorkbenchProtocolMappingRuleResource,
] {
  [
    catalog_mapping_rule(
      "edge-0-enable",
      "cia402.controlword.write",
      "tx",
      Some(0x0006),
      "exchange",
      0,
      "axis.lifecycle.enable",
      "axis.lifecycle",
      "controller",
      "cell-0",
      "drive",
      "axis-1",
      "",
      "shutdown controlword realizes AxisAuthority enable",
    ),
    catalog_mapping_rule(
      "edge-1-status-ack",
      "cia402.statusword.read",
      "rx",
      Some(0x0021),
      "exchange",
      1,
      "axis.statusword.ack",
      "axis.statusword",
      "drive",
      "axis-1",
      "controller",
      "cell-0",
      "",
      "ready-to-switch-on status realizes AxisAuthority acknowledgement",
    ),
    catalog_mapping_rule(
      "config-mode",
      "cia402.mode.write",
      "tx",
      Some(0x08),
      "ignored-configuration",
      -1,
      "",
      "",
      "",
      "",
      "",
      "",
      "",
      "mode selection is profile configuration outside AxisAuthority",
    ),
    catalog_mapping_rule(
      "edge-2-target",
      "cia402.target_position.write",
      "tx",
      Some(607_000),
      "exchange",
      2,
      "axis.target_position.command",
      "axis.target_position",
      "controller",
      "cell-0",
      "drive",
      "axis-1",
      "",
      "target write realizes AxisAuthority command",
    ),
    catalog_mapping_rule(
      "edge-3-actual",
      "cia402.actual_position.read",
      "rx",
      Some(606_400),
      "exchange",
      3,
      "axis.actual_position.signal",
      "axis.actual_position",
      "drive",
      "axis-1",
      "controller",
      "cell-0",
      "",
      "actual position read realizes AxisAuthority signal",
    ),
    catalog_mapping_rule(
      "terminal-fault",
      "cia402.fault.detected",
      "rx",
      Some(1),
      "terminal",
      -1,
      "",
      "",
      "",
      "",
      "",
      "",
      "axis.lifecycle.fault",
      "fault closes the current AxisAuthority epoch",
    ),
    catalog_mapping_rule(
      "fault-drop-metadata",
      "drop",
      "fault",
      None,
      "ignored-fault-metadata",
      -1,
      "",
      "",
      "",
      "",
      "",
      "",
      "",
      "fault injection metadata is not a role action",
    ),
    catalog_mapping_rule(
      "recovery-reset-command",
      "cia402.controlword.write",
      "tx",
      Some(0x0080),
      "ignored-recovery",
      -1,
      "",
      "",
      "",
      "",
      "",
      "",
      "",
      "fault reset begins the next recovery epoch",
    ),
    catalog_mapping_rule(
      "recovery-reset-status",
      "cia402.statusword.read",
      "rx",
      Some(0x0040),
      "ignored-recovery",
      -1,
      "",
      "",
      "",
      "",
      "",
      "",
      "",
      "reset status belongs to the next recovery epoch",
    ),
  ]
}

///|
fn catalog_mapping_rule(
  id : String,
  source_label : String,
  source_direction : String,
  source_payload_digest : Int?,
  classification : String,
  global_step_index : Int,
  protocol_label : String,
  object_id : String,
  from_role : String,
  from_device_id : String,
  to_role : String,
  to_device_id : String,
  terminal_label : String,
  reason : String,
) -> WorkbenchProtocolMappingRuleResource {
  {
    id,
    source_label,
    source_direction,
    source_payload_digest,
    classification,
    global_step_index,
    protocol_label,
    object_id,
    from_role,
    from_device_id,
    to_role,
    to_device_id,
    terminal_label,
    reason,
  }
}
