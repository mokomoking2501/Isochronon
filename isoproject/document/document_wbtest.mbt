///|
fn repeated_digest(char : Char) -> String {
  char.to_string().repeat(64)
}

///|
fn document_policy_ref() -> @isoassurance.AssurancePolicyRef {
  try! @isoassurance.AssurancePolicyRef::new(
    policy_id="policy.offline.fixture",
    revision=1,
    digest_hex=repeated_digest('a'),
  )
}

///|
fn document_fixture() -> @model.ProjectDocument {
  try! @model.ProjectDocument::new(
    id="axis-project",
    name="Axis Project",
    devices=[
      try! @model.DeviceNode::new(id="controller", label="Controller"),
      try! @model.DeviceNode::new(
        id="axis",
        label="Axis",
        parent_id="controller",
      ),
    ],
    applications=[
      try! @model.Application::new(
        id="motion",
        label="Motion",
        object_contract_requirement_ids=["axis-contracts"],
        protocol_requirement_ids=["axis-protocol"],
      ),
    ],
    deployments=[
      try! @model.ApplicationDeployment::new(
        id="motion-on-axis",
        application_id="motion",
        device_id="axis",
        task_bindings=[
          try! @model.TaskBinding::new(
            id="cycle-binding",
            task_config_id="cycle",
            link_requirement_id="link",
            protocol_role_binding_ids=["axis-role"],
          ),
        ],
      ),
    ],
    timing_requirements=[
      try! @model.TimingRequirement::new(
        id="one-ms",
        period_ns=1_000_000L,
        deadline_ns=900_000L,
      ),
    ],
    tasks=[
      try! @model.TaskConfig::new(id="cycle", timing_requirement_id="one-ms"),
    ],
    link_requirements=[
      try! @model.LinkRequirement::new(
        id="link",
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Windowed,
        max_frame_octets=1518,
      ),
    ],
    protocol_role_bindings=[
      try! @model.ProtocolRoleBinding::new(
        id="axis-role",
        protocol_requirement_id="axis-protocol",
        role="controller",
        device_id="axis",
        provider_requirement_id="provider",
      ),
    ],
    dependencies=try! @model.ProjectDependencies::new(
      object_contracts=[
        try! @model.ObjectContractRequirement::new(
          id="axis-contracts",
          contract_set_digest=repeated_digest('a'),
        ),
      ],
      protocols=[
        try! @model.ProtocolRequirement::new(
          id="axis-protocol",
          protocol_id="AxisAuthority",
          protocol_digest=repeated_digest('b'),
        ),
      ],
      providers=[
        try! @model.ProviderRequirement::new(
          id="provider",
          provider_id="provider.cia402",
          manifest_id="manifest.cia402",
          manifest_revision=1,
          manifest_digest=repeated_digest('c'),
        ),
      ],
    ),
    run_presets=[
      try! @model.RunPreset::new(
        id="sim",
        mode=@model.Simulation,
        target=@model.Wasm,
        deployment_ids=["motion-on-axis"],
        assurance_policy=document_policy_ref(),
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
test "project document canonical codec and typed revision pin are stable" {
  let project = document_fixture()
  let canonical = project_document_to_canonical_json(project)
  let decoded = try! project_document_from_canonical_json(canonical)
  assert_eq(project_document_to_canonical_json(decoded), canonical)
  assert_eq(
    project_document_digest_hex(decoded),
    project_document_digest_hex(project),
  )
  let pin = ProjectRevisionPin::new(project, try! ProjectRevision::new(7L))
  assert_true(pin.matches(decoded))
  assert_eq(pin.revision().value(), 7L)
}

///|
test "project document rejects non canonical and unknown JSON" {
  let canonical = project_document_to_canonical_json(document_fixture())
  ignore(project_document_from_canonical_json(" " + canonical)) catch {
    NonCanonicalJson => ()
    _ => fail("expected non canonical whitespace rejection")
  }
  let unknown = "{\"unknown\":false," + canonical[1:].to_owned()
  ignore(project_document_from_canonical_json(unknown)) catch {
    InvalidJson(_) | NonCanonicalJson => ()
    _ => fail("expected unknown field rejection")
  }
}

///|
test "explicit YAML import delegates to canonical JSON owner" {
  let project = document_fixture()
  let encoded = export_project_document_yaml_import(project)
  let imported = try! import_project_document_yaml(encoded)
  assert_eq(
    project_document_digest_hex(imported),
    project_document_digest_hex(project),
  )
  ignore(import_project_document_yaml("project_id: axis-project")) catch {
    InvalidYamlImport(_) => ()
    _ => fail("expected explicit import shape rejection")
  }
  ignore(
    import_project_document_yaml(
      "canonical_json: |\n  " + "x".repeat(project_document_byte_capacity() + 1),
    ),
  ) catch {
    DocumentTooLarge(_) => ()
    _ => fail("expected bounded YAML import rejection")
  }
}
