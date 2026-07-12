///|
fn protocol_manifest_has_issue(
  assessment : WorkbenchProtocolAdapterManifestRegistryAssessment,
  code : String,
) -> Bool {
  assessment.issues.any(issue => issue.code == code)
}

///|
fn protocol_project_binding_has_issue(
  assessment : WorkbenchProtocolAdapterManifestRegistryAssessment,
  code : String,
) -> Bool {
  assessment.binding_issues.any(issue => issue.code == code)
}

///|
fn protocol_shadow_adapter_manifest() -> WorkbenchProtocolAdapterManifest {
  {
    schema: "isoproject.protocol-runtime-adapter-manifest.v1",
    version: 1,
    manifest_id: "cia402-shadow-runtime-adapter",
    provider_id: "mokomoking2501/fieldbus_core/cia402_shadow_scenario_loop",
    manifest_digest: "",
    mappings: [protocol_mapping_shadow_definition()],
  }.with_computed_digest()
}

///|
fn protocol_multi_session_adapter_manifest() -> WorkbenchProtocolAdapterManifest {
  {
    schema: "isoproject.protocol-runtime-adapter-manifest.v1",
    version: 1,
    manifest_id: "cia402-dual-session-runtime-adapter",
    provider_id: "mokomoking2501/fieldbus_core/cia402_multi_session_loop",
    manifest_digest: "",
    mappings: [
      cia402_axis_authority_mapping_definition(),
      protocol_mapping_shadow_definition(),
    ],
  }.with_computed_digest()
}

///|
fn protocol_project_bound_to_manifest(
  project : @project.IsoProject,
  manifest : WorkbenchProtocolAdapterManifest,
) -> @project.IsoProject {
  let provider_slot_id = "manifest-test-provider"
  {
    ..project,
    libraries: {
      ..project.libraries,
      provider_slots: project.libraries.provider_slots +
      [
        @project.ProviderSlot::make(
          id=provider_slot_id,
          provider_id=manifest.provider_id,
          package_id="mokomoking2501/fieldbus_core",
          descriptor_path="fieldbus_core/manifest_test_provider",
        ),
      ],
      protocol_adapter_bindings: manifest.mappings.map(mapping => {
        @project.ProtocolAdapterBinding::make(
          id="binding-" + mapping.id,
          application_id=mapping.application_id,
          protocol_asset_id=mapping.asset_id,
          provider_slot_id~,
          manifest_id=manifest.manifest_id,
          provider_id=manifest.provider_id,
          source_adapter_id=mapping.source_adapter_id,
          manifest_digest=manifest.manifest_digest,
        )
      }),
    },
  }
}

///|
fn protocol_second_provider_adapter_manifest() -> WorkbenchProtocolAdapterManifest {
  let source = protocol_shadow_adapter_manifest()
  {
    ..source,
    manifest_id: "cia402-shadow-provider-runtime-adapter",
    provider_id: "mokomoking2501/fieldbus_core/cia402_shadow_provider",
    mappings: source.mappings.map(mapping => {
      ..mapping,
      rules: mapping.rules.map(rule => {
        ..rule,
        source_label: "shadow." + rule.source_label,
      }),
    }),
  }.with_computed_digest()
}

///|
fn protocol_dual_provider_project(
  second : WorkbenchProtocolAdapterManifest,
) -> @project.IsoProject {
  let base = protocol_mapping_multi_session_project()
  let first_binding = base.libraries.protocol_adapter_bindings.filter(binding => {
      binding.application_id == "axis-control"
    })[0]
  {
    ..base,
    libraries: {
      ..base.libraries,
      provider_slots: base.libraries.provider_slots +
      [
        @project.ProviderSlot::make(
          id="cia402-shadow-provider",
          provider_id=second.provider_id,
          package_id="mokomoking2501/fieldbus_core",
          descriptor_path="fieldbus_core/cia402_shadow_provider",
        ),
      ],
      protocol_adapter_bindings: [
        first_binding,
        @project.ProtocolAdapterBinding::make(
          id="axis-shadow-cia402-provider-binding",
          application_id="axis-shadow-control",
          protocol_asset_id="cia402-shadow-session",
          provider_slot_id="cia402-shadow-provider",
          manifest_id=second.manifest_id,
          provider_id=second.provider_id,
          source_adapter_id="cia402-shadow-deterministic-runner",
          manifest_digest=second.manifest_digest,
        ),
      ],
    },
  }
}

