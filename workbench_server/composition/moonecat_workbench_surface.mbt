///|
fn moonecat_full_run_workbench_surface_registration() -> @application.EtherCatSurfaceRegistration raise @application.WorkbenchApplicationError {
  let composition = exact_vt_ex_ca20_full_run_project_composition(@model.Native)
  @application.EtherCatSurfaceRegistration::new(
    read_fn=() => moonecat_full_run_workbench_read_model(composition),
    action_fn=(request, active_project_revision_digest, admission) => {
      moonecat_full_run_workbench_action(
        composition, request, active_project_revision_digest, admission,
      )
    },
  )
}

///|
fn moonecat_full_run_workbench_read_model(
  composition : MoonEcatFullRunProjectComposition,
) -> @workbench_api.EtherCatWorkbenchReadModel {
  let plan = composition.network_plan()
  let resource = plan.resource()
  let operation = composition.operation_contract()
  let devices = plan.devices()
  let expected_wkc = plan
    .datagrams()
    .fold(init=0, fn(total, datagram) { total + datagram.expected_wkc() })
  let pdo_download_modes = moonecat_unique_strings(
    devices.map(device => device.pdo_download().label()),
  )
  let pdo_download_mode = match pdo_download_modes {
    [mode] => mode
    _ => "mixed"
  }
  let dc = plan.dc()
  {
    schema: "isochronon.workbench.ethercat.v1",
    provider_id: composition.provider_id(),
    project_revision_digest: composition.revision_record().digest_hex(),
    runnable_digest: composition.runnable().pin().digest_hex(),
    composition_digest: composition.digest_hex(),
    network_plan_digest: plan.digest(),
    target_identity: composition.target_identity(),
    active_project_selected: false,
    bus_topology: {
      state: @workbench_api.EtherCatConfigured,
      bus_id: plan.bus_id(),
      expected_topology_digest: plan.topology_digest(),
      observed_topology_digest: None,
      devices: devices.map(device => {
        device_node_id: device.device_node_id(),
        physical_position: device.physical_position(),
        configured_station_address: device.configured_station_address(),
        profile_digest: device.profile_pin().profile_digest(),
        mapping_digest: device.mapping_digest(),
      }),
    },
    profile_mapping: {
      state: @workbench_api.EtherCatConfigured,
      devices: devices.map(device => {
        device_node_id: device.device_node_id(),
        profile_digest: device.profile_pin().profile_digest(),
        mapping_digest: device.mapping_digest(),
        input_byte_offset: device.input_slice().byte_offset(),
        input_byte_length: device.input_slice().byte_length(),
        output_byte_offset: device.output_slice().byte_offset(),
        output_byte_length: device.output_slice().byte_length(),
        pdo_mapping_count: device.pdo_mappings().length(),
      }),
      application_input_octets: plan.eni_plan().application_input_octets(),
      application_output_octets: plan.eni_plan().process_output_octets(),
    },
    commissioning: {
      state: @workbench_api.EtherCatConfigured,
      eni_digest: plan.eni_plan().activated_eni_digest(),
      project_revision_digest: composition.revision_record().digest_hex(),
      network_plan_digest: plan.digest(),
      pdo_download_mode,
      change_requires_new_revision: true,
      online_configuration_supported: false,
    },
    run_control: {
      state: @workbench_api.EtherCatBlocked,
      operation_id: operation.operation_id(),
      operation_revision: operation.revision(),
      operation_digest: operation.digest(),
      result_schema_id: operation.result_schema_id(),
      effects: operation.effects().map(effect => effect.label()),
      selected_mode: composition.selected_mode().label(),
      runnable_digest: composition.runnable().pin().digest_hex(),
      session_id: None,
      permit_digest: None,
      grant_digest: None,
    },
    pdo: {
      state: @workbench_api.EtherCatNotObserved,
      input_octets: resource.input_octets(),
      output_octets: resource.output_octets(),
      datagram_count: plan.datagrams().length(),
      expected_wkc,
      input_snapshot_digest: None,
      output_snapshot_digest: None,
      output_generation: None,
    },
    sdo_od: {
      state: @workbench_api.EtherCatNotObserved,
      device_count: devices.length(),
      coe_device_count: devices
      .filter(device => device.mailbox().coe())
      .length(),
      complete_access_device_count: devices
      .filter(device => device.mailbox().complete_access())
      .length(),
      sdo_info_device_count: devices
      .filter(device => device.mailbox().sdo_info())
      .length(),
      pending_request_count: 0,
      retained_result_count: 0,
    },
    diagnostics: {
      state: @workbench_api.EtherCatNotObserved,
      expected_wkc,
      observed_wkc: None,
      wkc_mismatch_count: 0,
      al_error_count: 0,
      last_failure: None,
    },
    dc_timing: {
      state: @workbench_api.EtherCatNotObserved,
      mode: moonecat_dc_mode_label(dc.mode()),
      cycle_time_ns: plan.cycle_time_ns(),
      cycle_deadline_ns: plan.cycle_deadline_ns(),
      reference_position: dc.reference_position(),
      lock_threshold_ns: dc.lock_threshold_ns(),
      register_lock_observed: false,
      wire_timing_verified: false,
      clock_conversion_verified: false,
    },
    capture_evidence: {
      state: @workbench_api.EtherCatNotObserved,
      trace_digest: None,
      capture_digest: None,
      evidence_bundle_digest: None,
      loss_count: 0,
      verified_scopes: [],
    },
    actions: moonecat_workbench_actions(operation),
  }
}

