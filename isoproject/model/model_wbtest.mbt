///|
fn digest(char : Char) -> String {
  char.to_string().repeat(64)
}

///|
fn model_policy_ref() -> @isoassurance.AssurancePolicyRef {
  try! @isoassurance.AssurancePolicyRef::new(
    policy_id="policy.offline.fixture",
    revision=1,
    digest_hex=digest('a'),
  )
}

///|
fn model_fixture() -> ProjectDocument {
  try! ProjectDocument::new(
    id="axis-project",
    name="Axis Project",
    devices=[
      try! DeviceNode::new(id="controller", label="Controller"),
      try! DeviceNode::new(id="axis", label="Axis", parent_id="controller"),
    ],
    applications=[
      try! Application::new(
        id="motion",
        label="Motion",
        object_contract_requirement_ids=["axis-contracts"],
        protocol_requirement_ids=["axis-protocol"],
        profile_requirement_ids=["cia402-profile"],
      ),
    ],
    deployments=[
      try! ApplicationDeployment::new(
        id="motion-on-axis",
        application_id="motion",
        device_id="axis",
        task_bindings=[
          try! TaskBinding::new(
            id="motion-cycle-binding",
            task_config_id="motion-cycle",
            link_requirement_id="ethernet-link",
            protocol_role_binding_ids=["axis-role"],
          ),
        ],
      ),
    ],
    timing_requirements=[
      try! TimingRequirement::new(
        id="one-ms",
        period_ns=1_000_000L,
        deadline_ns=800_000L,
      ),
    ],
    tasks=[
      try! TaskConfig::new(id="motion-cycle", timing_requirement_id="one-ms"),
    ],
    link_requirements=[
      try! LinkRequirement::new(
        id="ethernet-link",
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=Windowed,
        max_frame_octets=1518,
      ),
    ],
    protocol_role_bindings=[
      try! ProtocolRoleBinding::new(
        id="axis-role",
        protocol_requirement_id="axis-protocol",
        role="controller",
        device_id="axis",
        provider_requirement_id="cia402-provider",
      ),
    ],
    dependencies=try! ProjectDependencies::new(
      object_contracts=[
        try! ObjectContractRequirement::new(
          id="axis-contracts",
          contract_set_digest=digest('a'),
        ),
      ],
      protocols=[
        try! ProtocolRequirement::new(
          id="axis-protocol",
          protocol_id="AxisAuthority",
          protocol_digest=digest('b'),
        ),
      ],
      profiles=[
        try! ProfileRequirement::new(
          id="cia402-profile",
          profile_id="cia402",
          revision=1,
          profile_digest=digest('c'),
        ),
      ],
      providers=[
        try! ProviderRequirement::new(
          id="cia402-provider",
          provider_id="provider.cia402",
          manifest_id="manifest.cia402",
          manifest_revision=1,
          manifest_digest=digest('d'),
        ),
      ],
    ),
    run_presets=[
      try! RunPreset::new(
        id="sim",
        mode=Simulation,
        target=Wasm,
        deployment_ids=["motion-on-axis"],
        assurance_policy=model_policy_ref(),
        budget=try! RunBudget::new(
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
fn structural_project(
  devices : Array[DeviceNode],
  deployments : Array[ApplicationDeployment],
  selected_deployments : Array[String],
) -> ProjectDocument raise ProjectModelError {
  ProjectDocument::new(
    id="structural-project",
    name="Structural Project",
    devices~,
    applications=[try! Application::new(id="app", label="Application")],
    deployments~,
    timing_requirements=[
      try! TimingRequirement::new(id="timing", period_ns=100L),
    ],
    tasks=[try! TaskConfig::new(id="task", timing_requirement_id="timing")],
    link_requirements=[
      try! LinkRequirement::new(
        id="link",
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=Causal,
        max_frame_octets=64,
      ),
    ],
    dependencies=try! ProjectDependencies::new(),
    run_presets=[
      try! RunPreset::new(
        id="sim",
        mode=Simulation,
        target=Wasm,
        deployment_ids=selected_deployments,
        assurance_policy=model_policy_ref(),
        budget=try! RunBudget::new(
          max_trace_events=8,
          max_frames=4,
          max_frame_octets=64,
          max_duration_ns=100L,
        ),
      ),
    ],
  )
}

///|
test "project model validates references and copies collections" {
  let project = model_fixture()
  assert_eq(project.id().value(), "axis-project")
  assert_eq(project.run_preset("sim").unwrap().mode(), Simulation)
  let devices = project.devices()
  devices.clear()
  assert_eq(project.devices().length(), 2)
  let dependencies = project.dependencies().providers()
  dependencies.clear()
  assert_eq(project.dependencies().providers().length(), 1)
}

///|
test "project model rejects missing references" {
  let _ = ProjectDocument::new(
    id="bad-project",
    name="Bad",
    devices=[try! DeviceNode::new(id="controller", label="Controller")],
    applications=[try! Application::new(id="app", label="App")],
    deployments=[
      try! ApplicationDeployment::new(
        id="deployment",
        application_id="app",
        device_id="controller",
        task_bindings=[
          try! TaskBinding::new(
            id="binding",
            task_config_id="missing",
            link_requirement_id="link",
          ),
        ],
      ),
    ],
    timing_requirements=[try! TimingRequirement::new(id="timing", period_ns=1L)],
    tasks=[try! TaskConfig::new(id="task", timing_requirement_id="timing")],
    link_requirements=[
      try! LinkRequirement::new(
        id="link",
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=Causal,
        max_frame_octets=64,
      ),
    ],
    dependencies=try! ProjectDependencies::new(),
    run_presets=[
      try! RunPreset::new(
        id="sim",
        mode=Simulation,
        target=Wasm,
        deployment_ids=["deployment"],
        assurance_policy=model_policy_ref(),
        budget=try! RunBudget::new(
          max_trace_events=8,
          max_frames=4,
          max_frame_octets=64,
          max_duration_ns=100L,
        ),
      ),
    ],
  ) catch {
    MissingReference(kind, value) => {
      assert_eq(kind, "task binding task")
      assert_eq(value, "missing")
      return
    }
    _ => fail("expected missing task rejection")
  }
  fail("expected invalid project")
}

///|
test "project model rejects device cycles and globally ambiguous task bindings" {
  try {
    ignore(
      structural_project(
        [
          try! DeviceNode::new(id="a", label="A", parent_id="b"),
          try! DeviceNode::new(id="b", label="B", parent_id="a"),
        ],
        [
          try! ApplicationDeployment::new(
            id="deployment",
            application_id="app",
            device_id="a",
            task_bindings=[
              try! TaskBinding::new(
                id="binding",
                task_config_id="task",
                link_requirement_id="link",
              ),
            ],
          ),
        ],
        ["deployment"],
      ),
    )
    fail("expected device cycle rejection")
  } catch {
    InvalidValue(message) =>
      assert_eq(message, "device parent graph must be acyclic")
    _ => fail("expected device cycle rejection")
  }
  try {
    ignore(
      structural_project(
        [try! DeviceNode::new(id="device", label="Device")],
        [
          try! ApplicationDeployment::new(
            id="first",
            application_id="app",
            device_id="device",
            task_bindings=[
              try! TaskBinding::new(
                id="binding",
                task_config_id="task",
                link_requirement_id="link",
              ),
            ],
          ),
          try! ApplicationDeployment::new(
            id="second",
            application_id="app",
            device_id="device",
            task_bindings=[
              try! TaskBinding::new(
                id="binding",
                task_config_id="task",
                link_requirement_id="link",
              ),
            ],
          ),
        ],
        ["first", "second"],
      ),
    )
    fail("expected project-wide task binding identity rejection")
  } catch {
    DuplicateIdentity(kind, value) => {
      assert_eq(kind, "project task binding")
      assert_eq(value, "binding")
    }
    _ => fail("expected project-wide task binding identity rejection")
  }
}
