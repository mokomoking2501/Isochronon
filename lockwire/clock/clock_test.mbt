///|
test "instant duration is same-domain typed" {
  let domain = @clock.DomainId::new(name="simulation")
  let start : @clock.Instant[@clock.SimTruth] = @clock.Instant::new(
    domain~,
    ns=10L,
  )
  let stop = start.add(@core.Duration::from_ns(5L))
  assert_eq(stop.ns(), 15L)
  assert_eq(stop.duration_since(start).ns(), 5L)
  assert_eq(start.domain().name(), "simulation")
}

///|
test "clock relation carries offset drift and uncertainty" {
  let simulation = @clock.DomainId::new(name="simulation")
  let distributed = @clock.DomainId::new(name="distributed-clock")
  let asof : @clock.Instant[@clock.SimTruth] = @clock.Instant::new(
    domain=simulation,
    ns=1000L,
  )
  let relation : @clock.ClockRelation[@clock.SimTruth, @clock.DcDomain] = @clock.ClockRelation::new(
    source_domain=simulation,
    target_domain=distributed,
    offset=@core.Duration::from_ns(10L),
    rate_ppb=1_000_000L,
    bound=@core.Duration::from_ns(3L),
    asof~,
  )
  let instant : @clock.Instant[@clock.SimTruth] = @clock.Instant::new(
    domain=simulation,
    ns=2000L,
  )
  let converted = relation.convert(instant)
  assert_eq(converted.value.ns(), 2011L)
  assert_eq(converted.value.domain().name(), "distributed-clock")
  assert_eq(converted.bound.ns(), 3L)
}

///|
test "clock relation rejects dynamic source-domain mismatch" {
  let source = @clock.DomainId::new(name="sim")
  let target = @clock.DomainId::new(name="wall")
  let relation : @clock.ClockRelation[@clock.SimTruth, @clock.WallDomain] = @clock.ClockRelation::new(
    source_domain=source,
    target_domain=target,
    offset=@core.Duration::from_ns(0L),
    rate_ppb=0L,
    bound=@core.Duration::from_ns(1L),
    asof=@clock.Instant::new(domain=source, ns=0L),
  )
  try
    relation.convert(
      @clock.Instant::new(domain=@clock.DomainId::new(name="other"), ns=1L),
    )
  catch {
    @clock.ClockDomainMismatch(_) => ()
  } noraise {
    _ => fail("expected clock mismatch")
  }
}

///|
test "domain-erased instants preserve typed provenance" {
  let domain = @clock.DomainId::new(name="ptp")
  let typed : @clock.Instant[@clock.WallDomain] = @clock.Instant::new(
    domain~,
    ns=44L,
  )
  let erased = @clock.DomainInstant::from_typed(typed)
  assert_eq(erased.domain().name(), "ptp")
  assert_eq(erased.ns(), 44L)
}
