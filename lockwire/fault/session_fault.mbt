///|
/// Bounded Link Session fault engine and typed family extension seam.

///|
pub(all) suberror SessionFaultError {
  InvalidFaultConfig(String)
  UnsupportedFamilyFault(String)
  RejectFault(String)
  FaultResourceExhausted(String)
  FamilyExecutorFailed(String)
} derive(Eq, Debug)

///|
pub(all) enum FaultOverflowPolicy {
  RejectFaultOnOverflow
  FailEpochOnOverflow
} derive(Eq, Debug, Compare)

///|
pub struct FaultBufferBudget {
  priv max_frames : Int
  priv max_octets : Int
  priv max_hold_ns : Int64
  priv overflow_policy : FaultOverflowPolicy
}

///|
pub fn FaultBufferBudget::new(
  max_frames~ : Int,
  max_octets~ : Int,
  max_hold_ns~ : Int64,
  overflow_policy? : FaultOverflowPolicy = RejectFaultOnOverflow,
) -> FaultBufferBudget raise SessionFaultError {
  if max_frames <= 0 || max_octets <= 0 || max_hold_ns < 0L {
    raise SessionFaultError::InvalidFaultConfig("invalid FaultBufferBudget")
  }
  { max_frames, max_octets, max_hold_ns, overflow_policy }
}

///|
pub fn FaultBufferBudget::max_frames(self : FaultBufferBudget) -> Int {
  self.max_frames
}

///|
pub fn FaultBufferBudget::max_octets(self : FaultBufferBudget) -> Int {
  self.max_octets
}

///|
pub fn FaultBufferBudget::max_hold_ns(self : FaultBufferBudget) -> Int64 {
  self.max_hold_ns
}

///|
pub fn FaultBufferBudget::overflow_policy(
  self : FaultBufferBudget,
) -> FaultOverflowPolicy {
  self.overflow_policy
}

///|
pub struct FaultLineage {
  priv input_frame_digest : Int64
  priv output_frame_digests : Array[Int64]
  priv mechanism : @session.FaultMechanism
  priv step : Int
  priv copied : Bool
} derive(Eq, Debug)

///|
pub fn FaultLineage::input_frame_digest(self : FaultLineage) -> Int64 {
  self.input_frame_digest
}

///|
pub fn FaultLineage::output_frame_digest_count(self : FaultLineage) -> Int {
  self.output_frame_digests.length()
}

///|
pub fn FaultLineage::output_frame_digest_at(
  self : FaultLineage,
  index : Int,
) -> Int64? {
  if index < 0 || index >= self.output_frame_digests.length() {
    None
  } else {
    Some(self.output_frame_digests[index])
  }
}

///|
pub fn FaultLineage::mechanism(self : FaultLineage) -> @session.FaultMechanism {
  self.mechanism
}

///|
pub fn FaultLineage::step(self : FaultLineage) -> Int {
  self.step
}

///|
pub fn FaultLineage::copied(self : FaultLineage) -> Bool {
  self.copied
}

///|
pub struct SessionFaultOutcome {
  priv frames : Array[Bytes]
  priv lineage : FaultLineage?
  priv held : Bool
  priv dropped : Bool
}

///|
pub fn SessionFaultOutcome::frame_count(self : SessionFaultOutcome) -> Int {
  self.frames.length()
}

///|
pub fn SessionFaultOutcome::frame_at(
  self : SessionFaultOutcome,
  index : Int,
) -> Bytes? {
  if index < 0 || index >= self.frames.length() {
    None
  } else {
    Some(copy_fault_bytes(self.frames[index]))
  }
}

///|
pub fn SessionFaultOutcome::lineage(
  self : SessionFaultOutcome,
) -> FaultLineage? {
  self.lineage
}

///|
pub fn SessionFaultOutcome::is_held(self : SessionFaultOutcome) -> Bool {
  self.held
}

///|
pub fn SessionFaultOutcome::is_dropped(self : SessionFaultOutcome) -> Bool {
  self.dropped
}

///|
pub struct SessionFaultRule {
  priv kind : FaultKind
  priv schedule : FaultSchedule
  priv mut fired_count : Int
}

