///|
/// Activation and runnable promotion over one immutable ProjectInspection.

///|
enum ActivatedRevisionContentDomain {
  ActivatedRevisionContent
}

///|
impl @isocontent.ContentDomain for ActivatedRevisionContentDomain with fn separator(
  _self,
) {
  "isochronon.activated-project-revision"
}

///|
pub struct ActivatedRevisionPin {
  priv revision_pin : @document.ProjectRevisionPin
  priv composition_pin : BackendCompositionPin
  priv inspection_digest : String
  priv digest : @isocontent.ContentDigest[ActivatedRevisionContentDomain]
}

///|
pub fn ActivatedRevisionPin::revision_pin(
  self : ActivatedRevisionPin,
) -> @document.ProjectRevisionPin {
  self.revision_pin
}

///|
pub fn ActivatedRevisionPin::composition_pin(
  self : ActivatedRevisionPin,
) -> BackendCompositionPin {
  self.composition_pin
}

///|
pub fn ActivatedRevisionPin::inspection_digest(
  self : ActivatedRevisionPin,
) -> String {
  self.inspection_digest
}

///|
pub fn ActivatedRevisionPin::digest_hex(self : ActivatedRevisionPin) -> String {
  self.digest.to_hex()
}

///|
pub fn ActivatedRevisionPin::equals(
  self : ActivatedRevisionPin,
  other : ActivatedRevisionPin,
) -> Bool {
  self.revision_pin.project_id() == other.revision_pin.project_id() &&
  self.revision_pin.revision().value() == other.revision_pin.revision().value() &&
  self.revision_pin.document_digest().to_hex() ==
  other.revision_pin.document_digest().to_hex() &&
  self.composition_pin.equals(other.composition_pin) &&
  self.inspection_digest == other.inspection_digest &&
  self.digest.to_hex() == other.digest.to_hex()
}

///|
/// Terminal runner selection bound to one activated revision and plan.
pub struct RunnerAssignment {
  priv activated_pin : ActivatedRevisionPin
  priv run_profile_plan_digest : String
  priv resolved_link : ResolvedLinkPlan
  priv resolved_runner : ResolvedRunnerAssignment
}

///|
pub fn RunnerAssignment::activated_pin(
  self : RunnerAssignment,
) -> ActivatedRevisionPin {
  self.activated_pin
}

///|
pub fn RunnerAssignment::run_profile_plan_digest(
  self : RunnerAssignment,
) -> String {
  self.run_profile_plan_digest
}

///|
pub fn RunnerAssignment::resolved_link(
  self : RunnerAssignment,
) -> ResolvedLinkPlan {
  self.resolved_link
}

///|
pub fn RunnerAssignment::deployment_id(self : RunnerAssignment) -> String {
  self.resolved_runner.deployment_id()
}

///|
pub fn RunnerAssignment::task_binding_id(self : RunnerAssignment) -> String {
  self.resolved_runner.task_binding_id()
}

///|
pub fn RunnerAssignment::protocol_role_binding_id(
  self : RunnerAssignment,
) -> String {
  self.resolved_runner.protocol_role_binding_id()
}

///|
pub fn RunnerAssignment::provider_id(
  self : RunnerAssignment,
) -> @model.ProviderId {
  self.resolved_runner.provider_id()
}

///|
pub fn RunnerAssignment::runner_id(self : RunnerAssignment) -> @model.RunnerId {
  self.resolved_runner.runner_id()
}

///|
pub fn RunnerAssignment::backend_id(
  self : RunnerAssignment,
) -> @model.BackendId {
  self.resolved_runner.backend_id()
}

///|
pub struct ActivatedProjectRevision {
  priv pin : ActivatedRevisionPin
  priv inspection : ProjectInspection
  priv plan : RunProfilePlan
  priv runner_assignments : Array[RunnerAssignment]
}

///|
pub fn activate_project(
  inspection : ProjectInspection,
) -> ActivatedProjectRevision raise ProjectCompilationError {
  if !inspection.passes() {
    raise InspectionRejected(inspection.rejections().length())
  }
  let plan = match inspection.plan() {
    Some(value) => value
    None => raise InspectionRejected(1)
  }
  let pin = activated_revision_pin(inspection, plan)
  let runner_assignments = bind_activated_runner_assignments(
    pin, inspection, plan,
  )
  { pin, inspection, plan, runner_assignments }
}

