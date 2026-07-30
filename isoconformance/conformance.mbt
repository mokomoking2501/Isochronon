///|
/// Pure Object Contract and Global Protocol conformance checker.

///|
pub fn package_id() -> String {
  "isoconformance"
}

///|
pub fn interface_version() -> Int {
  1
}

///|
pub(all) suberror ConformanceError {
  InvalidFact(String)
  DuplicateObjectFact(Int64, String)
  DuplicateInteractionFact(Int64)
  DuplicateTimeoutActionFact(Int64, String)
  MissingTraceEvent(Int64)
  TraceTimeMismatch(Int64)
  TraceObservationTimeMismatch(Int64)
  InvalidSpecification(String)
} derive(Eq, Debug)

///|
pub struct ObjectObservation {
  priv event_id : Int64
  priv at : @clock.DomainInstant
  priv contract_id : @contract.ContractId
  priv producer : @protocol.Role
  priv value : @contract.ContractValue
  priv observed_ns : Int64?
} derive(Eq, Debug)

///|
pub fn ObjectObservation::new(
  event_id~ : Int64,
  at~ : @clock.DomainInstant,
  contract_id~ : @contract.ContractId,
  producer~ : @protocol.Role,
  value~ : @contract.ContractValue,
  observed_ns? : Int64? = None,
) -> ObjectObservation raise ConformanceError {
  if event_id <= 0L {
    raise InvalidFact("object observation event_id must be positive")
  }
  match observed_ns {
    Some(value) if value < 0L =>
      raise InvalidFact("object observation observed_ns must be non-negative")
    _ => ()
  }
  { event_id, at, contract_id, producer, value, observed_ns }
}

///|
pub fn ObjectObservation::event_id(self : ObjectObservation) -> Int64 {
  self.event_id
}

///|
pub fn ObjectObservation::at(self : ObjectObservation) -> @clock.DomainInstant {
  self.at
}

///|
pub fn ObjectObservation::contract_id(
  self : ObjectObservation,
) -> @contract.ContractId {
  self.contract_id
}

///|
pub fn ObjectObservation::producer(self : ObjectObservation) -> @protocol.Role {
  self.producer
}

///|
pub fn ObjectObservation::value(
  self : ObjectObservation,
) -> @contract.ContractValue {
  self.value
}

///|
pub fn ObjectObservation::observed_ns(self : ObjectObservation) -> Int64? {
  self.observed_ns
}

///|
pub struct TimeoutActionObservation {
  priv trigger_event_id : Int64
  priv contract_id : @contract.ContractId
  priv action : @contract.TimeoutPolicy
} derive(Eq, Debug)

///|
pub fn TimeoutActionObservation::new(
  trigger_event_id~ : Int64,
  contract_id~ : @contract.ContractId,
  action~ : @contract.TimeoutPolicy,
) -> TimeoutActionObservation raise ConformanceError {
  if trigger_event_id <= 0L {
    raise InvalidFact("timeout action trigger_event_id must be positive")
  }
  match action {
    @contract.TransitionTo(value) =>
      ignore(
        @contract.TimeoutPolicy::transition_to(value) catch {
          _ =>
            raise InvalidFact("timeout action transition identity is invalid")
        },
      )
    _ => ()
  }
  { trigger_event_id, contract_id, action }
}

///|
pub fn TimeoutActionObservation::trigger_event_id(
  self : TimeoutActionObservation,
) -> Int64 {
  self.trigger_event_id
}

///|
pub fn TimeoutActionObservation::contract_id(
  self : TimeoutActionObservation,
) -> @contract.ContractId {
  self.contract_id
}

///|
pub fn TimeoutActionObservation::action(
  self : TimeoutActionObservation,
) -> @contract.TimeoutPolicy {
  self.action
}

///|
pub(all) enum InteractionObservationKind {
  Message
  TimeoutSignal
  FaultSignal(String)
} derive(Eq, Debug)

///|
pub struct InteractionObservation {
  priv event_id : Int64
  priv at : @clock.DomainInstant
  priv kind : InteractionObservationKind
  priv interaction : @protocol.Interaction?
} derive(Eq, Debug)

///|
pub fn InteractionObservation::message(
  event_id~ : Int64,
  at~ : @clock.DomainInstant,
  interaction~ : @protocol.Interaction,
) -> InteractionObservation raise ConformanceError {
  if event_id <= 0L {
    raise InvalidFact("interaction event_id must be positive")
  }
  { event_id, at, kind: Message, interaction: Some(interaction) }
}

