///|
test "p2p demo is stable for same seed" {
  let left = @sim.run_p2p_demo(seed=42)
  let right = @sim.run_p2p_demo(seed=42)
  assert_true(left.digest == right.digest)
  assert_eq(left.events.length(), 2)
  assert_eq(left.benchmark.events_per_run, 2)
  assert_eq(left.benchmark.nominal_events_per_second, 2)
  assert_eq(left.benchmark.copies_per_frame, 0)
}

///|
test "p2p demo seed affects same-time tie break" {
  let even = @sim.run_p2p_demo(seed=42)
  let odd = @sim.run_p2p_demo(seed=43)
  assert_true(even.digest != odd.digest)
  assert_true(@core.check_rx_invariants(even.events))
  assert_true(@core.check_rx_invariants(odd.events))
}

///|
test "p2p link exposes conservative lookahead" {
  let link = @sim.P2pLink::new(
    a=@core.EndpointId(1),
    b=@core.EndpointId(2),
    delay=@core.Duration::from_ns(5L),
  )
  assert_eq(link.lookahead().ns(), 5L)
}
