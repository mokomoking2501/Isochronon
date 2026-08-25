///|
fn digest_a() -> String {
  "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
}

///|
fn digest_b() -> String {
  "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
}

///|
fn digest_c() -> String {
  "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
}

///|
fn digest_d() -> String {
  "dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
}

///|
fn digest_e() -> String {
  "eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee"
}

///|
fn digest_f() -> String {
  "ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff"
}

///|
fn digest_g() -> String {
  "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
}

///|
fn project_fixture() -> @api.ProjectReadModel {
  {
    schema: "isochronon.workbench.project.v1",
    project_id: "external-project",
    project_name: "External Typed Client Project",
    revision: 7L,
    document_digest: digest_a(),
    inspection_digest: digest_b(),
    activated_digest: digest_c(),
    runnable_digest: Some(digest_d()),
    preset_id: "selected",
    plan_digest: digest_e(),
    composition_digest: digest_f(),
    activation_state: @api.ProjectRunnable,
    assignments: [
      {
        deployment_id: "motion-on-axis",
        task_binding_id: "motion-cycle-binding",
        protocol_role_binding_id: "ethercat-controller",
        provider_id: "provider.moonecat",
        runner_id: "runner.moonecat",
        backend_id: "composition.sim",
      },
      {
        deployment_id: "io-on-device",
        task_binding_id: "io-cycle-binding",
        protocol_role_binding_id: "profinet-controller",
        provider_id: "provider.profinet",
        runner_id: "runner.profinet",
        backend_id: "composition.sim",
      },
    ],
    rejection_messages: [],
  }
}

///|
fn run_fixture() -> @api.RunReadModel {
  {
    schema: "isochronon.workbench.run.v1",
    state: @api.RunCompleted,
    session_id: Some("external-session"),
    runnable_digest: Some(digest_d()),
    composition_digest: digest_f(),
    assignment_count: 2,
    completed_assignment_count: 2,
    next_cursor: 4L,
    retained_from: 1L,
    dropped_before_cursor: 0,
    events: [
      {
        sequence: 1L,
        kind: "provider-stopped",
        provider_id: Some("provider.moonecat"),
        detail: "committed",
        terminal: false,
      },
      {
        sequence: 2L,
        kind: "provider-stopped",
        provider_id: Some("provider.profinet"),
        detail: "committed",
        terminal: false,
      },
      {
        sequence: 3L,
        kind: "session-completed",
        provider_id: None,
        detail: "terminal artifact committed",
        terminal: true,
      },
    ],
    terminal_artifact_digest: Some(digest_g()),
    failure: None,
  }
}

///|
fn provider_contribution(
  provider_id : String,
  manifest_id : String,
  runner_id : String,
  deployment_id : String,
  task_binding_id : String,
  protocol_role_binding_id : String,
  trace_digest : String,
) -> @api.ProviderContributionView {
  {
    provider_id,
    manifest_id,
    manifest_revision: 1,
    manifest_digest: digest_b(),
    provider_bundle_digest: digest_c(),
    runner_id,
    deployment_id,
    task_binding_id,
    protocol_role_binding_id,
    project_backend_id: "composition.sim",
    lockwire_backend_id: "composition.sim",
    run_configuration_digest: digest_e(),
    runnable_digest: digest_d(),
    plan_digest: digest_e(),
    poll_count: 1,
    trace_digest,
    trace_event_count: 1,
    trace_terminal: "committed",
    trace_loss_count: 0,
  }
}

