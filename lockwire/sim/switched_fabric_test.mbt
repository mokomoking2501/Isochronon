///|
test "switched fabric offline profile declares queue capacity and background load" {
  let profile = @sim.switched_fabric_offline_profile(seed=704)
  assert_eq(profile.ports.length(), 3)
  assert_eq(profile.flows.length(), 4)
  assert_true(profile.queue_discipline == @sim.FifoQueue)
  assert_eq(profile.background_flow_count(), 2)
  assert_true(profile.complete_switched_fabric)
  assert_false(profile.live_io_evidence)
  assert_false(profile.real_netload_evidence)
  assert_true(profile.ports[0].capacity_octets_per_tick > 0)
  assert_true(profile.ports[1].queue_limit_octets > 0)
}

///|
test "switched fabric offline run accounts queue drop reorder jitter and netload" {
  let run = @sim.run_switched_fabric_offline(seed=704)
  assert_true(run.passes())
  assert_true(run.delivered_count > 0)
  assert_true(run.dropped_count > 0)
  assert_true(run.reordered_count > 0)
  assert_true(run.jittered_count > 0)
  assert_eq(run.background_frame_count, 3)
  assert_eq(
    run.netload_octets,
    run.total_payload_octets + run.total_background_octets,
  )
  assert_true(run.max_queue_occupancy_octets > 0)
  assert_true(switched_trace_has_label(run.trace, "fabric.switched.drop.queue"))
  assert_true(switched_trace_has_label(run.trace, "fabric.switched.reorder"))
  assert_true(
    switched_trace_has_label(run.trace, "fabric.switched.netload.accounting"),
  )
}

///|
test "switched fabric offline report is replayable and deterministic" {
  let first = @sim.run_switched_fabric_offline(seed=705)
  let second = @sim.run_switched_fabric_offline(seed=705)
  assert_true(first.digest == second.digest)
  assert_eq(first.timeline_text(), second.timeline_text())
  let different = @sim.run_switched_fabric_offline(seed=706)
  assert_true(first.digest != different.digest)

  let report = @sim.switched_fabric_offline_report(seed=705)
  assert_true(report.passes())
  assert_eq(report.replay_count, report.trace_event_count)
  assert_true(report.same_seed_stable)
  assert_true(report.complete_switched_fabric)
  assert_false(report.live_io_evidence)
  assert_false(report.real_netload_evidence)
}

///|
test "switched fabric qos irt profile declares strict priority and phase table" {
  let profile = @sim.switched_fabric_qos_irt_profile(seed=734)
  assert_true(profile.queue_discipline == @sim.StrictPriorityQueue)
  assert_eq(profile.phase_table.length(), 3)
  assert_eq(profile.flows.length(), 5)
  assert_eq(profile.red_phase_drop_priority_floor, 3)
  assert_true(profile.complete_switched_fabric)
  assert_false(profile.live_io_evidence)
  assert_false(profile.real_netload_evidence)
  assert_false(profile.real_irt_evidence)
}

///|
test "switched fabric qos irt run proves priority red hold red drop and green release" {
  let run = @sim.run_switched_fabric_qos_irt_offline(seed=734)
  assert_true(run.passes())
  assert_true(run.high_priority_before_low_priority)
  assert_eq(run.strict_priority_selection_count, 1)
  assert_eq(run.red_phase_hold_count, 1)
  assert_eq(run.red_phase_drop_count, 1)
  assert_eq(run.green_phase_release_count, 1)
  assert_true(
    switched_trace_has_label(run.trace, "fabric.switched.qos.priority-select"),
  )
  assert_true(
    switched_trace_has_label(run.trace, "fabric.switched.irt.red-hold"),
  )
  assert_true(
    switched_trace_has_label(run.trace, "fabric.switched.irt.red-drop"),
  )
  assert_true(
    switched_trace_has_label(run.trace, "fabric.switched.irt.green-release"),
  )
  let timeline = run.timeline_text()
  assert_true(timeline.contains("flow=cyclic.high.same-slot|priority=1"))
  assert_true(timeline.contains("flow=background.low.same-slot|priority=7"))
  assert_true(timeline.contains("flow=irt.red.held"))
  assert_true(timeline.contains("red_hold=true"))
  assert_true(timeline.contains("flow=netload.red.drop"))
  assert_true(timeline.contains("red_drop=true"))
  assert_true(timeline.contains("green_release=true"))
}

///|
test "switched fabric qos irt report is replayable deterministic and offline only" {
  let first = @sim.run_switched_fabric_qos_irt_offline(seed=735)
  let second = @sim.run_switched_fabric_qos_irt_offline(seed=735)
  assert_true(first.digest == second.digest)
  assert_eq(first.timeline_text(), second.timeline_text())
  let different = @sim.run_switched_fabric_qos_irt_offline(seed=736)
  assert_true(first.digest != different.digest)

  let report = @sim.switched_fabric_qos_irt_report(seed=735)
  assert_true(report.passes())
  assert_eq(report.replay_count, report.trace_event_count)
  assert_true(report.same_seed_stable)
  assert_true(report.high_priority_before_low_priority)
  assert_false(report.live_io_evidence)
  assert_false(report.real_netload_evidence)
  assert_false(report.real_irt_evidence)
}

///|
fn switched_trace_has_label(trace : @trace.TraceLog, label : String) -> Bool {
  let mut found = false
  for event in trace.events {
    if event.label == label {
      found = true
    }
  }
  found
}
