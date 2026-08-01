///|
/// Strict persistent codec and revision pin for ProjectDocument.

///|
const PROJECT_DOCUMENT_SCHEMA : String = "isochronon.project-document"

///|
const PROJECT_DOCUMENT_SCHEMA_VERSION : Int = 2

///|
const PROJECT_DOCUMENT_BYTE_CAPACITY : Int = 65_536

///|
const PROJECT_DOCUMENT_YAML_IMPORT_OVERHEAD : Int = 20

///|
pub(all) suberror ProjectDocumentError {
  InvalidJson(String)
  NonCanonicalJson
  UnsupportedSchema(String, Int)
  InvalidDocument(String)
  InvalidYamlImport(String)
  DocumentTooLarge(Int)
  InvalidRevision(Int64)
  RevisionProjectMismatch
} derive(Eq, Debug)

///|
pub fn project_document_schema() -> String {
  PROJECT_DOCUMENT_SCHEMA
}

///|
pub fn project_document_schema_version() -> Int {
  PROJECT_DOCUMENT_SCHEMA_VERSION
}

///|
pub fn project_document_byte_capacity() -> Int {
  PROJECT_DOCUMENT_BYTE_CAPACITY
}

///|
pub struct ProjectRevision {
  priv value : Int64
}

///|
pub fn ProjectRevision::new(
  value : Int64,
) -> ProjectRevision raise ProjectDocumentError {
  if value <= 0L {
    raise InvalidRevision(value)
  }
  { value, }
}

///|
pub fn ProjectRevision::value(self : ProjectRevision) -> Int64 {
  self.value
}

///|
pub struct ProjectRevisionPin {
  priv project_id : @model.ProjectId
  priv revision : ProjectRevision
  priv document_digest : @isocontent.ContentDigest[
    @model.ProjectDocumentContentDomain,
  ]
}

///|
pub fn ProjectRevisionPin::new(
  document : @model.ProjectDocument,
  revision : ProjectRevision,
) -> ProjectRevisionPin {
  {
    project_id: document.id(),
    revision,
    document_digest: project_document_digest(document),
  }
}

///|
pub fn ProjectRevisionPin::project_id(
  self : ProjectRevisionPin,
) -> @model.ProjectId {
  self.project_id
}

///|
pub fn ProjectRevisionPin::revision(
  self : ProjectRevisionPin,
) -> ProjectRevision {
  self.revision
}

///|
pub fn ProjectRevisionPin::document_digest(
  self : ProjectRevisionPin,
) -> @isocontent.ContentDigest[@model.ProjectDocumentContentDomain] {
  self.document_digest
}

///|
pub fn ProjectRevisionPin::matches(
  self : ProjectRevisionPin,
  document : @model.ProjectDocument,
) -> Bool {
  self.project_id == document.id() &&
  self.document_digest.to_hex() == project_document_digest_hex(document)
}

///|
priv struct ProjectDocumentWire {
  schema : String
  version : Int
  project_id : String
  name : String
  devices : Array[DeviceWire]
  applications : Array[ApplicationWire]
  deployments : Array[DeploymentWire]
  timing_requirements : Array[TimingWire]
  tasks : Array[TaskWire]
  link_requirements : Array[LinkWire]
  protocol_role_bindings : Array[ProtocolRoleWire]
  dependencies : DependenciesWire
  run_presets : Array[RunPresetWire]
} derive(ToJson, FromJson)

///|
priv struct DeviceWire {
  id : String
  label : String
  parent_id : String
} derive(ToJson, FromJson)

///|
priv struct ApplicationWire {
  id : String
  label : String
  object_contract_requirement_ids : Array[String]
  protocol_requirement_ids : Array[String]
  profile_requirement_ids : Array[String]
} derive(ToJson, FromJson)

///|
priv struct DeploymentWire {
  id : String
  application_id : String
  device_id : String
  task_bindings : Array[TaskBindingWire]
} derive(ToJson, FromJson)

///|
priv struct TaskBindingWire {
  id : String
  task_config_id : String
  link_requirement_id : String
  protocol_role_binding_ids : Array[String]
} derive(ToJson, FromJson)

///|
priv struct TimingWire {
  id : String
  period_ns : String
  priority : Int
  deadline_ns : String
  clock_domain : String
} derive(ToJson, FromJson)

///|
priv struct TaskWire {
  id : String
  timing_requirement_id : String
} derive(ToJson, FromJson)

