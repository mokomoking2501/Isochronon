///|
/// Explicit Sim/Replay/Recording/Fault adapter composition.

///|
pub struct AdapterComposition {
  priv backend_id : String
  priv pipeline : @session.DecoratorPipeline
}

///|
pub fn AdapterComposition::new(
  backend_id~ : String,
  stages~ : Array[@session.DecoratorKind],
) -> AdapterComposition raise @session.SessionError {
  if backend_id == "" {
    raise @session.SessionError::InvalidLifecycle(
      "adapter composition requires a backend id",
    )
  }
  { backend_id, pipeline: @session.DecoratorPipeline::new(stages) }
}

///|
pub fn AdapterComposition::sim(
  recording? : Bool = false,
  fault? : Bool = false,
) -> AdapterComposition raise @session.SessionError {
  AdapterComposition::new(
    backend_id="lockwire.sim",
    stages=adapter_stage_order(recording, fault),
  )
}

///|
pub fn AdapterComposition::replay(
  recording? : Bool = false,
  fault? : Bool = false,
) -> AdapterComposition raise @session.SessionError {
  AdapterComposition::new(
    backend_id="lockwire.replay",
    stages=adapter_stage_order(recording, fault),
  )
}

///|
pub fn AdapterComposition::native_npcap(
  recording? : Bool = false,
  fault? : Bool = false,
) -> AdapterComposition raise @session.SessionError {
  AdapterComposition::new(
    backend_id="lockwire.native.npcap",
    stages=adapter_stage_order(recording, fault),
  )
}

///|
pub fn AdapterComposition::backend_id(self : AdapterComposition) -> String {
  self.backend_id
}

///|
pub fn AdapterComposition::pipeline(
  self : AdapterComposition,
) -> @session.DecoratorPipeline {
  self.pipeline
}

///|
pub fn[D] AdapterComposition::validate_epoch(
  self : AdapterComposition,
  epoch : @session.RunEpoch[D],
) -> Unit raise @session.SessionError {
  if epoch.backend_id() != self.backend_id ||
    epoch.decorator_pipeline_digest() != self.pipeline.digest() {
    raise @session.SessionError::InvalidLifecycle(
      "adapter composition does not match frozen Run Epoch pipeline/backend",
    )
  }
}

///|
pub struct SimFrame[E, D] {
  priv frame_id : Int64
  priv envelope : E
  priv context : @session.OperationContext[D]
  priv ready_at : @clock.Instant[D]
  priv copy_path : @session.CopyPath
}

///|
pub fn[E, D] SimFrame::envelope(self : SimFrame[E, D]) -> E {
  self.envelope
}

///|
pub fn[E, D] SimFrame::context(
  self : SimFrame[E, D],
) -> @session.OperationContext[D] {
  self.context
}

///|
pub fn[E, D] SimFrame::ready_at(self : SimFrame[E, D]) -> @clock.Instant[D] {
  self.ready_at
}

///|
pub fn[E, D] SimFrame::copy_path(self : SimFrame[E, D]) -> @session.CopyPath {
  self.copy_path
}

///|
pub struct SimAdapter[E, D] {
  priv composition : AdapterComposition
  priv mut pending_rx : Array[SimFrame[E, D]]
  priv transmitted : Array[E]
  priv mut next_frame_id : Int64
  priv mut clock_domain : @clock.DomainId?
  priv mut epoch_id : @session.EpochId?
}

///|
pub fn[E, D] SimAdapter::new(
  composition~ : AdapterComposition,
) -> SimAdapter[E, D] raise @session.SessionError {
  if composition.backend_id != "lockwire.sim" {
    raise @session.SessionError::InvalidLifecycle(
      "SimAdapter requires lockwire.sim backend composition",
    )
  }
  {
    composition,
    pending_rx: [],
    transmitted: [],
    next_frame_id: 1L,
    clock_domain: None,
    epoch_id: None,
  }
}

///|
pub fn[E, D] SimAdapter::validate_epoch(
  self : SimAdapter[E, D],
  epoch : @session.RunEpoch[D],
) -> Unit raise @session.SessionError {
  self.composition.validate_epoch(epoch)
  if self.epoch_id is Some(bound_epoch) && bound_epoch != epoch.epoch_id() {
    raise @session.SessionError::InvalidLifecycle(
      "SimAdapter is already bound to another Run Epoch",
    )
  }
  self.clock_domain = Some(epoch.clock_domain())
  self.epoch_id = Some(epoch.epoch_id())
}

