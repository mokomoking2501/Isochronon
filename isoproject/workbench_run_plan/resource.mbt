///|
/// Revision-bound inspection of the E3 offline run/test plan.
///
/// This package projects declarations and generated artifacts. It does not
/// execute a runner, connect a provider, or inspect artifact files.

///|
pub(all) struct WorkbenchRunPlanIssue {
  severity : String
  code : String
  target_kind : String
  target_id : String
  message : String
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchRunPlanArtifactResource {
  profile_instance_id : String
  profile_id : String
  id : String
  kind : String
  route : String
  schema : String
  consumer : String
  offline_only : Bool
  artifact_file_verified : Bool
  consumer_verified : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchRunProfileResource {
  instance_id : String
  id : String
  runtime_profile_id : String
  runtime_kind : String
  lockwire_backend : String
  trace_route : String
  evidence_policy : String
  observer_route : String
  report_route : String
  provider_slots : Array[String]
  task_ids : Array[String]
  application_ids : Array[String]
  artifact_count : Int
  live_io_required : Bool
  may_execute_live_io : Bool
  runtime_executed : Bool
  provider_connected : Bool
  status : String
  issue_count : Int
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchRunPlanResource {
  schema : String
  status : String
  source : String
  project_id : String
  project_revision : Int
  seed : Int
  plan_id : String
  plan_generated : Bool
  declaration_checked : Bool
  declaration_valid : Bool
  digest_state : String
  digest_events : String
  profile_count : Int
  valid_profile_count : Int
  invalid_profile_count : Int
  warning_profile_count : Int
  task_binding_count : Int
  application_binding_count : Int
  provider_binding_count : Int
  object_contract_status : String
  object_contract_binding_count : Int
  object_contract_requirement_count : Int
  compatible_object_contract_requirement_count : Int
  incompatible_object_contract_requirement_count : Int
  unresolved_object_contract_requirement_count : Int
  object_contract_issue_count : Int
  object_contract_assessment : @object_binding.ObjectContractCapabilityAssessment
  protocol_session_status : String
  protocol_session_binding_count : Int
  protocol_session_role_count : Int
  protocol_session_edge_count : Int
  compatible_protocol_edge_count : Int
  incompatible_protocol_edge_count : Int
  unresolved_protocol_edge_count : Int
  protocol_projection_count : Int
  ready_protocol_projection_count : Int
  protocol_projected_step_count : Int
  protocol_projection_ready_step_count : Int
  protocol_session_issue_count : Int
  protocol_session_assessment : @protocol_binding.ProtocolSessionCapabilityAssessment
  artifact_count : Int
  offline_artifact_count : Int
  live_profile_count : Int
  wasm_timeline_artifact_count : Int
  bottom_layer_operator_artifact_count : Int
  issue_count : Int
  error_count : Int
  warning_count : Int
  runtime_executed : Bool
  provider_connected : Bool
  artifact_files_verified : Bool
  server_executes_live_io_now : Bool
  server_opens_nic_now : Bool
  live_evidence_claim : Bool
  profiles : Array[WorkbenchRunProfileResource]
  artifacts : Array[WorkbenchRunPlanArtifactResource]
  issues : Array[WorkbenchRunPlanIssue]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchRunPlanResource::to_json_text(
  self : WorkbenchRunPlanResource,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchRunPlanResource::passes_no_live_boundary(
  self : WorkbenchRunPlanResource,
) -> Bool {
  self.schema == @shared.ProjectRunPlans.response_schema() &&
  self.source == "isoproject.run-test-plan-declaration" &&
  self.project_id.length() > 0 &&
  self.project_revision > 0 &&
  self.seed == workbench_run_plan_seed() &&
  self.plan_id == self.project_id + ".run-test-plan" &&
  self.plan_generated &&
  self.declaration_checked &&
  self.declaration_valid == (self.error_count == 0) &&
  self.status == aggregate_status(self.error_count, self.warning_count) &&
  self.digest_state.length() > 0 &&
  self.digest_events.length() > 0 &&
  self.profile_count == self.profiles.length() &&
  self.profile_count ==
  self.valid_profile_count +
  self.invalid_profile_count +
  self.warning_profile_count &&
  self.task_binding_count == sum_profile_tasks(self.profiles) &&
  self.application_binding_count == sum_profile_applications(self.profiles) &&
  self.provider_binding_count == sum_profile_providers(self.profiles) &&
  self.object_contract_assessment.passes_static_boundary() &&
  self.object_contract_assessment.project_id == self.project_id &&
  self.object_contract_status == self.object_contract_assessment.status &&
  self.object_contract_binding_count ==
  self.object_contract_assessment.object_set_binding_count &&
  self.object_contract_requirement_count ==
  self.object_contract_assessment.requirement_count &&
  self.compatible_object_contract_requirement_count ==
  self.object_contract_assessment.compatible_requirement_count &&
  self.incompatible_object_contract_requirement_count ==
  self.object_contract_assessment.incompatible_requirement_count &&
  self.unresolved_object_contract_requirement_count ==
  self.object_contract_assessment.unresolved_requirement_count &&
  self.object_contract_issue_count ==
  self.object_contract_assessment.issue_count &&
  self.object_contract_issue_count ==
  self.issues
  .filter(issue => {
    issue.target_kind == "object-set-binding" ||
    issue.target_kind == "object-requirement"
  })
  .length() &&
  object_contract_issues_match(self) &&
  self.protocol_session_assessment.passes_static_boundary() &&
  self.protocol_session_assessment.project_id == self.project_id &&
  self.protocol_session_status == self.protocol_session_assessment.status &&
  self.protocol_session_binding_count ==
  self.protocol_session_assessment.session_binding_count &&
  self.protocol_session_role_count ==
  self.protocol_session_assessment.declared_role_count &&
  self.protocol_session_edge_count ==
  self.protocol_session_assessment.message_edge_count &&
  self.compatible_protocol_edge_count ==
  self.protocol_session_assessment.compatible_edge_count &&
  self.incompatible_protocol_edge_count ==
  self.protocol_session_assessment.incompatible_edge_count &&
  self.unresolved_protocol_edge_count ==
  self.protocol_session_assessment.unresolved_edge_count &&
  self.protocol_projection_count ==
  self.protocol_session_assessment.projection_count &&
  self.ready_protocol_projection_count ==
  self.protocol_session_assessment.ready_projection_count &&
  self.protocol_projected_step_count ==
  self.protocol_session_assessment.projected_step_count &&
  self.protocol_projection_ready_step_count ==
  self.protocol_session_assessment.ready_local_step_count &&
  self.protocol_session_issue_count ==
  self.protocol_session_assessment.issue_count &&
  self.protocol_session_issue_count ==
  self.issues
  .filter(issue => {
    issue.target_kind == "protocol-session" ||
    issue.target_kind == "protocol-role" ||
    issue.target_kind == "protocol-edge"
  })
  .length() &&
  protocol_session_issues_match(self) &&
  self.artifact_count == self.artifacts.length() &&
  self.artifact_count == sum_profile_artifacts(self.profiles) &&
  self.offline_artifact_count ==
  self.artifacts.filter(artifact => artifact.offline_only).length() &&
  self.offline_artifact_count == self.artifact_count &&
  self.live_profile_count ==
  self.profiles.filter(profile => profile.live_io_required).length() &&
  self.wasm_timeline_artifact_count ==
  self.artifacts
  .filter(artifact => {
    artifact.kind == "wasm-timeline-event-stream" ||
    artifact.kind == "wasm-timeline-viewer"
  })
  .length() &&
  self.bottom_layer_operator_artifact_count ==
  self.artifacts
  .filter(artifact => artifact.kind == "bottom-layer-operator-acceptance")
  .length() &&
  self.issue_count == self.issues.length() &&
  self.error_count ==
  self.issues.filter(issue => issue.severity == "error").length() &&
  self.warning_count ==
  self.issues.filter(issue => issue.severity == "warning").length() &&
  self.issues.all(issue => valid_issue(issue)) &&
  issues_are_unique(self.issues) &&
  self.profiles.all(profile => {
    profile.artifact_count ==
    self.artifacts
    .filter(artifact => artifact.profile_instance_id == profile.instance_id)
    .length() &&
    profile.issue_count ==
    target_issue_count(
      self.issues,
      "runtime-profile",
      profile_target_id(profile.runtime_profile_id),
    ) &&
    profile.status ==
    target_status(
      self.issues,
      "runtime-profile",
      profile_target_id(profile.runtime_profile_id),
    ) &&
    profile_fields_are_accounted_for(self, profile) &&
    !profile.may_execute_live_io &&
    !profile.runtime_executed &&
    !profile.provider_connected &&
    strings_are_sorted(profile.provider_slots) &&
    strings_are_sorted(profile.task_ids) &&
    strings_are_sorted(profile.application_ids)
  }) &&
  profile_instances_are_unique(self.profiles) &&
  artifact_instances_are_unique(self.artifacts) &&
  self.artifacts.all(artifact => {
    artifact_matches_profile(self, artifact) &&
    artifact.offline_only &&
    !artifact.artifact_file_verified &&
    !artifact.consumer_verified
  }) &&
  arrays_are_sorted(self) &&
  !self.runtime_executed &&
  !self.provider_connected &&
  !self.artifact_files_verified &&
  !self.server_executes_live_io_now &&
  !self.server_opens_nic_now &&
  !self.live_evidence_claim
}

///|
pub fn workbench_run_plan_seed() -> Int {
  901
}

///|
pub fn workbench_run_plan_resource(
  project : @project.IsoProject,
  project_revision : Int,
) -> WorkbenchRunPlanResource {
  let plan = @plan.iso_project_run_test_plan(
    project,
    seed=workbench_run_plan_seed(),
  )
  let issues : Array[WorkbenchRunPlanIssue] = []
  append_declaration_issues(project, issues)
  for issue in plan.object_contract_assessment.issues {
    push_issue(
      issues,
      severity=issue.severity,
      code=issue.code,
      target_kind=issue.target_kind,
      target_id=issue.target_id,
      message=issue.message,
    )
  }
  for issue in plan.protocol_session_assessment.issues {
    push_issue(
      issues,
      severity=issue.severity,
      code=issue.code,
      target_kind=issue.target_kind,
      target_id=issue.target_id,
      message=issue.message,
    )
  }
  issues.sort_by((left, right) => issue_key(left).compare(issue_key(right)))
  let profiles : Array[WorkbenchRunProfileResource] = []
  for index, profile in plan.profile_plans {
    let target_id = profile_target_id(profile.runtime_profile_id)
    profiles.push({
      instance_id: profile_instance_id(plan.profile_plans, index),
      id: profile.id,
      runtime_profile_id: profile.runtime_profile_id,
      runtime_kind: profile.runtime_kind.label(),
      lockwire_backend: profile.lockwire_backend,
      trace_route: profile.trace_route,
      evidence_policy: profile.evidence_policy,
      observer_route: profile.observer_route,
      report_route: profile.report_route,
      provider_slots: profile.provider_slots.copy(),
      task_ids: profile.task_ids.copy(),
      application_ids: profile.application_ids.copy(),
      artifact_count: profile.artifact_refs.length(),
      live_io_required: profile.live_io_required,
      may_execute_live_io: profile.may_execute_live_io,
      runtime_executed: false,
      provider_connected: false,
      status: target_status(issues, "runtime-profile", target_id),
      issue_count: target_issue_count(issues, "runtime-profile", target_id),
    })
  }
  profiles.sort_by((left, right) => {
    profile_key_resource(left).compare(profile_key_resource(right))
  })
  let artifacts : Array[WorkbenchRunPlanArtifactResource] = []
  for profile_index, profile in plan.profile_plans {
    let instance_id = profile_instance_id(plan.profile_plans, profile_index)
    for artifact in profile.artifact_refs {
      artifacts.push({
        profile_instance_id: instance_id,
        profile_id: profile.id,
        id: artifact.id,
        kind: artifact.kind.label(),
        route: artifact.route,
        schema: artifact.schema,
        consumer: artifact.consumer,
        offline_only: artifact.offline_only,
        artifact_file_verified: false,
        consumer_verified: false,
      })
    }
  }
  artifacts.sort_by((left, right) => {
    artifact_key(left).compare(artifact_key(right))
  })
  let error_count = issues.filter(issue => issue.severity == "error").length()
  let warning_count = issues
    .filter(issue => issue.severity == "warning")
    .length()
  {
    schema: @shared.ProjectRunPlans.response_schema(),
    status: aggregate_status(error_count, warning_count),
    source: "isoproject.run-test-plan-declaration",
    project_id: project.id,
    project_revision,
    seed: plan.seed,
    plan_id: plan.plan_id,
    plan_generated: true,
    declaration_checked: true,
    declaration_valid: error_count == 0,
    digest_state: plan.digest.state_digest.to_string(),
    digest_events: plan.digest.event_count.to_string(),
    profile_count: profiles.length(),
    valid_profile_count: profiles
    .filter(profile => profile.status == "valid")
    .length(),
    invalid_profile_count: profiles
    .filter(profile => profile.status == "invalid")
    .length(),
    warning_profile_count: profiles
    .filter(profile => profile.status == "warning")
    .length(),
    task_binding_count: sum_profile_tasks(profiles),
    application_binding_count: sum_profile_applications(profiles),
    provider_binding_count: sum_profile_providers(profiles),
    object_contract_status: plan.object_contract_assessment.status,
    object_contract_binding_count: plan.object_contract_assessment.object_set_binding_count,
    object_contract_requirement_count: plan.object_contract_assessment.requirement_count,
    compatible_object_contract_requirement_count: plan.object_contract_assessment.compatible_requirement_count,
    incompatible_object_contract_requirement_count: plan.object_contract_assessment.incompatible_requirement_count,
    unresolved_object_contract_requirement_count: plan.object_contract_assessment.unresolved_requirement_count,
    object_contract_issue_count: issues
    .filter(issue => {
      issue.target_kind == "object-set-binding" ||
      issue.target_kind == "object-requirement"
    })
    .length(),
    object_contract_assessment: plan.object_contract_assessment,
    protocol_session_status: plan.protocol_session_assessment.status,
    protocol_session_binding_count: plan.protocol_session_assessment.session_binding_count,
    protocol_session_role_count: plan.protocol_session_assessment.declared_role_count,
    protocol_session_edge_count: plan.protocol_session_assessment.message_edge_count,
    compatible_protocol_edge_count: plan.protocol_session_assessment.compatible_edge_count,
    incompatible_protocol_edge_count: plan.protocol_session_assessment.incompatible_edge_count,
    unresolved_protocol_edge_count: plan.protocol_session_assessment.unresolved_edge_count,
    protocol_projection_count: plan.protocol_session_assessment.projection_count,
    ready_protocol_projection_count: plan.protocol_session_assessment.ready_projection_count,
    protocol_projected_step_count: plan.protocol_session_assessment.projected_step_count,
    protocol_projection_ready_step_count: plan.protocol_session_assessment.ready_local_step_count,
    protocol_session_issue_count: issues
    .filter(issue => {
      issue.target_kind == "protocol-session" ||
      issue.target_kind == "protocol-role" ||
      issue.target_kind == "protocol-edge"
    })
    .length(),
    protocol_session_assessment: plan.protocol_session_assessment,
    artifact_count: artifacts.length(),
    offline_artifact_count: artifacts
    .filter(artifact => artifact.offline_only)
    .length(),
    live_profile_count: plan.live_profile_count,
    wasm_timeline_artifact_count: plan.wasm_timeline_artifact_count,
    bottom_layer_operator_artifact_count: plan.bottom_layer_operator_artifact_count,
    issue_count: issues.length(),
    error_count,
    warning_count,
    runtime_executed: false,
    provider_connected: false,
    artifact_files_verified: false,
    server_executes_live_io_now: false,
    server_opens_nic_now: false,
    live_evidence_claim: false,
    profiles,
    artifacts,
    issues,
  }
}

///|
pub fn workbench_run_plan_fixture_resource(
  project_revision : Int,
) -> WorkbenchRunPlanResource {
  workbench_run_plan_resource(@project.iso_project_fixture(), project_revision)
}

///|
fn append_declaration_issues(
  project : @project.IsoProject,
  issues : Array[WorkbenchRunPlanIssue],
) -> Unit {
  if project.runtime_profiles.is_empty() {
    push_issue(
      issues,
      severity="error",
      code="missing-runtime-profile",
      target_kind="registry",
      target_id=project.id,
      message="project must declare at least one runtime profile",
    )
  }
  for index in 0..<project.runtime_profiles.length() {
    let profile = project.runtime_profiles[index]
    append_profile_issues(project, index, profile, issues)
  }
  for task in project.tasks {
    let count = project.runtime_profiles
      .filter(profile => profile.id == task.runtime_profile_id)
      .length()
    if count == 0 {
      push_issue(
        issues,
        severity="error",
        code="unknown-task-runtime-profile",
        target_kind="task",
        target_id=task_target_id(task.id),
        message="task references an undeclared runtime profile",
      )
    } else if count > 1 {
      push_issue(
        issues,
        severity="error",
        code="ambiguous-task-runtime-profile",
        target_kind="task",
        target_id=task_target_id(task.id),
        message="task runtime profile id matches duplicate declarations",
      )
    }
  }
}

///|
fn append_profile_issues(
  project : @project.IsoProject,
  index : Int,
  profile : @project.RuntimeProfile,
  issues : Array[WorkbenchRunPlanIssue],
) -> Unit {
  let target_id = profile_target_id(profile.id)
  if !valid_identifier(profile.id) {
    profile_issue(
      issues, target_id, "invalid-runtime-profile-id", "runtime profile id is not valid",
    )
  }
  let duplicate_count = project.runtime_profiles
    .filter(candidate => candidate.id == profile.id)
    .length()
  if duplicate_count > 1 &&
    !project.runtime_profiles[:index].any(previous => previous.id == profile.id) {
    profile_issue(
      issues,
      target_id,
      "duplicate-runtime-profile-id",
      "runtime profile id is declared " + duplicate_count.to_string() + " times",
    )
  }
  if profile.lockwire_backend.trim().to_owned() != profile.lockwire_backend ||
    profile.lockwire_backend.length() == 0 {
    profile_issue(
      issues, target_id, "invalid-lockwire-backend", "Lockwire backend must be non-empty and trimmed",
    )
  }
  if profile.trace_route.trim().to_owned() != profile.trace_route ||
    profile.trace_route.length() == 0 {
    profile_issue(
      issues, target_id, "invalid-trace-route", "trace route must be non-empty and trimmed",
    )
  }
  if profile.evidence_policy.trim().to_owned() != profile.evidence_policy ||
    profile.evidence_policy.length() == 0 {
    profile_issue(
      issues, target_id, "invalid-evidence-policy", "evidence policy must be non-empty and trimmed",
    )
  }
  let task_count = project.tasks
    .filter(task => task.runtime_profile_id == profile.id)
    .length()
  if task_count == 0 {
    push_issue(
      issues,
      severity="warning",
      code="unused-runtime-profile",
      target_kind="runtime-profile",
      target_id~,
      message="runtime profile has no configured task",
    )
  }
  if !profile.kind.is_offline() {
    push_issue(
      issues,
      severity="warning",
      code="real-profile-planned-only",
      target_kind="runtime-profile",
      target_id~,
      message="real runtime profile is planned but not executed",
    )
    if !profile.live_io_required {
      push_issue(
        issues,
        severity="warning",
        code="real-profile-live-requirement-missing",
        target_kind="runtime-profile",
        target_id~,
        message="real runtime profile does not declare live I/O requirement",
      )
    }
  } else if profile.live_io_required {
    profile_issue(
      issues, target_id, "offline-profile-live-requirement", "offline runtime profile cannot require live I/O",
    )
  }
  if profile.live_io_required {
    push_issue(
      issues,
      severity="warning",
      code="live-io-required-planned-only",
      target_kind="runtime-profile",
      target_id~,
      message="live I/O requirement remains a non-executed plan declaration",
    )
  }
}

///|
fn profile_issue(
  issues : Array[WorkbenchRunPlanIssue],
  target_id : String,
  code : String,
  message : String,
) -> Unit {
  push_issue(
    issues,
    severity="error",
    code~,
    target_kind="runtime-profile",
    target_id~,
    message~,
  )
}

///|
fn push_issue(
  issues : Array[WorkbenchRunPlanIssue],
  severity~ : String,
  code~ : String,
  target_kind~ : String,
  target_id~ : String,
  message~ : String,
) -> Unit {
  let issue = { severity, code, target_kind, target_id, message }
  if !issues.contains(issue) {
    issues.push(issue)
  }
}

///|
fn valid_identifier(value : String) -> Bool {
  if value.length() == 0 || value.length() > 128 {
    return false
  }
  for byte in @utf8.encode(value) {
    let alpha = (byte >= b'a' && byte <= b'z') || (byte >= b'A' && byte <= b'Z')
    let digit = byte >= b'0' && byte <= b'9'
    if !alpha && !digit && byte != b'-' && byte != b'_' && byte != b'.' {
      return false
    }
  }
  true
}

///|
fn aggregate_status(error_count : Int, warning_count : Int) -> String {
  if error_count > 0 {
    "invalid"
  } else if warning_count > 0 {
    "warning"
  } else {
    "valid"
  }
}

///|
fn target_issue_count(
  issues : ArrayView[WorkbenchRunPlanIssue],
  target_kind : String,
  target_id : String,
) -> Int {
  issues
  .filter(issue => {
    issue.target_kind == target_kind && issue.target_id == target_id
  })
  .length()
}

///|
fn target_status(
  issues : ArrayView[WorkbenchRunPlanIssue],
  target_kind : String,
  target_id : String,
) -> String {
  if issues.any(issue => {
      issue.target_kind == target_kind &&
      issue.target_id == target_id &&
      issue.severity == "error"
    }) {
    "invalid"
  } else if issues.any(issue => {
      issue.target_kind == target_kind && issue.target_id == target_id
    }) {
    "warning"
  } else {
    "valid"
  }
}

///|
fn valid_issue(issue : WorkbenchRunPlanIssue) -> Bool {
  (issue.severity == "error" || issue.severity == "warning") &&
  (
    issue.target_kind == "registry" ||
    issue.target_kind == "runtime-profile" ||
    issue.target_kind == "task" ||
    issue.target_kind == "object-set-binding" ||
    issue.target_kind == "object-requirement" ||
    issue.target_kind == "protocol-session" ||
    issue.target_kind == "protocol-role" ||
    issue.target_kind == "protocol-edge"
  ) &&
  issue.code.length() > 0 &&
  issue.target_id.length() > 0 &&
  issue.message.length() > 0
}

///|
fn object_contract_issues_match(resource : WorkbenchRunPlanResource) -> Bool {
  resource.object_contract_assessment.issues.all(issue => {
    resource.issues.contains({
      severity: issue.severity,
      code: issue.code,
      target_kind: issue.target_kind,
      target_id: issue.target_id,
      message: issue.message,
    })
  })
}

///|
fn protocol_session_issues_match(resource : WorkbenchRunPlanResource) -> Bool {
  resource.protocol_session_assessment.issues.all(issue => {
    resource.issues.contains({
      severity: issue.severity,
      code: issue.code,
      target_kind: issue.target_kind,
      target_id: issue.target_id,
      message: issue.message,
    })
  })
}

///|
fn issues_are_unique(issues : ArrayView[WorkbenchRunPlanIssue]) -> Bool {
  for index in 1..<issues.length() {
    if issues[index - 1] == issues[index] {
      return false
    }
  }
  true
}

///|
fn arrays_are_sorted(resource : WorkbenchRunPlanResource) -> Bool {
  sorted_by(resource.profiles, profile => profile_key_resource(profile)) &&
  sorted_by(resource.artifacts, artifact => artifact_key(artifact)) &&
  sorted_by(resource.issues, issue => issue_key(issue))
}

///|
fn artifact_matches_profile(
  resource : WorkbenchRunPlanResource,
  artifact : WorkbenchRunPlanArtifactResource,
) -> Bool {
  for profile in resource.profiles {
    if profile.instance_id == artifact.profile_instance_id &&
      profile.id == artifact.profile_id {
      return match artifact.kind {
        "trace-digest" =>
          artifact.id == profile.id + ".trace-digest" &&
          artifact.route == profile.trace_route &&
          artifact.schema == "lockwire.trace.digest.v1" &&
          artifact.consumer == "lockwire/trace"
        "observer-report" =>
          artifact.id == profile.id + ".observer-report" &&
          artifact.route == profile.observer_route &&
          artifact.schema == "isoproject.observer-report.v1" &&
          artifact.consumer == "concord/protocol_ast"
        "run-report" =>
          artifact.id == profile.id + ".run-report" &&
          artifact.route == profile.report_route &&
          artifact.schema == "isoproject.run-report.v1" &&
          artifact.consumer == "isoproject/commissioning"
        "wasm-timeline-event-stream" =>
          profile.runtime_kind == "sim-wasm" &&
          artifact.id == profile.id + ".wasm-timeline-event-stream" &&
          artifact.route == profile.trace_route + ".events.ndjson" &&
          artifact.schema == "lockwire.wasm.timeline-event-stream.v1" &&
          artifact.consumer == "lockwire/wasm"
        "wasm-timeline-viewer" =>
          profile.runtime_kind == "sim-wasm" &&
          artifact.id == profile.id + ".wasm-timeline-viewer" &&
          artifact.route == "artifacts/" + profile.id + "/timeline-viewer.html" &&
          artifact.schema == "lockwire.wasm.timeline-viewer.v1" &&
          artifact.consumer == "lockwire/wasm"
        "bottom-layer-operator-acceptance" =>
          !profile.provider_slots.is_empty() &&
          artifact.id == profile.id + ".bottom-layer-operator-acceptance" &&
          artifact.route == "bottom-layer.operator-acceptance" &&
          artifact.schema == "isoproject.bottom-layer-operator-acceptance.v1" &&
          artifact.consumer == "isoproject/commissioning"
        _ => false
      }
    }
  }
  false
}

///|
fn profile_fields_are_accounted_for(
  resource : WorkbenchRunPlanResource,
  profile : WorkbenchRunProfileResource,
) -> Bool {
  let target_id = profile_target_id(profile.runtime_profile_id)
  profile.instance_id.length() > 0 &&
  profile.instance_id.has_prefix(profile.id + "#") &&
  profile.id == resource.project_id + "." + profile.runtime_profile_id &&
  valid_runtime_kind(profile.runtime_kind) &&
  profile.observer_route == "observer." + profile.runtime_profile_id &&
  profile.report_route == "report." + profile.runtime_profile_id &&
  (
    valid_identifier(profile.runtime_profile_id) ||
    has_profile_issue(resource.issues, target_id, "invalid-runtime-profile-id")
  ) &&
  (
    valid_trimmed_field(profile.lockwire_backend) ||
    has_profile_issue(resource.issues, target_id, "invalid-lockwire-backend")
  ) &&
  (
    valid_trimmed_field(profile.trace_route) ||
    has_profile_issue(resource.issues, target_id, "invalid-trace-route")
  ) &&
  (
    valid_trimmed_field(profile.evidence_policy) ||
    has_profile_issue(resource.issues, target_id, "invalid-evidence-policy")
  )
}

///|
fn has_profile_issue(
  issues : ArrayView[WorkbenchRunPlanIssue],
  target_id : String,
  code : String,
) -> Bool {
  issues.any(issue => {
    issue.target_kind == "runtime-profile" &&
    issue.target_id == target_id &&
    issue.code == code
  })
}

///|
fn valid_trimmed_field(value : String) -> Bool {
  value.length() > 0 && value.trim().to_owned() == value
}

///|
fn valid_runtime_kind(value : String) -> Bool {
  value == "sim-native" ||
  value == "sim-wasm" ||
  value == "replay" ||
  value == "fault-campaign" ||
  value == "real-linux" ||
  value == "real-embedded"
}

///|
fn[T] sorted_by(values : ArrayView[T], key : (T) -> String) -> Bool {
  for index in 1..<values.length() {
    if key(values[index - 1]).compare(key(values[index])) > 0 {
      return false
    }
  }
  true
}

///|
fn strings_are_sorted(values : ArrayView[String]) -> Bool {
  sorted_by(values, value => value)
}

///|
fn profile_instances_are_unique(
  profiles : ArrayView[WorkbenchRunProfileResource],
) -> Bool {
  for index in 1..<profiles.length() {
    if profiles[index - 1].instance_id == profiles[index].instance_id {
      return false
    }
  }
  true
}

///|
fn artifact_instances_are_unique(
  artifacts : ArrayView[WorkbenchRunPlanArtifactResource],
) -> Bool {
  for index in 1..<artifacts.length() {
    if artifacts[index - 1].profile_instance_id ==
      artifacts[index].profile_instance_id &&
      artifacts[index - 1].id == artifacts[index].id {
      return false
    }
  }
  true
}

///|
fn profile_key_resource(profile : WorkbenchRunProfileResource) -> String {
  profile.instance_id +
  "\u{1f}" +
  profile.runtime_profile_id +
  "\u{1f}" +
  profile.runtime_kind +
  "\u{1f}" +
  profile.lockwire_backend +
  "\u{1f}" +
  profile.trace_route +
  "\u{1f}" +
  profile.evidence_policy
}

///|
fn artifact_key(artifact : WorkbenchRunPlanArtifactResource) -> String {
  artifact.profile_instance_id +
  "\u{1f}" +
  artifact.profile_id +
  "\u{1f}" +
  artifact.id +
  "\u{1f}" +
  artifact.kind
}

///|
fn profile_instance_id(
  profiles : ArrayView[@plan.RunProfilePlan],
  index : Int,
) -> String {
  let profile = profiles[index]
  let occurrence = profiles[:index]
    .filter(previous => previous.id == profile.id)
    .length() +
    1
  profile.id + "#" + occurrence.to_string()
}

///|
fn issue_key(issue : WorkbenchRunPlanIssue) -> String {
  issue.severity +
  "\u{1f}" +
  issue.code +
  "\u{1f}" +
  issue.target_kind +
  "\u{1f}" +
  issue.target_id
}

///|
fn profile_target_id(profile_id : String) -> String {
  if profile_id.length() == 0 {
    "<empty-profile-id>"
  } else {
    profile_id
  }
}

///|
fn task_target_id(task_id : String) -> String {
  if task_id.length() == 0 {
    "<empty-task-id>"
  } else {
    task_id
  }
}

///|
fn sum_profile_tasks(profiles : ArrayView[WorkbenchRunProfileResource]) -> Int {
  profiles.fold(init=0, fn(count, profile) { count + profile.task_ids.length() })
}

///|
fn sum_profile_applications(
  profiles : ArrayView[WorkbenchRunProfileResource],
) -> Int {
  profiles.fold(init=0, fn(count, profile) {
    count + profile.application_ids.length()
  })
}

///|
fn sum_profile_providers(
  profiles : ArrayView[WorkbenchRunProfileResource],
) -> Int {
  profiles.fold(init=0, fn(count, profile) {
    count + profile.provider_slots.length()
  })
}

///|
fn sum_profile_artifacts(
  profiles : ArrayView[WorkbenchRunProfileResource],
) -> Int {
  profiles.fold(init=0, fn(count, profile) { count + profile.artifact_count })
}