///|
pub fn InteractionObservation::timeout(
  event_id~ : Int64,
  at~ : @clock.DomainInstant,
) -> InteractionObservation raise ConformanceError {
  if event_id <= 0L {
    raise InvalidFact("timeout fact requires positive event")
  }
  { event_id, at, kind: TimeoutSignal, interaction: None }
}

///|
pub fn InteractionObservation::fault(
  event_id~ : Int64,
  at~ : @clock.DomainInstant,
  fault_id~ : String,
) -> InteractionObservation raise ConformanceError {
  if event_id <= 0L || fault_id.is_empty() {
    raise InvalidFact("fault fact requires positive event and identity")
  }
  { event_id, at, kind: FaultSignal(fault_id), interaction: None }
}

///|
pub fn InteractionObservation::event_id(self : InteractionObservation) -> Int64 {
  self.event_id
}

///|
pub fn InteractionObservation::at(
  self : InteractionObservation,
) -> @clock.DomainInstant {
  self.at
}

///|
pub fn InteractionObservation::kind(
  self : InteractionObservation,
) -> InteractionObservationKind {
  self.kind
}

///|
pub fn InteractionObservation::interaction(
  self : InteractionObservation,
) -> @protocol.Interaction? {
  self.interaction
}

///|
pub struct NormalizedRun {
  priv trace : @trace.RunTraceArtifact
  priv objects : Array[ObjectObservation]
  priv interactions : Array[InteractionObservation]
  priv timeout_actions : Array[TimeoutActionObservation]
}

///|
pub fn NormalizedRun::new(
  trace~ : @trace.RunTraceArtifact,
  objects? : Array[ObjectObservation] = [],
  interactions? : Array[InteractionObservation] = [],
  timeout_actions? : Array[TimeoutActionObservation] = [],
) -> NormalizedRun raise ConformanceError {
  let object_copy = objects.copy()
  let interaction_copy = interactions.copy()
  let timeout_action_copy = timeout_actions.copy()
  sort_object_observations(object_copy)
  sort_interaction_observations(interaction_copy)
  sort_timeout_action_observations(timeout_action_copy)
  validate_unique_object_facts(object_copy)
  validate_unique_interaction_facts(interaction_copy)
  validate_unique_timeout_action_facts(timeout_action_copy)
  for observation in object_copy {
    validate_object_trace_reference(trace, observation)
  }
  for observation in interaction_copy {
    validate_trace_reference(trace, observation.event_id(), observation.at())
  }
  for observation in timeout_action_copy {
    validate_trace_event_id(trace, observation.trigger_event_id())
  }
  {
    trace,
    objects: object_copy,
    interactions: interaction_copy,
    timeout_actions: timeout_action_copy,
  }
}

///|
pub fn NormalizedRun::trace(self : NormalizedRun) -> @trace.RunTraceArtifact {
  self.trace
}

///|
pub fn NormalizedRun::object_observations(
  self : NormalizedRun,
) -> Array[ObjectObservation] {
  self.objects.copy()
}

///|
pub fn NormalizedRun::interaction_observations(
  self : NormalizedRun,
) -> Array[InteractionObservation] {
  self.interactions.copy()
}

///|
pub fn NormalizedRun::timeout_action_observations(
  self : NormalizedRun,
) -> Array[TimeoutActionObservation] {
  self.timeout_actions.copy()
}

///|
pub(all) enum ConformanceStatus {
  Pass
  Fail
  Incomplete
} derive(Eq, Debug)

///|
pub fn ConformanceStatus::label(self : ConformanceStatus) -> String {
  match self {
    Pass => "pass"
    Fail => "fail"
    Incomplete => "incomplete"
  }
}

///|
pub(all) enum ConformanceViolationKind {
  UnknownContract
  ObjectSchema
  ObjectConstraint
  Authority
  MissingObjectObservation
  Freshness
  Timeout
  Validity
  MissingTimeoutAction
  TimeoutActionMismatch
  OrphanTimeoutAction
  UnexpectedInteraction
  MissingInteraction
  TraceTerminal
  TraceLoss
} derive(Eq, Debug)

