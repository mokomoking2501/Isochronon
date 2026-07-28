///|
/// Opaque Link Session lifecycle and Run Epoch state machine.

///|
pub(all) enum DecoratorKind {
  RecordingDecorator
  FaultDecorator
  SessionBackend
} derive(Eq, Debug, Compare)

///|
pub struct DecoratorPipeline {
  priv stages : Array[DecoratorKind]
  priv digest : Int64
}

///|
pub fn DecoratorPipeline::plain() -> DecoratorPipeline {
  {
    stages: [SessionBackend],
    digest: decorator_pipeline_digest([SessionBackend]),
  }
}

///|
pub fn DecoratorPipeline::new(
  stages : Array[DecoratorKind],
) -> DecoratorPipeline raise SessionError {
  if stages.is_empty() ||
    stages.last() != Some(SessionBackend) ||
    stages.filter(fn(stage) { stage is SessionBackend }).length() != 1 ||
    has_duplicate_decorators(stages) {
    raise SessionError::InvalidLifecycle(
      "decorator order must be unique and terminate at SessionBackend",
    )
  }
  let owned_stages : Array[DecoratorKind] = []
  for stage in stages {
    owned_stages.push(stage)
  }
  { stages: owned_stages, digest: decorator_pipeline_digest(owned_stages) }
}

///|
pub fn DecoratorPipeline::stage_count(self : DecoratorPipeline) -> Int {
  self.stages.length()
}

///|
pub fn DecoratorPipeline::stage_at(
  self : DecoratorPipeline,
  index : Int,
) -> DecoratorKind? {
  if index < 0 || index >= self.stages.length() {
    None
  } else {
    Some(self.stages[index])
  }
}

///|
pub fn DecoratorPipeline::digest(self : DecoratorPipeline) -> Int64 {
  self.digest
}

///|
pub(all) enum RunExecution {
  OfflineRun
  LiveRun
} derive(Eq, Debug, Compare)

///|
pub struct RunResourceBudget {
  priv max_leases : Int
  priv max_in_flight : Int
}

///|
pub fn RunResourceBudget::new(
  max_leases~ : Int,
  max_in_flight~ : Int,
) -> RunResourceBudget raise SessionError {
  if max_leases <= 0 || max_in_flight <= 0 || max_in_flight > max_leases {
    raise SessionError::InvalidLifecycle("invalid Run Epoch resource budget")
  }
  { max_leases, max_in_flight }
}

///|
pub struct FaultPlanDigest {
  priv value : Int64
} derive(Eq, Debug, Compare)

///|
pub fn FaultPlanDigest::new(
  value : Int64,
) -> FaultPlanDigest raise SessionError {
  if value <= 0L {
    raise SessionError::InvalidLifecycle("fault plan digest must be positive")
  }
  { value, }
}

///|
pub fn FaultPlanDigest::value(self : FaultPlanDigest) -> Int64 {
  self.value
}

///|
pub struct FamilyFaultExecutorBinding {
  priv extension_id : String
  priv schema_version : Int
  priv capability_digest : Int64
} derive(Eq, Debug, Compare)

///|
pub fn FamilyFaultExecutorBinding::new(
  extension_id~ : String,
  schema_version~ : Int,
  capability_digest~ : Int64,
) -> FamilyFaultExecutorBinding raise SessionError {
  if extension_id == "" || schema_version <= 0 || capability_digest <= 0L {
    raise SessionError::InvalidLifecycle(
      "invalid family fault executor binding",
    )
  }
  { extension_id, schema_version, capability_digest }
}

///|
pub fn FamilyFaultExecutorBinding::extension_id(
  self : FamilyFaultExecutorBinding,
) -> String {
  self.extension_id
}

///|
pub fn FamilyFaultExecutorBinding::schema_version(
  self : FamilyFaultExecutorBinding,
) -> Int {
  self.schema_version
}

///|
pub fn FamilyFaultExecutorBinding::capability_digest(
  self : FamilyFaultExecutorBinding,
) -> Int64 {
  self.capability_digest
}

///|
pub struct FaultPlanBinding {
  priv digest : FaultPlanDigest
  priv required_mechanisms : Array[FaultMechanism]
  priv family_executors : Array[FamilyFaultExecutorBinding]
}

///|
pub fn FaultPlanBinding::new(
  digest~ : FaultPlanDigest,
  required_mechanisms~ : Array[FaultMechanism],
  family_executors? : Array[FamilyFaultExecutorBinding] = [],
) -> FaultPlanBinding raise SessionError {
  if (required_mechanisms.is_empty() && family_executors.is_empty()) ||
    has_duplicate_fault_mechanisms(required_mechanisms) ||
    has_duplicate_family_fault_executor_bindings(family_executors) {
    raise SessionError::InvalidLifecycle(
      "fault plan binding requires unique core or family mechanisms",
    )
  }
  {
    digest,
    required_mechanisms: canonical_fault_mechanisms(required_mechanisms),
    family_executors: canonical_family_fault_executor_bindings(family_executors),
  }
}

///|
pub fn FaultPlanBinding::digest(self : FaultPlanBinding) -> FaultPlanDigest {
  self.digest
}

///|
pub fn FaultPlanBinding::required_mechanism_count(
  self : FaultPlanBinding,
) -> Int {
  self.required_mechanisms.length()
}

///|
pub fn FaultPlanBinding::required_mechanism_at(
  self : FaultPlanBinding,
  index : Int,
) -> FaultMechanism? {
  if index < 0 || index >= self.required_mechanisms.length() {
    None
  } else {
    Some(self.required_mechanisms[index])
  }
}

///|
pub fn FaultPlanBinding::family_executor_count(self : FaultPlanBinding) -> Int {
  self.family_executors.length()
}

///|
pub fn FaultPlanBinding::family_executor_at(
  self : FaultPlanBinding,
  index : Int,
) -> FamilyFaultExecutorBinding? {
  if index < 0 || index >= self.family_executors.length() {
    None
  } else {
    Some(self.family_executors[index])
  }
}

///|
pub struct RunEpochConfig[D] {
  priv epoch_id : EpochId
  priv seed : Int
  priv started_at : @clock.Instant[D]
  priv decorator_pipeline : DecoratorPipeline
  priv fault_plan : FaultPlanBinding?
  priv recording_policy : RecordingPolicy
  priv resource_budget : RunResourceBudget
  priv execution : RunExecution
  priv backend_id : String
  priv endpoint : String
  priv config_digest : Int64
}