///|
priv struct LinkWire {
  id : String
  single_initiator : Bool
  bounded_delay : Bool
  total_order_delivery : Bool
  partition_possible : Bool
  clock_sync : String
  max_frame_octets : Int
} derive(ToJson, FromJson)

///|
priv struct ProtocolRoleWire {
  id : String
  protocol_requirement_id : String
  role : String
  device_id : String
  provider_requirement_id : String
} derive(ToJson, FromJson)

///|
priv struct DependenciesWire {
  object_contracts : Array[ObjectContractRequirementWire]
  protocols : Array[ProtocolRequirementWire]
  profiles : Array[ProfileRequirementWire]
  providers : Array[ProviderRequirementWire]
} derive(ToJson, FromJson)

///|
priv struct ObjectContractRequirementWire {
  id : String
  contract_set_digest : String
} derive(ToJson, FromJson)

///|
priv struct ProtocolRequirementWire {
  id : String
  protocol_id : String
  protocol_digest : String
} derive(ToJson, FromJson)

///|
priv struct ProfileRequirementWire {
  id : String
  profile_id : String
  revision : Int
  profile_digest : String
} derive(ToJson, FromJson)

///|
priv struct ProviderRequirementWire {
  id : String
  provider_id : String
  manifest_id : String
  manifest_revision : Int
  manifest_digest : String
} derive(ToJson, FromJson)

///|
priv struct RunPresetWire {
  id : String
  mode : String
  target : String
  deployment_ids : Array[String]
  assurance_policy : AssurancePolicyRefWire
  budget : RunBudgetWire
} derive(ToJson, FromJson)

///|
priv struct AssurancePolicyRefWire {
  policy_id : String
  revision : Int
  digest : String
} derive(ToJson, FromJson)

///|
priv struct RunBudgetWire {
  max_trace_events : Int
  max_frames : Int
  max_frame_octets : Int
  max_duration_ns : String
} derive(ToJson, FromJson)

///|
pub fn project_document_to_canonical_json(
  document : @model.ProjectDocument,
) -> String {
  ToJson::to_json(project_document_wire(document)).stringify()
}

///|
pub fn project_document_canonical_content(
  document : @model.ProjectDocument,
) -> @isocontent.CanonicalBytes[@model.ProjectDocumentContentDomain] {
  try! @isocontent.CanonicalBytes::new(
    @model.ProjectDocumentContent,
    schema_version=PROJECT_DOCUMENT_SCHEMA_VERSION,
    @utf8.encode(project_document_to_canonical_json(document)),
  )
}

///|
pub fn project_document_digest(
  document : @model.ProjectDocument,
) -> @isocontent.ContentDigest[@model.ProjectDocumentContentDomain] {
  project_document_canonical_content(document).digest()
}

///|
pub fn project_document_digest_hex(document : @model.ProjectDocument) -> String {
  project_document_digest(document).to_hex()
}

///|
pub fn project_document_from_canonical_json(
  text : String,
) -> @model.ProjectDocument raise ProjectDocumentError {
  let byte_count = @utf8.encode(text).length()
  if byte_count > PROJECT_DOCUMENT_BYTE_CAPACITY {
    raise DocumentTooLarge(byte_count)
  }
  let parsed = @json.parse(text[:]) catch {
    error => raise InvalidJson("\{Repr(error)}")
  }
  let wire : ProjectDocumentWire = @json.from_json(parsed) catch {
    error => raise InvalidJson("\{Repr(error)}")
  }
  if ToJson::to_json(wire).stringify() != text {
    raise NonCanonicalJson
  }
  if wire.schema != PROJECT_DOCUMENT_SCHEMA ||
    wire.version != PROJECT_DOCUMENT_SCHEMA_VERSION {
    raise UnsupportedSchema(wire.schema, wire.version)
  }
  let decoded = project_document_from_wire(wire)
  if project_document_to_canonical_json(decoded) != text {
    raise NonCanonicalJson
  }
  decoded
}

