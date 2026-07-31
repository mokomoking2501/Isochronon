///|
/// Immutable provider-neutral compilation inventory consumed by IsoProject.

///|
pub(all) suberror ProjectCompilationError {
  InvalidCatalog(String)
  DuplicateRegistration(String, String)
  InvalidDigest(String, String)
  InspectionRejected(Int)
  CompositionChanged
  RuntimeUnavailable(String)
  PermitRequired
  PermitMismatch
  PermitExpired
} derive(Eq, Debug)

///|
pub(all) enum BackendCompositionContentDomain {
  BackendCompositionContent
}

///|
pub impl @isocontent.ContentDomain for BackendCompositionContentDomain with fn separator(
  _self,
) {
  "isochronon.backend-composition"
}

///|
pub struct ObjectContractRegistration {
  priv requirement_id : String
  priv contracts : @isocontract.ContractSet
}

///|
pub fn ObjectContractRegistration::new(
  requirement_id~ : String,
  contracts~ : @isocontract.ContractSet,
) -> ObjectContractRegistration raise ProjectCompilationError {
  validate_catalog_identity("object contract requirement", requirement_id)
  { requirement_id, contracts }
}

///|
pub fn ObjectContractRegistration::requirement_id(
  self : ObjectContractRegistration,
) -> String {
  self.requirement_id
}

///|
pub fn ObjectContractRegistration::contracts(
  self : ObjectContractRegistration,
) -> @isocontract.ContractSet {
  self.contracts
}

///|
pub struct ProtocolRegistration {
  priv requirement_id : String
  priv protocol : @concord.GlobalProtocol
}

///|
pub fn ProtocolRegistration::new(
  requirement_id~ : String,
  protocol~ : @concord.GlobalProtocol,
) -> ProtocolRegistration raise ProjectCompilationError {
  validate_catalog_identity("protocol requirement", requirement_id)
  { requirement_id, protocol }
}

///|
pub fn ProtocolRegistration::requirement_id(
  self : ProtocolRegistration,
) -> String {
  self.requirement_id
}

///|
pub fn ProtocolRegistration::protocol(
  self : ProtocolRegistration,
) -> @concord.GlobalProtocol {
  self.protocol
}

///|
pub struct ProfileOffer {
  priv profile_id : String
  priv revision : Int
  priv digest : String
}

///|
pub fn ProfileOffer::new(
  profile_id~ : String,
  revision~ : Int,
  digest~ : String,
) -> ProfileOffer raise ProjectCompilationError {
  validate_catalog_identity("profile", profile_id)
  if revision <= 0 {
    raise InvalidCatalog("profile revision must be positive")
  }
  validate_catalog_digest("profile", digest)
  { profile_id, revision, digest }
}

///|
pub fn ProfileOffer::profile_id(self : ProfileOffer) -> String {
  self.profile_id
}

///|
pub fn ProfileOffer::revision(self : ProfileOffer) -> Int {
  self.revision
}

///|
pub fn ProfileOffer::digest(self : ProfileOffer) -> String {
  self.digest
}

///|
pub struct ProviderManifestOffer {
  priv provider_id : @model.ProviderId
  priv manifest_id : @model.ManifestId
  priv revision : Int
  priv digest : String
}

///|
pub fn ProviderManifestOffer::new(
  provider_id~ : String,
  manifest_id~ : String,
  revision~ : Int,
  digest~ : String,
) -> ProviderManifestOffer raise ProjectCompilationError {
  if revision <= 0 {
    raise InvalidCatalog("manifest revision must be positive")
  }
  validate_catalog_digest("provider manifest", digest)
  {
    provider_id: @model.provider_id(provider_id) catch {
      error => raise InvalidCatalog("\{Repr(error)}")
    },
    manifest_id: @model.manifest_id(manifest_id) catch {
      error => raise InvalidCatalog("\{Repr(error)}")
    },
    revision,
    digest,
  }
}

///|
pub fn ProviderManifestOffer::provider_id(
  self : ProviderManifestOffer,
) -> @model.ProviderId {
  self.provider_id
}

///|
pub fn ProviderManifestOffer::manifest_id(
  self : ProviderManifestOffer,
) -> @model.ManifestId {
  self.manifest_id
}

///|
pub fn ProviderManifestOffer::revision(self : ProviderManifestOffer) -> Int {
  self.revision
}

///|
pub fn ProviderManifestOffer::digest(self : ProviderManifestOffer) -> String {
  self.digest
}

