///|
pub(all) suberror WorkbenchApplicationError {
  InvalidComposition(String)
  ProjectRejected(Array[String])
  RevisionConflict(Int64, Int64)
  SessionConflict(String)
  SessionNotFound(String)
  ProviderExecution(String)
  ConformanceEvaluation(String)
  StorageFailure(String)
  InvalidApplicationState(String)
} derive(Eq, Debug)

///|
pub(all) enum RunArtifactTerminal {
  ArtifactCompleted
  ArtifactCancelled
  ArtifactFailed
} derive(Eq, Debug)

///|
pub(all) enum RunArtifactBundleContentDomain {
  RunArtifactBundleContent
}

///|
pub impl @isocontent.ContentDomain for RunArtifactBundleContentDomain with fn separator(
  _,
) {
  "isochronon.workbench.run-artifact-bundle"
}

///|
priv enum EtherCatVerificationFailureContentDomain {
  EtherCatVerificationFailureContent
}

///|
impl @isocontent.ContentDomain for EtherCatVerificationFailureContentDomain with fn separator(
  _,
) {
  "isochronon.workbench.ethercat-verification-failure"
}

///|
priv struct PreparedAssignment {
  provider_id : String
  deployment_id : String
  task_binding_id : String
  protocol_role_binding_id : String
  adapter : @provider_contracts.PreparedRunnerAdapter
  mut done : Bool
  mut contribution : @provider_contracts.RunnerArtifactContribution?
  mut cleaned : Bool
  mut lifecycle_event_recorded : Bool
}

///|
struct ActiveSession {
  session_id : String
  runnable : @activation.RunnableRevision
  prepared : Array[PreparedAssignment]
  mut completed_count : Int
  mut terminal_intent : RunArtifactTerminal?
  mut terminal_complete : Bool?
  mut terminal_reason : String?
}

///|
struct RunArtifactBundleWire {
  schema : String
  session_id : String
  activated_digest : String
  runnable_digest : String
  composition_digest : String
  completed_assignment_count : Int
  terminal_kind : String
  complete : Bool
  events : Array[@workbench_api.RunStreamEvent]
  provider_contributions : Array[@workbench_api.ProviderContributionView]
  traces : Array[TraceArtifactWire]
  conformance_verdicts : Array[ConformanceVerdictWire]
} derive(ToJson)

///|
struct TraceEventWire {
  event_id : Int64
  parent_id : Int64?
  at_ns : Int64
  clock_domain : String
  kind : String
  backend_mode : String
  lease_id : Int64?
  blob_digest : String?
  source : String
  medium : String
  channel_id : Int?
  direction : String
  observed_ns : Int64?
  detail : String
} derive(ToJson)

///|
struct TraceBlobWire {
  digest : String
  octets : Array[Int]
} derive(ToJson)

///|
struct TraceArtifactWire {
  provider_id : String
  deployment_id : String
  task_binding_id : String
  protocol_role_binding_id : String
  trace_digest : String
  session_id : String
  session_generation : Int64
  configuration_digest : String
  backend_id : String
  backend_mode : String
  clock_domain : String
  decorator_order : Array[String]
  canonical_octets : Array[Int]
  blobs : Array[TraceBlobWire]
  events : Array[TraceEventWire]
  terminal_kind : String
  terminal_reason : String
  loss_count : Int
} derive(ToJson)

///|
struct ConformanceEvidenceWire {
  event_id : Int64
  contract_id : String?
  interaction_label : String?
  timeout_action : String?
} derive(ToJson)

///|
struct ConformanceViolationWire {
  kind : String
  event_id : Int64?
  contract_id : String?
  role : String?
  message : String
} derive(ToJson)

///|
struct TimeoutActionEvaluationWire {
  trigger_event_id : Int64
  contract_id : String
  expected_action : String
  observed_action : String
  status : String
} derive(ToJson)

///|
struct ConformanceVerdictWire {
  summary : @workbench_api.ConformanceVerdictView
  evidence : Array[ConformanceEvidenceWire]
  violations : Array[ConformanceViolationWire]
  timeout_actions : Array[TimeoutActionEvaluationWire]
  checked_object_fact_count : Int
  checked_interaction_fact_count : Int
  checked_timeout_action_fact_count : Int
  matched_interaction_count : Int
} derive(ToJson)

///|
pub struct RunArtifactBundle {
  priv session_id : String
  priv activated_digest : String
  priv runnable_digest : String
  priv composition_digest : String
  priv completed_assignment_count : Int
  priv terminal : RunArtifactTerminal
  priv complete : Bool
  priv contributions : Array[@provider_contracts.RunnerArtifactContribution]
  priv contribution_views : Array[@workbench_api.ProviderContributionView]
  priv verdicts : Array[@isoconformance.ConformanceVerdict]
  priv verdict_views : Array[@workbench_api.ConformanceVerdictView]
  priv canonical_bytes : Bytes
  priv digest : String
}

///|
pub fn RunArtifactBundle::digest(self : RunArtifactBundle) -> String {
  self.digest
}

///|
pub fn RunArtifactBundle::session_id(self : RunArtifactBundle) -> String {
  self.session_id
}

///|
pub fn RunArtifactBundle::activated_digest(self : RunArtifactBundle) -> String {
  self.activated_digest
}

///|
pub fn RunArtifactBundle::runnable_digest(self : RunArtifactBundle) -> String {
  self.runnable_digest
}

///|
pub fn RunArtifactBundle::composition_digest(
  self : RunArtifactBundle,
) -> String {
  self.composition_digest
}

///|
pub fn RunArtifactBundle::completed_assignment_count(
  self : RunArtifactBundle,
) -> Int {
  self.completed_assignment_count
}

///|
pub fn RunArtifactBundle::terminal(
  self : RunArtifactBundle,
) -> RunArtifactTerminal {
  self.terminal
}

///|
pub fn RunArtifactBundle::is_complete(self : RunArtifactBundle) -> Bool {
  self.complete
}

///|
pub fn RunArtifactBundle::provider_contributions(
  self : RunArtifactBundle,
) -> Array[@provider_contracts.RunnerArtifactContribution] {
  self.contributions.copy()
}

///|
pub fn RunArtifactBundle::conformance_verdicts(
  self : RunArtifactBundle,
) -> Array[@isoconformance.ConformanceVerdict] {
  self.verdicts.copy()
}

