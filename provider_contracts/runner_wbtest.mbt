///|
fn runner_trace_fixture(
  session_id : String,
  terminal_kind : @trace.RunTerminalKind,
  reason? : String = "fixture",
) -> @trace.RunTraceArtifact {
  let recorder = @trace.TraceRecorder::new(
    try! @trace.RunTraceHeader::new(
      session_id~,
      session_generation=1L,
      configuration_digest=@trace.run_configuration_digest(b"configuration"),
      backend_id="backend",
      backend_mode=@core.SimulationMode,
      clock_domain=@clock.DomainId::new(name="simulation"),
      decorator_order=@trace.fixed_trace_decorator_order(),
    ),
  )
  try! recorder.finish(
    try! @trace.RunTraceTerminal::new(kind=terminal_kind, reason~, loss_count=0),
  )
}

///|
fn validate_runner_trace_fixture(
  trace : @trace.RunTraceArtifact,
  expected_terminal_reason : String?,
) -> Unit raise ProviderCompositionError {
  validate_runner_trace(
    trace,
    expected_session_id="session",
    expected_generation=1L,
    expected_configuration_digest=@trace.run_configuration_digest(
      b"configuration",
    ).to_hex(),
    expected_backend_id="backend",
    expected_backend_mode=@core.SimulationMode,
    expected_clock_domain="simulation",
    expected_decorator_order=@trace.fixed_trace_decorator_order(),
    expected_terminal_reason~,
  )
}

///|
test "prepared runner trace provenance and terminal branch are exact" {
  validate_runner_trace_fixture(
    runner_trace_fixture("session", @trace.Committed),
    None,
  )
  try
    validate_runner_trace_fixture(
      runner_trace_fixture("wrong-session", @trace.Committed),
      None,
    )
  catch {
    ProviderExecutionFailed(_) => ()
    error => fail("unexpected header mismatch error: \{Repr(error)}")
  } noraise {
    _ => fail("wrong trace header was accepted")
  }
  try
    validate_runner_trace_fixture(
      runner_trace_fixture("session", @trace.Aborted),
      None,
    )
  catch {
    ProviderExecutionFailed(_) => ()
    error => fail("unexpected stop-terminal mismatch: \{Repr(error)}")
  } noraise {
    _ => fail("stop accepted an aborted trace")
  }
  validate_runner_trace_fixture(
    runner_trace_fixture("session", @trace.Incomplete),
    Some("fixture"),
  )
  try
    validate_runner_trace_fixture(
      runner_trace_fixture("session", @trace.Aborted, reason="wrong"),
      Some("fixture"),
    )
  catch {
    ProviderExecutionFailed(_) => ()
    error => fail("unexpected cancel-reason mismatch: \{Repr(error)}")
  } noraise {
    _ => fail("cancel accepted a trace with a different terminal reason")
  }
}