///|
pub struct BackendOffer {
  priv backend_id : @model.BackendId
  priv mode : @model.RunMode
  priv target : @model.RunTarget
  priv single_initiator : Bool
  priv bounded_delay : Bool
  priv total_order_delivery : Bool
  priv partition_possible : Bool
  priv clock_sync : @model.ClockSyncRequirement
  priv evidence : @model.RequiredEvidenceLevel
  priv budget : @model.RunBudget
}

///|
pub fn BackendOffer::new(
  backend_id~ : String,
  mode~ : @model.RunMode,
  target~ : @model.RunTarget,
  single_initiator~ : Bool,
  bounded_delay~ : Bool,
  total_order_delivery~ : Bool,
  partition_possible~ : Bool,
  clock_sync~ : @model.ClockSyncRequirement,
  evidence~ : @model.RequiredEvidenceLevel,
  budget~ : @model.RunBudget,
) -> BackendOffer raise ProjectCompilationError {
  if mode == @model.Native && target == @model.Wasm {
    raise InvalidCatalog("native backend cannot target wasm")
  }
  if mode != @model.Native && evidence == @model.DeviceVerified {
    raise InvalidCatalog(
      "offline backend cannot claim device-verified evidence",
    )
  }
  {
    backend_id: @model.backend_id(backend_id) catch {
      error => raise InvalidCatalog("\{Repr(error)}")
    },
    mode,
    target,
    single_initiator,
    bounded_delay,
    total_order_delivery,
    partition_possible,
    clock_sync,
    evidence,
    budget,
  }
}

///|
pub fn BackendOffer::backend_id(self : BackendOffer) -> @model.BackendId {
  self.backend_id
}

///|
pub fn BackendOffer::mode(self : BackendOffer) -> @model.RunMode {
  self.mode
}

///|
pub fn BackendOffer::target(self : BackendOffer) -> @model.RunTarget {
  self.target
}

///|
pub fn BackendOffer::evidence(
  self : BackendOffer,
) -> @model.RequiredEvidenceLevel {
  self.evidence
}

///|
pub fn BackendOffer::budget(self : BackendOffer) -> @model.RunBudget {
  self.budget
}

///|
pub fn BackendOffer::supports_link(
  self : BackendOffer,
  requirement : @model.LinkRequirement,
) -> Bool {
  (!requirement.single_initiator() || self.single_initiator) &&
  (!requirement.bounded_delay() || self.bounded_delay) &&
  (!requirement.total_order_delivery() || self.total_order_delivery) &&
  (!requirement.partition_possible() || self.partition_possible) &&
  self.clock_sync.rank() >= requirement.clock_sync().rank() &&
  self.budget.max_frame_octets() >= requirement.max_frame_octets()
}

///|
pub fn BackendOffer::supports_budget(
  self : BackendOffer,
  requirement : @model.RunBudget,
) -> Bool {
  self.budget.max_trace_events() >= requirement.max_trace_events() &&
  self.budget.max_frames() >= requirement.max_frames() &&
  self.budget.max_frame_octets() >= requirement.max_frame_octets() &&
  self.budget.max_duration_ns() >= requirement.max_duration_ns()
}

///|
pub struct RunnerOffer {
  priv runner_id : @model.RunnerId
  priv provider_id : @model.ProviderId
  priv backend_ids : Array[@model.BackendId]
  priv modes : Array[@model.RunMode]
  priv targets : Array[@model.RunTarget]
}

///|
pub fn RunnerOffer::new(
  runner_id~ : String,
  provider_id~ : String,
  backend_ids~ : Array[String],
  modes~ : Array[@model.RunMode],
  targets~ : Array[@model.RunTarget],
) -> RunnerOffer raise ProjectCompilationError {
  if backend_ids.is_empty() || modes.is_empty() || targets.is_empty() {
    raise InvalidCatalog("runner offer dimensions must not be empty")
  }
  ensure_unique_catalog_strings("runner backend", backend_ids)
  ensure_unique_modes(modes)
  ensure_unique_targets(targets)
  let typed_backend_ids : Array[@model.BackendId] = []
  for backend in backend_ids {
    typed_backend_ids.push(
      @model.backend_id(backend) catch {
        error => raise InvalidCatalog("\{Repr(error)}")
      },
    )
  }
  {
    runner_id: @model.runner_id(runner_id) catch {
      error => raise InvalidCatalog("\{Repr(error)}")
    },
    provider_id: @model.provider_id(provider_id) catch {
      error => raise InvalidCatalog("\{Repr(error)}")
    },
    backend_ids: typed_backend_ids,
    modes: modes.copy(),
    targets: targets.copy(),
  }
}

