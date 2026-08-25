///|
fn read_models_correlate(
  project : @api.ProjectReadModel,
  run : @api.RunReadModel,
  artifact : @api.ArtifactReadModel,
  host : @api.HostReadModel,
) -> Bool {
  guard project.runnable_digest is Some(project_runnable) else { return false }
  guard run.runnable_digest is Some(run_runnable) else { return false }
  guard artifact.runnable_digest is Some(artifact_runnable) else {
    return false
  }
  guard run.session_id is Some(run_session) else { return false }
  guard artifact.session_id is Some(artifact_session) else { return false }
  guard run.terminal_artifact_digest is Some(run_artifact) else { return false }
  guard artifact.artifact_digest is Some(artifact_digest) else { return false }
  guard artifact.report is Some(report) else { return false }
  guard artifact.timeline is Some(timeline) else { return false }
  guard artifact.assurance is Some(assurance) else { return false }
  let selected_providers = host.providers.filter(item => {
    item.selected_by_project
  })
  let trace_event_count = artifact.provider_contributions.fold(init=0, (
    count,
    item,
  ) => count + item.trace_event_count)
  let trace_loss_count = artifact.provider_contributions.fold(init=0, (
    count,
    item,
  ) => count + item.trace_loss_count)
  project_runnable == run_runnable &&
  run_runnable == artifact_runnable &&
  project.composition_digest == run.composition_digest &&
  run.composition_digest == artifact.composition_digest &&
  artifact.composition_digest == host.composition_digest &&
  run_session == artifact_session &&
  run_artifact == artifact_digest &&
  run.assignment_count == project.assignments.length() &&
  artifact.provider_contributions.length() == project.assignments.length() &&
  selected_providers.all(provider => {
    project.assignments.any(assignment => {
      assignment.provider_id == provider.provider_id
    })
  }) &&
  project.assignments.all(assignment => {
    selected_providers.any(provider => {
      provider.provider_id == assignment.provider_id &&
      provider.runner_ids.contains(assignment.runner_id)
    }) &&
    artifact.provider_contributions.any(contribution => {
      contribution.provider_id == assignment.provider_id &&
      contribution.runner_id == assignment.runner_id &&
      contribution.deployment_id == assignment.deployment_id &&
      contribution.task_binding_id == assignment.task_binding_id &&
      contribution.protocol_role_binding_id ==
      assignment.protocol_role_binding_id &&
      contribution.project_backend_id == assignment.backend_id &&
      contribution.runnable_digest == project_runnable &&
      contribution.plan_digest == project.plan_digest
    })
  }) &&
  report.provider_count == artifact.provider_contributions.length() &&
  report.trace_event_count == trace_event_count &&
  report.loss_count == trace_loss_count &&
  timeline.event_count == report.trace_event_count &&
  timeline.items.all(item => {
    artifact.provider_contributions.any(contribution => {
      contribution.provider_id == item.provider_id &&
      contribution.trace_digest == item.trace_digest
    })
  }) &&
  assurance.grants.all(grant => grant.runnable_digest == artifact_runnable)
}

///|
fn requests_correlate(
  project : @api.ProjectReadModel,
  run : @api.RunReadModel,
  start : @api.StartRunRequest,
  poll : @api.PollRunRequest,
  cancel : @api.CancelRunRequest,
  replace : @api.ReplaceProjectRequest,
) -> Bool {
  guard run.session_id is Some(session_id) else { return false }
  start.session_id == session_id &&
  poll.session_id == session_id &&
  cancel.session_id == session_id &&
  start.expected_activated_digest == project.activated_digest &&
  replace.expected_revision == project.revision &&
  replace.preset_id == project.preset_id
}

///|
pub fn typed_client_contract_gate() -> Bool {
  let project_source = project_fixture()
  let run_source = run_fixture()
  let artifact_source = artifact_fixture()
  let host_source = host_fixture()
  let start_source = start_fixture()
  let poll_source = poll_fixture()
  let cancel_source = cancel_fixture()
  let replace_source = replace_fixture()
  let ethercat_source = ethercat_fixture()
  let ethercat_start_source = ethercat_start_fixture()
  let ethercat_blocked_source = ethercat_blocked_fixture()
  let project = try! @api.decode_project_response(
    @api.encode_project_response(project_source),
  )
  let run = try! @api.decode_run_response(@api.encode_run_response(run_source))
  let artifact = try! @api.decode_artifact_response(
    @api.encode_artifact_response(artifact_source),
  )
  let host = try! @api.decode_host_response(
    @api.encode_host_response(host_source),
  )
  let start = try! @api.decode_start_request(
    @api.encode_start_request(start_source),
  )
  let poll = try! @api.decode_poll_request(
    @api.encode_poll_request(poll_source),
  )
  let cancel = try! @api.decode_cancel_request(
    @api.encode_cancel_request(cancel_source),
  )
  let replace = try! @api.decode_replace_project_request(
    @api.encode_replace_project_request(replace_source),
  )
  let ethercat = try! @api.decode_ethercat_response(
    @api.encode_ethercat_response(ethercat_source),
  )
  let ethercat_start = try! @api.decode_ethercat_action_request(
    @api.encode_ethercat_action_request(ethercat_start_source),
  )
  let ethercat_blocked = try! @api.decode_ethercat_action_response(
    @api.encode_ethercat_action_response(ethercat_blocked_source),
  )
  project == project_source &&
  run == run_source &&
  artifact == artifact_source &&
  host == host_source &&
  start == start_source &&
  poll == poll_source &&
  cancel == cancel_source &&
  replace == replace_source &&
  ethercat == ethercat_source &&
  ethercat_start == ethercat_start_source &&
  ethercat_blocked == ethercat_blocked_source &&
  project.passes_boundary() &&
  run.passes_boundary() &&
  artifact.passes_boundary() &&
  host.passes_boundary() &&
  start.passes_boundary() &&
  poll.passes_boundary() &&
  cancel.passes_boundary() &&
  replace.passes_boundary() &&
  ethercat.passes_boundary() &&
  ethercat_start.passes_boundary() &&
  ethercat_blocked.passes_boundary() &&
  ethercat.project_revision_digest ==
  ethercat_start.expected_project_revision_digest &&
  ethercat.runnable_digest == ethercat_start.expected_runnable_digest &&
  ethercat.run_control.operation_digest ==
  ethercat_start.expected_operation_digest &&
  ethercat.target_identity == ethercat_start.target_identity &&
  ethercat_start.request_id == ethercat_blocked.request_id &&
  ethercat_start.action == ethercat_blocked.action &&
  !ethercat_blocked.executed &&
  read_models_correlate(project, run, artifact, host) &&
  requests_correlate(project, run, start, poll, cancel, replace)
}