///|
pub fn SessionFaultRule::new(
  kind~ : FaultKind,
  schedule~ : FaultSchedule,
) -> SessionFaultRule {
  { kind, schedule, fired_count: 0 }
}

///|
priv struct BufferedFaultFrame {
  payload : Bytes
  release_at_ns : Int64
  mechanism : @session.FaultMechanism
  step : Int
}

///|
pub struct BoundedFaultPlan {
  priv rules : Array[SessionFaultRule]
  priv budget : FaultBufferBudget
  priv mut buffered : Array[BufferedFaultFrame]
  priv mut buffered_octets : Int
  priv mut step : Int
  priv digest : Int64
}

///|
pub fn BoundedFaultPlan::new(
  seed~ : Int,
  rules~ : Array[SessionFaultRule],
  budget~ : FaultBufferBudget,
) -> BoundedFaultPlan raise SessionFaultError {
  if rules.is_empty() {
    raise SessionFaultError::InvalidFaultConfig(
      "bounded fault plan requires at least one rule",
    )
  }
  for rule in rules {
    validate_session_fault_rule(rule)
  }
  let owned_rules : Array[SessionFaultRule] = rules.map(fn(rule) {
    { kind: rule.kind, schedule: rule.schedule, fired_count: 0 }
  })
  {
    rules: owned_rules,
    budget,
    buffered: [],
    buffered_octets: 0,
    step: 0,
    digest: bounded_fault_plan_digest(seed, owned_rules, budget),
  }
}

///|
pub fn BoundedFaultPlan::digest(self : BoundedFaultPlan) -> Int64 {
  self.digest
}

///|
pub fn BoundedFaultPlan::step(self : BoundedFaultPlan) -> Int {
  self.step
}

///|
pub fn BoundedFaultPlan::buffered_frame_count(self : BoundedFaultPlan) -> Int {
  self.buffered.length()
}

///|
pub fn BoundedFaultPlan::buffered_octets(self : BoundedFaultPlan) -> Int {
  self.buffered_octets
}

///|
pub fn BoundedFaultPlan::apply(
  self : BoundedFaultPlan,
  payload : Bytes,
  now_ns : Int64,
) -> SessionFaultOutcome raise SessionFaultError {
  if now_ns < 0L {
    raise SessionFaultError::InvalidFaultConfig(
      "fault logical time cannot be negative",
    )
  }
  let kind = self.next_fault_kind()
  let outcome = match kind {
    None => self.forward_with_reorder_release(payload)
    Some(Delay(duration)) => self.apply_delay(payload, now_ns, duration.ns())
    Some(Drop) =>
      session_fault_outcome(
        [],
        Some(fault_lineage(payload, [], @session.Drop, self.step, copied=false)),
        held=false,
        dropped=true,
      )
    Some(Corrupt(offset~, value~)) => {
      if offset >= payload.length() {
        raise SessionFaultError::RejectFault(
          "corrupt offset is outside the input frame",
        )
      }
      if payload[offset] == value {
        raise SessionFaultError::RejectFault(
          "corrupt value must change the input frame",
        )
      }
      let output = fault_corrupt_copy(payload, offset, value)
      session_fault_outcome(
        [output],
        Some(
          fault_lineage(
            payload,
            [output],
            @session.Corrupt,
            self.step,
            copied=true,
          ),
        ),
        held=false,
        dropped=false,
      )
    }
    Some(Duplicate) => {
      let first = copy_fault_bytes(payload)
      let second = copy_fault_bytes(payload)
      session_fault_outcome(
        [first, second],
        Some(
          fault_lineage(
            payload,
            [first, second],
            @session.Duplicate,
            self.step,
            copied=true,
          ),
        ),
        held=false,
        dropped=false,
      )
    }
    Some(Reorder) => self.apply_reorder(payload, now_ns)
    Some(_) =>
      raise SessionFaultError::UnsupportedFamilyFault(
        "BoundedFaultPlan delegates family fault kinds to a typed executor",
      )
  }
  self.step += 1
  outcome
}