///|
test "default provider manifest parses digests and compiles E14 provenance" {
  let manifest = cia402_protocol_runtime_adapter_manifest()
  guard parse_workbench_protocol_adapter_manifest(manifest.to_json_text())
    is Some(parsed) else {
    fail("default provider manifest did not parse")
  }
  assert_true(parsed == manifest)
  assert_eq(
    parsed.manifest_digest,
    workbench_protocol_adapter_manifest_digest(parsed),
  )
  let assessment = compile_workbench_protocol_adapter_manifest_registry(
    @project.iso_project_fixture(),
    project_revision=4,
  )
  assert_eq(assessment.status, "valid")
  assert_eq(assessment.project_revision, 4)
  assert_eq(assessment.manifest_count, 1)
  assert_eq(assessment.decoded_manifest_count, 1)
  assert_eq(assessment.valid_manifest_count, 1)
  assert_eq(assessment.provider_count, 1)
  assert_eq(assessment.mapping_count, 1)
  assert_eq(assessment.mapping_rule_count, 9)
  assert_true(assessment.binding_digest.length() > 0)
  assert_eq(assessment.binding_count, 1)
  assert_eq(assessment.valid_binding_count, 1)
  assert_eq(assessment.invalid_binding_count, 0)
  assert_eq(assessment.binding_issue_count, 0)
  assert_eq(assessment.bindings[0].id, "axis-control-cia402-runtime-adapter")
  assert_eq(assessment.issue_count, 0)
  assert_eq(assessment.catalog.mapping_count, 1)
  assert_eq(
    assessment.catalog.plans[0].manifest_id,
    "cia402-deterministic-runtime-adapter",
  )
  assert_eq(
    assessment.catalog.plans[0].manifest_provider_id,
    "mokomoking2501/fieldbus_core/cia402_scenario_loop",
  )
  assert_eq(
    assessment.catalog.plans[0].manifest_digest,
    manifest.manifest_digest,
  )
  assert_eq(
    assessment.catalog.plans[0].project_binding_id,
    "axis-control-cia402-runtime-adapter",
  )
  assert_eq(
    assessment.catalog.plans[0].provider_slot_id,
    "cia402-scenario-provider",
  )
  assert_true(assessment.passes_no_live_boundary())
}

///|
test "manifest canonical digest ignores declaration order but covers content" {
  let source = protocol_multi_session_adapter_manifest()
  let reversed_mappings = source.mappings
    .rev()
    .map(mapping => { ..mapping, rules: mapping.rules.rev() })
  let reordered = { ..source, mappings: reversed_mappings }.with_computed_digest()
  assert_eq(reordered.manifest_digest, source.manifest_digest)
  let changed = {
    ..source,
    mappings: source.mappings.map(mapping => {
      if mapping.id == "axis-control-cia402-axis-authority" {
        {
          ..mapping,
          terminal_epoch_policy: mapping.terminal_epoch_policy + ";changed",
        }
      } else {
        mapping.copy()
      }
    }),
  }.with_computed_digest()
  assert_true(changed.manifest_digest != source.manifest_digest)
}

///|
test "manifest parser rejects unknown fields at every schema level" {
  let text = cia402_protocol_runtime_adapter_manifest().to_json_text()
  let unknown_root = text.replace(
    old="\"version\":1,",
    new="\"version\":1,\"unknown_root\":true,",
  )
  assert_true(parse_workbench_protocol_adapter_manifest(unknown_root) is None)
  let unknown_mapping = text.replace(
    old="\"application_id\":\"axis-control\",",
    new="\"application_id\":\"axis-control\",\"unknown_mapping\":true,",
  )
  assert_true(
    parse_workbench_protocol_adapter_manifest(unknown_mapping) is None,
  )
  let unknown_rule = text.replace(
    old="\"source_direction\":\"tx\",",
    new="\"source_direction\":\"tx\",\"unknown_rule\":true,",
  )
  assert_true(parse_workbench_protocol_adapter_manifest(unknown_rule) is None)
}

