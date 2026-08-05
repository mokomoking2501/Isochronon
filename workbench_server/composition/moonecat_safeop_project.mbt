///|
priv enum MoonEcatSafeOpProjectContentDomain {
  MoonEcatSafeOpProjectContent
}

///|
impl @isocontent.ContentDomain for MoonEcatSafeOpProjectContentDomain with fn separator(
  _,
) {
  "isochronon.composition.moonecat-safeop-project"
}

///|
let moonecat_safeop_project_id : String = "moonecat-safeop-readonly"

///|
let moonecat_safeop_preset_id : String = "safeop-readonly"

///|
let moonecat_safeop_backend_id : String = "native.npcap"

///|
let moonecat_safeop_contract_requirement_id : String = "cia402-safeop-observation-contracts"

///|
let moonecat_safeop_protocol_requirement_id : String = "cia402-safeop-observation-protocol"

///|
let moonecat_safeop_profile_requirement_id : String = "moonecat-vt-ex-ca20-profile"

///|
let moonecat_safeop_provider_requirement_id : String = "moonecat-safeop-provider"

///|
let moonecat_safeop_deployment_id : String = "safeop-observation-on-axis"

///|
let moonecat_safeop_task_binding_id : String = "safeop-observation-cycle-binding"

///|
let moonecat_safeop_task_id : String = "safeop-observation-cycle"

///|
let moonecat_safeop_timing_id : String = "safeop-four-ms"

///|
let moonecat_safeop_link_id : String = "ethercat-link"

///|
pub struct MoonEcatSafeOpProjectComposition {
  priv revision_record : @storage.ProjectRevisionRecord
  priv runnable : @activation.RunnableRevision
  priv asset_bundle : MoonEcatSafeOpAssetBundle
  priv provider_manifest : MoonEcatProviderManifestPin
  priv assurance_policy : @isoassurance.AssurancePolicy
  priv digest : String
}

///|
pub fn moonecat_safeop_assurance_policy() -> @isoassurance.AssurancePolicy raise @application.WorkbenchApplicationError {
  @isoassurance.AssurancePolicy::new(
    policy_id="policy.moonecat.windows-npcap.safeop-readonly-pdo",
    revision=1,
    admission_operation=@isochronon_provider.safeop_readonly_pdo_operation_id,
    admission_environment=@ar7v_contract.ar7v_target_identity,
    requirements=[
      @isoassurance.ClaimRequirement::new(
        operation=@ar7v_contract.ar7v_link_scope_operation,
        environment=@ar7v_contract.ar7v_target_identity,
        verifier_id=@ar7v_contract.ar7m7_safeop_verifier_id,
      ),
      @isoassurance.ClaimRequirement::new(
        operation=@moonecat_assurance.safeop_pdo_assurance_scope,
        environment=@ar7v_contract.ar7v_target_identity,
        verifier_id=@ar7v_contract.ar7m7_safeop_verifier_id,
      ),
      @isoassurance.ClaimRequirement::new(
        operation=@moonecat_assurance.safeop_wkc_assurance_scope,
        environment=@ar7v_contract.ar7v_target_identity,
        verifier_id=@ar7v_contract.ar7m7_safeop_verifier_id,
      ),
    ],
    grant_ttl_ns=60_000_000_000L,
  ) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT SafeOp assurance policy: \{Repr(error)}",
      )
  }
}

///|
fn moonecat_safeop_provider_manifest(
  bundle : MoonEcatSafeOpAssetBundle,
) -> MoonEcatProviderManifestPin {
  let profile = bundle.profile().profile()
  let asset = bundle.asset()
  let filter = bundle.capture_filter()
  let provider_id = filter.provider_id()
  let manifest_id = "moonecat.safeop-readonly-pdo.manifest.v1"
  let revision = 1
  let builder = StringBuilder::new()
  for
    field in [
      @isochronon_provider.isochronon_provider_package_id(),
      provider_id,
      manifest_id,
      revision.to_string(),
      bundle.operation_id(),
      bundle.result_schema_id(),
      filter.asset_id(),
      filter.digest_hex(),
      bundle.policy().digest(),
      asset.asset_id(),
      asset.source_esi_sha256(),
      asset.projection_sha256(),
      asset.digest(),
      moonecat_profile_asset_identity(profile),
      profile.source_asset_id(),
      profile.source_sha256(),
      profile.digest(),
      bundle.binding().digest(),
      bundle.pdo_scope(),
      bundle.wkc_scope(),
      bundle.digest_hex(),
    ] {
    write_moonecat_composition_field(builder, field)
  }
  let digest = try! @isocontent.CanonicalBytes::new(
      MoonEcatProviderManifestContent,
      schema_version=1,
      @utf8.encode(builder.to_string()),
    )
    .digest()
    .to_hex()
  { provider_id, manifest_id, revision, digest }
}