///|
/// Explicit YAML import surface.
///
/// YAML is intentionally not a second project schema. The import document must
/// carry exactly one `canonical_json: |` block whose indented content is the
/// canonical ProjectDocument JSON. The imported value is decoded through the
/// same strict owner codec.
pub fn import_project_document_yaml(
  text : String,
) -> @model.ProjectDocument raise ProjectDocumentError {
  let byte_count = @utf8.encode(text).length()
  if byte_count >
    PROJECT_DOCUMENT_BYTE_CAPACITY + PROJECT_DOCUMENT_YAML_IMPORT_OVERHEAD {
    raise DocumentTooLarge(byte_count)
  }
  let lines = text.split("\n").to_array()
  if lines.length() < 2 || lines[0].trim() != "canonical_json: |" {
    raise InvalidYamlImport(
      "expected one canonical_json block in explicit import format",
    )
  }
  let builder = StringBuilder::new()
  for index in 1..<lines.length() {
    let line = lines[index]
    if !line.has_prefix("  ") {
      raise InvalidYamlImport("canonical_json lines must use two-space indent")
    }
    if index > 1 {
      builder.write_char('\n')
    }
    builder.write_string(line[2:].to_owned())
  }
  project_document_from_canonical_json(builder.to_string())
}

///|
pub fn export_project_document_yaml_import(
  document : @model.ProjectDocument,
) -> String {
  let canonical = project_document_to_canonical_json(document)
  "canonical_json: |\n  " + canonical.replace(old="\n", new="\n  ")
}

///|
fn project_document_wire(
  document : @model.ProjectDocument,
) -> ProjectDocumentWire {
  let devices = document.devices().map(device_wire)
  devices.sort_by((left, right) => compare_text(left.id, right.id))
  let applications = document.applications().map(application_wire)
  applications.sort_by((left, right) => compare_text(left.id, right.id))
  let deployments = document.deployments().map(deployment_wire)
  deployments.sort_by((left, right) => compare_text(left.id, right.id))
  let timings = document.timing_requirements().map(timing_wire)
  timings.sort_by((left, right) => compare_text(left.id, right.id))
  let tasks = document.tasks().map(task_wire)
  tasks.sort_by((left, right) => compare_text(left.id, right.id))
  let links = document.link_requirements().map(link_wire)
  links.sort_by((left, right) => compare_text(left.id, right.id))
  let roles = document.protocol_role_bindings().map(protocol_role_wire)
  roles.sort_by((left, right) => compare_text(left.id, right.id))
  let presets = document.run_presets().map(run_preset_wire)
  presets.sort_by((left, right) => compare_text(left.id, right.id))
  {
    schema: PROJECT_DOCUMENT_SCHEMA,
    version: PROJECT_DOCUMENT_SCHEMA_VERSION,
    project_id: document.id().value(),
    name: document.name(),
    devices,
    applications,
    deployments,
    timing_requirements: timings,
    tasks,
    link_requirements: links,
    protocol_role_bindings: roles,
    dependencies: dependencies_wire(document.dependencies()),
    run_presets: presets,
  }
}

///|
fn device_wire(device : @model.DeviceNode) -> DeviceWire {
  {
    id: device.id(),
    label: device.label(),
    parent_id: option_text(device.parent_id()),
  }
}

///|
fn application_wire(application : @model.Application) -> ApplicationWire {
  {
    id: application.id(),
    label: application.label(),
    object_contract_requirement_ids: sorted_strings(
      application.object_contract_requirement_ids(),
    ),
    protocol_requirement_ids: sorted_strings(
      application.protocol_requirement_ids(),
    ),
    profile_requirement_ids: sorted_strings(
      application.profile_requirement_ids(),
    ),
  }
}

///|
fn deployment_wire(deployment : @model.ApplicationDeployment) -> DeploymentWire {
  let bindings = deployment.task_bindings().map(task_binding_wire)
  bindings.sort_by((left, right) => compare_text(left.id, right.id))
  {
    id: deployment.id(),
    application_id: deployment.application_id(),
    device_id: deployment.device_id(),
    task_bindings: bindings,
  }
}

///|
fn task_binding_wire(binding : @model.TaskBinding) -> TaskBindingWire {
  {
    id: binding.id(),
    task_config_id: binding.task_config_id(),
    link_requirement_id: binding.link_requirement_id(),
    protocol_role_binding_ids: sorted_strings(
      binding.protocol_role_binding_ids(),
    ),
  }
}

///|
fn timing_wire(timing : @model.TimingRequirement) -> TimingWire {
  {
    id: timing.id(),
    period_ns: optional_int64_text(timing.period_ns()),
    priority: timing.priority(),
    deadline_ns: optional_int64_text(timing.deadline_ns()),
    clock_domain: timing.clock_domain(),
  }
}

///|
fn task_wire(task : @model.TaskConfig) -> TaskWire {
  { id: task.id(), timing_requirement_id: task.timing_requirement_id() }
}