///|
test "one provider manifest compiles two project sessions independently" {
  let manifest = protocol_multi_session_adapter_manifest()
  let registry = WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
    manifest.to_json_text(),
  )
  let assessment = compile_workbench_protocol_adapter_manifest_registry(
    protocol_project_bound_to_manifest(
      protocol_mapping_multi_session_project(),
      manifest,
    ),
    project_revision=2,
    registry~,
  )
  assert_eq(assessment.status, "valid")
  assert_eq(assessment.manifest_count, 1)
  assert_eq(assessment.provider_count, 1)
  assert_eq(assessment.mapping_count, 2)
  assert_eq(assessment.mapping_rule_count, 18)
  assert_eq(assessment.catalog.project_session_count, 2)
  assert_eq(assessment.catalog.ready_mapping_count, 2)
  assert_true(
    assessment.catalog.plans.all(plan => {
      plan.manifest_id == manifest.manifest_id &&
      plan.manifest_provider_id == manifest.provider_id &&
      plan.manifest_digest == manifest.manifest_digest &&
      plan.project_binding_id.length() > 0 &&
      plan.provider_slot_id == "manifest-test-provider"
    }),
  )
  assert_true(assessment.passes_no_live_boundary())
}

///|
test "two project sessions select two provider manifests canonically" {
  let first = cia402_protocol_runtime_adapter_manifest()
  let second = protocol_second_provider_adapter_manifest()
  let project = protocol_dual_provider_project(second)
  let registry = WorkbenchProtocolAdapterManifestRegistry::new()
    .with_manifest_text(first.to_json_text())
    .with_manifest_text(second.to_json_text())
  let assessment = compile_workbench_protocol_adapter_manifest_registry(
    project,
    project_revision=3,
    registry~,
  )
  assert_eq(assessment.status, "valid")
  assert_eq(assessment.manifest_count, 2)
  assert_eq(assessment.provider_count, 2)
  assert_eq(assessment.binding_count, 2)
  assert_eq(assessment.valid_binding_count, 2)
  assert_eq(assessment.binding_issue_count, 0)
  assert_eq(assessment.catalog.mapping_count, 2)
  assert_eq(assessment.catalog.ready_mapping_count, 2)
  assert_true(
    assessment.catalog.plans.any(plan => {
      plan.manifest_id == first.manifest_id &&
      plan.manifest_provider_id == first.provider_id &&
      plan.project_binding_id.length() > 0 &&
      plan.provider_slot_id == "cia402-scenario-provider"
    }),
  )
  assert_true(
    assessment.catalog.plans.any(plan => {
      plan.manifest_id == second.manifest_id &&
      plan.manifest_provider_id == second.provider_id &&
      plan.project_binding_id.length() > 0 &&
      plan.provider_slot_id == "cia402-shadow-provider"
    }),
  )
  let reversed_project = {
    ..project,
    libraries: {
      ..project.libraries,
      protocol_adapter_bindings: project.libraries.protocol_adapter_bindings.rev(),
    },
  }
  let reversed = compile_workbench_protocol_adapter_manifest_registry(
    reversed_project,
    project_revision=3,
    registry=WorkbenchProtocolAdapterManifestRegistry::new()
      .with_manifest_text(second.to_json_text())
      .with_manifest_text(first.to_json_text()),
  )
  assert_eq(reversed.binding_digest, assessment.binding_digest)
  assert_eq(reversed.registry_digest, assessment.registry_digest)
  assert_true(reversed.passes_no_live_boundary())
  assert_true(assessment.passes_no_live_boundary())
}