///|
fn artifact_fixture() -> @api.ArtifactReadModel {
  {
    schema: "isochronon.workbench.artifact.v2",
    available: true,
    artifact_digest: Some(digest_g()),
    session_id: Some("external-session"),
    runnable_digest: Some(digest_d()),
    composition_digest: digest_f(),
    terminal_kind: Some("completed"),
    complete: true,
    provider_contributions: [
      provider_contribution(
        "provider.moonecat",
        "manifest.moonecat",
        "runner.moonecat",
        "motion-on-axis",
        "motion-cycle-binding",
        "ethercat-controller",
        digest_a(),
      ),
      provider_contribution(
        "provider.profinet",
        "manifest.profinet",
        "runner.profinet",
        "io-on-device",
        "io-cycle-binding",
        "profinet-controller",
        digest_b(),
      ),
    ],
    conformance_verdicts: [
      {
        provider_id: "provider.moonecat",
        protocol_id: "protocol.cia402",
        status: "pass",
        passes: true,
        trace_digest: digest_a(),
        evidence_count: 1,
        violation_count: 0,
      },
      {
        provider_id: "provider.profinet",
        protocol_id: "protocol.profinet-offline",
        status: "pass",
        passes: true,
        trace_digest: digest_b(),
        evidence_count: 1,
        violation_count: 0,
      },
    ],
    report: Some({
      summary: "2 provider contributions passed conformance",
      provider_count: 2,
      passing_conformance_count: 2,
      failing_conformance_count: 0,
      trace_event_count: 2,
      loss_count: 0,
    }),
    timeline: Some({
      event_count: 2,
      items: [
        {
          provider_id: "provider.moonecat",
          trace_digest: digest_a(),
          event_id: 1L,
          at_ns: 10L,
          kind: "TxSubmitted",
          direction: "tx",
          detail: "MoonECAT fixture event",
        },
        {
          provider_id: "provider.profinet",
          trace_digest: digest_b(),
          event_id: 1L,
          at_ns: 20L,
          kind: "RxObserved",
          direction: "rx",
          detail: "PROFINET fixture event",
        },
      ],
    }),
    assurance: Some({ assessments: [], claims: [], grants: [], permit: None }),
  }
}

///|
fn host_fixture() -> @api.HostReadModel {
  {
    schema: "isochronon.workbench.host.v2",
    service: "workbench-server",
    composition_generation: 1L,
    composition_digest: digest_f(),
    provider_catalog_digest: digest_e(),
    provider_count: 3,
    backend_count: 1,
    providers: [
      {
        provider_id: "provider.moonecat",
        runner_ids: ["runner.moonecat"],
        selected_by_project: true,
      },
      {
        provider_id: "provider.profinet",
        runner_ids: ["runner.profinet"],
        selected_by_project: true,
      },
      {
        provider_id: "provider.modbus",
        runner_ids: ["runner.modbus"],
        selected_by_project: false,
      },
    ],
    listener_bound: false,
  }
}

///|
fn start_fixture() -> @api.StartRunRequest {
  {
    schema: "isochronon.workbench.start-run.v1",
    session_id: "external-session",
    expected_activated_digest: digest_c(),
  }
}

///|
fn poll_fixture() -> @api.PollRunRequest {
  { schema: "isochronon.workbench.poll-run.v1", session_id: "external-session" }
}

///|
fn cancel_fixture() -> @api.CancelRunRequest {
  {
    schema: "isochronon.workbench.cancel-run.v1",
    session_id: "external-session",
    reason: "external operator cancellation",
  }
}

///|
fn replace_fixture() -> @api.ReplaceProjectRequest {
  {
    schema: "isochronon.workbench.replace-project.v1",
    expected_revision: 7L,
    preset_id: "selected",
    canonical_project_document: "{\"project_id\":\"external-project\"}",
  }
}

///|
fn ethercat_actions_fixture() -> Array[@api.EtherCatActionView] {
  let kinds = [
    @api.EtherCatInspectBus,
    @api.EtherCatPreviewCommissioning,
    @api.EtherCatActivateCommissioning,
    @api.EtherCatStartRun,
    @api.EtherCatStopRun,
    @api.EtherCatObservePdo,
    @api.EtherCatSubmitPdoOutput,
    @api.EtherCatReadSdo,
    @api.EtherCatWriteSdo,
    @api.EtherCatBrowseOd,
    @api.EtherCatRefreshDiagnostics,
    @api.EtherCatObserveDcTiming,
    @api.EtherCatStartCapture,
    @api.EtherCatStopCapture,
  ]
  kinds.map(action => {
    action,
    enabled: false,
    required_effects: ["transmit-external-data"],
    blocked_reason: Some("external client observes an offline-only projection"),
  })
}

