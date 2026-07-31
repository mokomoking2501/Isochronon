///|
/// Pure, validated engineering-project intent.

///|
pub fn package_id() -> String {
  "isoproject/model"
}

///|
pub(all) suberror ProjectModelError {
  InvalidIdentity(String, String)
  InvalidValue(String)
  InvalidDigest(String, String)
  DuplicateIdentity(String, String)
  MissingReference(String, String)
  EmptyCollection(String)
} derive(Eq, Debug)

///|
pub(all) enum ProjectIdentityDomain {
  ProjectIdentity
} derive(Eq, Debug)

///|
pub(all) enum ProviderIdentityDomain {
  ProviderIdentity
} derive(Eq, Debug)

///|
pub(all) enum ManifestIdentityDomain {
  ManifestIdentity
} derive(Eq, Debug)

///|
pub(all) enum RunnerIdentityDomain {
  RunnerIdentity
} derive(Eq, Debug)

///|
pub(all) enum BackendIdentityDomain {
  BackendIdentity
} derive(Eq, Debug)

///|
pub struct Identity[D] {
  priv value : String
  priv phantom : D?
} derive(Eq, Debug)

///|
fn[D] Identity::new(
  kind : String,
  value : String,
) -> Identity[D] raise ProjectModelError {
  if !valid_identity(value) {
    raise InvalidIdentity(kind, value)
  }
  { value, phantom: None }
}

///|
pub fn[D] Identity::value(self : Identity[D]) -> String {
  ignore(self.phantom)
  self.value
}

///|
pub type ProjectId = Identity[ProjectIdentityDomain]

///|
pub type ProviderId = Identity[ProviderIdentityDomain]

///|
pub type ManifestId = Identity[ManifestIdentityDomain]

///|
pub type RunnerId = Identity[RunnerIdentityDomain]

///|
pub type BackendId = Identity[BackendIdentityDomain]

///|
pub fn project_id(value : String) -> ProjectId raise ProjectModelError {
  Identity::new("project", value)
}

///|
pub fn provider_id(value : String) -> ProviderId raise ProjectModelError {
  Identity::new("provider", value)
}

///|
pub fn manifest_id(value : String) -> ManifestId raise ProjectModelError {
  Identity::new("manifest", value)
}

///|
pub fn runner_id(value : String) -> RunnerId raise ProjectModelError {
  Identity::new("runner", value)
}

///|
pub fn backend_id(value : String) -> BackendId raise ProjectModelError {
  Identity::new("backend", value)
}

///|
pub(all) enum RunMode {
  Simulation
  Replay
  Fault
  Native
} derive(Eq, Debug)

///|
pub fn RunMode::label(self : RunMode) -> String {
  match self {
    Simulation => "simulation"
    Replay => "replay"
    Fault => "fault"
    Native => "native"
  }
}

///|
pub(all) enum RunTarget {
  Wasm
  NativeHost
  Embedded
} derive(Eq, Debug)

///|
pub fn RunTarget::label(self : RunTarget) -> String {
  match self {
    Wasm => "wasm"
    NativeHost => "native-host"
    Embedded => "embedded"
  }
}

///|
pub(all) enum ClockSyncRequirement {
  NoSync
  Causal
  Windowed
  Physical
} derive(Eq, Debug)

///|
pub fn ClockSyncRequirement::label(self : ClockSyncRequirement) -> String {
  match self {
    NoSync => "none"
    Causal => "causal"
    Windowed => "windowed"
    Physical => "physical"
  }
}

///|
pub fn ClockSyncRequirement::rank(self : ClockSyncRequirement) -> Int {
  match self {
    NoSync => 0
    Causal => 1
    Windowed => 2
    Physical => 3
  }
}

///|
pub(all) enum RequiredEvidenceLevel {
  Compiled
  ContractTested
  LoopbackVerified
  DeviceVerified
} derive(Eq, Debug)

///|
pub fn RequiredEvidenceLevel::label(self : RequiredEvidenceLevel) -> String {
  match self {
    Compiled => "compiled"
    ContractTested => "contract-tested"
    LoopbackVerified => "loopback-verified"
    DeviceVerified => "device-verified"
  }
}

///|
pub fn RequiredEvidenceLevel::rank(self : RequiredEvidenceLevel) -> Int {
  match self {
    Compiled => 1
    ContractTested => 2
    LoopbackVerified => 3
    DeviceVerified => 4
  }
}

///|
pub struct RunBudget {
  priv max_trace_events : Int
  priv max_frames : Int
  priv max_frame_octets : Int
  priv max_duration_ns : Int64
}

///|
pub fn RunBudget::new(
  max_trace_events~ : Int,
  max_frames~ : Int,
  max_frame_octets~ : Int,
  max_duration_ns~ : Int64,
) -> RunBudget raise ProjectModelError {
  if max_trace_events <= 0 ||
    max_frames <= 0 ||
    max_frame_octets <= 0 ||
    max_duration_ns <= 0L {
    raise InvalidValue("run budget values must be positive")
  }
  { max_trace_events, max_frames, max_frame_octets, max_duration_ns }
}