///|
fn moonecat_safeop_budget() -> @model.RunBudget {
  try! @model.RunBudget::new(
    max_trace_events=@ar7v_contract.ar7m7_safeop_max_trace_events,
    max_frames=@ar7v_contract.ar7m7_safeop_max_frames,
    max_frame_octets=2048,
    max_duration_ns=@ar7v_contract.ar7m7_safeop_run_deadline_ns,
  )
}

///|
fn moonecat_safeop_project(
  bundle : MoonEcatSafeOpAssetBundle,
  manifest : MoonEcatProviderManifestPin,
  assurance_policy : @isoassurance.AssurancePolicy,
) -> @model.ProjectDocument {
  let contracts = @profile_cia402.cia402_safeop_readonly_observation_contracts()
  let protocol = @profile_cia402.cia402_safeop_readonly_observation_protocol()
  let profile = bundle.profile().profile()
  try! @model.ProjectDocument::new(
    id=moonecat_safeop_project_id,
    name="MoonECAT VT EX CA20 SafeOp Read-only Observation",
    devices=[
      try! @model.DeviceNode::new(id="controller", label="Controller"),
      try! @model.DeviceNode::new(
        id=bundle.binding().device_node_id(),
        label="VT EX CA20 Axis",
        parent_id="controller",
      ),
    ],
    applications=[
      try! @model.Application::new(
        id="safeop-observation",
        label="SafeOp Read-only Observation",
        object_contract_requirement_ids=[
          moonecat_safeop_contract_requirement_id,
        ],
        protocol_requirement_ids=[moonecat_safeop_protocol_requirement_id],
        profile_requirement_ids=[moonecat_safeop_profile_requirement_id],
      ),
    ],
    deployments=[
      try! @model.ApplicationDeployment::new(
        id=moonecat_safeop_deployment_id,
        application_id="safeop-observation",
        device_id=bundle.binding().device_node_id(),
        task_bindings=[
          try! @model.TaskBinding::new(
            id=moonecat_safeop_task_binding_id,
            task_config_id=moonecat_safeop_task_id,
            link_requirement_id=moonecat_safeop_link_id,
            protocol_role_binding_ids=[],
          ),
        ],
      ),
    ],
    timing_requirements=[
      try! @model.TimingRequirement::new(
        id=moonecat_safeop_timing_id,
        period_ns=4_000_000L,
        deadline_ns=2_000_000L,
      ),
    ],
    tasks=[
      try! @model.TaskConfig::new(
        id=moonecat_safeop_task_id,
        timing_requirement_id=moonecat_safeop_timing_id,
      ),
    ],
    link_requirements=[
      try! @model.LinkRequirement::new(
        id=moonecat_safeop_link_id,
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
        id=bundle.binding().protocol_role_binding_id(),
        protocol_requirement_id=moonecat_safeop_protocol_requirement_id,
        role="controller",
        device_id=bundle.binding().device_node_id(),
        provider_requirement_id=moonecat_safeop_provider_requirement_id,
      ),
    ],
    dependencies=try! @model.ProjectDependencies::new(
      object_contracts=[
        try! @model.ObjectContractRequirement::new(
          id=moonecat_safeop_contract_requirement_id,
          contract_set_digest=contracts.digest_hex(),
        ),
      ],
      protocols=[
        try! @model.ProtocolRequirement::new(
          id=moonecat_safeop_protocol_requirement_id,
          protocol_id=protocol.protocol_id(),
          protocol_digest=protocol.digest_hex(),
        ),
      ],
      profiles=[
        try! @model.ProfileRequirement::new(
          id=moonecat_safeop_profile_requirement_id,
          profile_id=moonecat_profile_asset_identity(profile),
          revision=moonecat_profile_asset_revision,
          profile_digest=profile.digest(),
        ),
      ],
      providers=[
        try! @model.ProviderRequirement::new(
          id=moonecat_safeop_provider_requirement_id,
          provider_id=manifest.provider_id(),
          manifest_id=manifest.manifest_id(),
          manifest_revision=manifest.revision(),
          manifest_digest=manifest.digest_hex(),
        ),
      ],
    ),
    run_presets=[
      try! @model.RunPreset::new(
        id=moonecat_safeop_preset_id,
        mode=@model.Native,
        target=@model.NativeHost,
        deployment_ids=[moonecat_safeop_deployment_id],
        assurance_policy=assurance_policy.reference(),
        budget=moonecat_safeop_budget(),
      ),
    ],
  )
}