///|
pub fn ConformanceViolationKind::label(
  self : ConformanceViolationKind,
) -> String {
  match self {
    UnknownContract => "unknown-contract"
    ObjectSchema => "object-schema"
    ObjectConstraint => "object-constraint"
    Authority => "authority"
    MissingObjectObservation => "missing-object-observation"
    Freshness => "freshness"
    Timeout => "timeout"
    Validity => "validity"
    MissingTimeoutAction => "missing-timeout-action"
    TimeoutActionMismatch => "timeout-action-mismatch"
    OrphanTimeoutAction => "orphan-timeout-action"
    UnexpectedInteraction => "unexpected-interaction"
    MissingInteraction => "missing-interaction"
    TraceTerminal => "trace-terminal"
    TraceLoss => "trace-loss"
  }
}

///|
pub(all) struct ConformanceViolation {
  kind : ConformanceViolationKind
  event_id : Int64?
  contract_id : String?
  role : String?
  message : String
} derive(Eq, Debug)

///|
pub(all) struct ConformanceEvidenceRef {
  event_id : Int64
  contract_id : String?
  interaction_label : String?
  timeout_action : String?
} derive(Eq, Debug)

///|
pub(all) enum TimeoutActionConformanceStatus {
  TimeoutActionMatched
  TimeoutActionMissing
  TimeoutActionMismatched
  TimeoutActionOrphan
} derive(Eq, Debug)

///|
pub fn TimeoutActionConformanceStatus::label(
  self : TimeoutActionConformanceStatus,
) -> String {
  match self {
    TimeoutActionMatched => "matched"
    TimeoutActionMissing => "missing"
    TimeoutActionMismatched => "mismatch"
    TimeoutActionOrphan => "orphan"
  }
}

///|
pub(all) struct TimeoutActionEvaluation {
  trigger_event_id : Int64
  contract_id : String
  expected_action : String
  observed_action : String
  status : TimeoutActionConformanceStatus
} derive(Eq, Debug)

///|
pub struct ConformanceVerdict {
  priv status : ConformanceStatus
  priv protocol_id : String
  priv checked_object_fact_count : Int
  priv checked_interaction_fact_count : Int
  priv checked_timeout_action_fact_count : Int
  priv matched_interaction_count : Int
  priv timeout_action_evaluations : Array[TimeoutActionEvaluation]
  priv violations : Array[ConformanceViolation]
  priv evidence : Array[ConformanceEvidenceRef]
  priv trace_digest : String
} derive(Debug)

///|
pub fn ConformanceVerdict::status(
  self : ConformanceVerdict,
) -> ConformanceStatus {
  self.status
}

///|
pub fn ConformanceVerdict::protocol_id(self : ConformanceVerdict) -> String {
  self.protocol_id
}

///|
pub fn ConformanceVerdict::checked_object_fact_count(
  self : ConformanceVerdict,
) -> Int {
  self.checked_object_fact_count
}

///|
pub fn ConformanceVerdict::checked_interaction_fact_count(
  self : ConformanceVerdict,
) -> Int {
  self.checked_interaction_fact_count
}

///|
pub fn ConformanceVerdict::checked_timeout_action_fact_count(
  self : ConformanceVerdict,
) -> Int {
  self.checked_timeout_action_fact_count
}

///|
pub fn ConformanceVerdict::matched_interaction_count(
  self : ConformanceVerdict,
) -> Int {
  self.matched_interaction_count
}

///|
pub fn ConformanceVerdict::timeout_action_evaluations(
  self : ConformanceVerdict,
) -> Array[TimeoutActionEvaluation] {
  self.timeout_action_evaluations.copy()
}

///|
pub fn ConformanceVerdict::violations(
  self : ConformanceVerdict,
) -> Array[ConformanceViolation] {
  self.violations.copy()
}

///|
pub fn ConformanceVerdict::evidence(
  self : ConformanceVerdict,
) -> Array[ConformanceEvidenceRef] {
  self.evidence.copy()
}

///|
pub fn ConformanceVerdict::trace_digest(self : ConformanceVerdict) -> String {
  self.trace_digest
}

///|
pub fn ConformanceVerdict::passes(self : ConformanceVerdict) -> Bool {
  self.status == Pass
}

///|
pub struct ConformanceChecker {
  priv contracts : @contract.ContractSet
  priv protocol : @protocol.GlobalProtocol
}

