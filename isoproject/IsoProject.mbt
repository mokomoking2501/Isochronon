///|
/// Headless engineering project model for Isochronon E1.

///|
pub fn package_id() -> String {
  "isoproject"
}

///|
pub(all) enum ProjectAssetKind {
  ObjectContractSet
  ProtocolContract
  FieldbusProfile
  ProviderHarness
  LockwireBackend
  ReferenceRepository
} derive(Eq, Debug)

///|
pub fn ProjectAssetKind::label(self : ProjectAssetKind) -> String {
  match self {
    ObjectContractSet => "object-contract-set"
    ProtocolContract => "protocol-contract"
    FieldbusProfile => "fieldbus-profile"
    ProviderHarness => "provider-harness"
    LockwireBackend => "lockwire-backend"
    ReferenceRepository => "reference-repository"
  }
}

///|
pub(all) enum RuntimeProfileKind {
  SimNative
  SimWasm
  Replay
  FaultCampaign
  RealLinux
  RealEmbedded
} derive(Eq, Debug)

///|
pub fn RuntimeProfileKind::label(self : RuntimeProfileKind) -> String {
  match self {
    SimNative => "sim-native"
    SimWasm => "sim-wasm"
    Replay => "replay"
    FaultCampaign => "fault-campaign"
    RealLinux => "real-linux"
    RealEmbedded => "real-embedded"
  }
}

///|
pub fn RuntimeProfileKind::is_offline(self : RuntimeProfileKind) -> Bool {
  match self {
    SimNative | SimWasm | Replay | FaultCampaign => true
    RealLinux | RealEmbedded => false
  }
}

///|
pub(all) struct RuntimeProfile {
  id : String
  kind : RuntimeProfileKind
  lockwire_backend : String
  trace_route : String
  evidence_policy : String
  live_io_required : Bool
} derive(Eq, Debug)

///|
pub fn RuntimeProfile::make(
  id~ : String,
  kind~ : RuntimeProfileKind,
  lockwire_backend~ : String,
  trace_route? : String = "trace.digest",
  evidence_policy? : String = "offline",
  live_io_required? : Bool = false,
) -> RuntimeProfile {
  { id, kind, lockwire_backend, trace_route, evidence_policy, live_io_required }
}

///|
pub(all) struct DeviceNode {
  id : String
  label : String
  family : String
  provider_slot : String
  runtime_target : String
  parent_id : String?
} derive(Eq, Debug)

///|
pub fn DeviceNode::make(
  id~ : String,
  label~ : String,
  family~ : String,
  provider_slot~ : String,
  runtime_target~ : String,
  parent_id? : String,
) -> DeviceNode {
  { id, label, family, provider_slot, runtime_target, parent_id }
}

///|
pub(all) struct DeviceTree {
  root_id : String
  devices : Array[DeviceNode]
} derive(Eq, Debug)

///|
pub fn DeviceTree::make(
  root_id~ : String,
  devices~ : Array[DeviceNode],
) -> DeviceTree {
  { root_id, devices }
}

///|
pub fn DeviceTree::empty() -> DeviceTree {
  { root_id: "", devices: [] }
}

///|
pub fn DeviceTree::contains_device(self : DeviceTree, id : String) -> Bool {
  self.devices.any(fn(device) { device.id == id })
}

///|
pub(all) struct TaskConfig {
  id : String
  runtime_profile_id : String
  period_ns : Int64?
  priority : Int
  deadline_ns : Int64?
  clock_domain : String
} derive(Eq, Debug)

///|
pub fn TaskConfig::make(
  id~ : String,
  runtime_profile_id~ : String,
  period_ns? : Int64,
  priority? : Int = 10,
  deadline_ns? : Int64,
  clock_domain? : String = "sim",
) -> TaskConfig {
  { id, runtime_profile_id, period_ns, priority, deadline_ns, clock_domain }
}

///|
pub(all) struct Application {
  id : String
  label : String
  device_id : String
  task_ids : Array[String]
  object_set_assets : Array[String]
  protocol_session_assets : Array[String]
  library_assets : Array[String]
} derive(Eq, Debug)

