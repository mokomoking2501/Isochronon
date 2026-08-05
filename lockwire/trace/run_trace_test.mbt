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
  let orphan = recorder.record_blob(b"orphan")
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
  let canonical = artifact.canonical_bytes()
  assert_true(canonical.length() > 0)
  let canonical_array = canonical.to_array()
  canonical_array[0] = 0
  assert_true(artifact.canonical_bytes()[0] != 0)
  assert_eq(MetricProjection::new(artifact).count(TxSubmitted), 1)
  let blobs = artifact.blobs()
  assert_eq(blobs.length(), 2)
  assert_true(blobs.any(item => item.digest_hex() == payload.to_hex()))
  assert_true(blobs.any(item => item.digest_hex() == orphan.to_hex()))
  assert_eq(
    blobs.filter(item => item.digest_hex() == orphan.to_hex())[0].bytes(),
    b"orphan",
  )
  blobs.clear()
  assert_eq(artifact.blobs().length(), 2)
  let reopened = RunTraceArtifact::from_canonical_bytes(
    artifact.canonical_bytes(),
  )
  assert_eq(reopened.digest_hex(), artifact.digest_hex())
  assert_eq(reopened.canonical_bytes(), artifact.canonical_bytes())
  assert_eq(reopened.event_blob(reopened.events()[0]), Some(b"frame"))
  assert_true(TraceChecker::new(reopened).passes())
}

///|
test "RunTrace canonical v2 rejects changed persisted blob bytes" {
  let recorder = TraceRecorder::fixture(seed=19)
  let digest = recorder.record_blob(b"wire-frame")
  ignore(
    recorder.record(
      parent_id=None,
      at=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="simulation"),
        ns=1L,
      ),
      kind=TxAcceptedByBackend,
      backend_mode=@core.SimulationMode,
      lease_id=Some(1L),
      blob_digest=Some(digest),
      detail="persisted-frame",
    ),
  )
  let artifact = recorder.finish_committed()
  let changed = artifact.canonical_bytes().to_array()
  let needle = @utf8.encode("blob-hex:20:776972652d6672616d65")
  let mut start = -1
  for index in 0..<(changed.length() - needle.length() + 1) {
    let mut matched = true
    for offset in 0..<needle.length() {
      if changed[index + offset] != needle[offset] {
        matched = false
      }
    }
    if matched {
      start = index
      break
    }
  }
  assert_true(start >= 0)
  changed[start + needle.length() - 1] = b'4'
  try RunTraceArtifact::from_canonical_bytes(Bytes::from_array(changed)) catch {
    InvalidCanonicalArtifact(_) => ()
    _ => fail("unexpected canonical trace error")
  } noraise {
    _ => fail("tampered blob bytes must be rejected")
  }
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
  let missing_blob = RunTrace::new(header)
  let unknown_blob = @isocontent.ContentDigest::parse_hex(
    @trace.RunTraceBlobContent,
    "0".repeat(64),
  )
  try
    missing_blob.append(
      RunEvent::new(
        event_id=1L,
        parent_id=None,
        at=@clock.DomainInstant::new(
          domain=@clock.DomainId::new(name="sim"),
          ns=1L,
        ),
        kind=TxAcceptedByBackend,
        backend_mode=@core.SimulationMode,
        lease_id=Some(1L),
        blob_digest=Some(unknown_blob),
        detail="missing-blob",
      ),
    )
  catch {
    MissingBlob(_) => ()
    _ => fail("unexpected missing-blob error")
  } noraise {
    _ => fail("expected missing-blob rejection")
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

///|
test "RunTrace indexed hot path preserves maximum bounded trace semantics" {
  let domain = @clock.DomainId::new(name="indexed-stress")
  let trace = RunTrace::new(
    RunTraceHeader::new(
      session_id="indexed-stress",
      session_generation=1L,
      configuration_digest=run_configuration_digest(b"indexed-stress"),
      backend_id="sim.indexed-stress",
      backend_mode=@core.SimulationMode,
      clock_domain=domain,
      decorator_order=fixed_trace_decorator_order(),
    ),
  )
  let blobs : Array[@isocontent.ContentDigest[RunTraceBlobDomain]] = []
  for index in 0..<4096 {
    blobs.push(trace.record_blob(@utf8.encode("frame-" + index.to_string())))
  }
  let duplicate = trace.record_blob(b"frame-0")
  assert_eq(duplicate.to_hex(), blobs[0].to_hex())
  for index in 0..<16384 {
    let event_id = index.to_int64() * 2L + 1L
    trace.append(
      RunEvent::new(
        event_id~,
        parent_id=if index == 0 { None } else { Some(event_id - 2L) },
        at=@clock.DomainInstant::new(domain~, ns=index.to_int64()),
        kind=TxAcceptedByBackend,
        backend_mode=@core.SimulationMode,
        lease_id=Some(index.to_int64() + 1L),
        blob_digest=Some(blobs[index % blobs.length()]),
        detail="indexed",
      ),
    )
  }
  trace.finish(
    RunTraceTerminal::new(kind=Committed, reason="bounded", loss_count=0),
  )
  let artifact = trace.artifact()
  assert_eq(artifact.event_count(), 16384)
  assert_eq(artifact.blobs().length(), 4096)
  assert_true(TraceChecker::new(artifact).passes())
  let reopened = RunTraceArtifact::from_canonical_bytes(
    artifact.canonical_bytes(),
  )
  assert_eq(reopened.digest_hex(), artifact.digest_hex())
  assert_eq(reopened.event_count(), 16384)
  assert_eq(reopened.blobs().length(), 4096)
  assert_eq(
    reopened.event_blob(reopened.events()[16383]),
    Some(@utf8.encode("frame-4095")),
  )
}