///|
pub fn[D] RunEpochConfig::new(
  epoch_id~ : EpochId,
  seed~ : Int,
  started_at~ : @clock.Instant[D],
  decorator_pipeline~ : DecoratorPipeline,
  fault_plan? : FaultPlanBinding,
  recording_policy~ : RecordingPolicy,
  resource_budget~ : RunResourceBudget,
  execution? : RunExecution = OfflineRun,
  backend_id? : String = "",
  endpoint? : String = "",
) -> RunEpochConfig[D] raise SessionError {
  if execution is LiveRun && (backend_id == "" || endpoint == "") {
    raise SessionError::PermissionDenied(
      "live Run Epoch requires an exact backend and endpoint",
    )
  }
  let has_fault_decorator = decorator_pipeline_contains(
    decorator_pipeline,
    FaultDecorator,
  )
  if has_fault_decorator != (fault_plan is Some(_)) {
    raise SessionError::InvalidLifecycle(
      "Fault decorator and FaultPlanBinding must be configured together",
    )
  }
  if !(recording_policy is DigestOnly) &&
    !decorator_pipeline_contains(decorator_pipeline, RecordingDecorator) {
    raise SessionError::InvalidLifecycle(
      "replayable or forensic recording requires Recording decorator",
    )
  }
  let config_digest = run_epoch_config_digest(
    epoch_id, seed, started_at, decorator_pipeline, fault_plan, recording_policy,
    resource_budget, execution, backend_id, endpoint,
  )
  {
    epoch_id,
    seed,
    started_at,
    decorator_pipeline,
    fault_plan,
    recording_policy,
    resource_budget,
    execution,
    backend_id,
    endpoint,
    config_digest,
  }
}

///|
pub fn[D] RunEpochConfig::config_digest(self : RunEpochConfig[D]) -> Int64 {
  self.config_digest
}

///|
pub fn[D] RunEpochConfig::seed(self : RunEpochConfig[D]) -> Int {
  self.seed
}

///|
pub fn[D] RunEpochConfig::decorator_pipeline(
  self : RunEpochConfig[D],
) -> DecoratorPipeline {
  self.decorator_pipeline
}

///|
pub fn[D] RunEpochConfig::fault_plan_binding(
  self : RunEpochConfig[D],
) -> FaultPlanBinding? {
  self.fault_plan
}

///|
pub fn[D] RunEpochConfig::fault_plan_digest(
  self : RunEpochConfig[D],
) -> FaultPlanDigest? {
  match self.fault_plan {
    Some(binding) => Some(binding.digest())
    None => None
  }
}

///|
pub fn[D] RunEpochConfig::endpoint(self : RunEpochConfig[D]) -> String {
  self.endpoint
}

///|
pub fn[D] RunEpochConfig::backend_id(self : RunEpochConfig[D]) -> String {
  self.backend_id
}

///|
pub fn[D] RunEpochConfig::recording_policy(
  self : RunEpochConfig[D],
) -> RecordingPolicy {
  self.recording_policy
}

///|
pub fn[D] RunEpochConfig::execution(self : RunEpochConfig[D]) -> RunExecution {
  self.execution
}

///|
pub fn[D] RunEpochConfig::started_at(
  self : RunEpochConfig[D],
) -> @clock.Instant[D] {
  self.started_at
}

///|
pub struct RunEpoch[D] {
  priv epoch_id : EpochId
  priv generation : Int64
  priv clock_domain : @clock.DomainId
  priv config_digest : Int64
  priv negotiated_capabilities_digest : Int64
  priv family : LinkFamily
  priv decorator_pipeline_digest : Int64
  priv recording_policy : RecordingPolicy
  priv fault_plan_digest : FaultPlanDigest?
  priv family_fault_executors : Array[FamilyFaultExecutorBinding]
  priv execution : RunExecution
  priv backend_id : String
  priv endpoint : String
  priv started_at : @clock.Instant[D]
  priv recording_commit_seal : RecordingCommitSeal
  priv recording_instance_seal : RecordingInstanceSeal
  priv phantom : D?
}

///|
pub fn[D] RunEpoch::epoch_id(self : RunEpoch[D]) -> EpochId {
  ignore(self.phantom)
  self.epoch_id
}

///|
pub fn[D] RunEpoch::generation(self : RunEpoch[D]) -> Int64 {
  self.generation
}

///|
pub fn[D] RunEpoch::clock_domain(self : RunEpoch[D]) -> @clock.DomainId {
  self.clock_domain
}

///|
pub fn[D] RunEpoch::config_digest(self : RunEpoch[D]) -> Int64 {
  self.config_digest
}

///|
pub fn[D] RunEpoch::negotiated_capabilities_digest(self : RunEpoch[D]) -> Int64 {
  self.negotiated_capabilities_digest
}

///|
pub fn[D] RunEpoch::family(self : RunEpoch[D]) -> LinkFamily {
  self.family
}

///|
pub fn[D] RunEpoch::decorator_pipeline_digest(self : RunEpoch[D]) -> Int64 {
  self.decorator_pipeline_digest
}

///|
pub fn[D] RunEpoch::recording_policy(self : RunEpoch[D]) -> RecordingPolicy {
  self.recording_policy
}

///|
pub fn[D] RunEpoch::fault_plan_digest(self : RunEpoch[D]) -> FaultPlanDigest? {
  self.fault_plan_digest
}

///|
pub fn[D] RunEpoch::family_fault_executor_count(self : RunEpoch[D]) -> Int {
  self.family_fault_executors.length()
}

///|
pub fn[D] RunEpoch::family_fault_executor_at(
  self : RunEpoch[D],
  index : Int,
) -> FamilyFaultExecutorBinding? {
  if index < 0 || index >= self.family_fault_executors.length() {
    None
  } else {
    Some(self.family_fault_executors[index])
  }
}

///|
pub fn[D] RunEpoch::execution(self : RunEpoch[D]) -> RunExecution {
  self.execution
}

///|
pub fn[D] RunEpoch::backend_id(self : RunEpoch[D]) -> String {
  self.backend_id
}

///|
pub fn[D] RunEpoch::endpoint(self : RunEpoch[D]) -> String {
  self.endpoint
}

///|
pub fn[D] RunEpoch::started_at(self : RunEpoch[D]) -> @clock.Instant[D] {
  self.started_at
}

///|
pub struct RecordingCommitAuthority {
  priv epoch_id : EpochId
  priv seal : RecordingCommitSeal
}

