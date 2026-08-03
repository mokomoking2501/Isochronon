///|
pub(all) enum WorkbenchCompositionContentDomain {
  WorkbenchCompositionContent
}

///|
pub impl @isocontent.ContentDomain for WorkbenchCompositionContentDomain with fn separator(
  _,
) {
  "isochronon.workbench.composition"
}

///|
let default_backend_id : String = "composition.sim"

///|
fn default_assurance_policy() -> @isoassurance.AssurancePolicyRef {
  try! @isoassurance.AssurancePolicyRef::new(
    policy_id="policy.offline.default",
    revision=1,
    digest_hex="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
  )
}

///|
pub fn default_workbench_application() -> @application.WorkbenchApplication raise @application.WorkbenchApplicationError {
  @application.WorkbenchApplication::new(
    default_workbench_composition(),
    project_store=@storage.InMemoryProjectRevisionStore::new(),
    journal_store=@storage.InMemoryRunJournalStore::new(),
    artifact_store=@storage.InMemoryArtifactStore::new(),
  )
}

///|
pub fn default_workbench_composition() -> @application.WorkbenchComposition raise @application.WorkbenchApplicationError {
  workbench_composition(
    project=default_project(),
    catalog_factory=(project, revision) => default_catalog(project, revision),
    conformance=default_conformance_registrations(),
  )
}

///|
pub fn default_moonecat_identity_composition() -> MoonEcatIdentityComposition raise @application.WorkbenchApplicationError {
  let project = default_project()
  let revision = try! @document.ProjectRevision::new(1L)
  let catalog = default_catalog(project, revision)
  let inspection = @activation.inspect_project(
    project, revision, catalog, "selected",
  )
  if !inspection.passes() {
    raise @application.InvalidComposition(
      "default MoonECAT identity project inspection was rejected",
    )
  }
  let activated = @activation.activate_project(inspection) catch {
    error =>
      raise @application.InvalidComposition(
        "default MoonECAT identity activation: \{Repr(error)}",
      )
  }
  let record = @storage.ProjectRevisionRecord::new(project, activated) catch {
    error =>
      raise @application.InvalidComposition(
        "default MoonECAT identity revision record: \{Repr(error)}",
      )
  }
  default_moonecat_identity_selection(record)
}

///|
/// The commissioning VerificationRun pins the same stored project revision as
/// the normal workbench, but its provider operation selects a separate native
/// backend in RunPermit/RunConfiguration. It is not a second runner plan.
pub fn default_verification_runnable() -> @activation.RunnableRevision raise @application.WorkbenchApplicationError {
  let project = default_project()
  let revision = try! @document.ProjectRevision::new(1L)
  let catalog = default_catalog(project, revision)
  let inspection = @activation.inspect_project(
    project, revision, catalog, "selected",
  )
  if !inspection.passes() {
    raise @application.InvalidComposition(
      "default verification project inspection was rejected",
    )
  }
  let activated = @activation.activate_project(inspection) catch {
    error =>
      raise @application.InvalidComposition(
        "default verification activation: \{Repr(error)}",
      )
  }
  @activation.promote_runnable_revision(
    activated,
    @activation.RuntimeAvailability::new(
      composition_pin=catalog.pin(),
      backend_ids=[try! @model.backend_id(default_backend_id)],
      runner_ids=[try! @model.runner_id(@provider_profinet.profinet_runner_id)],
      service_budget=default_budget(),
    ),
    now_ns=1L,
  ) catch {
    error =>
      raise @application.InvalidComposition(
        "default verification runnable: \{Repr(error)}",
      )
  }
}