///|
pub fn RunBudget::max_trace_events(self : RunBudget) -> Int {
  self.max_trace_events
}

///|
pub fn RunBudget::max_frames(self : RunBudget) -> Int {
  self.max_frames
}

///|
pub fn RunBudget::max_frame_octets(self : RunBudget) -> Int {
  self.max_frame_octets
}

///|
pub fn RunBudget::max_duration_ns(self : RunBudget) -> Int64 {
  self.max_duration_ns
}

///|
pub struct DeviceNode {
  priv id : String
  priv label : String
  priv parent_id : String?
}

///|
pub fn DeviceNode::new(
  id~ : String,
  label~ : String,
  parent_id? : String,
) -> DeviceNode raise ProjectModelError {
  validate_named_identity("device", id, label)
  match parent_id {
    Some(value) =>
      if !valid_identity(value) || value == id {
        raise InvalidIdentity("device parent", value)
      }
    None => ()
  }
  { id, label, parent_id }
}

///|
pub fn DeviceNode::id(self : DeviceNode) -> String {
  self.id
}

///|
pub fn DeviceNode::label(self : DeviceNode) -> String {
  self.label
}

///|
pub fn DeviceNode::parent_id(self : DeviceNode) -> String? {
  self.parent_id
}

///|
pub struct TimingRequirement {
  priv id : String
  priv period_ns : Int64?
  priv priority : Int
  priv deadline_ns : Int64?
  priv clock_domain : String
}

///|
pub fn TimingRequirement::new(
  id~ : String,
  period_ns? : Int64,
  priority? : Int = 10,
  deadline_ns? : Int64,
  clock_domain? : String = "logical",
) -> TimingRequirement raise ProjectModelError {
  validate_identity("timing requirement", id)
  validate_identity("clock domain", clock_domain)
  if priority < 0 {
    raise InvalidValue("task priority must not be negative")
  }
  match period_ns {
    Some(value) =>
      if value <= 0L {
        raise InvalidValue("task period must be positive")
      }
    None => ()
  }
  match deadline_ns {
    Some(value) =>
      if value <= 0L {
        raise InvalidValue("task deadline must be positive")
      }
    None => ()
  }
  match (period_ns, deadline_ns) {
    (Some(period), Some(deadline)) =>
      if deadline > period {
        raise InvalidValue("task deadline must not exceed period")
      }
    _ => ()
  }
  { id, period_ns, priority, deadline_ns, clock_domain }
}

///|
pub fn TimingRequirement::id(self : TimingRequirement) -> String {
  self.id
}

///|
pub fn TimingRequirement::period_ns(self : TimingRequirement) -> Int64? {
  self.period_ns
}

///|
pub fn TimingRequirement::priority(self : TimingRequirement) -> Int {
  self.priority
}

///|
pub fn TimingRequirement::deadline_ns(self : TimingRequirement) -> Int64? {
  self.deadline_ns
}

///|
pub fn TimingRequirement::clock_domain(self : TimingRequirement) -> String {
  self.clock_domain
}

///|
pub struct TaskConfig {
  priv id : String
  priv timing_requirement_id : String
}

///|
pub fn TaskConfig::new(
  id~ : String,
  timing_requirement_id~ : String,
) -> TaskConfig raise ProjectModelError {
  validate_identity("task", id)
  validate_identity("timing requirement", timing_requirement_id)
  { id, timing_requirement_id }
}

///|
pub fn TaskConfig::id(self : TaskConfig) -> String {
  self.id
}

///|
pub fn TaskConfig::timing_requirement_id(self : TaskConfig) -> String {
  self.timing_requirement_id
}

///|
pub struct LinkRequirement {
  priv id : String
  priv single_initiator : Bool
  priv bounded_delay : Bool
  priv total_order_delivery : Bool
  priv partition_possible : Bool
  priv clock_sync : ClockSyncRequirement
  priv max_frame_octets : Int
}

///|
pub fn LinkRequirement::new(
  id~ : String,
  single_initiator~ : Bool,
  bounded_delay~ : Bool,
  total_order_delivery~ : Bool,
  partition_possible~ : Bool,
  clock_sync~ : ClockSyncRequirement,
  max_frame_octets~ : Int,
) -> LinkRequirement raise ProjectModelError {
  validate_identity("link requirement", id)
  if max_frame_octets <= 0 {
    raise InvalidValue("link maximum frame size must be positive")
  }
  {
    id,
    single_initiator,
    bounded_delay,
    total_order_delivery,
    partition_possible,
    clock_sync,
    max_frame_octets,
  }
}

///|
pub fn LinkRequirement::id(self : LinkRequirement) -> String {
  self.id
}

///|
pub fn LinkRequirement::single_initiator(self : LinkRequirement) -> Bool {
  self.single_initiator
}

///|
pub fn LinkRequirement::bounded_delay(self : LinkRequirement) -> Bool {
  self.bounded_delay
}