///|
pub fn[D] RunEpoch::recording_commit_authority(
  self : RunEpoch[D],
) -> RecordingCommitAuthority {
  { epoch_id: self.epoch_id, seal: self.recording_commit_seal }
}

///|
/// One-shot authority for the unique recorder bound to this Run Epoch.
pub struct RecordingInstanceAuthority {
  priv epoch_id : EpochId
  priv epoch_generation : Int64
  priv run_config_digest : Int64
  priv seal : RecordingInstanceSeal
}

///|
pub fn[D] RunEpoch::claim_recording_instance(
  self : RunEpoch[D],
) -> RecordingInstanceAuthority raise SessionError {
  if !(self.recording_instance_seal.state is RecordingInstanceUnclaimed) {
    raise SessionError::InvalidLifecycle(
      "Run Epoch already owns a recording instance",
    )
  }
  self.recording_instance_seal.state = RecordingInstanceIssued
  {
    epoch_id: self.epoch_id,
    epoch_generation: self.generation,
    run_config_digest: self.config_digest,
    seal: self.recording_instance_seal,
  }
}

///|
/// Bind the issued authority to exactly one recorder.
pub fn RecordingInstanceAuthority::bind_recorder(
  self : RecordingInstanceAuthority,
  epoch_id : Int64,
  epoch_generation : Int64,
  run_config_digest : Int64,
) -> Unit raise SessionError {
  if self.epoch_id.value() != epoch_id ||
    self.epoch_generation != epoch_generation ||
    self.run_config_digest != run_config_digest ||
    !(self.seal.state is RecordingInstanceIssued) {
    raise SessionError::InvalidLifecycle(
      "recording instance authority is stale, foreign, or already bound",
    )
  }
  self.seal.state = RecordingInstanceBound
}

///|
pub struct FrameLease[E] {
  priv epoch_id : EpochId
  priv epoch_generation : Int64
  priv lease_id : Int64
  priv lease_generation : Int64
  priv event_id : EventId?
  priv phantom : E?
}

///|
pub fn[E] FrameLease::event_id(self : FrameLease[E]) -> EventId? {
  ignore(self.phantom)
  self.event_id
}

///|
pub struct SubmittedFrame[E] {
  priv epoch_id : EpochId
  priv epoch_generation : Int64
  priv lease_id : Int64
  priv lease_generation : Int64
  priv event_id : EventId
  priv phantom : E?
}

///|
pub fn[E] SubmittedFrame::event_id(self : SubmittedFrame[E]) -> EventId {
  ignore(self.phantom)
  self.event_id
}

///|
pub struct ReceivePump[D] {
  priv epoch_id : EpochId
  priv epoch_generation : Int64
  priv pump_generation : Int64
  priv task_id : TaskId
  priv phantom : D?
}

///|
pub(all) enum CloseDisposition {
  Drained
  Aborted
} derive(Eq, Debug)

///|
pub(all) enum AbortReason {
  Requested(String)
  CapabilityRevoked
  BackendLost
  RecordingFailed
} derive(Eq, Debug)

///|
pub struct CloseReport {
  priv epoch_id : EpochId
  priv disposition : CloseDisposition
  priv abort_reason : AbortReason?
  priv acquired_lease_count : Int
  priv reclaimed_lease_count : Int
  priv outstanding_before_close : Int
  priv outstanding_after_close : Int
  priv incomplete_event_ids : Array[EventId]
  priv in_flight_count : Int
  priv pending_rx_count : Int
  priv all_resources_reclaimed : Bool
  priv transcript_complete_claim : Bool
} derive(Eq, Debug)

///|
pub fn CloseReport::epoch_id(self : CloseReport) -> EpochId {
  self.epoch_id
}

///|
pub fn CloseReport::disposition(self : CloseReport) -> CloseDisposition {
  self.disposition
}

///|
pub fn CloseReport::abort_reason(self : CloseReport) -> AbortReason? {
  self.abort_reason
}

///|
pub fn CloseReport::acquired_lease_count(self : CloseReport) -> Int {
  self.acquired_lease_count
}

///|
pub fn CloseReport::reclaimed_lease_count(self : CloseReport) -> Int {
  self.reclaimed_lease_count
}

///|
pub fn CloseReport::outstanding_before_close(self : CloseReport) -> Int {
  self.outstanding_before_close
}

///|
pub fn CloseReport::outstanding_after_close(self : CloseReport) -> Int {
  self.outstanding_after_close
}

///|
pub fn CloseReport::incomplete_event_count(self : CloseReport) -> Int {
  self.incomplete_event_ids.length()
}

///|
pub fn CloseReport::incomplete_event_at(
  self : CloseReport,
  index : Int,
) -> EventId? {
  if index < 0 || index >= self.incomplete_event_ids.length() {
    None
  } else {
    Some(self.incomplete_event_ids[index])
  }
}

///|
pub fn CloseReport::in_flight_count(self : CloseReport) -> Int {
  self.in_flight_count
}

///|
pub fn CloseReport::pending_rx_count(self : CloseReport) -> Int {
  self.pending_rx_count
}

///|
pub fn CloseReport::all_resources_reclaimed(self : CloseReport) -> Bool {
  self.all_resources_reclaimed
}

///|
pub fn CloseReport::transcript_complete_claim(self : CloseReport) -> Bool {
  self.transcript_complete_claim
}

///|
/// An opaque one-shot proof that an exact Run Epoch completed orderly drain.
pub struct DrainCompletion {
  priv report : CloseReport
  priv run_config_digest : Int64
  priv negotiated_capabilities_digest : Int64
  priv decorator_pipeline_digest : Int64
  priv recording_policy : RecordingPolicy
  priv recording_commit_seal : RecordingCommitSeal
}

///|
pub fn DrainCompletion::report(self : DrainCompletion) -> CloseReport {
  self.report
}

///|
pub fn DrainCompletion::run_config_digest(self : DrainCompletion) -> Int64 {
  self.run_config_digest
}

///|
pub fn DrainCompletion::negotiated_capabilities_digest(
  self : DrainCompletion,
) -> Int64 {
  self.negotiated_capabilities_digest
}

///|
pub fn DrainCompletion::decorator_pipeline_digest(
  self : DrainCompletion,
) -> Int64 {
  self.decorator_pipeline_digest
}

///|
pub fn DrainCompletion::recording_policy(
  self : DrainCompletion,
) -> RecordingPolicy {
  self.recording_policy
}

