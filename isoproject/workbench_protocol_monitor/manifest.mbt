///|
/// Parse and compile provider-owned runtime adapter manifests without I/O.

///|
priv struct ParsedProtocolAdapterManifest {
  source_index : Int
  manifest : WorkbenchProtocolAdapterManifest
  canonical_digest : String
}

///|
pub fn parse_workbench_protocol_adapter_manifest(
  text : String,
) -> WorkbenchProtocolAdapterManifest? {
  let json = @json.parse(text[:]) catch { _ => return None }
  if !protocol_adapter_manifest_json_shape_valid(json) {
    return None
  }
  Some(@json.from_json(json)) catch {
    _ => None
  }
}

///|
fn protocol_adapter_manifest_json_shape_valid(json : Json) -> Bool {
  guard json is Object(root) else { return false }
  if !manifest_object_has_exact_keys(root, [
      "schema", "version", "manifest_id", "provider_id", "manifest_digest", "mappings",
    ]) {
    return false
  }
  guard root.get("mappings") is Some(Array(mappings)) else { return false }
  for mapping_json in mappings {
    guard mapping_json is Object(mapping) else { return false }
    if !manifest_object_has_exact_keys(mapping, [
        "id", "application_id", "asset_id", "protocol_id", "source_adapter_id", "source_session_namespace",
        "terminal_epoch_policy", "rules",
      ]) {
      return false
    }
    guard mapping.get("rules") is Some(Array(rules)) else { return false }
    for rule_json in rules {
      guard rule_json is Object(rule) else { return false }
      if !manifest_object_has_optional_key(
          rule,
          [
            "id", "source_label", "source_direction", "classification", "global_step_index",
            "protocol_label", "object_id", "from_role", "from_device_id", "to_role",
            "to_device_id", "terminal_label", "reason",
          ],
          "source_payload_digest",
        ) {
        return false
      }
    }
  }
  true
}

///|
fn manifest_object_has_exact_keys(
  object : Map[String, Json],
  keys : ArrayView[String],
) -> Bool {
  object.length() == keys.length() &&
  keys.all(key => object.get(key) is Some(_))
}

///|
fn manifest_object_has_optional_key(
  object : Map[String, Json],
  required_keys : ArrayView[String],
  optional_key : String,
) -> Bool {
  let optional_count = if object.get(optional_key) is Some(_) { 1 } else { 0 }
  object.length() == required_keys.length() + optional_count &&
  required_keys.all(key => object.get(key) is Some(_))
}

///|
pub fn workbench_protocol_adapter_manifest_digest(
  manifest : WorkbenchProtocolAdapterManifest,
) -> String {
  manifest_deterministic_digest(
    workbench_protocol_adapter_manifest_canonical_text(manifest),
    5_510,
  )
}

///|
pub fn WorkbenchProtocolAdapterManifest::with_computed_digest(
  self : WorkbenchProtocolAdapterManifest,
) -> WorkbenchProtocolAdapterManifest {
  { ..self, manifest_digest: workbench_protocol_adapter_manifest_digest(self) }
}