///|
pub fn LinkRequirement::total_order_delivery(self : LinkRequirement) -> Bool {
  self.total_order_delivery
}

///|
pub fn LinkRequirement::partition_possible(self : LinkRequirement) -> Bool {
  self.partition_possible
}

///|
pub fn LinkRequirement::clock_sync(
  self : LinkRequirement,
) -> ClockSyncRequirement {
  self.clock_sync
}

///|
pub fn LinkRequirement::max_frame_octets(self : LinkRequirement) -> Int {
  self.max_frame_octets
}

///|
pub struct ObjectContractRequirement {
  priv id : String
  priv contract_set_digest : String
}

///|
pub fn ObjectContractRequirement::new(
  id~ : String,
  contract_set_digest~ : String,
) -> ObjectContractRequirement raise ProjectModelError {
  validate_identity("object contract requirement", id)
  validate_digest("contract-set", contract_set_digest)
  { id, contract_set_digest }
}

///|
pub fn ObjectContractRequirement::id(
  self : ObjectContractRequirement,
) -> String {
  self.id
}

///|
pub fn ObjectContractRequirement::contract_set_digest(
  self : ObjectContractRequirement,
) -> String {
  self.contract_set_digest
}

///|
pub struct ProtocolRequirement {
  priv id : String
  priv protocol_id : String
  priv protocol_digest : String
}

///|
pub fn ProtocolRequirement::new(
  id~ : String,
  protocol_id~ : String,
  protocol_digest~ : String,
) -> ProtocolRequirement raise ProjectModelError {
  validate_identity("protocol requirement", id)
  validate_identity("protocol", protocol_id)
  validate_digest("global-protocol", protocol_digest)
  { id, protocol_id, protocol_digest }
}

///|
pub fn ProtocolRequirement::id(self : ProtocolRequirement) -> String {
  self.id
}

///|
pub fn ProtocolRequirement::protocol_id(self : ProtocolRequirement) -> String {
  self.protocol_id
}

///|
pub fn ProtocolRequirement::protocol_digest(
  self : ProtocolRequirement,
) -> String {
  self.protocol_digest
}

///|
pub struct ProfileRequirement {
  priv id : String
  priv profile_id : String
  priv revision : Int
  priv profile_digest : String
}

///|
pub fn ProfileRequirement::new(
  id~ : String,
  profile_id~ : String,
  revision~ : Int,
  profile_digest~ : String,
) -> ProfileRequirement raise ProjectModelError {
  validate_identity("profile requirement", id)
  validate_identity("profile", profile_id)
  if revision <= 0 {
    raise InvalidValue("profile revision must be positive")
  }
  validate_digest("profile", profile_digest)
  { id, profile_id, revision, profile_digest }
}

///|
pub fn ProfileRequirement::id(self : ProfileRequirement) -> String {
  self.id
}

///|
pub fn ProfileRequirement::profile_id(self : ProfileRequirement) -> String {
  self.profile_id
}

///|
pub fn ProfileRequirement::revision(self : ProfileRequirement) -> Int {
  self.revision
}

///|
pub fn ProfileRequirement::profile_digest(self : ProfileRequirement) -> String {
  self.profile_digest
}

///|
pub struct ProviderRequirement {
  priv id : String
  priv provider_id : ProviderId
  priv manifest_id : ManifestId
  priv manifest_revision : Int
  priv manifest_digest : String
}

///|
pub fn ProviderRequirement::new(
  id~ : String,
  provider_id~ : String,
  manifest_id~ : String,
  manifest_revision~ : Int,
  manifest_digest~ : String,
) -> ProviderRequirement raise ProjectModelError {
  validate_identity("provider requirement", id)
  if manifest_revision <= 0 {
    raise InvalidValue("manifest revision must be positive")
  }
  validate_digest("provider-manifest", manifest_digest)
  {
    id,
    provider_id: Identity::new("provider", provider_id),
    manifest_id: Identity::new("manifest", manifest_id),
    manifest_revision,
    manifest_digest,
  }
}

///|
pub fn ProviderRequirement::id(self : ProviderRequirement) -> String {
  self.id
}

///|
pub fn ProviderRequirement::provider_id(
  self : ProviderRequirement,
) -> ProviderId {
  self.provider_id
}

///|
pub fn ProviderRequirement::manifest_id(
  self : ProviderRequirement,
) -> ManifestId {
  self.manifest_id
}

///|
pub fn ProviderRequirement::manifest_revision(
  self : ProviderRequirement,
) -> Int {
  self.manifest_revision
}

///|
pub fn ProviderRequirement::manifest_digest(
  self : ProviderRequirement,
) -> String {
  self.manifest_digest
}

///|
pub struct ProjectDependencies {
  priv object_contracts : Array[ObjectContractRequirement]
  priv protocols : Array[ProtocolRequirement]
  priv profiles : Array[ProfileRequirement]
  priv providers : Array[ProviderRequirement]
}