///|
pub fn ActivatedProjectRevision::pin(
  self : ActivatedProjectRevision,
) -> ActivatedRevisionPin {
  self.pin
}

///|
pub fn ActivatedProjectRevision::inspection(
  self : ActivatedProjectRevision,
) -> ProjectInspection {
  self.inspection
}

///|
pub fn ActivatedProjectRevision::plan(
  self : ActivatedProjectRevision,
) -> RunProfilePlan {
  self.plan
}

///|
pub fn ActivatedProjectRevision::runner_assignments(
  self : ActivatedProjectRevision,
) -> Array[RunnerAssignment] {
  self.runner_assignments.copy()
}

///|
/// Process-local active revision holder.
///
/// This is deliberately not a persistent port. `replace` validates the whole
/// candidate before changing the active value, while already-created
/// `RunnableRevision` values continue to retain their original immutable pin.
pub struct ProjectActivationSlot {
  priv mut active : ActivatedProjectRevision?
}

///|
pub fn ProjectActivationSlot::new() -> ProjectActivationSlot {
  { active: None }
}

///|
pub fn ProjectActivationSlot::active(
  self : ProjectActivationSlot,
) -> ActivatedProjectRevision? {
  self.active
}

///|
pub fn ProjectActivationSlot::replace(
  self : ProjectActivationSlot,
  inspection : ProjectInspection,
) -> ActivatedProjectRevision raise ProjectCompilationError {
  let candidate = activate_project(inspection)
  self.active = Some(candidate)
  candidate
}

///|
pub(all) enum OperationEffect {
  OpenExternalInterface
  TransmitExternalData
  MutateVolatileExternalState
  MutatePersistentExternalState
  DrivePhysicalOutput
  InjectPhysicalFault
} derive(Eq, Debug)

///|
pub fn OperationEffect::label(self : OperationEffect) -> String {
  match self {
    OpenExternalInterface => "open-external-interface"
    TransmitExternalData => "transmit-external-data"
    MutateVolatileExternalState => "mutate-volatile-external-state"
    MutatePersistentExternalState => "mutate-persistent-external-state"
    DrivePhysicalOutput => "drive-physical-output"
    InjectPhysicalFault => "inject-physical-fault"
  }
}

///|
pub(all) enum RunPermitSubjectKind {
  RunnerExecutionSubject
  ProviderOperationSubject
} derive(Eq, Debug)

///|
pub struct RunPermitSubject {
  priv kind : RunPermitSubjectKind
  priv runner_ids : Array[@model.RunnerId]
  priv operation_id : String
} derive(Eq, Debug)

///|
pub fn RunPermitSubject::runner_execution(
  runner_ids : Array[@model.RunnerId],
) -> RunPermitSubject raise ProjectCompilationError {
  if runner_ids.is_empty() {
    raise InvalidCatalog("runner execution subject must not be empty")
  }
  let copied = runner_ids.copy()
  copied.sort_by((left, right) => {
    compare_inspection_text(left.value(), right.value())
  })
  for index, runner in copied {
    for other_index in (index + 1)..<copied.length() {
      if runner == copied[other_index] {
        raise DuplicateRegistration("operation permit runner", runner.value())
      }
    }
  }
  { kind: RunnerExecutionSubject, runner_ids: copied, operation_id: "" }
}

///|
pub fn RunPermitSubject::provider_operation(
  operation_id : String,
) -> RunPermitSubject raise ProjectCompilationError {
  validate_catalog_identity("provider operation", operation_id)
  { kind: ProviderOperationSubject, runner_ids: [], operation_id }
}

///|
pub fn RunPermitSubject::kind(self : RunPermitSubject) -> RunPermitSubjectKind {
  self.kind
}

///|
pub fn RunPermitSubject::runner_ids(
  self : RunPermitSubject,
) -> Array[@model.RunnerId] {
  self.runner_ids.copy()
}

///|
pub fn RunPermitSubject::operation_id(self : RunPermitSubject) -> String? {
  match self.kind {
    ProviderOperationSubject => Some(self.operation_id)
    RunnerExecutionSubject => None
  }
}

