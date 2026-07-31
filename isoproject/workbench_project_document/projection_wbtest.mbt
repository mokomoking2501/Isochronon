///|
fn projection_project() -> @model.ProjectDocument {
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
        required_evidence=@model.Compiled,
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

///|
fn projection_catalog() -> @activation.ProjectCompilationCatalog {
  let budget = try! @model.RunBudget::new(
    max_trace_events=2048,
    max_frames=512,
    max_frame_octets=2048,
    max_duration_ns=20_000_000L,
  )
  try! @activation.ProjectCompilationCatalog::new(
    generation=7L,
    backends=[
      try! @activation.BackendOffer::new(
        backend_id="simulation",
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
test "workbench projection cannot reinterpret project compilation" {
  let inspection = @activation.inspect_project(
    projection_project(),
    try! @document.ProjectRevision::new(4L),
    projection_catalog(),
    "simulation",
  )
  assert_true(inspection.passes())
  let projected = workbench_project_inspection(inspection)
  assert_true(projected.passes())
  assert_eq(projected.project_id(), "isochronon-fixture")
  assert_eq(projected.revision(), 4L)
  assert_eq(projected.composition_generation(), 7L)
  assert_eq(projected.mode(), Some("simulation"))
  assert_eq(projected.target(), Some("wasm"))
  assert_eq(projected.backend_id(), Some("simulation"))
  assert_eq(projected.runner_requirement_count(), 0)
  assert_eq(projected.runner_assignment_count(), 0)
  assert_eq(projected.rejection_codes().length(), 0)
  let activated = try! @activation.activate_project(inspection)
  let active_projection = workbench_activated_project(activated)
  assert_eq(
    active_projection.inspection().inspection_digest(),
    projected.inspection_digest(),
  )
  assert_eq(active_projection.activated_pin_digest().length(), 64)
}