///|
fn moonecat_full_run_workbench_action(
  composition : MoonEcatFullRunProjectComposition,
  request : @workbench_api.EtherCatActionRequest,
  active_project_revision_digest : String,
  admission : @workbench_api.ProductionAdmissionReadModel,
) -> @workbench_api.EtherCatActionResponse {
  let surface = moonecat_full_run_workbench_read_model(composition)
  let advertised = surface.actions.filter(item => item.action == request.action)
  let action_enabled = match advertised {
    [item] => item.enabled
    _ => false
  }
  let admission_matches = admission.available &&
    admission.status == "admitted" &&
    admission.provider_operation_id == Some(surface.run_control.operation_id) &&
    admission.target_identity == Some(surface.target_identity) &&
    admission.grant
    .map(grant => {
      grant.runnable_digest == surface.runnable_digest &&
      grant.operation == surface.run_control.operation_id
    })
    .unwrap_or(false)
  let permit_matches = admission.permit
    .map(permit => {
      permit.consumed &&
      request.permit_digest
      .map(digest => digest == permit.permit_digest)
      .unwrap_or(false)
    })
    .unwrap_or(false)
  let grant_matches = admission.grant
    .map(grant => {
      request.grant_digest
      .map(digest => digest == grant.grant_digest)
      .unwrap_or(false)
    })
    .unwrap_or(false)
  let gates : Array[@workbench_api.EtherCatActionGateView] = [
    {
      gate: "project-revision",
      passed: request.expected_project_revision_digest ==
      surface.project_revision_digest,
      detail: "request must pin the exact configured ProjectRevisionRecord",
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
      detail: "request must pin the fixed deployment target identity",
    },
    {
      gate: "active-project",
      passed: active_project_revision_digest == surface.project_revision_digest,
      detail: "the registered full-run revision must be the active Workbench project",
    },
    {
      gate: "action-registration",
      passed: action_enabled,
      detail: "R3 exposes typed intent but no effectful producer registration",
    },
    {
      gate: "production-admission",
      passed: admission_matches,
      detail: "trusted headless admission must match operation, runnable and target",
    },
    {
      gate: "permit",
      passed: admission_matches && permit_matches,
      detail: "request permit must match the trusted consumed production permit",
    },
    {
      gate: "grant",
      passed: admission_matches && grant_matches,
      detail: "request grant must match the trusted production assurance grant",
    },
    {
      gate: "provider-session",
      passed: false,
      detail: "no caller-owned running LinkSession/MainDevice session is active",
    },
  ]
  {
    schema: "isochronon.workbench.ethercat-action-response.v1",
    request_id: request.request_id,
    action: request.action,
    disposition: @workbench_api.EtherCatActionBlocked,
    executed: false,
    session_id: None,
    artifact_digest: None,
    gates,
    detail: "EtherCAT action blocked before side effects; full-run producer and fresh admission are not active",
  }
}

///|
fn moonecat_workbench_actions(
  operation : @isochronon_provider.ProductionOperationContract,
) -> Array[@workbench_api.EtherCatActionView] {
  let full_effects = operation.effects().map(effect => effect.label())
  [
    moonecat_blocked_action(
      @workbench_api.EtherCatInspectBus,
      ["open-external-interface", "transmit-external-data"],
      "network observation requires a running provider inspection session",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatPreviewCommissioning,
      [],
      "online Configuration Function is not selected",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatActivateCommissioning,
      ["mutate-volatile-external-state"],
      "commissioning changes require preview and a new activated revision",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatStartRun,
      full_effects,
      "fresh permit, grant, output authority and provider session are missing",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatVerifyRun,
      full_effects,
      "exact verification project and server-owned launch are not installed",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatStopRun,
      ["mutate-volatile-external-state"],
      "no final MainDevice session is active",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatObservePdo,
      ["transmit-external-data"],
      "no complete cyclic PDO snapshot has been published",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatSubmitPdoOutput,
      full_effects,
      "no output authority or active cycle-boundary producer exists",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatReadSdo,
      ["transmit-external-data"],
      "no active Base CoE application session exists",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatWriteSdo,
      ["mutate-volatile-external-state", "transmit-external-data"],
      "no typed write operation/effect admission exists",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatBrowseOd,
      ["transmit-external-data"],
      "no online SDO Info observation exists",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatRefreshDiagnostics,
      ["transmit-external-data"],
      "no active network observation session exists",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatObserveDcTiming,
      ["transmit-external-data"],
      "no hardware timestamp or DC lock observation exists",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatStartCapture,
      ["open-external-interface"],
      "capture requires an admitted provider run",
    ),
    moonecat_blocked_action(
      @workbench_api.EtherCatStopCapture,
      ["open-external-interface"],
      "no capture process is active",
    ),
  ]
}

///|
fn moonecat_blocked_action(
  action : @workbench_api.EtherCatActionKind,
  required_effects : Array[String],
  reason : String,
) -> @workbench_api.EtherCatActionView {
  { action, enabled: false, required_effects, blocked_reason: Some(reason) }
}

///|
fn moonecat_dc_mode_label(mode : @network_plan.EtherCatClockMode) -> String {
  match mode {
    @network_plan.FreeRun => "free-run"
    @network_plan.DistributedClock => "distributed-clock"
  }
}

///|
fn moonecat_unique_strings(values : Array[String]) -> Array[String] {
  let result : Array[String] = []
  for value in values {
    if !result.contains(value) {
      result.push(value)
    }
  }
  result
}
