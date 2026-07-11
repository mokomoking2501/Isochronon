///|
test "commissioning fixture reports offline plan evidence" {
  let report = iso_project_commissioning_fixture()
  assert_true(report.passes_offline_acceptance())
  assert_eq(report.profile_count, 4)
  assert_true(report.has_kind(RunPlanDigest))
  assert_true(report.has_kind(TraceDigestEvidence))
  assert_true(report.has_kind(ObserverVerdict))
  assert_true(report.has_kind(RecordingArtifact))
  assert_true(report.has_kind(WasmTimelineArtifact))
  assert_eq(report.timeline_artifact_slot_count, 2)
  assert_false(report.live_execution_attempted)
  assert_false(report.pcap_tshark_evidence)
  assert_false(report.device_interop_evidence)
  assert_false(report.certification_evidence)
  assert_false(report.bottom_layer_operator_acceptance_present)
  assert_false(report.passes_operator_handoff_acceptance())
  assert_true(report.has_kind(BottomLayerOperatorAcceptanceEvidence))
  assert_true(
    report
    .to_text()
    .contains("kind=bottom-layer-operator-acceptance|status=missing"),
  )
}

///|
test "commissioning report keeps observer verdict missing" {
  let report = iso_project_commissioning_fixture()
  assert_true(report.missing_count > 0)
  assert_true(
    report.evidence_slots.any(fn(slot) {
      slot.kind == ObserverVerdict &&
      slot.status == Missing &&
      slot.route.contains("observer.")
    }),
  )
  let text = report.to_text()
  assert_true(text.contains("kind=observer-verdict|status=missing"))
}

///|
test "commissioning report links live blockers explicitly" {
  let report = iso_project_commissioning_fixture()
  assert_true(report.blocked_count >= 4)
  assert_true(
    report.blocker_count("D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED") >= 2,
  )
  assert_true(report.blocker_count("W5V-PROFINET-LIVE-ART-NETLOAD-LOCKED") >= 2)
  let text = report.to_text()
  assert_true(text.contains("kind=live-nic-evidence|status=blocked"))
  assert_true(text.contains("kind=pcap-tshark-evidence|status=blocked"))
  assert_true(text.contains("kind=certification-evidence|status=blocked"))
  assert_true(text.contains("kind=real-device-interop-evidence|status=blocked"))
}

///|
test "commissioning report text is deterministic" {
  let first = iso_project_commissioning_fixture(seed=57)
  let second = iso_project_commissioning_fixture(seed=57)
  let other = iso_project_commissioning_fixture(seed=58)
  assert_true(first == second)
  assert_eq(first.to_text(), second.to_text())
  assert_not_eq(first.plan_digest_state, other.plan_digest_state)
  assert_true(
    first.to_text().contains("schema=isoproject.commissioning-report.v1"),
  )
  assert_true(first.to_text().contains("plan_digest_state="))
  assert_true(first.to_text().contains("record.trace-digest"))
  assert_true(first.to_text().contains("lockwire.wasm.timeline-viewer.v1"))
  assert_true(
    first.to_text().contains("bottom_layer_operator_acceptance_present=false"),
  )
}

///|
test "commissioning report accepts attached bottom-layer operator gate" {
  let report = iso_project_commissioning_fixture()
  let original_missing_count = report.missing_count
  let original_operator_slot_count = count_operator_acceptance_slots(report)
  let with_gate = report.with_bottom_layer_operator_acceptance(
    passing_bottom_layer_operator_acceptance_report(),
  )
  assert_true(with_gate.passes_offline_acceptance())
  assert_true(with_gate.passes_operator_handoff_acceptance())
  assert_true(with_gate.bottom_layer_operator_acceptance_present)
  assert_true(with_gate.bottom_layer_operator_acceptance_passed)
  assert_eq(with_gate.bottom_layer_operator_acceptance_failure_count, 0)
  assert_eq(
    with_gate.missing_count,
    original_missing_count - original_operator_slot_count,
  )
  assert_true(with_gate.has_kind(BottomLayerOperatorAcceptanceEvidence))
  assert_true(
    with_gate
    .to_text()
    .contains("kind=bottom-layer-operator-acceptance|status=present"),
  )
}

///|
test "commissioning report replaces bottom-layer operator gate slot" {
  let report = iso_project_commissioning_fixture()
  let failed = report.with_bottom_layer_operator_acceptance(
    failed_bottom_layer_operator_acceptance_report(),
  )
  let replaced = failed.with_bottom_layer_operator_acceptance(
    passing_bottom_layer_operator_acceptance_report(),
  )
  assert_true(replaced.passes_operator_handoff_acceptance())
  assert_eq(count_operator_acceptance_slots(replaced), 1)
  assert_eq(replaced.bottom_layer_operator_acceptance_failure_count, 0)
  assert_true(
    replaced
    .to_text()
    .contains("kind=bottom-layer-operator-acceptance|status=present"),
  )
}

///|
test "commissioning report blocks failed bottom-layer operator gate" {
  let report = iso_project_commissioning_fixture()
  let with_gate = report.with_bottom_layer_operator_acceptance(
    failed_bottom_layer_operator_acceptance_report(),
  )
  assert_true(with_gate.passes_offline_acceptance())
  assert_false(with_gate.passes_operator_handoff_acceptance())
  assert_true(with_gate.bottom_layer_operator_acceptance_present)
  assert_false(with_gate.bottom_layer_operator_acceptance_passed)
  assert_true(with_gate.bottom_layer_operator_acceptance_failure_count > 0)
  assert_true(with_gate.has_kind(BottomLayerOperatorAcceptanceEvidence))
  assert_true(
    with_gate
    .to_text()
    .contains("kind=bottom-layer-operator-acceptance|status=blocked"),
  )
  assert_true(with_gate.to_text().contains("D77-MBT-EVIDENCE-TEST-MIGRATION"))
}