///|
pub fn ConformanceChecker::new(
  contracts~ : @contract.ContractSet,
  protocol~ : @protocol.GlobalProtocol,
) -> ConformanceChecker raise ConformanceError {
  let lint = protocol.lint(contracts)
  if !lint.passes() {
    raise InvalidSpecification(
      "global protocol has " +
      lint.issues.length().to_string() +
      " static issues",
    )
  }
  { contracts, protocol }
}

///|
pub fn ConformanceChecker::evaluate(
  self : ConformanceChecker,
  run : NormalizedRun,
) -> ConformanceVerdict {
  let violations : Array[ConformanceViolation] = []
  let evidence : Array[ConformanceEvidenceRef] = []
  check_objects(self.contracts, run, violations, evidence)
  let timeout_action_evaluations = check_timeout_actions(
    self.contracts,
    run,
    violations,
    evidence,
  )
  let match_result = match_protocol(
    self.protocol.body(),
    run.interactions,
    cursor=0,
    recursion_names=[],
    recursion_bodies=[],
    remaining_steps=run.interactions.length() * 8 + 64,
  )
  for violation in match_result.violations {
    violations.push(violation)
  }
  for observation in run.interactions {
    match observation.interaction() {
      Some(interaction) =>
        evidence.push({
          event_id: observation.event_id(),
          contract_id: Some(interaction.contract_id().value()),
          interaction_label: Some(interaction.label()),
          timeout_action: None,
        })
      None =>
        evidence.push({
          event_id: observation.event_id(),
          contract_id: None,
          interaction_label: None,
          timeout_action: None,
        })
    }
  }
  let terminal = run.trace.terminal()
  if terminal.loss_count() > 0 {
    violations.push({
      kind: TraceLoss,
      event_id: None,
      contract_id: None,
      role: None,
      message: "trace terminal reports loss",
    })
  }
  let status = match terminal.kind() {
    @trace.Incomplete => Incomplete
    @trace.Aborted => {
      violations.push({
        kind: TraceTerminal,
        event_id: None,
        contract_id: None,
        role: None,
        message: "aborted execution cannot conform",
      })
      Fail
    }
    @trace.Committed => if violations.is_empty() { Pass } else { Fail }
  }
  {
    status,
    protocol_id: self.protocol.protocol_id(),
    checked_object_fact_count: run.objects.length(),
    checked_interaction_fact_count: run.interactions.length(),
    checked_timeout_action_fact_count: run.timeout_actions.length(),
    matched_interaction_count: match_result.matched,
    timeout_action_evaluations,
    violations,
    evidence,
    trace_digest: run.trace.digest_hex(),
  }
}

///|
priv struct ProtocolMatchResult {
  cursor : Int
  matched : Int
  violations : Array[ConformanceViolation]
}