///|
pub fn Application::make(
  id~ : String,
  label~ : String,
  device_id~ : String,
  task_ids~ : Array[String],
  object_set_assets? : Array[String] = [],
  protocol_session_assets? : Array[String] = [],
  library_assets? : Array[String] = [],
) -> Application {
  {
    id,
    label,
    device_id,
    task_ids,
    object_set_assets,
    protocol_session_assets,
    library_assets,
  }
}

///|
pub(all) struct ProviderSlot {
  id : String
  provider_id : String
  package_id : String
  descriptor_path : String
  live_default_allowed : Bool
} derive(Eq, Debug)

///|
pub fn ProviderSlot::make(
  id~ : String,
  provider_id~ : String,
  package_id~ : String,
  descriptor_path~ : String,
  live_default_allowed? : Bool = false,
) -> ProviderSlot {
  { id, provider_id, package_id, descriptor_path, live_default_allowed }
}

///|
pub(all) struct ProjectAssetRef {
  id : String
  kind : ProjectAssetKind
  package_id : String
  symbol : String
  source_path : String
  provider_slot : String?
} derive(Eq, Debug)

///|
pub fn ProjectAssetRef::make(
  id~ : String,
  kind~ : ProjectAssetKind,
  package_id~ : String,
  symbol~ : String,
  source_path~ : String,
  provider_slot? : String,
) -> ProjectAssetRef {
  { id, kind, package_id, symbol, source_path, provider_slot }
}

///|
pub(all) struct LibraryRegistry {
  assets : Array[ProjectAssetRef]
  provider_slots : Array[ProviderSlot]
} derive(Eq, Debug)

///|
pub fn LibraryRegistry::make(
  assets~ : Array[ProjectAssetRef],
  provider_slots? : Array[ProviderSlot] = [],
) -> LibraryRegistry {
  { assets, provider_slots }
}

///|
pub fn LibraryRegistry::empty() -> LibraryRegistry {
  { assets: [], provider_slots: [] }
}

///|
pub fn LibraryRegistry::contains_asset(
  self : LibraryRegistry,
  id : String,
) -> Bool {
  self.assets.any(fn(asset) { asset.id == id })
}

///|
pub fn LibraryRegistry::contains_provider_slot(
  self : LibraryRegistry,
  id : String,
) -> Bool {
  self.provider_slots.any(fn(slot) { slot.id == id })
}

///|
pub(all) struct IsoProject {
  id : String
  name : String
  device_tree : DeviceTree
  applications : Array[Application]
  tasks : Array[TaskConfig]
  libraries : LibraryRegistry
  runtime_profiles : Array[RuntimeProfile]
} derive(Eq, Debug)

///|
pub fn IsoProject::make(
  id~ : String,
  name~ : String,
  device_tree~ : DeviceTree,
  applications~ : Array[Application],
  tasks~ : Array[TaskConfig],
  libraries~ : LibraryRegistry,
  runtime_profiles~ : Array[RuntimeProfile],
) -> IsoProject {
  { id, name, device_tree, applications, tasks, libraries, runtime_profiles }
}

///|
pub(all) struct ProjectLintIssue {
  code : String
  target : String
  message : String
} derive(Eq, Debug)

///|
pub(all) struct ProjectLintReport {
  project_id : String
  issue_count : Int
  missing_device_count : Int
  missing_application_count : Int
  missing_task_count : Int
  missing_library_count : Int
  invalid_binding_count : Int
  live_profile_count : Int
  issues : Array[ProjectLintIssue]
} derive(Eq, Debug)

///|
pub fn ProjectLintReport::passes(self : ProjectLintReport) -> Bool {
  self.issue_count == 0
}

