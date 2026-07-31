///|
/// AR4 keeps this module only as a separate-module public facade consumer.
/// The Workbench application and typed client are rebuilt as AR6 release units.
fn main {
  let project = @project.project_document_fixture()
  println(@project.project_document_to_canonical_json(project))
}