///|
pub fn BoundedFaultPlan::release_ready(
  self : BoundedFaultPlan,
  now_ns : Int64,
) -> Array[Bytes] raise SessionFaultError {
  if now_ns < 0L {
    raise SessionFaultError::InvalidFaultConfig(
      "fault logical time cannot be negative",
    )
  }
  let ready : Array[Bytes] = []
  for frame in self.buffered {
    if frame.mechanism is @session.Delay && frame.release_at_ns <= now_ns {
      ready.push(copy_fault_bytes(frame.payload))
      self.buffered_octets -= frame.payload.length()
    }
  }
  self.buffered = self.buffered.filter(fn(frame) {
    !(frame.mechanism is @session.Delay && frame.release_at_ns <= now_ns)
  })
  ready
}

///|
pub fn BoundedFaultPlan::finish(
  self : BoundedFaultPlan,
) -> Unit raise SessionFaultError {
  if !self.buffered.is_empty() {
    raise SessionFaultError::FaultResourceExhausted(
      "fault buffer is not drained",
    )
  }
}

///|
fn BoundedFaultPlan::next_fault_kind(self : BoundedFaultPlan) -> FaultKind? {
  for rule in self.rules {
    if session_fault_schedule_fires(rule, self.step) {
      return Some(rule.kind)
    }
  }
  None
}

///|
fn BoundedFaultPlan::apply_delay(
  self : BoundedFaultPlan,
  payload : Bytes,
  now_ns : Int64,
  delay_ns : Int64,
) -> SessionFaultOutcome raise SessionFaultError {
  if delay_ns < 0L || delay_ns > self.budget.max_hold_ns {
    return self.reject_or_fail("delay exceeds FaultBuffer hold budget")
  }
  let release_at_ns = now_ns + delay_ns
  if release_at_ns < now_ns {
    return self.reject_or_fail("delay release time overflows Int64")
  }
  self.ensure_buffer_capacity(payload.length())
  let owned = copy_fault_bytes(payload)
  self.buffered.push({
    payload: owned,
    release_at_ns,
    mechanism: @session.Delay,
    step: self.step,
  })
  self.buffered_octets += owned.length()
  session_fault_outcome(
    [],
    Some(fault_lineage(payload, [], @session.Delay, self.step, copied=true)),
    held=true,
    dropped=false,
  )
}

///|
fn BoundedFaultPlan::apply_reorder(
  self : BoundedFaultPlan,
  payload : Bytes,
  now_ns : Int64,
) -> SessionFaultOutcome raise SessionFaultError {
  ignore(now_ns)
  self.ensure_buffer_capacity(payload.length())
  let owned = copy_fault_bytes(payload)
  self.buffered.push({
    payload: owned,
    release_at_ns: -1L,
    mechanism: @session.Reorder,
    step: self.step,
  })
  self.buffered_octets += owned.length()
  session_fault_outcome(
    [],
    Some(fault_lineage(payload, [], @session.Reorder, self.step, copied=true)),
    held=true,
    dropped=false,
  )
}

///|
fn BoundedFaultPlan::forward_with_reorder_release(
  self : BoundedFaultPlan,
  payload : Bytes,
) -> SessionFaultOutcome {
  let frames : Array[Bytes] = [copy_fault_bytes(payload)]
  let mut released : BufferedFaultFrame? = None
  for frame in self.buffered {
    if released is None && frame.mechanism is @session.Reorder {
      released = Some(frame)
    }
  }
  match released {
    Some(frame) => {
      frames.push(copy_fault_bytes(frame.payload))
      self.buffered_octets -= frame.payload.length()
      let mut removed = false
      self.buffered = self.buffered.filter(fn(item) {
        if !removed &&
          item.mechanism is @session.Reorder &&
          item.step == frame.step {
          removed = true
          false
        } else {
          true
        }
      })
      session_fault_outcome(
        frames,
        Some(
          fault_lineage(
            frame.payload,
            frames,
            @session.Reorder,
            frame.step,
            copied=true,
          ),
        ),
        held=false,
        dropped=false,
      )
    }
    None => session_fault_outcome(frames, None, held=false, dropped=false)
  }
}

