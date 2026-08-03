///|
/// Closed typed contract shared by the headless server and the JS client.

///|
pub(all) suberror WorkbenchApiError {
  InvalidJson(String)
  NonCanonicalJson
  InvalidBoundary(String)
} derive(Eq, Debug)

///|
pub(all) enum ProjectActivationState {
  ProjectActivated
  ProjectRunnable
  ProjectRejected
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ProjectAssignmentView {
  deployment_id : String
  task_binding_id : String
  protocol_role_binding_id : String
  provider_id : String
  runner_id : String
  backend_id : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ProjectReadModel {
  schema : String
  project_id : String
  project_name : String
  revision : Int64
  document_digest : String
  inspection_digest : String
  activated_digest : String
  runnable_digest : String?
  preset_id : String
  plan_digest : String
  composition_digest : String
  activation_state : ProjectActivationState
  assignments : Array[ProjectAssignmentView]
  rejection_messages : Array[String]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) enum RunSessionState {
  RunIdle
  RunActive
  RunCompleted
  RunCancelled
  RunFailed
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct RunStreamEvent {
  sequence : Int64
  kind : String
  provider_id : String?
  detail : String
  terminal : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct RunReadModel {
  schema : String
  state : RunSessionState
  session_id : String?
  runnable_digest : String?
  composition_digest : String
  assignment_count : Int
  completed_assignment_count : Int
  next_cursor : Int64
  retained_from : Int64
  dropped_before_cursor : Int
  events : Array[RunStreamEvent]
  terminal_artifact_digest : String?
  failure : String?
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ProviderContributionView {
  provider_id : String
  manifest_id : String
  manifest_revision : Int
  manifest_digest : String
  provider_bundle_digest : String
  runner_id : String
  deployment_id : String
  task_binding_id : String
  protocol_role_binding_id : String
  project_backend_id : String
  lockwire_backend_id : String
  run_configuration_digest : String
  runnable_digest : String
  plan_digest : String
  poll_count : Int
  trace_digest : String
  trace_event_count : Int
  trace_terminal : String
  trace_loss_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ConformanceVerdictView {
  provider_id : String
  protocol_id : String
  status : String
  passes : Bool
  trace_digest : String
  evidence_count : Int
  violation_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct TimelineItem {
  provider_id : String
  trace_digest : String
  event_id : Int64
  at_ns : Int64
  kind : String
  direction : String
  detail : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct TimelineProjection {
  event_count : Int
  items : Array[TimelineItem]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ReportProjection {
  summary : String
  provider_count : Int
  passing_conformance_count : Int
  failing_conformance_count : Int
  trace_event_count : Int
  loss_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct AssuranceAssessmentView {
  assessment_digest : String
  status : String
  subject_digest : String
  operation : String
  environment : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct VerificationClaimView {
  claim_digest : String
  subject_digest : String
  operation : String
  environment : String
  verifier_id : String
  policy_id : String
  policy_revision : Int
  expires_at_ns : Int64
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct AssuranceGrantView {
  grant_digest : String
  policy_digest : String
  runnable_digest : String
  operation : String
  environment : String
  expires_at_ns : Int64
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct RunPermitView {
  permit_digest : String
  purpose : String
  effects : Array[String]
  expires_at_ns : Int64
  consumed : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct AssuranceProjection {
  assessments : Array[AssuranceAssessmentView]
  claims : Array[VerificationClaimView]
  grants : Array[AssuranceGrantView]
  permit : RunPermitView?
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ArtifactReadModel {
  schema : String
  available : Bool
  artifact_digest : String?
  session_id : String?
  runnable_digest : String?
  composition_digest : String
  terminal_kind : String?
  complete : Bool
  provider_contributions : Array[ProviderContributionView]
  conformance_verdicts : Array[ConformanceVerdictView]
  report : ReportProjection?
  timeline : TimelineProjection?
  assurance : AssuranceProjection?
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct HostProviderView {
  provider_id : String
  runner_ids : Array[String]
  selected_by_project : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct HostReadModel {
  schema : String
  service : String
  composition_generation : Int64
  composition_digest : String
  provider_catalog_digest : String
  provider_count : Int
  backend_count : Int
  providers : Array[HostProviderView]
  listener_bound : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct VerificationStageView {
  stage : String
  disposition : String
  detail : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct VerificationAssessmentView {
  assessment_digest : String
  status : String
  subject_digest : String
  operation : String
  environment : String
  verifier_id : String
  policy_id : String
  policy_revision : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct VerificationEvidenceArtifactView {
  owner : String
  schema_id : String
  digest : String
  octets : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct VerificationInterfaceEvidenceView {
  evidence_digest : String
  target_identity : String
  interface_name : String
  interface_guid : String
  interface_index : Int
  current_mac : String
  permanent_mac : String
  link_up : Bool
  transmit_speed_bps : Int64
  receive_speed_bps : Int64
  reobserved_at_ns : Int64
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct VerificationCaptureEvidenceView {
  capture_digest : String
  trace_digest : String
  mapping_digest : String
  packet_count : Int
  trace_event_count : Int
  mapped_io_event_count : Int
  zero_loss : Bool
  all_packets_consumed : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct VerificationGrantView {
  grant_digest : String
  policy_digest : String
  runnable_digest : String
  operation : String
  environment : String
  claim_digests : Array[String]
  issued_at_ns : Int64
  expires_at_ns : Int64
} derive(Eq, Debug, ToJson, FromJson)

///|
/// Read-only projection of one VerificationRun. The fields intentionally keep
/// authorization, run terminal, atomic assessments and claims separate; there is no
/// global verified flag or execution override.
pub(all) struct VerificationRunReadModel {
  schema : String
  available : Bool
  session_id : String?
  authorization_status : String
  permit_digest : String?
  runnable_digest : String?
  operation_id : String?
  target_identity : String?
  terminal : String?
  failure_stage : String?
  failure_detail : String?
  bundle_digest : String?
  assessments : Array[VerificationAssessmentView]
  claims : Array[VerificationClaimView]
  evidence_artifacts : Array[VerificationEvidenceArtifactView]
  interface_evidence : VerificationInterfaceEvidenceView?
  capture_evidence : VerificationCaptureEvidenceView?
  related_grants : Array[VerificationGrantView]
  stages : Array[VerificationStageView]
} derive(Eq, Debug, ToJson, FromJson)

///|
/// Read-only projection of a completed production admission. It carries no
/// request, override or execution surface.
pub(all) struct ProductionAdmissionReadModel {
  schema : String
  available : Bool
  status : String
  receipt_digest : String?
  provider_operation_id : String?
  backend_id : String?
  resolved_backend_binding_digest : String?
  run_configuration_digest : String?
  target_identity : String?
  permit_nonce : String?
  admitted_at_ns : Int64?
  grant_claim_digests : Array[String]
  grant : AssuranceGrantView?
  permit : RunPermitView?
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct StartRunRequest {
  schema : String
  session_id : String
  expected_activated_digest : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct PollRunRequest {
  schema : String
  session_id : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct CancelRunRequest {
  schema : String
  session_id : String
  reason : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct ReplaceProjectRequest {
  schema : String
  expected_revision : Int64
  preset_id : String
  canonical_project_document : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchErrorResponse {
  schema : String
  code : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn ProjectReadModel::passes_boundary(self : ProjectReadModel) -> Bool {
  self.schema == "isochronon.workbench.project.v1" &&
  !self.project_id.is_empty() &&
  !self.project_name.is_empty() &&
  self.revision > 0L &&
  valid_digest(self.document_digest) &&
  valid_digest(self.inspection_digest) &&
  valid_digest(self.activated_digest) &&
  valid_digest(self.plan_digest) &&
  valid_digest(self.composition_digest) &&
  self.assignments.all(assignment => {
    !assignment.deployment_id.is_empty() &&
    !assignment.task_binding_id.is_empty() &&
    !assignment.protocol_role_binding_id.is_empty() &&
    !assignment.provider_id.is_empty() &&
    !assignment.runner_id.is_empty() &&
    !assignment.backend_id.is_empty()
  }) &&
  project_assignments_are_unique(self.assignments) &&
  (match self.activation_state {
    ProjectRunnable =>
      self.runnable_digest.map(valid_digest).unwrap_or(false) &&
      self.rejection_messages.length() == 0
    ProjectActivated =>
      self.runnable_digest is None && self.rejection_messages.length() == 0
    ProjectRejected =>
      self.runnable_digest is None && self.rejection_messages.length() > 0
  })
}

///|
fn project_assignments_are_unique(
  assignments : Array[ProjectAssignmentView],
) -> Bool {
  for index, assignment in assignments {
    for other_index in (index + 1)..<assignments.length() {
      let other = assignments[other_index]
      if assignment.deployment_id == other.deployment_id &&
        assignment.task_binding_id == other.task_binding_id &&
        assignment.protocol_role_binding_id == other.protocol_role_binding_id &&
        assignment.backend_id == other.backend_id {
        return false
      }
    }
  }
  true
}

///|
pub fn RunReadModel::passes_boundary(self : RunReadModel) -> Bool {
  if self.schema != "isochronon.workbench.run.v1" ||
    !valid_digest(self.composition_digest) ||
    self.assignment_count < 0 ||
    self.completed_assignment_count < 0 ||
    self.completed_assignment_count > self.assignment_count ||
    self.next_cursor < 1L ||
    self.retained_from < 1L ||
    self.retained_from > self.next_cursor ||
    self.dropped_before_cursor < 0 ||
    !strict_stream_events(self.events, self.retained_from, self.next_cursor) {
    return false
  }
  match self.state {
    RunIdle =>
      self.session_id is None &&
      self.runnable_digest is None &&
      self.assignment_count == 0 &&
      self.completed_assignment_count == 0 &&
      self.events.is_empty() &&
      self.next_cursor == 1L &&
      self.retained_from == 1L &&
      self.dropped_before_cursor == 0 &&
      self.terminal_artifact_digest is None &&
      self.failure is None
    RunActive =>
      self.session_id is Some(session_id) &&
      !session_id.is_empty() &&
      self.runnable_digest.map(valid_digest).unwrap_or(false) &&
      self.assignment_count > 0 &&
      !self.events.any(event => event.terminal) &&
      self.terminal_artifact_digest is None &&
      self.failure is None
    RunCompleted =>
      run_terminal_identity(self) &&
      self.completed_assignment_count == self.assignment_count &&
      terminal_stream_matches(self.events, "session-completed") &&
      self.failure is None
    RunCancelled =>
      run_terminal_identity(self) &&
      terminal_stream_matches(self.events, "session-cancelled") &&
      self.failure is Some(message) &&
      !message.is_empty()
    RunFailed =>
      run_terminal_identity(self) &&
      terminal_stream_matches(self.events, "session-failed") &&
      self.failure is Some(message) &&
      !message.is_empty()
  }
}

///|
fn terminal_stream_matches(
  events : Array[RunStreamEvent],
  expected_kind : String,
) -> Bool {
  match events.filter(event => event.terminal) {
    [] => true
    [event] => event.kind == expected_kind && event.provider_id is None
    _ => false
  }
}

///|
fn run_terminal_identity(value : RunReadModel) -> Bool {
  value.session_id is Some(session_id) &&
  !session_id.is_empty() &&
  value.runnable_digest.map(valid_digest).unwrap_or(false) &&
  value.assignment_count > 0 &&
  value.terminal_artifact_digest.map(valid_digest).unwrap_or(false)
}

///|
fn strict_stream_events(
  events : Array[RunStreamEvent],
  retained_from : Int64,
  next_cursor : Int64,
) -> Bool {
  let mut previous = 0L
  let mut terminal_seen = false
  for index, event in events {
    if !event.passes_boundary() ||
      event.sequence < retained_from ||
      event.sequence >= next_cursor ||
      (previous > 0L && event.sequence <= previous) ||
      terminal_seen ||
      (event.terminal && index != events.length() - 1) {
      return false
    }
    terminal_seen = event.terminal
    previous = event.sequence
  }
  true
}

///|
pub fn RunStreamEvent::passes_boundary(self : RunStreamEvent) -> Bool {
  self.sequence > 0L && !self.kind.is_empty() && !self.detail.is_empty()
}

///|
pub fn ArtifactReadModel::passes_boundary(self : ArtifactReadModel) -> Bool {
  if self.schema != "isochronon.workbench.artifact.v2" ||
    !valid_digest(self.composition_digest) {
    return false
  }
  if !self.available {
    return self.artifact_digest is None &&
      self.session_id is None &&
      self.runnable_digest is None &&
      self.terminal_kind is None &&
      !self.complete &&
      self.provider_contributions.length() == 0 &&
      self.conformance_verdicts.length() == 0 &&
      self.report is None &&
      self.timeline is None &&
      self.assurance is None
  }
  guard self.runnable_digest is Some(runnable_digest) else { return false }
  guard self.session_id is Some(session_id) else { return false }
  guard self.terminal_kind is Some(terminal_kind) else { return false }
  guard self.report is Some(report) else { return false }
  guard self.timeline is Some(timeline) else { return false }
  guard self.assurance is Some(assurance) else { return false }
  if !self.artifact_digest.map(valid_digest).unwrap_or(false) ||
    !valid_digest(runnable_digest) ||
    session_id.is_empty() ||
    (
      (terminal_kind == "completed" && !self.complete) ||
      (
        (terminal_kind == "cancelled" || terminal_kind == "failed") &&
        self.complete
      )
    ) ||
    (
      terminal_kind != "completed" &&
      terminal_kind != "cancelled" &&
      terminal_kind != "failed"
    ) ||
    self.provider_contributions.length() == 0 ||
    !self.provider_contributions.all(item => {
      !item.deployment_id.is_empty() &&
      !item.task_binding_id.is_empty() &&
      !item.protocol_role_binding_id.is_empty() &&
      item.manifest_revision > 0 &&
      valid_digest(item.manifest_digest) &&
      valid_digest(item.provider_bundle_digest) &&
      valid_digest(item.run_configuration_digest) &&
      item.runnable_digest == runnable_digest &&
      valid_digest(item.plan_digest) &&
      item.poll_count >= 0 &&
      valid_digest(item.trace_digest) &&
      item.trace_event_count >= 0 &&
      item.trace_loss_count >= 0 &&
      (
        (terminal_kind == "completed" && item.trace_terminal == "committed") ||
        (
          terminal_kind != "completed" &&
          (
            item.trace_terminal == "aborted" ||
            item.trace_terminal == "incomplete"
          )
        )
      ) &&
      !item.live_identity_invalid()
    }) ||
    self.conformance_verdicts.length() != self.provider_contributions.length() {
    return false
  }
  for index, verdict in self.conformance_verdicts {
    let contribution = self.provider_contributions[index]
    if verdict.provider_id != contribution.provider_id ||
      verdict.trace_digest != contribution.trace_digest ||
      !valid_digest(verdict.trace_digest) ||
      verdict.protocol_id.is_empty() ||
      (
        verdict.status != "pass" &&
        verdict.status != "fail" &&
        verdict.status != "incomplete"
      ) ||
      verdict.evidence_count < 0 ||
      verdict.violation_count < 0 ||
      (verdict.status == "pass") != verdict.passes ||
      (verdict.status == "pass" && verdict.violation_count != 0) ||
      (verdict.status == "fail" && verdict.violation_count == 0) ||
      (
        contribution.trace_terminal == "committed" &&
        verdict.status != "pass" &&
        verdict.status != "fail"
      ) ||
      (contribution.trace_terminal == "aborted" && verdict.status != "fail") ||
      (
        contribution.trace_terminal == "incomplete" &&
        verdict.status != "incomplete"
      ) ||
      (contribution.trace_loss_count > 0 && verdict.status == "pass") {
      return false
    }
  }
  for index, contribution in self.provider_contributions {
    for other_index in (index + 1)..<self.provider_contributions.length() {
      let other = self.provider_contributions[other_index]
      if contribution.deployment_id == other.deployment_id &&
        contribution.task_binding_id == other.task_binding_id &&
        contribution.protocol_role_binding_id == other.protocol_role_binding_id &&
        contribution.project_backend_id == other.project_backend_id {
        return false
      }
      if contribution.provider_id == other.provider_id &&
        contribution.trace_digest == other.trace_digest {
        return false
      }
    }
  }
  let mut trace_event_count = 0
  let mut loss_count = 0
  for contribution in self.provider_contributions {
    trace_event_count += contribution.trace_event_count
    loss_count += contribution.trace_loss_count
    if timeline.items
      .filter(item => {
        item.provider_id == contribution.provider_id &&
        item.trace_digest == contribution.trace_digest
      })
      .length() !=
      contribution.trace_event_count {
      return false
    }
  }
  if report.provider_count != self.provider_contributions.length() ||
    report.summary.is_empty() ||
    report.provider_count < 0 ||
    report.passing_conformance_count < 0 ||
    report.failing_conformance_count < 0 ||
    report.trace_event_count < 0 ||
    report.loss_count < 0 ||
    report.passing_conformance_count !=
    self.conformance_verdicts.filter(item => item.passes).length() ||
    report.failing_conformance_count !=
    self.conformance_verdicts.filter(item => !item.passes).length() ||
    report.passing_conformance_count + report.failing_conformance_count !=
    self.conformance_verdicts.length() ||
    report.trace_event_count != trace_event_count ||
    report.loss_count != loss_count ||
    timeline.event_count != timeline.items.length() ||
    timeline.event_count != trace_event_count ||
    !assurance.passes_boundary(runnable_digest) {
    return false
  }
  for index, item in timeline.items {
    if item.event_id <= 0L ||
      item.at_ns < 0L ||
      item.kind.is_empty() ||
      item.direction.is_empty() ||
      item.detail.is_empty() ||
      !valid_digest(item.trace_digest) ||
      !self.provider_contributions.any(contribution => {
        item.provider_id == contribution.provider_id &&
        item.trace_digest == contribution.trace_digest
      }) {
      return false
    }
    for other_index in (index + 1)..<timeline.items.length() {
      let other = timeline.items[other_index]
      if item.trace_digest == other.trace_digest &&
        item.event_id == other.event_id {
        return false
      }
    }
  }
  true
}

///|
fn AssuranceProjection::passes_boundary(
  self : AssuranceProjection,
  runnable_digest : String,
) -> Bool {
  self.assessments.all(item => {
    valid_digest(item.assessment_digest) &&
    valid_digest(item.subject_digest) &&
    !item.operation.is_empty() &&
    !item.environment.is_empty() &&
    (
      item.status == "passed" ||
      item.status == "failed" ||
      item.status == "incomplete" ||
      item.status == "untrusted"
    )
  }) &&
  self.claims.all(item => {
    valid_digest(item.claim_digest) &&
    valid_digest(item.subject_digest) &&
    !item.operation.is_empty() &&
    !item.environment.is_empty() &&
    !item.verifier_id.is_empty() &&
    !item.policy_id.is_empty() &&
    item.policy_revision > 0 &&
    item.expires_at_ns > 0L
  }) &&
  self.grants.all(item => {
    valid_digest(item.grant_digest) &&
    valid_digest(item.policy_digest) &&
    item.runnable_digest == runnable_digest &&
    !item.operation.is_empty() &&
    !item.environment.is_empty() &&
    item.expires_at_ns > 0L
  }) &&
  self.permit
  .map(permit => {
    valid_digest(permit.permit_digest) &&
    (permit.purpose == "verification-run" || permit.purpose == "production-run") &&
    permit.expires_at_ns > 0L &&
    valid_permit_effects(permit.effects)
  })
  .unwrap_or(true)
}

///|
fn ProviderContributionView::live_identity_invalid(
  self : ProviderContributionView,
) -> Bool {
  self.provider_id.is_empty() ||
  self.manifest_id.is_empty() ||
  self.runner_id.is_empty() ||
  self.project_backend_id.is_empty() ||
  self.lockwire_backend_id.is_empty()
}

///|
pub fn HostReadModel::passes_boundary(self : HostReadModel) -> Bool {
  self.schema == "isochronon.workbench.host.v2" &&
  self.service == "workbench-server" &&
  self.composition_generation > 0L &&
  valid_digest(self.composition_digest) &&
  valid_digest(self.provider_catalog_digest) &&
  self.provider_count == self.providers.length() &&
  self.provider_count > 0 &&
  self.providers.all(provider => {
    !provider.provider_id.is_empty() &&
    provider.runner_ids.all(runner_id => !runner_id.is_empty()) &&
    provider.runner_ids.length() ==
    provider.runner_ids.copy().deduplicate().length()
  }) &&
  self.providers
  .map(provider => provider.provider_id)
  .copy()
  .deduplicate()
  .length() ==
  self.providers.length() &&
  self.backend_count > 0
}

///|
pub fn VerificationRunReadModel::passes_boundary(
  self : VerificationRunReadModel,
) -> Bool {
  if self.schema != "isochronon.workbench.verification-run.v3" {
    return false
  }
  if !self.available {
    return self.session_id is None &&
      self.authorization_status == "not-observed" &&
      self.permit_digest is None &&
      self.runnable_digest is None &&
      self.operation_id is None &&
      self.target_identity is None &&
      self.terminal is None &&
      self.failure_stage is None &&
      self.failure_detail is None &&
      self.bundle_digest is None &&
      self.assessments.is_empty() &&
      self.claims.is_empty() &&
      self.evidence_artifacts.is_empty() &&
      self.interface_evidence is None &&
      self.capture_evidence is None &&
      self.related_grants.is_empty() &&
      self.stages.is_empty()
  }
  guard self.session_id is Some(session_id) else { return false }
  guard self.permit_digest is Some(permit_digest) else { return false }
  if !valid_verification_text(session_id, 256) || !valid_digest(permit_digest) {
    return false
  }
  if self.authorization_status == "rejected" {
    return self.runnable_digest is None &&
      self.operation_id is None &&
      self.target_identity is None &&
      self.terminal is None &&
      self.failure_stage is None &&
      self.failure_detail is None &&
      self.bundle_digest is None &&
      self.assessments.is_empty() &&
      self.claims.is_empty() &&
      self.evidence_artifacts.is_empty() &&
      self.interface_evidence is None &&
      self.capture_evidence is None &&
      self.related_grants.is_empty() &&
      self.stages.is_empty()
  }
  if self.authorization_status != "accepted" ||
    !self.runnable_digest.map(valid_digest).unwrap_or(false) ||
    !self.bundle_digest.map(valid_digest).unwrap_or(false) ||
    !self.operation_id
    .map(value => valid_verification_text(value, 256))
    .unwrap_or(false) ||
    !self.target_identity
    .map(value => valid_verification_text(value, 256))
    .unwrap_or(false) ||
    !self.terminal
    .map(value => value == "completed" || value == "incomplete")
    .unwrap_or(false) ||
    self.assessments.is_empty() ||
    self.assessments.length() > 16 ||
    !self.assessments.all(item => {
      valid_digest(item.assessment_digest) &&
      valid_digest(item.subject_digest) &&
      valid_verification_text(item.operation, 256) &&
      valid_verification_text(item.environment, 256) &&
      valid_verification_text(item.verifier_id, 256) &&
      valid_verification_text(item.policy_id, 256) &&
      item.policy_revision > 0 &&
      (
        item.status == "passed" ||
        item.status == "failed" ||
        item.status == "incomplete" ||
        item.status == "untrusted"
      )
    }) ||
    !self.claims.all(item => {
      valid_digest(item.claim_digest) &&
      valid_digest(item.subject_digest) &&
      valid_verification_text(item.operation, 256) &&
      valid_verification_text(item.environment, 256) &&
      valid_verification_text(item.verifier_id, 256) &&
      valid_verification_text(item.policy_id, 256) &&
      item.policy_revision > 0 &&
      item.expires_at_ns > 0L
    }) ||
    self.evidence_artifacts.length() > 64 ||
    !self.evidence_artifacts.all(item => {
      !item.owner.is_empty() &&
      item.owner.length() <= 256 &&
      !item.schema_id.is_empty() &&
      item.schema_id.length() <= 256 &&
      valid_digest(item.digest) &&
      item.octets > 0 &&
      item.octets <= 16 * 1024 * 1024
    }) ||
    self.related_grants.length() > 32 ||
    !self.related_grants.all(grant => {
      valid_verification_grant_view(grant, self.runnable_digest.unwrap()) &&
      grant.claim_digests.all(digest => {
        self.claims.any(claim => claim.claim_digest == digest)
      })
    }) {
    return false
  }
  let mut previous_assessment_scope = ""
  for index, assessment in self.assessments {
    let assessment_scope = verification_view_scope_key(
      assessment.subject_digest,
      assessment.operation,
      assessment.environment,
    )
    if !previous_assessment_scope.is_empty() &&
      verification_view_text_compare(
        previous_assessment_scope, assessment_scope,
      ) >=
      0 {
      return false
    }
    previous_assessment_scope = assessment_scope
    if self.terminal == Some("incomplete") && assessment.status == "passed" {
      return false
    }
    for other_index in (index + 1)..<self.assessments.length() {
      let other = self.assessments[other_index]
      if assessment.assessment_digest == other.assessment_digest ||
        (
          assessment.subject_digest == other.subject_digest &&
          assessment.operation == other.operation &&
          assessment.environment == other.environment
        ) {
        return false
      }
    }
  }
  let mut previous_claim_scope = ""
  for index, claim in self.claims {
    let claim_scope = verification_view_scope_key(
      claim.subject_digest,
      claim.operation,
      claim.environment,
    )
    if !previous_claim_scope.is_empty() &&
      verification_view_text_compare(previous_claim_scope, claim_scope) >= 0 {
      return false
    }
    previous_claim_scope = claim_scope
    if !self.assessments.any(assessment => {
        assessment.status == "passed" &&
        assessment.subject_digest == claim.subject_digest &&
        assessment.operation == claim.operation &&
        assessment.environment == claim.environment &&
        assessment.verifier_id == claim.verifier_id &&
        assessment.policy_id == claim.policy_id &&
        assessment.policy_revision == claim.policy_revision
      }) {
      return false
    }
    for other_index in (index + 1)..<self.claims.length() {
      let other = self.claims[other_index]
      if claim.claim_digest == other.claim_digest ||
        (
          claim.subject_digest == other.subject_digest &&
          claim.operation == other.operation &&
          claim.environment == other.environment
        ) {
        return false
      }
    }
  }
  if self.claims.length() > self.assessments.length() {
    return false
  }
  let mut previous_evidence_key = ""
  for index, artifact in self.evidence_artifacts {
    let key = artifact.owner + "|" + artifact.schema_id + "|" + artifact.digest
    if !previous_evidence_key.is_empty() &&
      verification_view_text_compare(previous_evidence_key, key) >= 0 {
      return false
    }
    previous_evidence_key = key
    for other_index in (index + 1)..<self.evidence_artifacts.length() {
      if artifact.digest == self.evidence_artifacts[other_index].digest {
        return false
      }
    }
  }
  let mut previous_grant_digest = ""
  for grant in self.related_grants {
    if !previous_grant_digest.is_empty() &&
      previous_grant_digest >= grant.grant_digest {
      return false
    }
    previous_grant_digest = grant.grant_digest
  }
  match self.interface_evidence {
    Some(value) =>
      if !valid_digest(value.evidence_digest) ||
        value.target_identity != self.target_identity.unwrap() ||
        !valid_verification_text(value.interface_name, 1024) ||
        !valid_verification_text(value.interface_guid, 128) ||
        value.interface_index <= 0 ||
        !valid_mac(value.current_mac) ||
        !valid_mac(value.permanent_mac) ||
        value.transmit_speed_bps < 0L ||
        value.receive_speed_bps < 0L ||
        value.reobserved_at_ns <= 0L ||
        (
          value.link_up &&
          (value.transmit_speed_bps == 0L || value.receive_speed_bps == 0L)
        ) ||
        !self.evidence_artifacts.any(item => {
          item.digest == value.evidence_digest
        }) {
        return false
      }
    None => ()
  }
  match self.capture_evidence {
    Some(value) =>
      if !valid_digest(value.capture_digest) ||
        !valid_digest(value.trace_digest) ||
        !valid_digest(value.mapping_digest) ||
        value.packet_count <= 0 ||
        value.trace_event_count <= 0 ||
        value.mapped_io_event_count <= 0 ||
        value.mapped_io_event_count > value.trace_event_count ||
        !self.evidence_artifacts.any(item => item.digest == value.capture_digest) ||
        !self.evidence_artifacts.any(item => item.digest == value.trace_digest) ||
        (
          !self.claims.is_empty() &&
          (!value.zero_loss || !value.all_packets_consumed)
        ) {
        return false
      }
    None => ()
  }
  let allowed_stages = [
    "admission", "capture-start", "environment-sample", "capture-ready", "backend-open",
    "provider-operation", "backend-terminal", "capture-finalize", "bundle-commit",
  ]
  if self.terminal == Some("completed") {
    if self.failure_stage is Some(_) || self.failure_detail is Some(_) {
      return false
    }
  } else if !self.failure_stage
    .map(value => allowed_stages.contains(value))
    .unwrap_or(false) ||
    !self.failure_detail
    .map(value => valid_verification_text(value, 1024))
    .unwrap_or(false) {
    return false
  }
  let allowed_dispositions = [
    "completed", "failed-after-permit", "rejected-before-permit", "skipped",
  ]
  let mut previous = -1
  for stage in self.stages {
    let index = allowed_stages.search(stage.stage)
    if index is None ||
      index.unwrap() <= previous ||
      !allowed_dispositions.contains(stage.disposition) ||
      !valid_verification_text(stage.detail, 1024) {
      return false
    }
    previous = index.unwrap()
  }
  if self.terminal == Some("completed") {
    if self.stages.length() != 8 {
      return false
    }
    for index, stage in self.stages {
      if stage.stage != allowed_stages[index] ||
        stage.disposition != "completed" {
        return false
      }
    }
  }
  true
}

///|
pub fn ProductionAdmissionReadModel::passes_boundary(
  self : ProductionAdmissionReadModel,
) -> Bool {
  if self.schema != "isochronon.workbench.production-admission.v1" {
    return false
  }
  if !self.available {
    return self.status == "not-observed" &&
      self.receipt_digest is None &&
      self.provider_operation_id is None &&
      self.backend_id is None &&
      self.resolved_backend_binding_digest is None &&
      self.run_configuration_digest is None &&
      self.target_identity is None &&
      self.permit_nonce is None &&
      self.admitted_at_ns is None &&
      self.grant_claim_digests.is_empty() &&
      self.grant is None &&
      self.permit is None
  }
  if self.status != "admitted" ||
    !self.receipt_digest.map(valid_digest).unwrap_or(false) ||
    !self.provider_operation_id.map(value => !value.is_empty()).unwrap_or(false) ||
    !self.backend_id.map(value => !value.is_empty()).unwrap_or(false) ||
    !self.resolved_backend_binding_digest.map(valid_digest).unwrap_or(false) ||
    !self.run_configuration_digest.map(valid_digest).unwrap_or(false) ||
    !self.target_identity.map(value => !value.is_empty()).unwrap_or(false) ||
    !self.permit_nonce.map(value => !value.is_empty()).unwrap_or(false) ||
    !self.admitted_at_ns.map(value => value >= 0L).unwrap_or(false) ||
    self.grant_claim_digests.is_empty() ||
    self.grant_claim_digests.length() > 32 ||
    !self.grant_claim_digests.all(valid_digest) ||
    self.grant_claim_digests.copy().deduplicate().length() !=
    self.grant_claim_digests.length() {
    return false
  }
  for index in 1..<self.grant_claim_digests.length() {
    if self.grant_claim_digests[index - 1] >= self.grant_claim_digests[index] {
      return false
    }
  }
  guard (self.grant, self.permit) is (Some(grant), Some(permit)) else {
    return false
  }
  valid_digest(grant.grant_digest) &&
  valid_digest(grant.policy_digest) &&
  valid_digest(grant.runnable_digest) &&
  !grant.operation.is_empty() &&
  !grant.environment.is_empty() &&
  grant.expires_at_ns > self.admitted_at_ns.unwrap() &&
  valid_digest(permit.permit_digest) &&
  permit.purpose == "production-run" &&
  permit.consumed &&
  permit.expires_at_ns > self.admitted_at_ns.unwrap() &&
  valid_permit_effects(permit.effects)
}

///|
fn verification_view_scope_key(
  subject : String,
  operation : String,
  environment : String,
) -> String {
  subject + "|" + operation + "|" + environment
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
    let left_value = left_bytes[index].to_int()
    let right_value = right_bytes[index].to_int()
    if left_value < right_value {
      return -1
    }
    if left_value > right_value {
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
fn[T : Eq] Array::deduplicate(self : Array[T]) -> Array[T] {
  let result : Array[T] = []
  for value in self {
    if !result.contains(value) {
      result.push(value)
    }
  }
  result
}

///|
pub fn StartRunRequest::passes_boundary(self : StartRunRequest) -> Bool {
  self.schema == "isochronon.workbench.start-run.v1" &&
  !self.session_id.is_empty() &&
  valid_digest(self.expected_activated_digest)
}

///|
pub fn PollRunRequest::passes_boundary(self : PollRunRequest) -> Bool {
  self.schema == "isochronon.workbench.poll-run.v1" &&
  !self.session_id.is_empty()
}

///|
pub fn CancelRunRequest::passes_boundary(self : CancelRunRequest) -> Bool {
  self.schema == "isochronon.workbench.cancel-run.v1" &&
  !self.session_id.is_empty() &&
  !self.reason.is_empty()
}

///|
pub fn ReplaceProjectRequest::passes_boundary(
  self : ReplaceProjectRequest,
) -> Bool {
  self.schema == "isochronon.workbench.replace-project.v1" &&
  self.expected_revision > 0L &&
  !self.preset_id.is_empty() &&
  !self.canonical_project_document.is_empty()
}

///|
pub fn WorkbenchErrorResponse::passes_boundary(
  self : WorkbenchErrorResponse,
) -> Bool {
  self.schema == "isochronon.workbench.error.v1" &&
  !self.code.is_empty() &&
  !self.message.is_empty()
}

///|
pub fn encode_project_response(value : ProjectReadModel) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_project_response(
  text : String,
) -> ProjectReadModel raise WorkbenchApiError {
  let value : ProjectReadModel = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("project")
  }
  value
}

///|
pub fn encode_run_response(value : RunReadModel) -> String {
  value.to_json().stringify()
}

///|
pub fn encode_stream_event(value : RunStreamEvent) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_stream_event(
  text : String,
) -> RunStreamEvent raise WorkbenchApiError {
  let value : RunStreamEvent = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("run-stream-event")
  }
  value
}

///|
pub fn decode_run_response(
  text : String,
) -> RunReadModel raise WorkbenchApiError {
  let value : RunReadModel = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("run")
  }
  value
}

///|
pub fn encode_artifact_response(value : ArtifactReadModel) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_artifact_response(
  text : String,
) -> ArtifactReadModel raise WorkbenchApiError {
  let value : ArtifactReadModel = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("artifact")
  }
  value
}

///|
pub fn encode_host_response(value : HostReadModel) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_host_response(
  text : String,
) -> HostReadModel raise WorkbenchApiError {
  let value : HostReadModel = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("host")
  }
  value
}

///|
pub fn encode_verification_response(value : VerificationRunReadModel) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_verification_response(
  text : String,
) -> VerificationRunReadModel raise WorkbenchApiError {
  let value : VerificationRunReadModel = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("verification-run")
  }
  value
}

///|
pub fn encode_production_admission_response(
  value : ProductionAdmissionReadModel,
) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_production_admission_response(
  text : String,
) -> ProductionAdmissionReadModel raise WorkbenchApiError {
  let value : ProductionAdmissionReadModel = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("production-admission")
  }
  value
}

///|
pub fn encode_start_request(value : StartRunRequest) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_start_request(
  text : String,
) -> StartRunRequest raise WorkbenchApiError {
  let value : StartRunRequest = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("start-run")
  }
  value
}

///|
pub fn encode_poll_request(value : PollRunRequest) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_poll_request(
  text : String,
) -> PollRunRequest raise WorkbenchApiError {
  let value : PollRunRequest = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("poll-run")
  }
  value
}

///|
pub fn encode_cancel_request(value : CancelRunRequest) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_cancel_request(
  text : String,
) -> CancelRunRequest raise WorkbenchApiError {
  let value : CancelRunRequest = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("cancel-run")
  }
  value
}

///|
pub fn encode_replace_project_request(value : ReplaceProjectRequest) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_replace_project_request(
  text : String,
) -> ReplaceProjectRequest raise WorkbenchApiError {
  let value : ReplaceProjectRequest = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("replace-project")
  }
  value
}

///|
pub fn encode_error_response(value : WorkbenchErrorResponse) -> String {
  value.to_json().stringify()
}

///|
pub fn decode_error_response(
  text : String,
) -> WorkbenchErrorResponse raise WorkbenchApiError {
  let value : WorkbenchErrorResponse = decode_canonical(text)
  if !value.passes_boundary() {
    raise InvalidBoundary("error")
  }
  value
}

///|
fn[T : FromJson + ToJson] decode_canonical(
  text : String,
) -> T raise WorkbenchApiError {
  let parsed = @json.parse(text[:]) catch {
    error => raise InvalidJson("\{Repr(error)}")
  }
  let value : T = @json.from_json(parsed) catch {
    error => raise InvalidJson("\{Repr(error)}")
  }
  if parsed != ToJson::to_json(value) ||
    text != ToJson::to_json(value).stringify() {
    raise NonCanonicalJson
  }
  value
}

///|
fn valid_digest(value : String) -> Bool {
  value.length() == 64 &&
  value.all(char => (char >= '0' && char <= '9') || (char >= 'a' && char <= 'f'))
}

///|
fn valid_permit_effects(effects : Array[String]) -> Bool {
  let allowed = [
    "drive-physical-output", "inject-physical-fault", "mutate-persistent-external-state",
    "mutate-volatile-external-state", "open-external-interface", "transmit-external-data",
  ]
  !effects.is_empty() &&
  effects.all(effect => allowed.contains(effect)) &&
  effects.copy().deduplicate().length() == effects.length()
}

///|
fn valid_verification_grant_view(
  grant : VerificationGrantView,
  runnable_digest : String,
) -> Bool {
  valid_digest(grant.grant_digest) &&
  valid_digest(grant.policy_digest) &&
  grant.runnable_digest == runnable_digest &&
  valid_verification_text(grant.operation, 256) &&
  valid_verification_text(grant.environment, 256) &&
  valid_sorted_digests(grant.claim_digests, 32) &&
  grant.issued_at_ns >= 0L &&
  grant.expires_at_ns > grant.issued_at_ns
}

///|
fn valid_verification_text(value : String, maximum : Int) -> Bool {
  !value.is_empty() && value.length() <= maximum
}

///|
fn valid_sorted_digests(values : Array[String], maximum : Int) -> Bool {
  if values.is_empty() || values.length() > maximum || !values.all(valid_digest) {
    return false
  }
  for index in 1..<values.length() {
    if values[index - 1] >= values[index] {
      return false
    }
  }
  true
}

///|
fn valid_mac(value : String) -> Bool {
  if value.length() != 17 {
    return false
  }
  for index, char in value {
    if index % 3 == 2 {
      if char != ':' {
        return false
      }
    } else if !((char >= '0' && char <= '9') || (char >= 'a' && char <= 'f')) {
      return false
    }
  }
  true
}