///|
pub fn workbench_protocol_adapter_manifest_canonical_text(
  manifest : WorkbenchProtocolAdapterManifest,
) -> String {
  let builder = StringBuilder::new()
  manifest_write_field(builder, "schema", manifest.schema)
  manifest_write_field(builder, "version", manifest.version.to_string())
  manifest_write_field(builder, "manifest_id", manifest.manifest_id)
  manifest_write_field(builder, "provider_id", manifest.provider_id)
  let mappings = manifest.mappings.map(mapping => mapping.copy())
  mappings.sort_by((left, right) => {
    manifest_mapping_key(left).compare(manifest_mapping_key(right))
  })
  manifest_write_field(builder, "mapping_count", mappings.length().to_string())
  for mapping in mappings {
    manifest_write_field(builder, "mapping.id", mapping.id)
    manifest_write_field(
      builder,
      "mapping.application_id",
      mapping.application_id,
    )
    manifest_write_field(builder, "mapping.asset_id", mapping.asset_id)
    manifest_write_field(builder, "mapping.protocol_id", mapping.protocol_id)
    manifest_write_field(
      builder,
      "mapping.source_adapter_id",
      mapping.source_adapter_id,
    )
    manifest_write_field(
      builder,
      "mapping.source_session_namespace",
      mapping.source_session_namespace,
    )
    manifest_write_field(
      builder,
      "mapping.terminal_epoch_policy",
      mapping.terminal_epoch_policy,
    )
    let rules = mapping.rules.copy()
    rules.sort_by((left, right) => {
      manifest_rule_key(left).compare(manifest_rule_key(right))
    })
    manifest_write_field(
      builder,
      "mapping.rule_count",
      rules.length().to_string(),
    )
    for rule in rules {
      manifest_write_field(builder, "rule.id", rule.id)
      manifest_write_field(builder, "rule.source_label", rule.source_label)
      manifest_write_field(
        builder,
        "rule.source_direction",
        rule.source_direction,
      )
      manifest_write_field(
        builder,
        "rule.source_payload_digest",
        match rule.source_payload_digest {
          Some(value) => "some:" + value.to_string()
          None => "none"
        },
      )
      manifest_write_field(builder, "rule.classification", rule.classification)
      manifest_write_field(
        builder,
        "rule.global_step_index",
        rule.global_step_index.to_string(),
      )
      manifest_write_field(builder, "rule.protocol_label", rule.protocol_label)
      manifest_write_field(builder, "rule.object_id", rule.object_id)
      manifest_write_field(builder, "rule.from_role", rule.from_role)
      manifest_write_field(builder, "rule.from_device_id", rule.from_device_id)
      manifest_write_field(builder, "rule.to_role", rule.to_role)
      manifest_write_field(builder, "rule.to_device_id", rule.to_device_id)
      manifest_write_field(builder, "rule.terminal_label", rule.terminal_label)
      manifest_write_field(builder, "rule.reason", rule.reason)
    }
  }
  builder.to_string()
}

///|
pub fn cia402_protocol_runtime_adapter_manifest() -> WorkbenchProtocolAdapterManifest {
  guard parse_workbench_protocol_adapter_manifest(
      @scenario.cia402_protocol_runtime_adapter_manifest_text(),
    )
    is Some(manifest) else {
    abort("built-in CIA402 protocol runtime adapter manifest must parse")
  }
  manifest
}

///|
pub fn default_workbench_protocol_adapter_manifest_registry() -> WorkbenchProtocolAdapterManifestRegistry {
  WorkbenchProtocolAdapterManifestRegistry::new().with_manifest_text(
    @scenario.cia402_protocol_runtime_adapter_manifest_text(),
  )
}

///|
pub fn compile_workbench_protocol_adapter_manifest_registry(
  project : @project.IsoProject,
  project_revision? : Int = 1,
  registry? : WorkbenchProtocolAdapterManifestRegistry = default_workbench_protocol_adapter_manifest_registry(),
) -> WorkbenchProtocolAdapterManifestRegistryAssessment {
  let texts = registry.texts()
  let parsed : Array[ParsedProtocolAdapterManifest] = []
  let issues : Array[WorkbenchProtocolAdapterManifestIssue] = []
  if texts.is_empty() {
    push_manifest_issue(
      issues,
      code="empty-manifest-registry",
      manifest_id="<registry>",
      provider_id="<registry>",
      target_kind="registry",
      target_id="<registry>",
      message="protocol adapter manifest registry must not be empty",
    )
  }
  for index, text in texts {
    match parse_workbench_protocol_adapter_manifest(text) {
      Some(manifest) => {
        let canonical_digest = workbench_protocol_adapter_manifest_digest(
          manifest,
        )
        parsed.push({ source_index: index, manifest, canonical_digest })
        validate_protocol_adapter_manifest(manifest, canonical_digest, issues)
      }
      None => {
        let manifest_id = manifest_parse_placeholder(index)
        let provider_id = manifest_provider_placeholder(index)
        push_manifest_issue(
          issues,
          code="invalid-manifest-json",
          manifest_id~,
          provider_id~,
          target_kind="manifest",
          target_id=manifest_id,
          message="protocol adapter manifest text is not valid typed JSON",
        )
      }
    }
  }
  append_manifest_registry_conflicts(parsed, issues)
  let catalog = manifest_catalog(parsed)
  let base_catalog = compile_workbench_protocol_mapping_catalog(
    project,
    project_revision~,
    catalog~,
  )
  append_catalog_manifest_issues(parsed, base_catalog, issues)
  issues.sort_by((left, right) => {
    manifest_issue_key(left).compare(manifest_issue_key(right))
  })
  let compiled_catalog = enrich_manifest_catalog_plans(base_catalog, parsed)
  let manifests = manifest_resources(texts, parsed, issues)
  let status = if issues.is_empty() && compiled_catalog.status == "valid" {
    "valid"
  } else {
    "invalid"
  }
  {
    schema: "isoproject.workbench.protocol-adapter-manifest-registry.v1",
    status,
    project_id: project.id,
    project_revision,
    registry_digest: manifest_registry_resource_digest(manifests),
    manifest_count: texts.length(),
    decoded_manifest_count: parsed.length(),
    valid_manifest_count: manifests
    .filter(item => item.status == "valid")
    .length(),
    invalid_manifest_count: manifests
    .filter(item => item.status == "invalid")
    .length(),
    provider_count: manifest_provider_count(manifests),
    mapping_count: manifests.fold(init=0, (sum, item) => {
      sum + item.mapping_count
    }),
    mapping_rule_count: manifests.fold(init=0, (sum, item) => {
      sum + item.mapping_rule_count
    }),
    issue_count: issues.length(),
    source_text_ingested: !texts.is_empty(),
    filesystem_read_performed: false,
    provider_runtime_verified: false,
    trace_source_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    manifests,
    issues,
    catalog: compiled_catalog,
  }
}