///|
fn BoundedFaultPlan::ensure_buffer_capacity(
  self : BoundedFaultPlan,
  octets : Int,
) -> Unit raise SessionFaultError {
  if self.buffered.length() + 1 > self.budget.max_frames ||
    self.buffered_octets + octets > self.budget.max_octets {
    match self.budget.overflow_policy {
      RejectFaultOnOverflow =>
        raise SessionFaultError::RejectFault("FaultBuffer budget exceeded")
      FailEpochOnOverflow =>
        raise SessionFaultError::FaultResourceExhausted(
          "FaultBuffer budget exceeded",
        )
    }
  }
}

///|
fn BoundedFaultPlan::reject_or_fail(
  self : BoundedFaultPlan,
  reason : String,
) -> SessionFaultOutcome raise SessionFaultError {
  match self.budget.overflow_policy {
    RejectFaultOnOverflow => raise SessionFaultError::RejectFault(reason)
    FailEpochOnOverflow =>
      raise SessionFaultError::FaultResourceExhausted(reason)
  }
}

///|
pub struct FamilyFaultCapability {
  priv extension_id : String
  priv schema_version : Int
  priv family : @session.LinkFamily
  priv kind_ids : Array[String]
  priv truth_points : Array[@session.TruthPoint]
  priv max_hits : Int
  priv max_frame_octets : Int
  priv max_hold_ns : Int64
  priv digest : Int64
}

///|
pub fn FamilyFaultCapability::new(
  extension_id~ : String,
  schema_version~ : Int,
  family~ : @session.LinkFamily,
  kind_ids~ : Array[String],
  truth_points~ : Array[@session.TruthPoint],
  max_hits~ : Int,
  max_frame_octets~ : Int,
  max_hold_ns~ : Int64,
) -> FamilyFaultCapability raise SessionFaultError {
  if extension_id == "" ||
    schema_version <= 0 ||
    kind_ids.is_empty() ||
    truth_points.is_empty() ||
    max_hits <= 0 ||
    max_frame_octets <= 0 ||
    max_hold_ns < 0L ||
    has_duplicate_fault_strings(kind_ids) ||
    has_duplicate_fault_truth_points(truth_points) {
    raise SessionFaultError::InvalidFaultConfig(
      "invalid family fault capability",
    )
  }
  let kind_ids = canonical_fault_strings(kind_ids)
  let truth_points = canonical_fault_truth_points(truth_points)
  {
    extension_id,
    schema_version,
    family,
    kind_ids,
    truth_points,
    max_hits,
    max_frame_octets,
    max_hold_ns,
    digest: family_fault_capability_digest(
      extension_id, schema_version, family, kind_ids, truth_points, max_hits, max_frame_octets,
      max_hold_ns,
    ),
  }
}

///|
pub fn FamilyFaultCapability::extension_id(
  self : FamilyFaultCapability,
) -> String {
  self.extension_id
}

///|
pub fn FamilyFaultCapability::schema_version(
  self : FamilyFaultCapability,
) -> Int {
  self.schema_version
}

///|
pub fn FamilyFaultCapability::family(
  self : FamilyFaultCapability,
) -> @session.LinkFamily {
  self.family
}

///|
pub fn FamilyFaultCapability::digest(self : FamilyFaultCapability) -> Int64 {
  self.digest
}

///|
pub fn FamilyFaultCapability::executor_binding(
  self : FamilyFaultCapability,
) -> @session.FamilyFaultExecutorBinding raise @session.SessionError {
  @session.FamilyFaultExecutorBinding::new(
    extension_id=self.extension_id,
    schema_version=self.schema_version,
    capability_digest=self.digest,
  )
}

///|
pub struct FamilyFaultRequirement {
  priv extension_id : String
  priv schema_version : Int
  priv family : @session.LinkFamily
  priv kind_id : String
  priv truth_point : @session.TruthPoint
  priv max_hits : Int
  priv max_frame_octets : Int
  priv max_hold_ns : Int64
}