///|
test "commissioning report preserves detailed operator gate failure count" {
  let report = iso_project_commissioning_fixture()
  let with_gate = report.with_bottom_layer_operator_acceptance({
    ..passing_bottom_layer_operator_acceptance_report(),
    passed_gate_count: 1,
    failed_gate_count: 1,
    provider_operator_package_failure_count: 5,
  })
  assert_false(with_gate.passes_operator_handoff_acceptance())
  assert_eq(with_gate.bottom_layer_operator_acceptance_failure_count, 6)
}

///|
test "commissioning report preserves bottom-layer chain detail failure count" {
  let report = iso_project_commissioning_fixture()
  let with_gate = report.with_bottom_layer_operator_acceptance({
    ..passing_bottom_layer_operator_acceptance_report(),
    failed_gate_count: 1,
    bottom_layer_acceptance_failure_count: 1,
    bottom_layer_chain_command_flow_failure_count: 1,
    bottom_layer_chain_artifact_intake_failure_count: 1,
    bottom_layer_chain_provider_composition_failure_count: 1,
    bottom_layer_chain_pcap_tshark_failure_count: 1,
  })
  assert_false(with_gate.passes_operator_handoff_acceptance())
  assert_eq(with_gate.bottom_layer_operator_acceptance_failure_count, 6)
}

///|
test "real linux profile stays no-live and blocked" {
  let project = @project.IsoProject::make(
    id="iso.real.report",
    name="Real report boundary",
    device_tree=@project.DeviceTree::make(root_id="cell-0", devices=[
      @project.DeviceNode::make(
        id="cell-0",
        label="Real cell",
        family="linux-host",
        provider_slot="moonecat-provider",
        runtime_target="real-linux",
        capabilities=@project.LinkCapabilityVector::make(
          single_initiator=true,
          bounded_delay=true,
          total_order_delivery=true,
          partition_possible=false,
          clock_sync=@project.Physical,
        ),
      ),
    ]),
    applications=[
      @project.Application::make(
        id="real-app",
        label="Real application",
        device_id="cell-0",
        task_ids=["real-task"],
        object_set_assets=["axis-object-contracts"],
        protocol_session_assets=["cia402-enable-fault-reset"],
        library_assets=["fieldbus-core-cia402"],
      ),
    ],
    tasks=[
      @project.TaskConfig::make(
        id="real-task",
        runtime_profile_id="real-linux",
        period_ns=1_000_000L,
      ),
    ],
    libraries=@project.iso_project_library_registry_fixture(),
    runtime_profiles=[
      @project.RuntimeProfile::make(
        id="real-linux",
        kind=@project.RealLinux,
        lockwire_backend="linux-native",
        trace_route="trace.real-linux",
        evidence_policy="live-required",
        live_io_required=true,
      ),
    ],
  )
  let report = iso_project_commissioning_report_for_project(project)
  assert_true(report.no_live_io)
  assert_false(report.live_execution_attempted)
  assert_true(report.passes_offline_acceptance())
  assert_true(report.to_text().contains("live.pcap.tshark-oracle"))
}

///|
fn passing_bottom_layer_operator_acceptance_report() -> @operator.BottomLayerOperatorAcceptancePolicyReport {
  {
    schema: @operator.bottom_layer_operator_acceptance_policy_schema(),
    required_gate_count: 2,
    passed_gate_count: 2,
    failed_gate_count: 0,
    bottom_layer_acceptance_failure_count: 0,
    bottom_layer_script_migration_failure_count: 0,
    bottom_layer_runner_failure_count: 0,
    bottom_layer_live_chain_failure_count: 0,
    bottom_layer_chain_command_flow_failure_count: 0,
    bottom_layer_chain_artifact_intake_failure_count: 0,
    bottom_layer_chain_provider_composition_failure_count: 0,
    bottom_layer_chain_pcap_tshark_failure_count: 0,
    provider_operator_package_failure_count: 0,
    provider_catalog_failure_count: 0,
    provider_handoff_failure_count: 0,
    provider_cli_coverage_failure_count: 0,
    execution_boundary_failure_count: 0,
    live_evidence_claim_count: 0,
    replaces_script_execution: false,
    replaces_file_reading: false,
    replaces_file_sha256: false,
    replaces_external_tooling: false,
    replaces_cross_file_digest: false,
    replaces_stdout_pass_tokens: false,
    replaces_tshark_oracle: false,
    live_io_evidence: false,
  }
}

///|
fn failed_bottom_layer_operator_acceptance_report() -> @operator.BottomLayerOperatorAcceptancePolicyReport {
  {
    ..passing_bottom_layer_operator_acceptance_report(),
    passed_gate_count: 1,
    failed_gate_count: 1,
    provider_operator_package_failure_count: 1,
    provider_handoff_failure_count: 1,
    provider_cli_coverage_failure_count: 0,
  }
}

///|
fn count_operator_acceptance_slots(report : CommissioningReport) -> Int {
  let mut count = 0
  for slot in report.evidence_slots {
    if slot.kind == BottomLayerOperatorAcceptanceEvidence {
      count += 1
    }
  }
  count
}
