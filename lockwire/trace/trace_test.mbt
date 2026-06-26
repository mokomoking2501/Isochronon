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