///|
pub fn[E, D] SimAdapter::transmit(
  self : SimAdapter[E, D],
  envelope : E,
) -> Unit {
  self.transmitted.push(envelope)
}

///|
pub fn[E, D] SimAdapter::transmitted_count(self : SimAdapter[E, D]) -> Int {
  self.transmitted.length()
}

///|
pub fn[E, D] SimAdapter::transmitted_at(
  self : SimAdapter[E, D],
  index : Int,
) -> E? {
  if index < 0 || index >= self.transmitted.length() {
    None
  } else {
    Some(self.transmitted[index])
  }
}

///|
pub fn[E, D] SimAdapter::inject_rx(
  self : SimAdapter[E, D],
  envelope~ : E,
  context~ : @session.OperationContext[D],
  ready_at~ : @clock.Instant[D],
  copy_path? : @session.CopyPath = @session.MaterializedBytes,
) -> Unit raise @session.SessionError {
  guard self.epoch_id is Some(expected_epoch) &&
    self.clock_domain is Some(expected_domain) else {
    raise @session.SessionError::InvalidLifecycle(
      "SimAdapter epoch was not validated",
    )
  }
  if context.epoch_id() != expected_epoch {
    raise @session.SessionError::InvalidLifecycle(
      "SimAdapter RX context belongs to another Run Epoch",
    )
  }
  if context.logical_time().domain() != expected_domain {
    raise @session.SessionError::ClockDomainMismatch(
      expected_domain,
      context.logical_time().domain(),
    )
  }
  if ready_at.domain() != expected_domain {
    raise @session.SessionError::ClockDomainMismatch(
      expected_domain,
      ready_at.domain(),
    )
  }
  let frame_id = self.next_frame_id
  self.next_frame_id += 1L
  self.pending_rx.push({ frame_id, envelope, context, ready_at, copy_path })
}

///|
pub fn[E, D] SimAdapter::poll_rx(
  self : SimAdapter[E, D],
  deadline : @session.Deadline[D],
) -> SimFrame[E, D] raise @session.SessionError {
  guard self.clock_domain is Some(expected_domain) else {
    raise @session.SessionError::InvalidLifecycle(
      "SimAdapter epoch was not validated",
    )
  }
  if deadline.domain() != expected_domain {
    raise @session.SessionError::ClockDomainMismatch(
      expected_domain,
      deadline.domain(),
    )
  }
  let mut selected_index = -1
  for index, frame in self.pending_rx {
    if frame.ready_at.domain() == deadline.domain() &&
      frame.ready_at.ns() <= deadline.ns() &&
      (
        selected_index < 0 ||
        sim_frame_precedes(frame, self.pending_rx[selected_index])
      ) {
      selected_index = index
    }
  }
  if selected_index < 0 {
    raise @session.SessionError::DeadlineExceeded
  }
  let selected = self.pending_rx[selected_index]
  self.pending_rx = self.pending_rx.filter(fn(frame) {
    frame.frame_id != selected.frame_id
  })
  selected
}

///|
pub struct RecordingAdapter[E] {
  priv codec : EnvelopeCodec[E]
  priv recorder : @trace.SessionRecorder
  priv policy : @session.RecordingPolicy
  priv view : @trace.TranscriptView
  priv epoch_id : @session.EpochId
  priv clock_domain : @clock.DomainId
  priv commit_authority : @session.RecordingCommitAuthority
}

///|
pub fn[E, D] RecordingAdapter::new(
  epoch : @session.RunEpoch[D],
  composition : AdapterComposition,
  codec~ : EnvelopeCodec[E],
  view~ : @trace.TranscriptView,
  budget~ : @trace.TraceBudget,
  failure_policy~ : @trace.RecordingFailurePolicy,
  sink~ : @trace.MemoryTraceSink,
) -> RecordingAdapter[E] raise Error {
  composition.validate_epoch(epoch)
  if !adapter_composition_has_stage(composition, @session.RecordingDecorator) {
    raise @session.SessionError::InvalidLifecycle(
      "RecordingAdapter requires a frozen Recording decorator",
    )
  }
  if codec.family() != epoch.family() {
    raise @session.SessionError::InvalidEnvelope(
      "RecordingAdapter codec family does not match Run Epoch",
    )
  }
  let header = @trace.SessionTraceHeader::new(
    epoch_id=epoch.epoch_id().value(),
    epoch_generation=epoch.generation(),
    run_config_digest=epoch.config_digest(),
    negotiated_capabilities_digest=epoch.negotiated_capabilities_digest(),
    decorator_pipeline_digest=epoch.decorator_pipeline_digest(),
    recording_policy=epoch.recording_policy(),
    replay_view=view,
    link_family=codec.family(),
  )
  let recording_instance_authority = epoch.claim_recording_instance()
  {
    codec,
    recorder: @trace.SessionRecorder::new(
      header~,
      budget~,
      failure_policy~,
      sink~,
      recording_instance_authority~,
    ),
    policy: epoch.recording_policy(),
    view,
    epoch_id: epoch.epoch_id(),
    clock_domain: epoch.clock_domain(),
    commit_authority: epoch.recording_commit_authority(),
  }
}