///|
fn match_protocol(
  node : @protocol.ProtocolNode,
  observations : ArrayView[InteractionObservation],
  cursor~ : Int,
  recursion_names~ : Array[String],
  recursion_bodies~ : Array[@protocol.ProtocolNode],
  remaining_steps~ : Int,
) -> ProtocolMatchResult {
  if remaining_steps <= 0 {
    return protocol_failure(
      cursor,
      0,
      None,
      "protocol recursion exceeded bounded observation budget",
    )
  }
  match node {
    @protocol.End =>
      if cursor == observations.length() {
        { cursor, matched: 0, violations: [] }
      } else {
        protocol_failure(
          cursor,
          0,
          observation_event_id(observations, cursor),
          "extra interaction observation",
        )
      }
    @protocol.Send(expected, next) => {
      if cursor >= observations.length() {
        return protocol_failure(
          cursor,
          0,
          None,
          "missing interaction " + expected.label(),
          missing=true,
        )
      }
      let observed = observations[cursor]
      guard observed.kind() is Message &&
        observed.interaction() is Some(actual) &&
        actual == expected else {
        return protocol_failure(
          cursor,
          0,
          Some(observed.event_id()),
          "unexpected interaction; expected " + expected.label(),
        )
      }
      let tail = match_protocol(
        next,
        observations,
        cursor=cursor + 1,
        recursion_names~,
        recursion_bodies~,
        remaining_steps=remaining_steps - 1,
      )
      { ..tail, matched: tail.matched + 1 }
    }
    @protocol.Choice(_, branches) => {
      if cursor >= observations.length() {
        return protocol_failure(
          cursor,
          0,
          None,
          "choice has no selecting observation",
          missing=true,
        )
      }
      let observed = observations[cursor]
      guard observed.interaction() is Some(actual) else {
        return protocol_failure(
          cursor,
          0,
          Some(observed.event_id()),
          "choice requires a message observation",
        )
      }
      for branch in branches {
        if branch.label() == actual.label() {
          return match_protocol(
            branch.body(),
            observations,
            cursor~,
            recursion_names~,
            recursion_bodies~,
            remaining_steps=remaining_steps - 1,
          )
        }
      }
      protocol_failure(
        cursor,
        0,
        Some(observed.event_id()),
        "no choice branch matches " + actual.label(),
      )
    }
    @protocol.Rec(name, body) => {
      let names = recursion_names.copy()
      let bodies = recursion_bodies.copy()
      names.push(name)
      bodies.push(body)
      match_protocol(
        body,
        observations,
        cursor~,
        recursion_names=names,
        recursion_bodies=bodies,
        remaining_steps=remaining_steps - 1,
      )
    }
    @protocol.Continue(name) => {
      let mut found = -1
      for index, active in recursion_names {
        if active == name {
          found = index
        }
      }
      if found < 0 {
        protocol_failure(
          cursor,
          0,
          observation_event_id(observations, cursor),
          "continue target is unavailable",
        )
      } else {
        match_protocol(
          recursion_bodies[found],
          observations,
          cursor~,
          recursion_names~,
          recursion_bodies~,
          remaining_steps=remaining_steps - 1,
        )
      }
    }
    @protocol.Timeout(_, body, fallback) =>
      if cursor < observations.length() &&
        observations[cursor].kind() is TimeoutSignal {
        match_protocol(
          fallback,
          observations,
          cursor=cursor + 1,
          recursion_names~,
          recursion_bodies~,
          remaining_steps=remaining_steps - 1,
        )
      } else {
        match_protocol(
          body,
          observations,
          cursor~,
          recursion_names~,
          recursion_bodies~,
          remaining_steps=remaining_steps - 1,
        )
      }
    @protocol.Fault(fault_id, body, recovery) =>
      if cursor < observations.length() &&
        observations[cursor].kind() is FaultSignal(observed_fault) &&
        observed_fault == fault_id {
        match_protocol(
          recovery,
          observations,
          cursor=cursor + 1,
          recursion_names~,
          recursion_bodies~,
          remaining_steps=remaining_steps - 1,
        )
      } else {
        match_protocol(
          body,
          observations,
          cursor~,
          recursion_names~,
          recursion_bodies~,
          remaining_steps=remaining_steps - 1,
        )
      }
    @protocol.Parallel(branches, next) =>
      match_parallel(
        branches,
        next,
        observations,
        cursor~,
        recursion_names~,
        recursion_bodies~,
        remaining_steps~,
      )
  }
}

///|
fn match_parallel(
  branches : Array[@protocol.ProtocolNode],
  next : @protocol.ProtocolNode,
  observations : ArrayView[InteractionObservation],
  cursor~ : Int,
  recursion_names~ : Array[String],
  recursion_bodies~ : Array[@protocol.ProtocolNode],
  remaining_steps~ : Int,
) -> ProtocolMatchResult {
  let assigned : Array[Array[InteractionObservation]] = branches.map(_ => [])
  match
    search_parallel_interleaving(
      branches,
      next,
      observations,
      cursor~,
      assigned~,
      recursion_names~,
      recursion_bodies~,
      remaining_steps~,
    ) {
    Some(result) => result
    None =>
      protocol_failure(
        cursor,
        0,
        observation_event_id(observations, cursor),
        "parallel branches cannot consume the observed interleaving",
        missing=cursor >= observations.length(),
      )
  }
}