///|
pub fn FamilyFaultRequirement::new(
  extension_id~ : String,
  schema_version~ : Int,
  family~ : @session.LinkFamily,
  kind_id~ : String,
  truth_point~ : @session.TruthPoint,
  max_hits~ : Int,
  max_frame_octets~ : Int,
  max_hold_ns~ : Int64,
) -> FamilyFaultRequirement raise SessionFaultError {
  if extension_id == "" ||
    schema_version <= 0 ||
    kind_id == "" ||
    max_hits <= 0 ||
    max_frame_octets <= 0 ||
    max_hold_ns < 0L {
    raise SessionFaultError::InvalidFaultConfig(
      "invalid family fault requirement",
    )
  }
  {
    extension_id,
    schema_version,
    family,
    kind_id,
    truth_point,
    max_hits,
    max_frame_octets,
    max_hold_ns,
  }
}

///|
pub struct NegotiatedFamilyFault {
  priv capability : FamilyFaultCapability
  priv requirement : FamilyFaultRequirement
}

///|
pub fn negotiate_family_fault(
  capability : FamilyFaultCapability,
  requirement : FamilyFaultRequirement,
) -> NegotiatedFamilyFault raise SessionFaultError {
  if capability.extension_id != requirement.extension_id ||
    capability.schema_version != requirement.schema_version ||
    capability.family != requirement.family ||
    !capability.kind_ids.contains(requirement.kind_id) ||
    !capability.truth_points.contains(requirement.truth_point) ||
    capability.max_hits < requirement.max_hits ||
    capability.max_frame_octets < requirement.max_frame_octets ||
    capability.max_hold_ns < requirement.max_hold_ns {
    raise SessionFaultError::UnsupportedFamilyFault(
      "family fault capability does not satisfy requirement",
    )
  }
  { capability, requirement }
}

///|
pub fn NegotiatedFamilyFault::capability_digest(
  self : NegotiatedFamilyFault,
) -> Int64 {
  self.capability.digest
}

///|
pub fn NegotiatedFamilyFault::binding(
  self : NegotiatedFamilyFault,
) -> @session.FamilyFaultExecutorBinding raise @session.SessionError {
  self.capability.executor_binding()
}

///|
pub struct FamilyFaultRequest {
  priv extension_id : String
  priv schema_version : Int
  priv kind_id : String
  priv kind : FaultKind
  priv truth_point : @session.TruthPoint
}

///|
pub fn FamilyFaultRequest::new(
  extension_id~ : String,
  schema_version~ : Int,
  kind_id~ : String,
  kind~ : FaultKind,
  truth_point~ : @session.TruthPoint,
) -> FamilyFaultRequest raise SessionFaultError {
  if extension_id == "" || schema_version <= 0 || kind_id == "" {
    raise SessionFaultError::InvalidFaultConfig("invalid family fault request")
  }
  { extension_id, schema_version, kind_id, kind, truth_point }
}

///|
pub fn FamilyFaultRequest::extension_id(self : FamilyFaultRequest) -> String {
  self.extension_id
}

///|
pub fn FamilyFaultRequest::schema_version(self : FamilyFaultRequest) -> Int {
  self.schema_version
}

///|
pub fn FamilyFaultRequest::kind_id(self : FamilyFaultRequest) -> String {
  self.kind_id
}

///|
pub fn FamilyFaultRequest::kind(self : FamilyFaultRequest) -> FaultKind {
  self.kind
}

///|
pub fn FamilyFaultRequest::truth_point(
  self : FamilyFaultRequest,
) -> @session.TruthPoint {
  self.truth_point
}

///|
pub struct FamilyFaultExecutor[E] {
  priv negotiated : NegotiatedFamilyFault
  priv execute_fn : (FamilyFaultRequest, E) -> Array[E] raise SessionFaultError
}

///|
pub fn[E] FamilyFaultExecutor::new(
  negotiated~ : NegotiatedFamilyFault,
  execute_fn~ : (FamilyFaultRequest, E) -> Array[E] raise SessionFaultError,
) -> FamilyFaultExecutor[E] {
  { negotiated, execute_fn }
}

///|
pub fn[E] FamilyFaultExecutor::capability_digest(
  self : FamilyFaultExecutor[E],
) -> Int64 {
  self.negotiated.capability.digest
}

///|
pub fn[E] FamilyFaultExecutor::binding(
  self : FamilyFaultExecutor[E],
) -> @session.FamilyFaultExecutorBinding raise @session.SessionError {
  self.negotiated.binding()
}

