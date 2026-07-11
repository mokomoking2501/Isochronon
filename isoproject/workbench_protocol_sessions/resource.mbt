///|
/// Revision-bound static Protocol Contract role and edge capability inspection.
///
/// This resource does not load source files, execute a protocol, connect a
/// provider, observe capabilities, open a NIC, or claim live evidence.

///|
pub(all) struct WorkbenchProtocolSessionResource {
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
  assessment : @protocol_binding.ProtocolSessionCapabilityAssessment
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchProtocolSessionResource::to_json_text(
  self : WorkbenchProtocolSessionResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchProtocolSessionResource::passes_no_live_boundary(
  self : WorkbenchProtocolSessionResource,
) -> Bool {
  self.schema == @shared.ProjectProtocolSessions.response_schema() &&
  self.source == "isoproject.protocol-session-capability-assessment" &&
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
pub fn workbench_protocol_session_resource(
  project : @project.IsoProject,
  project_revision : Int,
  protocol_catalog? : @protocol_binding.ProtocolContractAssetCatalog = @protocol_binding.default_protocol_contract_asset_catalog(),
) -> WorkbenchProtocolSessionResource {
  let assessment = @protocol_binding.assess_protocol_session_capabilities(
    project,
    protocol_catalog~,
  )
  {
    schema: @shared.ProjectProtocolSessions.response_schema(),
    status: assessment.status,
    source: "isoproject.protocol-session-capability-assessment",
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
pub fn workbench_protocol_session_fixture_resource(
  project_revision : Int,
) -> WorkbenchProtocolSessionResource {
  workbench_protocol_session_resource(
    @project.iso_project_fixture(),
    project_revision,
  )
}
