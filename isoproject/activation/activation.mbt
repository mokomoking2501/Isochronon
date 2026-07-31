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
  OpenInterface
  TransmitFrames
  MutateDevice
  InjectLiveFault
} derive(Eq, Debug)

///|
pub fn OperationEffect::label(self : OperationEffect) -> String {
  match self {
    OpenInterface => "open-interface"
    TransmitFrames => "transmit-frames"
    MutateDevice => "mutate-device"
    InjectLiveFault => "inject-live-fault"
  }
}

///|
pub(all) enum OperationSubjectKind {
  RunnerExecutionSubject
  CommissioningActionSubject
} derive(Eq, Debug)

///|
pub struct OperationSubject {
  priv kind : OperationSubjectKind
  priv runner_ids : Array[@model.RunnerId]
  priv action_id : String
} derive(Eq, Debug)

///|
pub fn OperationSubject::runner_execution(
  runner_ids : Array[@model.RunnerId],
) -> OperationSubject raise ProjectCompilationError {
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
  { kind: RunnerExecutionSubject, runner_ids: copied, action_id: "" }
}

///|
pub fn OperationSubject::commissioning_action(
  action_id : String,
) -> OperationSubject raise ProjectCompilationError {
  validate_catalog_identity("commissioning action", action_id)
  { kind: CommissioningActionSubject, runner_ids: [], action_id }
}

///|
pub fn OperationSubject::kind(self : OperationSubject) -> OperationSubjectKind {
  self.kind
}

///|
pub fn OperationSubject::runner_ids(
  self : OperationSubject,
) -> Array[@model.RunnerId] {
  self.runner_ids.copy()
}

///|
pub fn OperationSubject::action_id(self : OperationSubject) -> String? {
  match self.kind {
    CommissioningActionSubject => Some(self.action_id)
    RunnerExecutionSubject => None
  }
}

///|
pub fn OperationSubject::canonical_label(self : OperationSubject) -> String {
  match self.kind {
    RunnerExecutionSubject =>
      "runner-execution:" +
      self.runner_ids.map(runner => runner.value()).join(",")
    CommissioningActionSubject => "commissioning-action:" + self.action_id
  }
}

///|
pub struct OperationPermit {
  priv activated_pin : ActivatedRevisionPin
  priv backend_id : @model.BackendId
  priv subject : OperationSubject
  priv target : String
  priv effect : OperationEffect
  priv expires_at_ns : Int64
  priv nonce : String
}

///|
pub fn OperationPermit::new(
  activated_pin~ : ActivatedRevisionPin,
  backend_id~ : @model.BackendId,
  subject~ : OperationSubject,
  target~ : String,
  effect~ : OperationEffect,
  expires_at_ns~ : Int64,
  nonce~ : String,
) -> OperationPermit raise ProjectCompilationError {
  if target.is_empty() || nonce.is_empty() || expires_at_ns <= 0L {
    raise InvalidCatalog("operation permit fields are invalid")
  }
  { activated_pin, backend_id, subject, target, effect, expires_at_ns, nonce }
}

///|
pub fn OperationPermit::activated_pin(
  self : OperationPermit,
) -> ActivatedRevisionPin {
  self.activated_pin
}

///|
pub fn OperationPermit::backend_id(self : OperationPermit) -> @model.BackendId {
  self.backend_id
}

///|
pub fn OperationPermit::subject(self : OperationPermit) -> OperationSubject {
  self.subject
}

///|
pub fn OperationPermit::target(self : OperationPermit) -> String {
  self.target
}

///|
pub fn OperationPermit::effect(self : OperationPermit) -> OperationEffect {
  self.effect
}

///|
pub fn OperationPermit::expires_at_ns(self : OperationPermit) -> Int64 {
  self.expires_at_ns
}

///|
pub fn OperationPermit::nonce(self : OperationPermit) -> String {
  self.nonce
}

///|
pub struct RuntimeAvailability {
  priv composition_pin : BackendCompositionPin
  priv backend_ids : Array[@model.BackendId]
  priv runner_ids : Array[@model.RunnerId]
  priv service_budget : @model.RunBudget
  priv evidence : @model.RequiredEvidenceLevel
}

///|
pub fn RuntimeAvailability::new(
  composition_pin~ : BackendCompositionPin,
  backend_ids~ : Array[@model.BackendId],
  runner_ids~ : Array[@model.RunnerId],
  service_budget~ : @model.RunBudget,
  evidence~ : @model.RequiredEvidenceLevel,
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
    evidence,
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
pub fn RuntimeAvailability::evidence(
  self : RuntimeAvailability,
) -> @model.RequiredEvidenceLevel {
  self.evidence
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
  priv permit : OperationPermit?
}

///|
pub fn promote_runnable_revision(
  activated : ActivatedProjectRevision,
  availability : RuntimeAvailability,
  now_ns~ : Int64,
  permit? : OperationPermit,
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
  if availability.evidence().rank() < plan.required_evidence().rank() {
    raise RuntimeUnavailable("runtime evidence level is below project policy")
  }
  let selected_permit = if plan.mode() == @model.Native {
    match permit {
      None => raise PermitRequired
      Some(value) => {
        validate_operation_permit(activated, plan, value, now_ns)
        Some(value)
      }
    }
  } else {
    None
  }
  let pin = runnable_revision_pin(activated.pin(), plan, selected_permit)
  { pin, activated, permit: selected_permit }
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
pub fn RunnableRevision::permit(self : RunnableRevision) -> OperationPermit? {
  self.permit
}

///|
fn validate_operation_permit(
  activated : ActivatedProjectRevision,
  plan : RunProfilePlan,
  permit : OperationPermit,
  now_ns : Int64,
) -> Unit raise ProjectCompilationError {
  if !permit.activated_pin().equals(activated.pin()) ||
    permit.backend_id() != plan.backend_id() ||
    permit.subject() !=
    OperationSubject::runner_execution(activated_runner_ids(activated)) ||
    permit.target() != plan.target().label() ||
    permit.effect() != OpenInterface {
    raise PermitMismatch
  }
  if permit.expires_at_ns() <= now_ns {
    raise PermitExpired
  }
}

///|
/// Validate a permit for a provider-owned commissioning action. Commissioning
/// remains tied to the immutable activated revision, but is not promoted into
/// its RunProfilePlan runner set.
pub fn validate_commissioning_operation_permit(
  activated~ : ActivatedProjectRevision,
  permit~ : OperationPermit,
  action_id~ : String,
  target~ : String,
  effect~ : OperationEffect,
  now_ns~ : Int64,
) -> Unit raise ProjectCompilationError {
  let expected_subject = OperationSubject::commissioning_action(action_id)
  if !permit.activated_pin().equals(activated.pin()) ||
    permit.backend_id() != activated.plan().backend_id() ||
    permit.subject() != expected_subject ||
    permit.target() != target ||
    permit.effect() != effect {
    raise PermitMismatch
  }
  if permit.expires_at_ns() <= now_ns {
    raise PermitExpired
  }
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
  permit : OperationPermit?,
) -> RunnableRevisionPin {
  let builder = StringBuilder::new()
  write_inspection_field(builder, activated.digest_hex())
  write_inspection_field(builder, plan.digest_hex())
  match permit {
    Some(value) => {
      write_inspection_field(builder, value.effect().label())
      write_inspection_field(builder, value.subject().canonical_label())
      write_inspection_field(builder, value.target())
      write_inspection_field(builder, value.expires_at_ns().to_string())
      write_inspection_field(builder, value.nonce())
    }
    None => write_inspection_field(builder, "no-external-effect")
  }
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
