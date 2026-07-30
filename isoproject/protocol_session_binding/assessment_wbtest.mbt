///|
fn protocol_has_issue(
  assessment : ProtocolSessionCapabilityAssessment,
  code : String,
) -> Bool {
  assessment.issues.any(issue => issue.code == code)
}

///|
test "fixture protocol session resolves roles and Object Contract edges" {
  let assessment = assess_protocol_session_capabilities(
    @project.iso_project_fixture(),
  )
  assert_true(assessment.passes_static_boundary())
  assert_eq(assessment.status, "valid")
  assert_eq(assessment.session_binding_count, 1)
  assert_eq(assessment.resolved_session_count, 1)
  assert_eq(assessment.declared_role_count, 2)
  assert_eq(assessment.resolved_role_count, 2)
  assert_eq(assessment.message_edge_count, 4)
  assert_eq(assessment.compatible_edge_count, 4)
  assert_eq(assessment.projection_count, 2)
  assert_eq(assessment.ready_projection_count, 2)
  assert_eq(assessment.projected_step_count, 8)
  assert_eq(assessment.ready_local_step_count, 8)
  assert_true(assessment.projection_generated)
  assert_false(assessment.trace_source_verified)
  assert_true(
    assessment.projections.all(projection => {
      projection.trace_node_id == projection.device_id &&
      projection.status == "ready" &&
      projection.step_count == 4
    }),
  )
  assert_true(
    assessment.edges.all(edge => {
      assessment.local_steps
      .filter(step => {
        step.application_id == edge.application_id &&
        step.asset_id == edge.asset_id &&
        step.global_step_index == edge.step_index
      })
      .length() ==
      2
    }),
  )
  assert_eq(assessment.issue_count, 0)
}

///|
test "missing duplicate and unknown protocol role bindings are explicit" {
  let base = @project.iso_project_fixture()
  let application = base.applications[0]
  let missing = {
    ..base,
    applications: [
      {
        ..application,
        protocol_role_bindings: [application.protocol_role_bindings[0]],
      },
    ],
  }
  let missing_assessment = assess_protocol_session_capabilities(missing)
  assert_true(missing_assessment.passes_static_boundary())
  assert_true(
    protocol_has_issue(missing_assessment, "missing-protocol-role-binding"),
  )
  assert_eq(missing_assessment.unresolved_edge_count, 4)
  assert_eq(missing_assessment.projection_count, 2)
  assert_eq(missing_assessment.ready_projection_count, 0)
  assert_eq(missing_assessment.unresolved_projection_count, 2)
  assert_eq(missing_assessment.unresolved_local_step_count, 8)
  let duplicate = {
    ..base,
    applications: [
      {
        ..application,
        protocol_role_bindings: application.protocol_role_bindings +
        [application.protocol_role_bindings[0]],
      },
    ],
  }
  let duplicate_assessment = assess_protocol_session_capabilities(duplicate)
  assert_true(duplicate_assessment.passes_static_boundary())
  assert_true(
    protocol_has_issue(duplicate_assessment, "duplicate-protocol-role-binding"),
  )
  let unknown = {
    ..base,
    applications: [
      {
        ..application,
        protocol_role_bindings: application.protocol_role_bindings +
        [
          @project.ProtocolRoleBinding::make(
            protocol_asset_id="cia402-enable-fault-reset",
            role="observer",
            device_id="cell-0",
          ),
        ],
      },
    ],
  }
  let unknown_assessment = assess_protocol_session_capabilities(unknown)
  assert_true(unknown_assessment.passes_static_boundary())
  assert_true(
    protocol_has_issue(unknown_assessment, "unknown-protocol-role-binding"),
  )
}

