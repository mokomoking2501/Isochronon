///|
priv enum MoonEcatFullRunProjectContentDomain {
  MoonEcatFullRunProjectContent
}

///|
impl @isocontent.ContentDomain for MoonEcatFullRunProjectContentDomain with fn separator(
  _,
) {
  "isochronon.composition.moonecat-full-run-project"
}

///|
let moonecat_full_run_project_id : String = "moonecat-full-run"

///|
let moonecat_full_run_profile_requirement_id : String = "moonecat-full-run-vt-ex-ca20-profile"

///|
let moonecat_full_run_application_profile_requirement_id : String = "moonecat-full-run-cia402-profile"

///|
let moonecat_full_run_provider_requirement_id : String = "moonecat-full-run-provider"

///|
let moonecat_full_run_deployment_id : String = "full-run-on-axis"

///|
let moonecat_full_run_task_binding_id : String = "full-run-cycle-binding"

///|
let moonecat_full_run_task_id : String = "full-run-cycle"

///|
let moonecat_full_run_timing_id : String = "full-run-four-ms"

///|
let moonecat_full_run_link_id : String = "ethercat-full-run-link"

///|
let moonecat_full_run_environment : String = @fixed_npcap_target.fixed_npcap_target_identity

///|
let moonecat_full_run_verifier_id : String = "moonecat.full-run.verifier.v1"

///|
pub fn moonecat_full_run_verifier_identity() -> String {
  moonecat_full_run_verifier_id
}

///|
pub fn moonecat_full_run_verification_operation_id() -> String {
  moonecat_full_run_operation_contract().operation_id()
}

///|
pub struct MoonEcatFullRunProjectComposition {
  priv revision_record : @storage.ProjectRevisionRecord
  priv runnable : @activation.RunnableRevision
  priv asset_bundle : MoonEcatFullRunAssetBundle
  priv network_plan : @network_plan.EtherCatNetworkPlan
  priv provider_manifest : MoonEcatProviderManifestPin
  priv live_assurance_plan : MoonEcatFullRunLiveAssurancePlan
  priv assurance_policy : @isoassurance.AssurancePolicy
  priv selected_mode : @model.RunMode
  priv digest : String
}

///|
fn moonecat_full_run_preset_id(mode : @model.RunMode) -> String {
  "full-run-" + mode.label()
}

///|
fn moonecat_full_run_backend_id(mode : @model.RunMode) -> String {
  match mode {
    @model.Simulation => "lockwire.simulation"
    @model.Replay => "lockwire.replay"
    @model.Fault => "lockwire.fault-over-simulation"
    @model.Native => "native.npcap"
  }
}

///|
fn moonecat_full_run_budget() -> @model.RunBudget {
  try! @model.RunBudget::new(
    max_trace_events=65_536,
    max_frames=65_536,
    max_frame_octets=2_048,
    max_duration_ns=30_000_000_000L,
  )
}

///|
fn moonecat_full_run_assurance_policy_from_plan(
  plan : MoonEcatFullRunLiveAssurancePlan,
) -> @isoassurance.AssurancePolicy raise @application.WorkbenchApplicationError {
  let entries = plan.entries()
  if entries.length() != 9 ||
    !entries.any(entry => entry.operation() == "moonecat.cyclic-rxpdo") {
    raise @application.InvalidComposition(
      "MoonECAT full-run live assurance plan is not the exact nine-scope closure",
    )
  }
  @isoassurance.AssurancePolicy::new(
    policy_id="policy.moonecat.windows-npcap.full-run",
    revision=2,
    admission_operation="moonecat.cyclic-rxpdo",
    admission_environment=plan.environment(),
    requirements=entries.map(entry => {
      @isoassurance.ClaimRequirement::new(
        operation=entry.operation(),
        environment=plan.environment(),
        verifier_id=plan.verifier_id(),
      )
    }),
    grant_ttl_ns=60_000_000_000L,
  ) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT full-run assurance policy: \{Repr(error)}",
      )
  }
}

