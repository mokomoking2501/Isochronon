///|
test "profinet rt load profile describes background and placeholder flows" {
  let profile = @sim.profinet_rt_load_profile(seed=601)
  assert_eq(profile.flows.length(), 4)
  assert_true(profile.background_load_enabled())
  assert_true(profile.declared_fixture_octets() > 0)
  assert_true(sim_profile_has_class(profile, @sim.ProfinetRtLoad))
  assert_true(sim_profile_has_class(profile, @sim.BackgroundBestEffortLoad))
  assert_true(sim_profile_has_class(profile, @sim.AcyclicRecordLoad))
  assert_true(sim_profile_has_class(profile, @sim.NetloadPlaceholderLoad))
  assert_true(!profile.complete_switched_fabric)
  assert_true(!profile.real_netload_evidence)
  assert_true(!profile.art_pi_certification_evidence)
}

///|
test "profinet rt load run appends deterministic trace events to k1 baseline" {
  let run = @sim.run_profinet_rt_load_profile(seed=602)
  assert_true(run.passes())
  assert_true(run.fabric_event_count > 0)
  assert_eq(run.rt_event_count, 2)
  assert_eq(run.background_event_count, 2)
  assert_eq(run.netload_placeholder_event_count, 1)
  assert_eq(run.trace.len(), run.fabric_event_count + 5)
  assert_true(
    sim_trace_has_label(run.trace, "fabric.load.profinet.rt.cycle.tx"),
  )
  assert_true(
    sim_trace_has_label(run.trace, "fabric.load.profinet.rt.cycle.rx"),
  )
  assert_true(
    sim_trace_has_label(run.trace, "fabric.load.background.snmp.poll.probe"),
  )
  assert_true(
    sim_trace_has_label(
      run.trace,
      "fabric.load.fabric.netload.placeholder.probe",
    ),
  )
  assert_true(sim_trace_has_no_fault(run.trace))
}

///|
test "profinet rt load report is replayable and explicitly non-live" {
  let report = @sim.profinet_rt_load_profile_report(seed=603)
  assert_true(report.passes())
  assert_eq(report.replay_count, report.trace_event_count)
  assert_true(report.same_seed_stable)
  assert_eq(report.rt_event_count, 2)
  assert_eq(report.background_event_count, 2)
  assert_eq(report.netload_placeholder_event_count, 1)
  assert_true(!report.complete_switched_fabric)
  assert_true(!report.real_netload_evidence)
  assert_true(!report.art_pi_certification_evidence)
}

///|
fn sim_profile_has_class(
  profile : @sim.FabricLoadProfile,
  load_class : @sim.FabricLoadClass,
) -> Bool {
  let mut found = false
  for flow in profile.flows {
    if flow.load_class == load_class {
      found = true
    }
  }
  found
}

///|
fn sim_trace_has_label(trace : @trace.TraceLog, label : String) -> Bool {
  let mut found = false
  for event in trace.events {
    if event.label == label {
      found = true
    }
  }
  found
}

///|
fn sim_trace_has_no_fault(trace : @trace.TraceLog) -> Bool {
  let mut ok = true
  for event in trace.events {
    if event.direction == @trace.Fault {
      ok = false
    }
  }
  ok
}
