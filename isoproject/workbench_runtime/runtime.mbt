///|
/// Runner-fed runtime observation contracts for the IsoProject workbench.
///
/// The store accepts self-reported snapshots but never verifies runtime or live
/// evidence. Native runner binding and push streaming belong to E5C3B/E5V.

///|
const DIAGNOSTIC_CAPACITY : Int = 64

///|
const ARTIFACT_CAPACITY : Int = 32

///|
pub(all) enum WorkbenchRuntimeTaskStatus {
  NotObserved
  Running
  Stopped
  Failed
} derive(Eq, Debug)

///|
pub fn WorkbenchRuntimeTaskStatus::label(
  self : WorkbenchRuntimeTaskStatus,
) -> String {
  match self {
    NotObserved => "not-observed"
    Running => "running"
    Stopped => "stopped"
    Failed => "failed"
  }
}

///|
pub(all) enum WorkbenchRuntimeSourceKind {
  Simulation
  Replay
  ExternalRunner
  LiveRuntime
} derive(Eq, Debug)

///|
pub fn WorkbenchRuntimeSourceKind::label(
  self : WorkbenchRuntimeSourceKind,
) -> String {
  match self {
    Simulation => "simulation"
    Replay => "replay"
    ExternalRunner => "external-runner"
    LiveRuntime => "live-runtime"
  }
}

///|
pub(all) enum WorkbenchRuntimeSourceStatus {
  Connected
  Disconnected
  SourceFailed
} derive(Eq, Debug)

///|
pub fn WorkbenchRuntimeSourceStatus::label(
  self : WorkbenchRuntimeSourceStatus,
) -> String {
  match self {
    Connected => "connected"
    Disconnected => "disconnected"
    SourceFailed => "failed"
  }
}