///|
fn validate_protocol_adapter_manifest(
  manifest : WorkbenchProtocolAdapterManifest,
  canonical_digest : String,
  issues : Array[WorkbenchProtocolAdapterManifestIssue],
) -> Unit {
  let manifest_id = manifest_display_id(manifest.manifest_id)
  let provider_id = manifest_display_provider(manifest.provider_id)
  if manifest.schema != "isoproject.protocol-runtime-adapter-manifest.v1" {
    push_manifest_issue(
      issues,
      code="unsupported-manifest-schema",
      manifest_id~,
      provider_id~,
      target_kind="manifest",
      target_id=manifest_id,
      message="protocol adapter manifest schema is not supported",
    )
  }
  if manifest.version != 1 {
    push_manifest_issue(
      issues,
      code="unsupported-manifest-version",
      manifest_id~,
      provider_id~,
      target_kind="manifest",
      target_id=manifest_id,
      message="protocol adapter manifest version is not supported",
    )
  }
  if manifest.manifest_id.is_empty() {
    push_manifest_issue(
      issues,
      code="empty-manifest-id",
      manifest_id~,
      provider_id~,
      target_kind="manifest",
      target_id=manifest_id,
      message="protocol adapter manifest id must not be empty",
    )
  }
  if manifest.provider_id.is_empty() {
    push_manifest_issue(
      issues,
      code="empty-manifest-provider-id",
      manifest_id~,
      provider_id~,
      target_kind="provider",
      target_id=provider_id,
      message="protocol adapter manifest provider id must not be empty",
    )
  }
  if manifest.manifest_digest != canonical_digest {
    push_manifest_issue(
      issues,
      code="manifest-digest-mismatch",
      manifest_id~,
      provider_id~,
      target_kind="manifest",
      target_id=manifest_id,
      message="declared manifest digest does not match canonical content",
    )
  }
  if manifest.mappings.is_empty() {
    push_manifest_issue(
      issues,
      code="empty-manifest-mappings",
      manifest_id~,
      provider_id~,
      target_kind="manifest",
      target_id=manifest_id,
      message="protocol adapter manifest must declare at least one mapping",
    )
  }
  for index, mapping in manifest.mappings {
    let mapping_id = if mapping.id.is_empty() {
      "<empty-mapping-" + index.to_string() + ">"
    } else {
      mapping.id
    }
    if manifest.mappings.filter(other => other.id == mapping.id).length() > 1 {
      push_manifest_issue(
        issues,
        code="duplicate-manifest-mapping-id",
        manifest_id~,
        provider_id~,
        target_kind="mapping",
        target_id=mapping_id,
        message="mapping id is duplicated within one provider manifest",
      )
    }
    if !mapping.source_adapter_id.is_empty() &&
      manifest.mappings
      .filter(other => other.source_adapter_id == mapping.source_adapter_id)
      .length() >
      1 {
      push_manifest_issue(
        issues,
        code="duplicate-manifest-source-adapter",
        manifest_id~,
        provider_id~,
        target_kind="source-adapter",
        target_id=mapping.source_adapter_id,
        message="source adapter is duplicated within one provider manifest",
      )
    }
    if mapping.terminal_epoch_policy.is_empty() {
      push_manifest_issue(
        issues,
        code="incomplete-manifest-terminal-policy",
        manifest_id~,
        provider_id~,
        target_kind="mapping",
        target_id=mapping_id,
        message="manifest mapping must declare a terminal epoch policy",
      )
    }
    if mapping.rules.filter(rule => rule.classification == "terminal").length() !=
      1 {
      push_manifest_issue(
        issues,
        code="incomplete-manifest-terminal-rule",
        manifest_id~,
        provider_id~,
        target_kind="mapping",
        target_id=mapping_id,
        message="manifest mapping must declare exactly one terminal rule",
      )
    }
    for rule_index, rule in mapping.rules {
      let rule_id = if rule.id.is_empty() {
        mapping_id + ":<empty-rule-" + rule_index.to_string() + ">"
      } else {
        mapping_id + ":" + rule.id
      }
      if mapping.rules.filter(other => other.id == rule.id).length() > 1 {
        push_manifest_issue(
          issues,
          code="duplicate-manifest-rule-id",
          manifest_id~,
          provider_id~,
          target_kind="mapping-rule",
          target_id=rule_id,
          message="mapping rule id is duplicated within one provider manifest",
        )
      }
      if mapping.rules
        .filter(other => {
          manifest_selector_key(other) == manifest_selector_key(rule)
        })
        .length() >
        1 {
        push_manifest_issue(
          issues,
          code="duplicate-manifest-selector",
          manifest_id~,
          provider_id~,
          target_kind="mapping-rule",
          target_id=rule_id,
          message="mapping selector is duplicated within one provider manifest",
        )
      }
    }
  }
}

