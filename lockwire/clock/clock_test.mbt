///|
fn[C : @clock.MonotonicClock] erased_now(clock : C) -> @clock.DomainInstant {
  C::now(clock)
}

///|
fn[C : @clock.TimerDriver] erased_sleep_until(
  clock : C,
  deadline : @clock.DomainInstant,
) -> Unit {
  C::sleep_until(clock, deadline)
}

///|
fn[S : @clock.CrossStamper] erased_cross_stamp(
  stamper : S,
) -> @clock.DomainCrossStamp {
  S::cross_stamp(stamper)
}

///|
test "instant duration is same domain typed" {
  let domain = @clock.DomainId::new(name="sim")
  let start : @clock.Instant[@clock.SimTruth] = @clock.Instant::new(
    domain~,
    ns=10L,
  )
  let stop = start.add(@core.Duration::from_ns(5L))
  assert_eq(stop.ns(), 15L)
  assert_eq(stop.duration_since(start).ns(), 5L)
  assert_eq(start.domain().name(), "sim")
}

///|
test "clock relation converts with rate offset and bound" {
  let sim = @clock.DomainId::new(name="sim")
  let dc = @clock.DomainId::new(name="dc")
  let asof : @clock.Instant[@clock.SimTruth] = @clock.Instant::new(
    domain=sim,
    ns=1000L,
  )
  let relation : @clock.ClockRelation[@clock.SimTruth, @clock.DcDomain] = @clock.ClockRelation::new(
    source_domain=sim,
    target_domain=dc,
    offset=@core.Duration::from_ns(10L),
    rate_ppb=1_000_000L,
    bound=@core.Duration::from_ns(3L),
    asof~,
  )
  let instant : @clock.Instant[@clock.SimTruth] = @clock.Instant::new(
    domain=sim,
    ns=2000L,
  )
  let converted = relation.convert(instant)
  assert_eq(converted.value.ns(), 2011L)
  assert_eq(converted.value.domain().name(), "dc")
  assert_eq(converted.bound.ns(), 3L)
}

///|
test "virtual clock deterministic sequence is stable for same seed" {
  let domain = @clock.DomainId::new(name="sim")
  let first : Array[@clock.Instant[@clock.SimTruth]] = @clock.deterministic_sequence(
    domain~,
    seed=42,
    count=4,
    step=@core.Duration::from_ns(5L),
  )
  let second : Array[@clock.Instant[@clock.SimTruth]] = @clock.deterministic_sequence(
    domain~,
    seed=42,
    count=4,
    step=@core.Duration::from_ns(5L),
  )
  assert_eq(first.length(), 4)
  for i in 0..<first.length() {
    assert_true(first[i].equals(second[i]))
  }
  assert_eq(first[0].ns(), 0L)
  assert_eq(first[1].ns(), 5L)
  assert_eq(first[2].ns(), 10L)
  assert_eq(first[3].ns(), 15L)
}

///|
test "virtual clock supports typed and erased timer paths" {
  let domain = @clock.DomainId::new(name="sim")
  let clock : @clock.VirtualClock[@clock.SimTruth] = @clock.VirtualClock::new(
    domain~,
    seed=99,
  )
  assert_eq(clock.now().ns(), 0L)
  let typed_deadline : @clock.Instant[@clock.SimTruth] = @clock.Instant::new(
    domain~,
    ns=7L,
  )
  clock.sleep_until(typed_deadline)
  assert_eq(clock.now().ns(), 7L)
  assert_eq(erased_now(clock).ns(), 7L)

  erased_sleep_until(clock, @clock.DomainInstant::new(domain~, ns=11L))
  assert_eq(clock.now().ns(), 11L)

  let other = @clock.DomainId::new(name="other")
  erased_sleep_until(clock, @clock.DomainInstant::new(domain=other, ns=20L))
  assert_eq(clock.now().ns(), 11L)

  let mismatched : @clock.Instant[@clock.SimTruth] = @clock.Instant::new(
    domain=other,
    ns=20L,
  )
  clock.sleep_until(mismatched)
  assert_eq(clock.now().ns(), 20L)
  assert_eq(clock.now().domain().name(), "sim")
}

///|
test "virtual cross stamper exposes typed and erased stamps" {
  let sim = @clock.DomainId::new(name="sim")
  let dc = @clock.DomainId::new(name="dc")
  let source : @clock.VirtualClock[@clock.SimTruth] = @clock.VirtualClock::new(
    domain=sim,
    seed=7,
  )
  ignore(source.advance(@core.Duration::from_ns(1000L)))
  let asof : @clock.Instant[@clock.SimTruth] = @clock.Instant::new(
    domain=sim,
    ns=0L,
  )
  let relation : @clock.ClockRelation[@clock.SimTruth, @clock.DcDomain] = @clock.ClockRelation::new(
    source_domain=sim,
    target_domain=dc,
    offset=@core.Duration::from_ns(100L),
    rate_ppb=0L,
    bound=@core.Duration::from_ns(2L),
    asof~,
  )
  let stamper : @clock.VirtualCrossStamper[@clock.SimTruth, @clock.DcDomain] = @clock.VirtualCrossStamper::new(
    source~,
    relation~,
  )
  let typed = stamper.typed_cross_stamp()
  assert_eq(typed.source.ns(), 1000L)
  assert_eq(typed.target.ns(), 1100L)

  let erased = erased_cross_stamp(stamper)
  assert_eq(erased.source.domain().name(), "sim")
  assert_eq(erased.target.domain().name(), "dc")
  assert_eq(erased.bound.ns(), 2L)
}