///|
pub(all) struct WorkbenchRuntimeTaskInput {
  task_id : String
  status : String
  cycle_count : Int
  last_period_ns : String?
  max_jitter_ns : String?
  deadline_miss_count : Int
  observation_age_ns : String?
  error_message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRuntimeTaskInput::make(
  task_id~ : String,
  status~ : String,
  cycle_count? : Int = 0,
  last_period_ns? : String,
  max_jitter_ns? : String,
  deadline_miss_count? : Int = 0,
  observation_age_ns? : String,
  error_message? : String = "",
) -> WorkbenchRuntimeTaskInput {
  {
    task_id,
    status,
    cycle_count,
    last_period_ns,
    max_jitter_ns,
    deadline_miss_count,
    observation_age_ns,
    error_message,
  }
}

///|
pub(all) struct WorkbenchRuntimeDiagnosticInput {
  id : String
  severity : String
  code : String
  task_id : String
  message : String
  observed_at_ns : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRuntimeDiagnosticInput::make(
  id~ : String,
  severity~ : String,
  code~ : String,
  task_id? : String = "",
  message~ : String,
  observed_at_ns~ : String,
) -> WorkbenchRuntimeDiagnosticInput {
  { id, severity, code, task_id, message, observed_at_ns }
}

///|
pub(all) struct WorkbenchRuntimeArtifactInput {
  id : String
  kind : String
  status : String
  route : String
  sha256 : String
  blocker_id : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRuntimeArtifactInput::make(
  id~ : String,
  kind~ : String,
  status~ : String,
  route? : String = "",
  sha256? : String = "",
  blocker_id? : String = "",
) -> WorkbenchRuntimeArtifactInput {
  { id, kind, status, route, sha256, blocker_id }
}

///|
pub(all) struct WorkbenchRuntimeObservationRequest {
  project_id : String
  source_id : String
  source_kind : String
  source_session_id : String
  source_status : String
  sequence : Int
  observed_at_ns : String
  tasks : Array[WorkbenchRuntimeTaskInput]
  diagnostics : Array[WorkbenchRuntimeDiagnosticInput]
  artifacts : Array[WorkbenchRuntimeArtifactInput]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRuntimeObservationRequest::make(
  project_id~ : String,
  source_id~ : String,
  source_kind~ : String,
  source_session_id~ : String,
  source_status~ : String,
  sequence~ : Int,
  observed_at_ns~ : String,
  tasks~ : Array[WorkbenchRuntimeTaskInput],
  diagnostics? : Array[WorkbenchRuntimeDiagnosticInput] = [],
  artifacts? : Array[WorkbenchRuntimeArtifactInput] = [],
) -> WorkbenchRuntimeObservationRequest {
  {
    project_id,
    source_id,
    source_kind,
    source_session_id,
    source_status,
    sequence,
    observed_at_ns,
    tasks,
    diagnostics,
    artifacts,
  }
}

///|
pub fn WorkbenchRuntimeObservationRequest::to_json_text(
  self : WorkbenchRuntimeObservationRequest,
) -> String {
  self.to_json().stringify()
}

///|
pub(all) struct WorkbenchRuntimeTaskObservation {
  task_id : String
  runtime_profile_id : String
  configured_period_ns : String?
  configured_deadline_ns : String?
  status : String
  cycle_count : Int
  last_period_ns : String?
  max_jitter_ns : String?
  deadline_miss_count : Int
  observation_age_ns : String?
  error_message : String
  runner_reported : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchRuntimeSnapshot {
  schema : String
  status : String
  project_id : String
  source_id : String
  source_kind : String
  source_session_id : String
  source_status : String
  sequence : Int
  observed_at_ns : String
  task_count : Int
  running_count : Int
  stopped_count : Int
  failed_count : Int
  not_observed_count : Int
  diagnostic_count : Int
  artifact_count : Int
  runner_reported : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
  tasks : Array[WorkbenchRuntimeTaskObservation]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRuntimeSnapshot::to_json_text(
  self : WorkbenchRuntimeSnapshot,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRuntimeSnapshot::passes_no_evidence_boundary(
  self : WorkbenchRuntimeSnapshot,
) -> Bool {
  !self.runtime_observation_verified &&
  !self.live_evidence_claim &&
  self.task_count == self.tasks.length() &&
  self.task_count ==
  self.running_count +
  self.stopped_count +
  self.failed_count +
  self.not_observed_count &&
  self.tasks.all(fn(task) {
    task.runner_reported == self.runner_reported ||
    (!self.runner_reported && task.status == "not-observed")
  })
}

///|
pub(all) struct WorkbenchRuntimeDiagnosticEvent {
  id : String
  severity : String
  code : String
  task_id : String
  message : String
  observed_at_ns : String
  runner_reported : Bool
  verified : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchRuntimeDiagnosticsResource {
  schema : String
  status : String
  project_id : String
  source_id : String
  source_session_id : String
  source_status : String
  sequence : Int
  bounded_capacity : Int
  event_count : Int
  info_count : Int
  warning_count : Int
  error_count : Int
  runner_reported : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
  events : Array[WorkbenchRuntimeDiagnosticEvent]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRuntimeDiagnosticsResource::to_json_text(
  self : WorkbenchRuntimeDiagnosticsResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRuntimeDiagnosticsResource::passes_no_evidence_boundary(
  self : WorkbenchRuntimeDiagnosticsResource,
) -> Bool {
  self.bounded_capacity == DIAGNOSTIC_CAPACITY &&
  self.event_count == self.events.length() &&
  self.event_count <= self.bounded_capacity &&
  self.event_count == self.info_count + self.warning_count + self.error_count &&
  !self.runtime_observation_verified &&
  !self.live_evidence_claim &&
  self.events.all(fn(event) { !event.verified })
}

///|
pub(all) struct WorkbenchRuntimeArtifactFact {
  id : String
  kind : String
  status : String
  route : String
  sha256 : String
  blocker_id : String
  runner_reported : Bool
  verified : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchRuntimeEvidenceResource {
  schema : String
  status : String
  project_id : String
  source_id : String
  source_session_id : String
  sequence : Int
  bounded_capacity : Int
  artifact_count : Int
  reported_count : Int
  missing_count : Int
  blocked_count : Int
  verified_count : Int
  runner_reported : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
  artifacts : Array[WorkbenchRuntimeArtifactFact]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRuntimeEvidenceResource::to_json_text(
  self : WorkbenchRuntimeEvidenceResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRuntimeEvidenceResource::passes_no_evidence_boundary(
  self : WorkbenchRuntimeEvidenceResource,
) -> Bool {
  self.bounded_capacity == ARTIFACT_CAPACITY &&
  self.artifact_count == self.artifacts.length() &&
  self.artifact_count <= self.bounded_capacity &&
  self.artifact_count ==
  self.reported_count + self.missing_count + self.blocked_count &&
  self.verified_count == 0 &&
  !self.runtime_observation_verified &&
  !self.live_evidence_claim &&
  self.artifacts.all(fn(artifact) { !artifact.verified })
}

///|
pub(all) struct WorkbenchRuntimeResourceBundle {
  schema : String
  project_id : String
  sequence : Int
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
  snapshot : WorkbenchRuntimeSnapshot
  diagnostics : WorkbenchRuntimeDiagnosticsResource
  evidence : WorkbenchRuntimeEvidenceResource
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRuntimeResourceBundle::to_json_text(
  self : WorkbenchRuntimeResourceBundle,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRuntimeResourceBundle::passes_no_evidence_boundary(
  self : WorkbenchRuntimeResourceBundle,
) -> Bool {
  !self.runtime_observation_verified &&
  !self.live_evidence_claim &&
  self.project_id == self.snapshot.project_id &&
  self.project_id == self.diagnostics.project_id &&
  self.project_id == self.evidence.project_id &&
  self.sequence == self.snapshot.sequence &&
  self.sequence == self.diagnostics.sequence &&
  self.sequence == self.evidence.sequence &&
  self.snapshot.passes_no_evidence_boundary() &&
  self.diagnostics.passes_no_evidence_boundary() &&
  self.evidence.passes_no_evidence_boundary()
}

///|
pub(all) struct WorkbenchRuntimeIngestResponse {
  schema : String
  status : String
  http_status : Int
  current_sequence : Int
  applied_sequence : Int
  issue_count : Int
  issues : Array[String]
  runner_reported : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRuntimeIngestResponse::to_json_text(
  self : WorkbenchRuntimeIngestResponse,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRuntimeIngestResponse::passes_no_evidence_boundary(
  self : WorkbenchRuntimeIngestResponse,
) -> Bool {
  !self.runtime_observation_verified &&
  !self.live_evidence_claim &&
  self.issue_count == self.issues.length() &&
  self.runner_reported == (self.status == "accepted")
}

///|
pub struct WorkbenchRuntimeStore {
  priv project : @project.IsoProject
  priv mut current : WorkbenchRuntimeSnapshot
  priv mut current_diagnostics : WorkbenchRuntimeDiagnosticsResource
  priv mut current_evidence : WorkbenchRuntimeEvidenceResource
}

///|
pub fn WorkbenchRuntimeStore::new(
  project : @project.IsoProject,
) -> WorkbenchRuntimeStore {
  {
    project,
    current: initial_snapshot(project),
    current_diagnostics: initial_diagnostics(project.id),
    current_evidence: initial_evidence(project.id),
  }
}

///|
pub fn WorkbenchRuntimeStore::snapshot(
  self : WorkbenchRuntimeStore,
) -> WorkbenchRuntimeSnapshot {
  copy_snapshot(self.current)
}

///|
pub fn WorkbenchRuntimeStore::diagnostics(
  self : WorkbenchRuntimeStore,
) -> WorkbenchRuntimeDiagnosticsResource {
  copy_diagnostics(self.current_diagnostics)
}

///|
pub fn WorkbenchRuntimeStore::evidence(
  self : WorkbenchRuntimeStore,
) -> WorkbenchRuntimeEvidenceResource {
  copy_evidence(self.current_evidence)
}

///|
pub fn WorkbenchRuntimeStore::resources(
  self : WorkbenchRuntimeStore,
) -> WorkbenchRuntimeResourceBundle {
  let snapshot = copy_snapshot(self.current)
  let diagnostics = copy_diagnostics(self.current_diagnostics)
  let evidence = copy_evidence(self.current_evidence)
  {
    schema: @shared.RuntimeResources.response_schema(),
    project_id: snapshot.project_id,
    sequence: snapshot.sequence,
    runtime_observation_verified: false,
    live_evidence_claim: false,
    snapshot,
    diagnostics,
    evidence,
  }
}

///|
pub fn WorkbenchRuntimeStore::ingest(
  self : WorkbenchRuntimeStore,
  request : WorkbenchRuntimeObservationRequest,
) -> WorkbenchRuntimeIngestResponse {
  let issues = validate_request(self.project, self.current, request)
  if !issues.is_empty() {
    return ingest_response(
      "validation-error",
      422,
      self.current.sequence,
      0,
      issues,
      false,
    )
  }
  if request.sequence <= self.current.sequence {
    return ingest_response(
      "stale-sequence",
      409,
      self.current.sequence,
      0,
      [
        "sequence must be strictly greater than current sequence " +
        self.current.sequence.to_string(),
      ],
      false,
    )
  }
  let tasks = observed_tasks(self.project, request.tasks)
  let diagnostics = diagnostics_resource(request, self.project.id)
  let evidence = evidence_resource(request, self.project.id)
  let snapshot = snapshot_resource(request, self.project.id, tasks)
  self.current = snapshot
  self.current_diagnostics = diagnostics
  self.current_evidence = evidence
  ingest_response("accepted", 202, request.sequence, request.sequence, [], true)
}

///|
pub fn workbench_runtime_observation_request_from_json(
  text : String,
) -> WorkbenchRuntimeObservationRequest? {
  let json = @json.parse(text[:]) catch { _ => return None }
  normalize_runtime_optional_null_fields(json)
  Some(@json.from_json(json)) catch {
    _ => None
  }
}

///|
/// MoonBit's derived struct decoder treats optional fields as omittable, while
/// common JSON clients such as PowerShell emit absent values as explicit null.
fn normalize_runtime_optional_null_fields(json : Json) -> Unit {
  guard json is Object(root) else { return }
  guard root.get("tasks") is Some(Array(tasks)) else { return }
  for item in tasks {
    guard item is Object(task) else { continue }
    for field in ["last_period_ns", "max_jitter_ns", "observation_age_ns"] {
      if task.get(field) is Some(Null) {
        task.remove(field)
      }
    }
  }
}

///|
pub fn workbench_runtime_invalid_json_response(
  current_sequence : Int,
) -> WorkbenchRuntimeIngestResponse {
  ingest_response(
    "invalid-json",
    400,
    current_sequence,
    0,
    ["request body is not valid WorkbenchRuntimeObservationRequest JSON"],
    false,
  )
}

///|
fn initial_snapshot(project : @project.IsoProject) -> WorkbenchRuntimeSnapshot {
  let tasks = project.tasks.map(task => initial_task(task))
  {
    schema: @shared.RuntimeSnapshot.response_schema(),
    status: "not-observed",
    project_id: project.id,
    source_id: "",
    source_kind: "none",
    source_session_id: "",
    source_status: "disconnected",
    sequence: 0,
    observed_at_ns: "0",
    task_count: tasks.length(),
    running_count: 0,
    stopped_count: 0,
    failed_count: 0,
    not_observed_count: tasks.length(),
    diagnostic_count: 0,
    artifact_count: 0,
    runner_reported: false,
    runtime_observation_verified: false,
    live_evidence_claim: false,
    tasks,
  }
}

///|
fn initial_task(task : @project.TaskConfig) -> WorkbenchRuntimeTaskObservation {
  {
    task_id: task.id,
    runtime_profile_id: task.runtime_profile_id,
    configured_period_ns: optional_int64_text(task.period_ns),
    configured_deadline_ns: optional_int64_text(task.deadline_ns),
    status: "not-observed",
    cycle_count: 0,
    last_period_ns: None,
    max_jitter_ns: None,
    deadline_miss_count: 0,
    observation_age_ns: None,
    error_message: "",
    runner_reported: false,
  }
}

///|
fn initial_diagnostics(
  project_id : String,
) -> WorkbenchRuntimeDiagnosticsResource {
  {
    schema: @shared.RuntimeDiagnostics.response_schema(),
    status: "not-observed",
    project_id,
    source_id: "",
    source_session_id: "",
    source_status: "disconnected",
    sequence: 0,
    bounded_capacity: DIAGNOSTIC_CAPACITY,
    event_count: 0,
    info_count: 0,
    warning_count: 0,
    error_count: 0,
    runner_reported: false,
    runtime_observation_verified: false,
    live_evidence_claim: false,
    events: [],
  }
}

///|
fn initial_evidence(project_id : String) -> WorkbenchRuntimeEvidenceResource {
  {
    schema: @shared.RuntimeEvidence.response_schema(),
    status: "not-observed",
    project_id,
    source_id: "",
    source_session_id: "",
    sequence: 0,
    bounded_capacity: ARTIFACT_CAPACITY,
    artifact_count: 0,
    reported_count: 0,
    missing_count: 0,
    blocked_count: 0,
    verified_count: 0,
    runner_reported: false,
    runtime_observation_verified: false,
    live_evidence_claim: false,
    artifacts: [],
  }
}

///|
fn validate_request(
  project : @project.IsoProject,
  current : WorkbenchRuntimeSnapshot,
  request : WorkbenchRuntimeObservationRequest,
) -> Array[String] {
  let issues : Array[String] = []
  if request.project_id != project.id {
    issues.push("project_id does not match current workbench project")
  }
  if !valid_atom(request.source_id, 128) {
    issues.push("source_id must be a non-empty bounded identifier")
  }
  if !valid_atom(request.source_session_id, 128) {
    issues.push("source_session_id must be a non-empty bounded identifier")
  }
  let source_kind = source_kind_from_label(request.source_kind)
  if source_kind is None {
    issues.push("source_kind is not supported")
  }
  let source_status = source_status_from_label(request.source_status)
  if source_status is None {
    issues.push("source_status is not supported")
  }
  if request.sequence <= 0 {
    issues.push("sequence must be positive")
  }
  if !valid_decimal_ns(request.observed_at_ns) {
    issues.push("observed_at_ns must be a bounded non-negative decimal string")
  }
  validate_tasks(issues, project, current, request, source_status)
  validate_diagnostics(issues, project, request.diagnostics)
  validate_artifacts(issues, request.artifacts)
  issues
}

///|
fn validate_tasks(
  issues : Array[String],
  project : @project.IsoProject,
  current : WorkbenchRuntimeSnapshot,
  request : WorkbenchRuntimeObservationRequest,
  source_status : WorkbenchRuntimeSourceStatus?,
) -> Unit {
  if request.tasks.length() != project.tasks.length() {
    issues.push("tasks must cover the current project task inventory exactly")
  }
  let seen : Array[String] = []
  for input in request.tasks {
    if seen.contains(input.task_id) {
      issues.push("duplicate-task:" + input.task_id)
    } else {
      seen.push(input.task_id)
    }
    if project_task(project, input.task_id) is None {
      issues.push("unknown-task:" + input.task_id)
    }
    validate_task_metrics(issues, input)
    match task_status_from_label(input.status) {
      None => issues.push("invalid-task-status:" + input.task_id)
      Some(next) => {
        validate_source_task_status(issues, input.task_id, next, source_status)
        match current_task(current, input.task_id) {
          Some(previous) =>
            match task_status_from_label(previous.status) {
              Some(previous_status) =>
                if !runtime_transition_allowed(
                    previous_status, next, source_status,
                  ) {
                  issues.push("illegal-task-transition:" + input.task_id)
                }
              None => ()
            }
          None => ()
        }
      }
    }
  }
  for task in project.tasks {
    if !seen.contains(task.id) {
      issues.push("missing-task:" + task.id)
    }
  }
}

///|
fn validate_task_metrics(
  issues : Array[String],
  input : WorkbenchRuntimeTaskInput,
) -> Unit {
  if input.cycle_count < 0 {
    issues.push("negative-cycle-count:" + input.task_id)
  }
  if input.deadline_miss_count < 0 {
    issues.push("negative-deadline-miss-count:" + input.task_id)
  }
  if !valid_optional_decimal_ns(input.last_period_ns) {
    issues.push("invalid-last-period-ns:" + input.task_id)
  }
  if !valid_optional_decimal_ns(input.max_jitter_ns) {
    issues.push("invalid-max-jitter-ns:" + input.task_id)
  }
  if !valid_optional_decimal_ns(input.observation_age_ns) {
    issues.push("invalid-observation-age-ns:" + input.task_id)
  }
  match task_status_from_label(input.status) {
    Some(NotObserved) =>
      if input.cycle_count != 0 ||
        input.deadline_miss_count != 0 ||
        input.last_period_ns is Some(_) ||
        input.max_jitter_ns is Some(_) ||
        input.observation_age_ns is Some(_) ||
        input.error_message.trim().length() > 0 {
        issues.push("not-observed-task-has-runtime-metrics:" + input.task_id)
      }
    Some(Failed) =>
      if !valid_text(input.error_message, 1024) {
        issues.push("failed-task-requires-error-message:" + input.task_id)
      }
    Some(_) =>
      if input.error_message.trim().length() > 0 {
        issues.push("non-failed-task-has-error-message:" + input.task_id)
      }
    None => ()
  }
}

///|
fn validate_source_task_status(
  issues : Array[String],
  task_id : String,
  status : WorkbenchRuntimeTaskStatus,
  source_status : WorkbenchRuntimeSourceStatus?,
) -> Unit {
  match source_status {
    Some(Connected) =>
      if status == NotObserved {
        issues.push("connected-source-has-not-observed-task:" + task_id)
      }
    Some(Disconnected) =>
      if status != NotObserved {
        issues.push("disconnected-source-has-observed-task:" + task_id)
      }
    Some(SourceFailed) =>
      if status == Running || status == NotObserved {
        issues.push("failed-source-has-invalid-task-status:" + task_id)
      }
    None => ()
  }
}

///|
fn runtime_transition_allowed(
  previous : WorkbenchRuntimeTaskStatus,
  next : WorkbenchRuntimeTaskStatus,
  source_status : WorkbenchRuntimeSourceStatus?,
) -> Bool {
  if next == NotObserved {
    source_status == Some(Disconnected)
  } else {
    match previous {
      NotObserved | Running | Stopped | Failed => true
    }
  }
}

///|
fn validate_diagnostics(
  issues : Array[String],
  project : @project.IsoProject,
  diagnostics : ArrayView[WorkbenchRuntimeDiagnosticInput],
) -> Unit {
  if diagnostics.length() > DIAGNOSTIC_CAPACITY {
    issues.push("diagnostic-capacity-exceeded")
  }
  let seen : Array[String] = []
  for event in diagnostics {
    if !valid_atom(event.id, 128) {
      issues.push("invalid-diagnostic-id")
    } else if seen.contains(event.id) {
      issues.push("duplicate-diagnostic:" + event.id)
    } else {
      seen.push(event.id)
    }
    if event.severity != "info" &&
      event.severity != "warning" &&
      event.severity != "error" {
      issues.push("invalid-diagnostic-severity:" + event.id)
    }
    if !valid_atom(event.code, 128) {
      issues.push("invalid-diagnostic-code:" + event.id)
    }
    if !valid_text(event.message, 1024) {
      issues.push("invalid-diagnostic-message:" + event.id)
    }
    if !valid_decimal_ns(event.observed_at_ns) {
      issues.push("invalid-diagnostic-time:" + event.id)
    }
    if event.task_id != "" && project_task(project, event.task_id) is None {
      issues.push("unknown-diagnostic-task:" + event.task_id)
    }
  }
}

///|
fn validate_artifacts(
  issues : Array[String],
  artifacts : ArrayView[WorkbenchRuntimeArtifactInput],
) -> Unit {
  if artifacts.length() > ARTIFACT_CAPACITY {
    issues.push("artifact-capacity-exceeded")
  }
  let seen : Array[String] = []
  for artifact in artifacts {
    if !valid_atom(artifact.id, 128) {
      issues.push("invalid-artifact-id")
    } else if seen.contains(artifact.id) {
      issues.push("duplicate-artifact:" + artifact.id)
    } else {
      seen.push(artifact.id)
    }
    if !valid_artifact_kind(artifact.kind) {
      issues.push("invalid-artifact-kind:" + artifact.id)
    }
    if !valid_artifact_status(artifact.status) {
      issues.push("invalid-artifact-status:" + artifact.id)
    }
    if artifact.route.length() > 512 ||
      artifact.route.contains("\n") ||
      artifact.route.contains("\r") {
      issues.push("invalid-artifact-route:" + artifact.id)
    }
    if artifact.sha256 != "" && !valid_sha256(artifact.sha256) {
      issues.push("invalid-artifact-sha256:" + artifact.id)
    }
    if artifact.status == "reported" && artifact.route.trim().length() == 0 {
      issues.push("reported-artifact-requires-route:" + artifact.id)
    }
    if artifact.status == "blocked" && !valid_atom(artifact.blocker_id, 128) {
      issues.push("blocked-artifact-requires-blocker:" + artifact.id)
    }
  }
}

///|
fn observed_tasks(
  project : @project.IsoProject,
  inputs : ArrayView[WorkbenchRuntimeTaskInput],
) -> Array[WorkbenchRuntimeTaskObservation] {
  let tasks : Array[WorkbenchRuntimeTaskObservation] = []
  for task in project.tasks {
    match task_input(inputs, task.id) {
      Some(input) =>
        tasks.push({
          task_id: task.id,
          runtime_profile_id: task.runtime_profile_id,
          configured_period_ns: optional_int64_text(task.period_ns),
          configured_deadline_ns: optional_int64_text(task.deadline_ns),
          status: input.status,
          cycle_count: input.cycle_count,
          last_period_ns: input.last_period_ns,
          max_jitter_ns: input.max_jitter_ns,
          deadline_miss_count: input.deadline_miss_count,
          observation_age_ns: input.observation_age_ns,
          error_message: input.error_message,
          runner_reported: true,
        })
      None => tasks.push(initial_task(task))
    }
  }
  tasks
}

///|
fn snapshot_resource(
  request : WorkbenchRuntimeObservationRequest,
  project_id : String,
  tasks : Array[WorkbenchRuntimeTaskObservation],
) -> WorkbenchRuntimeSnapshot {
  {
    schema: @shared.RuntimeSnapshot.response_schema(),
    status: if request.source_status == "disconnected" {
      "not-observed"
    } else if request.source_status == "failed" {
      "source-failed"
    } else {
      "ok"
    },
    project_id,
    source_id: request.source_id,
    source_kind: request.source_kind,
    source_session_id: request.source_session_id,
    source_status: request.source_status,
    sequence: request.sequence,
    observed_at_ns: request.observed_at_ns,
    task_count: tasks.length(),
    running_count: count_task_status(tasks, "running"),
    stopped_count: count_task_status(tasks, "stopped"),
    failed_count: count_task_status(tasks, "failed"),
    not_observed_count: count_task_status(tasks, "not-observed"),
    diagnostic_count: request.diagnostics.length(),
    artifact_count: request.artifacts.length(),
    runner_reported: true,
    runtime_observation_verified: false,
    live_evidence_claim: false,
    tasks,
  }
}

///|
fn diagnostics_resource(
  request : WorkbenchRuntimeObservationRequest,
  project_id : String,
) -> WorkbenchRuntimeDiagnosticsResource {
  let events = request.diagnostics.map(event => {
    id: event.id,
    severity: event.severity,
    code: event.code,
    task_id: event.task_id,
    message: event.message,
    observed_at_ns: event.observed_at_ns,
    runner_reported: true,
    verified: false,
  })
  {
    schema: @shared.RuntimeDiagnostics.response_schema(),
    status: if events.is_empty() {
      "empty"
    } else {
      "reported"
    },
    project_id,
    source_id: request.source_id,
    source_session_id: request.source_session_id,
    source_status: request.source_status,
    sequence: request.sequence,
    bounded_capacity: DIAGNOSTIC_CAPACITY,
    event_count: events.length(),
    info_count: count_diagnostic_severity(events, "info"),
    warning_count: count_diagnostic_severity(events, "warning"),
    error_count: count_diagnostic_severity(events, "error"),
    runner_reported: true,
    runtime_observation_verified: false,
    live_evidence_claim: false,
    events,
  }
}

///|
fn evidence_resource(
  request : WorkbenchRuntimeObservationRequest,
  project_id : String,
) -> WorkbenchRuntimeEvidenceResource {
  let artifacts = request.artifacts.map(artifact => {
    id: artifact.id,
    kind: artifact.kind,
    status: artifact.status,
    route: artifact.route,
    sha256: artifact.sha256,
    blocker_id: artifact.blocker_id,
    runner_reported: true,
    verified: false,
  })
  {
    schema: @shared.RuntimeEvidence.response_schema(),
    status: if artifacts.is_empty() {
      "empty"
    } else {
      "reported-unverified"
    },
    project_id,
    source_id: request.source_id,
    source_session_id: request.source_session_id,
    sequence: request.sequence,
    bounded_capacity: ARTIFACT_CAPACITY,
    artifact_count: artifacts.length(),
    reported_count: count_artifact_status(artifacts, "reported"),
    missing_count: count_artifact_status(artifacts, "missing"),
    blocked_count: count_artifact_status(artifacts, "blocked"),
    verified_count: 0,
    runner_reported: true,
    runtime_observation_verified: false,
    live_evidence_claim: false,
    artifacts,
  }
}

///|
fn ingest_response(
  status : String,
  http_status : Int,
  current_sequence : Int,
  applied_sequence : Int,
  issues : Array[String],
  runner_reported : Bool,
) -> WorkbenchRuntimeIngestResponse {
  {
    schema: @shared.RuntimeObservations.response_schema(),
    status,
    http_status,
    current_sequence,
    applied_sequence,
    issue_count: issues.length(),
    issues,
    runner_reported,
    runtime_observation_verified: false,
    live_evidence_claim: false,
  }
}

///|
fn task_status_from_label(label : String) -> WorkbenchRuntimeTaskStatus? {
  match label {
    "not-observed" => Some(NotObserved)
    "running" => Some(Running)
    "stopped" => Some(Stopped)
    "failed" => Some(Failed)
    _ => None
  }
}

///|
fn source_kind_from_label(label : String) -> WorkbenchRuntimeSourceKind? {
  match label {
    "simulation" => Some(Simulation)
    "replay" => Some(Replay)
    "external-runner" => Some(ExternalRunner)
    "live-runtime" => Some(LiveRuntime)
    _ => None
  }
}

///|
fn source_status_from_label(label : String) -> WorkbenchRuntimeSourceStatus? {
  match label {
    "connected" => Some(Connected)
    "disconnected" => Some(Disconnected)
    "failed" => Some(SourceFailed)
    _ => None
  }
}

///|
fn project_task(
  project : @project.IsoProject,
  task_id : String,
) -> @project.TaskConfig? {
  for task in project.tasks {
    if task.id == task_id {
      return Some(task)
    }
  }
  None
}

///|
fn current_task(
  snapshot : WorkbenchRuntimeSnapshot,
  task_id : String,
) -> WorkbenchRuntimeTaskObservation? {
  for task in snapshot.tasks {
    if task.task_id == task_id {
      return Some(task)
    }
  }
  None
}

///|
fn task_input(
  inputs : ArrayView[WorkbenchRuntimeTaskInput],
  task_id : String,
) -> WorkbenchRuntimeTaskInput? {
  for input in inputs {
    if input.task_id == task_id {
      return Some(input)
    }
  }
  None
}

///|
fn count_task_status(
  tasks : ArrayView[WorkbenchRuntimeTaskObservation],
  status : String,
) -> Int {
  tasks.filter(fn(task) { task.status == status }).length()
}

///|
fn count_diagnostic_severity(
  events : ArrayView[WorkbenchRuntimeDiagnosticEvent],
  severity : String,
) -> Int {
  events.filter(fn(event) { event.severity == severity }).length()
}

///|
fn count_artifact_status(
  artifacts : ArrayView[WorkbenchRuntimeArtifactFact],
  status : String,
) -> Int {
  artifacts.filter(fn(artifact) { artifact.status == status }).length()
}

///|
fn valid_atom(text : String, max_length : Int) -> Bool {
  text.trim().length() > 0 &&
  text.length() <= max_length &&
  !text.contains("\n") &&
  !text.contains("\r")
}

///|
fn valid_text(text : String, max_length : Int) -> Bool {
  text.trim().length() > 0 && text.length() <= max_length
}

///|
fn valid_decimal_ns(text : String) -> Bool {
  if text.length() == 0 || text.length() > 24 {
    return false
  }
  for ch in @utf8.encode(text) {
    if ch < b'0' || ch > b'9' {
      return false
    }
  }
  true
}

///|
fn valid_optional_decimal_ns(text : String?) -> Bool {
  match text {
    Some(value) => valid_decimal_ns(value)
    None => true
  }
}

///|
fn valid_sha256(text : String) -> Bool {
  if text.length() != 64 {
    return false
  }
  for ch in @utf8.encode(text) {
    let digit = ch >= b'0' && ch <= b'9'
    let lower = ch >= b'a' && ch <= b'f'
    let upper = ch >= b'A' && ch <= b'F'
    if !digit && !lower && !upper {
      return false
    }
  }
  true
}

///|
fn valid_artifact_kind(kind : String) -> Bool {
  kind == "trace" ||
  kind == "run-report" ||
  kind == "recording" ||
  kind == "pcap" ||
  kind == "tshark" ||
  kind == "device" ||
  kind == "other"
}

///|
fn valid_artifact_status(status : String) -> Bool {
  status == "reported" || status == "missing" || status == "blocked"
}

///|
fn optional_int64_text(value : Int64?) -> String? {
  match value {
    Some(value) => Some(value.to_string())
    None => None
  }
}

///|
fn copy_snapshot(
  snapshot : WorkbenchRuntimeSnapshot,
) -> WorkbenchRuntimeSnapshot {
  {
    schema: snapshot.schema,
    status: snapshot.status,
    project_id: snapshot.project_id,
    source_id: snapshot.source_id,
    source_kind: snapshot.source_kind,
    source_session_id: snapshot.source_session_id,
    source_status: snapshot.source_status,
    sequence: snapshot.sequence,
    observed_at_ns: snapshot.observed_at_ns,
    task_count: snapshot.task_count,
    running_count: snapshot.running_count,
    stopped_count: snapshot.stopped_count,
    failed_count: snapshot.failed_count,
    not_observed_count: snapshot.not_observed_count,
    diagnostic_count: snapshot.diagnostic_count,
    artifact_count: snapshot.artifact_count,
    runner_reported: snapshot.runner_reported,
    runtime_observation_verified: snapshot.runtime_observation_verified,
    live_evidence_claim: snapshot.live_evidence_claim,
    tasks: snapshot.tasks.copy(),
  }
}

///|
fn copy_diagnostics(
  resource : WorkbenchRuntimeDiagnosticsResource,
) -> WorkbenchRuntimeDiagnosticsResource {
  {
    schema: resource.schema,
    status: resource.status,
    project_id: resource.project_id,
    source_id: resource.source_id,
    source_session_id: resource.source_session_id,
    source_status: resource.source_status,
    sequence: resource.sequence,
    bounded_capacity: resource.bounded_capacity,
    event_count: resource.event_count,
    info_count: resource.info_count,
    warning_count: resource.warning_count,
    error_count: resource.error_count,
    runner_reported: resource.runner_reported,
    runtime_observation_verified: resource.runtime_observation_verified,
    live_evidence_claim: resource.live_evidence_claim,
    events: resource.events.copy(),
  }
}

///|
fn copy_evidence(
  resource : WorkbenchRuntimeEvidenceResource,
) -> WorkbenchRuntimeEvidenceResource {
  {
    schema: resource.schema,
    status: resource.status,
    project_id: resource.project_id,
    source_id: resource.source_id,
    source_session_id: resource.source_session_id,
    sequence: resource.sequence,
    bounded_capacity: resource.bounded_capacity,
    artifact_count: resource.artifact_count,
    reported_count: resource.reported_count,
    missing_count: resource.missing_count,
    blocked_count: resource.blocked_count,
    verified_count: resource.verified_count,
    runner_reported: resource.runner_reported,
    runtime_observation_verified: resource.runtime_observation_verified,
    live_evidence_claim: resource.live_evidence_claim,
    artifacts: resource.artifacts.copy(),
  }
}
