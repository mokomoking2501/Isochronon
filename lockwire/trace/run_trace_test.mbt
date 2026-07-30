///|
test "RunTrace owns one ordered terminal journal" {
  let config = run_configuration_digest(b"fixture")
  let header = RunTraceHeader::new(
    session_id="run-1",
    session_generation=1L,
    configuration_digest=config,
    backend_id="sim.fixture",
    backend_mode=@core.SimulationMode,
    clock_domain=@clock.DomainId::new(name="sim"),
    decorator_order=fixed_trace_decorator_order(),
  )
  let recorder = TraceRecorder::new(header)
  let payload = recorder.record_blob(b"frame")
  ignore(
    recorder.record(
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="sim"),
        ns=10L,
      ),
      kind=TxSubmitted,
      backend_mode=@core.SimulationMode,
      lease_id=Some(1L),
      blob_digest=Some(payload),
      detail="fixture",
    ),
  )
  let artifact = recorder.finish(
    RunTraceTerminal::new(kind=Committed, reason="done", loss_count=0),
  )
  assert_true(TraceChecker::new(artifact).passes())
  assert_eq(artifact.event_count(), 1)
  assert_eq(artifact.digest().to_hex().length(), 64)
  assert_eq(artifact.digest_hex(), artifact.digest().to_hex())
  assert_eq(MetricProjection::new(artifact).count(TxSubmitted), 1)
}

///|
test "RunTrace rejects reordered decorator stages" {
  let config = run_configuration_digest(b"fixture")
  try
    RunTraceHeader::new(
      session_id="run-1",
      session_generation=1L,
      configuration_digest=config,
      backend_id="sim.fixture",
      backend_mode=@core.SimulationMode,
      clock_domain=@clock.DomainId::new(name="sim"),
      decorator_order=[FaultStage, RecordingStage, BackendStage],
    )
  catch {
    InvalidHeader(_) => ()
    _ => fail("unexpected run trace error")
  } noraise {
    _ => fail("expected invalid decorator order")
  }
}

///|
test "RunTrace header rejects an empty clock domain" {
  try
    @trace.RunTraceHeader::new(
      session_id="empty-clock",
      session_generation=1L,
      configuration_digest=@trace.run_configuration_digest(b"fixture"),
      backend_id="sim.fixture",
      backend_mode=@core.SimulationMode,
      clock_domain=@clock.DomainId::new(name=""),
      decorator_order=@trace.fixed_trace_decorator_order(),
    )
  catch {
    @trace.InvalidHeader(_) => ()
    _ => fail("unexpected trace header error")
  } noraise {
    _ => fail("empty clock domain must be rejected")
  }
}

///|
test "RunTrace rejects cross-domain, orphan-parent, and false loss summary" {
  let header = RunTraceHeader::new(
    session_id="run-invariants",
    session_generation=1L,
    configuration_digest=run_configuration_digest(b"fixture"),
    backend_id="sim.fixture",
    backend_mode=@core.SimulationMode,
    clock_domain=@clock.DomainId::new(name="sim"),
    decorator_order=fixed_trace_decorator_order(),
  )
  let cross_domain = RunTrace::new(header)
  try
    cross_domain.append(
      RunEvent::new(
        event_id=1L,
        parent_id=None,
        at=@clock.DomainInstant::new(
          domain=@clock.DomainId::new(name="wall"),
          ns=1L,
        ),
        kind=ClockMeasurement,
        backend_mode=@core.SimulationMode,
        lease_id=None,
        blob_digest=None,
        detail="cross-domain",
      ),
    )
  catch {
    InvalidEvent(_) => ()
    _ => fail("unexpected cross-domain error")
  } noraise {
    _ => fail("expected cross-domain rejection")
  }
  let orphan = RunTrace::new(header)
  try
    orphan.append(
      RunEvent::new(
        event_id=2L,
        parent_id=Some(1L),
        at=@clock.DomainInstant::new(
          domain=@clock.DomainId::new(name="sim"),
          ns=1L,
        ),
        kind=ScenarioTransition,
        backend_mode=@core.SimulationMode,
        lease_id=None,
        blob_digest=None,
        detail="orphan",
      ),
    )
  catch {
    InvalidEvent(_) => ()
    _ => fail("unexpected orphan-parent error")
  } noraise {
    _ => fail("expected orphan-parent rejection")
  }
  let loss = RunTrace::new(header)
  loss.append(
    RunEvent::new(
      event_id=1L,
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="sim"),
        ns=1L,
      ),
      kind=Loss,
      backend_mode=@core.SimulationMode,
      lease_id=None,
      blob_digest=None,
      detail="bounded-loss",
    ),
  )
  try
    loss.finish(
      RunTraceTerminal::new(kind=Incomplete, reason="loss", loss_count=0),
    )
  catch {
    InvalidEvent(_) => ()
    _ => fail("unexpected loss-summary error")
  } noraise {
    _ => fail("expected loss-summary rejection")
  }
}