///|
pub fn ProjectDependencies::new(
  object_contracts? : Array[ObjectContractRequirement] = [],
  protocols? : Array[ProtocolRequirement] = [],
  profiles? : Array[ProfileRequirement] = [],
  providers? : Array[ProviderRequirement] = [],
) -> ProjectDependencies raise ProjectModelError {
  ensure_unique_object_contract_requirements(object_contracts)
  ensure_unique_protocol_requirements(protocols)
  ensure_unique_profile_requirements(profiles)
  ensure_unique_provider_requirements(providers)
  {
    object_contracts: object_contracts.copy(),
    protocols: protocols.copy(),
    profiles: profiles.copy(),
    providers: providers.copy(),
  }
}

///|
pub fn ProjectDependencies::object_contracts(
  self : ProjectDependencies,
) -> Array[ObjectContractRequirement] {
  self.object_contracts.copy()
}

///|
pub fn ProjectDependencies::protocols(
  self : ProjectDependencies,
) -> Array[ProtocolRequirement] {
  self.protocols.copy()
}

///|
pub fn ProjectDependencies::profiles(
  self : ProjectDependencies,
) -> Array[ProfileRequirement] {
  self.profiles.copy()
}

///|
pub fn ProjectDependencies::providers(
  self : ProjectDependencies,
) -> Array[ProviderRequirement] {
  self.providers.copy()
}

///|
pub struct Application {
  priv id : String
  priv label : String
  priv object_contract_requirement_ids : Array[String]
  priv protocol_requirement_ids : Array[String]
  priv profile_requirement_ids : Array[String]
}

///|
pub fn Application::new(
  id~ : String,
  label~ : String,
  object_contract_requirement_ids? : Array[String] = [],
  protocol_requirement_ids? : Array[String] = [],
  profile_requirement_ids? : Array[String] = [],
) -> Application raise ProjectModelError {
  validate_named_identity("application", id, label)
  ensure_unique_strings(
    "application object contract requirement", object_contract_requirement_ids,
  )
  ensure_unique_strings(
    "application protocol requirement", protocol_requirement_ids,
  )
  ensure_unique_strings(
    "application profile requirement", profile_requirement_ids,
  )
  {
    id,
    label,
    object_contract_requirement_ids: object_contract_requirement_ids.copy(),
    protocol_requirement_ids: protocol_requirement_ids.copy(),
    profile_requirement_ids: profile_requirement_ids.copy(),
  }
}

///|
pub fn Application::id(self : Application) -> String {
  self.id
}

///|
pub fn Application::label(self : Application) -> String {
  self.label
}

///|
pub fn Application::object_contract_requirement_ids(
  self : Application,
) -> Array[String] {
  self.object_contract_requirement_ids.copy()
}

///|
pub fn Application::protocol_requirement_ids(
  self : Application,
) -> Array[String] {
  self.protocol_requirement_ids.copy()
}

///|
pub fn Application::profile_requirement_ids(
  self : Application,
) -> Array[String] {
  self.profile_requirement_ids.copy()
}

///|
pub struct ProtocolRoleBinding {
  priv id : String
  priv protocol_requirement_id : String
  priv role : String
  priv device_id : String
  priv provider_requirement_id : String
}

///|
pub fn ProtocolRoleBinding::new(
  id~ : String,
  protocol_requirement_id~ : String,
  role~ : String,
  device_id~ : String,
  provider_requirement_id~ : String,
) -> ProtocolRoleBinding raise ProjectModelError {
  validate_identity("protocol role binding", id)
  validate_identity("protocol requirement", protocol_requirement_id)
  validate_identity("protocol role", role)
  validate_identity("device", device_id)
  validate_identity("provider requirement", provider_requirement_id)
  { id, protocol_requirement_id, role, device_id, provider_requirement_id }
}

///|
pub fn ProtocolRoleBinding::id(self : ProtocolRoleBinding) -> String {
  self.id
}

///|
pub fn ProtocolRoleBinding::protocol_requirement_id(
  self : ProtocolRoleBinding,
) -> String {
  self.protocol_requirement_id
}

///|
pub fn ProtocolRoleBinding::role(self : ProtocolRoleBinding) -> String {
  self.role
}

///|
pub fn ProtocolRoleBinding::device_id(self : ProtocolRoleBinding) -> String {
  self.device_id
}

///|
pub fn ProtocolRoleBinding::provider_requirement_id(
  self : ProtocolRoleBinding,
) -> String {
  self.provider_requirement_id
}

///|
pub struct TaskBinding {
  priv id : String
  priv task_config_id : String
  priv link_requirement_id : String
  priv protocol_role_binding_ids : Array[String]
}

///|
pub fn TaskBinding::new(
  id~ : String,
  task_config_id~ : String,
  link_requirement_id~ : String,
  protocol_role_binding_ids? : Array[String] = [],
) -> TaskBinding raise ProjectModelError {
  validate_identity("task binding", id)
  validate_identity("task config", task_config_id)
  validate_identity("link requirement", link_requirement_id)
  ensure_unique_strings("protocol role binding", protocol_role_binding_ids)
  {
    id,
    task_config_id,
    link_requirement_id,
    protocol_role_binding_ids: protocol_role_binding_ids.copy(),
  }
}

