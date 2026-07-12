///|
/// Versioned provider-owned declaration resources for E15.

///|
pub(all) struct WorkbenchProtocolAdapterManifest {
  schema : String
  version : Int
  manifest_id : String
  provider_id : String
  manifest_digest : String
  mappings : Array[WorkbenchProtocolMappingDefinition]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProtocolAdapterManifest::copy(
  self : WorkbenchProtocolAdapterManifest,
) -> WorkbenchProtocolAdapterManifest {
  { ..self, mappings: self.mappings.map(mapping => mapping.copy()) }
}

///|
pub fn WorkbenchProtocolAdapterManifest::to_json_text(
  self : WorkbenchProtocolAdapterManifest,
) -> String {
  self.to_json().stringify()
}

///|
pub(all) struct WorkbenchProtocolAdapterManifestIssue {
  severity : String
  code : String
  manifest_id : String
  provider_id : String
  target_kind : String
  target_id : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolAdapterManifestResource {
  schema : String
  version : Int
  manifest_id : String
  provider_id : String
  declared_digest : String
  canonical_digest : String
  status : String
  mapping_count : Int
  mapping_rule_count : Int
  issue_count : Int
  text_decoded : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolAdapterProjectBindingIssue {
  severity : String
  code : String
  binding_id : String
  target_kind : String
  target_id : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolAdapterProjectBindingResource {
  id : String
  application_id : String
  protocol_asset_id : String
  provider_slot_id : String
  manifest_id : String
  manifest_provider_id : String
  source_adapter_id : String
  manifest_digest : String
  mapping_id : String
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub struct WorkbenchProtocolAdapterManifestRegistry {
  priv manifest_texts : Array[String]
}

///|
pub fn WorkbenchProtocolAdapterManifestRegistry::new() -> WorkbenchProtocolAdapterManifestRegistry {
  { manifest_texts: [] }
}

///|
pub fn WorkbenchProtocolAdapterManifestRegistry::with_manifest_text(
  self : WorkbenchProtocolAdapterManifestRegistry,
  text : String,
) -> WorkbenchProtocolAdapterManifestRegistry {
  let manifest_texts = self.manifest_texts.copy()
  manifest_texts.push(text)
  { manifest_texts, }
}

///|
pub fn WorkbenchProtocolAdapterManifestRegistry::texts(
  self : WorkbenchProtocolAdapterManifestRegistry,
) -> Array[String] {
  self.manifest_texts.copy()
}

///|
pub(all) struct WorkbenchProtocolAdapterManifestRegistryAssessment {
  schema : String
  status : String
  project_id : String
  project_revision : Int
  registry_digest : String
  manifest_count : Int
  decoded_manifest_count : Int
  valid_manifest_count : Int
  invalid_manifest_count : Int
  provider_count : Int
  mapping_count : Int
  mapping_rule_count : Int
  binding_digest : String
  binding_count : Int
  valid_binding_count : Int
  invalid_binding_count : Int
  binding_issue_count : Int
  issue_count : Int
  source_text_ingested : Bool
  filesystem_read_performed : Bool
  provider_runtime_verified : Bool
  trace_source_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  manifests : Array[WorkbenchProtocolAdapterManifestResource]
  issues : Array[WorkbenchProtocolAdapterManifestIssue]
  bindings : Array[WorkbenchProtocolAdapterProjectBindingResource]
  binding_issues : Array[WorkbenchProtocolAdapterProjectBindingIssue]
  catalog : WorkbenchProtocolMappingCatalogAssessment
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProtocolAdapterManifestRegistryAssessment::copy(
  self : WorkbenchProtocolAdapterManifestRegistryAssessment,
) -> WorkbenchProtocolAdapterManifestRegistryAssessment {
  {
    ..self,
    manifests: self.manifests.copy(),
    issues: self.issues.copy(),
    bindings: self.bindings.copy(),
    binding_issues: self.binding_issues.copy(),
    catalog: self.catalog.copy(),
  }
}

///|
pub fn WorkbenchProtocolAdapterManifestRegistryAssessment::passes_no_live_boundary(
  self : WorkbenchProtocolAdapterManifestRegistryAssessment,
) -> Bool {
  let expected_status = if self.issue_count == 0 &&
    self.catalog.status == "valid" {
    "valid"
  } else {
    "invalid"
  }
  self.schema == "isoproject.workbench.protocol-adapter-manifest-registry.v1" &&
  self.status == expected_status &&
  self.project_id.length() > 0 &&
  self.project_revision > 0 &&
  self.registry_digest.length() > 0 &&
  self.registry_digest == manifest_registry_resource_digest(self.manifests) &&
  self.manifest_count == self.manifests.length() &&
  self.decoded_manifest_count ==
  self.manifests.filter(item => item.text_decoded).length() &&
  self.valid_manifest_count ==
  self.manifests.filter(item => item.status == "valid").length() &&
  self.invalid_manifest_count == self.manifest_count - self.valid_manifest_count &&
  self.provider_count == manifest_provider_count(self.manifests) &&
  self.mapping_count ==
  self.manifests.fold(init=0, (sum, item) => sum + item.mapping_count) &&
  self.mapping_rule_count ==
  self.manifests.fold(init=0, (sum, item) => sum + item.mapping_rule_count) &&
  self.binding_digest.length() > 0 &&
  self.binding_digest ==
  protocol_adapter_project_binding_resource_digest(self.bindings) &&
  self.binding_count == self.bindings.length() &&
  self.valid_binding_count ==
  self.bindings.filter(item => item.status == "valid").length() &&
  self.invalid_binding_count == self.binding_count - self.valid_binding_count &&
  self.binding_issue_count == self.binding_issues.length() &&
  self.issue_count == self.issues.length() + self.binding_issues.length() &&
  self.manifests.all(item => protocol_adapter_manifest_resource_valid(item)) &&
  self.issues.all(issue => protocol_adapter_manifest_issue_valid(issue)) &&
  self.bindings.all(item => {
    protocol_adapter_project_binding_resource_valid(item)
  }) &&
  self.binding_issues.all(issue => {
    protocol_adapter_project_binding_issue_valid(issue)
  }) &&
  protocol_adapter_manifest_resources_sorted(self.manifests) &&
  protocol_adapter_manifest_issues_sorted(self.issues) &&
  protocol_adapter_project_bindings_sorted(self.bindings) &&
  protocol_adapter_project_binding_issues_sorted(self.binding_issues) &&
  self.catalog.passes_no_live_boundary() &&
  self.source_text_ingested == (self.manifest_count > 0) &&
  !self.filesystem_read_performed &&
  !self.provider_runtime_verified &&
  !self.trace_source_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim &&
  (if self.status == "valid" {
    self.manifest_count > 0 &&
    self.decoded_manifest_count == self.manifest_count &&
    self.valid_manifest_count == self.manifest_count &&
    self.binding_count > 0 &&
    self.valid_binding_count == self.binding_count &&
    self.invalid_binding_count == 0 &&
    self.binding_issue_count == 0 &&
    self.catalog.mapping_count == self.mapping_count &&
    self.catalog.mapping_count == self.binding_count &&
    manifest_resources_unique(self.manifests)
  } else {
    self.issue_count > 0 ||
    self.binding_issue_count > 0 ||
    self.catalog.status == "invalid"
  })
}

///|
fn protocol_adapter_project_binding_resource_valid(
  item : WorkbenchProtocolAdapterProjectBindingResource,
) -> Bool {
  item.id.length() > 0 &&
  item.application_id.length() > 0 &&
  item.protocol_asset_id.length() > 0 &&
  item.provider_slot_id.length() > 0 &&
  item.manifest_id.length() > 0 &&
  item.manifest_provider_id.length() > 0 &&
  item.source_adapter_id.length() > 0 &&
  item.manifest_digest.length() > 0 &&
  item.issue_count >= 0 &&
  (
    (
      item.status == "valid" &&
      item.mapping_id.length() > 0 &&
      item.issue_count == 0
    ) ||
    (item.status == "invalid" && item.issue_count > 0)
  )
}

///|
fn protocol_adapter_project_binding_issue_valid(
  issue : WorkbenchProtocolAdapterProjectBindingIssue,
) -> Bool {
  issue.severity == "error" &&
  issue.code.length() > 0 &&
  issue.binding_id.length() > 0 &&
  issue.target_kind.length() > 0 &&
  issue.target_id.length() > 0 &&
  issue.message.length() > 0
}

///|
fn protocol_adapter_manifest_resource_valid(
  item : WorkbenchProtocolAdapterManifestResource,
) -> Bool {
  item.manifest_id.length() > 0 &&
  item.provider_id.length() > 0 &&
  item.canonical_digest.length() > 0 &&
  item.mapping_count >= 0 &&
  item.mapping_rule_count >= 0 &&
  item.issue_count >= 0 &&
  (
    (
      item.status == "valid" &&
      item.text_decoded &&
      item.schema == "isoproject.protocol-runtime-adapter-manifest.v1" &&
      item.version == 1 &&
      item.declared_digest == item.canonical_digest &&
      item.mapping_count > 0 &&
      item.issue_count == 0
    ) ||
    (item.status == "invalid" && item.issue_count > 0)
  )
}

///|
fn protocol_adapter_manifest_issue_valid(
  issue : WorkbenchProtocolAdapterManifestIssue,
) -> Bool {
  issue.severity == "error" &&
  issue.code.length() > 0 &&
  issue.manifest_id.length() > 0 &&
  issue.provider_id.length() > 0 &&
  issue.target_kind.length() > 0 &&
  issue.target_id.length() > 0 &&
  issue.message.length() > 0
}

///|
fn manifest_provider_count(
  manifests : ArrayView[WorkbenchProtocolAdapterManifestResource],
) -> Int {
  let providers : Array[String] = []
  for item in manifests {
    if item.text_decoded && !providers.contains(item.provider_id) {
      providers.push(item.provider_id)
    }
  }
  providers.length()
}

///|
fn manifest_resources_unique(
  manifests : ArrayView[WorkbenchProtocolAdapterManifestResource],
) -> Bool {
  for index, item in manifests {
    for other_index, other in manifests {
      if index != other_index &&
        (
          item.manifest_id == other.manifest_id ||
          item.provider_id == other.provider_id
        ) {
        return false
      }
    }
  }
  true
}

///|
fn protocol_adapter_manifest_resources_sorted(
  manifests : ArrayView[WorkbenchProtocolAdapterManifestResource],
) -> Bool {
  for index in 1..<manifests.length() {
    if manifest_resource_key(manifests[index - 1]) >
      manifest_resource_key(manifests[index]) {
      return false
    }
  }
  true
}

///|
fn protocol_adapter_manifest_issues_sorted(
  issues : ArrayView[WorkbenchProtocolAdapterManifestIssue],
) -> Bool {
  for index in 1..<issues.length() {
    if manifest_issue_key(issues[index - 1]) > manifest_issue_key(issues[index]) {
      return false
    }
  }
  true
}

///|
fn protocol_adapter_project_bindings_sorted(
  bindings : ArrayView[WorkbenchProtocolAdapterProjectBindingResource],
) -> Bool {
  for index in 1..<bindings.length() {
    if protocol_adapter_project_binding_resource_key(bindings[index - 1]) >
      protocol_adapter_project_binding_resource_key(bindings[index]) {
      return false
    }
  }
  true
}

///|
fn protocol_adapter_project_binding_issues_sorted(
  issues : ArrayView[WorkbenchProtocolAdapterProjectBindingIssue],
) -> Bool {
  for index in 1..<issues.length() {
    if protocol_adapter_project_binding_issue_key(issues[index - 1]) >
      protocol_adapter_project_binding_issue_key(issues[index]) {
      return false
    }
  }
  true
}

///|
fn manifest_resource_key(
  item : WorkbenchProtocolAdapterManifestResource,
) -> String {
  manifest_key_part(item.provider_id) + manifest_key_part(item.manifest_id)
}

///|
fn manifest_issue_key(issue : WorkbenchProtocolAdapterManifestIssue) -> String {
  manifest_key_part(issue.provider_id) +
  manifest_key_part(issue.manifest_id) +
  manifest_key_part(issue.target_kind) +
  manifest_key_part(issue.target_id) +
  manifest_key_part(issue.code) +
  manifest_key_part(issue.message)
}

///|
fn protocol_adapter_project_binding_resource_key(
  binding : WorkbenchProtocolAdapterProjectBindingResource,
) -> String {
  manifest_key_part(binding.application_id) +
  manifest_key_part(binding.protocol_asset_id) +
  manifest_key_part(binding.id)
}

///|
fn protocol_adapter_project_binding_issue_key(
  issue : WorkbenchProtocolAdapterProjectBindingIssue,
) -> String {
  manifest_key_part(issue.binding_id) +
  manifest_key_part(issue.target_kind) +
  manifest_key_part(issue.target_id) +
  manifest_key_part(issue.code) +
  manifest_key_part(issue.message)
}

///|
fn manifest_key_part(value : String) -> String {
  value.length().to_string() + ":" + value
}
