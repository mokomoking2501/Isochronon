///|
test "moonecat medium evidence adapter consumes report and mc1d artifact" {
  let report = @moonecat_medium_evidence_adapter.moonecat_medium_evidence_adapter_report(
    provider_style_report(),
  )
  assert_true(report.passes())
  assert_eq(report.provider_id, "moonecat.runtime.simulation")
  assert_eq(report.provider_kind, "mock-replay-simulation")
  assert_eq(report.section_count, 6)
  assert_true(report.covers_sixpack)
  assert_true(!report.live_claimed)
  assert_true(report.read_only)
  assert_eq(report.trace_event_count, 6)
  assert_eq(report.object_checked_events, 6)
  assert_eq(report.protocol_matched_steps, 6)
  assert_eq(
    report.runtime_envelope_artifact_ref,
    "runtime-envelope-oracle-evidence-v1",
  )
  assert_eq(report.oracle_artifact_ref, "NicEventLog::to_ndjson_with_header")
}

///|
test "moonecat medium evidence report maps to stable trace labels" {
  let source = provider_style_report()
  let trace = @moonecat_medium_evidence_adapter.moonecat_medium_evidence_trace(
    source,
  )
  assert_eq(trace.len(), 6)
  assert_eq(trace.events[0].label, "medium.transport")
  assert_eq(trace.events[1].label, "node.model")
  assert_eq(trace.events[2].label, "object.binding")
  assert_eq(trace.events[3].label, "runtime.envelope")
  assert_eq(trace.events[4].label, "oracle.artifact")
  assert_eq(trace.events[5].label, "profile.protocol")
  assert_eq(
    trace.events[0].medium_id,
    @moonecat_medium_evidence_adapter.moonecat_medium_evidence_medium_id(),
  )
  assert_eq(trace.events[0].node_id, "isochronon-adapter")
  assert_true(trace.events[0].direction == @trace.Rx)
  assert_true(trace.events[4].payload_digest is Some(_))
}

///|
test "moonecat medium evidence monitor input passes object and protocol monitors" {
  let source = provider_style_report()
  let input = @moonecat_medium_evidence_adapter.moonecat_medium_evidence_monitor_input(
    source,
  )
  assert_true(input.registry.lint().passes())
  let object_report = input.object_report()
  assert_true(object_report.passes())
  assert_eq(object_report.checked_events, 6)
  let conformance = input.conformance_report()
  assert_true(conformance.passes())
  assert_eq(conformance.checked_events, 6)
  assert_eq(conformance.matched_steps, 6)
  assert_true(conformance.first_failure is None)
}

///|
test "moonecat runtime envelope oracle report remains offline evidence" {
  let runtime_oracle = @moonecat_medium_evidence_adapter.moonecat_runtime_envelope_oracle_report()
  assert_true(runtime_oracle.covers_required_mc1d())
  assert_true(!runtime_oracle.live_claimed)
  assert_true(!runtime_oracle.envelope.live_claimed)
  assert_true(!runtime_oracle.oracle.live_claimed)
  assert_true(!runtime_oracle.oracle.external_tool_required)
}

///|
fn provider_style_report() -> @medium_evidence.MediumEvidenceReport {
  let envelope_oracle = @moonecat_medium_evidence_adapter.moonecat_runtime_envelope_oracle_report()
  @medium_evidence.MediumEvidenceReport::make(
    report_version="medium-sixpack-evidence-v1",
    provider_id="moonecat.runtime.simulation",
    provider_kind="mock-replay-simulation",
    live_claimed=false,
    sections=[
      @medium_evidence.MediumEvidenceSection::make(
        stage=@medium_evidence.MediumTransport,
        title="EtherCAT medium transport",
        source="protocol + hal/mock/VirtualBus",
        summary="adapter test fixture for medium transport evidence",
        boundary=@medium_evidence.MockSimulation,
      ),
      @medium_evidence.MediumEvidenceSection::make(
        stage=@medium_evidence.NodeModel,
        title="Virtual slave node model",
        source="hal/mock/VirtualSlaveTemplate + runtime configuration",
        summary="adapter test fixture for node model evidence",
        boundary=@medium_evidence.MockSimulation,
      ),
      @medium_evidence.MediumEvidenceSection::make(
        stage=@medium_evidence.ObjectBinding,
        title="CoE/PDO object evidence",
        source="mailbox SII/PDO parser + runtime startup preparation",
        summary="adapter test fixture for object binding evidence",
        boundary=@medium_evidence.StaticSchema,
      ),
      envelope_oracle.to_runtime_envelope_section(),
      envelope_oracle.to_oracle_artifact_section(),
      @medium_evidence.MediumEvidenceSection::make(
        stage=@medium_evidence.ProfileProtocol,
        title="ESM/CoE/DS402 profile sequence",
        source="runtime startup plan + protocol ESM + mailbox CoE",
        summary="adapter test fixture for profile protocol evidence",
        boundary=@medium_evidence.StaticSchema,
        artifact_ref="startup_mailbox_commands",
      ),
    ],
  )
}