///|
test "project adapter bindings reject missing duplicate stale and mismatched identity" {
  let base = @project.iso_project_fixture()
  let manifest = cia402_protocol_runtime_adapter_manifest()
  let registry = WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
    manifest.to_json_text(),
  )
  let missing = compile_workbench_protocol_adapter_manifest_registry(
    { ..base, libraries: { ..base.libraries, protocol_adapter_bindings: [] } },
    registry~,
  )
  assert_true(
    protocol_project_binding_has_issue(
      missing, "missing-protocol-adapter-binding",
    ),
  )
  assert_true(
    protocol_project_binding_has_issue(
      missing, "unbound-provider-manifest-mapping",
    ),
  )
  let binding = base.libraries.protocol_adapter_bindings[0]
  let duplicate = compile_workbench_protocol_adapter_manifest_registry(
    {
      ..base,
      libraries: {
        ..base.libraries,
        protocol_adapter_bindings: [
          binding,
          { ..binding, id: "duplicate-binding" },
        ],
      },
    },
    registry~,
  )
  assert_true(
    protocol_project_binding_has_issue(
      duplicate, "ambiguous-protocol-adapter-binding",
    ),
  )
  assert_true(
    protocol_project_binding_has_issue(
      duplicate, "duplicate-project-adapter-mapping-selection",
    ),
  )
  let stale = compile_workbench_protocol_adapter_manifest_registry(
    {
      ..base,
      libraries: {
        ..base.libraries,
        protocol_adapter_bindings: [
          { ..binding, manifest_digest: "stale-manifest-digest" },
        ],
      },
    },
    registry~,
  )
  assert_true(
    protocol_project_binding_has_issue(
      stale, "stale-project-adapter-manifest-digest",
    ),
  )
  let provider_mismatch = compile_workbench_protocol_adapter_manifest_registry(
    {
      ..base,
      libraries: {
        ..base.libraries,
        protocol_adapter_bindings: [
          {
            ..binding,
            provider_id: "mokomoking2501/fieldbus_core/wrong_provider",
          },
        ],
      },
    },
    registry~,
  )
  assert_true(
    protocol_project_binding_has_issue(
      provider_mismatch, "protocol-adapter-provider-mismatch",
    ),
  )
  assert_true(
    protocol_project_binding_has_issue(
      provider_mismatch, "cross-provider-manifest-identity-mismatch",
    ),
  )
  let wrong_adapter = compile_workbench_protocol_adapter_manifest_registry(
    {
      ..base,
      libraries: {
        ..base.libraries,
        protocol_adapter_bindings: [
          { ..binding, source_adapter_id: "unknown-adapter" },
        ],
      },
    },
    registry~,
  )
  assert_true(
    protocol_project_binding_has_issue(
      wrong_adapter, "unknown-project-source-adapter",
    ),
  )
  for
    assessment in [missing, duplicate, stale, provider_mismatch, wrong_adapter] {
    assert_eq(assessment.status, "invalid")
    assert_true(assessment.passes_no_live_boundary())
  }
}

///|
test "registry rejects malformed schema version digest and terminal policy" {
  let malformed = compile_workbench_protocol_adapter_manifest_registry(
    @project.iso_project_fixture(),
    registry=WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
      "{",
    ),
  )
  assert_true(protocol_manifest_has_issue(malformed, "invalid-manifest-json"))
  assert_true(malformed.passes_no_live_boundary())

  let source = cia402_protocol_runtime_adapter_manifest()
  let unsupported = {
    ..source,
    schema: "isoproject.protocol-runtime-adapter-manifest.v999",
    version: 999,
  }.with_computed_digest()
  let unsupported_assessment = compile_workbench_protocol_adapter_manifest_registry(
    @project.iso_project_fixture(),
    registry=WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
      unsupported.to_json_text(),
    ),
  )
  assert_true(
    protocol_manifest_has_issue(
      unsupported_assessment, "unsupported-manifest-schema",
    ),
  )
  assert_true(
    protocol_manifest_has_issue(
      unsupported_assessment, "unsupported-manifest-version",
    ),
  )

  let digest_mismatch = compile_workbench_protocol_adapter_manifest_registry(
    @project.iso_project_fixture(),
    registry=WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
      { ..source, manifest_digest: "tampered" }.to_json_text(),
    ),
  )
  assert_true(
    protocol_manifest_has_issue(digest_mismatch, "manifest-digest-mismatch"),
  )

  let incomplete = {
    ..source,
    mappings: source.mappings.map(mapping => {
      ..mapping,
      terminal_epoch_policy: "",
      rules: mapping.rules.filter(rule => rule.classification != "terminal"),
    }),
  }.with_computed_digest()
  let incomplete_assessment = compile_workbench_protocol_adapter_manifest_registry(
    @project.iso_project_fixture(),
    registry=WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
      incomplete.to_json_text(),
    ),
  )
  assert_true(
    protocol_manifest_has_issue(
      incomplete_assessment, "incomplete-manifest-terminal-policy",
    ),
  )
  assert_true(
    protocol_manifest_has_issue(
      incomplete_assessment, "incomplete-manifest-terminal-rule",
    ),
  )
}