///|
pub fn DrainCompletion::claim_recording_commit(
  self : DrainCompletion,
  authority : RecordingCommitAuthority,
) -> Unit raise SessionError {
  if authority.epoch_id != self.report.epoch_id ||
    !(self.recording_commit_seal.state is RecordingCommitDrained) ||
    !(authority.seal.state is RecordingCommitDrained) {
    raise SessionError::InvalidLifecycle(
      "recording Commit authority is stale or already consumed",
    )
  }
  self.recording_commit_seal.state = RecordingCommitClaimed
  if !(authority.seal.state is RecordingCommitClaimed) {
    raise SessionError::InvalidLifecycle(
      "recording Commit authority belongs to another Session epoch",
    )
  }
}

///|
priv struct RecordingCommitSeal {
  mut state : RecordingCommitState
}

///|
priv struct RecordingInstanceSeal {
  mut state : RecordingInstanceState
  mut identity_probe : Bool
}

///|
priv enum RecordingInstanceState {
  RecordingInstanceUnclaimed
  RecordingInstanceIssued
  RecordingInstanceBound
}

///|
priv enum RecordingCommitState {
  RecordingCommitActive
  RecordingCommitDrained
  RecordingCommitClaimed
}

///|
priv enum LeaseState {
  TxWritable
  TxSubmitted
  RxPending
  RxReadable
  Reclaimed
}

///|
priv struct LeaseRecord[E, D] {
  lease_id : Int64
  lease_generation : Int64
  mut state : LeaseState
  mut envelope : E?
  copy_path : CopyPath
  mut context : OperationContext[D]?
  ready_at : @clock.Instant[D]?
  mut event_id : EventId?
}

///|
priv struct SequenceCursor {
  task_id : TaskId
  channel_id : @core.ChannelId
  mut last_sequence : Int64
  mut last_logical_time_ns : Int64
}

///|
priv struct ActiveEpoch[E, D] {
  config : RunEpochConfig[D]
  negotiated : NegotiatedCapabilities
  generation : Int64
  mut accepting_inputs : Bool
  mut receive_pump_generation : Int64?
  mut receive_pump_task : TaskId?
  leases : Array[LeaseRecord[E, D]]
  sequences : Array[SequenceCursor]
  mut next_lease_id : Int64
  mut next_lease_generation : Int64
  mut next_event_id : Int64
  mut acquired_lease_count : Int
  mut reclaimed_lease_count : Int
  mut live_fault_grant : LiveFaultGrantState?
  recording_commit_seal : RecordingCommitSeal
}

///|
pub struct LinkSession[E, D] {
  priv capabilities : SessionCapabilities
  priv mut closed : Bool
  priv mut next_epoch_generation : Int64
  priv mut active : ActiveEpoch[E, D]?
  priv consumed_live_fault_nonces : Array[String]
}

///|
pub fn[E, D] LinkSession::new(
  capabilities : SessionCapabilities,
) -> LinkSession[E, D] {
  {
    capabilities,
    closed: false,
    next_epoch_generation: 1L,
    active: None,
    consumed_live_fault_nonces: [],
  }
}

///|
pub fn[E, D] LinkSession::capabilities(
  self : LinkSession[E, D],
) -> SessionCapabilities {
  self.capabilities
}

///|
pub fn[E, D] LinkSession::begin_epoch(
  self : LinkSession[E, D],
  config : RunEpochConfig[D],
  requirements : CapabilityRequirements,
  evidence : CapabilityEvidence,
  authorization : RunAuthorization,
) -> RunEpoch[D] raise SessionError {
  if self.closed {
    raise SessionError::Closed
  }
  if self.active is Some(_) {
    raise SessionError::InvalidLifecycle("a Run Epoch is already active")
  }
  let negotiated = match
    negotiate_capabilities(self.capabilities, requirements) {
    Ok(value) => value
    Err(mismatch) => raise SessionError::CapabilityMismatch(mismatch)
  }
  if evidence.capability_digest != self.capabilities.digest() {
    raise SessionError::InvalidLifecycle(
      "capability evidence references another capability set",
    )
  }
  if negotiated.source_capability_digest() != self.capabilities.digest() {
    raise SessionError::InvalidLifecycle(
      "negotiated capabilities reference another Session",
    )
  }
  if config.started_at.domain() != self.capabilities.timing.clock_domain {
    raise SessionError::ClockDomainMismatch(
      self.capabilities.timing.clock_domain,
      config.started_at.domain(),
    )
  }
  if !negotiated.supports_recording(config.recording_policy) {
    raise SessionError::Unsupported(
      "Run Epoch recording policy was not negotiated",
    )
  }
  match config.fault_plan {
    Some(binding) =>
      for index in 0..<binding.required_mechanism_count() {
        guard binding.required_mechanism_at(index) is Some(required) else {
          raise SessionError::InvalidLifecycle(
            "fault plan binding mechanism index is invalid",
          )
        }
        if !negotiated.supports_fault_mechanism(required) {
          raise SessionError::Unsupported(
            "FaultPlan mechanism was not negotiated for this Run Epoch",
          )
        }
      }
    None => ()
  }
  if config.resource_budget.max_leases > self.capabilities.limits.max_leases ||
    config.resource_budget.max_in_flight >
    self.capabilities.limits.max_in_flight {
    raise SessionError::ResourceExhausted(
      "Run Epoch resource budget exceeds Session capability",
    )
  }
  validate_run_authorization(config, self.capabilities, authorization)
  let generation = self.next_epoch_generation
  self.next_epoch_generation += 1L
  let recording_commit_seal : RecordingCommitSeal = {
    state: RecordingCommitActive,
  }
  let recording_instance_seal : RecordingInstanceSeal = {
    state: RecordingInstanceUnclaimed,
    identity_probe: false,
  }
  self.active = Some({
    config,
    negotiated,
    generation,
    accepting_inputs: true,
    receive_pump_generation: None,
    receive_pump_task: None,
    leases: [],
    sequences: [],
    next_lease_id: 1L,
    next_lease_generation: 1L,
    next_event_id: 1L,
    acquired_lease_count: 0,
    reclaimed_lease_count: 0,
    live_fault_grant: None,
    recording_commit_seal,
  })
  {
    epoch_id: config.epoch_id,
    generation,
    clock_domain: config.started_at.domain(),
    config_digest: config.config_digest,
    negotiated_capabilities_digest: negotiated.digest(),
    family: negotiated.family(),
    decorator_pipeline_digest: config.decorator_pipeline.digest(),
    recording_policy: config.recording_policy,
    fault_plan_digest: config.fault_plan_digest(),
    family_fault_executors: match config.fault_plan {
      Some(binding) => binding.family_executors.copy()
      None => []
    },
    execution: config.execution,
    backend_id: config.backend_id,
    endpoint: config.endpoint,
    started_at: config.started_at,
    recording_commit_seal,
    recording_instance_seal,
    phantom: None,
  }
}