///|
fn search_parallel_interleaving(
  branches : ArrayView[@protocol.ProtocolNode],
  next : @protocol.ProtocolNode,
  observations : ArrayView[InteractionObservation],
  cursor~ : Int,
  assigned~ : Array[Array[InteractionObservation]],
  recursion_names~ : Array[String],
  recursion_bodies~ : Array[@protocol.ProtocolNode],
  remaining_steps~ : Int,
) -> ProtocolMatchResult? {
  if remaining_steps <= 0 {
    return None
  }
  let branch_results : Array[ProtocolMatchResult] = []
  for index, branch in branches {
    branch_results.push(
      match_protocol(
        branch,
        assigned[index],
        cursor=0,
        recursion_names~,
        recursion_bodies~,
        remaining_steps=remaining_steps - 1,
      ),
    )
  }
  let mut all_complete = true
  for index, result in branch_results {
    if !result.violations.is_empty() ||
      result.cursor != assigned[index].length() {
      all_complete = false
    }
  }
  if all_complete {
    let branch_matched = branch_results.fold(init=0, (sum, result) => {
      sum + result.matched
    })
    let tail = match_protocol(
      next,
      observations,
      cursor~,
      recursion_names~,
      recursion_bodies~,
      remaining_steps=remaining_steps - 1,
    )
    return Some({ ..tail, matched: branch_matched + tail.matched })
  }
  if cursor >= observations.length() {
    return None
  }
  let successes : Array[ProtocolMatchResult] = []
  for index, result in branch_results {
    if result.violations.is_empty() {
      continue
    }
    if !result.violations.all(violation => violation.kind == MissingInteraction) {
      continue
    }
    let next_assigned = assigned.map(values => values.copy())
    next_assigned[index].push(observations[cursor])
    match
      search_parallel_interleaving(
        branches,
        next,
        observations,
        cursor=cursor + 1,
        assigned=next_assigned,
        recursion_names~,
        recursion_bodies~,
        remaining_steps=remaining_steps - 1,
      ) {
      Some(candidate) if candidate.violations.is_empty() => {
        successes.push(candidate)
        if successes.length() > 1 {
          return Some(
            protocol_failure(
              cursor,
              0,
              Some(observations[cursor].event_id()),
              "parallel observation has more than one valid interleaving",
            ),
          )
        }
      }
      _ => ()
    }
  }
  successes.get(0)
}

///|
fn check_objects(
  contracts : @contract.ContractSet,
  run : NormalizedRun,
  violations : Array[ConformanceViolation],
  evidence : Array[ConformanceEvidenceRef],
) -> Unit {
  for observation in run.objects {
    evidence.push({
      event_id: observation.event_id(),
      contract_id: Some(observation.contract_id().value()),
      interaction_label: None,
      timeout_action: None,
    })
    match contracts.resolve(observation.contract_id()) {
      None =>
        push_object_violation(
          violations,
          UnknownContract,
          observation,
          "object observation references unknown contract",
        )
      Some(object) => {
        if !observation.value().schema_matches(object.schema()) {
          push_object_violation(
            violations,
            ObjectSchema,
            observation,
            "logical value does not match contract schema",
          )
        } else if !object.accepts_value(observation.value()) {
          push_object_violation(
            violations,
            ObjectConstraint,
            observation,
            "logical value violates contract constraint",
          )
        }
        let role = observation.producer().label()
        let authority_ok = if object.kind() == @contract.Command {
          object.authority().allows_command_from(role)
        } else {
          object.authority().allows_producer(role)
        }
        if !authority_ok {
          push_object_violation(
            violations,
            Authority,
            observation,
            "producer role is not authoritative",
          )
        }
        match (object.temporal().freshness_ns(), observation.observed_ns()) {
          (Some(limit), Some(observed_ns)) if observed_ns -
            observation.at().ns() >
            limit =>
            push_object_violation(
              violations,
              Freshness,
              observation,
              "object observation arrival age exceeded",
            )
          _ => ()
        }
      }
    }
  }
  for interaction_observation in run.interactions {
    match interaction_observation.interaction() {
      Some(interaction) => {
        let has_object_fact = run.objects.any(object_observation => {
          object_observation.event_id() == interaction_observation.event_id() &&
          object_observation.contract_id() == interaction.contract_id() &&
          object_observation.producer() == interaction.from()
        })
        if !has_object_fact {
          violations.push({
            kind: MissingObjectObservation,
            event_id: Some(interaction_observation.event_id()),
            contract_id: Some(interaction.contract_id().value()),
            role: Some(interaction.from().label()),
            message: "message interaction has no exact normalized object observation",
          })
        }
      }
      None => ()
    }
  }
  let terminal_ns = last_trace_time(run.trace)
  for object in contracts.contracts() {
    let relevant = run.objects.filter(observation => {
      observation.contract_id() == object.id()
    })
    if relevant.is_empty() {
      continue
    }
    let temporal = object.temporal()
    match temporal.freshness_ns() {
      Some(limit) =>
        for index in 1..<relevant.length() {
          if relevant[index].at().ns() - relevant[index - 1].at().ns() > limit {
            violations.push({
              kind: Freshness,
              event_id: Some(relevant[index].event_id()),
              contract_id: Some(object.id().value()),
              role: Some(relevant[index].producer().label()),
              message: "object observation freshness gap exceeded",
            })
          }
        }
      None => ()
    }
    let last = relevant[relevant.length() - 1]
    match temporal.timeout_ns() {
      Some(limit) if terminal_ns - last.at().ns() > limit =>
        push_object_violation(
          violations,
          Timeout,
          last,
          "object observation timed out before terminal",
        )
      _ => ()
    }
    match temporal.validity() {
      @contract.ValidFor(limit) if terminal_ns - last.at().ns() > limit =>
        push_object_violation(
          violations,
          Validity,
          last,
          "object value validity expired before terminal",
        )
      _ => ()
    }
  }
}

