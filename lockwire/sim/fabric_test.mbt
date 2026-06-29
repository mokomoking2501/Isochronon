///|
test "minimal fabric exposes partitionable capability vector" {
  let caps = @sim.FabricCapabilities::minimal_partitionable()
  assert_true(caps.unlocks_partition_faults())
  assert_true(caps.partitionable)
  assert_false(caps.background_load)
  assert_false(caps.bounded_delay)
}

///|
test "minimal fabric isolates port groups and heals" {
  let fabric = @sim.MinimalFabric::new(
    nodes=[
      @sim.FabricNode::new(id=@core.EndpointId(1), name="a"),
      @sim.FabricNode::new(id=@core.EndpointId(2), name="b"),
      @sim.FabricNode::new(id=@core.EndpointId(3), name="c"),
    ],
    base_delay=@core.Duration::from_ns(5L),
  )
  assert_true(fabric.can_deliver(@core.EndpointId(1), @core.EndpointId(3)))
  fabric.isolate([
    @sim.PortGroup::new(name="left", members=[@core.EndpointId(1)]),
    @sim.PortGroup::new(name="right", members=[
      @core.EndpointId(2),
      @core.EndpointId(3),
    ]),
  ])
  assert_true(fabric.is_partitioned())
  assert_false(fabric.can_deliver(@core.EndpointId(1), @core.EndpointId(3)))
  assert_true(fabric.can_deliver(@core.EndpointId(2), @core.EndpointId(3)))
  assert_false(fabric.can_deliver(@core.EndpointId(9), @core.EndpointId(3)))
  fabric.heal()
  assert_false(fabric.is_partitioned())
  assert_true(fabric.can_deliver(@core.EndpointId(1), @core.EndpointId(3)))
}

///|
test "fabric partition heal scenario records required trace vocabulary" {
  let run = @sim.run_fabric_partition_heal(seed=42)
  assert_eq(run.partition_count, 1)
  assert_eq(run.heal_count, 1)
  assert_eq(run.drop_count, 1)
  assert_eq(run.late_count, 1)
  assert_eq(run.reorder_count, 1)
  assert_eq(run.trace.len(), 7)
  let text = run.trace.to_golden_text()
  assert_true(text.contains("label=fabric.partition"))
  assert_true(text.contains("label=fabric.heal"))
  assert_true(text.contains("label=fabric.drop.partition"))
  assert_true(text.contains("label=fabric.rx.late"))
  assert_true(text.contains("label=fabric.rx.reordered"))
  assert_eq(run.deliveries[1].dropped, true)
}

///|
test "fabric partition heal scenario is seed reproducible" {
  let first = @sim.run_fabric_partition_heal(seed=77)
  let second = @sim.run_fabric_partition_heal(seed=77)
  assert_true(first.digest == second.digest)
  assert_eq(first.timeline_text(), second.timeline_text())
  let different = @sim.run_fabric_partition_heal(seed=78)
  assert_true(first.digest != different.digest)
}

///|
test "minimal fabric implements core medium delivery shape" {
  let fabric = @sim.MinimalFabric::new(
    nodes=[
      @sim.FabricNode::new(id=@core.EndpointId(1), name="a"),
      @sim.FabricNode::new(id=@core.EndpointId(2), name="b"),
    ],
    base_delay=@core.Duration::from_ns(5L),
  )
  let tx = @core.TxEvent::make(
    id=1,
    vtime=@core.VTime::from_ns(10L),
    channel_id=@core.ChannelId(1),
    seq=1,
    source=@core.EndpointId(1),
    target=@core.EndpointId(2),
    frame=@core.Frame::acquire(id=1).filled(payload=b"x"),
  )
  let rx = fabric.submit(tx)
  assert_eq(rx.length(), 1)
  assert_eq(rx[0].vtime.ns(), 15L)
  assert_eq(fabric.lookahead().ns(), 5L)
  let bad_tx = @core.TxEvent::make(
    id=2,
    vtime=@core.VTime::from_ns(10L),
    channel_id=@core.ChannelId(1),
    seq=1,
    source=@core.EndpointId(1),
    target=@core.EndpointId(9),
    frame=@core.Frame::acquire(id=2).filled(payload=b"x"),
  )
  try ignore(fabric.submit(bad_tx)) catch {
    @core.TransportError::UnboundEndpoint(endpoint) =>
      assert_eq(endpoint.value(), 9)
    _ => fail("expected unbound endpoint")
  } noraise {
    _ => fail("expected unbound endpoint")
  }
}
