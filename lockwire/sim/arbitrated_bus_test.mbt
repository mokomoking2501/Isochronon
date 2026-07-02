///|
test "arbitrated bus medium picks lowest arbitration id" {
  let medium = @sim.ArbitratedBusMedium::offline_default()
  let low_priority = @sim.ArbitratedBusFrame::make(
    frame_id=2,
    sender=@core.EndpointId(2),
    target=@core.EndpointId(3),
    arbitration_id=0x180,
    payload_len=8,
    submitted_at=@core.VTime::from_ns(0L),
    label="low-priority",
  )
  let high_priority = @sim.ArbitratedBusFrame::make(
    frame_id=1,
    sender=@core.EndpointId(1),
    target=@core.EndpointId(3),
    arbitration_id=0x080,
    payload_len=8,
    submitted_at=@core.VTime::from_ns(0L),
    label="high-priority",
  )
  guard medium.arbitrate([low_priority, high_priority]) is Some(winner) else {
    abort("expected arbitration winner")
  }
  assert_eq(winner.frame_id, 1)
  assert_eq(winner.arbitration_id, 0x080)
  assert_true(medium.frame_duration(winner).ns() > 0L)
}

///|
test "arbitrated bus offline run records slot fault and replay evidence" {
  let run = @sim.run_arbitrated_bus_offline(seed=764)
  assert_true(run.passes())
  assert_eq(run.slots.length(), 4)
  assert_eq(run.slots[0].winner_frame_id, 1)
  assert_eq(run.slots[0].loser_frame_ids[0], 2)
  assert_eq(run.slots[0].winner_arbitration_id, 0x080)
  assert_true(run.slots[1].error_frame)
  assert_true(run.slots[1].auto_retransmit)
  assert_true(run.slots[2].bus_off)
  assert_true(run.slots[3].recovered)
  assert_eq(run.replay_count, run.trace.len())
  let text = run.trace.to_golden_text()
  assert_true(
    text.contains("label=bus.arbitrated.arbitration-win.high-priority-control"),
  )
  assert_true(
    text.contains(
      "label=bus.arbitrated.arbitration-lost.low-priority-telemetry",
    ),
  )
  assert_true(
    text.contains("label=bus.arbitrated.error-frame.low-priority-telemetry"),
  )
  assert_true(
    text.contains("label=bus.arbitrated.auto-retransmit.low-priority-telemetry"),
  )
  assert_true(
    text.contains("label=bus.arbitrated.bus-off.low-priority-telemetry"),
  )
  assert_true(
    text.contains("label=bus.arbitrated.recovery.low-priority-telemetry"),
  )
  assert_true(
    text.contains(
      "label=bus.arbitrated.reorder-rejected.low-priority-telemetry",
    ),
  )
}

///|
test "arbitrated bus report is deterministic and offline only" {
  let first = @sim.run_arbitrated_bus_offline(seed=765)
  let second = @sim.run_arbitrated_bus_offline(seed=765)
  assert_true(first.digest == second.digest)
  assert_eq(first.timeline_text(), second.timeline_text())
  let report = @sim.arbitrated_bus_offline_report(seed=765)
  assert_true(report.passes())
  assert_true(report.same_seed_stable)
  assert_eq(report.replay_count, report.trace_event_count)
  assert_true(report.frame_level_duration_estimate)
  assert_false(report.live_io_evidence)
  assert_false(report.socketcan_vcan_evidence)
  assert_false(report.protocol_semantics_present)
}

///|
test "arbitrated bus lockwire trace has no canopen service vocabulary" {
  let text = @sim.run_arbitrated_bus_offline(seed=766).trace.to_golden_text()
  assert_false(text.contains("canopen"))
  assert_false(text.contains("sdo"))
  assert_false(text.contains("pdo"))
  assert_false(text.contains("nmt"))
  assert_true(text.contains("medium_id=arbitrated-bus"))
}