///|
pub fn[E] FamilyFaultExecutor::execute(
  self : FamilyFaultExecutor[E],
  request : FamilyFaultRequest,
  envelope : E,
) -> Array[E] raise SessionFaultError {
  let requirement = self.negotiated.requirement
  if request.extension_id != requirement.extension_id ||
    request.schema_version != requirement.schema_version ||
    request.kind_id != requirement.kind_id ||
    request.truth_point != requirement.truth_point {
    raise SessionFaultError::UnsupportedFamilyFault(
      "family fault request does not match negotiated executor scope",
    )
  }
  (self.execute_fn)(request, envelope)
}

///|
fn session_fault_schedule_fires(rule : SessionFaultRule, step : Int) -> Bool {
  let fires = match rule.schedule {
    Always => true
    Once => rule.fired_count == 0
    CountDown(count) => count > 0 && rule.fired_count < count
    AfterStep(after) => step >= after
    AtStep(at) => step == at && rule.fired_count == 0
  }
  if fires {
    rule.fired_count += 1
  }
  fires
}

///|
fn session_fault_outcome(
  frames : Array[Bytes],
  lineage : FaultLineage?,
  held~ : Bool,
  dropped~ : Bool,
) -> SessionFaultOutcome {
  { frames: frames.map(copy_fault_bytes), lineage, held, dropped }
}

///|
fn fault_lineage(
  input : Bytes,
  outputs : Array[Bytes],
  mechanism : @session.FaultMechanism,
  step : Int,
  copied~ : Bool,
) -> FaultLineage {
  {
    input_frame_digest: @trace.session_payload_digest(input),
    output_frame_digests: outputs.map(@trace.session_payload_digest),
    mechanism,
    step,
    copied,
  }
}

///|
fn fault_corrupt_copy(payload : Bytes, offset : Int, value : Byte) -> Bytes {
  let output = copy_fault_bytes(payload)
  if offset < 0 || offset >= output.length() {
    return output
  }
  let values = copy_fault_bytes_to_array(output)
  values[offset] = value
  Bytes::from_array(values)
}

///|
fn copy_fault_bytes(payload : Bytes) -> Bytes {
  Bytes::from_array(copy_fault_bytes_to_array(payload))
}

///|
fn copy_fault_bytes_to_array(payload : Bytes) -> Array[Byte] {
  let output : Array[Byte] = []
  for index in 0..<payload.length() {
    output.push(payload[index])
  }
  output
}

///|
fn bounded_fault_plan_digest(
  seed : Int,
  rules : Array[SessionFaultRule],
  budget : FaultBufferBudget,
) -> Int64 {
  let mut digest = fault_digest_mix(211L, Int64::from_int(seed))
  for rule in rules {
    digest = bounded_fault_kind_digest(digest, rule.kind)
    digest = fault_digest_mix(
      digest,
      Int64::from_int(fault_schedule_code(rule.schedule)),
    )
    digest = fault_digest_mix(
      digest,
      Int64::from_int(fault_schedule_argument(rule.schedule)),
    )
  }
  digest = fault_digest_mix(digest, Int64::from_int(budget.max_frames))
  digest = fault_digest_mix(digest, Int64::from_int(budget.max_octets))
  digest = fault_digest_mix(digest, budget.max_hold_ns)
  fault_digest_mix(
    digest,
    Int64::from_int(
      match budget.overflow_policy {
        RejectFaultOnOverflow => 1
        FailEpochOnOverflow => 2
      },
    ),
  )
}

///|
fn validate_session_fault_rule(
  rule : SessionFaultRule,
) -> Unit raise SessionFaultError {
  match rule.schedule {
    CountDown(count) if count <= 0 =>
      raise SessionFaultError::InvalidFaultConfig(
        "fault CountDown must be positive",
      )
    AfterStep(step) | AtStep(step) if step < 0 =>
      raise SessionFaultError::InvalidFaultConfig(
        "fault schedule step cannot be negative",
      )
    _ => ()
  }
  match rule.kind {
    Delay(duration) if duration.ns() < 0L =>
      raise SessionFaultError::InvalidFaultConfig(
        "fault delay cannot be negative",
      )
    Corrupt(offset~, ..) if offset < 0 =>
      raise SessionFaultError::InvalidFaultConfig(
        "fault corrupt offset cannot be negative",
      )
    Delay(_) | Drop | Corrupt(..) | Duplicate | Reorder => ()
    _ =>
      raise SessionFaultError::UnsupportedFamilyFault(
        "family fault kinds require a typed FamilyFaultExecutor",
      )
  }
}

