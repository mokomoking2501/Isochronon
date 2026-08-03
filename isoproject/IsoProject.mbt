///|
/// Stable headless IsoProject facade.

///|
pub fn package_id() -> String {
  "isoproject"
}

///|
pub fn interface_version() -> Int {
  2
}

///|
pub using @production_admission {
  type ProductionAdmissionError,
  type ProductionAdmissionReceipt,
  type ProductionAdmissionRequest,
  type ProductionAdmissionResult,
  type ProductionRunSelectionSlot,
  admit_production_run,
}

///|
pub using @model {
  type ProjectDocument,
  type ProjectId,
  type RunMode,
  type RunTarget,
}

///|
pub using @document {
  type ProjectDocumentError,
  type ProjectRevision,
  type ProjectRevisionPin,
  import_project_document_yaml,
  project_document_digest_hex,
  project_document_from_canonical_json,
  project_document_to_canonical_json,
}

///|
pub using @activation {
  type ActivatedProjectRevision,
  type ActivatedRevisionPin,
  type BackendCompositionPin,
  type ConsumedRunPermit,
  type OperationEffect,
  type RunPermit,
  type RunPermitSubject,
  type ProjectCompilationCatalog,
  type ProjectCompilationError,
  type ProjectActivationSlot,
  type ProjectInspection,
  type ProjectRejection,
  type ProjectRejectionCode,
  type RunProfilePlan,
  type RunnerAssignment,
  type RunnableRevision,
  type RunnableRevisionPin,
  type RuntimeAvailability,
  activate_project,
  inspect_project,
  promote_runnable_revision,
}

///|
/// Protocol-neutral fixture for public facade and external-consumer tests.
pub fn project_document_fixture() -> @model.ProjectDocument {
  try! @model.ProjectDocument::new(
    id="isochronon-fixture",
    name="Isochronon Fixture",
    devices=[try! @model.DeviceNode::new(id="host", label="Host")],
    applications=[try! @model.Application::new(id="app", label="Application")],
    deployments=[
      try! @model.ApplicationDeployment::new(
        id="deployment",
        application_id="app",
        device_id="host",
        task_bindings=[
          try! @model.TaskBinding::new(
            id="task-binding",
            task_config_id="task",
            link_requirement_id="link",
          ),
        ],
      ),
    ],
    timing_requirements=[
      try! @model.TimingRequirement::new(
        id="timing",
        period_ns=1_000_000L,
        deadline_ns=1_000_000L,
      ),
    ],
    tasks=[
      try! @model.TaskConfig::new(id="task", timing_requirement_id="timing"),
    ],
    link_requirements=[
      try! @model.LinkRequirement::new(
        id="link",
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Causal,
        max_frame_octets=1518,
      ),
    ],
    dependencies=try! @model.ProjectDependencies::new(),
    run_presets=[
      try! @model.RunPreset::new(
        id="simulation",
        mode=@model.Simulation,
        target=@model.Wasm,
        deployment_ids=["deployment"],
        assurance_policy=try! @isoassurance.AssurancePolicyRef::new(
          policy_id="policy.offline.fixture",
          revision=1,
          digest_hex="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
        ),
        budget=try! @model.RunBudget::new(
          max_trace_events=1024,
          max_frames=256,
          max_frame_octets=1518,
          max_duration_ns=10_000_000L,
        ),
      ),
    ],
  )
}
