///|
test "generic fabric load profile runs and replays deterministically" {
  let profile : @sim.FabricLoadProfile = {
    name: "generic-load",
    flows: [
      {
        flow_id: 1,
        source: @core.EndpointId(1),
        target: @core.EndpointId(2),
        label: "cyclic",
        frame_size_octets: 64,
        period_ns: 1_000_000L,
        load_class: @sim.RealtimeCyclicLoad,
      },
      {
        flow_id: 2,
        source: @core.EndpointId(2),
        target: @core.EndpointId(1),
        label: "background",
        frame_size_octets: 96,
        period_ns: 100_000_000L,
        load_class: @sim.BackgroundBestEffortLoad,
      },
      {
        flow_id: 3,
        source: @core.EndpointId(0),
        target: @core.EndpointId(0),
        label: "placeholder",
        frame_size_octets: 0,
        period_ns: 0L,
        load_class: @sim.PlaceholderLoad,
      },
    ],
    load_semantics: "deterministic fixture",
    complete_switched_fabric: false,
    live_measurement_evidence: false,
  }
  let run = @sim.run_fabric_load_profile(profile, seed=602)
  assert_true(run.passes())
  assert_eq(run.realtime_event_count, 2)
  assert_eq(run.background_event_count, 1)
  assert_eq(run.placeholder_event_count, 1)
  let report = @sim.fabric_load_profile_report(profile, seed=603)
  assert_true(report.passes_offline_boundary())
  assert_eq(
    @sim.fabric_load_trace_fixture(profile, seed=603).len(),
    report.trace_event_count,
  )
}