///|
pub fn[E, D] LinkSession::open_receive_pump(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  task_id : TaskId,
) -> ReceivePump[D] raise SessionError {
  let active = self.require_active_epoch(epoch)
  if active.receive_pump_generation is Some(_) {
    raise SessionError::InvalidLifecycle(
      "only one receive pump may be active in a Run Epoch",
    )
  }
  let pump_generation = active.generation
  active.receive_pump_generation = Some(pump_generation)
  active.receive_pump_task = Some(task_id)
  {
    epoch_id: epoch.epoch_id,
    epoch_generation: epoch.generation,
    pump_generation,
    task_id,
    phantom: None,
  }
}

///|
pub fn[E, D] LinkSession::acquire_tx(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  copy_path : CopyPath,
) -> FrameLease[E] raise SessionError {
  let active = self.require_active_epoch(epoch)
  if !active.accepting_inputs {
    raise SessionError::InvalidLifecycle("Run Epoch is draining")
  }
  if !active.negotiated.supports_copy_path(copy_path) {
    raise SessionError::Unsupported(
      "TX copy path was not negotiated for this Run Epoch",
    )
  }
  ensure_lease_capacity(active)
  let lease_id = active.next_lease_id
  let lease_generation = active.next_lease_generation
  active.next_lease_id += 1L
  active.next_lease_generation += 1L
  active.acquired_lease_count += 1
  active.leases.push({
    lease_id,
    lease_generation,
    state: TxWritable,
    envelope: None,
    copy_path,
    context: None,
    ready_at: None,
    event_id: None,
  })
  {
    epoch_id: epoch.epoch_id,
    epoch_generation: epoch.generation,
    lease_id,
    lease_generation,
    event_id: None,
    phantom: None,
  }
}

///|
pub fn[E : LinkEnvelope, D] LinkSession::write_tx(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  lease : FrameLease[E],
  envelope : E,
) -> Unit raise SessionError {
  let active = self.require_active_epoch(epoch)
  let record = require_lease_record(active, lease)
  if !(record.state is TxWritable) || record.envelope is Some(_) {
    raise SessionError::InvalidLifecycle(
      "TX lease is not writable or was already written",
    )
  }
  let envelope_octets = LinkEnvelope::octet_len(envelope)
  if LinkEnvelope::family(envelope) != self.capabilities.family {
    raise SessionError::InvalidEnvelope(
      "envelope family does not match Session capability",
    )
  }
  if envelope_octets < 0 {
    raise SessionError::InvalidEnvelope("envelope length cannot be negative")
  }
  if envelope_octets > self.capabilities.limits.max_frame_octets {
    raise SessionError::ResourceExhausted(
      "envelope exceeds negotiated frame limit",
    )
  }
  record.envelope = Some(envelope)
}

///|
pub fn[E, D] LinkSession::release_tx(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  lease : FrameLease[E],
) -> Unit raise SessionError {
  let active = self.require_active_epoch(epoch)
  let record = require_lease_record(active, lease)
  if !(record.state is TxWritable) {
    raise SessionError::InvalidLifecycle(
      "TX lease was already submitted, released, or is not writable",
    )
  }
  reclaim_record(active, record)
}

///|
pub fn[E, D] LinkSession::submit_tx(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  lease : FrameLease[E],
  context : OperationContext[D],
) -> SubmittedFrame[E] raise SessionError {
  let active = self.require_active_epoch(epoch)
  if !active.accepting_inputs {
    raise SessionError::InvalidLifecycle("Run Epoch is draining")
  }
  let record = require_lease_record(active, lease)
  if !(record.state is TxWritable) || record.envelope is None {
    raise SessionError::InvalidLifecycle(
      "TX submit requires one written writable lease",
    )
  }
  if count_in_flight(active) >= active.config.resource_budget.max_in_flight {
    raise SessionError::ResourceExhausted("in-flight frame limit reached")
  }
  validate_and_reserve_context(active, context)
  let event_id = EventId::new(
    active.config.epoch_id,
    active.generation,
    active.next_event_id,
  )
  active.next_event_id += 1L
  record.state = TxSubmitted
  record.context = Some(context)
  record.event_id = Some(event_id)
  {
    epoch_id: epoch.epoch_id,
    epoch_generation: epoch.generation,
    lease_id: lease.lease_id,
    lease_generation: lease.lease_generation,
    event_id,
    phantom: None,
  }
}

///|
pub fn[E, D] LinkSession::complete_tx(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  submitted : SubmittedFrame[E],
) -> Unit raise SessionError {
  let active = self.require_active_epoch(epoch)
  validate_submitted_token(active, epoch, submitted)
  let record = require_submitted_record(active, submitted)
  if !(record.state is TxSubmitted) ||
    record.event_id != Some(submitted.event_id) {
    raise SessionError::InvalidLifecycle(
      "submitted frame was already completed or is stale",
    )
  }
  reclaim_record(active, record)
}

///|
pub fn[E, D] LinkSession::lease_copy_path(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  lease : FrameLease[E],
) -> CopyPath raise SessionError {
  let active = self.require_active_epoch(epoch)
  let record = require_lease_record(active, lease)
  record.copy_path
}