///|
pub fn RunArtifactBundle::canonical_bytes(self : RunArtifactBundle) -> Bytes {
  Bytes::from_array(self.canonical_bytes.to_array())
}

///|
pub struct WorkbenchApplication {
  priv composition : WorkbenchComposition
  priv project_store : @storage.InMemoryProjectRevisionStore
  priv journal_store : @storage.InMemoryRunJournalStore
  priv artifact_store : @storage.InMemoryArtifactStore
  priv activation_slot : @activation.ProjectActivationSlot
  priv mut project : @model.ProjectDocument
  priv mut revision : @document.ProjectRevision
  priv mut preset_id : String
  priv mut catalog : @activation.ProjectCompilationCatalog
  priv mut active : ActiveSession?
  priv mut last_bundle : RunArtifactBundle?
  priv mut last_verification : @workbench_api.VerificationRunReadModel?
  priv mut last_production_admission : @workbench_api.ProductionAdmissionReadModel?
  priv mut ethercat_verification : EtherCatVerificationLaunchRegistration?
  priv mut verification_launch_sequence : Int64
  priv used_ethercat_verification_request_ids : Array[String]
  priv used_session_ids : Array[String]
  priv mut last_state : @workbench_api.RunSessionState
  priv mut failure : String?
}

///|
pub fn WorkbenchApplication::new(
  composition : WorkbenchComposition,
  project_store~ : @storage.InMemoryProjectRevisionStore,
  journal_store~ : @storage.InMemoryRunJournalStore,
  artifact_store~ : @storage.InMemoryArtifactStore,
) -> WorkbenchApplication raise WorkbenchApplicationError {
  let project = composition.initial_project
  let revision = composition.initial_revision
  let catalog = composition.catalog(project, revision)
  let inspection = @activation.inspect_project(
    project,
    revision,
    catalog,
    composition.preset_id,
  )
  if !inspection.passes() {
    raise ProjectRejected(
      inspection.rejections().map(rejection => rejection.message()),
    )
  }
  let activation_slot = @activation.ProjectActivationSlot::new()
  let activated = activation_slot.replace(inspection) catch {
    error => raise InvalidApplicationState("\{Repr(error)}")
  }
  project_store.save(
    @storage.ProjectRevisionRecord::new(project, activated) catch {
      error => raise StorageFailure("\{Repr(error)}")
    },
  ) catch {
    error => raise StorageFailure("\{Repr(error)}")
  }
  {
    composition,
    project_store,
    journal_store,
    artifact_store,
    activation_slot,
    project,
    revision,
    preset_id: composition.preset_id,
    catalog,
    active: None,
    last_bundle: None,
    last_verification: None,
    last_production_admission: None,
    ethercat_verification: None,
    verification_launch_sequence: 0L,
    used_ethercat_verification_request_ids: [],
    used_session_ids: [],
    last_state: @workbench_api.RunIdle,
    failure: None,
  }
}

///|
/// Installs and activates one trusted operation-only EtherCAT verification
/// revision before any runner or verification launch. This is a host startup
/// operation, not an HTTP/project-upload action.
pub fn WorkbenchApplication::install_ethercat_verification(
  self : WorkbenchApplication,
  registration : EtherCatVerificationLaunchRegistration,
) -> @workbench_api.EtherCatWorkbenchReadModel raise WorkbenchApplicationError {
  if self.active is Some(_) ||
    self.ethercat_verification is Some(_) ||
    self.last_state != @workbench_api.RunIdle ||
    !self.used_session_ids.is_empty() ||
    !self.used_ethercat_verification_request_ids.is_empty() {
    raise InvalidApplicationState(
      "EtherCAT verification registration is startup-only and single-use",
    )
  }
  let surface = self.composition.ethercat()
  if registration.project_record.digest_hex() != surface.project_revision_digest ||
    registration.runnable.pin().digest_hex() != surface.runnable_digest ||
    registration.composition_digest != surface.composition_digest ||
    registration.network_plan_digest != surface.network_plan_digest ||
    registration.operation_digest != surface.run_control.operation_digest ||
    registration.target_identity != surface.target_identity {
    raise InvalidApplicationState(
      "EtherCAT verification registration does not match the configured surface",
    )
  }
  let activated = registration.runnable.activated()
  self.project_store.save(registration.project_record) catch {
    error =>
      raise StorageFailure("EtherCAT verification project: \{Repr(error)}")
  }
  ignore(
    self.activation_slot.replace(activated.inspection()) catch {
      error =>
        raise InvalidApplicationState(
          "EtherCAT verification activation: \{Repr(error)}",
        )
    },
  )
  self.project = registration.project_record.document()
  self.revision = registration.project_record.pin().revision()
  self.preset_id = activated.plan().preset_id()
  self.catalog = registration.catalog
  self.last_bundle = None
  self.last_verification = None
  self.last_production_admission = None
  self.failure = None
  self.ethercat_verification = Some(registration)
  self.ethercat()
}

///|
fn WorkbenchApplication::activated(
  self : WorkbenchApplication,
) -> @activation.ActivatedProjectRevision raise WorkbenchApplicationError {
  match self.activation_slot.active() {
    Some(value) => value
    None => raise InvalidApplicationState("no active project revision")
  }
}

///|
pub fn WorkbenchApplication::project(
  self : WorkbenchApplication,
) -> @workbench_api.ProjectReadModel {
  let activated = try! self.activated()
  let assignments : Array[@workbench_api.ProjectAssignmentView] = activated
    .runner_assignments()
    .map(assignment => {
      deployment_id: assignment.deployment_id(),
      task_binding_id: assignment.task_binding_id(),
      protocol_role_binding_id: assignment.protocol_role_binding_id(),
      provider_id: assignment.provider_id().value(),
      runner_id: assignment.runner_id().value(),
      backend_id: assignment.backend_id().value(),
    })
  let runnable_digest = match self.active {
    Some(session) if session.runnable.activated().pin().equals(activated.pin()) =>
      Some(session.runnable.pin().digest_hex())
    None => None
    _ => None
  }
  {
    schema: "isochronon.workbench.project.v1",
    project_id: self.project.id().value(),
    project_name: self.project.name(),
    revision: self.revision.value(),
    document_digest: @document.project_document_digest_hex(self.project),
    inspection_digest: activated.inspection().digest_hex(),
    activated_digest: activated.pin().digest_hex(),
    runnable_digest,
    preset_id: self.preset_id,
    plan_digest: activated.plan().digest_hex(),
    composition_digest: self.composition.digest(),
    activation_state: match runnable_digest {
      Some(_) => @workbench_api.ProjectRunnable
      None => @workbench_api.ProjectActivated
    },
    assignments,
    rejection_messages: [],
  }
}