///|
pub fn RunnerOffer::runner_id(self : RunnerOffer) -> @model.RunnerId {
  self.runner_id
}

///|
pub fn RunnerOffer::provider_id(self : RunnerOffer) -> @model.ProviderId {
  self.provider_id
}

///|
pub fn RunnerOffer::backend_ids(self : RunnerOffer) -> Array[@model.BackendId] {
  self.backend_ids.copy()
}

///|
pub fn RunnerOffer::supports(
  self : RunnerOffer,
  provider : @model.ProviderId,
  backend : @model.BackendId,
  mode : @model.RunMode,
  target : @model.RunTarget,
) -> Bool {
  self.provider_id == provider &&
  self.backend_ids.any(value => value == backend) &&
  self.modes.contains(mode) &&
  self.targets.contains(target)
}

///|
/// Exact pre-run assignment selected by the composition root.
///
/// A registration describes what a runner can do. An assignment states which
/// runner is selected for one project revision, preset, deployment, task, role,
/// and resolved backend. Keeping the two values separate prevents the project
/// compiler from inventing assignment by "first/only compatible runner".
pub struct RunnerAssignmentOffer {
  priv revision_pin : @document.ProjectRevisionPin
  priv preset_id : String
  priv deployment_id : String
  priv task_binding_id : String
  priv protocol_role_binding_id : String
  priv runner_id : @model.RunnerId
  priv backend_id : @model.BackendId
}

///|
pub fn RunnerAssignmentOffer::new(
  revision_pin~ : @document.ProjectRevisionPin,
  preset_id~ : String,
  deployment_id~ : String,
  task_binding_id~ : String,
  protocol_role_binding_id~ : String,
  runner_id~ : String,
  backend_id~ : String,
) -> RunnerAssignmentOffer raise ProjectCompilationError {
  validate_catalog_identity("assignment preset", preset_id)
  validate_catalog_identity("assignment deployment", deployment_id)
  validate_catalog_identity("assignment task binding", task_binding_id)
  validate_catalog_identity(
    "assignment protocol role binding", protocol_role_binding_id,
  )
  {
    revision_pin,
    preset_id,
    deployment_id,
    task_binding_id,
    protocol_role_binding_id,
    runner_id: @model.runner_id(runner_id) catch {
      error => raise InvalidCatalog("\{Repr(error)}")
    },
    backend_id: @model.backend_id(backend_id) catch {
      error => raise InvalidCatalog("\{Repr(error)}")
    },
  }
}

///|
pub fn RunnerAssignmentOffer::revision_pin(
  self : RunnerAssignmentOffer,
) -> @document.ProjectRevisionPin {
  self.revision_pin
}

///|
pub fn RunnerAssignmentOffer::preset_id(self : RunnerAssignmentOffer) -> String {
  self.preset_id
}

///|
pub fn RunnerAssignmentOffer::deployment_id(
  self : RunnerAssignmentOffer,
) -> String {
  self.deployment_id
}

///|
pub fn RunnerAssignmentOffer::task_binding_id(
  self : RunnerAssignmentOffer,
) -> String {
  self.task_binding_id
}

///|
pub fn RunnerAssignmentOffer::protocol_role_binding_id(
  self : RunnerAssignmentOffer,
) -> String {
  self.protocol_role_binding_id
}

///|
pub fn RunnerAssignmentOffer::runner_id(
  self : RunnerAssignmentOffer,
) -> @model.RunnerId {
  self.runner_id
}

///|
pub fn RunnerAssignmentOffer::backend_id(
  self : RunnerAssignmentOffer,
) -> @model.BackendId {
  self.backend_id
}

///|
pub struct BackendCompositionPin {
  priv generation : Int64
  priv digest : @isocontent.ContentDigest[BackendCompositionContentDomain]
}

///|
pub fn BackendCompositionPin::generation(self : BackendCompositionPin) -> Int64 {
  self.generation
}

///|
pub fn BackendCompositionPin::digest(
  self : BackendCompositionPin,
) -> @isocontent.ContentDigest[BackendCompositionContentDomain] {
  self.digest
}

///|
pub fn BackendCompositionPin::digest_hex(
  self : BackendCompositionPin,
) -> String {
  self.digest.to_hex()
}

///|
pub fn BackendCompositionPin::equals(
  self : BackendCompositionPin,
  other : BackendCompositionPin,
) -> Bool {
  self.generation == other.generation &&
  self.digest.to_hex() == other.digest.to_hex()
}

