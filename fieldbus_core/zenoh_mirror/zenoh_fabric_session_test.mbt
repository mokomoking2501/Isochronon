///|
test "zenoh fabric session report reuses k1 fabric evidence" {
  let report = @zenoh_mirror.zenoh_fabric_session_report(seed=44, axis_id=1)
  assert_true(report.passes())
  assert_eq(report.fabric_capabilities.family(), @sim.FabricModel)
  assert_true(report.fabric_capabilities.is_deterministic())
  assert_eq(report.partition_count, 1)
  assert_eq(report.heal_count, 1)
  assert_eq(report.drop_count, 1)
  assert_eq(report.late_count, 1)
  assert_eq(report.reorder_count, 1)
  assert_true(report.late_delivery_boundary_ns > 0L)
  assert_true(!report.live_interop_evidence)
  assert_true(report.liveness_boundary.contains("local replay"))
}

///|
test "zenoh fabric session trace keeps fabric envelope out of object fault path" {
  let trace = @zenoh_mirror.zenoh_fabric_session_trace_fixture(
    seed=45,
    axis_id=2,
  )
  assert_eq(trace.event_count(), 21)
  assert_true(trace_has_label(trace, "zenoh.session.fabric.partition"))
  assert_true(trace_has_label(trace, "zenoh.session.fabric.heal"))
  assert_true(trace_has_label(trace, "zenoh.session.fabric.drop.partition"))
  assert_true(trace_has_label(trace, "zenoh.session.fabric.rx.late"))
  assert_true(trace_has_label(trace, "zenoh.session.fabric.rx.reordered"))
  assert_true(no_fabric_session_fault_direction(trace))
  let object_report = @isocontract.ObjectMonitor::new(
    registry=@zenoh_mirror.zenoh_cia402_contracts(axis_id=2),
  ).check_trace(trace)
  assert_true(object_report.passes())
  assert_eq(object_report.checked_events, 8)
}

///|
test "zenoh fabric session still passes protocol and observer monitors" {
  let report = @zenoh_mirror.zenoh_fabric_session_observer_report(
    seed=46,
    axis_id=1,
  )
  assert_true(report.passes())
  assert_eq(report.checked_events, 8)
  assert_eq(report.matched_steps, 8)
  let projection = @zenoh_mirror.zenoh_cia402_protocol().project(
    @protocol_ast.role(name="controller"),
  )
  let protocol_report = @protocol_ast.ProtocolMonitor::new(
    local_protocol=projection,
  ).check_trace(
    @zenoh_mirror.zenoh_fabric_session_trace_fixture(seed=46, axis_id=1),
  )
  assert_true(protocol_report.passes())
  assert_eq(protocol_report.matched_steps, 8)
}

///|
fn trace_has_label(trace : @trace.RunTraceArtifact, label : String) -> Bool {
  let mut found = false
  for event in trace.events() {
    if event.detail() == label {
      found = true
    }
  }
  found
}

///|
fn no_fabric_session_fault_direction(trace : @trace.RunTraceArtifact) -> Bool {
  let mut ok = true
  for event in trace.events() {
    if event.medium() == "zenoh.fabric.session" &&
      event.direction() == @trace.FaultDirection {
      ok = false
    }
  }
  ok
}
