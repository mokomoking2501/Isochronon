///|
test "no-live full-run fixture CLI report spans every pre-run mode" {
  for mode in [@model.Simulation, Replay, Fault, Native] {
    let report = try! run_moonecat_full_run_fixture(mode)
    @debug.assert_eq(report.mode(), mode)
    @debug.assert_eq(report.terminal(), "completed")
    @debug.assert_eq(
      report.session_id().contains(report.program_digest()),
      true,
    )
    @debug.assert_eq(report.program_digest().length(), 64)
    @debug.assert_eq(report.run_configuration_digest().length(), 64)
    @debug.assert_eq(report.permit_digest().length(), 64)
    @debug.assert_eq(report.cycle_count(), 8)
    @debug.assert_eq(report.assessment_count(), 5)
    @debug.assert_eq(report.link_terminal(), true)
    @debug.assert_eq(report.bundle_digest().length(), 64)
    @debug.assert_eq(report.provider_artifact_digest().length(), 64)
    @debug.assert_eq(report.trace_artifact_digest().length(), 64)
    assert_true(report.lifecycle_log().contains("capture-finish"))
    assert_true(report.lifecycle_log().contains("lease-release"))
    assert_true(report.text().contains("program=" + report.program_digest()))
    assert_true(
      report.text().contains("config=" + report.run_configuration_digest()),
    )
    assert_true(report.text().contains("permit=" + report.permit_digest()))
    assert_true(report.text().contains("live_connected=false"))
    assert_true(report.text().contains("runtime_verified=false"))
    assert_true(report.text().contains("physical_output_verified=false"))
    assert_true(report.text().contains("wire_timing_verified=false"))
  }
}