///|
fn moonecat_safeop_catalog(
  bundle : MoonEcatSafeOpAssetBundle,
  manifest : MoonEcatProviderManifestPin,
) -> @activation.ProjectCompilationCatalog {
  let profile = bundle.profile().profile()
  try! @activation.ProjectCompilationCatalog::new(
    generation=1L,
    object_contracts=[
      try! @activation.ObjectContractRegistration::new(
        requirement_id=moonecat_safeop_contract_requirement_id,
        contracts=@profile_cia402.cia402_safeop_readonly_observation_contracts(),
      ),
    ],
    protocols=[
      try! @activation.ProtocolRegistration::new(
        requirement_id=moonecat_safeop_protocol_requirement_id,
        protocol=@profile_cia402.cia402_safeop_readonly_observation_protocol(),
      ),
    ],
    profiles=[
      try! @activation.ProfileOffer::new(
        profile_id=moonecat_profile_asset_identity(profile),
        revision=moonecat_profile_asset_revision,
        digest=profile.digest(),
      ),
    ],
    provider_manifests=[
      try! @activation.ProviderManifestOffer::new(
        provider_id=manifest.provider_id(),
        manifest_id=manifest.manifest_id(),
        revision=manifest.revision(),
        digest=manifest.digest_hex(),
      ),
    ],
    backends=[
      try! @activation.BackendOffer::new(
        backend_id=moonecat_safeop_backend_id,
        mode=@model.Native,
        target=@model.NativeHost,
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Windowed,
        budget=moonecat_safeop_budget(),
      ),
    ],
    runners=[],
    runner_assignments=[],
  )
}

///|
pub fn exact_vt_ex_ca20_safeop_project_composition() -> MoonEcatSafeOpProjectComposition raise @application.WorkbenchApplicationError {
  let bundle = exact_vt_ex_ca20_safeop_asset_bundle()
  let manifest = moonecat_safeop_provider_manifest(bundle)
  let assurance_policy = moonecat_safeop_assurance_policy()
  let project = moonecat_safeop_project(bundle, manifest, assurance_policy)
  let revision = try! @document.ProjectRevision::new(1L)
  let catalog = moonecat_safeop_catalog(bundle, manifest)
  let inspection = @activation.inspect_project(
    project, revision, catalog, moonecat_safeop_preset_id,
  )
  if !inspection.passes() {
    raise @application.InvalidComposition(
      "MoonECAT SafeOp project inspection was rejected",
    )
  }
  let activated = @activation.activate_project(inspection) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT SafeOp project activation: \{Repr(error)}",
      )
  }
  let record = @storage.ProjectRevisionRecord::new(project, activated) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT SafeOp revision record: \{Repr(error)}",
      )
  }
  let runnable = @activation.promote_runnable_revision(
    activated,
    @activation.RuntimeAvailability::new(
      composition_pin=catalog.pin(),
      backend_ids=[try! @model.backend_id(moonecat_safeop_backend_id)],
      runner_ids=[],
      service_budget=moonecat_safeop_budget(),
    ),
    now_ns=1L,
  ) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT SafeOp runnable revision: \{Repr(error)}",
      )
  }
  resolve_moonecat_safeop_project_composition(record, runnable, bundle)
}