///|
fn append_manifest_registry_conflicts(
  parsed : ArrayView[ParsedProtocolAdapterManifest],
  issues : Array[WorkbenchProtocolAdapterManifestIssue],
) -> Unit {
  for index, left in parsed {
    for other_index in (index + 1)..<parsed.length() {
      let right = parsed[other_index]
      append_manifest_identity_conflicts(left, right, issues)
      for left_mapping in left.manifest.mappings {
        for right_mapping in right.manifest.mappings {
          if left_mapping.id == right_mapping.id {
            push_manifest_pair_issue(
              issues,
              left,
              right,
              code="cross-manifest-mapping-conflict",
              target_kind="mapping",
              target_id=left_mapping.id,
              message="mapping id is declared by multiple provider manifests",
            )
          }
          if !left_mapping.source_adapter_id.is_empty() &&
            left_mapping.source_adapter_id == right_mapping.source_adapter_id {
            push_manifest_pair_issue(
              issues,
              left,
              right,
              code="cross-manifest-adapter-conflict",
              target_kind="source-adapter",
              target_id=left_mapping.source_adapter_id,
              message="source adapter is declared by multiple provider manifests",
            )
          }
          for left_rule in left_mapping.rules {
            for right_rule in right_mapping.rules {
              if left_rule.id == right_rule.id {
                push_manifest_pair_issue(
                  issues,
                  left,
                  right,
                  code="cross-manifest-rule-conflict",
                  target_kind="mapping-rule",
                  target_id=left_rule.id,
                  message="rule id is declared by multiple provider manifests",
                )
              }
              if manifest_selector_key(left_rule) ==
                manifest_selector_key(right_rule) {
                push_manifest_pair_issue(
                  issues,
                  left,
                  right,
                  code="cross-manifest-selector-conflict",
                  target_kind="mapping-rule",
                  target_id=left_rule.source_label,
                  message="selector is declared by multiple provider manifests",
                )
              }
            }
          }
        }
      }
    }
  }
}

///|
fn append_manifest_identity_conflicts(
  left : ParsedProtocolAdapterManifest,
  right : ParsedProtocolAdapterManifest,
  issues : Array[WorkbenchProtocolAdapterManifestIssue],
) -> Unit {
  if left.manifest.manifest_id == right.manifest.manifest_id {
    push_manifest_pair_issue(
      issues,
      left,
      right,
      code="duplicate-manifest-id",
      target_kind="manifest",
      target_id=left.manifest.manifest_id,
      message="manifest id is declared more than once",
    )
  }
  if left.manifest.provider_id == right.manifest.provider_id {
    push_manifest_pair_issue(
      issues,
      left,
      right,
      code="duplicate-manifest-provider",
      target_kind="provider",
      target_id=left.manifest.provider_id,
      message="provider may own only one v1 adapter manifest",
    )
  }
}