///|
pub fn[E : LinkEnvelope, D] LinkSession::stage_rx(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  envelope : E,
  copy_path : CopyPath,
  context : OperationContext[D],
  ready_at : @clock.Instant[D],
) -> Unit raise SessionError {
  let active = self.require_active_epoch(epoch)
  if !active.accepting_inputs {
    raise SessionError::InvalidLifecycle("Run Epoch is draining")
  }
  if !active.negotiated.supports_copy_path(copy_path) {
    raise SessionError::Unsupported(
      "RX copy path was not negotiated for this Run Epoch",
    )
  }
  if ready_at.domain() != active.config.started_at.domain() {
    raise SessionError::ClockDomainMismatch(
      active.config.started_at.domain(),
      ready_at.domain(),
    )
  }
  if ready_at.ns() < active.config.started_at.ns() {
    raise SessionError::InvalidOrdering(
      "RX ready instant precedes Run Epoch start",
    )
  }
  if context.logical_time().domain() != active.config.started_at.domain() {
    raise SessionError::ClockDomainMismatch(
      active.config.started_at.domain(),
      context.logical_time().domain(),
    )
  }
  if ready_at.ns() < context.logical_time().ns() {
    raise SessionError::InvalidOrdering(
      "RX ready instant precedes operation logical time",
    )
  }
  let envelope_octets = LinkEnvelope::octet_len(envelope)
  if LinkEnvelope::family(envelope) != self.capabilities.family {
    raise SessionError::InvalidEnvelope(
      "envelope family does not match Session capability",
    )
  }
  if envelope_octets < 0 {
    raise SessionError::InvalidEnvelope("envelope length cannot be negative")
  }
  if envelope_octets > self.capabilities.limits.max_frame_octets {
    raise SessionError::ResourceExhausted(
      "envelope exceeds negotiated frame limit",
    )
  }
  ensure_lease_capacity(active)
  validate_and_reserve_context(active, context)
  let lease_id = active.next_lease_id
  let lease_generation = active.next_lease_generation
  let event_id = EventId::new(
    active.config.epoch_id,
    active.generation,
    active.next_event_id,
  )
  active.next_lease_id += 1L
  active.next_lease_generation += 1L
  active.next_event_id += 1L
  active.acquired_lease_count += 1
  active.leases.push({
    lease_id,
    lease_generation,
    state: RxPending,
    envelope: Some(envelope),
    copy_path,
    context: Some(context),
    ready_at: Some(ready_at),
    event_id: Some(event_id),
  })
}

///|
pub fn[E, D] LinkSession::poll_rx(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  pump : ReceivePump[D],
  consumer_task : TaskId,
  deadline : Deadline[D],
) -> FrameLease[E] raise SessionError {
  let active = self.require_active_epoch(epoch)
  validate_receive_pump(active, epoch, pump, consumer_task)
  validate_deadline(active, deadline)
  let mut selected : LeaseRecord[E, D]? = None
  for record in active.leases {
    if record.state is RxPending {
      match record.ready_at {
        Some(ready_at) if ready_at.ns() <= deadline.ns() =>
          match selected {
            None => selected = Some(record)
            Some(current) =>
              if rx_record_precedes(record, current) {
                selected = Some(record)
              }
          }
        _ => ()
      }
    }
  }
  guard selected is Some(record) else { raise SessionError::DeadlineExceeded }
  record.state = RxReadable
  {
    epoch_id: epoch.epoch_id,
    epoch_generation: epoch.generation,
    lease_id: record.lease_id,
    lease_generation: record.lease_generation,
    event_id: record.event_id,
    phantom: None,
  }
}

///|
pub fn[E, D] LinkSession::read_rx(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  lease : FrameLease[E],
) -> E raise SessionError {
  let active = self.require_active_epoch(epoch)
  let record = require_lease_record(active, lease)
  if !(record.state is RxReadable) {
    raise SessionError::InvalidLifecycle("RX lease is not readable")
  }
  guard record.envelope is Some(envelope) else {
    raise SessionError::InvalidLifecycle("RX lease has no envelope")
  }
  envelope
}

///|
pub fn[E, D] LinkSession::release_rx(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  lease : FrameLease[E],
) -> Unit raise SessionError {
  let active = self.require_active_epoch(epoch)
  let record = require_lease_record(active, lease)
  if !(record.state is RxReadable) {
    raise SessionError::InvalidLifecycle(
      "RX lease was already released or is not readable",
    )
  }
  reclaim_record(active, record)
}

///|
pub fn[E, D] LinkSession::drain(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  deadline : Deadline[D],
) -> DrainCompletion raise SessionError {
  let active = self.require_active_epoch(epoch)
  validate_deadline(active, deadline)
  active.accepting_inputs = false
  let outstanding = count_outstanding(active)
  if outstanding > 0 {
    raise SessionError::DeadlineExceeded
  }
  let report = close_report(active, Drained)
  active.recording_commit_seal.state = RecordingCommitDrained
  let completion : DrainCompletion = {
    report,
    run_config_digest: active.config.config_digest,
    negotiated_capabilities_digest: active.negotiated.digest(),
    decorator_pipeline_digest: active.config.decorator_pipeline.digest(),
    recording_policy: active.config.recording_policy,
    recording_commit_seal: active.recording_commit_seal,
  }
  self.active = None
  completion
}

///|
pub fn[E, D] LinkSession::abort(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
  reason : AbortReason,
) -> CloseReport raise SessionError {
  let active = self.require_active_epoch(epoch)
  active.accepting_inputs = false
  let outstanding_before = count_outstanding(active)
  let incomplete_event_ids = outstanding_event_ids(active)
  for record in active.leases {
    if !(record.state is Reclaimed) {
      reclaim_record(active, record)
    }
  }
  let report = close_report(
    active,
    Aborted,
    abort_reason=reason,
    outstanding_before_abort=outstanding_before,
    incomplete_event_ids~,
  )
  self.active = None
  report
}

///|
pub fn[E, D] LinkSession::close(
  self : LinkSession[E, D],
) -> Unit raise SessionError {
  if self.active is Some(_) {
    raise SessionError::InvalidLifecycle(
      "active Run Epoch must drain or abort before Session close",
    )
  }
  self.closed = true
}

///|
fn[E, D] LinkSession::require_active_epoch(
  self : LinkSession[E, D],
  epoch : RunEpoch[D],
) -> ActiveEpoch[E, D] raise SessionError {
  if self.closed {
    raise SessionError::Closed
  }
  guard self.active is Some(active) else {
    raise SessionError::InvalidLifecycle("no active Run Epoch")
  }
  if active.config.epoch_id != epoch.epoch_id ||
    active.generation != epoch.generation {
    raise SessionError::InvalidLifecycle("stale or foreign Run Epoch handle")
  }
  active
}

///|
fn[D] validate_run_authorization(
  config : RunEpochConfig[D],
  capabilities : SessionCapabilities,
  authorization : RunAuthorization,
) -> Unit raise SessionError {
  if config.execution is OfflineRun {
    return
  }
  if !(capabilities.execution_class is LiveCapable) {
    raise SessionError::Unsupported("Session is not live capable")
  }
  if !(authorization.mode is LiveIo) ||
    authorization.endpoint != config.endpoint ||
    authorization.issued_at_ns > config.started_at.ns() ||
    authorization.expires_at_ns <= config.started_at.ns() {
    raise SessionError::PermissionDenied(
      "live I/O authorization does not match epoch endpoint/time",
    )
  }
}