///|
pub fn resolve_moonecat_safeop_project_composition(
  record : @storage.ProjectRevisionRecord,
  runnable : @activation.RunnableRevision,
  bundle : MoonEcatSafeOpAssetBundle,
) -> MoonEcatSafeOpProjectComposition raise @application.WorkbenchApplicationError {
  let activated = runnable.activated()
  if !record.matches_activated(activated) {
    raise @application.InvalidComposition(
      "MoonECAT SafeOp revision record and runnable do not share one closure",
    )
  }
  let document = record.document()
  let manifest = moonecat_safeop_provider_manifest(bundle)
  let assurance_policy = moonecat_safeop_assurance_policy()
  let contracts = @profile_cia402.cia402_safeop_readonly_observation_contracts()
  let protocol = @profile_cia402.cia402_safeop_readonly_observation_protocol()
  let profile = bundle.profile().profile()
  let expected_project = moonecat_safeop_project(
    bundle, manifest, assurance_policy,
  )
  let expected_revision_pin = @document.ProjectRevisionPin::new(
    expected_project,
    try! @document.ProjectRevision::new(1L),
  )
  let expected_catalog_pin = moonecat_safeop_catalog(bundle, manifest).pin()
  if document.id().value() != moonecat_safeop_project_id ||
    record.pin().revision().value() != 1L ||
    record.pin().document_digest().to_hex() !=
    expected_revision_pin.document_digest().to_hex() ||
    record.composition_generation() != expected_catalog_pin.generation() ||
    record.composition_digest() != expected_catalog_pin.digest_hex() {
    raise @application.InvalidComposition(
      "MoonECAT SafeOp project revision or composition catalog is not exact",
    )
  }
  let selected_assets = record.selected_assets()
  if selected_assets.length() != 4 ||
    !contains_exact_selected_asset(
      selected_assets,
      @activation.ObjectContractDependency,
      moonecat_safeop_contract_requirement_id,
      "",
      moonecat_safeop_contract_requirement_id,
      1,
      contracts.digest_hex(),
    ) ||
    !contains_exact_selected_asset(
      selected_assets,
      @activation.ProtocolDependency,
      moonecat_safeop_protocol_requirement_id,
      "",
      protocol.protocol_id(),
      1,
      protocol.digest_hex(),
    ) ||
    !contains_exact_selected_asset(
      selected_assets,
      @activation.ProfileDependency,
      moonecat_safeop_profile_requirement_id,
      "",
      moonecat_profile_asset_identity(profile),
      moonecat_profile_asset_revision,
      profile.digest(),
    ) ||
    !contains_exact_selected_asset(
      selected_assets,
      @activation.ProviderManifestDependency,
      moonecat_safeop_provider_requirement_id,
      manifest.provider_id(),
      manifest.manifest_id(),
      manifest.revision(),
      manifest.digest_hex(),
    ) {
    raise @application.InvalidComposition(
      "MoonECAT SafeOp selected asset closure is not exact",
    )
  }
  guard document.protocol_role_binding(
      bundle.binding().protocol_role_binding_id(),
    )
    is Some(role) &&
    role.role() == "controller" &&
    role.device_id() == bundle.binding().device_node_id() &&
    role.protocol_requirement_id() == moonecat_safeop_protocol_requirement_id &&
    role.provider_requirement_id() == moonecat_safeop_provider_requirement_id else {
    raise @application.InvalidComposition(
      "MoonECAT SafeOp provider binding is not owned by the exact project role",
    )
  }
  guard document.deployment(moonecat_safeop_deployment_id) is Some(deployment) &&
    deployment.device_id() == bundle.binding().device_node_id() &&
    deployment.task_bindings() is [task_binding] &&
    task_binding.id() == moonecat_safeop_task_binding_id &&
    task_binding.protocol_role_binding_ids().is_empty() else {
    raise @application.InvalidComposition(
      "MoonECAT SafeOp deployment is not operation-only",
    )
  }
  let plan = activated.plan()
  let inspection = activated.inspection()
  if plan.preset_id() != moonecat_safeop_preset_id ||
    plan.mode() != @model.Native ||
    plan.target() != @model.NativeHost ||
    plan.backend_id().value() != moonecat_safeop_backend_id ||
    plan.deployment_ids() != [moonecat_safeop_deployment_id] ||
    plan.task_binding_ids() != [moonecat_safeop_task_binding_id] ||
    plan.assurance_policy() != assurance_policy.reference() ||
    !same_safeop_budget(plan.resolved_budget(), moonecat_safeop_budget()) ||
    !inspection.runner_requirements().is_empty() ||
    !inspection.runner_assignments().is_empty() ||
    !activated.runner_assignments().is_empty() {
    raise @application.InvalidComposition(
      "MoonECAT SafeOp runnable is not the exact operation-only plan",
    )
  }
  guard inspection.resolved_links() is [link] &&
    link.deployment_id() == moonecat_safeop_deployment_id &&
    link.task_binding_id() == moonecat_safeop_task_binding_id &&
    link.link_requirement_id() == moonecat_safeop_link_id &&
    link.backend_id().value() == moonecat_safeop_backend_id else {
    raise @application.InvalidComposition(
      "MoonECAT SafeOp resolved link is not exact",
    )
  }
  let builder = StringBuilder::new()
  for
    field in [
      record.digest_hex(),
      runnable.pin().digest_hex(),
      bundle.digest_hex(),
      manifest.digest_hex(),
      assurance_policy.digest_hex(),
      bundle.operation_id(),
      moonecat_safeop_backend_id,
    ] {
    write_moonecat_composition_field(builder, field)
  }
  let digest = try! @isocontent.CanonicalBytes::new(
      MoonEcatSafeOpProjectContent,
      schema_version=1,
      @utf8.encode(builder.to_string()),
    )
    .digest()
    .to_hex()
  {
    revision_record: record,
    runnable,
    asset_bundle: bundle,
    provider_manifest: manifest,
    assurance_policy,
    digest,
  }
}