///|
pub fn WorkbenchApplication::replace_project(
  self : WorkbenchApplication,
  request : @workbench_api.ReplaceProjectRequest,
) -> @workbench_api.ProjectReadModel raise WorkbenchApplicationError {
  if !request.passes_boundary() {
    raise InvalidApplicationState("replace-project request failed boundary")
  }
  if request.expected_revision != self.revision.value() {
    raise RevisionConflict(self.revision.value(), request.expected_revision)
  }
  let candidate = @document.project_document_from_canonical_json(
    request.canonical_project_document,
  ) catch {
    error => raise ProjectRejected(["document: \{Repr(error)}"])
  }
  let next_revision = @document.ProjectRevision::new(self.revision.value() + 1L) catch {
    error => raise ProjectRejected(["revision: \{Repr(error)}"])
  }
  let next_catalog = self.composition.catalog(candidate, next_revision)
  let inspection = @activation.inspect_project(
    candidate,
    next_revision,
    next_catalog,
    request.preset_id,
  )
  if !inspection.passes() {
    raise ProjectRejected(
      inspection.rejections().map(rejection => rejection.message()),
    )
  }
  let candidate_activated = @activation.activate_project(inspection) catch {
    error => raise ProjectRejected(["activation: \{Repr(error)}"])
  }
  self.project_store.save(
    @storage.ProjectRevisionRecord::new(candidate, candidate_activated) catch {
      error => raise StorageFailure("\{Repr(error)}")
    },
  ) catch {
    error => raise StorageFailure("\{Repr(error)}")
  }
  ignore(
    self.activation_slot.replace(inspection) catch {
      error => raise ProjectRejected(["activation: \{Repr(error)}"])
    },
  )
  self.project = candidate
  self.revision = next_revision
  self.preset_id = request.preset_id
  self.catalog = next_catalog
  self.project()
}

///|
pub fn WorkbenchApplication::start(
  self : WorkbenchApplication,
  request : @workbench_api.StartRunRequest,
) -> @workbench_api.RunReadModel raise WorkbenchApplicationError {
  if !request.passes_boundary() {
    raise InvalidApplicationState("start-run request failed boundary")
  }
  match self.ethercat_verification {
    Some(registration) if self.active_project_revision_digest() ==
      registration.project_record.digest_hex() =>
      raise InvalidApplicationState(
        "operation-only EtherCAT verification project cannot use Production StartRun",
      )
    _ => ()
  }
  match self.active {
    Some(session) => raise SessionConflict(session.session_id)
    None => ()
  }
  let existing_entries = self.journal_store.snapshot_entries(request.session_id)
  if self.used_session_ids.contains(request.session_id) ||
    existing_entries.length() > 0 {
    raise SessionConflict(request.session_id)
  }
  let activated = self.activated()
  if activated.pin().digest_hex() != request.expected_activated_digest {
    raise InvalidApplicationState("activated revision digest changed")
  }
  let availability = self.composition.availability(self.catalog)
  let runnable = @storage.promote_stored_runnable_revision(
    self.project_store,
    activated,
    availability,
    now_ns=1L,
  ) catch {
    error => raise InvalidApplicationState("\{Repr(error)}")
  }
  let prepared : Array[PreparedAssignment] = []
  for assignment in activated.runner_assignments() {
    let selected = self.composition.select_runner(activated, assignment) catch {
      error => {
        cleanup_prepared(prepared)
        raise error
      }
    }
    let provider_id = assignment.provider_id().value()
    let configuration = self.composition.configuration(
      assignment_session_id(request.session_id, assignment),
      assignment,
    ) catch {
      error => {
        cleanup_prepared(prepared)
        raise error
      }
    }
    let adapter = self.composition.prepare(
      selected, runnable, assignment, configuration,
    ) catch {
      error => {
        cleanup_prepared(prepared)
        raise error
      }
    }
    prepared.push({
      provider_id,
      deployment_id: assignment.deployment_id(),
      task_binding_id: assignment.task_binding_id(),
      protocol_role_binding_id: assignment.protocol_role_binding_id(),
      adapter,
      done: false,
      contribution: None,
      cleaned: false,
      lifecycle_event_recorded: false,
    })
  }
  if prepared.length() == 0 {
    raise InvalidApplicationState("runnable revision has no runner assignments")
  }
  for item in prepared {
    item.adapter.start() catch {
      error => {
        cleanup_prepared(prepared)
        raise ProviderExecution("\{Repr(error)}")
      }
    }
  }
  self.last_bundle = None
  self.failure = None
  self.last_state = @workbench_api.RunActive
  self.used_session_ids.push(request.session_id)
  self.active = Some({
    session_id: request.session_id,
    runnable,
    prepared,
    completed_count: 0,
    terminal_intent: None,
    terminal_complete: None,
    terminal_reason: None,
  })
  self.append_event(
    request.session_id,
    runnable,
    kind="session-started",
    provider_id=None,
    detail="composition fixed before provider start",
    terminal=false,
  )
  for item in prepared {
    self.append_event(
      request.session_id,
      runnable,
      kind="provider-started",
      provider_id=Some(item.provider_id),
      detail=assignment_event_detail(
        item, "selected adapter entered started state",
      ),
      terminal=false,
    )
  }
  self.run(cursor=1L)
}

