///|
test "assignment session identity is collision safe and exact" {
  let first = assignment_session_identity(
    "session", "a", "bc", "role", "provider", "runner", "backend",
  )
  let second = assignment_session_identity(
    "session", "ab", "c", "role", "provider", "runner", "backend",
  )
  let third = assignment_session_identity(
    "session", "a", "bc", "other-role", "provider", "runner", "backend",
  )
  let fourth = assignment_session_identity(
    "session", "a", "bc", "role", "provider", "runner", "other-backend",
  )
  assert_true(first != second)
  assert_true(first != third)
  assert_true(first != fourth)
  assert_eq(
    first,
    assignment_session_identity(
      "session", "a", "bc", "role", "provider", "runner", "backend",
    ),
  )
}

///|
test "composition rejects a configuration factory that changes session identity" {
  validate_configuration_session_identity("expected", "expected")
  try validate_configuration_session_identity("expected", "malicious") catch {
    InvalidComposition(_) => ()
    error => fail("unexpected configuration identity error: \{Repr(error)}")
  } noraise {
    _ => fail("configuration session identity mismatch was accepted")
  }
}

///|
test "artifact trace wire preserves Lockwire canonical bytes and orphan blobs" {
  let recorder = @trace.TraceRecorder::new(
    try! @trace.RunTraceHeader::new(
      session_id="trace-wire",
      session_generation=1L,
      configuration_digest=@trace.run_configuration_digest(b"configuration"),
      backend_id="backend",
      backend_mode=@core.SimulationMode,
      clock_domain=@clock.DomainId::new(name="simulation"),
      decorator_order=@trace.fixed_trace_decorator_order(),
    ),
  )
  let orphan = try! recorder.record_blob(b"orphan")
  let trace = try! recorder.finish_committed()
  let wire = trace_wire_from_trace(
    "provider", "deployment", "task-binding", "protocol-role", trace,
  )
  assert_eq(wire.trace_digest, trace.digest_hex())
  assert_eq(wire.canonical_octets.length(), trace.canonical_bytes().length())
  assert_eq(wire.blobs.length(), 1)
  assert_eq(wire.blobs[0].digest, orphan.to_hex())
  assert_eq(
    wire.blobs[0].octets,
    b"orphan".to_array().map(byte => byte.to_int()),
  )
}