///|
pub fn[E, D] RecordingAdapter::observe(
  self : RecordingAdapter[E],
  context : @session.OperationContext[D],
  truth_point : @session.TruthPoint,
  direction : @trace.TranscriptDirection,
  envelope : E,
  label? : String = "",
) -> @trace.RecordOutcome? raise Error {
  if context.epoch_id() != self.epoch_id {
    raise @session.SessionError::InvalidLifecycle(
      "Recording context belongs to another Run Epoch",
    )
  }
  if context.logical_time().domain() != self.clock_domain {
    raise @session.SessionError::ClockDomainMismatch(
      self.clock_domain,
      context.logical_time().domain(),
    )
  }
  validate_truth_direction(truth_point, direction)
  if !self.should_record(truth_point) {
    return None
  }
  Some(
    self.recorder.record(
      @trace.SessionTraceEventInput::new(
        truth_point~,
        direction~,
        logical_ns=context.logical_time().ns(),
        task_id=context.task_id().value(),
        channel_id=adapter_channel_id_value(context.channel_id()),
        local_sequence=context.local_sequence(),
        parent_event_id=context.parent_event_id().map(fn(id) { id.value() }),
        payload=self.codec.encode(envelope),
        label~,
      ),
    ),
  )
}

///|
pub fn[E, D] RecordingAdapter::observe_fault_fact(
  self : RecordingAdapter[E],
  context : @session.OperationContext[D],
  fact : @fault_provider.ProviderFaultFact,
) -> @trace.RecordOutcome raise Error {
  if context.epoch_id() != self.epoch_id ||
    fact.epoch_id() != self.epoch_id.value() {
    raise @session.SessionError::InvalidLifecycle(
      "provider fault fact belongs to another Run Epoch",
    )
  }
  if context.logical_time().domain() != self.clock_domain {
    raise @session.SessionError::ClockDomainMismatch(
      self.clock_domain,
      context.logical_time().domain(),
    )
  }
  record_provider_fault(
    self.recorder,
    fact,
    task_id=context.task_id().value(),
    channel_id=adapter_channel_id_value(context.channel_id()),
    local_sequence=context.local_sequence(),
    parent_event_id=context.parent_event_id().map(fn(id) { id.value() }),
  )
}

///|
fn record_provider_fault(
  recorder : @trace.SessionRecorder,
  fact : @fault_provider.ProviderFaultFact,
  task_id~ : Int,
  channel_id~ : Int,
  local_sequence~ : Int64,
  parent_event_id~ : Int64?,
) -> @trace.RecordOutcome raise Error {
  recorder.record_provider_fault_fact(
    fact,
    task_id~,
    channel_id~,
    local_sequence~,
    parent_event_id~,
  )
}

///|
pub fn[E] RecordingAdapter::flush_next(
  self : RecordingAdapter[E],
) -> Unit raise @trace.SessionTraceError {
  self.recorder.flush_next()
}

///|
pub fn[E] RecordingAdapter::flush_recorded(
  self : RecordingAdapter[E],
) -> Unit raise @trace.SessionTraceError {
  self.recorder.flush_recorded()
}

///|
pub fn[E] RecordingAdapter::commit_after_drain(
  self : RecordingAdapter[E],
  completion : @session.DrainCompletion,
) -> @trace.SessionTraceArtifact raise @trace.SessionTraceError {
  self.recorder.commit_after_drain(completion, self.commit_authority)
}

///|
pub fn[E] RecordingAdapter::abort(
  self : RecordingAdapter[E],
  reason : String,
) -> @trace.SessionTraceArtifact raise @trace.SessionTraceError {
  self.recorder.abort(reason)
}

///|
pub fn[E] RecordingAdapter::terminal_artifact(
  self : RecordingAdapter[E],
) -> @trace.SessionTraceArtifact raise @trace.SessionTraceError {
  self.recorder.terminal_artifact()
}