///|
pub fn moonecat_full_run_assurance_policy() -> @isoassurance.AssurancePolicy raise @application.WorkbenchApplicationError {
  moonecat_full_run_assurance_policy_from_plan(
    try! moonecat_full_run_live_assurance_plan(),
  )
}

///|
fn moonecat_full_run_provider_manifest(
  bundle : MoonEcatFullRunAssetBundle,
) -> MoonEcatProviderManifestPin {
  let operation = bundle.operation_contract()
  let plan_template = bundle.plan_template()
  guard bundle.profiles() is [profile] && bundle.bindings() is [binding] else {
    abort("exact MoonECAT full-run asset lost its single-device closure")
  }
  let provider_id = operation.capture_filter().provider_id()
  let manifest_id = "moonecat.run-cyclic.manifest.v3"
  let revision = 3
  let builder = StringBuilder::new()
  for
    field in [
      @isochronon_provider.isochronon_provider_package_id(),
      provider_id,
      manifest_id,
      revision.to_string(),
      operation.operation_id(),
      operation.revision().to_string(),
      operation.result_schema_id(),
      operation.digest(),
      plan_template.digest(),
      plan_template.eni_asset_id(),
      plan_template.eni_source_sha256(),
      plan_template.eni_document_sha256(),
      plan_template.eni_digest(),
      plan_template.network_policy_digest(),
      plan_template.link_digest(),
      bundle.base_coe_probe().digest(),
      moonecat_profile_asset_identity(profile.profile()),
      profile.digest(),
      binding.device_node_id(),
      binding.protocol_role_binding_id(),
      binding.digest(),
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
fn moonecat_full_run_project(
  bundle : MoonEcatFullRunAssetBundle,
  manifest : MoonEcatProviderManifestPin,
  assurance_policy : @isoassurance.AssurancePolicy,
) -> @model.ProjectDocument {
  guard bundle.profiles() is [profile] && bundle.bindings() is [binding] else {
    abort("exact MoonECAT full-run asset lost its single-device closure")
  }
  let application_profile = @profile_cia402.cia402_profile_manifest()
  let presets = [@model.Simulation, @model.Replay, @model.Fault, @model.Native].map(mode => {
      try! @model.RunPreset::new(
        id=moonecat_full_run_preset_id(mode),
        mode~,
        target=@model.NativeHost,
        deployment_ids=[moonecat_full_run_deployment_id],
        assurance_policy=assurance_policy.reference(),
        budget=moonecat_full_run_budget(),
      )
    },
  )
  try! @model.ProjectDocument::new(
    id=moonecat_full_run_project_id,
    name="MoonECAT VT EX CA20 Full MainDevice Run",
    devices=[
      try! @model.DeviceNode::new(id="controller", label="Controller"),
      try! @model.DeviceNode::new(
        id=binding.device_node_id(),
        label="VT EX CA20 Axis",
        parent_id="controller",
      ),
    ],
    applications=[
      try! @model.Application::new(
        id="ethercat-full-run",
        label="EtherCAT Full MainDevice Run",
        object_contract_requirement_ids=[],
        protocol_requirement_ids=[],
        profile_requirement_ids=[
          moonecat_full_run_application_profile_requirement_id, moonecat_full_run_profile_requirement_id,
        ],
      ),
    ],
    deployments=[
      try! @model.ApplicationDeployment::new(
        id=moonecat_full_run_deployment_id,
        application_id="ethercat-full-run",
        device_id=binding.device_node_id(),
        task_bindings=[
          try! @model.TaskBinding::new(
            id=moonecat_full_run_task_binding_id,
            task_config_id=moonecat_full_run_task_id,
            link_requirement_id=moonecat_full_run_link_id,
            protocol_role_binding_ids=[],
          ),
        ],
      ),
    ],
    timing_requirements=[
      try! @model.TimingRequirement::new(
        id=moonecat_full_run_timing_id,
        period_ns=4_000_000L,
        deadline_ns=3_000_000L,
      ),
    ],
    tasks=[
      try! @model.TaskConfig::new(
        id=moonecat_full_run_task_id,
        timing_requirement_id=moonecat_full_run_timing_id,
      ),
    ],
    link_requirements=[
      try! @model.LinkRequirement::new(
        id=moonecat_full_run_link_id,
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Causal,
        max_frame_octets=1_518,
      ),
    ],
    protocol_role_bindings=[],
    dependencies=try! @model.ProjectDependencies::new(
      object_contracts=[],
      protocols=[],
      profiles=[
        try! @model.ProfileRequirement::new(
          id=moonecat_full_run_profile_requirement_id,
          profile_id=moonecat_profile_asset_identity(profile.profile()),
          revision=moonecat_profile_asset_revision,
          profile_digest=profile.digest(),
        ),
        try! @model.ProfileRequirement::new(
          id=moonecat_full_run_application_profile_requirement_id,
          profile_id=application_profile.profile_id(),
          revision=application_profile.revision(),
          profile_digest=application_profile.digest_hex(),
        ),
      ],
      providers=[
        try! @model.ProviderRequirement::new(
          id=moonecat_full_run_provider_requirement_id,
          provider_id=manifest.provider_id(),
          manifest_id=manifest.manifest_id(),
          manifest_revision=manifest.revision(),
          manifest_digest=manifest.digest_hex(),
        ),
      ],
    ),
    run_presets=presets,
  )
}

///|
fn moonecat_full_run_catalog(
  bundle : MoonEcatFullRunAssetBundle,
  manifest : MoonEcatProviderManifestPin,
) -> @activation.ProjectCompilationCatalog {
  guard bundle.profiles() is [profile] else {
    abort("exact MoonECAT full-run asset lost its single profile")
  }
  let application_profile = @profile_cia402.cia402_profile_manifest()
  let modes = [@model.Simulation, @model.Replay, @model.Fault, @model.Native]
  try! @activation.ProjectCompilationCatalog::new(
    generation=1L,
    object_contracts=[],
    protocols=[],
    profiles=[
      try! @activation.ProfileOffer::new(
        profile_id=moonecat_profile_asset_identity(profile.profile()),
        revision=moonecat_profile_asset_revision,
        digest=profile.digest(),
      ),
      try! @activation.ProfileOffer::new(
        profile_id=application_profile.profile_id(),
        revision=application_profile.revision(),
        digest=application_profile.digest_hex(),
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
    backends=modes.map(mode => {
      try! @activation.BackendOffer::new(
        backend_id=moonecat_full_run_backend_id(mode),
        mode~,
        target=@model.NativeHost,
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=if mode == @model.Native {
          @model.Windowed
        } else {
          @model.Causal
        },
        budget=moonecat_full_run_budget(),
      )
    }),
    runners=[],
    runner_assignments=[],
  )
}

///|
pub fn exact_vt_ex_ca20_full_run_project_composition(
  mode : @model.RunMode,
) -> MoonEcatFullRunProjectComposition raise @application.WorkbenchApplicationError {
  let bundle = exact_vt_ex_ca20_full_run_asset_bundle()
  let manifest = moonecat_full_run_provider_manifest(bundle)
  let live_assurance_plan = moonecat_full_run_live_assurance_plan()
  let assurance_policy = moonecat_full_run_assurance_policy_from_plan(
    live_assurance_plan,
  )
  let project = moonecat_full_run_project(bundle, manifest, assurance_policy)
  let revision = try! @document.ProjectRevision::new(1L)
  let catalog = moonecat_full_run_catalog(bundle, manifest)
  let inspection = @activation.inspect_project(
    project,
    revision,
    catalog,
    moonecat_full_run_preset_id(mode),
  )
  if !inspection.passes() {
    raise @application.InvalidComposition(
      "MoonECAT full-run project inspection was rejected",
    )
  }
  let activated = @activation.activate_project(inspection) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT full-run project activation: \{Repr(error)}",
      )
  }
  let record = @storage.ProjectRevisionRecord::new(project, activated) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT full-run revision record: \{Repr(error)}",
      )
  }
  let runnable = @activation.promote_runnable_revision(
    activated,
    @activation.RuntimeAvailability::new(
      composition_pin=catalog.pin(),
      backend_ids=[try! @model.backend_id(moonecat_full_run_backend_id(mode))],
      runner_ids=[],
      service_budget=moonecat_full_run_budget(),
    ),
    now_ns=1L,
  ) catch {
    error =>
      raise @application.InvalidComposition(
        "MoonECAT full-run runnable revision: \{Repr(error)}",
      )
  }
  resolve_moonecat_full_run_project_composition(record, runnable, bundle, mode)
}

