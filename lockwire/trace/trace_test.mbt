///|
fn sample_tx_event() -> @core.TxEvent {
  let frame = @core.Frame::acquire(id=7).filled(payload=b"abc")
  @core.TxEvent::make(
    id=10,
    vtime=@core.VTime::from_ns(0L),
    channel_id=@core.ChannelId(3),
    seq=1,
    source=@core.EndpointId(1),
    target=@core.EndpointId(2),
    frame~,
  )
}

///|
fn sample_rx_event() -> @core.RxEvent {
  let tx = sample_tx_event()
  {
    id: 1010,
    parent_id: tx.id,
    vtime: @core.VTime::from_ns(5L),
    channel_id: tx.channel_id,
    seq: tx.seq,
    source: tx.source,
    target: tx.target,
    frame: tx.frame.sending().sent().receiving().received(),
  }
}

///|
test "recording replay digest and cursor are stable" {
  let recording = @trace.Recording::new()
  let tx = sample_tx_event()
  let rx = sample_rx_event()
  let tx_trace = recording.record_tx(
    tx,
    seed=42,
    rng_step=1,
    clock_domain="sim",
    node_id="n1",
    medium_id="p2p",
    backend=@core.SimNative,
  )
  let rx_trace = recording.record_rx(
    rx,
    seed=42,
    rng_step=2,
    clock_domain="sim",
    node_id="n2",
    medium_id="p2p",
    backend=@core.SimNative,
  )
  assert_true(tx_trace.direction is @trace.Tx)
  assert_true(rx_trace.direction is @trace.Rx)
  guard rx_trace.parent_id is Some(parent_id) else {
    abort("expected rx parent id")
  }
  assert_eq(parent_id, tx.id)
  let log = recording.get_log()
  assert_eq(log.len(), 2)
  let digest = log.digest(seed=42)
  assert_eq(digest.rng_steps, 2)
  assert_eq(digest.event_count, 2)
  let replay = @trace.Replay::from_log(log)
  let replay_digest = replay.digest(seed=42)
  assert_eq(replay_digest.state_digest, digest.state_digest)
  assert_eq(replay_digest.rng_steps, digest.rng_steps)
  assert_eq(replay_digest.event_count, digest.event_count)
  assert_eq(replay.remaining(), 2)
  match replay.peek() {
    Some(event) => assert_eq(event.event_id, tx.id)
    None => abort("expected first replay event")
  }
  ignore(replay.next_event())
  assert_eq(replay.remaining(), 1)
  ignore(replay.next_event())
  assert_true(replay.is_exhausted())
  assert_true(replay.next_event() is None)
}

///|
test "golden trace text exposes stable schema fields" {
  let log = @trace.TraceLog::new()
  log.append(
    @trace.tx_event_to_trace(
      sample_tx_event(),
      seed=42,
      rng_step=1,
      clock_domain="sim",
      node_id="n1",
      medium_id="p2p",
      backend=@core.SimNative,
    ),
  )
  let text = log.to_golden_text()
  assert_true(text.contains("event_id=10|parent_id=none|vtime_ns=0"))
  assert_true(text.contains("|clock_domain=sim|raw_ns=0|node_id=n1"))
  assert_true(text.contains("|channel_id=3|direction=tx|payload_digest="))
  assert_true(text.contains("|rng_step=1|seed=42|backend=sim-native"))
}

///|
test "payload digest placeholder is deterministic" {
  let digest_a = @trace.payload_digest_placeholder(b"abc")
  assert_eq(digest_a, @trace.payload_digest_placeholder(b"abc"))
  assert_true(digest_a != @trace.payload_digest_placeholder(b"abd"))
}

