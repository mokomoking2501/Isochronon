///|
/// Static Protocol Contract role/device and edge capability binding.
///
/// Catalog entries are explicit package/symbol declarations. This package does
/// not load source files, execute choreography, connect providers, observe
/// capabilities, open a NIC, or claim live evidence.

///|
priv struct ProtocolContractAssetCatalogEntry {
  package_id : String
  symbol : String
  protocol : @protocol.GlobalProtocol
}

///|
pub struct ProtocolContractAssetCatalog {
  priv entries : Array[ProtocolContractAssetCatalogEntry]
}

///|
pub fn ProtocolContractAssetCatalog::new() -> ProtocolContractAssetCatalog {
  { entries: [] }
}

///|
pub fn ProtocolContractAssetCatalog::with_protocol(
  self : ProtocolContractAssetCatalog,
  package_id~ : String,
  symbol~ : String,
  protocol~ : @protocol.GlobalProtocol,
) -> ProtocolContractAssetCatalog {
  let entries = self.entries.map(entry => {
    ..entry,
    protocol: entry.protocol.copy(),
  })
  entries.push({ package_id, symbol, protocol: protocol.copy() })
  { entries, }
}

///|
pub fn default_protocol_contract_asset_catalog() -> ProtocolContractAssetCatalog {
  ProtocolContractAssetCatalog::new().with_protocol(
    package_id="mokomoking2501/concord",
    symbol="axis_authority_protocol",
    protocol=@protocol.axis_authority_protocol(),
  )
}