///|
fn[E, D] ensure_lease_capacity(
  active : ActiveEpoch[E, D],
) -> Unit raise SessionError {
  if count_outstanding(active) >= active.config.resource_budget.max_leases {
    raise SessionError::ResourceExhausted("lease limit reached")
  }
}

///|
fn[E, D] require_lease_record(
  active : ActiveEpoch[E, D],
  lease : FrameLease[E],
) -> LeaseRecord[E, D] raise SessionError {
  ignore(lease.phantom)
  if lease.epoch_id != active.config.epoch_id ||
    lease.epoch_generation != active.generation {
    raise SessionError::InvalidLifecycle("stale or foreign Frame Lease")
  }
  for record in active.leases {
    if record.lease_id == lease.lease_id &&
      record.lease_generation == lease.lease_generation {
      return record
    }
  }
  raise SessionError::InvalidLifecycle("unknown Frame Lease")
}

///|
fn[E, D] validate_submitted_token(
  active : ActiveEpoch[E, D],
  epoch : RunEpoch[D],
  submitted : SubmittedFrame[E],
) -> Unit raise SessionError {
  ignore(submitted.phantom)
  if submitted.epoch_id != epoch.epoch_id ||
    submitted.epoch_generation != epoch.generation ||
    submitted.epoch_id != active.config.epoch_id ||
    submitted.epoch_generation != active.generation {
    raise SessionError::InvalidLifecycle("stale submitted-frame handle")
  }
}

///|
fn[E, D] require_submitted_record(
  active : ActiveEpoch[E, D],
  submitted : SubmittedFrame[E],
) -> LeaseRecord[E, D] raise SessionError {
  for record in active.leases {
    if record.lease_id == submitted.lease_id &&
      record.lease_generation == submitted.lease_generation {
      return record
    }
  }
  raise SessionError::InvalidLifecycle("unknown submitted-frame handle")
}

///|
fn[E, D] validate_receive_pump(
  active : ActiveEpoch[E, D],
  epoch : RunEpoch[D],
  pump : ReceivePump[D],
  consumer_task : TaskId,
) -> Unit raise SessionError {
  ignore(pump.phantom)
  if pump.epoch_id != epoch.epoch_id ||
    pump.epoch_generation != epoch.generation ||
    pump.pump_generation != active.generation ||
    active.receive_pump_generation != Some(pump.pump_generation) ||
    active.receive_pump_task != Some(pump.task_id) ||
    consumer_task != pump.task_id {
    raise SessionError::InvalidLifecycle("stale or foreign receive pump")
  }
}

///|
fn[E, D] validate_deadline(
  active : ActiveEpoch[E, D],
  deadline : Deadline[D],
) -> Unit raise SessionError {
  if deadline.domain() != active.config.started_at.domain() {
    raise SessionError::ClockDomainMismatch(
      active.config.started_at.domain(),
      deadline.domain(),
    )
  }
  if deadline.ns() < active.config.started_at.ns() {
    raise SessionError::InvalidDeadline(
      "deadline precedes Run Epoch start instant",
    )
  }
}

///|
fn[E, D] validate_and_reserve_context(
  active : ActiveEpoch[E, D],
  context : OperationContext[D],
) -> Unit raise SessionError {
  if context.epoch_id() != active.config.epoch_id {
    raise SessionError::InvalidOrdering("operation context epoch mismatch")
  }
  if context.logical_time().domain() != active.config.started_at.domain() {
    raise SessionError::ClockDomainMismatch(
      active.config.started_at.domain(),
      context.logical_time().domain(),
    )
  }
  if context.logical_time().ns() < active.config.started_at.ns() {
    raise SessionError::InvalidOrdering(
      "operation logical time precedes Run Epoch",
    )
  }
  validate_parent_event(
    active,
    context.parent_event_id(),
    context.logical_time().ns(),
  )
  for cursor in active.sequences {
    if cursor.task_id == context.task_id() &&
      cursor.channel_id == context.channel_id() {
      if context.local_sequence() != cursor.last_sequence + 1L {
        raise SessionError::InvalidOrdering(
          "local sequence must advance exactly once",
        )
      }
      if context.logical_time().ns() < cursor.last_logical_time_ns {
        raise SessionError::InvalidOrdering(
          "operation logical time cannot move backward",
        )
      }
      cursor.last_sequence = context.local_sequence()
      cursor.last_logical_time_ns = context.logical_time().ns()
      return
    }
  }
  if context.local_sequence() != 1L {
    raise SessionError::InvalidOrdering(
      "first local sequence for task/channel must be one",
    )
  }
  active.sequences.push({
    task_id: context.task_id(),
    channel_id: context.channel_id(),
    last_sequence: 1L,
    last_logical_time_ns: context.logical_time().ns(),
  })
}

///|
fn[E, D] validate_parent_event(
  active : ActiveEpoch[E, D],
  parent_event_id : EventId?,
  child_logical_time_ns : Int64,
) -> Unit raise SessionError {
  match parent_event_id {
    None => ()
    Some(parent) => {
      for record in active.leases {
        if record.event_id == Some(parent) {
          match record.context {
            Some(parent_context) =>
              if parent_context.logical_time().ns() > child_logical_time_ns {
                raise SessionError::InvalidOrdering(
                  "child operation precedes parent event logical time",
                )
              }
            None => ()
          }
          return
        }
      }
      raise SessionError::InvalidOrdering(
        "parent event does not exist in the active Run Epoch",
      )
    }
  }
}

///|
fn[E, D] reclaim_record(
  active : ActiveEpoch[E, D],
  record : LeaseRecord[E, D],
) -> Unit {
  record.state = Reclaimed
  record.envelope = None
  active.reclaimed_lease_count += 1
}

///|
fn[E, D] count_outstanding(active : ActiveEpoch[E, D]) -> Int {
  active.leases.filter(fn(record) { !(record.state is Reclaimed) }).length()
}

///|
fn[E, D] count_in_flight(active : ActiveEpoch[E, D]) -> Int {
  active.leases.filter(fn(record) { record.state is TxSubmitted }).length()
}

///|
fn[E, D] count_pending_rx(active : ActiveEpoch[E, D]) -> Int {
  active.leases
  .filter(fn(record) { record.state is RxPending || record.state is RxReadable })
  .length()
}

