///|
priv struct ExternalComposition {
  activated : @activation.ActivatedProjectRevision
  runnable : @activation.RunnableRevision
}

///|
fn external_project(
  mode : @model.RunMode,
  target : @model.RunTarget,
) -> @model.ProjectDocument {
  let cia_profile = @profile_cia402.cia402_profile_manifest()
  let cia_contracts = @profile_cia402.cia402_object_contracts()
  let cia_protocol = @profile_cia402.cia402_enable_fault_reset_protocol()
  let pn_contracts = @trace_bridge.profinet_offline_contracts()
  let pn_protocol = @trace_bridge.profinet_offline_protocol()
  let ec_manifest = @provider_moonecat.moonecat_provider_manifest()
  let pn_manifest = @provider_profinet.profinet_provider_manifest()
  try! @model.ProjectDocument::new(
    id="multi-protocol-project",
    name="Multi Protocol Project",
    devices=[
      try! @model.DeviceNode::new(id="controller", label="Controller"),
      try! @model.DeviceNode::new(
        id="ethercat-axis",
        label="EtherCAT Axis",
        parent_id="controller",
      ),
      try! @model.DeviceNode::new(
        id="profinet-device",
        label="PROFINET Device",
        parent_id="controller",
      ),
    ],
    applications=[
      try! @model.Application::new(
        id="motion",
        label="Motion",
        object_contract_requirement_ids=["cia-contracts"],
        protocol_requirement_ids=["cia-protocol"],
        profile_requirement_ids=["cia-profile"],
      ),
      try! @model.Application::new(
        id="io",
        label="IO",
        object_contract_requirement_ids=["pn-contracts"],
        protocol_requirement_ids=["pn-protocol"],
        profile_requirement_ids=[],
      ),
    ],
    deployments=[
      try! @model.ApplicationDeployment::new(
        id="motion-on-axis",
        application_id="motion",
        device_id="ethercat-axis",
        task_bindings=[
          try! @model.TaskBinding::new(
            id="motion-cycle-binding",
            task_config_id="motion-cycle",
            link_requirement_id="industrial-link",
            protocol_role_binding_ids=["ethercat-controller"],
          ),
        ],
      ),
      try! @model.ApplicationDeployment::new(
        id="io-on-device",
        application_id="io",
        device_id="profinet-device",
        task_bindings=[
          try! @model.TaskBinding::new(
            id="io-cycle-binding",
            task_config_id="io-cycle",
            link_requirement_id="industrial-link",
            protocol_role_binding_ids=["profinet-controller"],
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
      try! @model.TaskConfig::new(
        id="motion-cycle",
        timing_requirement_id="one-ms",
      ),
      try! @model.TaskConfig::new(id="io-cycle", timing_requirement_id="one-ms"),
    ],
    link_requirements=[
      try! @model.LinkRequirement::new(
        id="industrial-link",
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Causal,
        max_frame_octets=1518,
      ),
    ],
    protocol_role_bindings=[
      try! @model.ProtocolRoleBinding::new(
        id="ethercat-controller",
        protocol_requirement_id="cia-protocol",
        role="controller",
        device_id="ethercat-axis",
        provider_requirement_id="moonecat-provider",
      ),
      try! @model.ProtocolRoleBinding::new(
        id="profinet-controller",
        protocol_requirement_id="pn-protocol",
        role="controller",
        device_id="profinet-device",
        provider_requirement_id="profinet-provider",
      ),
    ],
    dependencies=try! @model.ProjectDependencies::new(
      object_contracts=[
        try! @model.ObjectContractRequirement::new(
          id="cia-contracts",
          contract_set_digest=cia_contracts.digest_hex(),
        ),
        try! @model.ObjectContractRequirement::new(
          id="pn-contracts",
          contract_set_digest=pn_contracts.digest_hex(),
        ),
      ],
      protocols=[
        try! @model.ProtocolRequirement::new(
          id="cia-protocol",
          protocol_id=cia_protocol.protocol_id(),
          protocol_digest=cia_protocol.digest_hex(),
        ),
        try! @model.ProtocolRequirement::new(
          id="pn-protocol",
          protocol_id=pn_protocol.protocol_id(),
          protocol_digest=pn_protocol.digest_hex(),
        ),
      ],
      profiles=[
        try! @model.ProfileRequirement::new(
          id="cia-profile",
          profile_id=cia_profile.profile_id(),
          revision=cia_profile.revision(),
          profile_digest=cia_profile.digest_hex(),
        ),
      ],
      providers=[
        try! @model.ProviderRequirement::new(
          id="moonecat-provider",
          provider_id=ec_manifest.provider_id().value(),
          manifest_id=ec_manifest.manifest_id().value(),
          manifest_revision=ec_manifest.revision(),
          manifest_digest=ec_manifest.digest_hex(),
        ),
        try! @model.ProviderRequirement::new(
          id="profinet-provider",
          provider_id=pn_manifest.provider_id().value(),
          manifest_id=pn_manifest.manifest_id().value(),
          manifest_revision=pn_manifest.revision(),
          manifest_digest=pn_manifest.digest_hex(),
        ),
      ],
    ),
    run_presets=[
      try! @model.RunPreset::new(
        id="selected",
        mode~,
        target~,
        deployment_ids=["motion-on-axis", "io-on-device"],
        required_evidence=@model.ContractTested,
        budget=external_budget(),
      ),
    ],
  )
}

///|
fn external_catalog(
  project : @model.ProjectDocument,
  revision : @document.ProjectRevision,
  mode : @model.RunMode,
  target : @model.RunTarget,
  backend_id : String,
) -> @activation.ProjectCompilationCatalog {
  let cia_profile = @profile_cia402.cia402_profile_manifest()
  let cia_contracts = @profile_cia402.cia402_object_contracts()
  let cia_protocol = @profile_cia402.cia402_enable_fault_reset_protocol()
  let pn_contracts = @trace_bridge.profinet_offline_contracts()
  let pn_protocol = @trace_bridge.profinet_offline_protocol()
  let ec_manifest = @provider_moonecat.moonecat_provider_manifest()
  let pn_manifest = @provider_profinet.profinet_provider_manifest()
  let revision_pin = @document.ProjectRevisionPin::new(project, revision)
  try! @activation.ProjectCompilationCatalog::new(
    generation=1L,
    object_contracts=[
      try! @activation.ObjectContractRegistration::new(
        requirement_id="cia-contracts",
        contracts=cia_contracts,
      ),
      try! @activation.ObjectContractRegistration::new(
        requirement_id="pn-contracts",
        contracts=pn_contracts,
      ),
    ],
    protocols=[
      try! @activation.ProtocolRegistration::new(
        requirement_id="cia-protocol",
        protocol=cia_protocol,
      ),
      try! @activation.ProtocolRegistration::new(
        requirement_id="pn-protocol",
        protocol=pn_protocol,
      ),
    ],
    profiles=[
      try! @activation.ProfileOffer::new(
        profile_id=cia_profile.profile_id(),
        revision=cia_profile.revision(),
        digest=cia_profile.digest_hex(),
      ),
    ],
    provider_manifests=[
      try! @activation.ProviderManifestOffer::new(
        provider_id=ec_manifest.provider_id().value(),
        manifest_id=ec_manifest.manifest_id().value(),
        revision=ec_manifest.revision(),
        digest=ec_manifest.digest_hex(),
      ),
      try! @activation.ProviderManifestOffer::new(
        provider_id=pn_manifest.provider_id().value(),
        manifest_id=pn_manifest.manifest_id().value(),
        revision=pn_manifest.revision(),
        digest=pn_manifest.digest_hex(),
      ),
    ],
    backends=[
      try! @activation.BackendOffer::new(
        backend_id~,
        mode~,
        target~,
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Windowed,
        evidence=@model.ContractTested,
        budget=external_budget(),
      ),
    ],
    runners=[
      try! @activation.RunnerOffer::new(
        runner_id=@provider_moonecat.moonecat_runner_id,
        provider_id=@provider_moonecat.moonecat_provider_id,
        backend_ids=[backend_id],
        modes=[mode],
        targets=[target],
      ),
      try! @activation.RunnerOffer::new(
        runner_id=@provider_profinet.profinet_runner_id,
        provider_id=@provider_profinet.profinet_provider_id,
        backend_ids=[backend_id],
        modes=[mode],
        targets=[target],
      ),
    ],
    runner_assignments=[
      try! @activation.RunnerAssignmentOffer::new(
        revision_pin~,
        preset_id="selected",
        deployment_id="motion-on-axis",
        task_binding_id="motion-cycle-binding",
        protocol_role_binding_id="ethercat-controller",
        runner_id=@provider_moonecat.moonecat_runner_id,
        backend_id~,
      ),
      try! @activation.RunnerAssignmentOffer::new(
        revision_pin~,
        preset_id="selected",
        deployment_id="io-on-device",
        task_binding_id="io-cycle-binding",
        protocol_role_binding_id="profinet-controller",
        runner_id=@provider_profinet.profinet_runner_id,
        backend_id~,
      ),
    ],
  )
}

///|
fn external_composition(
  mode : @model.RunMode,
  target : @model.RunTarget,
  backend_id : String,
) -> ExternalComposition {
  let project = external_project(mode, target)
  let revision = try! @document.ProjectRevision::new(1L)
  let catalog = external_catalog(project, revision, mode, target, backend_id)
  let inspection = @activation.inspect_project(
    project, revision, catalog, "selected",
  )
  if !inspection.passes() {
    abort("external multi-protocol project inspection failed")
  }
  let activated = try! @activation.activate_project(inspection)
  let availability = try! @activation.RuntimeAvailability::new(
    composition_pin=catalog.pin(),
    backend_ids=[try! @model.backend_id(backend_id)],
    runner_ids=[
      try! @model.runner_id(@provider_moonecat.moonecat_runner_id),
      try! @model.runner_id(@provider_profinet.profinet_runner_id),
    ],
    service_budget=external_budget(),
    evidence=@model.ContractTested,
  )
  let permit = if mode == @model.Native {
    Some(
      try! @activation.OperationPermit::new(
        activated_pin=activated.pin(),
        backend_id=activated.plan().backend_id(),
        subject=try! @activation.OperationSubject::runner_execution(
          activated
          .runner_assignments()
          .map(assignment => assignment.runner_id()),
        ),
        target=target.label(),
        effect=@activation.OpenInterface,
        expires_at_ns=10_000L,
        nonce="native-contract-permit",
      ),
    )
  } else {
    None
  }
  let runnable = match permit {
    Some(value) =>
      try! @activation.promote_runnable_revision(
        activated,
        availability,
        now_ns=1L,
        permit=value,
      )
    None =>
      try! @activation.promote_runnable_revision(
        activated,
        availability,
        now_ns=1L,
      )
  }
  { activated, runnable }
}

///|
fn external_budget() -> @model.RunBudget {
  try! @model.RunBudget::new(
    max_trace_events=4096,
    max_frames=1024,
    max_frame_octets=2048,
    max_duration_ns=50_000_000L,
  )
}

///|
fn ethercat_cycle_frame() -> Bytes {
  let builder = @ec_protocol.FrameBuilder::new()
  ignore(
    try! builder.add(
      @ec_protocol.FPRD,
      @ec_protocol.configured_address(1U, @ec_protocol.reg_type),
      Bytes::new(1),
    ),
  )
  builder.build().encode()
}

///|
fn lockwire_catalog(
  mode : @model.RunMode,
  backend_id : String,
) -> @runtime.BackendCatalog {
  let id = try! @runtime.BackendId::new(backend_id)
  let registration = match mode {
    @model.Simulation =>
      try! @backends.simulation_backend_registration(
        id~,
        seed=11,
        propagation_ns=5L,
      )
    @model.Replay =>
      try! @backends.replay_backend_registration(
        id~,
        expected_tx=[ethercat_cycle_frame()],
        replay_rx=[ethercat_cycle_frame()],
      )
    @model.Fault =>
      try! @backends.simulation_backend_registration(
        id~,
        seed=12,
        propagation_ns=5L,
      )
    @model.Native => try! @backends.native_contract_backend_registration(id~)
  }
  try! @runtime.BackendCatalog::new([registration])
}

///|
fn lockwire_configuration(
  mode : @model.RunMode,
  backend_id : String,
  catalog : @runtime.BackendCatalog,
) -> @runtime.RunConfiguration {
  let plan = @fault.FaultPlan::new(seed=13)
  if mode == @model.Fault {
    plan.add_rule(
      try! @fault.FaultRule::new(
        @fault.Delay(@core.Duration::from_ns(40L)),
        @fault.Once,
      ),
    )
  }
  try! @runtime.RunConfiguration::new(
    session_id="external-" + mode.label(),
    generation=1L,
    backend_id=try! @runtime.BackendId::new(backend_id),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
}

///|
fn external_provider_catalog() -> @provider_contracts.ProviderBundleCatalog {
  try! @provider_contracts.ProviderBundleCatalog::new([
    @provider_moonecat.moonecat_provider_bundle(),
    @provider_profinet.profinet_provider_bundle(),
    // A valid but unselected bundle must not affect exact project resolution.
    @provider_modbus.modbus_provider_bundle(),
  ])
}

///|
pub fn provider_catalog_digest_is_order_independent() -> Bool {
  let first = try! @provider_contracts.ProviderBundleCatalog::new([
    @provider_moonecat.moonecat_provider_bundle(),
    @provider_profinet.profinet_provider_bundle(),
    @provider_modbus.modbus_provider_bundle(),
  ])
  let second = try! @provider_contracts.ProviderBundleCatalog::new([
    @provider_modbus.modbus_provider_bundle(),
    @provider_profinet.profinet_provider_bundle(),
    @provider_moonecat.moonecat_provider_bundle(),
  ])
  first.digest_hex() == second.digest_hex()
}

///|
pub fn provider_catalog_digest() -> String {
  external_provider_catalog().digest_hex()
}

///|
fn assignment_for(
  composition : ExternalComposition,
  runner_id : String,
) -> @activation.RunnerAssignment {
  let matches = composition.activated
    .runner_assignments()
    .filter(assignment => assignment.runner_id().value() == runner_id)
  guard matches is [assignment] else {
    abort("external runner assignment was not exact")
  }
  assignment
}

///|
pub fn run_moonecat_backend_matrix() -> Array[String] {
  let digests : Array[String] = []
  for
    item in [
      (@model.Simulation, @model.Wasm, "composition.sim"),
      (@model.Replay, @model.Wasm, "composition.replay"),
      (@model.Fault, @model.Wasm, "composition.fault"),
      (@model.Native, @model.NativeHost, "composition.native-contract"),
    ] {
    let (mode, target, backend_id) = item
    let composition = external_composition(mode, target, backend_id)
    let backend_catalog = lockwire_catalog(mode, backend_id)
    let configuration = lockwire_configuration(
      mode, backend_id, backend_catalog,
    )
    let runner = try! external_provider_catalog().select_runner_for_activated(
      activated=composition.activated,
      provider_id=try! @model.provider_id(
        @provider_moonecat.moonecat_provider_id,
      ),
      runner_id=try! @model.runner_id(@provider_moonecat.moonecat_runner_id),
    )
    let prepared = try! runner.prepare(
      runnable=composition.runnable,
      assignment=assignment_for(
        composition, @provider_moonecat.moonecat_runner_id,
      ),
      configuration~,
      catalog=backend_catalog,
    )
    try! prepared.start()
    let requests_more = try! prepared.poll()
    if requests_more {
      abort("MoonECAT one-cycle runner unexpectedly requested another poll")
    }
    let artifact = try! prepared.stop()
    try! prepared.cleanup()
    if !@trace.TraceChecker::new(artifact.trace()).passes() {
      abort("MoonECAT runner trace failed structural validation")
    }
    if @trace.MetricProjection::new(artifact.trace()).count(@trace.TxSubmitted) !=
      1 {
      abort("MoonECAT runner did not execute exactly one protocol cycle")
    }
    if artifact.manifest_digest() !=
      @provider_moonecat.moonecat_provider_manifest().digest_hex() {
      abort("MoonECAT runner manifest provenance changed")
    }
    if artifact.provider_bundle_digest() !=
      @provider_moonecat.moonecat_provider_bundle().digest_hex() {
      abort("MoonECAT runner bundle provenance changed")
    }
    if artifact.run_profile_plan_digest() !=
      composition.activated.plan().digest_hex() {
      abort("MoonECAT runner plan provenance changed")
    }
    digests.push(artifact.trace().digest_hex())
  }
  digests
}

///|
pub fn run_profinet_offline_from_multi_protocol_project() -> String {
  let composition = external_composition(
    @model.Simulation,
    @model.Wasm,
    "composition.sim",
  )
  let backend_catalog = lockwire_catalog(@model.Simulation, "composition.sim")
  let configuration = lockwire_configuration(
    @model.Simulation,
    "composition.sim",
    backend_catalog,
  )
  let runner = try! external_provider_catalog().select_runner_for_activated(
    activated=composition.activated,
    provider_id=try! @model.provider_id(@provider_profinet.profinet_provider_id),
    runner_id=try! @model.runner_id(@provider_profinet.profinet_runner_id),
  )
  let prepared = try! runner.prepare(
    runnable=composition.runnable,
    assignment=assignment_for(
      composition, @provider_profinet.profinet_runner_id,
    ),
    configuration~,
    catalog=backend_catalog,
  )
  try! prepared.start()
  let mut more = true
  while more {
    more = try! prepared.poll()
  }
  let artifact = try! prepared.stop()
  try! prepared.cleanup()
  if !@trace.TraceChecker::new(artifact.trace()).passes() {
    abort("PROFINET offline provider trace failed")
  }
  artifact.trace().digest_hex()
}

///|
pub fn run_count_slaves_commissioning_action() -> Int {
  let composition = external_composition(
    @model.Simulation,
    @model.Wasm,
    "composition.sim",
  )
  let backend_catalog = lockwire_catalog(@model.Simulation, "composition.sim")
  let configuration = lockwire_configuration(
    @model.Simulation,
    "composition.sim",
    backend_catalog,
  )
  let permit = try! @activation.OperationPermit::new(
    activated_pin=composition.activated.pin(),
    backend_id=composition.activated.plan().backend_id(),
    subject=try! @activation.OperationSubject::commissioning_action(
      @provider_moonecat.moonecat_count_slaves_action_id,
    ),
    target="fixture-link",
    effect=@activation.OpenInterface,
    expires_at_ns=100L,
    nonce="commissioning-permit",
  )
  let action = try! external_provider_catalog().select_action_for_activated(
    activated=composition.activated,
    provider_id=try! @model.provider_id(@provider_moonecat.moonecat_provider_id),
    action_id=@provider_moonecat.moonecat_count_slaves_action_id,
  )
  let receipt = try! action.execute(
    activated=composition.activated,
    permit~,
    target="fixture-link",
    now_ns=1L,
    configuration~,
    catalog=backend_catalog,
  )
  if composition.activated
    .runner_assignments()
    .any(assignment => {
      assignment.runner_id().value() ==
      @provider_moonecat.moonecat_count_slaves_action_id
    }) {
    abort("commissioning action leaked into runner assignments")
  }
  if receipt.trace() is None {
    abort("commissioning action returned no Lockwire trace")
  }
  if receipt.provider_bundle_digest() !=
    @provider_moonecat.moonecat_provider_bundle().digest_hex() {
    abort("commissioning action bundle provenance changed")
  }
  guard receipt.facts() is [fact] else {
    abort("count-slaves action returned unexpected facts")
  }
  if fact != "slave_count=0" {
    abort("count-slaves fact was unexpected: " + fact)
  }
  0
}
