///|
/// Temporary headless projection consumed by the application reset in AR6.
///
/// This package owns no codec, compiler, catalog, revision counter, endpoint
/// schema, or persistence. It only projects an already compiled inspection.
pub struct WorkbenchProjectInspection {
  priv project_id : String
  priv revision : Int64
  priv document_digest : String
  priv composition_generation : Int64
  priv composition_digest : String
  priv inspection_digest : String
  priv selected_preset_id : String
  priv plan_digest : String?
  priv mode : String?
  priv target : String?
  priv backend_id : String?
  priv resolved_dependency_count : Int
  priv resolved_link_count : Int
  priv runner_requirement_count : Int
  priv runner_assignment_count : Int
  priv rejection_codes : Array[String]
}

///|
pub fn workbench_project_inspection(
  inspection : @activation.ProjectInspection,
) -> WorkbenchProjectInspection {
  let revision_pin = inspection.revision_pin()
  let composition_pin = inspection.composition_pin()
  let rejection_codes = inspection
    .rejections()
    .map(rejection => rejection.code().label())
  rejection_codes.sort_by((left, right) => left.compare(right))
  match inspection.plan() {
    Some(plan) =>
      {
        project_id: revision_pin.project_id().value(),
        revision: revision_pin.revision().value(),
        document_digest: revision_pin.document_digest().to_hex(),
        composition_generation: composition_pin.generation(),
        composition_digest: composition_pin.digest_hex(),
        inspection_digest: inspection.digest_hex(),
        selected_preset_id: inspection.selected_preset_id(),
        plan_digest: Some(plan.digest_hex()),
        mode: Some(plan.mode().label()),
        target: Some(plan.target().label()),
        backend_id: Some(plan.backend_id().value()),
        resolved_dependency_count: inspection.resolved_dependencies().length(),
        resolved_link_count: inspection.resolved_links().length(),
        runner_requirement_count: inspection.runner_requirements().length(),
        runner_assignment_count: inspection.runner_assignments().length(),
        rejection_codes,
      }
    None =>
      {
        project_id: revision_pin.project_id().value(),
        revision: revision_pin.revision().value(),
        document_digest: revision_pin.document_digest().to_hex(),
        composition_generation: composition_pin.generation(),
        composition_digest: composition_pin.digest_hex(),
        inspection_digest: inspection.digest_hex(),
        selected_preset_id: inspection.selected_preset_id(),
        plan_digest: None,
        mode: None,
        target: None,
        backend_id: None,
        resolved_dependency_count: inspection.resolved_dependencies().length(),
        resolved_link_count: inspection.resolved_links().length(),
        runner_requirement_count: inspection.runner_requirements().length(),
        runner_assignment_count: inspection.runner_assignments().length(),
        rejection_codes,
      }
  }
}

///|
pub fn WorkbenchProjectInspection::project_id(
  self : WorkbenchProjectInspection,
) -> String {
  self.project_id
}

///|
pub fn WorkbenchProjectInspection::revision(
  self : WorkbenchProjectInspection,
) -> Int64 {
  self.revision
}

///|
pub fn WorkbenchProjectInspection::document_digest(
  self : WorkbenchProjectInspection,
) -> String {
  self.document_digest
}

///|
pub fn WorkbenchProjectInspection::composition_generation(
  self : WorkbenchProjectInspection,
) -> Int64 {
  self.composition_generation
}

///|
pub fn WorkbenchProjectInspection::composition_digest(
  self : WorkbenchProjectInspection,
) -> String {
  self.composition_digest
}

///|
pub fn WorkbenchProjectInspection::inspection_digest(
  self : WorkbenchProjectInspection,
) -> String {
  self.inspection_digest
}

///|
pub fn WorkbenchProjectInspection::selected_preset_id(
  self : WorkbenchProjectInspection,
) -> String {
  self.selected_preset_id
}

///|
pub fn WorkbenchProjectInspection::plan_digest(
  self : WorkbenchProjectInspection,
) -> String? {
  self.plan_digest
}

///|
pub fn WorkbenchProjectInspection::mode(
  self : WorkbenchProjectInspection,
) -> String? {
  self.mode
}

///|
pub fn WorkbenchProjectInspection::target(
  self : WorkbenchProjectInspection,
) -> String? {
  self.target
}

///|
pub fn WorkbenchProjectInspection::backend_id(
  self : WorkbenchProjectInspection,
) -> String? {
  self.backend_id
}

///|
pub fn WorkbenchProjectInspection::resolved_dependency_count(
  self : WorkbenchProjectInspection,
) -> Int {
  self.resolved_dependency_count
}

///|
pub fn WorkbenchProjectInspection::resolved_link_count(
  self : WorkbenchProjectInspection,
) -> Int {
  self.resolved_link_count
}

///|
pub fn WorkbenchProjectInspection::runner_requirement_count(
  self : WorkbenchProjectInspection,
) -> Int {
  self.runner_requirement_count
}

///|
pub fn WorkbenchProjectInspection::runner_assignment_count(
  self : WorkbenchProjectInspection,
) -> Int {
  self.runner_assignment_count
}

///|
pub fn WorkbenchProjectInspection::rejection_codes(
  self : WorkbenchProjectInspection,
) -> Array[String] {
  self.rejection_codes.copy()
}

///|
pub fn WorkbenchProjectInspection::passes(
  self : WorkbenchProjectInspection,
) -> Bool {
  self.rejection_codes.is_empty()
}

///|
pub struct WorkbenchActivatedProject {
  priv inspection : WorkbenchProjectInspection
  priv activated_pin_digest : String
}

///|
pub fn workbench_activated_project(
  activated : @activation.ActivatedProjectRevision,
) -> WorkbenchActivatedProject {
  {
    inspection: workbench_project_inspection(activated.inspection()),
    activated_pin_digest: activated.pin().digest_hex(),
  }
}

///|
pub fn WorkbenchActivatedProject::inspection(
  self : WorkbenchActivatedProject,
) -> WorkbenchProjectInspection {
  self.inspection
}

///|
pub fn WorkbenchActivatedProject::activated_pin_digest(
  self : WorkbenchActivatedProject,
) -> String {
  self.activated_pin_digest
}