///|
pub fn TaskBinding::id(self : TaskBinding) -> String {
  self.id
}

///|
pub fn TaskBinding::task_config_id(self : TaskBinding) -> String {
  self.task_config_id
}

///|
pub fn TaskBinding::link_requirement_id(self : TaskBinding) -> String {
  self.link_requirement_id
}

///|
pub fn TaskBinding::protocol_role_binding_ids(
  self : TaskBinding,
) -> Array[String] {
  self.protocol_role_binding_ids.copy()
}

///|
pub struct ApplicationDeployment {
  priv id : String
  priv application_id : String
  priv device_id : String
  priv task_bindings : Array[TaskBinding]
}

///|
pub fn ApplicationDeployment::new(
  id~ : String,
  application_id~ : String,
  device_id~ : String,
  task_bindings~ : Array[TaskBinding],
) -> ApplicationDeployment raise ProjectModelError {
  validate_identity("application deployment", id)
  validate_identity("application", application_id)
  validate_identity("device", device_id)
  if task_bindings.is_empty() {
    raise EmptyCollection("application deployment task bindings")
  }
  ensure_unique_task_bindings(task_bindings)
  { id, application_id, device_id, task_bindings: task_bindings.copy() }
}

///|
pub fn ApplicationDeployment::id(self : ApplicationDeployment) -> String {
  self.id
}

///|
pub fn ApplicationDeployment::application_id(
  self : ApplicationDeployment,
) -> String {
  self.application_id
}

///|
pub fn ApplicationDeployment::device_id(self : ApplicationDeployment) -> String {
  self.device_id
}

///|
pub fn ApplicationDeployment::task_bindings(
  self : ApplicationDeployment,
) -> Array[TaskBinding] {
  self.task_bindings.copy()
}

///|
pub struct RunPreset {
  priv id : String
  priv mode : RunMode
  priv target : RunTarget
  priv deployment_ids : Array[String]
  priv required_evidence : RequiredEvidenceLevel
  priv budget : RunBudget
}

///|
pub fn RunPreset::new(
  id~ : String,
  mode~ : RunMode,
  target~ : RunTarget,
  deployment_ids~ : Array[String],
  required_evidence~ : RequiredEvidenceLevel,
  budget~ : RunBudget,
) -> RunPreset raise ProjectModelError {
  validate_identity("run preset", id)
  if deployment_ids.is_empty() {
    raise EmptyCollection("run preset deployments")
  }
  ensure_unique_strings("run preset deployment", deployment_ids)
  if mode == Native && target == Wasm {
    raise InvalidValue("native run mode cannot target wasm")
  }
  if mode != Native && required_evidence == DeviceVerified {
    raise InvalidValue(
      "offline run mode cannot require device-verified evidence",
    )
  }
  {
    id,
    mode,
    target,
    deployment_ids: deployment_ids.copy(),
    required_evidence,
    budget,
  }
}

///|
pub fn RunPreset::id(self : RunPreset) -> String {
  self.id
}

///|
pub fn RunPreset::mode(self : RunPreset) -> RunMode {
  self.mode
}

///|
pub fn RunPreset::target(self : RunPreset) -> RunTarget {
  self.target
}

///|
pub fn RunPreset::deployment_ids(self : RunPreset) -> Array[String] {
  self.deployment_ids.copy()
}

///|
pub fn RunPreset::required_evidence(self : RunPreset) -> RequiredEvidenceLevel {
  self.required_evidence
}

///|
pub fn RunPreset::budget(self : RunPreset) -> RunBudget {
  self.budget
}

///|
pub(all) enum ProjectDocumentContentDomain {
  ProjectDocumentContent
}

///|
pub impl @isocontent.ContentDomain for ProjectDocumentContentDomain with fn separator(
  _self,
) {
  "isochronon.project-document"
}

///|
pub struct ProjectDocument {
  priv id : ProjectId
  priv name : String
  priv devices : Array[DeviceNode]
  priv applications : Array[Application]
  priv deployments : Array[ApplicationDeployment]
  priv timing_requirements : Array[TimingRequirement]
  priv tasks : Array[TaskConfig]
  priv link_requirements : Array[LinkRequirement]
  priv protocol_role_bindings : Array[ProtocolRoleBinding]
  priv dependencies : ProjectDependencies
  priv run_presets : Array[RunPreset]
}

