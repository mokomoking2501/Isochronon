///|
fn trace_event(
  id : Int,
  label : String,
  node_id : String,
  direction : @trace.TraceDirection,
  vtime_ns : Int64,
  raw_ns : Int64,
  payload_digest : Int?,
) -> @trace.TraceEvent {
  @trace.TraceEvent::make(
    event_id=id,
    parent_id=None,
    vtime=@core.VTime::from_ns(vtime_ns),
    clock_domain="sim",
    raw_ns~,
    node_id~,
    medium_id="trace",
    channel_id=None,
    direction~,
    payload_digest~,
    rng_step=id,
    seed=42,
    backend=@core.SimNative,
    label~,
  )
}

///|
fn positive_axis_trace() -> @trace.TraceLog {
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      1,
      "axis.lifecycle.enable",
      "controller",
      @trace.Tx,
      0L,
      0L,
      None,
    ),
  )
  log.append(
    trace_event(
      2,
      "axis.statusword.ack",
      "controller",
      @trace.Rx,
      100L,
      100L,
      Some(10),
    ),
  )
  log.append(
    trace_event(
      3,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      200L,
      200L,
      Some(1234),
    ),
  )
  log.append(
    trace_event(
      4,
      "axis.actual_position.signal",
      "controller",
      @trace.Rx,
      300L,
      300L,
      Some(1200),
    ),
  )
  log
}

///|
test "axis authority contracts lint and monitor positive trace" {
  let registry = @isocontract.axis_authority_contracts()
  assert_true(registry.lint().passes())
  let report = @isocontract.ObjectMonitor::new(registry~).check_trace(
    positive_axis_trace(),
  )
  assert_true(report.passes())
  assert_eq(report.checked_events, 4)
}

///|
test "object monitor rejects unauthorized command" {
  let registry = @isocontract.axis_authority_contracts()
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      10,
      "axis.target_position.command",
      "remote",
      @trace.Tx,
      0L,
      0L,
      Some(123),
    ),
  )
  let report = @isocontract.ObjectMonitor::new(registry~).check_trace(log)
  assert_true(!report.passes())
  assert_eq(report.violations[0].object_id, "axis.target_position")
}

///|
test "object monitor rejects stale command" {
  let registry = @isocontract.axis_authority_contracts()
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      11,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      0L,
      2_000_001L,
      Some(123),
    ),
  )
  let report = @isocontract.ObjectMonitor::new(registry~).check_trace(log)
  assert_true(!report.passes())
  assert_eq(report.violations[0].object_id, "axis.target_position")
}

///|
test "object monitor rejects command after fault" {
  let registry = @isocontract.axis_authority_contracts()
  let log = @trace.TraceLog::new()
  log.append(
    trace_event(
      20,
      "axis.lifecycle.fault",
      "controller",
      @trace.Fault,
      0L,
      0L,
      None,
    ),
  )
  log.append(
    trace_event(
      21,
      "axis.target_position.command",
      "controller",
      @trace.Tx,
      10L,
      10L,
      Some(1),
    ),
  )
  let report = @isocontract.ObjectMonitor::new(registry~).check_trace(log)
  assert_true(!report.passes())
  assert_eq(report.violations[0].object_id, "axis.target_position")
}

///|
test "contract lint rejects duplicates and invalid timing" {
  let bad_contract = @isocontract.ObjectContract::make(
    id="axis.target_position",
    kind=@isocontract.Command,
    schema=@isocontract.I32,
    timing=@isocontract.TimingContract::make(max_age_ns=-1L),
    safety=@isocontract.SafetyContract::make(authority=@isocontract.ReadOnly),
  )
  let registry = @isocontract.ContractRegistry::new()
    .with_object(bad_contract)
    .with_object(bad_contract)
  let report = registry.lint()
  assert_true(!report.passes())
  assert_true(report.issues.length() >= 3)
}