///|
fn[E] RecordingAdapter::should_record(
  self : RecordingAdapter[E],
  truth_point : @session.TruthPoint,
) -> Bool {
  match self.policy {
    @session.Forensic | @session.DigestOnly => true
    @session.Replayable =>
      match self.view {
        @trace.ProtocolView =>
          truth_point is @session.ProtocolTx ||
          truth_point is @session.ProtocolRx
        @trace.WireView =>
          truth_point is @session.WireTx || truth_point is @session.WireRx
      }
  }
}

///|
pub struct FaultedFrames[E] {
  priv frames : Array[E]
  priv lineage : @fault.FaultLineage?
  priv provider_outcome : @fault_provider.ProviderFaultOutcome
  priv mut provider_fact : @fault_provider.ProviderFaultFact?
  priv held : Bool
  priv dropped : Bool
}

///|
pub fn[E] FaultedFrames::frame_count(self : FaultedFrames[E]) -> Int {
  self.frames.length()
}

///|
pub fn[E] FaultedFrames::frame_at(self : FaultedFrames[E], index : Int) -> E? {
  if index < 0 || index >= self.frames.length() {
    None
  } else {
    Some(self.frames[index])
  }
}

///|
pub fn[E] FaultedFrames::lineage(
  self : FaultedFrames[E],
) -> @fault.FaultLineage? {
  self.lineage
}

///|
pub fn[E] FaultedFrames::is_held(self : FaultedFrames[E]) -> Bool {
  self.held
}

///|
pub fn[E] FaultedFrames::is_dropped(self : FaultedFrames[E]) -> Bool {
  self.dropped
}

///|
pub fn[E] FaultedFrames::provider_outcome(
  self : FaultedFrames[E],
) -> @fault_provider.ProviderFaultOutcome {
  self.provider_outcome
}

///|
pub fn[E] FaultedFrames::provider_fact(
  self : FaultedFrames[E],
) -> @fault_provider.ProviderFaultFact? {
  self.provider_fact
}

///|
pub struct FaultAdapter[E] {
  priv codec : EnvelopeCodec[E]
  priv executor : @fault_provider.ProviderFaultExecutor
  priv target : String
  priv live_requires_recording : Bool
}

///|
pub fn[E, D] FaultAdapter::new(
  epoch : @session.RunEpoch[D],
  composition : AdapterComposition,
  truth_point~ : @session.TruthPoint,
  direction~ : @session.FaultDirection,
  target? : String = "link-session",
  codec~ : EnvelopeCodec[E],
  plan~ : @fault.BoundedFaultPlan,
) -> FaultAdapter[E] raise @session.SessionError {
  composition.validate_epoch(epoch)
  if epoch.execution() is @session.LiveRun {
    raise @session.SessionError::PermissionDenied(
      "live Run Epoch requires FaultAdapter::new_live",
    )
  }
  if !adapter_composition_has_stage(composition, @session.FaultDecorator) {
    raise @session.SessionError::InvalidLifecycle(
      "FaultAdapter requires a frozen Fault decorator",
    )
  }
  if codec.family() != epoch.family() {
    raise @session.SessionError::InvalidEnvelope(
      "FaultAdapter codec family does not match Run Epoch",
    )
  }
  guard epoch.fault_plan_digest() is Some(frozen_plan_digest) else {
    raise @session.SessionError::InvalidLifecycle(
      "FaultAdapter requires a frozen FaultPlan digest",
    )
  }
  if frozen_plan_digest.value() != plan.digest() {
    raise @session.SessionError::InvalidLifecycle(
      "FaultAdapter plan does not match frozen FaultPlan digest",
    )
  }
  if epoch.family_fault_executor_count() != 0 {
    raise @session.SessionError::Unsupported(
      "B7 FaultAdapter supports the generic fault engine only; family executor delegation is deferred",
    )
  }
  {
    codec,
    executor: @fault_provider.ProviderFaultExecutor::offline(
      epoch, truth_point, direction, target, plan,
    ) catch {
      error =>
        raise @session.SessionError::InvalidLifecycle(
          "provider fault binding failed: " + @debug.to_string(error),
        )
    },
    target,
    live_requires_recording: false,
  }
}