///|
pub(all) struct ProtocolSessionCapabilityIssue {
  severity : String
  code : String
  target_kind : String
  target_id : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ProtocolSessionBindingAssessment {
  application_id : String
  application_device_id : String
  asset_id : String
  package_id : String
  symbol : String
  protocol_id : String
  status : String
  declared_role_count : Int
  role_binding_count : Int
  message_count : Int
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ProtocolRoleCapabilityBinding {
  application_id : String
  asset_id : String
  protocol_id : String
  role : String
  device_id : String
  capability_declared : Bool
  bounded_delay : Bool
  clock_sync : String
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ProtocolMessageEdgeCapability {
  application_id : String
  asset_id : String
  protocol_id : String
  step_index : Int
  label : String
  object_id : String
  object_kind : String
  object_authority : String
  max_age_ns : String
  deadline_ns : String
  clock_requirement : String
  requires_bounded_delay : Bool
  requires_physical_clock : Bool
  from_role : String
  from_device_id : String
  from_capability_declared : Bool
  from_bounded_delay : Bool
  from_clock_sync : String
  to_role : String
  to_device_id : String
  to_capability_declared : Bool
  to_bounded_delay : Bool
  to_clock_sync : String
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ProtocolRoleProjectionAssessment {
  application_id : String
  asset_id : String
  protocol_id : String
  role : String
  device_id : String
  trace_node_id : String
  step_count : Int
  send_step_count : Int
  receive_step_count : Int
  terminal_labels : Array[String]
  monitor_binding_ready : Bool
  status : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ProtocolLocalStepProjection {
  application_id : String
  asset_id : String
  protocol_id : String
  role : String
  device_id : String
  trace_node_id : String
  local_step_index : Int
  global_step_index : Int
  direction : String
  peer_role : String
  peer_device_id : String
  label : String
  object_id : String
  monitor_binding_ready : Bool
  status : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ProtocolSessionCapabilityAssessment {
  project_id : String
  status : String
  declaration_checked : Bool
  session_binding_count : Int
  resolved_session_count : Int
  unresolved_session_count : Int
  declared_role_count : Int
  resolved_role_count : Int
  unresolved_role_count : Int
  message_edge_count : Int
  compatible_edge_count : Int
  incompatible_edge_count : Int
  unresolved_edge_count : Int
  projection_count : Int
  ready_projection_count : Int
  unresolved_projection_count : Int
  projected_step_count : Int
  monitor_ready_step_count : Int
  unresolved_monitor_step_count : Int
  issue_count : Int
  projection_generated : Bool
  monitor_executed : Bool
  trace_source_verified : Bool
  protocol_source_verified : Bool
  object_source_verified : Bool
  provider_runtime_verified : Bool
  capability_observed : Bool
  capability_verified : Bool
  protocol_executed : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  sessions : Array[ProtocolSessionBindingAssessment]
  roles : Array[ProtocolRoleCapabilityBinding]
  edges : Array[ProtocolMessageEdgeCapability]
  projections : Array[ProtocolRoleProjectionAssessment]
  local_steps : Array[ProtocolLocalStepProjection]
  issues : Array[ProtocolSessionCapabilityIssue]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn ProtocolSessionCapabilityAssessment::to_json_text(
  self : ProtocolSessionCapabilityAssessment,
) -> String {
  self.to_json().stringify()
}

///|
pub fn ProtocolSessionCapabilityIssue::canonical_line(
  self : ProtocolSessionCapabilityIssue,
) -> String {
  issue_key(self)
}

///|
pub fn ProtocolMessageEdgeCapability::canonical_line(
  self : ProtocolMessageEdgeCapability,
) -> String {
  edge_key(self)
}

///|
pub fn ProtocolRoleProjectionAssessment::canonical_line(
  self : ProtocolRoleProjectionAssessment,
) -> String {
  projection_key(self)
}

///|
pub fn ProtocolLocalStepProjection::canonical_line(
  self : ProtocolLocalStepProjection,
) -> String {
  local_step_key(self)
}

///|
pub fn ProtocolSessionCapabilityAssessment::passes_static_boundary(
  self : ProtocolSessionCapabilityAssessment,
) -> Bool {
  let expected_status = if self.issue_count == 0 { "valid" } else { "invalid" }
  self.project_id.length() > 0 &&
  self.declaration_checked &&
  self.status == expected_status &&
  self.session_binding_count == self.sessions.length() &&
  self.resolved_session_count ==
  self.sessions.filter(session => session.status == "resolved").length() &&
  self.unresolved_session_count ==
  self.session_binding_count - self.resolved_session_count &&
  self.declared_role_count == self.roles.length() &&
  self.resolved_role_count ==
  self.roles.filter(role => role.status == "resolved").length() &&
  self.unresolved_role_count ==
  self.declared_role_count - self.resolved_role_count &&
  self.message_edge_count == self.edges.length() &&
  self.compatible_edge_count ==
  self.edges.filter(edge => edge.status == "compatible").length() &&
  self.incompatible_edge_count ==
  self.edges.filter(edge => edge.status == "incompatible").length() &&
  self.unresolved_edge_count ==
  self.edges.filter(edge => edge.status == "unresolved").length() &&
  self.message_edge_count ==
  self.compatible_edge_count +
  self.incompatible_edge_count +
  self.unresolved_edge_count &&
  self.projection_count == self.projections.length() &&
  self.projection_count == self.declared_role_count &&
  self.ready_projection_count ==
  self.projections.filter(projection => projection.status == "ready").length() &&
  self.unresolved_projection_count ==
  self.projection_count - self.ready_projection_count &&
  self.projected_step_count == self.local_steps.length() &&
  self.projected_step_count == self.message_edge_count * 2 &&
  self.monitor_ready_step_count ==
  self.local_steps.filter(step => step.status == "ready").length() &&
  self.unresolved_monitor_step_count ==
  self.projected_step_count - self.monitor_ready_step_count &&
  self.issue_count == self.issues.length() &&
  self.sessions.all(session => session_valid(self, session)) &&
  self.roles.all(role => role_valid(self, role)) &&
  self.edges.all(edge => edge_valid(self, edge)) &&
  self.projections.all(projection => projection_valid(self, projection)) &&
  self.local_steps.all(step => local_step_valid(self, step)) &&
  projection_conservation_holds(self) &&
  self.issues.all(issue => issue_valid(issue)) &&
  arrays_are_sorted(self) &&
  self.projection_generated &&
  !self.monitor_executed &&
  !self.trace_source_verified &&
  !self.protocol_source_verified &&
  !self.object_source_verified &&
  !self.provider_runtime_verified &&
  !self.capability_observed &&
  !self.capability_verified &&
  !self.protocol_executed &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
pub fn assess_protocol_session_capabilities(
  project : @project.IsoProject,
  protocol_catalog? : ProtocolContractAssetCatalog = default_protocol_contract_asset_catalog(),
  object_catalog? : @object_binding.ObjectContractAssetCatalog = @object_binding.default_object_contract_asset_catalog(),
) -> ProtocolSessionCapabilityAssessment {
  let sessions : Array[ProtocolSessionBindingAssessment] = []
  let roles : Array[ProtocolRoleCapabilityBinding] = []
  let edges : Array[ProtocolMessageEdgeCapability] = []
  let projections : Array[ProtocolRoleProjectionAssessment] = []
  let local_steps : Array[ProtocolLocalStepProjection] = []
  let issues : Array[ProtocolSessionCapabilityIssue] = []
  let applications = project.applications.copy()
  applications.sort_by((left, right) => {
    application_key(left).compare(application_key(right))
  })
  for application in applications {
    append_orphan_role_binding_issues(application, issues)
    let asset_ids = application.protocol_session_assets.copy()
    asset_ids.sort_by((left, right) => left.compare(right))
    for asset_id in unique_strings(asset_ids) {
      let session_target = session_target_id(application.id, asset_id)
      if count_string(asset_ids, asset_id) > 1 {
        push_issue(
          issues,
          code="duplicate-protocol-session-binding",
          target_kind="protocol-session",
          target_id=session_target,
          message="application references the same Protocol Contract asset more than once",
        )
        sessions.push(unresolved_session(application, asset_id))
        continue
      }
      match resolve_project_asset(project, asset_id) {
        ProjectAssetMissing => {
          push_issue(
            issues,
            code="missing-protocol-session-asset",
            target_kind="protocol-session",
            target_id=session_target,
            message="application Protocol Contract asset is not declared by the project",
          )
          sessions.push(unresolved_session(application, asset_id))
        }
        ProjectAssetAmbiguous => {
          push_issue(
            issues,
            code="ambiguous-protocol-session-asset",
            target_kind="protocol-session",
            target_id=session_target,
            message="application Protocol Contract asset id resolves to multiple project assets",
          )
          sessions.push(unresolved_session(application, asset_id))
        }
        ProjectAssetFound(asset) => {
          if asset.kind != @project.ProtocolContract {
            push_issue(
              issues,
              code="protocol-session-asset-kind-mismatch",
              target_kind="protocol-session",
              target_id=session_target,
              message="protocol_session_assets entry must reference ProtocolContract",
            )
            sessions.push(unresolved_session_with_asset(application, asset))
            continue
          }
          match protocol_catalog.resolve(asset.package_id, asset.symbol) {
            ProtocolMissing => {
              push_issue(
                issues,
                code="unresolved-protocol-contract",
                target_kind="protocol-session",
                target_id=session_target,
                message="no explicit Protocol Contract catalog entry matches package and symbol",
              )
              sessions.push(unresolved_session_with_asset(application, asset))
            }
            ProtocolAmbiguous => {
              push_issue(
                issues,
                code="ambiguous-protocol-contract",
                target_kind="protocol-session",
                target_id=session_target,
                message="multiple Protocol Contract catalog entries match package and symbol",
              )
              sessions.push(unresolved_session_with_asset(application, asset))
            }
            ProtocolResolved(protocol) => {
              if !protocol_structurally_valid(protocol) {
                push_issue(
                  issues,
                  code="invalid-protocol-contract",
                  target_kind="protocol-session",
                  target_id=session_target,
                  message="resolved Protocol Contract must be non-empty and structurally valid",
                )
                sessions.push(unresolved_session_with_asset(application, asset))
                continue
              }
              let object_registry = application_object_registry(
                project, application, object_catalog,
              )
              let protocol_roles = protocol_roles(protocol)
              for role in protocol_roles {
                roles.push(
                  build_role_binding(
                    project,
                    application,
                    asset,
                    protocol.protocol_id,
                    role,
                    issues,
                  ),
                )
              }
              for role in protocol_roles {
                append_role_projection(
                  application, asset, protocol, role, roles, projections, local_steps,
                )
              }
              append_unknown_role_binding_issues(
                application,
                asset.id,
                protocol.protocol_id,
                protocol_roles,
                issues,
              )
              for index, message in protocol.messages {
                edges.push(
                  build_message_edge(
                    application,
                    asset,
                    protocol.protocol_id,
                    index,
                    message,
                    object_registry,
                    roles,
                    issues,
                  ),
                )
              }
              sessions.push({
                application_id: application.id,
                application_device_id: application.device_id,
                asset_id: asset.id,
                package_id: asset.package_id,
                symbol: asset.symbol,
                protocol_id: protocol.protocol_id,
                status: "pending",
                declared_role_count: protocol_roles.length(),
                role_binding_count: application.protocol_role_bindings
                .filter(binding => binding.protocol_asset_id == asset.id)
                .length(),
                message_count: protocol.messages.length(),
                issue_count: 0,
              })
            }
          }
        }
      }
    }
  }
  issues.sort_by((left, right) => issue_key(left).compare(issue_key(right)))
  let sessions = sessions.map(session => {
    let target = session_target_id(session.application_id, session.asset_id)
    {
      ..session,
      status: session_status(issues, target),
      issue_count: target_issue_count(issues, "protocol-session", target),
    }
  })
  sessions.sort_by((left, right) => {
    session_key(left).compare(session_key(right))
  })
  let roles = roles.map(role => {
    let target = role_target_id(role.application_id, role.asset_id, role.role)
    {
      ..role,
      status: role_status(issues, target),
      issue_count: target_issue_count(issues, "protocol-role", target),
    }
  })
  roles.sort_by((left, right) => role_key(left).compare(role_key(right)))
  let edges = edges.map(edge => {
    let target = edge_target_id(
      edge.application_id,
      edge.asset_id,
      edge.step_index,
    )
    {
      ..edge,
      status: edge_status(issues, target),
      issue_count: target_issue_count(issues, "protocol-edge", target),
    }
  })
  edges.sort_by((left, right) => edge_key(left).compare(edge_key(right)))
  projections.sort_by((left, right) => {
    projection_key(left).compare(projection_key(right))
  })
  local_steps.sort_by((left, right) => {
    local_step_key(left).compare(local_step_key(right))
  })
  {
    project_id: project.id,
    status: if issues.is_empty() {
      "valid"
    } else {
      "invalid"
    },
    declaration_checked: true,
    session_binding_count: sessions.length(),
    resolved_session_count: sessions
    .filter(session => session.status == "resolved")
    .length(),
    unresolved_session_count: sessions
    .filter(session => session.status != "resolved")
    .length(),
    declared_role_count: roles.length(),
    resolved_role_count: roles
    .filter(role => role.status == "resolved")
    .length(),
    unresolved_role_count: roles
    .filter(role => role.status != "resolved")
    .length(),
    message_edge_count: edges.length(),
    compatible_edge_count: edges
    .filter(edge => edge.status == "compatible")
    .length(),
    incompatible_edge_count: edges
    .filter(edge => edge.status == "incompatible")
    .length(),
    unresolved_edge_count: edges
    .filter(edge => edge.status == "unresolved")
    .length(),
    projection_count: projections.length(),
    ready_projection_count: projections
    .filter(projection => projection.status == "ready")
    .length(),
    unresolved_projection_count: projections
    .filter(projection => projection.status != "ready")
    .length(),
    projected_step_count: local_steps.length(),
    monitor_ready_step_count: local_steps
    .filter(step => step.status == "ready")
    .length(),
    unresolved_monitor_step_count: local_steps
    .filter(step => step.status != "ready")
    .length(),
    issue_count: issues.length(),
    projection_generated: true,
    monitor_executed: false,
    trace_source_verified: false,
    protocol_source_verified: false,
    object_source_verified: false,
    provider_runtime_verified: false,
    capability_observed: false,
    capability_verified: false,
    protocol_executed: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    sessions,
    roles,
    edges,
    projections,
    local_steps,
    issues,
  }
}

///|
priv enum ProtocolResolution {
  ProtocolMissing
  ProtocolAmbiguous
  ProtocolResolved(@protocol.GlobalProtocol)
}

///|
fn ProtocolContractAssetCatalog::resolve(
  self : ProtocolContractAssetCatalog,
  package_id : String,
  symbol : String,
) -> ProtocolResolution {
  let matches = self.entries.filter(entry => {
    entry.package_id == package_id && entry.symbol == symbol
  })
  if matches.is_empty() {
    ProtocolMissing
  } else if matches.length() > 1 {
    ProtocolAmbiguous
  } else {
    ProtocolResolved(matches[0].protocol.copy())
  }
}

///|
priv enum ProjectAssetResolution {
  ProjectAssetMissing
  ProjectAssetAmbiguous
  ProjectAssetFound(@project.ProjectAssetRef)
}

///|
fn resolve_project_asset(
  project : @project.IsoProject,
  asset_id : String,
) -> ProjectAssetResolution {
  let matches = project.libraries.assets.filter(asset => asset.id == asset_id)
  if matches.is_empty() {
    ProjectAssetMissing
  } else if matches.length() > 1 {
    ProjectAssetAmbiguous
  } else {
    ProjectAssetFound(matches[0])
  }
}

///|
priv enum DeviceResolution {
  DeviceMissing
  DeviceAmbiguous
  DeviceFound(@project.DeviceNode)
}

///|
fn resolve_device(
  project : @project.IsoProject,
  device_id : String,
) -> DeviceResolution {
  let matches = project.device_tree.devices.filter(device => {
    device.id == device_id
  })
  if matches.is_empty() {
    DeviceMissing
  } else if matches.length() > 1 {
    DeviceAmbiguous
  } else {
    DeviceFound(matches[0])
  }
}

///|
fn protocol_structurally_valid(protocol : @protocol.GlobalProtocol) -> Bool {
  protocol.protocol_id.length() > 0 &&
  !protocol.messages.is_empty() &&
  protocol.messages.all(message => {
    message.from.label().length() > 0 &&
    message.to.label().length() > 0 &&
    message.from != message.to &&
    message.label.length() > 0 &&
    message.object_id.length() > 0
  }) &&
  protocol.terminal_labels.all(label => label.length() > 0)
}

///|
fn protocol_roles(protocol : @protocol.GlobalProtocol) -> Array[String] {
  let roles : Array[String] = []
  for message in protocol.messages {
    let from = message.from.label()
    let to = message.to.label()
    if !roles.contains(from) {
      roles.push(from)
    }
    if !roles.contains(to) {
      roles.push(to)
    }
  }
  roles.sort_by((left, right) => left.compare(right))
  roles
}

///|
fn application_object_registry(
  project : @project.IsoProject,
  application : @project.Application,
  catalog : @object_binding.ObjectContractAssetCatalog,
) -> @contract.ContractRegistry {
  let objects : Array[@contract.ObjectContract] = []
  let asset_ids = unique_strings_sorted(application.object_set_assets)
  for asset_id in asset_ids {
    match resolve_project_asset(project, asset_id) {
      ProjectAssetFound(asset) if asset.kind == @project.ObjectContractSet =>
        match
          catalog.registry_for(package_id=asset.package_id, symbol=asset.symbol) {
          Some(registry) =>
            if registry.lint().passes() {
              for object in registry.objects {
                objects.push({ ..object, bindings: object.bindings.copy() })
              }
            }
          None => ()
        }
      _ => ()
    }
  }
  { objects, }
}

///|
fn build_role_binding(
  project : @project.IsoProject,
  application : @project.Application,
  asset : @project.ProjectAssetRef,
  protocol_id : String,
  role : String,
  issues : Array[ProtocolSessionCapabilityIssue],
) -> ProtocolRoleCapabilityBinding {
  let target = role_target_id(application.id, asset.id, role)
  let matches = application.protocol_role_bindings.filter(binding => {
    binding.protocol_asset_id == asset.id && binding.role == role
  })
  let mut device_id = ""
  let mut capability_declared = false
  let mut bounded_delay = false
  let mut clock_sync = "missing"
  if matches.is_empty() {
    push_issue(
      issues,
      code="missing-protocol-role-binding",
      target_kind="protocol-role",
      target_id=target,
      message="Protocol Contract role has no project device binding",
    )
  } else if matches.length() > 1 {
    push_issue(
      issues,
      code="duplicate-protocol-role-binding",
      target_kind="protocol-role",
      target_id=target,
      message="Protocol Contract role resolves to multiple project device bindings",
    )
  } else {
    device_id = matches[0].device_id
    match resolve_device(project, device_id) {
      DeviceMissing =>
        push_issue(
          issues,
          code="missing-protocol-role-device",
          target_kind="protocol-role",
          target_id=target,
          message="protocol role binding references a missing project device",
        )
      DeviceAmbiguous =>
        push_issue(
          issues,
          code="ambiguous-protocol-role-device",
          target_kind="protocol-role",
          target_id=target,
          message="protocol role device id resolves to multiple project devices",
        )
      DeviceFound(device) =>
        match device.capabilities {
          None =>
            push_issue(
              issues,
              code="missing-protocol-role-capability",
              target_kind="protocol-role",
              target_id=target,
              message="protocol role device has no capability vector",
            )
          Some(capability) => {
            capability_declared = true
            bounded_delay = capability.bounded_delay
            clock_sync = capability.clock_sync.label()
          }
        }
    }
  }
  {
    application_id: application.id,
    asset_id: asset.id,
    protocol_id,
    role,
    device_id,
    capability_declared,
    bounded_delay,
    clock_sync,
    status: "pending",
    issue_count: 0,
  }
}

///|
fn append_role_projection(
  application : @project.Application,
  asset : @project.ProjectAssetRef,
  protocol : @protocol.GlobalProtocol,
  role : String,
  roles : ArrayView[ProtocolRoleCapabilityBinding],
  projections : Array[ProtocolRoleProjectionAssessment],
  local_steps : Array[ProtocolLocalStepProjection],
) -> Unit {
  let projection = protocol.project(@protocol.role(name=role))
  let binding = find_role_binding(roles, application.id, asset.id, role)
  let device_id = binding.map(item => item.device_id).unwrap_or("")
  let own_ready = binding.map(item => item.capability_declared).unwrap_or(false)
  let mut monitor_binding_ready = own_ready
  let mut send_step_count = 0
  let mut receive_step_count = 0
  for local_step_index, step in projection.steps {
    let peer_role = step.peer.label()
    let peer_binding = find_role_binding(
      roles,
      application.id,
      asset.id,
      peer_role,
    )
    let peer_device_id = peer_binding.map(item => item.device_id).unwrap_or("")
    let step_ready = own_ready &&
      peer_binding.map(item => item.capability_declared).unwrap_or(false)
    if !step_ready {
      monitor_binding_ready = false
    }
    match step.direction.label() {
      "send" => send_step_count += 1
      "receive" => receive_step_count += 1
      _ => ()
    }
    local_steps.push({
      application_id: application.id,
      asset_id: asset.id,
      protocol_id: projection.protocol_id,
      role,
      device_id,
      trace_node_id: device_id,
      local_step_index,
      global_step_index: step.index,
      direction: step.direction.label(),
      peer_role,
      peer_device_id,
      label: step.label,
      object_id: step.object_id,
      monitor_binding_ready: step_ready,
      status: if step_ready {
        "ready"
      } else {
        "unresolved"
      },
    })
  }
  projections.push({
    application_id: application.id,
    asset_id: asset.id,
    protocol_id: projection.protocol_id,
    role,
    device_id,
    trace_node_id: device_id,
    step_count: projection.steps.length(),
    send_step_count,
    receive_step_count,
    terminal_labels: projection.terminal_labels.copy(),
    monitor_binding_ready,
    status: if monitor_binding_ready {
      "ready"
    } else {
      "unresolved"
    },
  })
}

///|
fn build_message_edge(
  application : @project.Application,
  asset : @project.ProjectAssetRef,
  protocol_id : String,
  step_index : Int,
  message : @protocol.ProtocolMessage,
  registry : @contract.ContractRegistry,
  roles : ArrayView[ProtocolRoleCapabilityBinding],
  issues : Array[ProtocolSessionCapabilityIssue],
) -> ProtocolMessageEdgeCapability {
  let from_role = message.from.label()
  let to_role = message.to.label()
  let target = edge_target_id(application.id, asset.id, step_index)
  let from_binding = find_role_binding(
    roles,
    application.id,
    asset.id,
    from_role,
  )
  let to_binding = find_role_binding(roles, application.id, asset.id, to_role)
  let from_device_id = from_binding.map(role => role.device_id).unwrap_or("")
  let to_device_id = to_binding.map(role => role.device_id).unwrap_or("")
  let from_declared = from_binding
    .map(role => role.capability_declared)
    .unwrap_or(false)
  let to_declared = to_binding
    .map(role => role.capability_declared)
    .unwrap_or(false)
  let from_bounded = from_binding
    .map(role => role.bounded_delay)
    .unwrap_or(false)
  let to_bounded = to_binding.map(role => role.bounded_delay).unwrap_or(false)
  let from_clock = from_binding
    .map(role => role.clock_sync)
    .unwrap_or("missing")
  let to_clock = to_binding.map(role => role.clock_sync).unwrap_or("missing")
  if !from_declared {
    push_issue(
      issues,
      code="protocol-edge-sender-unresolved",
      target_kind="protocol-edge",
      target_id=target,
      message="protocol message sender role has no resolved capability binding",
    )
  }
  if !to_declared {
    push_issue(
      issues,
      code="protocol-edge-receiver-unresolved",
      target_kind="protocol-edge",
      target_id=target,
      message="protocol message receiver role has no resolved capability binding",
    )
  }
  let objects = registry.objects.filter(object => object.id == message.object_id)
  let mut object_kind = "unresolved"
  let mut object_authority = "unresolved"
  let mut max_age_ns = ""
  let mut deadline_ns = ""
  let mut clock_requirement = "any"
  let mut requires_bounded_delay = false
  let mut requires_physical_clock = false
  if objects.is_empty() {
    push_issue(
      issues,
      code="missing-protocol-message-object",
      target_kind="protocol-edge",
      target_id=target,
      message="protocol message object_id is not declared by application Object Contract assets",
    )
  } else if objects.length() > 1 {
    push_issue(
      issues,
      code="ambiguous-protocol-message-object",
      target_kind="protocol-edge",
      target_id=target,
      message="protocol message object_id resolves to multiple Object Contracts",
    )
  } else {
    let object = objects[0]
    object_kind = object.kind.label()
    object_authority = object.safety.authority.label()
    max_age_ns = optional_int64_text(object.timing.max_age_ns)
    deadline_ns = optional_int64_text(object.timing.deadline_ns)
    clock_requirement = object.timing.clock_requirement.label()
    requires_bounded_delay = positive(object.timing.max_age_ns) ||
      positive(object.timing.deadline_ns)
    requires_physical_clock = object.timing.clock_requirement ==
      @contract.PhysicalClock
    match object.safety.authority {
      @contract.Role(expected) =>
        if expected != from_role {
          push_issue(
            issues,
            code="protocol-message-authority-mismatch",
            target_kind="protocol-edge",
            target_id=target,
            message="Protocol Contract sender role does not satisfy Object Contract authority",
          )
        }
      _ => ()
    }
    if requires_bounded_delay && from_declared && !from_bounded {
      push_issue(
        issues,
        code="protocol-bounded-message-on-unbounded-sender",
        target_kind="protocol-edge",
        target_id=target,
        message="bounded Object Contract message requires bounded sender path",
      )
    }
    if requires_bounded_delay && to_declared && !to_bounded {
      push_issue(
        issues,
        code="protocol-bounded-message-on-unbounded-receiver",
        target_kind="protocol-edge",
        target_id=target,
        message="bounded Object Contract message requires bounded receiver path",
      )
    }
    if requires_physical_clock && from_declared && from_clock != "physical" {
      push_issue(
        issues,
        code="protocol-physical-message-without-sender-sync",
        target_kind="protocol-edge",
        target_id=target,
        message="physical Object Contract message requires physical sender clock sync",
      )
    }
    if requires_physical_clock && to_declared && to_clock != "physical" {
      push_issue(
        issues,
        code="protocol-physical-message-without-receiver-sync",
        target_kind="protocol-edge",
        target_id=target,
        message="physical Object Contract message requires physical receiver clock sync",
      )
    }
  }
  {
    application_id: application.id,
    asset_id: asset.id,
    protocol_id,
    step_index,
    label: message.label,
    object_id: message.object_id,
    object_kind,
    object_authority,
    max_age_ns,
    deadline_ns,
    clock_requirement,
    requires_bounded_delay,
    requires_physical_clock,
    from_role,
    from_device_id,
    from_capability_declared: from_declared,
    from_bounded_delay: from_bounded,
    from_clock_sync: from_clock,
    to_role,
    to_device_id,
    to_capability_declared: to_declared,
    to_bounded_delay: to_bounded,
    to_clock_sync: to_clock,
    status: "pending",
    issue_count: 0,
  }
}

///|
fn find_role_binding(
  roles : ArrayView[ProtocolRoleCapabilityBinding],
  application_id : String,
  asset_id : String,
  role : String,
) -> ProtocolRoleCapabilityBinding? {
  for binding in roles {
    if binding.application_id == application_id &&
      binding.asset_id == asset_id &&
      binding.role == role {
      return Some(binding)
    }
  }
  None
}

///|
fn append_orphan_role_binding_issues(
  application : @project.Application,
  issues : Array[ProtocolSessionCapabilityIssue],
) -> Unit {
  for binding in application.protocol_role_bindings {
    if !application.protocol_session_assets.contains(binding.protocol_asset_id) {
      push_issue(
        issues,
        code="orphan-protocol-role-binding",
        target_kind="protocol-role",
        target_id=role_target_id(
          application.id,
          binding.protocol_asset_id,
          binding.role,
        ),
        message="protocol role binding references an asset not selected by the application",
      )
    }
  }
}

///|
fn append_unknown_role_binding_issues(
  application : @project.Application,
  asset_id : String,
  protocol_id : String,
  declared_roles : ArrayView[String],
  issues : Array[ProtocolSessionCapabilityIssue],
) -> Unit {
  ignore(protocol_id)
  for binding in application.protocol_role_bindings {
    if binding.protocol_asset_id == asset_id &&
      !declared_roles.contains(binding.role) {
      push_issue(
        issues,
        code="unknown-protocol-role-binding",
        target_kind="protocol-role",
        target_id=role_target_id(application.id, asset_id, binding.role),
        message="protocol role binding names a role absent from GlobalProtocol",
      )
    }
  }
}

///|
fn unresolved_session(
  application : @project.Application,
  asset_id : String,
) -> ProtocolSessionBindingAssessment {
  {
    application_id: application.id,
    application_device_id: application.device_id,
    asset_id,
    package_id: "",
    symbol: "",
    protocol_id: "",
    status: "pending",
    declared_role_count: 0,
    role_binding_count: application.protocol_role_bindings
    .filter(binding => binding.protocol_asset_id == asset_id)
    .length(),
    message_count: 0,
    issue_count: 0,
  }
}

///|
fn unresolved_session_with_asset(
  application : @project.Application,
  asset : @project.ProjectAssetRef,
) -> ProtocolSessionBindingAssessment {
  {
    ..unresolved_session(application, asset.id),
    package_id: asset.package_id,
    symbol: asset.symbol,
  }
}

///|
fn session_valid(
  assessment : ProtocolSessionCapabilityAssessment,
  session : ProtocolSessionBindingAssessment,
) -> Bool {
  let target = session_target_id(session.application_id, session.asset_id)
  let linked_roles = assessment.roles.filter(role => {
    role.application_id == session.application_id &&
    role.asset_id == session.asset_id &&
    role.protocol_id == session.protocol_id
  })
  let linked_edges = assessment.edges.filter(edge => {
    edge.application_id == session.application_id &&
    edge.asset_id == session.asset_id &&
    edge.protocol_id == session.protocol_id
  })
  session.issue_count ==
  target_issue_count(assessment.issues, "protocol-session", target) &&
  session.status == session_status(assessment.issues, target) &&
  session.declared_role_count == linked_roles.length() &&
  session.message_count == linked_edges.length() &&
  session.role_binding_count >= 0 &&
  (if session.status == "resolved" {
    session.package_id.length() > 0 &&
    session.symbol.length() > 0 &&
    session.protocol_id.length() > 0 &&
    session.declared_role_count > 0 &&
    session.message_count > 0 &&
    session.issue_count == 0
  } else {
    session.declared_role_count == 0 &&
    session.message_count == 0 &&
    session.issue_count > 0
  })
}

///|
fn role_valid(
  assessment : ProtocolSessionCapabilityAssessment,
  role : ProtocolRoleCapabilityBinding,
) -> Bool {
  let target = role_target_id(role.application_id, role.asset_id, role.role)
  role.application_id.length() > 0 &&
  role.asset_id.length() > 0 &&
  role.protocol_id.length() > 0 &&
  role.role.length() > 0 &&
  role.issue_count ==
  target_issue_count(assessment.issues, "protocol-role", target) &&
  role.status == role_status(assessment.issues, target) &&
  (if role.capability_declared {
    role.device_id.length() > 0 &&
    (
      role.clock_sync == "none" ||
      role.clock_sync == "causal" ||
      role.clock_sync == "windowed" ||
      role.clock_sync == "physical"
    )
  } else {
    !role.bounded_delay && role.clock_sync == "missing"
  })
}

///|
fn edge_valid(
  assessment : ProtocolSessionCapabilityAssessment,
  edge : ProtocolMessageEdgeCapability,
) -> Bool {
  let target = edge_target_id(
    edge.application_id,
    edge.asset_id,
    edge.step_index,
  )
  edge.application_id.length() > 0 &&
  edge.asset_id.length() > 0 &&
  edge.protocol_id.length() > 0 &&
  edge.step_index >= 0 &&
  edge.label.length() > 0 &&
  edge.object_id.length() > 0 &&
  edge.from_role.length() > 0 &&
  edge.to_role.length() > 0 &&
  edge.from_role != edge.to_role &&
  edge.issue_count ==
  target_issue_count(assessment.issues, "protocol-edge", target) &&
  edge.status == edge_status(assessment.issues, target) &&
  valid_optional_positive_int64(edge.max_age_ns) &&
  valid_optional_positive_int64(edge.deadline_ns) &&
  edge.requires_bounded_delay ==
  (positive_decimal(edge.max_age_ns) || positive_decimal(edge.deadline_ns)) &&
  edge.requires_physical_clock == (edge.clock_requirement == "physical") &&
  (edge.clock_requirement == "any" || edge.clock_requirement == "physical") &&
  endpoint_fields_valid(
    edge.from_device_id,
    edge.from_capability_declared,
    edge.from_bounded_delay,
    edge.from_clock_sync,
  ) &&
  endpoint_fields_valid(
    edge.to_device_id,
    edge.to_capability_declared,
    edge.to_bounded_delay,
    edge.to_clock_sync,
  )
}

///|
fn projection_valid(
  assessment : ProtocolSessionCapabilityAssessment,
  projection : ProtocolRoleProjectionAssessment,
) -> Bool {
  let linked_roles = assessment.roles.filter(role => {
    role.application_id == projection.application_id &&
    role.asset_id == projection.asset_id &&
    role.protocol_id == projection.protocol_id &&
    role.role == projection.role
  })
  let linked_steps = assessment.local_steps.filter(step => {
    step.application_id == projection.application_id &&
    step.asset_id == projection.asset_id &&
    step.protocol_id == projection.protocol_id &&
    step.role == projection.role
  })
  guard linked_roles.length() == 1 else { return false }
  let role = linked_roles[0]
  let expected_ready = role.status == "resolved" &&
    linked_steps.all(step => step.monitor_binding_ready)
  projection.application_id.length() > 0 &&
  projection.asset_id.length() > 0 &&
  projection.protocol_id.length() > 0 &&
  projection.role.length() > 0 &&
  projection.device_id == role.device_id &&
  projection.trace_node_id == projection.device_id &&
  projection.step_count == linked_steps.length() &&
  projection.step_count > 0 &&
  projection.send_step_count ==
  linked_steps.filter(step => step.direction == "send").length() &&
  projection.receive_step_count ==
  linked_steps.filter(step => step.direction == "receive").length() &&
  projection.step_count ==
  projection.send_step_count + projection.receive_step_count &&
  projection.terminal_labels.all(label => label.length() > 0) &&
  projection.monitor_binding_ready == expected_ready &&
  projection.status == (if expected_ready { "ready" } else { "unresolved" }) &&
  local_indexes_are_contiguous(linked_steps)
}

///|
fn local_step_valid(
  assessment : ProtocolSessionCapabilityAssessment,
  step : ProtocolLocalStepProjection,
) -> Bool {
  let linked_projections = assessment.projections.filter(projection => {
    projection.application_id == step.application_id &&
    projection.asset_id == step.asset_id &&
    projection.protocol_id == step.protocol_id &&
    projection.role == step.role
  })
  let linked_edges = assessment.edges.filter(edge => {
    edge.application_id == step.application_id &&
    edge.asset_id == step.asset_id &&
    edge.protocol_id == step.protocol_id &&
    edge.step_index == step.global_step_index
  })
  guard linked_projections.length() == 1 && linked_edges.length() == 1 else {
    return false
  }
  let projection = linked_projections[0]
  let edge = linked_edges[0]
  let direction_matches = if step.direction == "send" {
    step.role == edge.from_role &&
    step.device_id == edge.from_device_id &&
    step.peer_role == edge.to_role &&
    step.peer_device_id == edge.to_device_id
  } else if step.direction == "receive" {
    step.role == edge.to_role &&
    step.device_id == edge.to_device_id &&
    step.peer_role == edge.from_role &&
    step.peer_device_id == edge.from_device_id
  } else {
    false
  }
  let expected_ready = if step.direction == "send" {
    edge.from_capability_declared && edge.to_capability_declared
  } else {
    edge.to_capability_declared && edge.from_capability_declared
  }
  step.application_id.length() > 0 &&
  step.asset_id.length() > 0 &&
  step.protocol_id.length() > 0 &&
  step.role.length() > 0 &&
  step.local_step_index >= 0 &&
  step.global_step_index >= 0 &&
  step.label == edge.label &&
  step.object_id == edge.object_id &&
  step.trace_node_id == step.device_id &&
  step.device_id == projection.device_id &&
  direction_matches &&
  step.monitor_binding_ready == expected_ready &&
  step.status == (if expected_ready { "ready" } else { "unresolved" })
}

///|
fn projection_conservation_holds(
  assessment : ProtocolSessionCapabilityAssessment,
) -> Bool {
  assessment.edges.all(edge => {
    let linked = assessment.local_steps.filter(step => {
      step.application_id == edge.application_id &&
      step.asset_id == edge.asset_id &&
      step.protocol_id == edge.protocol_id &&
      step.global_step_index == edge.step_index
    })
    linked.length() == 2 &&
    linked.any(step => {
      step.direction == "send" &&
      step.role == edge.from_role &&
      step.peer_role == edge.to_role
    }) &&
    linked.any(step => {
      step.direction == "receive" &&
      step.role == edge.to_role &&
      step.peer_role == edge.from_role
    })
  })
}

///|
fn local_indexes_are_contiguous(
  steps : ArrayView[ProtocolLocalStepProjection],
) -> Bool {
  let indexes = steps.map(step => step.local_step_index)
  indexes.sort_by((left, right) => left.compare(right))
  for index, value in indexes {
    if value != index {
      return false
    }
  }
  true
}

///|
fn endpoint_fields_valid(
  device_id : String,
  declared : Bool,
  bounded : Bool,
  clock_sync : String,
) -> Bool {
  if declared {
    device_id.length() > 0 &&
    (
      clock_sync == "none" ||
      clock_sync == "causal" ||
      clock_sync == "windowed" ||
      clock_sync == "physical"
    )
  } else {
    !bounded && clock_sync == "missing"
  }
}

///|
fn issue_valid(issue : ProtocolSessionCapabilityIssue) -> Bool {
  issue.severity == "error" &&
  valid_issue_code(issue.code) &&
  (
    issue.target_kind == "protocol-session" ||
    issue.target_kind == "protocol-role" ||
    issue.target_kind == "protocol-edge"
  ) &&
  issue.target_id.length() > 0 &&
  issue.message.length() > 0
}

///|
fn valid_issue_code(code : String) -> Bool {
  code == "duplicate-protocol-session-binding" ||
  code == "missing-protocol-session-asset" ||
  code == "ambiguous-protocol-session-asset" ||
  code == "protocol-session-asset-kind-mismatch" ||
  code == "unresolved-protocol-contract" ||
  code == "ambiguous-protocol-contract" ||
  code == "invalid-protocol-contract" ||
  code == "orphan-protocol-role-binding" ||
  code == "unknown-protocol-role-binding" ||
  code == "missing-protocol-role-binding" ||
  code == "duplicate-protocol-role-binding" ||
  code == "missing-protocol-role-device" ||
  code == "ambiguous-protocol-role-device" ||
  code == "missing-protocol-role-capability" ||
  code == "protocol-edge-sender-unresolved" ||
  code == "protocol-edge-receiver-unresolved" ||
  code == "missing-protocol-message-object" ||
  code == "ambiguous-protocol-message-object" ||
  code == "protocol-message-authority-mismatch" ||
  code == "protocol-bounded-message-on-unbounded-sender" ||
  code == "protocol-bounded-message-on-unbounded-receiver" ||
  code == "protocol-physical-message-without-sender-sync" ||
  code == "protocol-physical-message-without-receiver-sync"
}

///|
fn session_status(
  issues : ArrayView[ProtocolSessionCapabilityIssue],
  target : String,
) -> String {
  if target_issue_count(issues, "protocol-session", target) == 0 {
    "resolved"
  } else {
    first_target_code(issues, "protocol-session", target)
  }
}

///|
fn role_status(
  issues : ArrayView[ProtocolSessionCapabilityIssue],
  target : String,
) -> String {
  if target_issue_count(issues, "protocol-role", target) == 0 {
    "resolved"
  } else {
    first_target_code(issues, "protocol-role", target)
  }
}

///|
fn edge_status(
  issues : ArrayView[ProtocolSessionCapabilityIssue],
  target : String,
) -> String {
  let linked = issues.filter(issue => {
    issue.target_kind == "protocol-edge" && issue.target_id == target
  })
  if linked.is_empty() {
    "compatible"
  } else if linked.any(issue => {
      issue.code == "protocol-message-authority-mismatch" ||
      issue.code == "protocol-bounded-message-on-unbounded-sender" ||
      issue.code == "protocol-bounded-message-on-unbounded-receiver" ||
      issue.code == "protocol-physical-message-without-sender-sync" ||
      issue.code == "protocol-physical-message-without-receiver-sync"
    }) {
    "incompatible"
  } else {
    "unresolved"
  }
}

///|
fn first_target_code(
  issues : ArrayView[ProtocolSessionCapabilityIssue],
  target_kind : String,
  target_id : String,
) -> String {
  for issue in issues {
    if issue.target_kind == target_kind && issue.target_id == target_id {
      return issue.code
    }
  }
  "unresolved"
}

///|
fn target_issue_count(
  issues : ArrayView[ProtocolSessionCapabilityIssue],
  target_kind : String,
  target_id : String,
) -> Int {
  issues
  .filter(issue => {
    issue.target_kind == target_kind && issue.target_id == target_id
  })
  .length()
}

///|
fn push_issue(
  issues : Array[ProtocolSessionCapabilityIssue],
  code~ : String,
  target_kind~ : String,
  target_id~ : String,
  message~ : String,
) -> Unit {
  let issue = { severity: "error", code, target_kind, target_id, message }
  if !issues.contains(issue) {
    issues.push(issue)
  }
}

///|
fn arrays_are_sorted(assessment : ProtocolSessionCapabilityAssessment) -> Bool {
  sorted_by(assessment.sessions, session_key) &&
  sorted_by(assessment.roles, role_key) &&
  sorted_by(assessment.edges, edge_key) &&
  sorted_by(assessment.projections, projection_key) &&
  sorted_by(assessment.local_steps, local_step_key) &&
  sorted_by(assessment.issues, issue_key)
}

///|
fn[T] sorted_by(values : ArrayView[T], key : (T) -> String) -> Bool {
  for index = 1; index < values.length(); index = index + 1 {
    if key(values[index - 1]).compare(key(values[index])) > 0 {
      return false
    }
  }
  true
}

///|
fn application_key(application : @project.Application) -> String {
  key_part(application.id) +
  key_part(application.device_id) +
  key_part(sorted_strings_key(application.protocol_session_assets)) +
  key_part(protocol_role_bindings_key(application.protocol_role_bindings))
}

///|
fn session_key(session : ProtocolSessionBindingAssessment) -> String {
  key_part(session.application_id) +
  key_part(session.application_device_id) +
  key_part(session.asset_id) +
  key_part(session.package_id) +
  key_part(session.symbol) +
  key_part(session.protocol_id) +
  key_part(session.status) +
  key_part(session.declared_role_count.to_string()) +
  key_part(session.role_binding_count.to_string()) +
  key_part(session.message_count.to_string())
}

///|
fn role_key(role : ProtocolRoleCapabilityBinding) -> String {
  key_part(role.application_id) +
  key_part(role.asset_id) +
  key_part(role.protocol_id) +
  key_part(role.role) +
  key_part(role.device_id) +
  key_part(bool_text(role.capability_declared)) +
  key_part(bool_text(role.bounded_delay)) +
  key_part(role.clock_sync) +
  key_part(role.status)
}

///|
fn edge_key(edge : ProtocolMessageEdgeCapability) -> String {
  key_part(edge.application_id) +
  key_part(edge.asset_id) +
  key_part(edge.protocol_id) +
  key_part(edge.step_index.to_string()) +
  key_part(edge.label) +
  key_part(edge.object_id) +
  key_part(edge.object_kind) +
  key_part(edge.object_authority) +
  key_part(edge.max_age_ns) +
  key_part(edge.deadline_ns) +
  key_part(edge.clock_requirement) +
  key_part(bool_text(edge.requires_bounded_delay)) +
  key_part(bool_text(edge.requires_physical_clock)) +
  key_part(edge.from_role) +
  key_part(edge.from_device_id) +
  key_part(bool_text(edge.from_capability_declared)) +
  key_part(bool_text(edge.from_bounded_delay)) +
  key_part(edge.from_clock_sync) +
  key_part(edge.to_role) +
  key_part(edge.to_device_id) +
  key_part(bool_text(edge.to_capability_declared)) +
  key_part(bool_text(edge.to_bounded_delay)) +
  key_part(edge.to_clock_sync) +
  key_part(edge.status)
}

///|
fn projection_key(projection : ProtocolRoleProjectionAssessment) -> String {
  key_part(projection.application_id) +
  key_part(projection.asset_id) +
  key_part(projection.protocol_id) +
  key_part(projection.role) +
  key_part(projection.device_id) +
  key_part(projection.trace_node_id) +
  key_part(projection.step_count.to_string()) +
  key_part(projection.send_step_count.to_string()) +
  key_part(projection.receive_step_count.to_string()) +
  key_part(strings_in_order_key(projection.terminal_labels)) +
  key_part(bool_text(projection.monitor_binding_ready)) +
  key_part(projection.status)
}

///|
fn local_step_key(step : ProtocolLocalStepProjection) -> String {
  key_part(step.application_id) +
  key_part(step.asset_id) +
  key_part(step.protocol_id) +
  key_part(step.role) +
  key_part(step.local_step_index.to_string()) +
  key_part(step.global_step_index.to_string()) +
  key_part(step.direction) +
  key_part(step.device_id) +
  key_part(step.trace_node_id) +
  key_part(step.peer_role) +
  key_part(step.peer_device_id) +
  key_part(step.label) +
  key_part(step.object_id) +
  key_part(bool_text(step.monitor_binding_ready)) +
  key_part(step.status)
}

///|
fn issue_key(issue : ProtocolSessionCapabilityIssue) -> String {
  key_part(issue.code) +
  key_part(issue.target_kind) +
  key_part(issue.target_id) +
  key_part(issue.message)
}

///|
fn session_target_id(application_id : String, asset_id : String) -> String {
  key_part(display_id(application_id)) + key_part(display_id(asset_id))
}

///|
fn role_target_id(
  application_id : String,
  asset_id : String,
  role : String,
) -> String {
  session_target_id(application_id, asset_id) + key_part(display_id(role))
}

///|
fn edge_target_id(
  application_id : String,
  asset_id : String,
  step_index : Int,
) -> String {
  session_target_id(application_id, asset_id) + key_part(step_index.to_string())
}

///|
fn protocol_role_bindings_key(
  bindings : ArrayView[@project.ProtocolRoleBinding],
) -> String {
  let keys = bindings.map(binding => {
    key_part(binding.protocol_asset_id) +
    key_part(binding.role) +
    key_part(binding.device_id)
  })
  keys.sort_by((left, right) => left.compare(right))
  keys.join("")
}

///|
fn sorted_strings_key(values : ArrayView[String]) -> String {
  let sorted = values.to_owned()
  sorted.sort_by((left, right) => left.compare(right))
  let mut out = ""
  for value in sorted {
    out += key_part(value)
  }
  out
}

///|
fn strings_in_order_key(values : ArrayView[String]) -> String {
  let mut out = ""
  for value in values {
    out += key_part(value)
  }
  out
}

///|
fn unique_strings_sorted(values : ArrayView[String]) -> Array[String] {
  let sorted = values.to_owned()
  sorted.sort_by((left, right) => left.compare(right))
  unique_strings(sorted)
}

///|
fn unique_strings(values : ArrayView[String]) -> Array[String] {
  let out : Array[String] = []
  for value in values {
    if out.is_empty() || out[out.length() - 1] != value {
      out.push(value)
    }
  }
  out
}

///|
fn count_string(values : ArrayView[String], expected : String) -> Int {
  values.filter(value => value == expected).length()
}

///|
fn optional_int64_text(value : Int64?) -> String {
  match value {
    Some(number) => number.to_string()
    None => ""
  }
}

///|
fn positive(value : Int64?) -> Bool {
  match value {
    Some(number) => number > 0L
    None => false
  }
}

///|
fn valid_optional_positive_int64(text : String) -> Bool {
  text.length() == 0 || positive_decimal(text)
}

///|
fn positive_decimal(text : String) -> Bool {
  guard decimal_int64(text) is Some(value) else { return false }
  value > 0L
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
fn key_part(value : String) -> String {
  value.length().to_string() + ":" + value + "|"
}

///|
fn display_id(value : String) -> String {
  if value.length() == 0 {
    "<empty>"
  } else {
    value
  }
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
