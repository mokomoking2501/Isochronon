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

///|
test "buggify swarm seed pool reports stable failures" {
  let first = @fault.buggify_swarm_seed_pool_fixture()
  let second = @fault.buggify_swarm_seed_pool_fixture()
  assert_true(first == second)
  assert_true(first.passes())
  assert_eq(first.seed_count, 5)
  assert_eq(first.gate_count, 3)
  assert_eq(first.cases.length(), 15)
  assert_true(first.triggered_case_count > 0)
  assert_true(first.fault_hit_count == first.triggered_case_count)
  guard first.first_failure_seed is Some(seed) else {
    abort("expected first failure seed")
  }
  assert_true(first.shrink_candidate_seed == Some(seed))
  assert_eq(first.shrink_status, "placeholder-first-failure-seed-not-minimized")
  assert_false(first.real_hot_path)
}

///|
test "buggify campaign text lists point seed hit digest and first failure" {
  let report = @fault.buggify_swarm_seed_pool_fixture()
  let text = report.to_text()
  assert_true(text.contains("schema=lockwire.fault-campaign-report.v1"))
  assert_true(text.contains("first_failure_summary=seed="))
  assert_true(text.contains("|point=rx.drop.boundary|"))
  assert_true(text.contains("|fault_hit_count=1|"))
  assert_true(text.contains("digest_state="))
  assert_true(text.contains("real_hot_path=false"))
}

///|
test "buggify gate decision is deterministic and clamped" {
  let never = @fault.BuggifyGate::make(
    point_id="never",
    threshold_per_mille=-1,
    fault_kind=@fault.Drop,
  )
  let always = @fault.BuggifyGate::make(
    point_id="always",
    threshold_per_mille=2_000,
    fault_kind=@fault.Drop,
  )
  assert_false(never.should_trigger(42))
  assert_true(always.should_trigger(42))
  assert_eq(always.should_trigger(42), always.should_trigger(42))
}

///|
test "buggify swarm trace fixture records triggered fault events" {
  let report = @fault.buggify_swarm_seed_pool_fixture()
  let trace = @fault.buggify_swarm_trace_fixture(report)
  assert_eq(trace.len(), report.triggered_case_count)
  let digest = trace.digest(seed=99)
  assert_eq(digest.event_count, report.triggered_case_count)
  let text = trace.to_golden_text()
  assert_true(text.contains("buggify."))
  assert_true(text.contains("fault"))
}

///|
test "buggify coverage report exposes explicit coverage metrics" {
  let campaign = @fault.buggify_swarm_seed_pool_fixture()
  let coverage = @fault.fault_campaign_coverage_report(campaign)
  assert_true(coverage.passes())
  assert_eq(coverage.scenario_count, campaign.cases.length())
  assert_eq(coverage.case_count, 15)
  assert_eq(coverage.seed_count, 5)
  assert_eq(coverage.fault_point_count, 3)
  assert_true(coverage.covered_fault_point_count > 0)
  assert_true(coverage.branch_label_count >= 11)
  assert_eq(coverage.branch_label_coverage_per_mille, 1000)
  assert_true(coverage.failing_seed_count > 0)
  assert_false(coverage.compiler_coverage_evidence)
  assert_false(coverage.external_fuzzing_evidence)
  assert_false(coverage.real_hot_path)
  assert_true(coverage.first_failure_digest.event_count > 0)
}

///|
test "buggify coverage text lists points branches histogram and digest" {
  let coverage = @fault.buggify_swarm_coverage_report_fixture()
  let text = coverage.to_text()
  assert_true(
    text.contains("schema=lockwire.fault-campaign-coverage-report.v1"),
  )
  assert_true(text.contains("coverage_source=fault-campaign-case-labels"))
  assert_true(text.contains("fault_point=point=rx.drop.boundary"))
  assert_true(text.contains("branch_label=label=case.triggered"))
  assert_true(text.contains("branch_label=label=outcome.failed"))
  assert_true(text.contains("seed_failure=seed="))
  assert_true(text.contains("first_failure_digest_state="))
  assert_true(text.contains("compiler_coverage_evidence=false"))
  assert_true(text.contains("external_fuzzing_evidence=false"))
}

///|
test "coverage report changes when seed pool changes" {
  let small = @fault.run_buggify_swarm_seed_pool(
    @fault.SwarmSeedPool::make(id="small", seeds=[11]),
    @fault.default_buggify_gates(),
  )
  let full = @fault.buggify_swarm_seed_pool_fixture()
  let small_coverage = @fault.fault_campaign_coverage_report(small)
  let full_coverage = @fault.fault_campaign_coverage_report(full)
  assert_true(small_coverage.passes())
  assert_true(full_coverage.passes())
  assert_eq(small_coverage.scenario_count, 3)
  assert_eq(full_coverage.scenario_count, 15)
  assert_true(small_coverage.digest != full_coverage.digest)
}