///|
pub fn[E, D] FaultAdapter::new_live(
  epoch : @session.RunEpoch[D],
  composition : AdapterComposition,
  codec~ : EnvelopeCodec[E],
  plan~ : @fault.BoundedFaultPlan,
  grant~ : @session.LiveFaultProviderGrant,
) -> FaultAdapter[E] raise @session.SessionError {
  composition.validate_epoch(epoch)
  if !adapter_composition_has_stage(composition, @session.FaultDecorator) ||
    codec.family() != epoch.family() {
    raise @session.SessionError::InvalidLifecycle(
      "live FaultAdapter requires matching family and frozen Fault decorator",
    )
  }
  {
    codec,
    executor: @fault_provider.ProviderFaultExecutor::live(epoch, grant, plan) catch {
      error =>
        raise @session.SessionError::InvalidLifecycle(
          "live provider fault binding failed: " + @debug.to_string(error),
        )
    },
    target: grant.target(),
    live_requires_recording: true,
  }
}

///|
pub fn[E] FaultAdapter::apply(
  self : FaultAdapter[E],
  truth_point : @session.TruthPoint,
  direction : @session.FaultDirection,
  envelope : E,
  now_ns : Int64,
) -> FaultedFrames[E] raise Error {
  if self.live_requires_recording {
    raise @session.SessionError::PermissionDenied(
      "live FaultAdapter output requires apply_recorded",
    )
  }
  self.apply_bound(truth_point, direction, envelope, now_ns)
}

///|
pub fn[E, D] FaultAdapter::apply_recorded(
  self : FaultAdapter[E],
  recording : RecordingAdapter[E],
  context : @session.OperationContext[D],
  truth_point : @session.TruthPoint,
  direction : @session.FaultDirection,
  envelope : E,
  now_ns : Int64,
) -> FaultedFrames[E] raise Error {
  if context.epoch_id() != recording.epoch_id {
    raise @session.SessionError::InvalidLifecycle(
      "provider fault recording context belongs to another Run Epoch",
    )
  }
  if context.logical_time().domain() != recording.clock_domain {
    raise @session.SessionError::ClockDomainMismatch(
      recording.clock_domain,
      context.logical_time().domain(),
    )
  }
  if self.live_requires_recording {
    let outcome = self.executor.apply_recorded(
      recording.recorder,
      truth_point,
      direction,
      self.target,
      self.codec.encode(envelope),
      now_ns,
      task_id=context.task_id().value(),
      channel_id=adapter_channel_id_value(context.channel_id()),
      local_sequence=context.local_sequence(),
      parent_event_id=context.parent_event_id().map(fn(id) { id.value() }),
    )
    let result = self.decode_outcome(outcome)
    guard outcome.recorded_fact() is Some(fact) else {
      raise @session.SessionError::InvalidLifecycle(
        "live provider output lacks a flushed recording fact",
      )
    }
    result.provider_fact = Some(fact)
    return result
  }
  let result = self.apply_bound(truth_point, direction, envelope, now_ns)
  if result.lineage is None {
    return result
  }
  let fact = result.provider_outcome.claim_fact()
  match recording.observe_fault_fact(context, fact) {
    @trace.Recorded(_) => {
      recording.flush_recorded()
      result.provider_fact = Some(fact)
      result
    }
    @trace.DroppedIncomplete(..) =>
      raise @session.SessionError::InvalidLifecycle(
        "fault output cannot be released after incomplete recording",
      )
  }
}

///|
fn[E] FaultAdapter::decode_outcome(
  self : FaultAdapter[E],
  outcome : @fault_provider.ProviderFaultOutcome,
) -> FaultedFrames[E] raise Error {
  let frames : Array[E] = []
  for index in 0..<outcome.frame_count() {
    guard outcome.frame_at(index) is Some(bytes) else {
      raise @session.SessionError::InvalidLifecycle(
        "fault outcome frame index is invalid",
      )
    }
    frames.push(self.codec.decode(bytes))
  }
  {
    frames,
    lineage: outcome.lineage(),
    provider_outcome: outcome,
    provider_fact: None,
    held: outcome.is_held(),
    dropped: outcome.is_dropped(),
  }
}

///|
fn[E] FaultAdapter::apply_bound(
  self : FaultAdapter[E],
  truth_point : @session.TruthPoint,
  direction : @session.FaultDirection,
  envelope : E,
  now_ns : Int64,
) -> FaultedFrames[E] raise Error {
  let outcome = self.executor.apply(
    truth_point,
    direction,
    self.target,
    self.codec.encode(envelope),
    now_ns,
  )
  self.decode_outcome(outcome)
}