///|
fn workbench_composition(
  project~ : @model.ProjectDocument,
  catalog_factory~ : (@model.ProjectDocument, @document.ProjectRevision) -> @activation.ProjectCompilationCatalog raise @application.WorkbenchApplicationError,
  conformance~ : Array[@application.ConformanceRegistration],
) -> @application.WorkbenchComposition raise @application.WorkbenchApplicationError {
  let revision = try! @document.ProjectRevision::new(1L)
  let provider_catalog = try! @provider_contracts.ProviderBundleCatalog::new([
    @provider_profinet.profinet_provider_bundle(),
    // Closed-world but unselected entries must not affect exact activation.
    @provider_modbus.modbus_provider_bundle(),
  ])
  let backend_registration = try! @backends.simulation_backend_registration(
    id=try! @runtime.BackendId::new(default_backend_id),
    seed=71,
    propagation_ns=5L,
  )
  let backend_catalog = try! @runtime.BackendCatalog::new([backend_registration])
  let catalog = catalog_factory(project, revision)
  let inspection = @activation.inspect_project(
    project, revision, catalog, "selected",
  )
  if !inspection.passes() {
    raise @application.InvalidComposition(
      "MoonECAT composition project inspection was rejected",
    )
  }
  let activated = @activation.activate_project(inspection) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT composition activation: \{Repr(error)}",
      )
  }
  let revision_record = @storage.ProjectRevisionRecord::new(project, activated) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT revision record: \{Repr(error)}",
      )
  }
  let moonecat_identity = default_moonecat_identity_selection(revision_record)
  let composition_digest = composition_digest(
    catalog.pin().digest_hex(),
    provider_catalog.digest_hex(),
    backend_catalog.digest().to_hex(),
    moonecat_identity.digest_hex(),
  )
  @application.WorkbenchComposition::new(
    generation=1L,
    digest=composition_digest,
    initial_project=project,
    initial_revision=revision,
    preset_id="selected",
    provider_catalog~,
    backend_catalog~,
    catalog_factory~,
    availability_factory=catalog => {
      @activation.RuntimeAvailability::new(
        composition_pin=catalog.pin(),
        backend_ids=[try! @model.backend_id(default_backend_id)],
        runner_ids=[
          try! @model.runner_id(@provider_profinet.profinet_runner_id),
        ],
        service_budget=default_budget(),
      ) catch {
        error =>
          raise @application.InvalidComposition(
            "runtime availability: \{Repr(error)}",
          )
      }
    },
    configuration_factory=(session_id, assignment) => {
      @runtime.RunConfiguration::new(
        session_id~,
        generation=1L,
        backend_id=try! @runtime.BackendId::new(assignment.backend_id().value()),
        catalog=backend_catalog,
        fault_program=@fault.FaultPlan::new(seed=73).compile(),
        fault_permit=None,
        allow_native_execution=false,
      ) catch {
        error =>
          raise @application.InvalidComposition(
            "run configuration: \{Repr(error)}",
          )
      }
    },
    conformance~,
    host_providers=[
      {
        provider_id: @provider_profinet.profinet_provider_id,
        runner_ids: [@provider_profinet.profinet_runner_id],
      },
      {
        provider_id: @provider_modbus.modbus_provider_manifest()
        .provider_id()
        .value(),
        runner_ids: @provider_modbus.modbus_provider_manifest()
        .runner_ids()
        .map(id => id.value()),
      },
    ],
  )
}

///|
fn default_conformance_registrations() -> Array[
  @application.ConformanceRegistration,
] {
  [
    try! @application.ConformanceRegistration::new(
      provider_id=@provider_profinet.profinet_provider_id,
      evaluate_fn=evaluate_profinet_trace,
    ),
  ]
}

///|
fn evaluate_profinet_trace(
  trace : @trace.RunTraceArtifact,
) -> @isoconformance.ConformanceVerdict raise @application.WorkbenchApplicationError {
  @provider_contracts.check_trace(
    trace~,
    contracts=@trace_bridge.profinet_offline_contracts(),
    protocol=@trace_bridge.profinet_offline_protocol(),
    bindings=@trace_bridge.profinet_offline_bindings(),
  ) catch {
    error =>
      raise @application.ConformanceEvaluation("PROFINET: \{Repr(error)}")
  }
}