///|
pub fn WorkbenchApplication::poll(
  self : WorkbenchApplication,
  request : @workbench_api.PollRunRequest,
) -> @workbench_api.RunReadModel raise WorkbenchApplicationError {
  if !request.passes_boundary() {
    raise InvalidApplicationState("poll-run request failed boundary")
  }
  let session = match self.active {
    Some(value) if value.session_id == request.session_id => value
    Some(value) => raise SessionConflict(value.session_id)
    None => raise SessionNotFound(request.session_id)
  }
  match session.terminal_intent {
    Some(terminal) => {
      self.finish_session(
        session,
        terminal,
        match session.terminal_complete {
          Some(value) => value
          None =>
            raise InvalidApplicationState(
              "pending terminal intent has no completion flag",
            )
        },
        failure_reason=session.terminal_reason,
      )
      return self.run(cursor=1L)
    }
    None => ()
  }
  for item in session.prepared {
    if !item.done {
      let more = item.adapter.poll() catch {
        error => {
          self.finish_session(
            session,
            ArtifactFailed,
            false,
            failure_reason=Some("\{Repr(error)}"),
          )
          return self.run(cursor=1L)
        }
      }
      self.append_event(
        session.session_id,
        session.runnable,
        kind="provider-poll",
        provider_id=Some(item.provider_id),
        detail=assignment_event_detail(
          item,
          if more {
            "provider requested another poll"
          } else {
            "provider reached terminal poll"
          },
        ),
        terminal=false,
      )
      if !more {
        item.done = true
        session.completed_count = session.completed_count + 1
      }
    }
  }
  if session.completed_count == session.prepared.length() {
    self.finish_session(session, ArtifactCompleted, true, failure_reason=None)
  }
  self.run(cursor=1L)
}

///|
pub fn WorkbenchApplication::cancel(
  self : WorkbenchApplication,
  request : @workbench_api.CancelRunRequest,
) -> @workbench_api.RunReadModel raise WorkbenchApplicationError {
  if !request.passes_boundary() {
    raise InvalidApplicationState("cancel-run request failed boundary")
  }
  let session = match self.active {
    Some(value) if value.session_id == request.session_id => value
    Some(value) => raise SessionConflict(value.session_id)
    None => raise SessionNotFound(request.session_id)
  }
  self.finish_session(
    session,
    ArtifactCancelled,
    false,
    failure_reason=Some(request.reason),
  )
  self.run(cursor=1L)
}

///|
fn WorkbenchApplication::finish_session(
  self : WorkbenchApplication,
  session : ActiveSession,
  terminal : RunArtifactTerminal,
  complete : Bool,
  failure_reason~ : String?,
) -> Unit raise WorkbenchApplicationError {
  if terminal == ArtifactCompleted {
    if !complete || failure_reason is Some(_) {
      raise InvalidApplicationState(
        "completed terminal requires complete=true and no failure reason",
      )
    }
  } else {
    if complete {
      raise InvalidApplicationState(
        "cancelled or failed terminal requires complete=false",
      )
    }
    match failure_reason {
      Some(reason) if !reason.is_empty() => ()
      _ =>
        raise InvalidApplicationState(
          "cancelled or failed terminal requires a non-empty reason",
        )
    }
  }
  match session.terminal_intent {
    None => {
      session.terminal_intent = Some(terminal)
      session.terminal_complete = Some(complete)
      session.terminal_reason = failure_reason
    }
    Some(expected) =>
      if expected != terminal ||
        session.terminal_complete != Some(complete) ||
        session.terminal_reason != failure_reason {
        raise InvalidApplicationState(
          "terminal retry differs from the pending terminal intent",
        )
      }
  }
  let contributions : Array[@provider_contracts.RunnerArtifactContribution] = []
  for item in session.prepared {
    let contribution = match item.contribution {
      Some(value) => value
      None => {
        let value = try {
          match terminal {
            ArtifactCompleted => item.adapter.stop()
            ArtifactCancelled | ArtifactFailed =>
              item.adapter.cancel(
                match failure_reason {
                  Some(reason) => reason
                  None => terminal_label(terminal)
                },
              )
          }
        } catch {
          error => raise ProviderExecution("\{Repr(error)}")
        }
        item.contribution = Some(value)
        value
      }
    }
    contributions.push(contribution)
    if !item.cleaned {
      item.adapter.cleanup() catch {
        error => raise ProviderExecution("\{Repr(error)}")
      }
      item.cleaned = true
    }
    if !item.lifecycle_event_recorded {
      self.append_event(
        session.session_id,
        session.runnable,
        kind=match terminal {
          ArtifactCompleted => "provider-stopped"
          ArtifactCancelled => "provider-cancelled"
          ArtifactFailed => "provider-failed-cancelled"
        },
        provider_id=Some(item.provider_id),
        detail=assignment_event_detail(item, "provider contribution committed"),
        terminal=false,
      )
      item.lifecycle_event_recorded = true
    }
  }
  let terminal_event = self.next_event(
    session.session_id,
    kind=match terminal {
      ArtifactCompleted => "session-completed"
      ArtifactCancelled => "session-cancelled"
      ArtifactFailed => "session-failed"
    },
    provider_id=None,
    detail=match failure_reason {
      Some(message) => message
      None => "all provider contributions and verdicts committed"
    },
    terminal=true,
  )
  let verdicts : Array[@isoconformance.ConformanceVerdict] = []
  for contribution in contributions {
    verdicts.push(
      self.composition.evaluate(
        contribution.provider_id().value(),
        contribution.trace(),
      ),
    )
  }
  let events = self.journal_events(session.session_id)
  events.push(terminal_event)
  let bundle = build_bundle(
    session_id=session.session_id,
    runnable=session.runnable,
    composition_digest=self.composition.digest(),
    terminal~,
    complete~,
    completed_assignment_count=session.completed_count,
    events~,
    contributions~,
    verdicts~,
  )
  let stored = @storage.ArtifactGraphNode::run_artifact(
    artifact_digest=bundle.digest(),
    runnable_pin=session.runnable.pin(),
    canonical_payload=bundle.canonical_bytes(),
  ) catch {
    error => raise StorageFailure("\{Repr(error)}")
  }
  let terminal_entry = self.journal_entry(
    session.session_id,
    session.runnable,
    terminal_event,
  )
  @storage.commit_terminal_artifact(
    self.journal_store,
    terminal_entry,
    self.artifact_store,
    stored,
  ) catch {
    error => raise StorageFailure("\{Repr(error)}")
  }
  self.last_bundle = Some(bundle)
  self.last_state = match terminal {
    ArtifactCompleted => @workbench_api.RunCompleted
    ArtifactCancelled => @workbench_api.RunCancelled
    ArtifactFailed => @workbench_api.RunFailed
  }
  self.failure = failure_reason
  self.active = None
}