///|
test "weak protocol role path makes every bounded message edge incompatible" {
  let base = @project.iso_project_fixture()
  let weak = {
    ..base.device_tree.devices[0],
    capabilities: Some(
      @project.LinkCapabilityVector::make(
        single_initiator=false,
        bounded_delay=false,
        total_order_delivery=false,
        partition_possible=true,
        clock_sync=@project.Causal,
      ),
    ),
  }
  let project = {
    ..base,
    device_tree: @project.DeviceTree::make(root_id=base.device_tree.root_id, devices=[
      weak,
      base.device_tree.devices[1],
    ]),
    tasks: [{ ..base.tasks[0], deadline_ns: None }],
  }
  let assessment = assess_protocol_session_capabilities(project)
  assert_true(assessment.passes_static_boundary())
  assert_eq(assessment.status, "invalid")
  assert_eq(assessment.incompatible_edge_count, 4)
  assert_true(
    protocol_has_issue(
      assessment, "protocol-bounded-message-on-unbounded-sender",
    ),
  )
  assert_true(
    protocol_has_issue(
      assessment, "protocol-bounded-message-on-unbounded-receiver",
    ),
  )
}

///|
test "message Object Contract authority constrains protocol sender role" {
  let base = @project.iso_project_fixture()
  let bad_protocol = try! @protocol.GlobalProtocol::linear(
    protocol_id="BadAuthority",
    interactions=[
      try! @protocol.Interaction::new(
        from=try! @protocol.role(name="drive"),
        to=try! @protocol.role(name="controller"),
        label="axis.target_position.command",
        contract_id=try! @contract.ContractId::new("axis.target_position"),
      ),
    ],
  )
  let catalog = ProtocolContractAssetCatalog::new().with_protocol(
    package_id="mokomoking2501/concord",
    symbol="axis_authority_protocol",
    protocol=bad_protocol,
  )
  let assessment = assess_protocol_session_capabilities(
    base,
    protocol_catalog=catalog,
  )
  assert_true(assessment.passes_static_boundary())
  assert_eq(assessment.incompatible_edge_count, 1)
  assert_true(
    protocol_has_issue(assessment, "protocol-message-authority-mismatch"),
  )
}

///|
test "protocol catalog resolution, defensive copy and invalid shape are explicit" {
  let base = @project.iso_project_fixture()
  let missing = assess_protocol_session_capabilities(
    base,
    protocol_catalog=ProtocolContractAssetCatalog::new(),
  )
  assert_true(missing.passes_static_boundary())
  assert_true(protocol_has_issue(missing, "unresolved-protocol-contract"))
  let duplicate = default_protocol_contract_asset_catalog().with_protocol(
    package_id="mokomoking2501/concord",
    symbol="axis_authority_protocol",
    protocol=@protocol.axis_authority_protocol(),
  )
  let ambiguous = assess_protocol_session_capabilities(
    base,
    protocol_catalog=duplicate,
  )
  assert_true(ambiguous.passes_static_boundary())
  assert_true(protocol_has_issue(ambiguous, "ambiguous-protocol-contract"))
  let source = @protocol.axis_authority_protocol()
  let copied_catalog = ProtocolContractAssetCatalog::new().with_protocol(
    package_id="mokomoking2501/concord",
    symbol="axis_authority_protocol",
    protocol=source,
  )
  let source_view = source.interactions()
  source_view.clear()
  let copied = assess_protocol_session_capabilities(
    base,
    protocol_catalog=copied_catalog,
  )
  assert_eq(copied.message_edge_count, 4)
  let invalid_catalog = ProtocolContractAssetCatalog::new().with_protocol(
    package_id="mokomoking2501/concord",
    symbol="axis_authority_protocol",
    protocol=try! @protocol.GlobalProtocol::new(
      protocol_id="empty",
      body=@protocol.ProtocolNode::end(),
    ),
  )
  let invalid = assess_protocol_session_capabilities(
    base,
    protocol_catalog=invalid_catalog,
  )
  assert_true(invalid.passes_static_boundary())
  assert_true(protocol_has_issue(invalid, "invalid-protocol-contract"))
}