///|
fn ethercat_fixture() -> @api.EtherCatWorkbenchReadModel {
  {
    schema: "isochronon.workbench.ethercat.v1",
    provider_id: "moonecat",
    project_revision_digest: digest_a(),
    runnable_digest: digest_b(),
    composition_digest: digest_c(),
    network_plan_digest: digest_d(),
    target_identity: "windows-npcap.i226v-2",
    active_project_selected: false,
    bus_topology: {
      state: @api.EtherCatConfigured,
      bus_id: "ethercat-main",
      expected_topology_digest: digest_e(),
      observed_topology_digest: None,
      devices: [
        {
          device_node_id: "drive/1",
          physical_position: 0,
          configured_station_address: 0x1001U,
          profile_digest: digest_f(),
          mapping_digest: digest_g(),
        },
      ],
    },
    profile_mapping: {
      state: @api.EtherCatConfigured,
      devices: [
        {
          device_node_id: "drive/1",
          profile_digest: digest_f(),
          mapping_digest: digest_g(),
          input_byte_offset: 25,
          input_byte_length: 21,
          output_byte_offset: 0,
          output_byte_length: 25,
          pdo_mapping_count: 2,
        },
      ],
      application_input_octets: 21,
      application_output_octets: 25,
    },
    commissioning: {
      state: @api.EtherCatConfigured,
      eni_digest: digest_f(),
      project_revision_digest: digest_a(),
      network_plan_digest: digest_d(),
      pdo_download_mode: "assignment-and-configuration",
      change_requires_new_revision: true,
      online_configuration_supported: false,
    },
    run_control: {
      state: @api.EtherCatBlocked,
      operation_id: "moonecat.run-cyclic",
      operation_revision: 4,
      operation_digest: digest_g(),
      result_schema_id: "moonecat.run-cyclic-result.v4",
      effects: ["drive-physical-output", "transmit-external-data"],
      selected_mode: "native",
      runnable_digest: digest_b(),
      session_id: None,
      permit_digest: None,
      grant_digest: None,
    },
    pdo: {
      state: @api.EtherCatNotObserved,
      input_octets: 21,
      output_octets: 25,
      datagram_count: 2,
      expected_wkc: 2,
      input_snapshot_digest: None,
      output_snapshot_digest: None,
      output_generation: None,
    },
    sdo_od: {
      state: @api.EtherCatNotObserved,
      device_count: 1,
      coe_device_count: 1,
      complete_access_device_count: 1,
      sdo_info_device_count: 1,
      pending_request_count: 0,
      retained_result_count: 0,
    },
    diagnostics: {
      state: @api.EtherCatNotObserved,
      expected_wkc: 2,
      observed_wkc: None,
      wkc_mismatch_count: 0,
      al_error_count: 0,
      last_failure: None,
    },
    dc_timing: {
      state: @api.EtherCatNotObserved,
      mode: "free-run",
      cycle_time_ns: 4_000_000L,
      cycle_deadline_ns: 2_000_000L,
      reference_position: None,
      lock_threshold_ns: 0U,
      register_lock_observed: false,
      wire_timing_verified: false,
      clock_conversion_verified: false,
    },
    capture_evidence: {
      state: @api.EtherCatNotObserved,
      trace_digest: None,
      capture_digest: None,
      evidence_bundle_digest: None,
      loss_count: 0,
      verified_scopes: [],
    },
    actions: ethercat_actions_fixture(),
  }
}

///|
fn ethercat_start_fixture() -> @api.EtherCatActionRequest {
  {
    schema: "isochronon.workbench.ethercat-action.v1",
    request_id: "external-ethercat-start",
    action: @api.EtherCatStartRun,
    expected_project_revision_digest: digest_a(),
    expected_runnable_digest: digest_b(),
    expected_operation_digest: digest_g(),
    target_identity: "windows-npcap.i226v-2",
    device_node_id: None,
    object_index: None,
    object_subindex: None,
    input_digest: None,
    permit_digest: None,
    grant_digest: None,
  }
}

///|
fn ethercat_blocked_fixture() -> @api.EtherCatActionResponse {
  {
    schema: "isochronon.workbench.ethercat-action-response.v1",
    request_id: "external-ethercat-start",
    action: @api.EtherCatStartRun,
    disposition: @api.EtherCatActionBlocked,
    executed: false,
    session_id: None,
    artifact_digest: None,
    gates: [
      { gate: "revision", passed: true, detail: "exact revision" },
      { gate: "provider-session", passed: false, detail: "not connected" },
    ],
    detail: "provider session is not active",
  }
}