///|
fn WorkbenchApplication::append_event(
  self : WorkbenchApplication,
  session_id : String,
  runnable : @activation.RunnableRevision,
  kind~ : String,
  provider_id~ : String?,
  detail~ : String,
  terminal~ : Bool,
) -> Unit raise WorkbenchApplicationError {
  let event = self.next_event(
    session_id,
    kind~,
    provider_id~,
    detail~,
    terminal~,
  )
  self.journal_store.append(self.journal_entry(session_id, runnable, event)) catch {
    error => raise StorageFailure("\{Repr(error)}")
  }
}

///|
fn WorkbenchApplication::next_event(
  self : WorkbenchApplication,
  session_id : String,
  kind~ : String,
  provider_id~ : String?,
  detail~ : String,
  terminal~ : Bool,
) -> @workbench_api.RunStreamEvent {
  let sequence = self.journal_store
    .snapshot_entries(session_id)
    .length()
    .to_int64() +
    1L
  { sequence, kind, provider_id, detail, terminal }
}

///|
fn WorkbenchApplication::journal_entry(
  _self : WorkbenchApplication,
  session_id : String,
  runnable : @activation.RunnableRevision,
  event : @workbench_api.RunStreamEvent,
) -> @storage.RunJournalEntry raise WorkbenchApplicationError {
  @storage.RunJournalEntry::new(
    session_id~,
    runnable_pin=runnable.pin(),
    sequence=event.sequence,
    terminal=event.terminal,
    canonical_record=@utf8.encode(@workbench_api.encode_stream_event(event)),
  ) catch {
    error => raise StorageFailure("\{Repr(error)}")
  }
}

///|
fn WorkbenchApplication::journal_events(
  self : WorkbenchApplication,
  session_id : String,
) -> Array[@workbench_api.RunStreamEvent] {
  let entries = self.journal_store.snapshot_entries(session_id)
  entries.map(entry => {
    let text = try! @utf8.decode(entry.canonical_record())
    try! @workbench_api.decode_stream_event(text)
  })
}

///|
fn assignment_session_id(
  session_id : String,
  assignment : @activation.RunnerAssignment,
) -> String {
  assignment_session_identity(
    session_id,
    assignment.deployment_id(),
    assignment.task_binding_id(),
    assignment.protocol_role_binding_id(),
    assignment.provider_id().value(),
    assignment.runner_id().value(),
    assignment.backend_id().value(),
  )
}

///|
fn assignment_session_identity(
  session_id : String,
  deployment_id : String,
  task_binding_id : String,
  protocol_role_binding_id : String,
  provider_id : String,
  runner_id : String,
  backend_id : String,
) -> String {
  let builder = StringBuilder::new()
  write_assignment_session_component(builder, session_id)
  write_assignment_session_component(builder, deployment_id)
  write_assignment_session_component(builder, task_binding_id)
  write_assignment_session_component(builder, protocol_role_binding_id)
  write_assignment_session_component(builder, provider_id)
  write_assignment_session_component(builder, runner_id)
  write_assignment_session_component(builder, backend_id)
  builder.to_string()
}

///|
fn assignment_event_detail(
  item : PreparedAssignment,
  message : String,
) -> String {
  "deployment=\{item.deployment_id};task=\{item.task_binding_id};role=\{item.protocol_role_binding_id};\{message}"
}

///|
fn write_assignment_session_component(
  builder : StringBuilder,
  value : String,
) -> Unit {
  builder.write_string(value.length().to_string())
  builder.write_string(":")
  builder.write_string(value)
}

///|
pub fn WorkbenchApplication::run(
  self : WorkbenchApplication,
  cursor~ : Int64,
) -> @workbench_api.RunReadModel {
  let requested_cursor = if cursor < 1L { 1L } else { cursor }
  let (session_id, runnable_digest, assignment_count, completed_count) = match
    self.active {
    Some(session) =>
      (
        Some(session.session_id),
        Some(session.runnable.pin().digest_hex()),
        session.prepared.length(),
        session.completed_count,
      )
    None =>
      match self.last_bundle {
        Some(bundle) =>
          (
            Some(bundle.session_id()),
            Some(bundle.runnable_digest()),
            bundle.provider_contributions().length(),
            bundle.completed_assignment_count(),
          )
        None => (None, None, 0, 0)
      }
  }
  let events = match session_id {
    Some(value) => self.journal_events(value)
    None => []
  }
  let capacity = 8
  let total = events.length()
  let retained_offset = if total > capacity { total - capacity } else { 0 }
  let retained_from = if retained_offset < total {
    events[retained_offset].sequence
  } else {
    1L
  }
  let effective_cursor = if requested_cursor < retained_from {
    retained_from
  } else {
    requested_cursor
  }
  let projected = events.filter(event => event.sequence >= effective_cursor)
  {
    schema: "isochronon.workbench.run.v1",
    state: self.last_state,
    session_id,
    runnable_digest,
    composition_digest: self.composition.digest(),
    assignment_count,
    completed_assignment_count: completed_count,
    next_cursor: total.to_int64() + 1L,
    retained_from,
    dropped_before_cursor: if requested_cursor < retained_from {
      (retained_from - requested_cursor).to_int()
    } else {
      0
    },
    events: projected,
    terminal_artifact_digest: self.last_bundle.map(bundle => bundle.digest()),
    failure: self.failure,
  }
}

///|
pub fn WorkbenchApplication::artifact(
  self : WorkbenchApplication,
) -> @workbench_api.ArtifactReadModel {
  match self.last_bundle {
    None =>
      {
        schema: "isochronon.workbench.artifact.v2",
        available: false,
        artifact_digest: None,
        session_id: None,
        runnable_digest: None,
        composition_digest: self.composition.digest(),
        terminal_kind: None,
        complete: false,
        provider_contributions: [],
        conformance_verdicts: [],
        report: None,
        timeline: None,
        assurance: None,
      }
    Some(bundle) => artifact_projection(bundle)
  }
}

///|
pub fn WorkbenchApplication::latest_artifact_bundle(
  self : WorkbenchApplication,
) -> RunArtifactBundle? {
  self.last_bundle
}