///|
test "registry rejects duplicate manifest mapping rule and selector declarations" {
  let source = cia402_protocol_runtime_adapter_manifest()
  let mapping = source.mappings[0]
  let duplicate_rules = mapping.rules.copy()
  duplicate_rules.push(mapping.rules[0])
  let duplicated = {
    ..source,
    mappings: [{ ..mapping, rules: duplicate_rules }, mapping.copy()],
  }.with_computed_digest()
  let assessment = compile_workbench_protocol_adapter_manifest_registry(
    @project.iso_project_fixture(),
    registry=WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
      duplicated.to_json_text(),
    ),
  )
  assert_true(
    protocol_manifest_has_issue(assessment, "duplicate-manifest-mapping-id"),
  )
  assert_true(
    protocol_manifest_has_issue(assessment, "duplicate-manifest-rule-id"),
  )
  assert_true(
    protocol_manifest_has_issue(assessment, "duplicate-manifest-selector"),
  )
  assert_true(assessment.passes_no_live_boundary())
}

///|
test "registry rejects cross manifest provider adapter rule and selector conflicts" {
  let source = cia402_protocol_runtime_adapter_manifest()
  let shadow = protocol_shadow_adapter_manifest()
  let conflicting_mapping = {
    ..shadow.mappings[0],
    id: source.mappings[0].id,
    source_adapter_id: source.mappings[0].source_adapter_id,
    rules: source.mappings[0].rules.copy(),
  }
  let conflicting = {
    ..shadow,
    provider_id: source.provider_id,
    mappings: [conflicting_mapping],
  }.with_computed_digest()
  let assessment = compile_workbench_protocol_adapter_manifest_registry(
    protocol_mapping_multi_session_project(),
    registry=WorkbenchProtocolAdapterManifestRegistry::new()
      .with_manifest_text(source.to_json_text())
      .with_manifest_text(conflicting.to_json_text()),
  )
  assert_true(
    protocol_manifest_has_issue(assessment, "duplicate-manifest-provider"),
  )
  assert_true(
    protocol_manifest_has_issue(assessment, "cross-manifest-mapping-conflict"),
  )
  assert_true(
    protocol_manifest_has_issue(assessment, "cross-manifest-adapter-conflict"),
  )
  assert_true(
    protocol_manifest_has_issue(assessment, "cross-manifest-rule-conflict"),
  )
  assert_true(
    protocol_manifest_has_issue(assessment, "cross-manifest-selector-conflict"),
  )
  assert_true(assessment.passes_no_live_boundary())
}

///|
test "manifest compiler bridges unknown project targets into stable issues" {
  let source = cia402_protocol_runtime_adapter_manifest()
  let unknown = {
    ..source,
    mappings: source.mappings.map(mapping => {
      ..mapping,
      application_id: "missing-application",
    }),
  }.with_computed_digest()
  let assessment = compile_workbench_protocol_adapter_manifest_registry(
    protocol_project_bound_to_manifest(@project.iso_project_fixture(), unknown),
    registry=WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
      unknown.to_json_text(),
    ),
  )
  assert_eq(assessment.status, "invalid")
  assert_true(
    protocol_manifest_has_issue(assessment, "catalog-unknown-mapping-session"),
  )
  assert_true(
    protocol_manifest_has_issue(
      assessment, "catalog-unmapped-project-protocol-session",
    ),
  )
  assert_true(assessment.passes_no_live_boundary())
}

///|
test "manifest registry and assessment reads are defensive and canonical" {
  let source = protocol_multi_session_adapter_manifest()
  let registry = WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
    source.to_json_text(),
  )
  let texts = registry.texts()
  texts.clear()
  assert_eq(registry.texts().length(), 1)
  let first = compile_workbench_protocol_adapter_manifest_registry(
    protocol_project_bound_to_manifest(
      protocol_mapping_multi_session_project(),
      source,
    ),
    registry~,
  )
  let reordered_manifest = {
    ..source,
    mappings: source.mappings
    .rev()
    .map(mapping => { ..mapping, rules: mapping.rules.rev() }),
  }.with_computed_digest()
  let second = compile_workbench_protocol_adapter_manifest_registry(
    protocol_project_bound_to_manifest(
      protocol_mapping_multi_session_project(),
      reordered_manifest,
    ),
    registry=WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
      reordered_manifest.to_json_text(),
    ),
  )
  assert_eq(first.registry_digest, second.registry_digest)
  let copy = first.copy()
  copy.manifests.clear()
  copy.issues.clear()
  copy.bindings.clear()
  copy.binding_issues.clear()
  copy.catalog.plans.clear()
  assert_eq(first.manifests.length(), 1)
  assert_eq(first.bindings.length(), 2)
  assert_eq(first.catalog.plans.length(), 2)
  assert_true(first.passes_no_live_boundary())
}