///|
pub fn default_project() -> @model.ProjectDocument {
  let ec_profile = default_moonecat_profile()
  let cia_contracts = @profile_cia402.cia402_object_contracts()
  let cia_protocol = @profile_cia402.cia402_enable_fault_reset_protocol()
  let pn_contracts = @trace_bridge.profinet_offline_contracts()
  let pn_protocol = @trace_bridge.profinet_offline_protocol()
  let ec_manifest = try! moonecat_identity_provider_manifest(ec_profile)
  let pn_manifest = @provider_profinet.profinet_provider_manifest()
  try! @model.ProjectDocument::new(
    id="workbench-multi-protocol",
    name="Workbench Multi Protocol",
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
        profile_requirement_ids=["moonecat-device-profile"],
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
          id="moonecat-device-profile",
          profile_id=moonecat_profile_asset_identity(ec_profile),
          revision=moonecat_profile_asset_revision,
          profile_digest=ec_profile.digest(),
        ),
      ],
      providers=[
        try! @model.ProviderRequirement::new(
          id="moonecat-provider",
          provider_id=ec_manifest.provider_id(),
          manifest_id=ec_manifest.manifest_id(),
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
        mode=@model.Simulation,
        target=@model.Wasm,
        deployment_ids=["io-on-device"],
        assurance_policy=default_assurance_policy(),
        budget=default_budget(),
      ),
    ],
  )
}

///|
fn default_catalog(
  project : @model.ProjectDocument,
  revision : @document.ProjectRevision,
  runner_assignments? : Array[@activation.RunnerAssignmentOffer]? = None,
) -> @activation.ProjectCompilationCatalog {
  let ec_profile = default_moonecat_profile()
  let cia_contracts = @profile_cia402.cia402_object_contracts()
  let cia_protocol = @profile_cia402.cia402_enable_fault_reset_protocol()
  let pn_contracts = @trace_bridge.profinet_offline_contracts()
  let pn_protocol = @trace_bridge.profinet_offline_protocol()
  let ec_manifest = try! moonecat_identity_provider_manifest(ec_profile)
  let pn_manifest = @provider_profinet.profinet_provider_manifest()
  let revision_pin = @document.ProjectRevisionPin::new(project, revision)
  let resolved_runner_assignments = match runner_assignments {
    Some(values) => values
    None =>
      [
        try! @activation.RunnerAssignmentOffer::new(
          revision_pin~,
          preset_id="selected",
          deployment_id="io-on-device",
          task_binding_id="io-cycle-binding",
          protocol_role_binding_id="profinet-controller",
          runner_id=@provider_profinet.profinet_runner_id,
          backend_id=default_backend_id,
        ),
      ]
  }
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
        profile_id=moonecat_profile_asset_identity(ec_profile),
        revision=moonecat_profile_asset_revision,
        digest=ec_profile.digest(),
      ),
    ],
    provider_manifests=[
      try! @activation.ProviderManifestOffer::new(
        provider_id=ec_manifest.provider_id(),
        manifest_id=ec_manifest.manifest_id(),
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
        backend_id=default_backend_id,
        mode=@model.Simulation,
        target=@model.Wasm,
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Windowed,
        budget=default_budget(),
      ),
    ],
    runners=[
      try! @activation.RunnerOffer::new(
        runner_id=@provider_profinet.profinet_runner_id,
        provider_id=@provider_profinet.profinet_provider_id,
        backend_ids=[default_backend_id],
        modes=[@model.Simulation],
        targets=[@model.Wasm],
      ),
    ],
    runner_assignments=resolved_runner_assignments,
  )
}

///|
fn default_budget() -> @model.RunBudget {
  try! @model.RunBudget::new(
    max_trace_events=4096,
    max_frames=1024,
    max_frame_octets=2048,
    max_duration_ns=50_000_000L,
  )
}

///|
fn composition_digest(
  project_catalog_digest : String,
  provider_catalog_digest : String,
  backend_catalog_digest : String,
  moonecat_identity_digest : String,
) -> String {
  let text = project_catalog_digest +
    "|" +
    provider_catalog_digest +
    "|" +
    backend_catalog_digest +
    "|" +
    moonecat_identity_digest
  try! @isocontent.CanonicalBytes::new(
    WorkbenchCompositionContent,
    schema_version=1,
    @utf8.encode(text),
  )
  .digest()
  .to_hex()
}