///|
pub fn RunPermitSubject::canonical_label(self : RunPermitSubject) -> String {
  match self.kind {
    RunnerExecutionSubject =>
      "runner-execution:" +
      self.runner_ids.map(runner => runner.value()).join(",")
    ProviderOperationSubject => "provider-operation:" + self.operation_id
  }
}

///|
priv enum RunPermitContentDomain {
  RunPermitContent
}

///|
impl @isocontent.ContentDomain for RunPermitContentDomain with fn separator(
  _self,
) {
  "isochronon.run-permit"
}

///|
pub struct RunPermit {
  priv purpose : @isoassurance.RunPurpose
  priv activated_pin : ActivatedRevisionPin
  priv runnable_digest : String?
  priv backend_id : @model.BackendId
  priv subject : RunPermitSubject
  priv resolved_backend_binding_digest : String
  priv run_configuration_digest : String
  priv target_identity : String
  priv effects : Array[OperationEffect]
  priv expires_at_ns : Int64
  priv nonce : String
  priv digest : @isocontent.ContentDigest[RunPermitContentDomain]
  priv mut consumed : Bool
}

///|
pub fn RunPermit::new(
  purpose~ : @isoassurance.RunPurpose,
  activated_pin~ : ActivatedRevisionPin,
  runnable_digest? : String,
  backend_id~ : @model.BackendId,
  subject~ : RunPermitSubject,
  resolved_backend_binding_digest~ : String,
  run_configuration_digest~ : String,
  target_identity~ : String,
  effects~ : Array[OperationEffect],
  expires_at_ns~ : Int64,
  nonce~ : String,
) -> RunPermit raise ProjectCompilationError {
  validate_catalog_identity("run permit target", target_identity)
  validate_catalog_identity("run permit nonce", nonce)
  validate_catalog_digest(
    "resolved backend binding", resolved_backend_binding_digest,
  )
  validate_catalog_digest("run configuration", run_configuration_digest)
  match runnable_digest {
    Some(value) => validate_catalog_digest("runnable revision", value)
    None =>
      raise InvalidCatalog(
        "run permit requires one exact runnable revision digest",
      )
  }
  if effects.is_empty() || expires_at_ns <= 0L {
    raise InvalidCatalog("run permit effects and expiry are invalid")
  }
  let sorted_effects = effects.copy()
  sorted_effects.sort_by((left, right) => {
    compare_inspection_text(left.label(), right.label())
  })
  for index in 1..<sorted_effects.length() {
    if sorted_effects[index - 1] == sorted_effects[index] {
      raise DuplicateRegistration(
        "run permit effect",
        sorted_effects[index].label(),
      )
    }
  }
  let builder = StringBuilder::new()
  write_inspection_field(builder, "isochronon.run-permit.v1")
  write_inspection_field(builder, purpose.label())
  write_inspection_field(builder, activated_pin.digest_hex())
  write_inspection_field(
    builder,
    match runnable_digest {
      Some(value) => value
      None => "none"
    },
  )
  write_inspection_field(builder, backend_id.value())
  write_inspection_field(builder, subject.canonical_label())
  write_inspection_field(builder, resolved_backend_binding_digest)
  write_inspection_field(builder, run_configuration_digest)
  write_inspection_field(builder, target_identity)
  for effect in sorted_effects {
    write_inspection_field(builder, effect.label())
  }
  write_inspection_field(builder, expires_at_ns.to_string())
  write_inspection_field(builder, nonce)
  let content = try! @isocontent.CanonicalBytes::new(
    RunPermitContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  {
    purpose,
    activated_pin,
    runnable_digest,
    backend_id,
    subject,
    resolved_backend_binding_digest,
    run_configuration_digest,
    target_identity,
    effects: sorted_effects,
    expires_at_ns,
    nonce,
    digest: content.digest(),
    consumed: false,
  }
}

///|
pub fn RunPermit::purpose(self : RunPermit) -> @isoassurance.RunPurpose {
  self.purpose
}

///|
pub fn RunPermit::activated_pin(self : RunPermit) -> ActivatedRevisionPin {
  self.activated_pin
}

///|
pub fn RunPermit::runnable_digest(self : RunPermit) -> String? {
  self.runnable_digest
}

///|
pub fn RunPermit::backend_id(self : RunPermit) -> @model.BackendId {
  self.backend_id
}

///|
pub fn RunPermit::subject(self : RunPermit) -> RunPermitSubject {
  self.subject
}

///|
pub fn RunPermit::resolved_backend_binding_digest(self : RunPermit) -> String {
  self.resolved_backend_binding_digest
}

///|
pub fn RunPermit::run_configuration_digest(self : RunPermit) -> String {
  self.run_configuration_digest
}

///|
pub fn RunPermit::target_identity(self : RunPermit) -> String {
  self.target_identity
}

///|
pub fn RunPermit::effects(self : RunPermit) -> Array[OperationEffect] {
  self.effects.copy()
}

///|
pub fn RunPermit::expires_at_ns(self : RunPermit) -> Int64 {
  self.expires_at_ns
}

///|
pub fn RunPermit::nonce(self : RunPermit) -> String {
  self.nonce
}

///|
pub fn RunPermit::digest_hex(self : RunPermit) -> String {
  self.digest.to_hex()
}

///|
pub fn RunPermit::is_consumed(self : RunPermit) -> Bool {
  self.consumed
}

///|
pub struct ConsumedRunPermit {
  priv permit_digest : String
  priv purpose : @isoassurance.RunPurpose
  priv activated_pin : ActivatedRevisionPin
  priv runnable_digest : String
  priv backend_id : @model.BackendId
  priv subject : RunPermitSubject
  priv resolved_backend_binding_digest : String
  priv run_configuration_digest : String
  priv target_identity : String
  priv effects : Array[OperationEffect]
  priv nonce : String
}

///|
pub fn ConsumedRunPermit::permit_digest(self : ConsumedRunPermit) -> String {
  self.permit_digest
}

///|
pub fn ConsumedRunPermit::purpose(
  self : ConsumedRunPermit,
) -> @isoassurance.RunPurpose {
  self.purpose
}

///|
pub fn ConsumedRunPermit::activated_pin(
  self : ConsumedRunPermit,
) -> ActivatedRevisionPin {
  self.activated_pin
}

///|
pub fn ConsumedRunPermit::runnable_digest(self : ConsumedRunPermit) -> String {
  self.runnable_digest
}

///|
pub fn ConsumedRunPermit::backend_id(
  self : ConsumedRunPermit,
) -> @model.BackendId {
  self.backend_id
}

///|
pub fn ConsumedRunPermit::subject(self : ConsumedRunPermit) -> RunPermitSubject {
  self.subject
}

///|
pub fn ConsumedRunPermit::resolved_backend_binding_digest(
  self : ConsumedRunPermit,
) -> String {
  self.resolved_backend_binding_digest
}

///|
pub fn ConsumedRunPermit::run_configuration_digest(
  self : ConsumedRunPermit,
) -> String {
  self.run_configuration_digest
}

///|
pub fn ConsumedRunPermit::target_identity(self : ConsumedRunPermit) -> String {
  self.target_identity
}

///|
pub fn ConsumedRunPermit::effects(
  self : ConsumedRunPermit,
) -> Array[OperationEffect] {
  self.effects.copy()
}

///|
pub fn ConsumedRunPermit::nonce(self : ConsumedRunPermit) -> String {
  self.nonce
}

///|
pub fn RunPermit::consume_for_provider_operation(
  self : RunPermit,
  purpose~ : @isoassurance.RunPurpose,
  runnable~ : RunnableRevision,
  operation_id~ : String,
  backend_id~ : @model.BackendId,
  resolved_backend_binding_digest~ : String,
  run_configuration_digest~ : String,
  target_identity~ : String,
  effects~ : Array[OperationEffect],
  now_ns~ : Int64,
) -> ConsumedRunPermit raise ProjectCompilationError {
  self.consume_exact(
    purpose~,
    activated_pin=runnable.activated().pin(),
    runnable_digest=Some(runnable.pin().digest_hex()),
    subject=RunPermitSubject::provider_operation(operation_id),
    backend_id~,
    resolved_backend_binding_digest~,
    run_configuration_digest~,
    target_identity~,
    effects~,
    now_ns~,
  )
}

///|
/// Checks the exact provider-operation admission tuple without consuming the
/// permit. This lets an application validate first, acquire its cooperative
/// interface lease, and then consume without opening the backend in between.
pub fn RunPermit::validate_for_provider_operation(
  self : RunPermit,
  purpose~ : @isoassurance.RunPurpose,
  runnable~ : RunnableRevision,
  operation_id~ : String,
  backend_id~ : @model.BackendId,
  resolved_backend_binding_digest~ : String,
  run_configuration_digest~ : String,
  target_identity~ : String,
  effects~ : Array[OperationEffect],
  now_ns~ : Int64,
) -> Unit raise ProjectCompilationError {
  self.validate_exact(
    purpose~,
    activated_pin=runnable.activated().pin(),
    runnable_digest=Some(runnable.pin().digest_hex()),
    subject=RunPermitSubject::provider_operation(operation_id),
    backend_id~,
    resolved_backend_binding_digest~,
    run_configuration_digest~,
    target_identity~,
    effects~,
    now_ns~,
  )
}

///|
pub fn RunPermit::consume_for_runner_execution(
  self : RunPermit,
  purpose~ : @isoassurance.RunPurpose,
  runnable~ : RunnableRevision,
  runner_ids~ : Array[@model.RunnerId],
  backend_id~ : @model.BackendId,
  resolved_backend_binding_digest~ : String,
  run_configuration_digest~ : String,
  target_identity~ : String,
  effects~ : Array[OperationEffect],
  now_ns~ : Int64,
) -> ConsumedRunPermit raise ProjectCompilationError {
  self.consume_exact(
    purpose~,
    activated_pin=runnable.activated().pin(),
    runnable_digest=Some(runnable.pin().digest_hex()),
    subject=RunPermitSubject::runner_execution(runner_ids),
    backend_id~,
    resolved_backend_binding_digest~,
    run_configuration_digest~,
    target_identity~,
    effects~,
    now_ns~,
  )
}

///|
fn RunPermit::consume_exact(
  self : RunPermit,
  purpose~ : @isoassurance.RunPurpose,
  activated_pin~ : ActivatedRevisionPin,
  runnable_digest~ : String?,
  subject~ : RunPermitSubject,
  backend_id~ : @model.BackendId,
  resolved_backend_binding_digest~ : String,
  run_configuration_digest~ : String,
  target_identity~ : String,
  effects~ : Array[OperationEffect],
  now_ns~ : Int64,
) -> ConsumedRunPermit raise ProjectCompilationError {
  self.validate_exact(
    purpose~,
    activated_pin~,
    runnable_digest~,
    subject~,
    backend_id~,
    resolved_backend_binding_digest~,
    run_configuration_digest~,
    target_identity~,
    effects~,
    now_ns~,
  )
  guard runnable_digest is Some(exact_runnable_digest) else {
    raise RunPermitMismatch
  }
  self.consumed = true
  {
    permit_digest: self.digest.to_hex(),
    purpose: self.purpose,
    activated_pin: self.activated_pin,
    runnable_digest: exact_runnable_digest,
    backend_id: self.backend_id,
    subject: self.subject,
    resolved_backend_binding_digest: self.resolved_backend_binding_digest,
    run_configuration_digest: self.run_configuration_digest,
    target_identity: self.target_identity,
    effects: self.effects.copy(),
    nonce: self.nonce,
  }
}

///|
fn RunPermit::validate_exact(
  self : RunPermit,
  purpose~ : @isoassurance.RunPurpose,
  activated_pin~ : ActivatedRevisionPin,
  runnable_digest~ : String?,
  subject~ : RunPermitSubject,
  backend_id~ : @model.BackendId,
  resolved_backend_binding_digest~ : String,
  run_configuration_digest~ : String,
  target_identity~ : String,
  effects~ : Array[OperationEffect],
  now_ns~ : Int64,
) -> Unit raise ProjectCompilationError {
  if self.consumed {
    raise RunPermitConsumed
  }
  let sorted_effects = effects.copy()
  sorted_effects.sort_by((left, right) => {
    compare_inspection_text(left.label(), right.label())
  })
  if self.purpose != purpose ||
    !self.activated_pin.equals(activated_pin) ||
    self.runnable_digest != runnable_digest ||
    self.backend_id != backend_id ||
    self.subject != subject ||
    self.resolved_backend_binding_digest != resolved_backend_binding_digest ||
    self.run_configuration_digest != run_configuration_digest ||
    self.target_identity != target_identity ||
    self.effects != sorted_effects {
    raise RunPermitMismatch
  }
  if self.expires_at_ns <= now_ns {
    raise RunPermitExpired
  }
  if now_ns < 0L {
    raise RunPermitMismatch
  }
}

///|
pub struct RuntimeAvailability {
  priv composition_pin : BackendCompositionPin
  priv backend_ids : Array[@model.BackendId]
  priv runner_ids : Array[@model.RunnerId]
  priv service_budget : @model.RunBudget
}

///|
pub fn RuntimeAvailability::new(
  composition_pin~ : BackendCompositionPin,
  backend_ids~ : Array[@model.BackendId],
  runner_ids~ : Array[@model.RunnerId],
  service_budget~ : @model.RunBudget,
) -> RuntimeAvailability raise ProjectCompilationError {
  if backend_ids.is_empty() {
    raise InvalidCatalog(
      "runtime availability requires at least one backend id",
    )
  }
  ensure_unique_typed_backend_ids(backend_ids)
  ensure_unique_typed_runner_ids(runner_ids)
  {
    composition_pin,
    backend_ids: backend_ids.copy(),
    runner_ids: runner_ids.copy(),
    service_budget,
  }
}

///|
pub fn RuntimeAvailability::composition_pin(
  self : RuntimeAvailability,
) -> BackendCompositionPin {
  self.composition_pin
}

///|
pub fn RuntimeAvailability::backend_ids(
  self : RuntimeAvailability,
) -> Array[@model.BackendId] {
  self.backend_ids.copy()
}

///|
pub fn RuntimeAvailability::runner_ids(
  self : RuntimeAvailability,
) -> Array[@model.RunnerId] {
  self.runner_ids.copy()
}

///|
pub fn RuntimeAvailability::service_budget(
  self : RuntimeAvailability,
) -> @model.RunBudget {
  self.service_budget
}

///|
enum RunnableRevisionContentDomain {
  RunnableRevisionContent
}

///|
impl @isocontent.ContentDomain for RunnableRevisionContentDomain with fn separator(
  _self,
) {
  "isochronon.runnable-project-revision"
}

///|
pub struct RunnableRevisionPin {
  priv activated_pin : ActivatedRevisionPin
  priv digest : @isocontent.ContentDigest[RunnableRevisionContentDomain]
}

///|
pub fn RunnableRevisionPin::activated_pin(
  self : RunnableRevisionPin,
) -> ActivatedRevisionPin {
  self.activated_pin
}

///|
pub fn RunnableRevisionPin::digest_hex(self : RunnableRevisionPin) -> String {
  self.digest.to_hex()
}

///|
pub struct RunnableRevision {
  priv pin : RunnableRevisionPin
  priv activated : ActivatedProjectRevision
}

///|
pub fn promote_runnable_revision(
  activated : ActivatedProjectRevision,
  availability : RuntimeAvailability,
  now_ns~ : Int64,
) -> RunnableRevision raise ProjectCompilationError {
  if now_ns < 0L {
    raise InvalidCatalog("runtime availability time must not be negative")
  }
  let plan = activated.plan()
  if !activated.pin().composition_pin().equals(availability.composition_pin()) {
    raise CompositionChanged
  }
  if !availability.backend_ids().contains(plan.backend_id()) {
    raise RuntimeUnavailable("selected backend registration is unavailable")
  }
  for runner in activated_runner_ids(activated) {
    if !availability.runner_ids().contains(runner) {
      raise RuntimeUnavailable(
        "selected runner registration is unavailable: " + runner.value(),
      )
    }
  }
  if !budget_satisfies(availability.service_budget(), plan.resolved_budget()) {
    raise RuntimeUnavailable(
      "service budget cannot satisfy resolved run budget",
    )
  }
  let pin = runnable_revision_pin(activated.pin(), plan)
  { pin, activated }
}

///|
pub fn RunnableRevision::pin(self : RunnableRevision) -> RunnableRevisionPin {
  self.pin
}

///|
pub fn RunnableRevision::activated(
  self : RunnableRevision,
) -> ActivatedProjectRevision {
  self.activated
}

///|
fn activated_runner_ids(
  activated : ActivatedProjectRevision,
) -> Array[@model.RunnerId] {
  let runners : Array[@model.RunnerId] = []
  for assignment in activated.runner_assignments() {
    if !runners.contains(assignment.runner_id()) {
      runners.push(assignment.runner_id())
    }
  }
  runners.sort_by((left, right) => {
    compare_inspection_text(left.value(), right.value())
  })
  runners
}

///|
fn bind_activated_runner_assignments(
  activated_pin : ActivatedRevisionPin,
  inspection : ProjectInspection,
  plan : RunProfilePlan,
) -> Array[RunnerAssignment] raise ProjectCompilationError {
  let links = inspection.resolved_links()
  let assignments : Array[RunnerAssignment] = []
  for resolved_runner in inspection.runner_assignments() {
    let matching_links = links.filter(link => {
      link.deployment_id() == resolved_runner.deployment_id() &&
      link.task_binding_id() == resolved_runner.task_binding_id() &&
      link.backend_id() == resolved_runner.backend_id()
    })
    if matching_links.length() != 1 {
      raise InvalidCatalog(
        "resolved runner assignment requires one exact resolved link plan",
      )
    }
    assignments.push({
      activated_pin,
      run_profile_plan_digest: plan.digest_hex(),
      resolved_link: matching_links[0],
      resolved_runner,
    })
  }
  assignments
}

///|
fn activated_revision_pin(
  inspection : ProjectInspection,
  plan : RunProfilePlan,
) -> ActivatedRevisionPin {
  let builder = StringBuilder::new()
  write_inspection_field(
    builder,
    inspection.revision_pin().project_id().value(),
  )
  write_inspection_field(
    builder,
    inspection.revision_pin().revision().value().to_string(),
  )
  write_inspection_field(
    builder,
    inspection.revision_pin().document_digest().to_hex(),
  )
  write_inspection_field(
    builder,
    inspection.composition_pin().generation().to_string(),
  )
  write_inspection_field(builder, inspection.composition_pin().digest_hex())
  write_inspection_field(builder, inspection.digest_hex())
  write_inspection_field(builder, plan.digest_hex())
  let content = try! @isocontent.CanonicalBytes::new(
    ActivatedRevisionContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  {
    revision_pin: inspection.revision_pin(),
    composition_pin: inspection.composition_pin(),
    inspection_digest: inspection.digest_hex(),
    digest: content.digest(),
  }
}

///|
fn runnable_revision_pin(
  activated : ActivatedRevisionPin,
  plan : RunProfilePlan,
) -> RunnableRevisionPin {
  let builder = StringBuilder::new()
  write_inspection_field(builder, activated.digest_hex())
  write_inspection_field(builder, plan.digest_hex())
  write_inspection_field(builder, "authorization-deferred-to-run-admission")
  let content = try! @isocontent.CanonicalBytes::new(
    RunnableRevisionContent,
    schema_version=1,
    @utf8.encode(builder.to_string()),
  )
  { activated_pin: activated, digest: content.digest() }
}

///|
fn budget_satisfies(
  available : @model.RunBudget,
  required : @model.RunBudget,
) -> Bool {
  available.max_trace_events() >= required.max_trace_events() &&
  available.max_frames() >= required.max_frames() &&
  available.max_frame_octets() >= required.max_frame_octets() &&
  available.max_duration_ns() >= required.max_duration_ns()
}

///|
fn ensure_unique_typed_backend_ids(
  values : ArrayView[@model.BackendId],
) -> Unit raise ProjectCompilationError {
  for index, value in values {
    for other_index in (index + 1)..<values.length() {
      if value == values[other_index] {
        raise DuplicateRegistration("runtime backend", value.value())
      }
    }
  }
}

///|
fn ensure_unique_typed_runner_ids(
  values : ArrayView[@model.RunnerId],
) -> Unit raise ProjectCompilationError {
  for index, value in values {
    for other_index in (index + 1)..<values.length() {
      if value == values[other_index] {
        raise DuplicateRegistration("runtime runner", value.value())
      }
    }
  }
}