///|
test "portable trace digest ignores backend label only" {
  let native = @trace.TraceLog::new()
  let wasm = @trace.TraceLog::new()
  native.append(
    @trace.rx_event_to_trace(
      sample_rx_event(),
      seed=42,
      rng_step=1,
      clock_domain="sim",
      node_id="n2",
      medium_id="p2p",
      backend=@core.SimNative,
    ),
  )
  wasm.append(
    @trace.rx_event_to_trace(
      sample_rx_event(),
      seed=42,
      rng_step=1,
      clock_domain="sim",
      node_id="n2",
      medium_id="p2p",
      backend=@core.SimWasm,
    ),
  )
  assert_true(native.digest(seed=42) != wasm.digest(seed=42))
  assert_true(native.portable_digest(seed=42) == wasm.portable_digest(seed=42))
}

///|
test "runtime benchmark report keeps unsupported performance fields explicit" {
  let log = @trace.TraceLog::new()
  log.append(
    @trace.rx_event_to_trace(
      sample_rx_event(),
      seed=42,
      rng_step=1,
      clock_domain="sim",
      node_id="p2p",
      medium_id="p2p",
      backend=@core.SimNative,
    ),
  )
  let report = log.benchmark_report(
    scenario="p2p",
    seed=42,
    backend=@core.SimNative,
    copies_per_frame=0,
  )
  assert_true(report.passes_offline_boundary())
  assert_true(report.metric_value("events/run") == Some(1L))
  assert_true(report.metric_status("events/s") == Some(@trace.Unsupported))
  assert_true(
    report.metric_status("trace-throughput") == Some(@trace.Unsupported),
  )
  assert_true(report.metric_status("alloc/event") == Some(@trace.Unsupported))
  assert_true(report.metric_value("copy/frame") == Some(0L))
  assert_eq(report.unsupported_count(), 3)
  assert_eq(report.missing_count(), 0)
  assert_false(report.hard_realtime_claim)
  assert_false(report.live_io_evidence)
  let text = report.to_text()
  assert_true(text.contains("benchmark=p2p|seed=42|backend=sim-native"))
  assert_true(text.contains("metric=events/s|status=unsupported"))
  assert_true(text.contains("metric=copy/frame|status=measured|value=0"))
}

///|
test "trace artifact exports imports and preserves replay digest" {
  let log = @trace.TraceLog::new()
  log.append(
    @trace.TraceEvent::make(
      event_id=1,
      parent_id=None,
      vtime=@core.VTime::from_ns(10L),
      clock_domain="sim",
      raw_ns=10L,
      node_id="node|a",
      medium_id="p2p",
      channel_id=Some(@core.ChannelId(7)),
      direction=@trace.Meta,
      payload_digest=None,
      rng_step=1,
      seed=42,
      backend=@core.SimNative,
      label="artifact|roundtrip",
    ),
  )
  log.append(
    @trace.rx_event_to_trace(
      sample_rx_event(),
      seed=42,
      rng_step=2,
      clock_domain="sim",
      node_id="n2",
      medium_id="p2p",
      backend=@core.SimNative,
    ),
  )
  let artifact = log.to_artifact(seed=42)
  assert_true(artifact.format is @trace.IsoTraceTextV1)
  assert_eq(artifact.sidecar.event_count, 2)
  assert_true(artifact.sidecar.clock_domains == ["sim"])
  assert_true(artifact.sidecar.backend_labels == ["sim-native"])
  assert_true(artifact.sidecar.pcapng_blocker is None)
  let imported = artifact.import_log()
  assert_eq(imported.len(), log.len())
  assert_true(imported.digest(seed=42) == log.digest(seed=42))
  assert_true(artifact.replay_digest() == log.digest(seed=42))
}

