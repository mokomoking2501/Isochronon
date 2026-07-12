///|
fn protocol_mapping_multi_session_project() -> @project.IsoProject {
  let base = @project.iso_project_fixture()
  let application = base.applications[0]
  let protocol_asset = base.libraries.assets.filter(asset => {
      asset.id == "cia402-enable-fault-reset"
    })[0]
  let shadow_asset = { ..protocol_asset, id: "cia402-shadow-session" }
  let shadow_application = {
    ..application,
    id: "axis-shadow-control",
    label: "Axis shadow control",
    protocol_session_assets: [shadow_asset.id],
    protocol_role_bindings: application.protocol_role_bindings.map(binding => {
      ..binding,
      protocol_asset_id: shadow_asset.id,
    }),
  }
  {
    ..base,
    applications: base.applications + [shadow_application],
    libraries: {
      ..base.libraries,
      assets: base.libraries.assets + [shadow_asset],
      protocol_adapter_bindings: base.libraries.protocol_adapter_bindings +
      [
        @project.ProtocolAdapterBinding::make(
          id="axis-shadow-cia402-runtime-adapter",
          application_id="axis-shadow-control",
          protocol_asset_id="cia402-shadow-session",
          provider_slot_id="cia402-scenario-provider",
          manifest_id="cia402-deterministic-runtime-adapter",
          provider_id="mokomoking2501/fieldbus_core/cia402_scenario_loop",
          source_adapter_id="cia402-shadow-deterministic-runner",
          manifest_digest="7748763689788634456:4831",
        ),
      ],
    },
  }
}

///|
fn protocol_mapping_shadow_definition() -> WorkbenchProtocolMappingDefinition {
  let source = cia402_axis_authority_mapping_definition()
  {
    ..source,
    id: "axis-shadow-cia402-axis-authority",
    application_id: "axis-shadow-control",
    asset_id: "cia402-shadow-session",
    source_adapter_id: "cia402-shadow-deterministic-runner",
    source_session_namespace: "cia402-shadow",
    rules: source.rules.map(rule => { ..rule, id: "shadow-" + rule.id }),
  }
}

///|
fn protocol_mapping_multi_session_catalog() -> WorkbenchProtocolMappingCatalog {
  WorkbenchProtocolMappingCatalog::new()
  .with_mapping(cia402_axis_authority_mapping_definition())
  .with_mapping(protocol_mapping_shadow_definition())
}

///|
fn catalog_has_issue(
  assessment : WorkbenchProtocolMappingCatalogAssessment,
  code : String,
) -> Bool {
  assessment.issues.any(issue => issue.code == code)
}

///|
test "default protocol runtime mapping catalog compiles exactly one session" {
  let assessment = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    project_revision=3,
  )
  assert_eq(assessment.status, "valid")
  assert_eq(assessment.project_revision, 3)
  assert_eq(assessment.project_session_count, 1)
  assert_eq(assessment.mapped_session_count, 1)
  assert_eq(assessment.mapping_count, 1)
  assert_eq(assessment.ready_mapping_count, 1)
  assert_eq(assessment.mapping_rule_count, 9)
  assert_eq(assessment.issue_count, 0)
  assert_eq(assessment.plans[0].expected_global_edge_count, 4)
  assert_eq(assessment.plans[0].covered_global_edge_count, 4)
  assert_eq(assessment.plans[0].projection_count, 2)
  assert_eq(
    assessment.plans[0].source_session_prefix,
    "cia402-project-3-session-",
  )
  assert_true(assessment.passes_no_live_boundary())
}

///|
test "two project protocol sessions compile to independent explicit mappings" {
  let assessment = compile_workbench_protocol_mapping_catalog(
    protocol_mapping_multi_session_project(),
    project_revision=2,
    catalog=protocol_mapping_multi_session_catalog(),
  )
  assert_eq(assessment.status, "valid")
  assert_eq(assessment.project_session_count, 2)
  assert_eq(assessment.mapped_session_count, 2)
  assert_eq(assessment.unmapped_session_count, 0)
  assert_eq(assessment.mapping_count, 2)
  assert_eq(assessment.ready_mapping_count, 2)
  assert_eq(assessment.mapping_rule_count, 18)
  assert_true(
    assessment.plans.any(plan => {
      plan.id == "axis-shadow-cia402-axis-authority" &&
      plan.application_id == "axis-shadow-control" &&
      plan.asset_id == "cia402-shadow-session" &&
      plan.source_adapter_id == "cia402-shadow-deterministic-runner" &&
      plan.source_session_prefix == "cia402-shadow-project-2-session-"
    }),
  )
  assert_true(assessment.passes_no_live_boundary())
}