///|
pub fn IsoProject::lint(self : IsoProject) -> ProjectLintReport {
  let issues : Array[ProjectLintIssue] = []
  let mut missing_device_count = 0
  let mut missing_application_count = 0
  let mut missing_task_count = 0
  let mut missing_library_count = 0
  let mut invalid_binding_count = 0
  if self.device_tree.root_id == "" || self.device_tree.devices.is_empty() {
    missing_device_count += 1
    push_issue(
      issues,
      code="missing-device-tree",
      target=self.id,
      message="project must declare a device tree with at least one device",
    )
  }
  if self.applications.is_empty() {
    missing_application_count += 1
    push_issue(
      issues,
      code="missing-application",
      target=self.id,
      message="project must declare at least one application",
    )
  }
  if self.tasks.is_empty() {
    missing_task_count += 1
    push_issue(
      issues,
      code="missing-task",
      target=self.id,
      message="project must declare at least one task config",
    )
  }
  if self.libraries.assets.is_empty() {
    missing_library_count += 1
    push_issue(
      issues,
      code="missing-library",
      target=self.id,
      message="project must declare at least one library asset",
    )
  }
  if self.runtime_profiles.is_empty() {
    push_issue(
      issues,
      code="missing-runtime-profile",
      target=self.id,
      message="project must declare at least one runtime profile",
    )
  }
  for device in self.device_tree.devices {
    if device.provider_slot != "" &&
      !self.libraries.contains_provider_slot(device.provider_slot) {
      invalid_binding_count += 1
      push_issue(
        issues,
        code="unknown-provider-slot",
        target=device.id,
        message="device references unknown provider slot " +
          device.provider_slot,
      )
    }
  }
  for task in self.tasks {
    invalid_binding_count += lint_task(self, task, issues)
  }
  for app in self.applications {
    invalid_binding_count += lint_application(self, app, issues)
  }
  {
    project_id: self.id,
    issue_count: issues.length(),
    missing_device_count,
    missing_application_count,
    missing_task_count,
    missing_library_count,
    invalid_binding_count,
    live_profile_count: self.runtime_profiles
    .filter(fn(profile) { profile.live_io_required })
    .length(),
    issues,
  }
}

///|
pub fn iso_project_fixture() -> IsoProject {
  IsoProject::make(
    id="iso.demo.axis",
    name="Isochronon demo axis project",
    device_tree=DeviceTree::make(root_id="cell-0", devices=[
      DeviceNode::make(
        id="cell-0",
        label="Demo cell",
        family="workcell",
        provider_slot="sim-provider",
        runtime_target="sim-wasm",
      ),
      DeviceNode::make(
        id="axis-1",
        label="Axis 1",
        family="cia402-axis",
        provider_slot="moonecat-provider",
        runtime_target="sim-wasm",
        parent_id="cell-0",
      ),
    ]),
    applications=[
      Application::make(
        id="axis-control",
        label="Axis control",
        device_id="axis-1",
        task_ids=["fast-cycle"],
        object_set_assets=["axis-object-contracts"],
        protocol_session_assets=["cia402-enable-fault-reset"],
        library_assets=["fieldbus-core-cia402", "lockwire-runtime-substrate"],
      ),
    ],
    tasks=[
      TaskConfig::make(
        id="fast-cycle",
        runtime_profile_id="sim-wasm",
        period_ns=1_000_000L,
        priority=5,
        deadline_ns=1_000_000L,
        clock_domain="sim",
      ),
    ],
    libraries=iso_project_library_registry_fixture(),
    runtime_profiles=[
      RuntimeProfile::make(
        id="sim-wasm",
        kind=SimWasm,
        lockwire_backend="wasm-sim",
        trace_route="trace.timeline",
        evidence_policy="offline-only",
      ),
      RuntimeProfile::make(
        id="sim-native",
        kind=SimNative,
        lockwire_backend="native-sim",
        trace_route="trace.digest",
        evidence_policy="offline-only",
      ),
    ],
  )
}

///|
pub fn iso_project_library_registry_fixture() -> LibraryRegistry {
  LibraryRegistry::make(
    assets=[
      ProjectAssetRef::make(
        id="lockwire-runtime-substrate",
        kind=LockwireBackend,
        package_id="afate/lockwire",
        symbol="BackendProfile",
        source_path="lockwire/Lockwire.mbt",
      ),
      ProjectAssetRef::make(
        id="axis-object-contracts",
        kind=ObjectContractSet,
        package_id="afate/isocontract",
        symbol="axis_authority_contracts",
        source_path="isocontract/contract.mbt",
      ),
      ProjectAssetRef::make(
        id="cia402-enable-fault-reset",
        kind=ProtocolContract,
        package_id="afate/concord",
        symbol="axis_authority_protocol",
        source_path="concord/Concord.mbt",
      ),
      ProjectAssetRef::make(
        id="fieldbus-core-cia402",
        kind=FieldbusProfile,
        package_id="afate/fieldbus_core",
        symbol="cia402_object_contracts",
        source_path="fieldbus_core/FieldbusCore.mbt",
      ),
      ProjectAssetRef::make(
        id="moonecat-master-harness",
        kind=ProviderHarness,
        package_id="afate/fieldbus_core",
        symbol="moonecat_minimal_master_harness",
        source_path="fieldbus_core/moonecat_master_harness/harness.mbt",
        provider_slot="moonecat-provider",
      ),
    ],
    provider_slots=[
      ProviderSlot::make(
        id="sim-provider",
        provider_id="lockwire-sim",
        package_id="afate/lockwire",
        descriptor_path="lockwire/sim",
      ),
      ProviderSlot::make(
        id="moonecat-provider",
        provider_id="moonecat",
        package_id="afate/fieldbus_core",
        descriptor_path="fieldbus_core/moonecat_master_harness",
      ),
    ],
  )
}