///|
pub fn ProjectDocument::new(
  id~ : String,
  name~ : String,
  devices~ : Array[DeviceNode],
  applications~ : Array[Application],
  deployments~ : Array[ApplicationDeployment],
  timing_requirements~ : Array[TimingRequirement],
  tasks~ : Array[TaskConfig],
  link_requirements~ : Array[LinkRequirement],
  protocol_role_bindings? : Array[ProtocolRoleBinding] = [],
  dependencies~ : ProjectDependencies,
  run_presets~ : Array[RunPreset],
) -> ProjectDocument raise ProjectModelError {
  let project_identity : ProjectId = Identity::new("project", id)
  if name.trim().is_empty() {
    raise InvalidValue("project name must not be empty")
  }
  if devices.is_empty() {
    raise EmptyCollection("project devices")
  }
  if applications.is_empty() {
    raise EmptyCollection("project applications")
  }
  if deployments.is_empty() {
    raise EmptyCollection("project deployments")
  }
  if timing_requirements.is_empty() {
    raise EmptyCollection("project timing requirements")
  }
  if tasks.is_empty() {
    raise EmptyCollection("project tasks")
  }
  if link_requirements.is_empty() {
    raise EmptyCollection("project link requirements")
  }
  if run_presets.is_empty() {
    raise EmptyCollection("project run presets")
  }
  ensure_unique_devices(devices)
  ensure_unique_applications(applications)
  ensure_unique_deployments(deployments)
  ensure_unique_timing_requirements(timing_requirements)
  ensure_unique_tasks(tasks)
  ensure_unique_link_requirements(link_requirements)
  ensure_unique_protocol_role_bindings(protocol_role_bindings)
  ensure_unique_run_presets(run_presets)
  ensure_unique_project_task_bindings(deployments)
  validate_project_references(
    devices, applications, deployments, timing_requirements, tasks, link_requirements,
    protocol_role_bindings, dependencies, run_presets,
  )
  {
    id: project_identity,
    name,
    devices: devices.copy(),
    applications: applications.copy(),
    deployments: deployments.copy(),
    timing_requirements: timing_requirements.copy(),
    tasks: tasks.copy(),
    link_requirements: link_requirements.copy(),
    protocol_role_bindings: protocol_role_bindings.copy(),
    dependencies,
    run_presets: run_presets.copy(),
  }
}

///|
pub fn ProjectDocument::id(self : ProjectDocument) -> ProjectId {
  self.id
}

///|
pub fn ProjectDocument::name(self : ProjectDocument) -> String {
  self.name
}

///|
pub fn ProjectDocument::devices(self : ProjectDocument) -> Array[DeviceNode] {
  self.devices.copy()
}

///|
pub fn ProjectDocument::applications(
  self : ProjectDocument,
) -> Array[Application] {
  self.applications.copy()
}

///|
pub fn ProjectDocument::deployments(
  self : ProjectDocument,
) -> Array[ApplicationDeployment] {
  self.deployments.copy()
}

///|
pub fn ProjectDocument::timing_requirements(
  self : ProjectDocument,
) -> Array[TimingRequirement] {
  self.timing_requirements.copy()
}

///|
pub fn ProjectDocument::tasks(self : ProjectDocument) -> Array[TaskConfig] {
  self.tasks.copy()
}

///|
pub fn ProjectDocument::link_requirements(
  self : ProjectDocument,
) -> Array[LinkRequirement] {
  self.link_requirements.copy()
}

///|
pub fn ProjectDocument::protocol_role_bindings(
  self : ProjectDocument,
) -> Array[ProtocolRoleBinding] {
  self.protocol_role_bindings.copy()
}

///|
pub fn ProjectDocument::dependencies(
  self : ProjectDocument,
) -> ProjectDependencies {
  self.dependencies
}

///|
pub fn ProjectDocument::run_presets(self : ProjectDocument) -> Array[RunPreset] {
  self.run_presets.copy()
}

///|
pub fn ProjectDocument::run_preset(
  self : ProjectDocument,
  id : String,
) -> RunPreset? {
  for preset in self.run_presets {
    if preset.id() == id {
      return Some(preset)
    }
  }
  None
}

///|
pub fn ProjectDocument::deployment(
  self : ProjectDocument,
  id : String,
) -> ApplicationDeployment? {
  for deployment in self.deployments {
    if deployment.id() == id {
      return Some(deployment)
    }
  }
  None
}

///|
pub fn ProjectDocument::task(
  self : ProjectDocument,
  id : String,
) -> TaskConfig? {
  for task in self.tasks {
    if task.id() == id {
      return Some(task)
    }
  }
  None
}

///|
pub fn ProjectDocument::timing_requirement(
  self : ProjectDocument,
  id : String,
) -> TimingRequirement? {
  for timing in self.timing_requirements {
    if timing.id() == id {
      return Some(timing)
    }
  }
  None
}

///|
pub fn ProjectDocument::link_requirement(
  self : ProjectDocument,
  id : String,
) -> LinkRequirement? {
  for requirement in self.link_requirements {
    if requirement.id() == id {
      return Some(requirement)
    }
  }
  None
}

///|
pub fn ProjectDocument::protocol_role_binding(
  self : ProjectDocument,
  id : String,
) -> ProtocolRoleBinding? {
  for binding in self.protocol_role_bindings {
    if binding.id() == id {
      return Some(binding)
    }
  }
  None
}

