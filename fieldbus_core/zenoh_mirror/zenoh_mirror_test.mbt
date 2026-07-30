///|
test "zenoh mirror capability vector stays non live and non realtime" {
  let caps = @zenoh_mirror.ZenohMirrorCapabilities::local_non_live()
  assert_eq(caps.medium_id, @zenoh_mirror.zenoh_mirror_medium_id())
  assert_true(caps.object_mirror)
  assert_true(caps.partitionable)
  assert_true(!caps.protocol_session)
  assert_true(!caps.bounded_delay)
  assert_true(!caps.total_order_delivery)
  assert_true(!caps.hard_realtime_sink)
  assert_true(!caps.is_hard_realtime_evidence())
}

///|
test "zenoh cia402 mirrors expose stable key expressions" {
  let mirrors = @zenoh_mirror.zenoh_cia402_mirrors(axis_id=3)
  assert_eq(mirrors.length(), 6)
  assert_eq(mirrors[0].object_id, "axis.controlword")
  assert_eq(mirrors[0].key, "cell/axis/3/command/controlword")
  assert_eq(mirrors[0].mirror_kind.label(), "command_buffer")
  assert_eq(mirrors[1].key, "cell/axis/3/state/statusword")
  assert_eq(mirrors[3].key, "cell/axis/3/command/target-position")
  assert_eq(mirrors[5].key, "cell/axis/3/event/fault")
  assert_true(mirrors[3].behavior.contains("bounded delay"))
}

///|
test "zenoh key bindings lint and reuse cia402 contracts" {
  let registry = @zenoh_mirror.zenoh_cia402_contracts(axis_id=1)
  let report = registry.lint()
  assert_true(report.passes())
  assert_eq(registry.objects.length(), 6)
  for object in registry.objects {
    assert_eq(object.bindings.length(), 1)
    let binding = object.bindings[0]
    assert_eq(binding.medium_id, @zenoh_mirror.zenoh_mirror_medium_id())
    assert_true(binding.kind == @isocontract.ZenohKey)
    assert_true(binding.key.length() > 0)
  }
  assert_eq(registry.objects[0].id, "axis.controlword")
  assert_true(registry.objects[0].kind == @isocontract.Command)
  assert_true(registry.objects[1].kind == @isocontract.Signal)
  assert_true(registry.objects[5].kind == @isocontract.Event)
}

///|
test "zenoh mirror fixture is monitor compatible and keeps meta separate" {
  let trace = @zenoh_mirror.zenoh_cia402_trace_fixture(axis_id=1)
  assert_eq(trace.event_count(), 11)
  let events = trace.events()
  assert_eq(events[0].detail(), "zenoh.mirror.session.open")
  assert_eq(events[6].detail(), "zenoh.mirror.diagnostic.partitionable")
  assert_eq(events[10].detail(), "zenoh.mirror.session.close")
  assert_true(events[0].direction() == @trace.MetaDirection)
  assert_true(events[6].direction() == @trace.MetaDirection)
  assert_true(events[10].direction() == @trace.MetaDirection)
  let object_report = @isocontract.ObjectMonitor::new(
    registry=@zenoh_mirror.zenoh_cia402_contracts(axis_id=1),
  ).check_trace(trace)
  assert_true(object_report.passes())
  assert_eq(object_report.checked_events, 8)
  let projection = @zenoh_mirror.zenoh_cia402_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let protocol_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(trace)
  assert_true(protocol_report.passes())
  assert_eq(protocol_report.matched_steps, 8)
  let combined = @zenoh_mirror.zenoh_cia402_observer_report(axis_id=1)
  assert_true(combined.passes())
  assert_eq(combined.checked_events, 8)
  assert_eq(combined.matched_steps, 8)
}

///|
test "zenoh mirror report passes without hard realtime evidence" {
  let report = @zenoh_mirror.zenoh_cia402_mirror_report(axis_id=2)
  assert_true(report.passes())
  assert_eq(report.object_count, 6)
  assert_eq(report.binding_count, 6)
  assert_eq(report.trace_event_count, 11)
  assert_eq(report.checked_events, 8)
  assert_eq(report.matched_steps, 8)
  assert_true(!report.hard_realtime_evidence)
  assert_true(!report.capabilities.bounded_delay)
}