///|
pub fn resolve_moonecat_full_run_project_composition(
  record : @storage.ProjectRevisionRecord,
  runnable : @activation.RunnableRevision,
  bundle : MoonEcatFullRunAssetBundle,
  mode : @model.RunMode,
) -> MoonEcatFullRunProjectComposition raise @application.WorkbenchApplicationError {
  let activated = runnable.activated()
  if !record.matches_activated(activated) {
    raise @application.InvalidComposition(
      "MoonECAT full-run revision record and runnable do not share one closure",
    )
  }
  let document = record.document()
  let manifest = moonecat_full_run_provider_manifest(bundle)
  let live_assurance_plan = moonecat_full_run_live_assurance_plan()
  let assurance_policy = moonecat_full_run_assurance_policy_from_plan(
    live_assurance_plan,
  )
  let expected_project = moonecat_full_run_project(
    bundle, manifest, assurance_policy,
  )
  let expected_revision_pin = @document.ProjectRevisionPin::new(
    expected_project,
    try! @document.ProjectRevision::new(1L),
  )
  let expected_catalog_pin = moonecat_full_run_catalog(bundle, manifest).pin()
  if document.id().value() != moonecat_full_run_project_id ||
    record.pin().revision().value() != 1L ||
    record.pin().document_digest().to_hex() !=
    expected_revision_pin.document_digest().to_hex() ||
    record.composition_generation() != expected_catalog_pin.generation() ||
    record.composition_digest() != expected_catalog_pin.digest_hex() {
    raise @application.InvalidComposition(
      "MoonECAT full-run project revision or composition catalog is not exact",
    )
  }
  guard bundle.profiles() is [profile] && bundle.bindings() is [binding] else {
    raise @application.InvalidComposition(
      "MoonECAT full-run provider asset closure is not singular",
    )
  }
  let selected_assets = record.selected_assets()
  let application_profile = @profile_cia402.cia402_profile_manifest()
  if selected_assets.length() != 3 ||
    !full_run_contains_exact_selected_asset(
      selected_assets,
      @activation.ProfileDependency,
      moonecat_full_run_profile_requirement_id,
      "",
      moonecat_profile_asset_identity(profile.profile()),
      moonecat_profile_asset_revision,
      profile.digest(),
    ) ||
    !full_run_contains_exact_selected_asset(
      selected_assets,
      @activation.ProfileDependency,
      moonecat_full_run_application_profile_requirement_id,
      "",
      application_profile.profile_id(),
      application_profile.revision(),
      application_profile.digest_hex(),
    ) ||
    !full_run_contains_exact_selected_asset(
      selected_assets,
      @activation.ProviderManifestDependency,
      moonecat_full_run_provider_requirement_id,
      manifest.provider_id(),
      manifest.manifest_id(),
      manifest.revision(),
      manifest.digest_hex(),
    ) {
    raise @application.InvalidComposition(
      "MoonECAT full-run selected asset closure is not exact",
    )
  }
  guard document.deployment(moonecat_full_run_deployment_id) is Some(deployment) &&
    deployment.device_id() == binding.device_node_id() &&
    deployment.task_bindings() is [task_binding] &&
    task_binding.id() == moonecat_full_run_task_binding_id &&
    task_binding.protocol_role_binding_ids().is_empty() &&
    document.protocol_role_bindings().is_empty() else {
    raise @application.InvalidComposition(
      "MoonECAT full-run deployment is not the exact operation-only binding",
    )
  }
  let run_profile_plan = activated.plan()
  if run_profile_plan.preset_id() != moonecat_full_run_preset_id(mode) ||
    run_profile_plan.mode() != mode ||
    run_profile_plan.target() != @model.NativeHost ||
    run_profile_plan.backend_id().value() != moonecat_full_run_backend_id(mode) ||
    run_profile_plan.deployment_ids() != [moonecat_full_run_deployment_id] ||
    run_profile_plan.task_binding_ids() != [moonecat_full_run_task_binding_id] ||
    run_profile_plan.assurance_policy() != assurance_policy.reference() ||
    !same_full_run_budget(
      run_profile_plan.resolved_budget(),
      moonecat_full_run_budget(),
    ) ||
    !activated.inspection().runner_requirements().is_empty() ||
    !activated.inspection().runner_assignments().is_empty() ||
    !activated.runner_assignments().is_empty() {
    raise @application.InvalidComposition(
      "MoonECAT full-run runnable is not the exact bounded provider operation plan",
    )
  }
  guard activated.inspection().resolved_links() is [link] &&
    link.deployment_id() == moonecat_full_run_deployment_id &&
    link.task_binding_id() == moonecat_full_run_task_binding_id &&
    link.link_requirement_id() == moonecat_full_run_link_id &&
    link.backend_id().value() == moonecat_full_run_backend_id(mode) else {
    raise @application.InvalidComposition(
      "MoonECAT full-run resolved link is not exact",
    )
  }
  let project_revision_digest = record.digest_hex()
  let network_plan = bundle.plan_template().compile(project_revision_digest) catch {
      error =>
        raise @application.InvalidComposition(
          "MoonECAT full-run network plan compile: \{Repr(error)}",
        )
    }
  if network_plan.eni_plan().project_revision_digest() !=
    project_revision_digest ||
    network_plan.eni_plan().activated_eni_digest() !=
    bundle.plan_template().eni_digest() ||
    network_plan.eni_plan().link().digest() !=
    bundle.plan_template().link_digest() ||
    network_plan.policy_digest() !=
    bundle.plan_template().network_policy_digest() {
    raise @application.InvalidComposition(
      "MoonECAT full-run compiled plan lost provider/project provenance",
    )
  }
  let builder = StringBuilder::new()
  for
    field in [
      record.digest_hex(),
      runnable.pin().digest_hex(),
      bundle.digest_hex(),
      manifest.digest_hex(),
      live_assurance_plan.digest_hex(),
      assurance_policy.digest_hex(),
      bundle.operation_contract().digest(),
      bundle.base_coe_probe().probe_id(),
      bundle.base_coe_probe().digest(),
      network_plan.digest(),
      project_revision_digest,
      mode.label(),
      moonecat_full_run_backend_id(mode),
    ] {
    write_moonecat_composition_field(builder, field)
  }
  let digest = try! @isocontent.CanonicalBytes::new(
      MoonEcatFullRunProjectContent,
      schema_version=2,
      @utf8.encode(builder.to_string()),
    )
    .digest()
    .to_hex()
  {
    revision_record: record,
    runnable,
    asset_bundle: bundle,
    network_plan,
    provider_manifest: manifest,
    live_assurance_plan,
    assurance_policy,
    selected_mode: mode,
    digest,
  }
}

