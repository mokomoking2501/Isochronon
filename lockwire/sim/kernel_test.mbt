///|
test "SimulationKernel owns stable same-time total order" {
  let kernel = @sim.SimulationKernel::new(
    domain=@clock.DomainId::new(name="sim"),
    seed=7,
  )
  let later = kernel.schedule(
    logical_time_ns=10L,
    priority=5,
    label="later-priority",
  )
  let earlier = kernel.schedule(
    logical_time_ns=10L,
    priority=1,
    label="earlier-priority",
  )
  kernel.advance(10L)
  guard kernel.next_ready() is Some(first) else { fail("expected first event") }
  guard kernel.next_ready() is Some(second) else {
    fail("expected second event")
  }
  assert_eq(first.event_id(), earlier)
  assert_eq(second.event_id(), later)
  assert_eq(kernel.fingerprint().event_count, 2)
}

///|
test "SimulationFingerprint covers event labels" {
  let left = @sim.SimulationKernel::new(
    domain=@clock.DomainId::new(name="sim"),
    seed=7,
  )
  let right = @sim.SimulationKernel::new(
    domain=@clock.DomainId::new(name="sim"),
    seed=7,
  )
  ignore(left.schedule(logical_time_ns=1L, priority=0, label="left"))
  ignore(right.schedule(logical_time_ns=1L, priority=0, label="right"))
  left.advance(1L)
  right.advance(1L)
  ignore(left.next_ready())
  ignore(right.next_ready())
  assert_true(left.fingerprint().state != right.fingerprint().state)
}

///|
test "MediumModel exposes only submit advance outcome and lookahead semantics" {
  let medium = @sim.segment_medium(propagation_ns=5L)
  medium.submit(
    @sim.MediumSubmission::new(
      submission_id=1L,
      source="a",
      target="b",
      payload=b"frame",
      submitted_at_ns=10L,
    ),
  )
  assert_eq(medium.lookahead(), Some(15L))
  medium.advance(14L)
  assert_true(medium.next_outcome() is None)
  medium.advance(15L)
  guard medium.next_outcome() is Some(outcome) else {
    fail("expected medium outcome")
  }
  assert_eq(outcome.payload(), b"frame")
  assert_eq(
    @sim.fabric_medium(switching_ns=1L).capabilities().family(),
    @sim.FabricModel,
  )
  assert_eq(
    @sim.arbitrated_bus_medium(arbitration_ns=1L).capabilities().family(),
    @sim.ArbitratedBusModel,
  )
}
