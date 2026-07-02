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