///|
fn check_timeout_actions(
  contracts : @contract.ContractSet,
  run : NormalizedRun,
  violations : Array[ConformanceViolation],
  evidence : Array[ConformanceEvidenceRef],
) -> Array[TimeoutActionEvaluation] {
  let evaluations : Array[TimeoutActionEvaluation] = []
  let trigger_keys : Array[String] = []
  for violation in violations.copy() {
    if violation.kind != Freshness &&
      violation.kind != Timeout &&
      violation.kind != Validity {
      continue
    }
    guard violation.event_id is Some(event_id) &&
      violation.contract_id is Some(contract_id) else {
      continue
    }
    let key = event_id.to_string() + "\u{0}" + contract_id
    if trigger_keys.contains(key) {
      continue
    }
    trigger_keys.push(key)
    let expected_action = match
      contracts.resolve(try! @contract.ContractId::new(contract_id)) {
      Some(object) => object.temporal().timeout_action().label()
      None => "none"
    }
    let observed = run.timeout_actions.filter(action => {
      action.trigger_event_id() == event_id &&
      action.contract_id().value() == contract_id
    })
    if observed.is_empty() {
      evaluations.push({
        trigger_event_id: event_id,
        contract_id,
        expected_action,
        observed_action: "",
        status: TimeoutActionMissing,
      })
      violations.push({
        kind: MissingTimeoutAction,
        event_id: Some(event_id),
        contract_id: Some(contract_id),
        role: violation.role,
        message: "temporal violation has no normalized timeout action",
      })
    } else {
      let observed_action = observed[0].action().label()
      let matches = observed_action == expected_action
      evaluations.push({
        trigger_event_id: event_id,
        contract_id,
        expected_action,
        observed_action,
        status: if matches {
          TimeoutActionMatched
        } else {
          TimeoutActionMismatched
        },
      })
      if !matches {
        violations.push({
          kind: TimeoutActionMismatch,
          event_id: Some(event_id),
          contract_id: Some(contract_id),
          role: violation.role,
          message: "normalized timeout action does not match contract policy",
        })
      }
    }
  }
  for observation in run.timeout_actions {
    evidence.push({
      event_id: observation.trigger_event_id(),
      contract_id: Some(observation.contract_id().value()),
      interaction_label: None,
      timeout_action: Some(observation.action().label()),
    })
    let key = observation.trigger_event_id().to_string() +
      "\u{0}" +
      observation.contract_id().value()
    if trigger_keys.contains(key) {
      continue
    }
    evaluations.push({
      trigger_event_id: observation.trigger_event_id(),
      contract_id: observation.contract_id().value(),
      expected_action: "",
      observed_action: observation.action().label(),
      status: TimeoutActionOrphan,
    })
    violations.push({
      kind: OrphanTimeoutAction,
      event_id: Some(observation.trigger_event_id()),
      contract_id: Some(observation.contract_id().value()),
      role: None,
      message: "normalized timeout action has no temporal violation trigger",
    })
  }
  evaluations
}

///|
fn push_object_violation(
  violations : Array[ConformanceViolation],
  kind : ConformanceViolationKind,
  observation : ObjectObservation,
  message : String,
) -> Unit {
  violations.push({
    kind,
    event_id: Some(observation.event_id()),
    contract_id: Some(observation.contract_id().value()),
    role: Some(observation.producer().label()),
    message,
  })
}