///|
fn bounded_fault_kind_digest(initial : Int64, kind : FaultKind) -> Int64 {
  let mut digest = fault_digest_mix(initial, Int64::from_int(kind.code()))
  match kind {
    Delay(duration) => fault_digest_mix(digest, duration.ns())
    Corrupt(offset~, value~) => {
      digest = fault_digest_mix(digest, Int64::from_int(offset))
      fault_digest_mix(digest, Int64::from_int(value.to_int()))
    }
    Drop | Duplicate | Reorder => digest
    _ => fault_digest_mix(digest, 1000L)
  }
}

///|
fn family_fault_capability_digest(
  extension_id : String,
  schema_version : Int,
  family : @session.LinkFamily,
  kind_ids : Array[String],
  truth_points : Array[@session.TruthPoint],
  max_hits : Int,
  max_frame_octets : Int,
  max_hold_ns : Int64,
) -> Int64 {
  let mut digest = fault_digest_string(223L, extension_id)
  digest = fault_digest_mix(digest, Int64::from_int(schema_version))
  digest = fault_digest_mix(
    digest,
    Int64::from_int(
      match family {
        @session.Ethernet => 1
        @session.Can => 2
        @session.Serial => 3
      },
    ),
  )
  for kind_id in kind_ids {
    digest = fault_digest_string(digest, kind_id)
  }
  for point in truth_points {
    digest = fault_digest_mix(
      digest,
      Int64::from_int(
        match point {
          @session.ProtocolTx => 1
          @session.WireTx => 2
          @session.WireRx => 3
          @session.ProtocolRx => 4
        },
      ),
    )
  }
  digest = fault_digest_mix(digest, Int64::from_int(max_hits))
  digest = fault_digest_mix(digest, Int64::from_int(max_frame_octets))
  fault_digest_mix(digest, max_hold_ns)
}

///|
fn fault_schedule_code(value : FaultSchedule) -> Int {
  match value {
    Always => 1
    Once => 2
    CountDown(_) => 3
    AfterStep(_) => 4
    AtStep(_) => 5
  }
}

///|
fn fault_schedule_argument(value : FaultSchedule) -> Int {
  match value {
    Always | Once => 0
    CountDown(count) => count
    AfterStep(step) => step
    AtStep(step) => step
  }
}

///|
fn canonical_fault_strings(values : Array[String]) -> Array[String] {
  let out = values.copy()
  out.sort()
  out
}

///|
fn has_duplicate_fault_strings(values : Array[String]) -> Bool {
  let canonical = canonical_fault_strings(values)
  for index in 1..<canonical.length() {
    if canonical[index - 1] == canonical[index] {
      return true
    }
  }
  false
}

///|
fn canonical_fault_truth_points(
  values : Array[@session.TruthPoint],
) -> Array[@session.TruthPoint] {
  [@session.ProtocolTx, @session.WireTx, @session.WireRx, @session.ProtocolRx].filter(fn(
      point,
    ) {
      values.contains(point)
    },
  )
}

///|
fn has_duplicate_fault_truth_points(
  values : Array[@session.TruthPoint],
) -> Bool {
  canonical_fault_truth_points(values).length() != values.length()
}

///|
fn fault_digest_string(initial : Int64, value : String) -> Int64 {
  let mut digest = initial
  let bytes = @utf8.encode(value)
  for index in 0..<bytes.length() {
    digest = fault_digest_mix(digest, Int64::from_int(bytes[index].to_int()))
  }
  fault_digest_mix(digest, Int64::from_int(bytes.length()))
}

///|
fn fault_digest_mix(state : Int64, value : Int64) -> Int64 {
  let modulus = 1_000_000_007L
  let normalized = (value % modulus + modulus) % modulus
  (state * 269L + normalized + 1L) % modulus
}