///|
fn validate_project_references(
  devices : ArrayView[DeviceNode],
  applications : ArrayView[Application],
  deployments : ArrayView[ApplicationDeployment],
  timing_requirements : ArrayView[TimingRequirement],
  tasks : ArrayView[TaskConfig],
  link_requirements : ArrayView[LinkRequirement],
  protocol_role_bindings : ArrayView[ProtocolRoleBinding],
  dependencies : ProjectDependencies,
  run_presets : ArrayView[RunPreset],
) -> Unit raise ProjectModelError {
  for device in devices {
    match device.parent_id() {
      Some(parent) =>
        if !devices.any(candidate => candidate.id() == parent) {
          raise MissingReference("device parent", parent)
        }
      None => ()
    }
  }
  validate_device_parent_cycles(devices)
  for task in tasks {
    if !timing_requirements.any(timing => {
        timing.id() == task.timing_requirement_id()
      }) {
      raise MissingReference(
        "task timing requirement",
        task.timing_requirement_id(),
      )
    }
  }
  let object_requirements = dependencies.object_contracts()
  let protocol_requirements = dependencies.protocols()
  let profile_requirements = dependencies.profiles()
  let provider_requirements = dependencies.providers()
  for application in applications {
    for requirement_id in application.object_contract_requirement_ids() {
      if !object_requirements.any(requirement => {
          requirement.id() == requirement_id
        }) {
        raise MissingReference("application object contract", requirement_id)
      }
    }
    for requirement_id in application.protocol_requirement_ids() {
      if !protocol_requirements.any(requirement => {
          requirement.id() == requirement_id
        }) {
        raise MissingReference("application protocol", requirement_id)
      }
    }
    for requirement_id in application.profile_requirement_ids() {
      if !profile_requirements.any(requirement => {
          requirement.id() == requirement_id
        }) {
        raise MissingReference("application profile", requirement_id)
      }
    }
  }
  for binding in protocol_role_bindings {
    if !protocol_requirements.any(requirement => {
        requirement.id() == binding.protocol_requirement_id()
      }) {
      raise MissingReference(
        "protocol role protocol",
        binding.protocol_requirement_id(),
      )
    }
    if !devices.any(device => device.id() == binding.device_id()) {
      raise MissingReference("protocol role device", binding.device_id())
    }
    if !provider_requirements.any(requirement => {
        requirement.id() == binding.provider_requirement_id()
      }) {
      raise MissingReference(
        "protocol role provider",
        binding.provider_requirement_id(),
      )
    }
  }
  for deployment in deployments {
    if !applications.any(application => {
        application.id() == deployment.application_id()
      }) {
      raise MissingReference(
        "deployment application",
        deployment.application_id(),
      )
    }
    if !devices.any(device => device.id() == deployment.device_id()) {
      raise MissingReference("deployment device", deployment.device_id())
    }
    for binding in deployment.task_bindings() {
      if !tasks.any(task => task.id() == binding.task_config_id()) {
        raise MissingReference("task binding task", binding.task_config_id())
      }
      if !link_requirements.any(requirement => {
          requirement.id() == binding.link_requirement_id()
        }) {
        raise MissingReference(
          "task binding link requirement",
          binding.link_requirement_id(),
        )
      }
      for role_binding_id in binding.protocol_role_binding_ids() {
        match protocol_role_by_id(protocol_role_bindings, role_binding_id) {
          None =>
            raise MissingReference(
              "task binding protocol role", role_binding_id,
            )
          Some(role) => {
            let application = application_by_id(
              applications,
              deployment.application_id(),
            ).unwrap()
            if !application
              .protocol_requirement_ids()
              .contains(role.protocol_requirement_id()) {
              raise MissingReference(
                "application protocol role", role_binding_id,
              )
            }
          }
        }
      }
    }
  }
  for preset in run_presets {
    for deployment_id in preset.deployment_ids() {
      if !deployments.any(deployment => deployment.id() == deployment_id) {
        raise MissingReference("run preset deployment", deployment_id)
      }
    }
  }
}

///|
fn validate_device_parent_cycles(
  devices : ArrayView[DeviceNode],
) -> Unit raise ProjectModelError {
  for device in devices {
    let mut current = device.parent_id()
    let mut traversed = 0
    while current is Some(parent_id) {
      if parent_id == device.id() || traversed >= devices.length() {
        raise InvalidValue("device parent graph must be acyclic")
      }
      current = match device_by_id(devices, parent_id) {
        Some(parent) => parent.parent_id()
        None => None
      }
      traversed += 1
    }
  }
}

///|
fn protocol_role_by_id(
  values : ArrayView[ProtocolRoleBinding],
  id : String,
) -> ProtocolRoleBinding? {
  for value in values {
    if value.id() == id {
      return Some(value)
    }
  }
  None
}

///|
fn application_by_id(
  values : ArrayView[Application],
  id : String,
) -> Application? {
  for value in values {
    if value.id() == id {
      return Some(value)
    }
  }
  None
}

///|
fn device_by_id(values : ArrayView[DeviceNode], id : String) -> DeviceNode? {
  for value in values {
    if value.id() == id {
      return Some(value)
    }
  }
  None
}

