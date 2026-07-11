///|
/// Revision-bound static Object Contract capability requirements.
///
/// The resource uses an explicit in-process declaration catalog. It does not
/// inspect source files, execute symbols, connect providers, open a NIC, or
/// claim observed capability or live evidence.

///|
pub(all) struct WorkbenchContractRequirementResource {
  schema : String
  status : String
  source : String
  project_id : String
  project_revision : Int
  declaration_checked : Bool
  source_files_verified : Bool
  provider_runtime_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  assessment : @object_binding.ObjectContractCapabilityAssessment
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchContractRequirementResource::to_json_text(
  self : WorkbenchContractRequirementResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchContractRequirementResource::passes_no_live_boundary(
  self : WorkbenchContractRequirementResource,
) -> Bool {
  self.schema == @shared.ProjectContractRequirements.response_schema() &&
  self.source == "isoproject.object-contract-capability-assessment" &&
  self.project_id == self.assessment.project_id &&
  self.project_revision > 0 &&
  self.declaration_checked &&
  self.status == self.assessment.status &&
  self.assessment.passes_static_boundary() &&
  !self.source_files_verified &&
  !self.provider_runtime_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
pub fn workbench_contract_requirement_resource(
  project : @project.IsoProject,
  project_revision : Int,
  catalog? : @object_binding.ObjectContractAssetCatalog = @object_binding.default_object_contract_asset_catalog(),
) -> WorkbenchContractRequirementResource {
  let assessment = @object_binding.assess_object_contract_capabilities(
    project,
    catalog~,
  )
  {
    schema: @shared.ProjectContractRequirements.response_schema(),
    status: assessment.status,
    source: "isoproject.object-contract-capability-assessment",
    project_id: project.id,
    project_revision,
    declaration_checked: true,
    source_files_verified: false,
    provider_runtime_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    assessment,
  }
}

///|
pub fn workbench_contract_requirement_fixture_resource(
  project_revision : Int,
) -> WorkbenchContractRequirementResource {
  workbench_contract_requirement_resource(
    @project.iso_project_fixture(),
    project_revision,
  )
}