///|
fn[E, D] close_report(
  active : ActiveEpoch[E, D],
  disposition : CloseDisposition,
  abort_reason? : AbortReason,
  outstanding_before_abort? : Int = 0,
  incomplete_event_ids? : Array[EventId] = [],
) -> CloseReport {
  let outstanding = count_outstanding(active)
  let pending_rx = count_pending_rx(active)
  let in_flight = count_in_flight(active)
  {
    epoch_id: active.config.epoch_id,
    disposition,
    abort_reason,
    acquired_lease_count: active.acquired_lease_count,
    reclaimed_lease_count: active.reclaimed_lease_count,
    outstanding_before_close: if disposition is Aborted {
      outstanding_before_abort
    } else {
      outstanding
    },
    outstanding_after_close: outstanding,
    incomplete_event_ids,
    in_flight_count: in_flight,
    pending_rx_count: pending_rx,
    all_resources_reclaimed: outstanding == 0 &&
    in_flight == 0 &&
    pending_rx == 0,
    transcript_complete_claim: false,
  }
}

///|
fn[E, D] outstanding_event_ids(active : ActiveEpoch[E, D]) -> Array[EventId] {
  let events : Array[EventId] = []
  for record in active.leases {
    if !(record.state is Reclaimed) {
      match record.event_id {
        Some(event_id) => events.push(event_id)
        None => ()
      }
    }
  }
  events
}

///|
fn[E, D] rx_record_precedes(
  left : LeaseRecord[E, D],
  right : LeaseRecord[E, D],
) -> Bool {
  let left_time = match left.ready_at {
    Some(value) => value.ns()
    None => 9_223_372_036_854_775_807L
  }
  let right_time = match right.ready_at {
    Some(value) => value.ns()
    None => 9_223_372_036_854_775_807L
  }
  if left_time != right_time {
    return left_time < right_time
  }
  match (left.context, right.context) {
    (Some(a), Some(b)) =>
      (
        a.logical_time().ns(),
        a.task_id().value(),
        a.channel_id().value(),
        a.local_sequence(),
        left.lease_id,
      ) <
      (
        b.logical_time().ns(),
        b.task_id().value(),
        b.channel_id().value(),
        b.local_sequence(),
        right.lease_id,
      )
    _ => left.lease_id < right.lease_id
  }
}

///|
fn has_duplicate_decorators(stages : Array[DecoratorKind]) -> Bool {
  [RecordingDecorator, FaultDecorator, SessionBackend].any(fn(candidate) {
    stages.filter(fn(stage) { stage == candidate }).length() > 1
  })
}

///|
fn decorator_pipeline_contains(
  pipeline : DecoratorPipeline,
  expected : DecoratorKind,
) -> Bool {
  pipeline.stages.any(fn(stage) { stage == expected })
}

///|
fn decorator_pipeline_digest(stages : Array[DecoratorKind]) -> Int64 {
  let mut digest = 43L
  for stage in stages {
    digest = epoch_digest_mix(
      digest,
      match stage {
        RecordingDecorator => 1L
        FaultDecorator => 2L
        SessionBackend => 3L
      },
    )
  }
  digest
}

///|
fn[D] run_epoch_config_digest(
  epoch_id : EpochId,
  seed : Int,
  started_at : @clock.Instant[D],
  pipeline : DecoratorPipeline,
  fault_plan : FaultPlanBinding?,
  recording_policy : RecordingPolicy,
  budget : RunResourceBudget,
  execution : RunExecution,
  backend_id : String,
  endpoint : String,
) -> Int64 {
  let mut digest = epoch_digest_mix(59L, epoch_id.value())
  digest = epoch_digest_mix(digest, Int64::from_int(seed))
  digest = epoch_digest_mix(digest, started_at.ns())
  digest = epoch_digest_string(digest, started_at.domain().name())
  digest = epoch_digest_mix(digest, pipeline.digest())
  digest = match fault_plan {
    Some(binding) => {
      let mut value = epoch_digest_mix(
        epoch_digest_mix(digest, 1L),
        binding.digest().value(),
      )
      for index in 0..<binding.required_mechanism_count() {
        match binding.required_mechanism_at(index) {
          Some(mechanism) =>
            value = epoch_digest_mix(
              value,
              Int64::from_int(fault_mechanism_code(mechanism)),
            )
          None => ()
        }
      }
      for index in 0..<binding.family_executor_count() {
        match binding.family_executor_at(index) {
          Some(executor) => {
            value = epoch_digest_string(value, executor.extension_id)
            value = epoch_digest_mix(
              value,
              Int64::from_int(executor.schema_version),
            )
            value = epoch_digest_mix(value, executor.capability_digest)
          }
          None => ()
        }
      }
      value
    }
    None => epoch_digest_mix(digest, 0L)
  }
  digest = epoch_digest_mix(
    digest,
    Int64::from_int(recording_policy_code(recording_policy)),
  )
  digest = epoch_digest_mix(digest, Int64::from_int(budget.max_leases))
  digest = epoch_digest_mix(digest, Int64::from_int(budget.max_in_flight))
  digest = epoch_digest_mix(digest, if execution is LiveRun { 2L } else { 1L })
  digest = epoch_digest_string(digest, backend_id)
  epoch_digest_string(digest, endpoint)
}

///|
fn canonical_family_fault_executor_bindings(
  values : Array[FamilyFaultExecutorBinding],
) -> Array[FamilyFaultExecutorBinding] {
  let out = values.copy()
  out.sort()
  out
}

///|
fn has_duplicate_family_fault_executor_bindings(
  values : Array[FamilyFaultExecutorBinding],
) -> Bool {
  let canonical = canonical_family_fault_executor_bindings(values)
  for index in 1..<canonical.length() {
    if canonical[index - 1].extension_id == canonical[index].extension_id &&
      canonical[index - 1].schema_version == canonical[index].schema_version {
      return true
    }
  }
  false
}

///|
fn epoch_digest_string(initial : Int64, value : String) -> Int64 {
  let mut digest = initial
  let bytes = @utf8.encode(value)
  for index in 0..<bytes.length() {
    digest = epoch_digest_mix(digest, Int64::from_int(bytes[index].to_int()))
  }
  digest
}

///|
fn epoch_digest_mix(state : Int64, value : Int64) -> Int64 {
  let modulus = 1_000_000_007L
  let normalized = (value % modulus + modulus) % modulus
  (state * 131L + normalized + 1L) % modulus
}
