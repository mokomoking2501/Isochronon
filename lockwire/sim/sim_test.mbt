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
test "p2p benchmark report is deterministic and honest about unsupported counters" {
  let report = @sim.p2p_benchmark_report(seed=42, backend=@core.SimNative)
  let again = @sim.p2p_benchmark_report(seed=42, backend=@core.SimNative)
  assert_true(report.digest == again.digest)
  assert_true(report.passes_offline_boundary())
  assert_true(report.metric_value("events/run") == Some(2L))
  assert_true(report.metric_value("copy/frame") == Some(0L))
  assert_true(report.metric_status("events/s") == Some(@trace.Unsupported))
  assert_true(report.metric_status("alloc/event") == Some(@trace.Unsupported))
  assert_false(report.hard_realtime_claim)
  assert_false(report.live_io_evidence)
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

///|
test "segment toy traverses line order with in flight windows" {
  let run = @sim.run_segment_toy(seed=42)
  assert_eq(run.hops.length(), 3)
  assert_eq(run.hops[0].node_name, "drive-1")
  assert_eq(run.hops[1].node_name, "drive-2")
  assert_eq(run.hops[2].node_name, "drive-3")
  assert_eq(run.final_payload, b"ABz")
  assert_eq(run.hops[0].window.offset, 0)
  assert_eq(run.hops[1].window.offset, 1)
  assert_true(
    run.hops[0].window.before_digest != run.hops[0].window.after_digest,
  )
  assert_true(
    run.hops[1].window.before_digest != run.hops[1].window.after_digest,
  )
  assert_eq(run.hops[2].window.before_digest, run.hops[2].window.after_digest)
}

///|
test "segment toy accumulates port delay and exposes timeline" {
  let run = @sim.run_segment_toy(seed=42)
  assert_eq(run.hops[0].arrive.ns(), 0L)
  assert_eq(run.hops[0].depart.ns(), 2L)
  assert_eq(run.hops[1].arrive.ns(), 2L)
  assert_eq(run.hops[1].depart.ns(), 5L)
  assert_eq(run.hops[2].arrive.ns(), 5L)
  assert_eq(run.hops[2].depart.ns(), 10L)
  assert_eq(run.total_delay.ns(), 10L)
  let text = run.timeline_text()
  assert_true(text.contains("segment=line-3|seed=42|total_delay_ns=10"))
  assert_true(text.contains("hop=1|node=drive-2|arrive_ns=2|depart_ns=5"))
  assert_false(text.contains("WKC"))
  assert_false(text.contains("ESM"))
}

///|
test "segment toy digest is deterministic for same seed" {
  let first = @sim.run_segment_toy(seed=77)
  let second = @sim.run_segment_toy(seed=77)
  assert_true(first.digest == second.digest)
  assert_eq(first.timeline_text(), second.timeline_text())
}

///|
test "segment zero length window is observation only" {
  let line = @sim.SegmentLine::new(name="observe-only", nodes=[
    @sim.SegmentNode::new(
      id=@core.EndpointId(1),
      name="tap",
      port_delay=@core.Duration::from_ns(1L),
    ).with_window_write(offset=0, length=0, value=b'Z'),
  ])
  let run = line.run(payload=b"abc", start=@core.VTime::from_ns(0L), seed=5)
  assert_eq(run.final_payload, b"abc")
  assert_eq(run.hops[0].window.before_digest, run.hops[0].window.after_digest)
}