///|
test "catalog rejects duplicate selector and missing or duplicate edge coverage" {
  let source = cia402_axis_authority_mapping_definition()
  let duplicate_selector_rules = source.rules.copy()
  let first = duplicate_selector_rules[0]
  let second = duplicate_selector_rules[1]
  duplicate_selector_rules[1] = {
    ..second,
    source_label: first.source_label,
    source_direction: first.source_direction,
    source_payload_digest: first.source_payload_digest,
  }
  let duplicate_selector = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolMappingCatalog::new().with_mapping({
      ..source,
      rules: duplicate_selector_rules,
    }),
  )
  assert_eq(duplicate_selector.status, "invalid")
  assert_true(
    catalog_has_issue(duplicate_selector, "duplicate-source-selector"),
  )

  let missing_edge = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolMappingCatalog::new().with_mapping({
      ..source,
      rules: source.rules.filter(rule => rule.global_step_index != 2),
    }),
  )
  assert_true(catalog_has_issue(missing_edge, "missing-global-edge-mapping"))

  let duplicate_edge_rules = source.rules.copy()
  duplicate_edge_rules.push({
    ..source.rules[0],
    id: "edge-0-enable-duplicate",
    source_label: "cia402.controlword.write.duplicate",
  })
  let duplicate_edge = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolMappingCatalog::new().with_mapping({
      ..source,
      rules: duplicate_edge_rules,
    }),
  )
  assert_true(
    catalog_has_issue(duplicate_edge, "duplicate-global-edge-mapping"),
  )
  assert_true(duplicate_edge.passes_no_live_boundary())
}

///|
test "catalog rejects unknown session protocol role device and terminal policy" {
  let source = cia402_axis_authority_mapping_definition()
  let unknown_session = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolMappingCatalog::new().with_mapping({
      ..source,
      application_id: "missing-application",
    }),
  )
  assert_true(catalog_has_issue(unknown_session, "unknown-mapping-session"))
  assert_true(
    catalog_has_issue(unknown_session, "unmapped-project-protocol-session"),
  )

  let wrong_protocol = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolMappingCatalog::new().with_mapping({
      ..source,
      protocol_id: "WrongProtocol",
    }),
  )
  assert_true(catalog_has_issue(wrong_protocol, "mapping-protocol-id-mismatch"))

  let wrong_object_rules = source.rules.copy()
  wrong_object_rules[0] = {
    ..wrong_object_rules[0],
    object_id: "unknown.object",
  }
  let wrong_object = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolMappingCatalog::new().with_mapping({
      ..source,
      rules: wrong_object_rules,
    }),
  )
  assert_true(catalog_has_issue(wrong_object, "mapping-object-mismatch"))

  let wrong_endpoint_rules = source.rules.copy()
  wrong_endpoint_rules[0] = {
    ..wrong_endpoint_rules[0],
    from_role: "unknown-controller",
    from_device_id: "unknown-device",
  }
  let wrong_endpoint = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolMappingCatalog::new().with_mapping({
      ..source,
      rules: wrong_endpoint_rules,
    }),
  )
  assert_true(catalog_has_issue(wrong_endpoint, "unknown-from-role"))
  assert_true(catalog_has_issue(wrong_endpoint, "unknown-from-device"))
  assert_true(
    catalog_has_issue(wrong_endpoint, "mapping-from-endpoint-mismatch"),
  )

  let missing_policy = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolMappingCatalog::new().with_mapping({
      ..source,
      terminal_epoch_policy: "",
    }),
  )
  assert_true(
    catalog_has_issue(missing_policy, "missing-terminal-epoch-policy"),
  )
  assert_true(missing_policy.passes_no_live_boundary())
}

///|
test "catalog rejects terminal cardinality ambiguous target and cross session leakage" {
  let source = cia402_axis_authority_mapping_definition()
  let no_terminal = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolMappingCatalog::new().with_mapping({
      ..source,
      rules: source.rules.filter(rule => rule.classification != "terminal"),
    }),
  )
  assert_true(catalog_has_issue(no_terminal, "terminal-rule-cardinality"))

  let duplicate_target = compile_workbench_protocol_mapping_catalog(
    @project.iso_project_fixture(),
    catalog=WorkbenchProtocolMappingCatalog::new()
      .with_mapping(source)
      .with_mapping({
        ..source,
        id: "duplicate-target",
        source_adapter_id: "other-adapter",
        source_session_namespace: "other",
      }),
  )
  assert_true(catalog_has_issue(duplicate_target, "duplicate-session-mapping"))
  assert_true(
    catalog_has_issue(duplicate_target, "ambiguous-project-protocol-session"),
  )

  let shadow = protocol_mapping_shadow_definition()
  let leakage = compile_workbench_protocol_mapping_catalog(
    protocol_mapping_multi_session_project(),
    catalog=WorkbenchProtocolMappingCatalog::new()
      .with_mapping(source)
      .with_mapping({ ..shadow, source_adapter_id: source.source_adapter_id }),
  )
  assert_true(catalog_has_issue(leakage, "ambiguous-source-adapter"))
  assert_true(catalog_has_issue(leakage, "cross-session-selector-leakage"))
  assert_true(leakage.passes_no_live_boundary())
}

///|
test "catalog and assessment reads are defensive" {
  let catalog = protocol_mapping_multi_session_catalog()
  let entries = catalog.entries()
  entries[0].rules.clear()
  assert_eq(catalog.entries()[0].rules.length(), 9)

  let assessment = compile_workbench_protocol_mapping_catalog(
    protocol_mapping_multi_session_project(),
    catalog~,
  )
  let copy = assessment.copy()
  copy.plans[0].rules.clear()
  copy.plans.clear()
  copy.issues.clear()
  assert_eq(assessment.plans.length(), 2)
  assert_eq(assessment.mapping_rule_count, 18)
  assert_true(assessment.passes_no_live_boundary())
  let reordered = { ..assessment, plans: assessment.plans.rev() }
  assert_false(reordered.passes_no_live_boundary())
}
