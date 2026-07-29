///|
/// Composition-owned embedded protocol adapter manifest bundle resources.

///|
pub(all) struct WorkbenchProtocolAdapterManifestBundleIssue {
  severity : String
  code : String
  asset_id : String
  binding_id : String
  target_kind : String
  target_id : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolAdapterManifestBundleAssetResource {
  asset_id : String
  provider_id : String
  manifest_id : String
  source_package_id : String
  source_symbol : String
  byte_count : Int
  raw_content_digest : String
  declared_manifest_digest : String
  canonical_manifest_digest : String
  selected_binding_ids : Array[String]
  selected : Bool
  status : String
  issue_count : Int
  text_decoded : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProtocolAdapterManifestBundleAssetResource::copy(
  self : WorkbenchProtocolAdapterManifestBundleAssetResource,
) -> WorkbenchProtocolAdapterManifestBundleAssetResource {
  { ..self, selected_binding_ids: self.selected_binding_ids.copy() }
}

///|
pub(all) struct WorkbenchProtocolAdapterManifestBundleSelectionResource {
  binding_id : String
  provider_slot_id : String
  provider_id : String
  manifest_id : String
  asset_id : String
  manifest_source_package_id : String
  manifest_source_symbol : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchProtocolAdapterManifestBundleAssessment {
  schema : String
  status : String
  project_id : String
  project_revision : Int
  workbench_composition_generation : Int
  catalog_digest : String
  resolution_digest : String
  registry_digest : String
  asset_count : Int
  selected_asset_count : Int
  selection_count : Int
  total_byte_count : Int
  total_issue_count : Int
  retained_issue_count : Int
  dropped_issue_count : Int
  filesystem_read_performed : Bool
  dynamic_provider_load_performed : Bool
  provider_runtime_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  assets : Array[WorkbenchProtocolAdapterManifestBundleAssetResource]
  selections : Array[WorkbenchProtocolAdapterManifestBundleSelectionResource]
  issues : Array[WorkbenchProtocolAdapterManifestBundleIssue]
  registry : WorkbenchProtocolAdapterManifestRegistryAssessment
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProtocolAdapterManifestBundleAssessment::copy(
  self : WorkbenchProtocolAdapterManifestBundleAssessment,
) -> WorkbenchProtocolAdapterManifestBundleAssessment {
  {
    ..self,
    assets: self.assets.map(asset => asset.copy()),
    selections: self.selections.copy(),
    issues: self.issues.copy(),
    registry: self.registry.copy(),
  }
}

///|
pub fn WorkbenchProtocolAdapterManifestBundleAssessment::passes_no_live_boundary(
  self : WorkbenchProtocolAdapterManifestBundleAssessment,
) -> Bool {
  self.schema == "isoproject.workbench.protocol-adapter-manifest-bundle.v1" &&
  self.project_id.length() > 0 &&
  self.project_revision > 0 &&
  self.workbench_composition_generation > 0 &&
  self.catalog_digest.length() > 0 &&
  self.resolution_digest.length() > 0 &&
  self.registry_digest == self.registry.registry_digest &&
  self.asset_count == self.assets.length() &&
  self.selected_asset_count ==
  self.assets.filter(asset => asset.selected).length() &&
  self.selection_count == self.selections.length() &&
  self.total_byte_count ==
  self.assets.fold(init=0, (sum, asset) => sum + asset.byte_count) &&
  self.total_issue_count == self.retained_issue_count + self.dropped_issue_count &&
  self.retained_issue_count == self.issues.length() &&
  self.issues.all(issue => {
    issue.severity == "error" &&
    issue.code.length() > 0 &&
    issue.target_kind.length() > 0 &&
    issue.target_id.length() > 0 &&
    issue.message.length() > 0
  }) &&
  self.assets.all(asset => {
    asset.asset_id.length() > 0 &&
    asset.provider_id.length() > 0 &&
    asset.manifest_id.length() > 0 &&
    asset.source_package_id.length() > 0 &&
    asset.source_symbol.length() > 0 &&
    asset.byte_count >= 0 &&
    asset.raw_content_digest.length() > 0 &&
    asset.selected == !asset.selected_binding_ids.is_empty() &&
    (
      asset.issue_count ==
      self.issues.filter(issue => issue.asset_id == asset.asset_id).length() ||
      (
        self.dropped_issue_count > 0 &&
        asset.issue_count >=
        self.issues.filter(issue => issue.asset_id == asset.asset_id).length()
      )
    )
  }) &&
  self.registry.passes_no_live_boundary() &&
  !self.filesystem_read_performed &&
  !self.dynamic_provider_load_performed &&
  !self.provider_runtime_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim &&
  (
    (
      self.status == "valid" &&
      self.total_issue_count == 0 &&
      self.registry.status == "valid"
    ) ||
    (
      self.status == "invalid" &&
      (self.total_issue_count > 0 || self.registry.status == "invalid")
    )
  )
}

///|
pub struct WorkbenchProtocolAdapterManifestBundleCatalog {
  priv workbench_composition_generation : Int
  priv assets : Array[@manifest_asset.ProtocolAdapterManifestAsset]
}

///|
pub struct WorkbenchProtocolAdapterManifestBundleResolution {
  priv assessment : WorkbenchProtocolAdapterManifestBundleAssessment
  priv registry : WorkbenchProtocolAdapterManifestRegistry
}

///|
pub fn WorkbenchProtocolAdapterManifestBundleResolution::assessment(
  self : WorkbenchProtocolAdapterManifestBundleResolution,
) -> WorkbenchProtocolAdapterManifestBundleAssessment {
  self.assessment.copy()
}

///|
pub fn WorkbenchProtocolAdapterManifestBundleResolution::registry(
  self : WorkbenchProtocolAdapterManifestBundleResolution,
) -> WorkbenchProtocolAdapterManifestRegistry {
  let mut copy = WorkbenchProtocolAdapterManifestRegistry::new()
  for text in self.registry.texts() {
    copy = copy.with_manifest_text(text)
  }
  copy
}