///|
pub fn[E] FaultAdapter::release_ready(
  self : FaultAdapter[E],
  now_ns : Int64,
) -> Array[E] raise Error {
  let frames : Array[E] = []
  for bytes in self.executor.release_ready(now_ns) {
    frames.push(self.codec.decode(bytes))
  }
  frames
}

///|
pub fn[E] FaultAdapter::finish(
  self : FaultAdapter[E],
) -> Unit raise @fault.SessionFaultError {
  self.executor.finish()
}

///|
pub struct ReplayAdapter[E] {
  priv composition : AdapterComposition
  priv codec : EnvelopeCodec[E]
  priv replay : @trace.StrictDuplexReplay
}

///|
pub fn[E, D] ReplayAdapter::new(
  epoch : @session.RunEpoch[D],
  composition~ : AdapterComposition,
  codec~ : EnvelopeCodec[E],
  artifact~ : @trace.SessionTraceArtifact,
  view~ : @trace.TranscriptView,
) -> ReplayAdapter[E] raise Error {
  composition.validate_epoch(epoch)
  if composition.backend_id != "lockwire.replay" {
    raise @session.SessionError::InvalidLifecycle(
      "ReplayAdapter requires lockwire.replay backend composition",
    )
  }
  if codec.family() != epoch.family() ||
    artifact.header().link_family() != epoch.family() {
    raise @session.SessionError::InvalidEnvelope(
      "ReplayAdapter codec/artifact family does not match Run Epoch",
    )
  }
  {
    composition,
    codec,
    replay: @trace.StrictDuplexReplay::open(
      artifact~,
      expected_capabilities_digest=epoch.negotiated_capabilities_digest(),
      expected_decorator_pipeline_digest=epoch.decorator_pipeline_digest(),
      view~,
    ),
  }
}

///|
pub fn[E] ReplayAdapter::expect_tx(
  self : ReplayAdapter[E],
  truth_point : @session.TruthPoint,
  logical_ns : Int64,
  envelope : E,
) -> Unit raise Error {
  ignore(self.composition)
  self.replay.expect_tx(truth_point, logical_ns, self.codec.encode(envelope))
}

///|
pub fn[E] ReplayAdapter::next_rx(
  self : ReplayAdapter[E],
  deadline_ns : Int64,
) -> E raise Error {
  self.codec.decode(self.replay.next_rx(deadline_ns).payload)
}

///|
pub fn[E] ReplayAdapter::finish(
  self : ReplayAdapter[E],
) -> Unit raise @trace.SessionTraceError {
  self.replay.finish()
}

///|
fn adapter_stage_order(
  recording : Bool,
  fault : Bool,
) -> Array[@session.DecoratorKind] {
  let stages : Array[@session.DecoratorKind] = []
  if recording {
    stages.push(@session.RecordingDecorator)
  }
  if fault {
    stages.push(@session.FaultDecorator)
  }
  stages.push(@session.SessionBackend)
  stages
}

///|
fn adapter_composition_has_stage(
  composition : AdapterComposition,
  expected : @session.DecoratorKind,
) -> Bool {
  for index in 0..<composition.pipeline.stage_count() {
    if composition.pipeline.stage_at(index) == Some(expected) {
      return true
    }
  }
  false
}

///|
fn[E, D] sim_frame_precedes(
  left : SimFrame[E, D],
  right : SimFrame[E, D],
) -> Bool {
  if left.ready_at.ns() != right.ready_at.ns() {
    return left.ready_at.ns() < right.ready_at.ns()
  }
  if left.context.logical_time().ns() != right.context.logical_time().ns() {
    return left.context.logical_time().ns() < right.context.logical_time().ns()
  }
  if left.context.task_id() != right.context.task_id() {
    return left.context.task_id() < right.context.task_id()
  }
  if left.context.channel_id() != right.context.channel_id() {
    return adapter_channel_id_value(left.context.channel_id()) <
      adapter_channel_id_value(right.context.channel_id())
  }
  left.context.local_sequence() < right.context.local_sequence()
}

///|
fn adapter_channel_id_value(channel_id : @core.ChannelId) -> Int {
  match channel_id {
    @core.ChannelId(value) => value
  }
}

///|
fn validate_truth_direction(
  truth_point : @session.TruthPoint,
  direction : @trace.TranscriptDirection,
) -> Unit raise @trace.SessionTraceError {
  let tx = truth_point is @session.ProtocolTx || truth_point is @session.WireTx
  if tx != (direction is @trace.TranscriptTx) {
    raise @trace.SessionTraceError::InvalidConfig(
      "truth point and transcript direction disagree",
    )
  }
}