///|
fn contains_exact_selected_asset(
  assets : ArrayView[@storage.SelectedProjectAssetPin],
  kind : @activation.ResolvedDependencyKind,
  requirement_id : String,
  owner_identity : String,
  asset_identity : String,
  revision : Int,
  digest : String,
) -> Bool {
  assets.any(asset => {
    asset.kind() == kind &&
    asset.requirement_id() == requirement_id &&
    asset.owner_identity() == owner_identity &&
    asset.asset_identity() == asset_identity &&
    asset.revision() == revision &&
    asset.digest() == digest
  })
}

///|
fn same_safeop_budget(
  left : @model.RunBudget,
  right : @model.RunBudget,
) -> Bool {
  left.max_trace_events() == right.max_trace_events() &&
  left.max_frames() == right.max_frames() &&
  left.max_frame_octets() == right.max_frame_octets() &&
  left.max_duration_ns() == right.max_duration_ns()
}

///|
pub fn MoonEcatSafeOpProjectComposition::revision_record(
  self : MoonEcatSafeOpProjectComposition,
) -> @storage.ProjectRevisionRecord {
  self.revision_record
}

///|
pub fn MoonEcatSafeOpProjectComposition::runnable(
  self : MoonEcatSafeOpProjectComposition,
) -> @activation.RunnableRevision {
  self.runnable
}

///|
pub fn MoonEcatSafeOpProjectComposition::asset_bundle(
  self : MoonEcatSafeOpProjectComposition,
) -> MoonEcatSafeOpAssetBundle {
  self.asset_bundle
}

///|
pub fn MoonEcatSafeOpProjectComposition::provider_id(
  self : MoonEcatSafeOpProjectComposition,
) -> String {
  self.provider_manifest.provider_id()
}

///|
pub fn MoonEcatSafeOpProjectComposition::provider_manifest_id(
  self : MoonEcatSafeOpProjectComposition,
) -> String {
  self.provider_manifest.manifest_id()
}

///|
pub fn MoonEcatSafeOpProjectComposition::provider_manifest_revision(
  self : MoonEcatSafeOpProjectComposition,
) -> Int {
  self.provider_manifest.revision()
}

///|
pub fn MoonEcatSafeOpProjectComposition::provider_manifest_digest(
  self : MoonEcatSafeOpProjectComposition,
) -> String {
  self.provider_manifest.digest_hex()
}

///|
pub fn MoonEcatSafeOpProjectComposition::verifier_id(
  _self : MoonEcatSafeOpProjectComposition,
) -> String {
  @ar7v_contract.ar7m7_safeop_verifier_id
}

///|
pub fn MoonEcatSafeOpProjectComposition::assurance_policy(
  self : MoonEcatSafeOpProjectComposition,
) -> @isoassurance.AssurancePolicy {
  self.assurance_policy
}

///|
pub fn MoonEcatSafeOpProjectComposition::digest_hex(
  self : MoonEcatSafeOpProjectComposition,
) -> String {
  self.digest
}