///|
fn validate_named_identity(
  kind : String,
  id : String,
  label : String,
) -> Unit raise ProjectModelError {
  validate_identity(kind, id)
  if label.trim().is_empty() {
    raise InvalidValue(kind + " label must not be empty")
  }
}

///|
fn validate_identity(
  kind : String,
  value : String,
) -> Unit raise ProjectModelError {
  if !valid_identity(value) {
    raise InvalidIdentity(kind, value)
  }
}

///|
fn valid_identity(value : String) -> Bool {
  if value.is_empty() || value.length() > 256 {
    return false
  }
  for char in value {
    if !((char >= 'a' && char <= 'z') ||
      (char >= 'A' && char <= 'Z') ||
      (char >= '0' && char <= '9') ||
      char == '.' ||
      char == '-' ||
      char == '_' ||
      char == ':' ||
      char == '/') {
      return false
    }
  }
  true
}

///|
fn validate_digest(
  kind : String,
  value : String,
) -> Unit raise ProjectModelError {
  if value.length() != 64 {
    raise InvalidDigest(kind, value)
  }
  for char in value {
    if !((char >= '0' && char <= '9') || (char >= 'a' && char <= 'f')) {
      raise InvalidDigest(kind, value)
    }
  }
}

///|
fn ensure_unique_strings(
  kind : String,
  values : ArrayView[String],
) -> Unit raise ProjectModelError {
  for index, value in values {
    validate_identity(kind, value)
    for other_index in (index + 1)..<values.length() {
      if value == values[other_index] {
        raise DuplicateIdentity(kind, value)
      }
    }
  }
}

///|
fn ensure_unique_devices(
  values : ArrayView[DeviceNode],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id("device", values.map(device => device.id()))
}

///|
fn ensure_unique_applications(
  values : ArrayView[Application],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id(
    "application",
    values.map(application => application.id()),
  )
}

///|
fn ensure_unique_deployments(
  values : ArrayView[ApplicationDeployment],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id(
    "application deployment",
    values.map(deployment => deployment.id()),
  )
}

///|
fn ensure_unique_timing_requirements(
  values : ArrayView[TimingRequirement],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id("timing requirement", values.map(timing => timing.id()))
}

///|
fn ensure_unique_tasks(
  values : ArrayView[TaskConfig],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id("task", values.map(task => task.id()))
}

///|
fn ensure_unique_link_requirements(
  values : ArrayView[LinkRequirement],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id(
    "link requirement",
    values.map(requirement => requirement.id()),
  )
}

///|
fn ensure_unique_protocol_role_bindings(
  values : ArrayView[ProtocolRoleBinding],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id(
    "protocol role binding",
    values.map(binding => binding.id()),
  )
}

///|
fn ensure_unique_task_bindings(
  values : ArrayView[TaskBinding],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id("task binding", values.map(binding => binding.id()))
}

///|
fn ensure_unique_project_task_bindings(
  deployments : ArrayView[ApplicationDeployment],
) -> Unit raise ProjectModelError {
  let ids : Array[String] = []
  for deployment in deployments {
    for binding in deployment.task_bindings() {
      if ids.contains(binding.id()) {
        raise DuplicateIdentity("project task binding", binding.id())
      }
      ids.push(binding.id())
    }
  }
}

///|
fn ensure_unique_run_presets(
  values : ArrayView[RunPreset],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id("run preset", values.map(preset => preset.id()))
}

///|
fn ensure_unique_object_contract_requirements(
  values : ArrayView[ObjectContractRequirement],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id(
    "object contract requirement",
    values.map(requirement => requirement.id()),
  )
}

///|
fn ensure_unique_protocol_requirements(
  values : ArrayView[ProtocolRequirement],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id(
    "protocol requirement",
    values.map(requirement => requirement.id()),
  )
}

///|
fn ensure_unique_profile_requirements(
  values : ArrayView[ProfileRequirement],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id(
    "profile requirement",
    values.map(requirement => requirement.id()),
  )
}

///|
fn ensure_unique_provider_requirements(
  values : ArrayView[ProviderRequirement],
) -> Unit raise ProjectModelError {
  ensure_unique_by_id(
    "provider requirement",
    values.map(requirement => requirement.id()),
  )
  for index, requirement in values {
    for other_index in (index + 1)..<values.length() {
      let other = values[other_index]
      if requirement.provider_id() == other.provider_id() &&
        requirement.manifest_id() == other.manifest_id() {
        raise DuplicateIdentity(
          "provider manifest requirement",
          requirement.provider_id().value() +
          ":" +
          requirement.manifest_id().value(),
        )
      }
    }
  }
}

///|
fn ensure_unique_by_id(
  kind : String,
  values : ArrayView[String],
) -> Unit raise ProjectModelError {
  for index, value in values {
    for other_index in (index + 1)..<values.length() {
      if value == values[other_index] {
        raise DuplicateIdentity(kind, value)
      }
    }
  }
}
