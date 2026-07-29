///|
/// Typed, target-independent resources for one revision-bound offline artifact
/// bundle. Integrity fields describe deterministic content equality only; they
/// do not authenticate artifact provenance or promote live evidence.

///|
pub fn workbench_offline_artifact_bundle_wire_byte_capacity() -> Int {
  262_144
}

///|
pub fn workbench_offline_artifact_bundle_payload_byte_capacity() -> Int {
  196_608
}

///|
pub fn workbench_offline_artifact_bundle_member_count() -> Int {
  3
}

///|
pub(all) struct WorkbenchOfflineArtifactMember {
  path : String
  schema : String
  media_type : String
  byte_count : Int
  integrity_digest : String
  offline_only : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchOfflineArtifactBundleManifest {
  schema : String
  project_id : String
  project_revision : Int
  project_document_digest : String
  plan_id : String
  plan_seed : Int
  report_sequence : Int
  report_digest : String
  source_session_id : String
  bundle_sequence : Int
  member_count : Int
  payload_byte_count : Int
  bundle_integrity_digest : String
  members : Array[WorkbenchOfflineArtifactMember]
  commissioning_complete : Bool
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchOfflineArtifactBundlePayload {
  project_document_text : String
  run_test_plan_text : String
  commissioning_report_export_text : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchOfflineArtifactBundle {
  schema : String
  manifest : WorkbenchOfflineArtifactBundleManifest
  payload : WorkbenchOfflineArtifactBundlePayload
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchOfflineArtifactBundle::to_json_text(
  self : WorkbenchOfflineArtifactBundle,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchOfflineArtifactBundle::passes_no_live_boundary(
  self : WorkbenchOfflineArtifactBundle,
) -> Bool {
  self.schema == "isoproject.workbench.offline-artifact-bundle.v2" &&
  self.manifest.schema == "isoproject.workbench.offline-artifact-manifest.v1" &&
  self.manifest.project_id.length() > 0 &&
  self.manifest.project_revision > 0 &&
  self.manifest.project_document_digest.length() > 0 &&
  self.manifest.plan_id.length() > 0 &&
  self.manifest.report_sequence > 0 &&
  self.manifest.report_digest.length() > 0 &&
  self.manifest.source_session_id.length() > 0 &&
  self.manifest.bundle_sequence > 0 &&
  self.manifest.member_count == workbench_offline_artifact_bundle_member_count() &&
  self.manifest.member_count == self.manifest.members.length() &&
  self.manifest.payload_byte_count > 0 &&
  self.manifest.payload_byte_count <=
  workbench_offline_artifact_bundle_payload_byte_capacity() &&
  self.manifest.bundle_integrity_digest.length() > 0 &&
  self.manifest.members.all(item => item.offline_only) &&
  !self.manifest.commissioning_complete &&
  !self.manifest.runtime_observation_verified &&
  !self.manifest.trace_source_verified &&
  !self.manifest.live_evidence_claim &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
pub(all) struct WorkbenchOfflineArtifactBundleResource {
  schema : String
  status : String
  project_id : String
  project_revision : Int
  project_document_digest : String
  plan_id : String
  plan_seed : Int
  report_sequence : Int
  report_digest : String
  source_session_id : String
  bundle_sequence : Int
  bundle_integrity_digest : String
  member_count : Int
  payload_byte_count : Int
  export_byte_count : Int
  integrity_verified : Bool
  commissioning_complete : Bool
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchOfflineArtifactBundleResource::to_json_text(
  self : WorkbenchOfflineArtifactBundleResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchOfflineArtifactBundleResource::passes_no_live_boundary(
  self : WorkbenchOfflineArtifactBundleResource,
) -> Bool {
  self.schema == "isoproject.workbench.offline-artifacts.v2" &&
  self.project_id.length() > 0 &&
  self.project_revision > 0 &&
  !self.commissioning_complete &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim &&
  (if self.status == "empty" {
    self.bundle_integrity_digest == "" &&
    self.member_count == 0 &&
    self.payload_byte_count == 0 &&
    self.export_byte_count == 0 &&
    !self.integrity_verified
  } else {
    self.status == "available" &&
    self.report_sequence > 0 &&
    self.bundle_sequence > 0 &&
    self.report_digest.length() > 0 &&
    self.source_session_id.length() > 0 &&
    self.bundle_integrity_digest.length() > 0 &&
    self.member_count == workbench_offline_artifact_bundle_member_count() &&
    self.payload_byte_count > 0 &&
    self.export_byte_count > self.payload_byte_count &&
    self.integrity_verified
  })
}

///|
pub(all) struct WorkbenchOfflineArtifactBundleActionResponse {
  schema : String
  status : String
  http_status : Int
  created : Bool
  idempotent : Bool
  issues : Array[String]
  resource : WorkbenchOfflineArtifactBundleResource
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchOfflineArtifactBundleActionResponse::to_json_text(
  self : WorkbenchOfflineArtifactBundleActionResponse,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchOfflineArtifactBundleActionResponse::passes_no_live_boundary(
  self : WorkbenchOfflineArtifactBundleActionResponse,
) -> Bool {
  self.resource.passes_no_live_boundary() &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
pub(all) struct WorkbenchOfflineArtifactBundleVerifyResponse {
  schema : String
  status : String
  http_status : Int
  integrity_verified : Bool
  issues : Array[String]
  project_id : String
  project_revision : Int
  report_sequence : Int
  report_digest : String
  source_session_id : String
  bundle_sequence : Int
  bundle_integrity_digest : String
  member_count : Int
  payload_byte_count : Int
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchOfflineArtifactBundleVerifyResponse::to_json_text(
  self : WorkbenchOfflineArtifactBundleVerifyResponse,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchOfflineArtifactBundleVerifyResponse::passes_no_live_boundary(
  self : WorkbenchOfflineArtifactBundleVerifyResponse,
) -> Bool {
  self.project_revision >= 0 &&
  self.report_sequence >= 0 &&
  self.bundle_sequence >= 0 &&
  self.member_count >= 0 &&
  self.payload_byte_count >= 0 &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  !self.live_evidence_claim &&
  (if self.integrity_verified {
    self.status == "verified" && self.issues.is_empty()
  } else {
    self.status != "verified" && !self.issues.is_empty()
  })
}

///|
/// Result of validating a bundle without consulting the active workbench
/// project. `integrity_verified` means internal deterministic consistency only.
pub(all) struct WorkbenchOfflineArtifactBundleImportInspection {
  schema : String
  status : String
  http_status : Int
  integrity_verified : Bool
  issues : Array[String]
  project_id : String
  project_revision : Int
  project_document_digest : String
  plan_id : String
  plan_seed : Int
  report_sequence : Int
  report_digest : String
  source_session_id : String
  source_workbench_composition_generation : Int
  source_manifest_bundle_catalog_digest : String
  source_manifest_bundle_resolution_digest : String
  bundle_sequence : Int
  bundle_integrity_digest : String
  member_count : Int
  payload_byte_count : Int
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug)

///|
pub fn WorkbenchOfflineArtifactBundleImportInspection::passes_no_live_boundary(
  self : WorkbenchOfflineArtifactBundleImportInspection,
) -> Bool {
  self.schema == "isoproject.workbench.offline-artifact-import-inspection.v1" &&
  self.http_status >= 200 &&
  self.http_status < 500 &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  !self.live_evidence_claim &&
  (if self.integrity_verified {
    self.status == "inspection-ready" &&
    self.http_status == 200 &&
    self.issues.is_empty() &&
    self.project_id.length() > 0 &&
    self.project_revision > 0 &&
    self.project_document_digest.length() > 0 &&
    self.plan_id.length() > 0 &&
    self.report_sequence > 0 &&
    self.report_digest.length() > 0 &&
    self.source_session_id.length() > 0 &&
    self.source_workbench_composition_generation > 0 &&
    self.source_manifest_bundle_catalog_digest.length() > 0 &&
    self.source_manifest_bundle_resolution_digest.length() > 0 &&
    self.bundle_sequence > 0 &&
    self.bundle_integrity_digest.length() > 0 &&
    self.member_count == workbench_offline_artifact_bundle_member_count() &&
    self.payload_byte_count > 0
  } else {
    self.status != "inspection-ready" && !self.issues.is_empty()
  })
}

///|
pub(all) enum WorkbenchOfflineArtifactBundleImportInspectionOutcome {
  ImportReady(WorkbenchOfflineArtifactBundleImportInspection, String)
  ImportRejected(WorkbenchOfflineArtifactBundleImportInspection)
} derive(Debug)

///|
/// HTTP-facing composition of detached bundle inspection and the existing
/// project-document preview. Import never activates a project by itself.
pub(all) struct WorkbenchOfflineArtifactBundleImportResponse {
  schema : String
  status : String
  http_status : Int
  detached_integrity_verified : Bool
  source_context_current : Bool
  issues : Array[String]
  source_project_id : String
  source_project_revision : Int
  source_project_document_digest : String
  source_plan_id : String
  source_plan_seed : Int
  source_report_sequence : Int
  source_report_digest : String
  source_session_id : String
  source_workbench_composition_generation : Int
  source_manifest_bundle_catalog_digest : String
  source_manifest_bundle_resolution_digest : String
  source_bundle_sequence : Int
  source_bundle_integrity_digest : String
  active_project_id : String
  active_project_revision : Int
  preview : @document.WorkbenchProjectDocumentPreviewResponse?
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  runtime_observation_verified : Bool
  trace_source_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchOfflineArtifactBundleImportResponse::to_json_text(
  self : WorkbenchOfflineArtifactBundleImportResponse,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchOfflineArtifactBundleImportResponse::passes_no_live_boundary(
  self : WorkbenchOfflineArtifactBundleImportResponse,
) -> Bool {
  self.schema == "isoproject.workbench.offline-artifact-import.v2" &&
  self.active_project_id.length() > 0 &&
  self.active_project_revision > 0 &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.runtime_observation_verified &&
  !self.trace_source_verified &&
  !self.live_evidence_claim &&
  (if self.detached_integrity_verified {
    self.source_workbench_composition_generation > 0 &&
    self.source_manifest_bundle_catalog_digest.length() > 0 &&
    self.source_manifest_bundle_resolution_digest.length() > 0
  } else {
    true
  }) &&
  (match self.preview {
    Some(preview) =>
      self.detached_integrity_verified &&
      preview.base_project_revision == self.active_project_revision &&
      preview.passes_no_live_boundary() &&
      (if preview.activation_ready {
        let composition_matches = preview.workbench_composition_generation ==
          self.source_workbench_composition_generation &&
          preview.manifest_bundle_catalog_digest ==
          self.source_manifest_bundle_catalog_digest &&
          preview.manifest_bundle_resolution_digest ==
          self.source_manifest_bundle_resolution_digest
        if composition_matches {
          self.status == "import-preview-ready" &&
          self.http_status == 200 &&
          self.issues.is_empty()
        } else {
          self.status == "composition-mismatch" &&
          self.http_status == 409 &&
          !self.issues.is_empty()
        }
      } else {
        self.status == "project-preview-rejected" &&
        self.http_status == preview.http_status &&
        !self.issues.is_empty()
      })
    None =>
      self.status != "import-preview-ready" &&
      !self.detached_integrity_verified &&
      !self.source_context_current &&
      !self.issues.is_empty()
  })
}

///|
pub(all) enum WorkbenchOfflineArtifactBundleExportLookup {
  Found(WorkbenchOfflineArtifactBundle, String)
  StaleContext
  NotFound
} derive(Debug)

///|
pub(all) struct WorkbenchOfflineArtifactBundleExportError {
  schema : String
  status : String
  http_status : Int
  issues : Array[String]
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchOfflineArtifactBundleExportError::to_json_text(
  self : WorkbenchOfflineArtifactBundleExportError,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchOfflineArtifactBundleExportError::passes_no_live_boundary(
  self : WorkbenchOfflineArtifactBundleExportError,
) -> Bool {
  !self.issues.is_empty() &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}