///|
/// Workbench calls the same headless entry point as CLI. HTTP/UI layers do not
/// receive provider process, permit override or lifecycle callbacks.
pub fn[E : @verification_run.VerificationRunEntryPoint] WorkbenchApplication::execute_verification(
  self : WorkbenchApplication,
  entry : E,
  request : @verification_run.VerificationRunRequest,
) -> @workbench_api.VerificationRunReadModel raise WorkbenchApplicationError {
  let result = @verification_run.VerificationRunEntryPoint::execute(
    entry, request,
  ) catch {
    error => raise InvalidApplicationState("verification run: \{Repr(error)}")
  }
  let projection = verification_run_projection(result)
  if !projection.passes_boundary() {
    raise InvalidApplicationState("verification projection failed boundary")
  }
  self.last_verification = Some(projection)
  projection
}

///|
pub fn WorkbenchApplication::verification(
  self : WorkbenchApplication,
) -> @workbench_api.VerificationRunReadModel {
  match self.last_verification {
    Some(value) => value
    None =>
      {
        schema: "isochronon.workbench.verification-run.v3",
        available: false,
        session_id: None,
        authorization_status: "not-observed",
        permit_digest: None,
        runnable_digest: None,
        operation_id: None,
        target_identity: None,
        terminal: None,
        failure_stage: None,
        failure_detail: None,
        bundle_digest: None,
        assessments: [],
        claims: [],
        evidence_artifacts: [],
        interface_evidence: None,
        capture_evidence: None,
        related_grants: [],
        stages: [],
      }
  }
}

///|
/// Observe a restart-safe read-only projection prepared by the composition
/// evidence loader. HTTP/UI code cannot call this through a route.
pub fn WorkbenchApplication::observe_stored_verification(
  self : WorkbenchApplication,
  projection : @workbench_api.VerificationRunReadModel,
) -> Unit raise WorkbenchApplicationError {
  if !projection.available ||
    projection.authorization_status != "accepted" ||
    !projection.passes_boundary() {
    raise InvalidApplicationState(
      "stored verification projection failed boundary",
    )
  }
  self.last_verification = Some(projection)
}

///|
fn verification_run_projection(
  result : @verification_run.VerificationRunResult,
) -> @workbench_api.VerificationRunReadModel {
  let authorization = result.authorization()
  match result.bundle() {
    None =>
      {
        schema: "isochronon.workbench.verification-run.v3",
        available: true,
        session_id: Some(authorization.session_id()),
        authorization_status: "rejected",
        permit_digest: Some(authorization.permit_digest()),
        runnable_digest: None,
        operation_id: None,
        target_identity: None,
        terminal: None,
        failure_stage: None,
        failure_detail: None,
        bundle_digest: None,
        assessments: [],
        claims: [],
        evidence_artifacts: [],
        interface_evidence: None,
        capture_evidence: None,
        related_grants: [],
        stages: [],
      }
    Some(bundle) =>
      {
        schema: "isochronon.workbench.verification-run.v3",
        available: true,
        session_id: Some(bundle.session_id()),
        authorization_status: if authorization.accepted() {
          "accepted"
        } else {
          "rejected"
        },
        permit_digest: Some(bundle.permit_digest()),
        runnable_digest: Some(bundle.runnable_digest()),
        operation_id: Some(bundle.operation_id()),
        target_identity: Some(bundle.target_identity()),
        terminal: Some(bundle.terminal().label()),
        failure_stage: bundle.failure_stage().map(stage => stage.label()),
        failure_detail: if bundle.failure_detail().is_empty() {
          None
        } else {
          Some(bundle.failure_detail())
        },
        bundle_digest: Some(bundle.digest_hex()),
        assessments: result
        .assessments()
        .map(value => {
          let scope = value.scope()
          let policy = value.policy()
          {
            assessment_digest: value.digest_hex(),
            status: value.status().label(),
            subject_digest: scope.subject(),
            operation: scope.operation(),
            environment: scope.environment(),
            verifier_id: value.verifier_id(),
            policy_id: policy.policy_id(),
            policy_revision: policy.revision(),
          }
        }),
        claims: result
        .claims()
        .map(value => {
          let body = value.body()
          let scope = body.scope()
          let policy = body.policy()
          {
            claim_digest: value.digest_hex(),
            subject_digest: scope.subject(),
            operation: scope.operation(),
            environment: scope.environment(),
            verifier_id: body.verifier_id(),
            policy_id: policy.policy_id(),
            policy_revision: policy.revision(),
            expires_at_ns: body.expires_at_ns(),
          }
        }),
        evidence_artifacts: {
          let artifacts : Array[@workbench_api.VerificationEvidenceArtifactView] = bundle
            .evidence()
            .map(value => {
              owner: value.owner(),
              schema_id: value.schema_id(),
              digest: value.digest_hex(),
              octets: value.canonical_bytes().length(),
            })
          sort_verification_evidence_views(artifacts)
          artifacts
        },
        interface_evidence: None,
        capture_evidence: None,
        related_grants: [],
        stages: bundle
        .stage_records()
        .map(record => {
          stage: record.stage().label(),
          disposition: record.disposition().label(),
          detail: record.detail(),
        }),
      }
  }
}

///|
fn sort_verification_evidence_views(
  values : Array[@workbench_api.VerificationEvidenceArtifactView],
) -> Unit {
  for index in 1..<values.length() {
    let mut cursor = index
    while cursor > 0 {
      let left = values[cursor - 1]
      let right = values[cursor]
      let left_key = left.owner + "|" + left.schema_id + "|" + left.digest
      let right_key = right.owner + "|" + right.schema_id + "|" + right.digest
      if verification_view_text_compare(left_key, right_key) <= 0 {
        break
      }
      values[cursor - 1] = right
      values[cursor] = left
      cursor -= 1
    }
  }
}

///|
fn verification_view_text_compare(left : String, right : String) -> Int {
  let left_bytes = @utf8.encode(left)
  let right_bytes = @utf8.encode(right)
  let limit = if left_bytes.length() < right_bytes.length() {
    left_bytes.length()
  } else {
    right_bytes.length()
  }
  for index in 0..<limit {
    if left_bytes[index] < right_bytes[index] {
      return -1
    }
    if left_bytes[index] > right_bytes[index] {
      return 1
    }
  }
  if left_bytes.length() < right_bytes.length() {
    -1
  } else if left_bytes.length() > right_bytes.length() {
    1
  } else {
    0
  }
}