///|
fn link_wire(link : @model.LinkRequirement) -> LinkWire {
  {
    id: link.id(),
    single_initiator: link.single_initiator(),
    bounded_delay: link.bounded_delay(),
    total_order_delivery: link.total_order_delivery(),
    partition_possible: link.partition_possible(),
    clock_sync: link.clock_sync().label(),
    max_frame_octets: link.max_frame_octets(),
  }
}

///|
fn protocol_role_wire(binding : @model.ProtocolRoleBinding) -> ProtocolRoleWire {
  {
    id: binding.id(),
    protocol_requirement_id: binding.protocol_requirement_id(),
    role: binding.role(),
    device_id: binding.device_id(),
    provider_requirement_id: binding.provider_requirement_id(),
  }
}

///|
fn dependencies_wire(
  dependencies : @model.ProjectDependencies,
) -> DependenciesWire {
  let object_contracts = dependencies
    .object_contracts()
    .map(object_contract_requirement_wire)
  object_contracts.sort_by((left, right) => compare_text(left.id, right.id))
  let protocols = dependencies.protocols().map(protocol_requirement_wire)
  protocols.sort_by((left, right) => compare_text(left.id, right.id))
  let profiles = dependencies.profiles().map(profile_requirement_wire)
  profiles.sort_by((left, right) => compare_text(left.id, right.id))
  let providers = dependencies.providers().map(provider_requirement_wire)
  providers.sort_by((left, right) => compare_text(left.id, right.id))
  { object_contracts, protocols, profiles, providers }
}

///|
fn object_contract_requirement_wire(
  requirement : @model.ObjectContractRequirement,
) -> ObjectContractRequirementWire {
  {
    id: requirement.id(),
    contract_set_digest: requirement.contract_set_digest(),
  }
}

///|
fn protocol_requirement_wire(
  requirement : @model.ProtocolRequirement,
) -> ProtocolRequirementWire {
  {
    id: requirement.id(),
    protocol_id: requirement.protocol_id(),
    protocol_digest: requirement.protocol_digest(),
  }
}

///|
fn profile_requirement_wire(
  requirement : @model.ProfileRequirement,
) -> ProfileRequirementWire {
  {
    id: requirement.id(),
    profile_id: requirement.profile_id(),
    revision: requirement.revision(),
    profile_digest: requirement.profile_digest(),
  }
}

///|
fn provider_requirement_wire(
  requirement : @model.ProviderRequirement,
) -> ProviderRequirementWire {
  {
    id: requirement.id(),
    provider_id: requirement.provider_id().value(),
    manifest_id: requirement.manifest_id().value(),
    manifest_revision: requirement.manifest_revision(),
    manifest_digest: requirement.manifest_digest(),
  }
}

///|
fn run_preset_wire(preset : @model.RunPreset) -> RunPresetWire {
  {
    id: preset.id(),
    mode: preset.mode().label(),
    target: preset.target().label(),
    deployment_ids: sorted_strings(preset.deployment_ids()),
    assurance_policy: assurance_policy_ref_wire(preset.assurance_policy()),
    budget: run_budget_wire(preset.budget()),
  }
}

///|
fn assurance_policy_ref_wire(
  policy : @isoassurance.AssurancePolicyRef,
) -> AssurancePolicyRefWire {
  {
    policy_id: policy.policy_id(),
    revision: policy.revision(),
    digest: policy.digest_hex(),
  }
}

///|
fn run_budget_wire(budget : @model.RunBudget) -> RunBudgetWire {
  {
    max_trace_events: budget.max_trace_events(),
    max_frames: budget.max_frames(),
    max_frame_octets: budget.max_frame_octets(),
    max_duration_ns: budget.max_duration_ns().to_string(),
  }
}

