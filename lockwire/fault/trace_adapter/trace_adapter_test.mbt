///|
test "fault and topology hits project into trace events" {
  let plan = @fault.FaultPlan::from_seed(seed=4)
  for _ in 0..<4 {
    ignore(plan.apply(b"payload"))
  }
  guard plan.apply(b"payload").hit is Some(hit) else {
    fail("expected deterministic fault hit")
  }
  let event = fault_hit_to_trace_event(
    hit,
    event_id=99,
    vtime=@core.VTime::from_ns(4L),
    clock_domain="sim",
    node_id="node",
    medium_id="p2p",
    backend=@core.SimNative,
  )
  assert_true(event.direction is @trace.Fault)
  let heal = @fault.TopologyFaultHit::make(seed=91, step=3, kind=@fault.Heal)
  let heal_event = topology_fault_hit_to_trace_event(
    heal,
    event_id=11,
    vtime=@core.VTime::from_ns(80L),
    clock_domain="sim",
    node_id="fabric",
    medium_id="fabric-min",
    backend=@core.SimNative,
  )
  assert_true(heal_event.direction is @trace.Meta)
}

///|
test "buggify trace fixture remains deterministic" {
  let report = @fault.buggify_swarm_seed_pool_fixture()
  let trace = buggify_swarm_trace_fixture(report)
  assert_eq(trace.len(), report.triggered_case_count)
  assert_true(trace.to_golden_text().contains("buggify."))
}