///|
fn full_run_contains_exact_selected_asset(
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
fn same_full_run_budget(
  left : @model.RunBudget,
  right : @model.RunBudget,
) -> Bool {
  left.max_trace_events() == right.max_trace_events() &&
  left.max_frames() == right.max_frames() &&
  left.max_frame_octets() == right.max_frame_octets() &&
  left.max_duration_ns() == right.max_duration_ns()
}

///|
pub fn MoonEcatFullRunProjectComposition::revision_record(
  self : MoonEcatFullRunProjectComposition,
) -> @storage.ProjectRevisionRecord {
  self.revision_record
}

///|
pub fn MoonEcatFullRunProjectComposition::runnable(
  self : MoonEcatFullRunProjectComposition,
) -> @activation.RunnableRevision {
  self.runnable
}

///|
pub fn MoonEcatFullRunProjectComposition::asset_bundle(
  self : MoonEcatFullRunProjectComposition,
) -> MoonEcatFullRunAssetBundle {
  self.asset_bundle
}

///|
pub fn MoonEcatFullRunProjectComposition::network_plan(
  self : MoonEcatFullRunProjectComposition,
) -> @network_plan.EtherCatNetworkPlan {
  self.network_plan
}

///|
pub fn MoonEcatFullRunProjectComposition::base_coe_probe(
  self : MoonEcatFullRunProjectComposition,
) -> @isochronon_provider.ProviderBaseCoeReadProbe {
  self.asset_bundle.base_coe_probe()
}

///|
pub fn MoonEcatFullRunProjectComposition::operation_contract(
  self : MoonEcatFullRunProjectComposition,
) -> @isochronon_provider.ProductionOperationContract {
  self.asset_bundle.operation_contract()
}

///|
pub fn MoonEcatFullRunProjectComposition::operation_effects(
  self : MoonEcatFullRunProjectComposition,
) -> Array[@activation.OperationEffect] {
  self.asset_bundle.operation_effects()
}

///|
pub fn MoonEcatFullRunProjectComposition::selected_mode(
  self : MoonEcatFullRunProjectComposition,
) -> @model.RunMode {
  self.selected_mode
}

///|
pub fn MoonEcatFullRunProjectComposition::provider_id(
  self : MoonEcatFullRunProjectComposition,
) -> String {
  self.provider_manifest.provider_id()
}

///|
pub fn MoonEcatFullRunProjectComposition::provider_manifest_id(
  self : MoonEcatFullRunProjectComposition,
) -> String {
  self.provider_manifest.manifest_id()
}

///|
pub fn MoonEcatFullRunProjectComposition::provider_manifest_revision(
  self : MoonEcatFullRunProjectComposition,
) -> Int {
  self.provider_manifest.revision()
}

///|
pub fn MoonEcatFullRunProjectComposition::provider_manifest_digest(
  self : MoonEcatFullRunProjectComposition,
) -> String {
  self.provider_manifest.digest_hex()
}

///|
pub fn MoonEcatFullRunProjectComposition::assurance_policy(
  self : MoonEcatFullRunProjectComposition,
) -> @isoassurance.AssurancePolicy {
  self.assurance_policy
}

///|
pub fn MoonEcatFullRunProjectComposition::live_assurance_plan(
  self : MoonEcatFullRunProjectComposition,
) -> MoonEcatFullRunLiveAssurancePlan {
  self.live_assurance_plan
}

///|
pub fn MoonEcatFullRunProjectComposition::target_identity(
  _self : MoonEcatFullRunProjectComposition,
) -> String {
  moonecat_full_run_environment
}

///|
pub fn MoonEcatFullRunProjectComposition::verifier_id(
  _self : MoonEcatFullRunProjectComposition,
) -> String {
  moonecat_full_run_verifier_id
}

///|
pub fn MoonEcatFullRunProjectComposition::digest_hex(
  self : MoonEcatFullRunProjectComposition,
) -> String {
  self.digest
}