///|
fn push_manifest_pair_issue(
  issues : Array[WorkbenchProtocolAdapterManifestIssue],
  left : ParsedProtocolAdapterManifest,
  right : ParsedProtocolAdapterManifest,
  code~ : String,
  target_kind~ : String,
  target_id~ : String,
  message~ : String,
) -> Unit {
  push_manifest_issue_for_parsed(
    issues,
    left,
    code~,
    target_kind~,
    target_id~,
    message~,
  )
  push_manifest_issue_for_parsed(
    issues,
    right,
    code~,
    target_kind~,
    target_id~,
    message~,
  )
}

///|
fn append_catalog_manifest_issues(
  parsed : ArrayView[ParsedProtocolAdapterManifest],
  catalog : WorkbenchProtocolMappingCatalogAssessment,
  issues : Array[WorkbenchProtocolAdapterManifestIssue],
) -> Unit {
  for issue in catalog.issues {
    let owners = parsed.filter(entry => {
      entry.manifest.mappings.any(mapping => {
        display_mapping_id(mapping.id) == issue.mapping_id
      })
    })
    if owners.is_empty() {
      if !parsed.is_empty() {
        push_catalog_issue_for_manifest(issues, parsed[0], issue)
      }
    } else {
      for owner in owners {
        push_catalog_issue_for_manifest(issues, owner, issue)
      }
    }
  }
}

///|
fn push_catalog_issue_for_manifest(
  issues : Array[WorkbenchProtocolAdapterManifestIssue],
  owner : ParsedProtocolAdapterManifest,
  issue : WorkbenchProtocolMappingCatalogIssue,
) -> Unit {
  push_manifest_issue_for_parsed(
    issues,
    owner,
    code="catalog-" + issue.code,
    target_kind=issue.target_kind,
    target_id=issue.target_id,
    message=issue.message,
  )
}

///|
fn manifest_catalog(
  parsed : ArrayView[ParsedProtocolAdapterManifest],
) -> WorkbenchProtocolMappingCatalog {
  let mut catalog = WorkbenchProtocolMappingCatalog::new()
  for entry in parsed {
    for mapping in entry.manifest.mappings {
      catalog = catalog.with_mapping(mapping)
    }
  }
  catalog
}

///|
fn enrich_manifest_catalog_plans(
  catalog : WorkbenchProtocolMappingCatalogAssessment,
  parsed : ArrayView[ParsedProtocolAdapterManifest],
) -> WorkbenchProtocolMappingCatalogAssessment {
  let plans = catalog.plans.map(plan => {
    let owners = parsed.filter(entry => {
      entry.manifest.mappings.any(mapping => {
        display_mapping_id(mapping.id) == plan.id
      })
    })
    if owners.length() == 1 {
      {
        ..plan,
        manifest_id: owners[0].manifest.manifest_id,
        manifest_provider_id: owners[0].manifest.provider_id,
        manifest_digest: owners[0].canonical_digest,
      }
    } else {
      plan.copy()
    }
  })
  plans.sort_by((left, right) => {
    protocol_mapping_plan_key(left).compare(protocol_mapping_plan_key(right))
  })
  { ..catalog, plans, }
}

///|
fn manifest_resources(
  texts : ArrayView[String],
  parsed : ArrayView[ParsedProtocolAdapterManifest],
  issues : ArrayView[WorkbenchProtocolAdapterManifestIssue],
) -> Array[WorkbenchProtocolAdapterManifestResource] {
  let resources : Array[WorkbenchProtocolAdapterManifestResource] = []
  for index, text in texts {
    let matches = parsed.filter(entry => entry.source_index == index)
    if matches.length() == 1 {
      let entry = matches[0]
      let manifest = entry.manifest
      let manifest_id = manifest_display_id(manifest.manifest_id)
      let provider_id = manifest_display_provider(manifest.provider_id)
      let issue_count = manifest_target_issue_count(
        issues, manifest_id, provider_id,
      )
      resources.push({
        schema: manifest.schema,
        version: manifest.version,
        manifest_id,
        provider_id,
        declared_digest: manifest.manifest_digest,
        canonical_digest: entry.canonical_digest,
        status: if issue_count == 0 {
          "valid"
        } else {
          "invalid"
        },
        mapping_count: manifest.mappings.length(),
        mapping_rule_count: manifest.mappings.fold(init=0, (sum, mapping) => {
          sum + mapping.rules.length()
        }),
        issue_count,
        text_decoded: true,
      })
    } else {
      let manifest_id = manifest_parse_placeholder(index)
      let provider_id = manifest_provider_placeholder(index)
      resources.push({
        schema: "",
        version: 0,
        manifest_id,
        provider_id,
        declared_digest: "",
        canonical_digest: manifest_deterministic_digest(text, 5_511),
        status: "invalid",
        mapping_count: 0,
        mapping_rule_count: 0,
        issue_count: manifest_target_issue_count(
          issues, manifest_id, provider_id,
        ),
        text_decoded: false,
      })
    }
  }
  resources.sort_by((left, right) => {
    manifest_resource_key(left).compare(manifest_resource_key(right))
  })
  resources
}