///|
pub struct ProjectCompilationCatalog {
  priv pin : BackendCompositionPin
  priv object_contracts : Array[ObjectContractRegistration]
  priv protocols : Array[ProtocolRegistration]
  priv profiles : Array[ProfileOffer]
  priv provider_manifests : Array[ProviderManifestOffer]
  priv backends : Array[BackendOffer]
  priv runners : Array[RunnerOffer]
  priv runner_assignments : Array[RunnerAssignmentOffer]
}

///|
pub fn ProjectCompilationCatalog::new(
  generation~ : Int64,
  object_contracts? : Array[ObjectContractRegistration] = [],
  protocols? : Array[ProtocolRegistration] = [],
  profiles? : Array[ProfileOffer] = [],
  provider_manifests? : Array[ProviderManifestOffer] = [],
  backends~ : Array[BackendOffer],
  runners? : Array[RunnerOffer] = [],
  runner_assignments? : Array[RunnerAssignmentOffer] = [],
) -> ProjectCompilationCatalog raise ProjectCompilationError {
  if generation <= 0L {
    raise InvalidCatalog("composition generation must be positive")
  }
  if backends.is_empty() {
    raise InvalidCatalog("composition requires at least one backend offer")
  }
  ensure_unique_object_registrations(object_contracts)
  ensure_unique_protocol_registrations(protocols)
  ensure_unique_profile_offers(profiles)
  ensure_unique_manifest_offers(provider_manifests)
  ensure_unique_backend_offers(backends)
  ensure_unique_runner_offers(runners)
  ensure_unique_runner_assignments(runner_assignments)
  for runner in runners {
    for backend_id in runner.backend_ids() {
      if !backends.any(backend => backend.backend_id() == backend_id) {
        raise InvalidCatalog(
          "runner references missing backend: " + backend_id.value(),
        )
      }
    }
  }
  for assignment in runner_assignments {
    let runner_matches = runners.filter(runner => {
      runner.runner_id() == assignment.runner_id()
    })
    let backend_matches = backends.filter(backend => {
      backend.backend_id() == assignment.backend_id()
    })
    if runner_matches.length() != 1 || backend_matches.length() != 1 {
      raise InvalidCatalog(
        "runner assignment references missing runner or backend registration",
      )
    }
    let runner = runner_matches[0]
    let backend = backend_matches[0]
    if !runner.backend_ids().contains(backend.backend_id()) ||
      !runner.modes.contains(backend.mode()) ||
      !runner.targets.contains(backend.target()) {
      raise InvalidCatalog(
        "runner assignment registration does not support assigned backend",
      )
    }
  }
  let digest = catalog_digest(
    object_contracts, protocols, profiles, provider_manifests, backends, runners,
    runner_assignments,
  )
  {
    pin: { generation, digest },
    object_contracts: object_contracts.copy(),
    protocols: protocols.copy(),
    profiles: profiles.copy(),
    provider_manifests: provider_manifests.copy(),
    backends: backends.copy(),
    runners: runners.copy(),
    runner_assignments: runner_assignments.copy(),
  }
}

///|
pub fn ProjectCompilationCatalog::pin(
  self : ProjectCompilationCatalog,
) -> BackendCompositionPin {
  self.pin
}

///|
pub fn ProjectCompilationCatalog::object_contracts(
  self : ProjectCompilationCatalog,
) -> Array[ObjectContractRegistration] {
  self.object_contracts.copy()
}

///|
pub fn ProjectCompilationCatalog::protocols(
  self : ProjectCompilationCatalog,
) -> Array[ProtocolRegistration] {
  self.protocols.copy()
}

///|
pub fn ProjectCompilationCatalog::profiles(
  self : ProjectCompilationCatalog,
) -> Array[ProfileOffer] {
  self.profiles.copy()
}

///|
pub fn ProjectCompilationCatalog::provider_manifests(
  self : ProjectCompilationCatalog,
) -> Array[ProviderManifestOffer] {
  self.provider_manifests.copy()
}

///|
pub fn ProjectCompilationCatalog::backends(
  self : ProjectCompilationCatalog,
) -> Array[BackendOffer] {
  self.backends.copy()
}

///|
pub fn ProjectCompilationCatalog::runners(
  self : ProjectCompilationCatalog,
) -> Array[RunnerOffer] {
  self.runners.copy()
}

///|
pub fn ProjectCompilationCatalog::runner_assignments(
  self : ProjectCompilationCatalog,
) -> Array[RunnerAssignmentOffer] {
  self.runner_assignments.copy()
}

