///|
fn external_catalog() -> @activation.ProjectCompilationCatalog {
  let budget = try! @model.RunBudget::new(
    max_trace_events=2048,
    max_frames=512,
    max_frame_octets=2048,
    max_duration_ns=20_000_000L,
  )
  try! @activation.ProjectCompilationCatalog::new(
    generation=11L,
    backends=[
      try! @activation.BackendOffer::new(
        backend_id="external-simulation",
        mode=@model.Simulation,
        target=@model.Wasm,
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Windowed,
        evidence=@model.ContractTested,
        budget~,
      ),
    ],
    runners=[],
  )
}

///|
pub fn external_activation_lifecycle() -> String {
  let canonical = @project.project_document_to_canonical_json(
    @project.project_document_fixture(),
  )
  let decoded = try! @project.project_document_from_canonical_json(canonical)
  let catalog = external_catalog()
  let revision = try! @document.ProjectRevision::new(3L)
  let inspection = @project.inspect_project(
    decoded, revision, catalog, "simulation",
  )
  let activated = try! @project.activate_project(inspection)
  let availability = try! @activation.RuntimeAvailability::new(
    composition_pin=catalog.pin(),
    backend_ids=[try! @model.backend_id("external-simulation")],
    runner_ids=[],
    service_budget=try! @model.RunBudget::new(
      max_trace_events=2048,
      max_frames=512,
      max_frame_octets=2048,
      max_duration_ns=20_000_000L,
    ),
    evidence=@model.ContractTested,
  )
  let runnable = try! @project.promote_runnable_revision(
    activated,
    availability,
    now_ns=100L,
  )
  runnable.pin().digest_hex()
}

///|
pub fn external_revision_storage_lifecycle() -> Int64 {
  let document = @project.project_document_fixture()
  let revision = try! @document.ProjectRevision::new(8L)
  let store = @storage.InMemoryProjectRevisionStore::new()
  let pin = @document.ProjectRevisionPin::new(document, revision)
  try! @storage.ProjectRevisionStore::save(store, pin, document)
  guard @storage.ProjectRevisionStore::load(store, document.id(), revision)
    is Some(_) else {
    abort("saved revision was not loadable through the public storage port")
  }
  guard @storage.ProjectRevisionStore::latest_pin(store, document.id())
    is Some(latest) else {
    abort("saved revision had no latest pin")
  }
  latest.revision().value()
}