///|
test "project protocol asset missing ambiguous and wrong kind are explicit" {
  let base = @project.iso_project_fixture()
  let protocol_asset = base.libraries.assets[2]
  let missing = {
    ..base,
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets.filter(asset => asset.id != protocol_asset.id),
      provider_slots=base.libraries.provider_slots,
    ),
  }
  assert_true(
    protocol_has_issue(
      assess_protocol_session_capabilities(missing),
      "missing-protocol-session-asset",
    ),
  )
  let wrong_kind = {
    ..base,
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets.map(asset => {
        if asset.id == protocol_asset.id {
          { ..asset, kind: @project.ObjectContractSet }
        } else {
          asset
        }
      }),
      provider_slots=base.libraries.provider_slots,
    ),
  }
  assert_true(
    protocol_has_issue(
      assess_protocol_session_capabilities(wrong_kind),
      "protocol-session-asset-kind-mismatch",
    ),
  )
  let ambiguous = {
    ..base,
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets + [protocol_asset],
      provider_slots=base.libraries.provider_slots,
    ),
  }
  assert_true(
    protocol_has_issue(
      assess_protocol_session_capabilities(ambiguous),
      "ambiguous-protocol-session-asset",
    ),
  )
}

///|
test "message object missing and cross-registry ambiguity are explicit" {
  let base = @project.iso_project_fixture()
  let missing_protocol = try! @protocol.GlobalProtocol::linear(
    protocol_id="MissingObject",
    interactions=[
      try! @protocol.Interaction::new(
        from=try! @protocol.role(name="controller"),
        to=try! @protocol.role(name="drive"),
        label="missing.object",
        contract_id=try! @contract.ContractId::new("missing.object"),
      ),
    ],
  )
  let missing = assess_protocol_session_capabilities(
    base,
    protocol_catalog=ProtocolContractAssetCatalog::new().with_protocol(
      package_id="mokomoking2501/concord",
      symbol="axis_authority_protocol",
      protocol=missing_protocol,
    ),
  )
  assert_true(protocol_has_issue(missing, "missing-protocol-message-object"))
  let duplicate_asset = @project.ProjectAssetRef::make(
    id="axis-object-contracts-copy",
    kind=@project.ObjectContractSet,
    package_id="mokomoking2501/isocontract-copy",
    symbol="axis_authority_contracts_copy",
    source_path="isocontract/contract-copy.mbt",
  )
  let application = base.applications[0]
  let ambiguous_project = {
    ..base,
    applications: [
      {
        ..application,
        object_set_assets: application.object_set_assets + [duplicate_asset.id],
      },
    ],
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets + [duplicate_asset],
      provider_slots=base.libraries.provider_slots,
    ),
  }
  let object_catalog = @object_binding.default_object_contract_asset_catalog().with_contract_set(
    package_id="mokomoking2501/isocontract-copy",
    symbol="axis_authority_contracts_copy",
    contract_set=@contract.axis_authority_contracts(),
  )
  let ambiguous = assess_protocol_session_capabilities(
    ambiguous_project,
    object_catalog~,
  )
  assert_true(
    protocol_has_issue(ambiguous, "ambiguous-protocol-message-object"),
  )
  assert_eq(ambiguous.unresolved_edge_count, 4)
}

///|
test "physical message requirement checks sender and receiver clocks" {
  let base = @project.iso_project_fixture()
  let objects = @contract.axis_authority_contracts()
    .contracts()
    .map(object => {
      try! @contract.ObjectContract::new(
        id=object.id(),
        kind=object.kind(),
        schema=object.schema(),
        constraints=object.constraints(),
        authority=object.authority(),
        temporal=try! @contract.TemporalPolicy::new(
          freshness_ns=object.temporal().freshness_ns().unwrap_or(1L),
          timeout_ns=object.temporal().timeout_ns().unwrap_or(1L),
          validity=object.temporal().validity(),
          timeout_action=object.temporal().timeout_action(),
          clock_requirement=@contract.PhysicalClock,
        ),
      )
    })
  let object_catalog = @object_binding.ObjectContractAssetCatalog::new().with_contract_set(
    package_id="mokomoking2501/isocontract",
    symbol="axis_authority_contracts",
    contract_set=try! @contract.ContractSet::new(objects),
  )
  let causal = {
    ..base.device_tree.devices[0],
    capabilities: Some(
      @project.LinkCapabilityVector::make(
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@project.Causal,
      ),
    ),
  }
  let changed = {
    ..base,
    device_tree: @project.DeviceTree::make(root_id=base.device_tree.root_id, devices=[
      causal,
      base.device_tree.devices[1],
    ]),
    tasks: [{ ..base.tasks[0], clock_domain: "sim" }],
  }
  let assessment = assess_protocol_session_capabilities(
    changed,
    object_catalog~,
  )
  assert_true(assessment.passes_static_boundary())
  assert_eq(assessment.incompatible_edge_count, 4)
  assert_true(
    protocol_has_issue(
      assessment, "protocol-physical-message-without-sender-sync",
    ),
  )
  assert_true(
    protocol_has_issue(
      assessment, "protocol-physical-message-without-receiver-sync",
    ),
  )
}