///|
/// Observe a headless gate result. This is deliberately not an admission API:
/// the Workbench receives no policy, trust bundle, claim selector or permit.
pub fn WorkbenchApplication::observe_production_admission(
  self : WorkbenchApplication,
  result : @production_admission.ProductionAdmissionResult,
) -> @workbench_api.ProductionAdmissionReadModel raise WorkbenchApplicationError {
  let receipt = result.receipt()
  let grant = result.grant()
  let projection : @workbench_api.ProductionAdmissionReadModel = {
    schema: "isochronon.workbench.production-admission.v1",
    available: true,
    status: "admitted",
    receipt_digest: Some(receipt.digest_hex()),
    provider_operation_id: Some(receipt.provider_operation_id()),
    backend_id: Some(receipt.backend_id().value()),
    resolved_backend_binding_digest: Some(
      receipt.resolved_backend_binding_digest(),
    ),
    run_configuration_digest: Some(receipt.run_configuration_digest()),
    target_identity: Some(receipt.target_identity()),
    permit_nonce: Some(receipt.permit_nonce()),
    admitted_at_ns: Some(receipt.admitted_at_ns()),
    grant_claim_digests: grant.claim_digests(),
    grant: Some({
      grant_digest: grant.digest_hex(),
      policy_digest: grant.policy().digest_hex(),
      runnable_digest: grant.runnable_digest(),
      operation: grant.operation(),
      environment: grant.environment(),
      expires_at_ns: grant.expires_at_ns(),
    }),
    permit: Some({
      permit_digest: receipt.permit_digest(),
      purpose: "production-run",
      effects: receipt.effects().map(effect => effect.label()),
      expires_at_ns: receipt.permit_expires_at_ns(),
      consumed: true,
    }),
  }
  if !projection.passes_boundary() {
    raise InvalidApplicationState(
      "production admission projection failed boundary",
    )
  }
  self.last_production_admission = Some(projection)
  projection
}

///|
pub fn WorkbenchApplication::production_admission(
  self : WorkbenchApplication,
) -> @workbench_api.ProductionAdmissionReadModel {
  match self.last_production_admission {
    Some(value) => value
    None =>
      {
        schema: "isochronon.workbench.production-admission.v1",
        available: false,
        status: "not-observed",
        receipt_digest: None,
        provider_operation_id: None,
        backend_id: None,
        resolved_backend_binding_digest: None,
        run_configuration_digest: None,
        target_identity: None,
        permit_nonce: None,
        admitted_at_ns: None,
        grant_claim_digests: [],
        grant: None,
        permit: None,
      }
  }
}

///|
pub fn WorkbenchApplication::host(
  self : WorkbenchApplication,
  listener_bound? : Bool = false,
) -> @workbench_api.HostReadModel {
  let selected = self
    .activated()
    .runner_assignments()
    .map(assignment => assignment.provider_id().value()) catch {
      _ => []
    }
  let providers : Array[@workbench_api.HostProviderView] = self.composition
    .host_providers()
    .map(registration => {
      provider_id: registration.provider_id,
      runner_ids: registration.runner_ids.copy(),
      selected_by_project: selected.contains(registration.provider_id),
    })
  {
    schema: "isochronon.workbench.host.v2",
    service: "workbench-server",
    composition_generation: self.composition.generation(),
    composition_digest: self.composition.digest(),
    provider_catalog_digest: self.composition.provider_catalog_digest(),
    provider_count: self.composition.provider_count(),
    backend_count: self.composition.backend_count(),
    providers,
    listener_bound,
  }
}

///|
pub fn WorkbenchApplication::ethercat(
  self : WorkbenchApplication,
) -> @workbench_api.EtherCatWorkbenchReadModel raise WorkbenchApplicationError {
  let surface = self.composition.ethercat()
  let active_project_selected = surface.project_revision_digest ==
    self.active_project_revision_digest()
  let verification_enabled = active_project_selected &&
    self.ethercat_verification
    .map(registration => {
      ethercat_verification_registration_matches_surface(registration, surface)
    })
    .unwrap_or(false)
  {
    ..surface,
    active_project_selected,
    actions: surface.actions.map(action => {
      if action.action == @workbench_api.EtherCatVerifyRun {
        {
          ..action,
          enabled: verification_enabled,
          blocked_reason: if verification_enabled {
            None
          } else {
            Some(
              "exact verification project and server-owned launch registration are required",
            )
          },
        }
      } else {
        action
      }
    }),
  }
}

///|
pub fn WorkbenchApplication::submit_ethercat_action(
  self : WorkbenchApplication,
  request : @workbench_api.EtherCatActionRequest,
) -> @workbench_api.EtherCatActionResponse raise WorkbenchApplicationError {
  if !request.passes_boundary() {
    raise InvalidApplicationState("EtherCAT action request failed boundary")
  }
  if request.action == @workbench_api.EtherCatVerifyRun {
    self.submit_ethercat_verification(request)
  } else {
    self.composition.submit_ethercat(
      request,
      self.active_project_revision_digest(),
      self.production_admission(),
    )
  }
}