///|
fn project_document_from_wire(
  wire : ProjectDocumentWire,
) -> @model.ProjectDocument raise ProjectDocumentError {
  let value = @model.ProjectDocument::new(
    id=wire.project_id,
    name=wire.name,
    devices=wire.devices.map(device_from_wire),
    applications=wire.applications.map(application_from_wire),
    deployments=wire.deployments.map(deployment_from_wire),
    timing_requirements=wire.timing_requirements.map(timing_from_wire),
    tasks=wire.tasks.map(task_from_wire),
    link_requirements=wire.link_requirements.map(link_from_wire),
    protocol_role_bindings=wire.protocol_role_bindings.map(
      protocol_role_from_wire,
    ),
    dependencies=dependencies_from_wire(wire.dependencies),
    run_presets=wire.run_presets.map(run_preset_from_wire),
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
  value
}

///|
fn device_from_wire(
  wire : DeviceWire,
) -> @model.DeviceNode raise ProjectDocumentError {
  match optional_text(wire.parent_id) {
    Some(parent_id) =>
      @model.DeviceNode::new(id=wire.id, label=wire.label, parent_id~) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    None =>
      @model.DeviceNode::new(id=wire.id, label=wire.label) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
  }
}

///|
fn application_from_wire(
  wire : ApplicationWire,
) -> @model.Application raise ProjectDocumentError {
  @model.Application::new(
    id=wire.id,
    label=wire.label,
    object_contract_requirement_ids=wire.object_contract_requirement_ids,
    protocol_requirement_ids=wire.protocol_requirement_ids,
    profile_requirement_ids=wire.profile_requirement_ids,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn deployment_from_wire(
  wire : DeploymentWire,
) -> @model.ApplicationDeployment raise ProjectDocumentError {
  @model.ApplicationDeployment::new(
    id=wire.id,
    application_id=wire.application_id,
    device_id=wire.device_id,
    task_bindings=wire.task_bindings.map(task_binding_from_wire),
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn task_binding_from_wire(
  wire : TaskBindingWire,
) -> @model.TaskBinding raise ProjectDocumentError {
  @model.TaskBinding::new(
    id=wire.id,
    task_config_id=wire.task_config_id,
    link_requirement_id=wire.link_requirement_id,
    protocol_role_binding_ids=wire.protocol_role_binding_ids,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn timing_from_wire(
  wire : TimingWire,
) -> @model.TimingRequirement raise ProjectDocumentError {
  let period = decode_optional_int64(wire.period_ns)
  let deadline = decode_optional_int64(wire.deadline_ns)
  match (period, deadline) {
    (Some(period_ns), Some(deadline_ns)) =>
      @model.TimingRequirement::new(
        id=wire.id,
        period_ns~,
        priority=wire.priority,
        deadline_ns~,
        clock_domain=wire.clock_domain,
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    (Some(period_ns), None) =>
      @model.TimingRequirement::new(
        id=wire.id,
        period_ns~,
        priority=wire.priority,
        clock_domain=wire.clock_domain,
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    (None, Some(deadline_ns)) =>
      @model.TimingRequirement::new(
        id=wire.id,
        priority=wire.priority,
        deadline_ns~,
        clock_domain=wire.clock_domain,
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    (None, None) =>
      @model.TimingRequirement::new(
        id=wire.id,
        priority=wire.priority,
        clock_domain=wire.clock_domain,
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
  }
}

///|
fn task_from_wire(
  wire : TaskWire,
) -> @model.TaskConfig raise ProjectDocumentError {
  @model.TaskConfig::new(
    id=wire.id,
    timing_requirement_id=wire.timing_requirement_id,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn link_from_wire(
  wire : LinkWire,
) -> @model.LinkRequirement raise ProjectDocumentError {
  @model.LinkRequirement::new(
    id=wire.id,
    single_initiator=wire.single_initiator,
    bounded_delay=wire.bounded_delay,
    total_order_delivery=wire.total_order_delivery,
    partition_possible=wire.partition_possible,
    clock_sync=decode_clock_sync(wire.clock_sync),
    max_frame_octets=wire.max_frame_octets,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn protocol_role_from_wire(
  wire : ProtocolRoleWire,
) -> @model.ProtocolRoleBinding raise ProjectDocumentError {
  @model.ProtocolRoleBinding::new(
    id=wire.id,
    protocol_requirement_id=wire.protocol_requirement_id,
    role=wire.role,
    device_id=wire.device_id,
    provider_requirement_id=wire.provider_requirement_id,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn dependencies_from_wire(
  wire : DependenciesWire,
) -> @model.ProjectDependencies raise ProjectDocumentError {
  @model.ProjectDependencies::new(
    object_contracts=wire.object_contracts.map(
      object_contract_requirement_from_wire,
    ),
    protocols=wire.protocols.map(protocol_requirement_from_wire),
    profiles=wire.profiles.map(profile_requirement_from_wire),
    providers=wire.providers.map(provider_requirement_from_wire),
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn object_contract_requirement_from_wire(
  wire : ObjectContractRequirementWire,
) -> @model.ObjectContractRequirement raise ProjectDocumentError {
  @model.ObjectContractRequirement::new(
    id=wire.id,
    contract_set_digest=wire.contract_set_digest,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn protocol_requirement_from_wire(
  wire : ProtocolRequirementWire,
) -> @model.ProtocolRequirement raise ProjectDocumentError {
  @model.ProtocolRequirement::new(
    id=wire.id,
    protocol_id=wire.protocol_id,
    protocol_digest=wire.protocol_digest,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn profile_requirement_from_wire(
  wire : ProfileRequirementWire,
) -> @model.ProfileRequirement raise ProjectDocumentError {
  @model.ProfileRequirement::new(
    id=wire.id,
    profile_id=wire.profile_id,
    revision=wire.revision,
    profile_digest=wire.profile_digest,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn provider_requirement_from_wire(
  wire : ProviderRequirementWire,
) -> @model.ProviderRequirement raise ProjectDocumentError {
  @model.ProviderRequirement::new(
    id=wire.id,
    provider_id=wire.provider_id,
    manifest_id=wire.manifest_id,
    manifest_revision=wire.manifest_revision,
    manifest_digest=wire.manifest_digest,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn run_preset_from_wire(
  wire : RunPresetWire,
) -> @model.RunPreset raise ProjectDocumentError {
  @model.RunPreset::new(
    id=wire.id,
    mode=decode_run_mode(wire.mode),
    target=decode_run_target(wire.target),
    deployment_ids=wire.deployment_ids,
    assurance_policy=assurance_policy_ref_from_wire(wire.assurance_policy),
    budget=run_budget_from_wire(wire.budget),
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn assurance_policy_ref_from_wire(
  wire : AssurancePolicyRefWire,
) -> @isoassurance.AssurancePolicyRef raise ProjectDocumentError {
  @isoassurance.AssurancePolicyRef::new(
    policy_id=wire.policy_id,
    revision=wire.revision,
    digest_hex=wire.digest,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn run_budget_from_wire(
  wire : RunBudgetWire,
) -> @model.RunBudget raise ProjectDocumentError {
  @model.RunBudget::new(
    max_trace_events=wire.max_trace_events,
    max_frames=wire.max_frames,
    max_frame_octets=wire.max_frame_octets,
    max_duration_ns=decode_required_int64(wire.max_duration_ns),
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn decode_run_mode(value : String) -> @model.RunMode raise ProjectDocumentError {
  match value {
    "simulation" => @model.Simulation
    "replay" => @model.Replay
    "fault" => @model.Fault
    "native" => @model.Native
    _ => raise InvalidDocument("unknown run mode: " + value)
  }
}

///|
fn decode_run_target(
  value : String,
) -> @model.RunTarget raise ProjectDocumentError {
  match value {
    "wasm" => @model.Wasm
    "native-host" => @model.NativeHost
    "embedded" => @model.Embedded
    _ => raise InvalidDocument("unknown run target: " + value)
  }
}

///|
fn decode_clock_sync(
  value : String,
) -> @model.ClockSyncRequirement raise ProjectDocumentError {
  match value {
    "none" => @model.NoSync
    "causal" => @model.Causal
    "windowed" => @model.Windowed
    "physical" => @model.Physical
    _ => raise InvalidDocument("unknown clock sync requirement: " + value)
  }
}

///|
fn optional_int64_text(value : Int64?) -> String {
  match value {
    Some(number) => number.to_string()
    None => ""
  }
}

///|
fn decode_optional_int64(value : String) -> Int64? raise ProjectDocumentError {
  if value == "" {
    None
  } else {
    Some(decode_required_int64(value))
  }
}

///|
fn decode_required_int64(value : String) -> Int64 raise ProjectDocumentError {
  @string.parse_int64(value[:]) catch {
    _ => raise InvalidDocument("invalid int64 text: " + value)
  }
}

///|
fn option_text(value : String?) -> String {
  match value {
    Some(text) => text
    None => ""
  }
}

///|
fn optional_text(value : String) -> String? {
  if value == "" {
    None
  } else {
    Some(value)
  }
}

///|
fn sorted_strings(values : Array[String]) -> Array[String] {
  let copy = values.copy()
  copy.sort_by(compare_text)
  copy
}

///|
fn compare_text(left : String, right : String) -> Int {
  if left < right {
    1
  } else if left > right {
    -1
  } else {
    0
  }
}