///|
fn lint_task(
  project : IsoProject,
  task : TaskConfig,
  issues : Array[ProjectLintIssue],
) -> Int {
  let mut count = 0
  if !project.runtime_profiles.any(fn(profile) {
      profile.id == task.runtime_profile_id
    }) {
    count += 1
    push_issue(
      issues,
      code="unknown-runtime-profile",
      target=task.id,
      message="task references unknown runtime profile " +
        task.runtime_profile_id,
    )
  }
  if task.priority < 0 {
    count += 1
    push_issue(
      issues,
      code="invalid-task-priority",
      target=task.id,
      message="task priority must be non-negative",
    )
  }
  match task.period_ns {
    Some(value) =>
      if value <= 0L {
        count += 1
        push_issue(
          issues,
          code="invalid-task-period",
          target=task.id,
          message="task period must be positive",
        )
      }
    None => ()
  }
  match task.deadline_ns {
    Some(value) =>
      if value <= 0L {
        count += 1
        push_issue(
          issues,
          code="invalid-task-deadline",
          target=task.id,
          message="task deadline must be positive",
        )
      }
    None => ()
  }
  count
}

///|
fn lint_application(
  project : IsoProject,
  app : Application,
  issues : Array[ProjectLintIssue],
) -> Int {
  let mut count = 0
  if !project.device_tree.contains_device(app.device_id) {
    count += 1
    push_issue(
      issues,
      code="unknown-application-device",
      target=app.id,
      message="application references unknown device " + app.device_id,
    )
  }
  if app.task_ids.is_empty() {
    count += 1
    push_issue(
      issues,
      code="missing-application-task-binding",
      target=app.id,
      message="application must bind at least one task",
    )
  }
  for task_id in app.task_ids {
    if !project.tasks.any(fn(task) { task.id == task_id }) {
      count += 1
      push_issue(
        issues,
        code="unknown-task-binding",
        target=app.id,
        message="application references unknown task " + task_id,
      )
    }
  }
  count += lint_asset_refs(
    project,
    app.id,
    app.object_set_assets,
    "missing-object-set-binding",
    "unknown-object-set-asset",
    issues,
  )
  count += lint_asset_refs(
    project,
    app.id,
    app.protocol_session_assets,
    "missing-protocol-session-binding",
    "unknown-protocol-session-asset",
    issues,
  )
  count += lint_asset_refs(
    project,
    app.id,
    app.library_assets,
    "missing-library-binding",
    "unknown-library-asset",
    issues,
  )
  count
}

///|
fn lint_asset_refs(
  project : IsoProject,
  owner_id : String,
  asset_ids : ArrayView[String],
  missing_code : String,
  unknown_code : String,
  issues : Array[ProjectLintIssue],
) -> Int {
  let mut count = 0
  if asset_ids.is_empty() {
    count += 1
    push_issue(
      issues,
      code=missing_code,
      target=owner_id,
      message="application asset binding is empty",
    )
  }
  for asset_id in asset_ids {
    if !project.libraries.contains_asset(asset_id) {
      count += 1
      push_issue(
        issues,
        code=unknown_code,
        target=owner_id,
        message="application references unknown asset " + asset_id,
      )
    }
  }
  count
}

///|
fn push_issue(
  issues : Array[ProjectLintIssue],
  code~ : String,
  target~ : String,
  message~ : String,
) -> Unit {
  issues.push({ code, target, message })
}
