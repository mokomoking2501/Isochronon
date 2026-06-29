///|
fn expect_hit(outcome : @fault.FaultOutcome) -> @fault.FaultHit {
  match outcome.hit {
    Some(hit) => hit
    None => abort("expected fault hit")
  }
}

///|
test "fault plan applies delay drop corrupt duplicate and reorder" {
  let delay = @fault.FaultPlan::new(seed=11)
  delay.add_rule(
    @fault.FaultRule::new(
      @fault.Delay(@core.Duration::from_ns(7L)),
      @fault.Once,
    ),
  )
  let delayed = delay.apply(b"abc")
  let delay_hit = expect_hit(delayed)
  assert_eq(delay_hit.seed, 11)
  assert_eq(delay_hit.step, 0)
  assert_eq(delay_hit.label, "delay")
  assert_eq(delayed.frames.length(), 1)
  guard delayed.delayed_by is Some(duration) else {
    abort("expected delay duration")
  }
  assert_eq(duration.ns(), 7L)

  let drop = @fault.FaultPlan::new(seed=12)
  drop.add_rule(@fault.FaultRule::new(@fault.Drop, @fault.Once))
  let dropped = drop.apply(b"abc")
  assert_true(dropped.dropped)
  assert_eq(dropped.frames.length(), 0)
  assert_true(drop.apply(b"abc").hit is None)

  let corrupt = @fault.FaultPlan::new(seed=13)
  corrupt.add_rule(
    @fault.FaultRule::new(@fault.Corrupt(offset=1, value=b'Z'), @fault.Always),
  )
  let corrupted = corrupt.apply(b"abc")
  assert_eq(corrupted.frames[0], b"aZc")

  let duplicate = @fault.FaultPlan::new(seed=14)
  duplicate.add_rule(@fault.FaultRule::new(@fault.Duplicate, @fault.Always))
  let duplicated = duplicate.apply(b"x")
  assert_eq(duplicated.frames.length(), 2)
  assert_eq(duplicated.frames[0], b"x")
  assert_eq(duplicated.frames[1], b"x")

  let reorder = @fault.FaultPlan::new(seed=15)
  reorder.add_rule(@fault.FaultRule::new(@fault.Reorder, @fault.Always))
  let reordered = reorder.apply_pair(b"first", b"second")
  assert_eq(reordered.frames[0], b"second")
  assert_eq(reordered.frames[1], b"first")
}

///|
test "fault schedules and report expose failing seed" {
  let plan = @fault.FaultPlan::new(seed=23)
  plan.add_rule(@fault.FaultRule::new(@fault.Drop, @fault.AfterStep(2)))
  assert_true(plan.apply(b"0").hit is None)
  assert_true(plan.apply(b"1").hit is None)
  let hit = expect_hit(plan.apply(b"2"))
  assert_eq(hit.seed, 23)
  assert_eq(hit.step, 2)
  let report = plan.report()
  assert_eq(report.seed, 23)
  assert_eq(report.total_steps, 3)
  assert_eq(report.hits.length(), 1)
  assert_eq(report.hits[0].kind.label(), "drop")
}

///|
test "countdown and at step schedules are deterministic" {
  let plan = @fault.FaultPlan::new(seed=31)
  plan.add_rule(@fault.FaultRule::new(@fault.Duplicate, @fault.CountDown(2)))
  assert_true(plan.apply(b"a").is_faulted())
  assert_true(plan.apply(b"b").is_faulted())
  assert_true(plan.apply(b"c").hit is None)

  let at = @fault.FaultPlan::new(seed=32)
  at.add_rule(@fault.FaultRule::new(@fault.Reorder, @fault.AtStep(1)))
  assert_true(at.apply_pair(b"a", b"b").hit is None)
  let reordered = at.apply_pair(b"a", b"b")
  assert_true(reordered.is_faulted())
  assert_eq(reordered.frames[0], b"b")
}

///|
test "fault hit can be written as trace event" {
  let plan = @fault.FaultPlan::from_seed(seed=4)
  for _ in 0..<4 {
    assert_true(plan.apply(b"payload").hit is None)
  }
  let out = plan.apply(b"payload")
  let hit = expect_hit(out)
  let event = hit.to_trace_event(
    event_id=99,
    vtime=@core.VTime::from_ns(4L),
    clock_domain="sim",
    node_id="node",
    medium_id="p2p",
    backend=@core.SimNative,
  )
  assert_true(event.direction is @trace.Fault)
  assert_eq(event.seed, 4)
  assert_eq(event.rng_step, hit.step)
  assert_eq(event.label, hit.label)
}

///|
test "topology fault hit records partition and heal trace labels" {
  let partition = @fault.TopologyFaultHit::make(
    seed=91,
    step=2,
    kind=@fault.Partition,
  )
  let partition_event = partition.to_trace_event(
    event_id=10,
    vtime=@core.VTime::from_ns(20L),
    clock_domain="sim",
    node_id="fabric",
    medium_id="fabric-min",
    backend=@core.SimNative,
  )
  assert_true(partition_event.direction is @trace.Fault)
  assert_eq(partition_event.label, "fabric.partition")
  assert_true(partition_event.payload_digest == Some(101))

  let heal = @fault.TopologyFaultHit::make(seed=91, step=3, kind=@fault.Heal)
  let heal_event = heal.to_trace_event(
    event_id=11,
    vtime=@core.VTime::from_ns(80L),
    clock_domain="sim",
    node_id="fabric",
    medium_id="fabric-min",
    backend=@core.SimNative,
  )
  assert_true(heal_event.direction is @trace.Meta)
  assert_eq(heal_event.label, "fabric.heal")
  assert_true(heal_event.payload_digest == Some(102))
}