///|
test "trace artifact text parser preserves sidecar and trace digest" {
  let log = @trace.TraceLog::new()
  log.append(
    @trace.tx_event_to_trace(
      sample_tx_event(),
      seed=42,
      rng_step=1,
      clock_domain="sim",
      node_id="n1",
      medium_id="p2p",
      backend=@core.SimNative,
    ),
  )
  let artifact = @trace.TraceArtifact::from_log(log, seed=42)
  let text = artifact.to_text()
  assert_true(text.contains("# lockwire-trace-artifact-v1"))
  assert_true(text.contains("pcapng_route=pcapng-epb+custom-block-sidecar-v1"))
  assert_true(text.contains("-- trace --"))
  let parsed = @trace.parse_trace_artifact_text(text)
  assert_eq(parsed.sidecar.digest_state, artifact.sidecar.digest_state)
  assert_true(parsed.replay_digest() == artifact.replay_digest())
}

///|
test "trace artifact pcapng round trips through custom block" {
  let log = @trace.TraceLog::new()
  log.append(
    @trace.tx_event_to_trace(
      sample_tx_event(),
      seed=42,
      rng_step=1,
      clock_domain="sim",
      node_id="n1",
      medium_id="p2p",
      backend=@core.SimNative,
    ),
  )
  log.append(
    @trace.TraceEvent::make(
      event_id=77,
      parent_id=Some(10),
      vtime=@core.VTime::from_ns(12000L),
      clock_domain="sim",
      raw_ns=12000L,
      node_id="node-a",
      medium_id="p2p",
      channel_id=Some(@core.ChannelId(3)),
      direction=@trace.Meta,
      payload_digest=None,
      rng_step=2,
      seed=42,
      backend=@core.SimNative,
      label="pcapng-sidecar",
    ),
  )
  let artifact = log.to_artifact(seed=42)
  let bytes = artifact.to_pcapng()
  assert_true(bytes.length() > artifact.to_text().length())
  assert_eq(bytes[0].to_int(), 0x0A)
  assert_eq(bytes[1].to_int(), 0x0D)
  assert_eq(bytes[2].to_int(), 0x0D)
  assert_eq(bytes[3].to_int(), 0x0A)
  let parsed = @trace.parse_trace_pcapng(bytes)
  assert_true(parsed.sidecar.pcapng_blocker is None)
  assert_eq(parsed.sidecar.pcapng_route, "pcapng-epb+custom-block-sidecar-v1")
  assert_true(parsed.import_log().digest(seed=42) == log.digest(seed=42))
  assert_true(parsed.replay_digest() == artifact.replay_digest())
}

///|
test "trace pcapng parser rejects missing custom block" {
  let result : Result[@trace.TraceArtifact, Error] = Result::Ok(
    @trace.parse_trace_pcapng(b"\x0A\x0D\x0D\x0A"),
  ) catch {
    err => Result::Err(err)
  }
  guard result is Err(@trace.TraceArtifactError::InvalidArtifact(_)) else {
    fail("expected invalid pcapng")
  }
}

///|
test "trace artifact parser rejects missing header" {
  let result : Result[@trace.TraceArtifact, Error] = Result::Ok(
    @trace.parse_trace_artifact_text("format=isotrace-text-v1"),
  ) catch {
    err => Result::Err(err)
  }
  guard result is Err(@trace.TraceArtifactError::InvalidArtifact(_)) else {
    fail("expected invalid artifact error")
  }
}

///|
test "trace artifact parser rejects sidecar metadata mismatch" {
  let log = @trace.TraceLog::new()
  log.append(
    @trace.tx_event_to_trace(
      sample_tx_event(),
      seed=42,
      rng_step=1,
      clock_domain="sim",
      node_id="n1",
      medium_id="p2p",
      backend=@core.SimNative,
    ),
  )
  let text = @trace.TraceArtifact::from_log(log, seed=42).to_text()
  let tampered = text.replace(
    old="backend_labels=sim-native",
    new="backend_labels=sim-wasm",
  )
  let result : Result[@trace.TraceArtifact, Error] = Result::Ok(
    @trace.parse_trace_artifact_text(tampered),
  ) catch {
    err => Result::Err(err)
  }
  guard result is Err(@trace.TraceArtifactError::InvalidArtifact(_)) else {
    fail("expected sidecar mismatch")
  }
}