///|
test "length-prefixed protocol targets do not collide on delimiters" {
  let base = @project.iso_project_fixture()
  let protocol_asset = base.libraries.assets[2]
  let first_asset = { ..protocol_asset, id: "b|c" }
  let second_asset = { ..protocol_asset, id: "c" }
  let application = base.applications[0]
  let first_application = {
    ..application,
    id: "a",
    protocol_session_assets: [first_asset.id],
    protocol_role_bindings: [],
  }
  let second_application = {
    ..application,
    id: "a|b",
    protocol_session_assets: [second_asset.id],
    protocol_role_bindings: [],
  }
  let changed = {
    ..base,
    applications: [first_application, second_application],
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets + [first_asset, second_asset],
      provider_slots=base.libraries.provider_slots,
    ),
  }
  let assessment = assess_protocol_session_capabilities(changed)
  let missing = assessment.issues.filter(issue => {
    issue.code == "missing-protocol-role-binding"
  })
  let targets : Array[String] = []
  for issue in missing {
    assert_false(targets.contains(issue.target_id))
    targets.push(issue.target_id)
  }
  assert_eq(missing.length(), 4)
  assert_eq(targets.length(), 4)
  assert_true(assessment.passes_static_boundary())
}

///|
test "assessment is order independent and rejects derived or live flips" {
  let base = @project.iso_project_fixture()
  let application = base.applications[0]
  let reversed = {
    ..base,
    applications: [
      {
        ..application,
        protocol_role_bindings: application.protocol_role_bindings.rev(),
      },
    ],
    device_tree: @project.DeviceTree::make(
      root_id=base.device_tree.root_id,
      devices=base.device_tree.devices.rev(),
    ),
    libraries: @project.LibraryRegistry::make(
      assets=base.libraries.assets.rev(),
      provider_slots=base.libraries.provider_slots.rev(),
    ),
  }
  let first = assess_protocol_session_capabilities(base)
  let second = assess_protocol_session_capabilities(reversed)
  assert_eq(first.to_json_text(), second.to_json_text())
  assert_false({ ..first, compatible_edge_count: 99 }.passes_static_boundary())
  assert_false({ ..first, protocol_executed: true }.passes_static_boundary())
  assert_false(
    { ..first, trace_source_verified: true }.passes_static_boundary(),
  )
  let edges = first.edges.copy()
  edges[0] = { ..edges[0], requires_bounded_delay: false }
  assert_false({ ..first, edges, }.passes_static_boundary())
  let projections = first.projections.copy()
  projections[0] = { ..projections[0], trace_node_id: "wrong-device" }
  assert_false({ ..first, projections, }.passes_static_boundary())
  let local_steps = first.local_steps.copy()
  local_steps[0] = { ..local_steps[0], peer_role: "wrong-peer" }
  assert_false({ ..first, local_steps, }.passes_static_boundary())
  let shifted_steps = first.local_steps.copy()
  shifted_steps[0] = { ..shifted_steps[0], local_step_index: 99 }
  assert_false({ ..first, local_steps: shifted_steps }.passes_static_boundary())
}

///|
test "derived local steps are defensive across assessments" {
  let project = @project.iso_project_fixture()
  let first = assess_protocol_session_capabilities(project)
  first.local_steps.clear()
  let second = assess_protocol_session_capabilities(project)
  assert_eq(second.local_steps.length(), 8)
  assert_true(second.passes_static_boundary())
}