///|
fn protocol_failure(
  cursor : Int,
  matched : Int,
  event_id : Int64?,
  message : String,
  missing? : Bool = false,
) -> ProtocolMatchResult {
  {
    cursor,
    matched,
    violations: [
      {
        kind: if missing {
          MissingInteraction
        } else {
          UnexpectedInteraction
        },
        event_id,
        contract_id: None,
        role: None,
        message,
      },
    ],
  }
}

///|
fn observation_event_id(
  observations : ArrayView[InteractionObservation],
  cursor : Int,
) -> Int64? {
  match observations.get(cursor) {
    Some(observation) => Some(observation.event_id())
    None => None
  }
}

///|
fn last_trace_time(trace : @trace.RunTraceArtifact) -> Int64 {
  match trace.event_at(trace.event_count() - 1) {
    Some(event) => event.at().ns()
    None => 0L
  }
}

///|
fn validate_trace_reference(
  trace : @trace.RunTraceArtifact,
  event_id : Int64,
  at : @clock.DomainInstant,
) -> Unit raise ConformanceError {
  for event in trace.events() {
    if event.event_id() == event_id {
      if event.at() != at {
        raise TraceTimeMismatch(event_id)
      }
      return
    }
  }
  raise MissingTraceEvent(event_id)
}

///|
fn validate_trace_event_id(
  trace : @trace.RunTraceArtifact,
  event_id : Int64,
) -> Unit raise ConformanceError {
  if !trace.events().any(event => event.event_id() == event_id) {
    raise MissingTraceEvent(event_id)
  }
}

///|
fn validate_object_trace_reference(
  trace : @trace.RunTraceArtifact,
  observation : ObjectObservation,
) -> Unit raise ConformanceError {
  for event in trace.events() {
    if event.event_id() == observation.event_id() {
      if event.at() != observation.at() {
        raise TraceTimeMismatch(observation.event_id())
      }
      if event.observed_ns() != observation.observed_ns() {
        raise TraceObservationTimeMismatch(observation.event_id())
      }
      return
    }
  }
  raise MissingTraceEvent(observation.event_id())
}

///|
fn validate_unique_object_facts(
  values : ArrayView[ObjectObservation],
) -> Unit raise ConformanceError {
  for index in 1..<values.length() {
    if values[index - 1].event_id() == values[index].event_id() &&
      values[index - 1].contract_id() == values[index].contract_id() {
      raise DuplicateObjectFact(
        values[index].event_id(),
        values[index].contract_id().value(),
      )
    }
  }
}

///|
fn validate_unique_interaction_facts(
  values : ArrayView[InteractionObservation],
) -> Unit raise ConformanceError {
  for index in 1..<values.length() {
    if values[index - 1].event_id() == values[index].event_id() {
      raise DuplicateInteractionFact(values[index].event_id())
    }
  }
}

///|
fn validate_unique_timeout_action_facts(
  values : ArrayView[TimeoutActionObservation],
) -> Unit raise ConformanceError {
  for index in 1..<values.length() {
    if values[index - 1].trigger_event_id() == values[index].trigger_event_id() &&
      values[index - 1].contract_id() == values[index].contract_id() {
      raise DuplicateTimeoutActionFact(
        values[index].trigger_event_id(),
        values[index].contract_id().value(),
      )
    }
  }
}

///|
fn sort_object_observations(values : Array[ObjectObservation]) -> Unit {
  values.sort_by((left, right) => {
    let event_order = compare_int64(left.event_id(), right.event_id())
    if event_order != 0 {
      event_order
    } else if left.contract_id().value() < right.contract_id().value() {
      -1
    } else if left.contract_id().value() > right.contract_id().value() {
      1
    } else {
      0
    }
  })
}

///|
fn sort_timeout_action_observations(
  values : Array[TimeoutActionObservation],
) -> Unit {
  values.sort_by((left, right) => {
    let event_order = compare_int64(
      left.trigger_event_id(),
      right.trigger_event_id(),
    )
    if event_order != 0 {
      event_order
    } else if left.contract_id().value() < right.contract_id().value() {
      -1
    } else if left.contract_id().value() > right.contract_id().value() {
      1
    } else {
      0
    }
  })
}

///|
fn sort_interaction_observations(
  values : Array[InteractionObservation],
) -> Unit {
  values.sort_by((left, right) => {
    compare_int64(left.event_id(), right.event_id())
  })
}

///|
fn compare_int64(left : Int64, right : Int64) -> Int {
  if left < right {
    -1
  } else if left > right {
    1
  } else {
    0
  }
}
