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
        budget~,
      ),
    ],
    runners=[],
  )
}

///|
pub fn external_verification_operation_step() -> String {
  let artifact = try! @verification_run.VerificationEvidenceArtifact::new(
    owner="external-provider",
    schema_id="external.provider.partial.v1",
    canonical_bytes=b"external-partial-evidence",
  )
  let source = [artifact]
  let step = try! @verification_run.VerificationOperationStepResult::failed(
    source,
    detail="external provider retained partial evidence",
  )
  source.clear()
  let detached = step.artifacts()
  detached.clear()
  guard step.artifacts() is [retained] &&
    step.failure_detail() == Some("external provider retained partial evidence") else {
    abort("operation step result was not defensive")
  }
  retained.digest_hex()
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
  let catalog = external_catalog()
  let activated = try! @project.activate_project(
    @project.inspect_project(document, revision, catalog, "simulation"),
  )
  let filesystem = @storage.MemoryStorageFileSystem::new()
  let store = @storage.FileStorage::new(filesystem)
  let record = try! @storage.ProjectRevisionRecord::new(document, activated)
  try! @storage.ProjectRevisionStore::save(store, record)
  let reopened = @storage.FileStorage::new(filesystem.reboot())
  let loaded = try! @storage.ProjectRevisionStore::load(
    reopened,
    document.id(),
    revision,
  )
  guard loaded is Some(_) else {
    abort("saved revision was not loadable through the public storage port")
  }
  let latest_record = try! @storage.ProjectRevisionStore::latest(
    reopened,
    document.id(),
  )
  guard latest_record is Some(latest) else {
    abort("saved revision had no latest pin")
  }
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
  )
  ignore(
    try! @storage.promote_stored_runnable_revision(
      reopened,
      activated,
      availability,
      now_ns=100L,
    ),
  )
  latest.pin().revision().value()
}

///|
pub fn external_artifact_graph_lifecycle() -> Int {
  let filesystem = @storage.MemoryStorageFileSystem::new()
  let storage = @storage.FileStorage::new(filesystem)
  let blob_digest = "8".repeat(64)
  let claim_digest = "9".repeat(64)
  let garbage_digest = "a".repeat(64)
  try! @storage.ArtifactStore::put(
    storage,
    try! @storage.ArtifactGraphNode::evidence_blob(
      artifact_digest=blob_digest,
      canonical_payload=b"external-blob",
    ),
  )
  try! @storage.ArtifactStore::put(
    storage,
    try! @storage.ArtifactGraphNode::verification_claim(
      artifact_digest=claim_digest,
      references=[blob_digest],
      canonical_payload=b"external-claim",
    ),
  )
  try! @storage.ArtifactStore::put(
    storage,
    try! @storage.ArtifactGraphNode::evidence_blob(
      artifact_digest=garbage_digest,
      canonical_payload=b"external-garbage",
    ),
  )
  try! @storage.ArtifactStore::pin_claim(storage, claim_digest)
  let resolved = try! @storage.ArtifactStore::resolve_claim_graph(
    storage, claim_digest,
  )
  let collected = try! storage.collect_garbage()
  resolved.reachable_digests().length() + collected.removed_digests().length()
}
