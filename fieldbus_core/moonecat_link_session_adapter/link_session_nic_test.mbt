///|
test "same count_slaves runner returns one through Link Session Sim" {
  let report = run_count_slaves(LinkSessionNic::sim_one_slave())
  match report.status {
    CountSlavesPassed => ()
    CountSlavesTimedOut => fail("Sim count_slaves unexpectedly timed out")
    CountSlavesFailed(message) => fail(message)
  }
  assert_eq(report.slave_count, 1)
  assert_eq(report.io_fact_count, 4)
  assert_true(report.deadline.passes())
  assert_true(report.artifact.is_complete())
  assert_true(report.artifact.header().epoch_generation() > 0L)
  assert_true(report.passes())
  assert_eq(report.backend_id, "lockwire.sim")
  assert_eq(report.slave_count, 1)
  assert_eq(report.artifact.event_count(), 2)
  assert_eq(report.artifact.packet_count(), 2)
  assert_eq(report.deadline.conversion_count, 1)
  assert_true(!report.deadline.renewed)
  assert_true(!report.deadline.budget_expanded)
}

///|
test "same count_slaves runner strictly replays the Sim transcript" {
  let sim = run_count_slaves(LinkSessionNic::sim_one_slave())
  let replay_nic = LinkSessionNic::strict_replay(sim.artifact)
  let replay = run_count_slaves(replay_nic)
  match replay.status {
    CountSlavesPassed => ()
    CountSlavesTimedOut => fail("Replay count_slaves unexpectedly timed out")
    CountSlavesFailed(message) => fail(message)
  }
  assert_eq(replay.slave_count, 1)
  assert_eq(replay.io_fact_count, 4)
  assert_true(replay.deadline.passes())
  assert_true(replay.artifact.is_complete())
  assert_true(replay.passes())
  assert_eq(replay.backend_id, "lockwire.replay")
  assert_eq(replay.slave_count, 1)
  guard replay_nic.io_fact_at(2) is Some(wire_rx) else {
    fail("missing Replay WireRx provider fact")
  }
  guard wire_rx.remaining_before_ns is Some(before) &&
    wire_rx.remaining_after_ns is Some(after) else {
    fail("Replay WireRx fact requires remaining budget boundaries")
  }
  assert_true(before > after)
}

///|
test "ignored invalid Rx frame reuses the same absolute deadline" {
  let report = run_count_slaves(
    LinkSessionNic::sim_one_slave(invalid_rx_prefix=true),
  )
  assert_true(report.passes())
  assert_eq(report.deadline.recv_call_count, 2)
  assert_eq(report.deadline.conversion_count, 1)
  assert_true(!report.deadline.renewed)
  assert_true(!report.deadline.budget_expanded)
  assert_eq(report.artifact.event_count(), 3)
}

///|
test "drop Rx fault makes the same count_slaves runner time out" {
  let nic = LinkSessionNic::sim_one_slave(fault_drop_rx=true)
  let report = run_count_slaves(nic)
  assert_true(report.status is CountSlavesTimedOut)
  assert_eq(report.slave_count, 0)
  assert_eq(report.deadline.conversion_count, 1)
  assert_true(report.deadline.passes())
  assert_true(!report.deadline.renewed)
  assert_true(!report.deadline.budget_expanded)
  assert_true(report.artifact.is_complete())
  assert_eq(report.artifact.event_count(), 2)
  assert_eq(report.fault_fact_count, 1)
  assert_eq(report.live_fault_fact_count, 0)
  guard nic.io_fact_at(3) is Some(timeout) else {
    fail("missing provider timeout fact")
  }
  assert_true(timeout.remaining_before_ns is Some(value) && value > 0L)
  assert_eq(timeout.remaining_after_ns, Some(0L))
  guard report.artifact.event_at(1) is Some(event) else {
    fail("missing offline provider fault trace event")
  }
  assert_true(event.event_kind is @trace.FaultOutcomeFact)
  assert_eq(event.label, "provider-fault.v2")
  assert_true(event.fault_epoch_generation is Some(value) && value > 0L)
  assert_eq(
    event.fault_target,
    Some("provider://moonecat/count-slaves/wire-rx"),
  )
  assert_true(event.fault_plan_digest is Some(value) && value > 0L)
  assert_eq(event.fault_applied_at_ns, event.fault_completed_at_ns)
  assert_eq(event.fault_dropped, Some(true))
  assert_true(event.fault_input_digest is Some(_))
  assert_true(event.fault_output_digest is Some(_))
  let parsed = @trace.parse_session_trace_pcapng(
    report.artifact.to_session_pcapng(),
  ) catch {
    error => fail(@debug.to_string(error))
  }
  assert_true(parsed.is_complete())
  assert_true(
    parsed
    .event_at(1)
    .map(fn(item) { item.event_kind is @trace.FaultOutcomeFact }) ==
    Some(true),
  )
}

///|
test "drop Rx fact is provider-bound and one-shot" {
  let nic = LinkSessionNic::sim_one_slave(fault_drop_rx=true)
  let report = run_count_slaves(nic)
  assert_true(report.status is CountSlavesTimedOut)
  guard nic.fault_fact_at(0) is Some(fact) else {
    fail("missing provider-bound drop fact")
  }
  assert_eq(fact.epoch_id(), report.epoch_id)
  assert_true(fact.epoch_generation() > 0L)
  assert_true(fact.run_config_digest() > 0L)
  assert_true(fact.truth_point() is @session.WireRx)
  assert_true(fact.direction() is @session.FaultRx)
  assert_eq(fact.target(), "provider://moonecat/count-slaves/wire-rx")
  assert_true(fact.plan_digest() > 0L)
  assert_true(fact.input_digest() > 0L)
  assert_eq(fact.output_digest_count(), 0)
  assert_true(fact.mechanism() is @session.Drop)
  assert_true(fact.is_dropped())
  assert_true(!fact.is_held())
  assert_eq(fact.applied_at_ns(), fact.completed_at_ns())
  assert_true(!fact.is_live())
}

///|
test "provider facts expose backend copy deadline and wake evidence" {
  let nic = LinkSessionNic::sim_one_slave()
  let report = run_count_slaves(nic)
  assert_true(report.passes())
  assert_eq(nic.io_fact_count(), 4)
  guard nic.io_fact_at(2) is Some(wire_rx) else {
    fail("missing WireRx provider fact")
  }
  assert_true(wire_rx.truth_point is @session.WireRx)
  assert_true(wire_rx.epoch_generation > 0L)
  assert_true(wire_rx.copy_path is @session.MaterializedBytes)
  assert_eq(wire_rx.backend_id, "lockwire.sim")
  assert_eq(
    wire_rx.absolute_deadline_ns,
    Some(report.deadline.absolute_deadline_ns),
  )
  assert_true(wire_rx.observed_wake_ns <= report.deadline.absolute_deadline_ns)
}

///|
test "LinkSessionNic trait open refuses implicit provider selection" {
  let result : Result[LinkSessionNic, @hal.EcError] = Result::Ok(
    @hal.Nic::open_("eth0"),
  ) catch {
    error => Result::Err(error)
  }
  guard result is Err(@hal.EcError::ConfigMismatch(message)) else {
    fail("implicit provider selection must fail closed")
  }
  assert_true(message.contains("explicit provider composition"))
}
