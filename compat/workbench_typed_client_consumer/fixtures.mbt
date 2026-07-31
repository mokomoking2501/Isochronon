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
    schema: "isochronon.workbench.artifact.v1",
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
    evidence: Some({
      highest_level: "contract-tested",
      items: [
        {
          provider_id: "provider.moonecat",
          level: "contract-tested",
          trace_digest: digest_a(),
          conformance_status: "pass",
          device_verified: false,
          live_evidence: false,
        },
        {
          provider_id: "provider.profinet",
          level: "contract-tested",
          trace_digest: digest_b(),
          conformance_status: "pass",
          device_verified: false,
          live_evidence: false,
        },
      ],
      opens_nic: false,
      device_connected: false,
      pcap_verified: false,
      tshark_verified: false,
      ieee_802_1as_verified: false,
      live_evidence_claim: false,
    }),
  }
}

///|
fn host_fixture() -> @api.HostReadModel {
  {
    schema: "isochronon.workbench.host.v1",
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
    opens_nic: false,
    device_connected: false,
    pcap_verified: false,
    tshark_verified: false,
    ieee_802_1as_verified: false,
    live_evidence_claim: false,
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