///|
fn WorkbenchApplication::submit_ethercat_verification(
  self : WorkbenchApplication,
  request : @workbench_api.EtherCatActionRequest,
) -> @workbench_api.EtherCatActionResponse raise WorkbenchApplicationError {
  let surface = self.ethercat()
  let registration_matches = self.ethercat_verification
    .map(registration => {
      ethercat_verification_registration_matches_surface(registration, surface)
    })
    .unwrap_or(false)
  let advertised = surface.actions.filter(action => {
    action.action == @workbench_api.EtherCatVerifyRun
  })
  let action_enabled = match advertised {
    [action] => action.enabled
    _ => false
  }
  let gates : Array[@workbench_api.EtherCatActionGateView] = [
    {
      gate: "project-revision",
      passed: request.expected_project_revision_digest ==
      surface.project_revision_digest,
      detail: "request must pin the exact registered ProjectRevisionRecord",
    },
    {
      gate: "runnable",
      passed: request.expected_runnable_digest == surface.runnable_digest,
      detail: "request must pin the exact operation-only RunnableRevision",
    },
    {
      gate: "operation",
      passed: request.expected_operation_digest ==
      surface.run_control.operation_digest,
      detail: "request must pin the current stack-owned operation contract",
    },
    {
      gate: "target",
      passed: request.target_identity == surface.target_identity,
      detail: "request must pin the exact deployment target",
    },
    {
      gate: "active-project",
      passed: surface.active_project_selected,
      detail: "the registered full-run revision must be the active project",
    },
    {
      gate: "verification-registration",
      passed: registration_matches && action_enabled,
      detail: "server must install one exact verification launch before listen",
    },
    {
      gate: "server-owned-authority",
      passed: request.permit_digest is None && request.grant_digest is None,
      detail: "client permit/grant fields cannot authorize VerificationRun",
    },
    {
      gate: "runner-idle",
      passed: self.active is None,
      detail: "verification cannot overlap the production runner lifecycle",
    },
    {
      gate: "request-replay",
      passed: !self.used_ethercat_verification_request_ids.contains(
        request.request_id,
      ),
      detail: "each verification request id is one-time",
    },
    {
      gate: "launch-budget",
      passed: self.used_ethercat_verification_request_ids.length() < 64,
      detail: "one Workbench process retains at most 64 verification launches",
    },
  ]
  if gates.any(gate => !gate.passed) {
    return {
      schema: "isochronon.workbench.ethercat-action-response.v1",
      request_id: request.request_id,
      action: request.action,
      disposition: @workbench_api.EtherCatActionBlocked,
      executed: false,
      session_id: None,
      artifact_digest: None,
      gates,
      detail: "EtherCAT VerificationRun was blocked before server-owned launch",
    }
  }
  guard self.ethercat_verification is Some(registration) else {
    raise InvalidApplicationState("EtherCAT verification registration vanished")
  }
  self.used_ethercat_verification_request_ids.push(request.request_id)
  self.verification_launch_sequence += 1L
  let server_nonce = "workbench-verification." +
    self.verification_launch_sequence.to_string()
  let result = registration.launch(server_nonce) catch {
    error => {
      let error_detail = bounded_ethercat_verification_failure_detail(
        "\{Repr(error)}",
      )
      let failed_gates = gates.copy()
      failed_gates.push({
        gate: "launch-result",
        passed: false,
        detail: "server-owned verification launch failed: " + error_detail,
      })
      return {
        schema: "isochronon.workbench.ethercat-action-response.v1",
        request_id: request.request_id,
        action: request.action,
        disposition: @workbench_api.EtherCatActionFailed,
        executed: false,
        session_id: None,
        artifact_digest: None,
        gates: failed_gates,
        detail: "server-owned EtherCAT VerificationRun launch failed",
      }
    }
  }
  let projection = verification_run_projection(result)
  if !projection.passes_boundary() {
    raise InvalidApplicationState("verification projection failed boundary")
  }
  self.last_verification = Some(projection)
  let result_matches = projection.authorization_status == "accepted" &&
    projection.runnable_digest == Some(surface.runnable_digest) &&
    projection.operation_id == Some(surface.run_control.operation_id) &&
    projection.target_identity == Some(surface.target_identity) &&
    projection.session_id is Some(_) &&
    projection.permit_digest is Some(_) &&
    projection.bundle_digest is Some(_)
  let session_fresh = projection.session_id
    .map(session_id => !self.used_session_ids.contains(session_id))
    .unwrap_or(false)
  let result_gates = gates.copy()
  result_gates.push({
    gate: "launch-result",
    passed: result_matches,
    detail: "terminal result must preserve exact runnable, operation, target and bundle pins",
  })
  result_gates.push({
    gate: "session-freshness",
    passed: session_fresh,
    detail: "server-owned launch must return a session unused by any production or verification run",
  })
  if session_fresh {
    match projection.session_id {
      Some(session_id) => self.used_session_ids.push(session_id)
      None => ()
    }
  }
  if !result_matches || !session_fresh {
    let terminal_evidence = projection.bundle_digest is Some(_)
    return {
      schema: "isochronon.workbench.ethercat-action-response.v1",
      request_id: request.request_id,
      action: request.action,
      disposition: @workbench_api.EtherCatActionFailed,
      executed: terminal_evidence,
      session_id: projection.session_id,
      artifact_digest: if terminal_evidence {
        projection.bundle_digest
      } else {
        None
      },
      gates: result_gates,
      detail: "server-owned verification result did not satisfy registration and freshness gates",
    }
  }
  {
    schema: "isochronon.workbench.ethercat-action-response.v1",
    request_id: request.request_id,
    action: request.action,
    disposition: @workbench_api.EtherCatActionCompleted,
    executed: true,
    session_id: projection.session_id,
    artifact_digest: projection.bundle_digest,
    gates: result_gates,
    detail: "EtherCAT VerificationRun reached a terminal evidence bundle",
  }
}

///|
fn bounded_ethercat_verification_failure_detail(detail : String) -> String {
  let bytes = @utf8.encode(detail)
  if !bytes.is_empty() && bytes.length() <= 768 {
    return detail
  }
  let digest = try! @isocontent.CanonicalBytes::new(
      EtherCatVerificationFailureContent,
      schema_version=1,
      bytes,
    )
    .digest()
    .to_hex()
  "launch detail was empty or exceeded 768 UTF-8 bytes; digest=" + digest
}

///|
fn ethercat_verification_registration_matches_surface(
  registration : EtherCatVerificationLaunchRegistration,
  surface : @workbench_api.EtherCatWorkbenchReadModel,
) -> Bool {
  registration.project_record.digest_hex() == surface.project_revision_digest &&
  registration.runnable.pin().digest_hex() == surface.runnable_digest &&
  registration.composition_digest == surface.composition_digest &&
  registration.network_plan_digest == surface.network_plan_digest &&
  registration.operation_digest == surface.run_control.operation_digest &&
  registration.target_identity == surface.target_identity
}

///|
fn WorkbenchApplication::active_project_revision_digest(
  self : WorkbenchApplication,
) -> String raise WorkbenchApplicationError {
  let activated = self.activated()
  (@storage.ProjectRevisionRecord::new(self.project, activated) catch {
    error => raise StorageFailure("EtherCAT active revision: \{Repr(error)}")
  }).digest_hex()
}

///|
fn cleanup_prepared(prepared : Array[PreparedAssignment]) -> Unit {
  for item in prepared {
    try item.adapter.cleanup() catch {
      _ => ()
    } noraise {
      _ => ()
    }
  }
}

///|
fn valid_application_digest(value : String) -> Bool {
  value.length() == 64 &&
  value.all(char => (char >= '0' && char <= '9') || (char >= 'a' && char <= 'f'))
}