///|
fn catalog_digest(
  object_contracts : ArrayView[ObjectContractRegistration],
  protocols : ArrayView[ProtocolRegistration],
  profiles : ArrayView[ProfileOffer],
  manifests : ArrayView[ProviderManifestOffer],
  backends : ArrayView[BackendOffer],
  runners : ArrayView[RunnerOffer],
  runner_assignments : ArrayView[RunnerAssignmentOffer],
) -> @isocontent.ContentDigest[BackendCompositionContentDomain] {
  let fields : Array[String] = []
  for registration in object_contracts {
    fields.push(
      catalog_record("object-contract", [
        registration.requirement_id(),
        registration.contracts().digest_hex(),
      ]),
    )
  }
  for registration in protocols {
    fields.push(
      catalog_record("protocol", [
        registration.requirement_id(),
        registration.protocol().protocol_id(),
        registration.protocol().digest_hex(),
      ]),
    )
  }
  for profile in profiles {
    fields.push(
      catalog_record("profile", [
        profile.profile_id(),
        profile.revision().to_string(),
        profile.digest(),
      ]),
    )
  }
  for manifest in manifests {
    fields.push(
      catalog_record("provider-manifest", [
        manifest.provider_id().value(),
        manifest.manifest_id().value(),
        manifest.revision().to_string(),
        manifest.digest(),
      ]),
    )
  }
  for backend in backends {
    fields.push(backend_canonical(backend))
  }
  for runner in runners {
    fields.push(runner_canonical(runner))
  }
  for assignment in runner_assignments {
    fields.push(runner_assignment_canonical(assignment))
  }
  fields.sort_by(compare_catalog_text)
  let builder = StringBuilder::new()
  for field in fields {
    write_catalog_field(builder, field)
  }
  let canonical = try! @isocontent.CanonicalBytes::new(
    BackendCompositionContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  canonical.digest()
}

///|
fn backend_canonical(backend : BackendOffer) -> String {
  let budget = backend.budget()
  catalog_record("backend", [
    backend.backend_id().value(),
    backend.mode().label(),
    backend.target().label(),
    bool_text(backend.single_initiator),
    bool_text(backend.bounded_delay),
    bool_text(backend.total_order_delivery),
    bool_text(backend.partition_possible),
    backend.clock_sync.label(),
    backend.evidence().label(),
    budget.max_trace_events().to_string(),
    budget.max_frames().to_string(),
    budget.max_frame_octets().to_string(),
    budget.max_duration_ns().to_string(),
  ])
}

///|
fn runner_canonical(runner : RunnerOffer) -> String {
  let backend_ids = runner.backend_ids().map(value => value.value())
  backend_ids.sort_by(compare_catalog_text)
  let modes = runner.modes.map(mode => mode.label())
  modes.sort_by(compare_catalog_text)
  let targets = runner.targets.map(target => target.label())
  targets.sort_by(compare_catalog_text)
  let fields = [
    runner.runner_id().value(),
    runner.provider_id().value(),
    backend_ids.length().to_string(),
  ]
  for backend_id in backend_ids {
    fields.push(backend_id)
  }
  fields.push(modes.length().to_string())
  for mode in modes {
    fields.push(mode)
  }
  fields.push(targets.length().to_string())
  for target in targets {
    fields.push(target)
  }
  catalog_record("runner", fields)
}

///|
fn runner_assignment_canonical(assignment : RunnerAssignmentOffer) -> String {
  let pin = assignment.revision_pin()
  catalog_record("runner-assignment", [
    pin.project_id().value(),
    pin.revision().value().to_string(),
    pin.document_digest().to_hex(),
    assignment.preset_id(),
    assignment.deployment_id(),
    assignment.task_binding_id(),
    assignment.protocol_role_binding_id(),
    assignment.runner_id().value(),
    assignment.backend_id().value(),
  ])
}

///|
fn catalog_record(kind : String, fields : ArrayView[String]) -> String {
  let builder = StringBuilder::new()
  write_catalog_field(builder, kind)
  write_catalog_field(builder, fields.length().to_string())
  for field in fields {
    write_catalog_field(builder, field)
  }
  builder.to_string()
}

///|
fn write_catalog_field(builder : StringBuilder, value : String) -> Unit {
  builder.write_string(value.length().to_string())
  builder.write_char(':')
  builder.write_string(value)
  builder.write_char(';')
}

///|
fn ensure_unique_object_registrations(
  values : ArrayView[ObjectContractRegistration],
) -> Unit raise ProjectCompilationError {
  ensure_unique_catalog_strings(
    "object contract",
    values.map(value => value.requirement_id()),
  )
}

///|
fn ensure_unique_protocol_registrations(
  values : ArrayView[ProtocolRegistration],
) -> Unit raise ProjectCompilationError {
  ensure_unique_catalog_strings(
    "protocol",
    values.map(value => value.requirement_id()),
  )
}

///|
fn ensure_unique_profile_offers(
  values : ArrayView[ProfileOffer],
) -> Unit raise ProjectCompilationError {
  ensure_unique_catalog_strings(
    "profile",
    values.map(value => value.profile_id()),
  )
}

///|
fn ensure_unique_manifest_offers(
  values : ArrayView[ProviderManifestOffer],
) -> Unit raise ProjectCompilationError {
  for index, value in values {
    for other_index in (index + 1)..<values.length() {
      let other = values[other_index]
      if value.provider_id() == other.provider_id() &&
        value.manifest_id() == other.manifest_id() {
        raise DuplicateRegistration(
          "provider manifest",
          catalog_record("provider-manifest-identity", [
            value.provider_id().value(),
            value.manifest_id().value(),
          ]),
        )
      }
    }
  }
}

///|
fn ensure_unique_backend_offers(
  values : ArrayView[BackendOffer],
) -> Unit raise ProjectCompilationError {
  ensure_unique_catalog_strings(
    "backend",
    values.map(value => value.backend_id().value()),
  )
}

///|
fn ensure_unique_runner_offers(
  values : ArrayView[RunnerOffer],
) -> Unit raise ProjectCompilationError {
  ensure_unique_catalog_strings(
    "runner",
    values.map(value => value.runner_id().value()),
  )
}

///|
fn ensure_unique_runner_assignments(
  values : ArrayView[RunnerAssignmentOffer],
) -> Unit raise ProjectCompilationError {
  let keys = values.map(assignment => runner_assignment_key(assignment))
  for index, key in keys {
    for other_index in (index + 1)..<keys.length() {
      if key == keys[other_index] {
        raise DuplicateRegistration("runner assignment", key)
      }
    }
  }
}

///|
fn runner_assignment_key(assignment : RunnerAssignmentOffer) -> String {
  let pin = assignment.revision_pin()
  let builder = StringBuilder::new()
  for
    field in [
      pin.project_id().value(),
      pin.revision().value().to_string(),
      pin.document_digest().to_hex(),
      assignment.preset_id(),
      assignment.deployment_id(),
      assignment.task_binding_id(),
      assignment.protocol_role_binding_id(),
      assignment.backend_id().value(),
    ] {
    write_catalog_field(builder, field)
  }
  builder.to_string()
}

///|
fn ensure_unique_catalog_strings(
  kind : String,
  values : ArrayView[String],
) -> Unit raise ProjectCompilationError {
  for index, value in values {
    validate_catalog_identity(kind, value)
    for other_index in (index + 1)..<values.length() {
      if value == values[other_index] {
        raise DuplicateRegistration(kind, value)
      }
    }
  }
}

///|
fn ensure_unique_modes(
  values : ArrayView[@model.RunMode],
) -> Unit raise ProjectCompilationError {
  for index, value in values {
    for other_index in (index + 1)..<values.length() {
      if value == values[other_index] {
        raise DuplicateRegistration("runner mode", value.label())
      }
    }
  }
}

///|
fn ensure_unique_targets(
  values : ArrayView[@model.RunTarget],
) -> Unit raise ProjectCompilationError {
  for index, value in values {
    for other_index in (index + 1)..<values.length() {
      if value == values[other_index] {
        raise DuplicateRegistration("runner target", value.label())
      }
    }
  }
}

///|
fn validate_catalog_identity(
  kind : String,
  value : String,
) -> Unit raise ProjectCompilationError {
  if value.is_empty() || value.length() > 256 {
    raise InvalidCatalog(kind + " identity is invalid")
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
      raise InvalidCatalog(kind + " identity is invalid")
    }
  }
}

///|
fn validate_catalog_digest(
  kind : String,
  value : String,
) -> Unit raise ProjectCompilationError {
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
fn compare_catalog_text(left : String, right : String) -> Int {
  if left < right {
    1
  } else if left > right {
    -1
  } else {
    0
  }
}

///|
fn bool_text(value : Bool) -> String {
  if value {
    "true"
  } else {
    "false"
  }
}