///|
fn manifest_registry_resource_digest(
  manifests : ArrayView[WorkbenchProtocolAdapterManifestResource],
) -> String {
  let entries : Array[String] = []
  for item in manifests {
    entries.push(
      manifest_key_part(item.provider_id) +
      manifest_key_part(item.manifest_id) +
      manifest_key_part(item.canonical_digest),
    )
  }
  entries.sort()
  manifest_deterministic_digest(entries.join("\n"), 5_512)
}

///|
fn manifest_mapping_key(mapping : WorkbenchProtocolMappingDefinition) -> String {
  manifest_key_part(mapping.id) +
  manifest_key_part(mapping.application_id) +
  manifest_key_part(mapping.asset_id) +
  manifest_key_part(mapping.protocol_id) +
  manifest_key_part(mapping.source_adapter_id)
}

///|
fn manifest_rule_key(rule : WorkbenchProtocolMappingRuleResource) -> String {
  manifest_key_part(rule.id) + manifest_selector_key(rule)
}

///|
fn manifest_selector_key(rule : WorkbenchProtocolMappingRuleResource) -> String {
  manifest_key_part(rule.source_label) +
  manifest_key_part(rule.source_direction) +
  manifest_key_part(
    match rule.source_payload_digest {
      Some(value) => "some:" + value.to_string()
      None => "none"
    },
  )
}

///|
fn manifest_write_field(
  builder : StringBuilder,
  name : String,
  value : String,
) -> Unit {
  builder.write_string(manifest_key_part(name))
  builder.write_string(manifest_key_part(value))
  builder.write_char('\n')
}

///|
fn manifest_deterministic_digest(text : String, seed : Int) -> String {
  let mut digest = @core.SimDigest::empty(seed~).mix(text.length())
  for char in text {
    digest = digest.mix(char.to_int())
  }
  digest.state_digest.to_string() + ":" + digest.event_count.to_string()
}

///|
fn manifest_target_issue_count(
  issues : ArrayView[WorkbenchProtocolAdapterManifestIssue],
  manifest_id : String,
  provider_id : String,
) -> Int {
  issues
  .filter(issue => {
    issue.manifest_id == manifest_id && issue.provider_id == provider_id
  })
  .length()
}

///|
fn push_manifest_issue_for_parsed(
  issues : Array[WorkbenchProtocolAdapterManifestIssue],
  parsed : ParsedProtocolAdapterManifest,
  code~ : String,
  target_kind~ : String,
  target_id~ : String,
  message~ : String,
) -> Unit {
  push_manifest_issue(
    issues,
    code~,
    manifest_id=manifest_display_id(parsed.manifest.manifest_id),
    provider_id=manifest_display_provider(parsed.manifest.provider_id),
    target_kind~,
    target_id=if target_id.is_empty() { "<empty-target>" } else { target_id },
    message~,
  )
}

///|
fn push_manifest_issue(
  issues : Array[WorkbenchProtocolAdapterManifestIssue],
  code~ : String,
  manifest_id~ : String,
  provider_id~ : String,
  target_kind~ : String,
  target_id~ : String,
  message~ : String,
) -> Unit {
  let issue = {
    severity: "error",
    code,
    manifest_id,
    provider_id,
    target_kind,
    target_id: if target_id.is_empty() {
      "<empty-target>"
    } else {
      target_id
    },
    message,
  }
  if !issues.contains(issue) {
    issues.push(issue)
  }
}

///|
fn manifest_display_id(value : String) -> String {
  if value.is_empty() {
    "<empty-manifest-id>"
  } else {
    value
  }
}

///|
fn manifest_display_provider(value : String) -> String {
  if value.is_empty() {
    "<empty-provider-id>"
  } else {
    value
  }
}

///|
fn manifest_parse_placeholder(index : Int) -> String {
  "<manifest-index-" + index.to_string() + ">"
}

///|
fn manifest_provider_placeholder(index : Int) -> String {
  "<unknown-provider-" + index.to_string() + ">"
}
