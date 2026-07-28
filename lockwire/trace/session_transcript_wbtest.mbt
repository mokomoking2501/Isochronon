///|
fn session_test_header(
  policy? : @session.RecordingPolicy = @session.Replayable,
  view? : TranscriptView = ProtocolView,
) -> SessionTraceHeader raise SessionTraceError {
  SessionTraceHeader::new(
    epoch_id=7L,
    epoch_generation=1L,
    run_config_digest=101L,
    negotiated_capabilities_digest=202L,
    decorator_pipeline_digest=303L,
    recording_policy=policy,
    replay_view=view,
    link_family=@session.Ethernet,
  )
}

///|
fn session_test_budget(
  max_events? : Int = 8,
  max_payload_octets? : Int = 1024,
  chunk_event_count? : Int = 2,
  chunk_octets? : Int = 256,
  max_pending_chunks? : Int = 4,
) -> TraceBudget raise SessionTraceError {
  TraceBudget::new(
    max_events~,
    max_payload_octets~,
    chunk_event_count~,
    chunk_octets~,
    max_pending_chunks~,
  )
}

///|
fn session_test_event(
  point : @session.TruthPoint,
  direction : TranscriptDirection,
  logical_ns : Int64,
  local_sequence : Int64,
  payload : Bytes,
) -> SessionTraceEventInput raise SessionTraceError {
  SessionTraceEventInput::new(
    truth_point=point,
    direction~,
    logical_ns~,
    task_id=1,
    channel_id=2,
    local_sequence~,
    parent_event_id=None,
    payload~,
  )
}

///|
fn session_test_committed_artifact() -> SessionTraceArtifact raise SessionTraceError {
  let recorder = SessionRecorder::new(
    header=session_test_header(),
    budget=session_test_budget(),
    failure_policy=AbortOnLoss,
    sink=MemoryTraceSink::new(),
  )
  ignore(
    recorder.record(
      session_test_event(
        @session.ProtocolTx,
        TranscriptTx,
        10L,
        1L,
        b"\x01\x02\x03",
      ),
    ),
  )
  ignore(
    recorder.record(
      session_test_event(
        @session.ProtocolRx,
        TranscriptRx,
        20L,
        2L,
        b"\x04\x05",
      ),
    ),
  )
  recorder.commit()
}

///|
test "Session transcript commits and strict duplex replay exhausts exactly" {
  let artifact = session_test_committed_artifact()
  assert_true(artifact.is_complete())
  assert_eq(artifact.event_count(), 2)
  assert_eq(artifact.packet_count(), 2)
  assert_eq(artifact.terminal().kind, TranscriptCommit)
  let replay = StrictDuplexReplay::open(
    artifact~,
    expected_capabilities_digest=202L,
    expected_decorator_pipeline_digest=303L,
    view=ProtocolView,
  )
  replay.expect_tx(@session.ProtocolTx, 10L, b"\x01\x02\x03")
  let rx = replay.next_rx(20L)
  assert_eq(rx.payload, b"\x04\x05")
  replay.finish()
}

///|
test "transcript event inputs are one-shot authority values" {
  let recorder = SessionRecorder::new(
    header=session_test_header(),
    budget=session_test_budget(),
    failure_policy=AbortOnLoss,
    sink=MemoryTraceSink::new(),
  )
  let input = session_test_event(
    @session.ProtocolTx,
    TranscriptTx,
    10L,
    1L,
    b"\x01",
  )
  ignore(recorder.record(input))
  let reused : Result[RecordOutcome, Error] = Result::Ok(recorder.record(input)) catch {
    error => Err(error)
  }
  guard reused is Err(SessionTraceError::InvalidConfig(_)) else {
    fail("same transcript input must not mint duplicate authority facts")
  }
  let non_monotonic : Result[RecordOutcome, Error] = Result::Ok(
    recorder.record(
      session_test_event(@session.ProtocolTx, TranscriptTx, 11L, 1L, b"\x02"),
    ),
  ) catch {
    error => Err(error)
  }
  guard non_monotonic is Err(SessionTraceError::InvalidConfig(_)) else {
    fail("task/channel operation context must be sequence monotonic")
  }
  ignore(recorder.abort("one-shot input test"))
}

///|
test "strict replay fails closed on mismatch exhaustion and unexhausted input" {
  let mismatch = StrictDuplexReplay::open(
    artifact=session_test_committed_artifact(),
    expected_capabilities_digest=202L,
    expected_decorator_pipeline_digest=303L,
    view=ProtocolView,
  )
  let mismatch_result : Result[Unit, Error] = Result::Ok(
    mismatch.expect_tx(@session.ProtocolTx, 10L, b"\x01\x02\x04"),
  ) catch {
    error => Err(error)
  }
  guard mismatch_result is Err(SessionTraceError::ReplayMismatch(_)) else {
    fail("expected strict replay payload mismatch")
  }
  let unexhausted = StrictDuplexReplay::open(
    artifact=session_test_committed_artifact(),
    expected_capabilities_digest=202L,
    expected_decorator_pipeline_digest=303L,
    view=ProtocolView,
  )
  let finish_result : Result[Unit, Error] = Result::Ok(unexhausted.finish()) catch {
    error => Err(error)
  }
  guard finish_result is Err(SessionTraceError::ReplayMismatch(_)) else {
    fail("expected unexhausted transcript failure")
  }
  let exhausted = StrictDuplexReplay::open(
    artifact=session_test_committed_artifact(),
    expected_capabilities_digest=202L,
    expected_decorator_pipeline_digest=303L,
    view=ProtocolView,
  )
  exhausted.expect_tx(@session.ProtocolTx, 10L, b"\x01\x02\x03")
  ignore(exhausted.next_rx(20L))
  let extra_result : Result[Unit, Error] = Result::Ok(
    exhausted.expect_tx(@session.ProtocolTx, 30L, b"\x00"),
  ) catch {
    error => Err(error)
  }
  guard extra_result is Err(SessionTraceError::ReplayExhausted) else {
    fail("expected replay exhaustion")
  }
}

///|
test "strict replay checks NegotiatedCapabilities digest and view" {
  let digest_result : Result[StrictDuplexReplay, Error] = Result::Ok(
    StrictDuplexReplay::open(
      artifact=session_test_committed_artifact(),
      expected_capabilities_digest=999L,
      expected_decorator_pipeline_digest=303L,
      view=ProtocolView,
    ),
  ) catch {
    error => Err(error)
  }
  guard digest_result is Err(SessionTraceError::ReplayMismatch(_)) else {
    fail("expected capability digest mismatch")
  }
  let view_result : Result[StrictDuplexReplay, Error] = Result::Ok(
    StrictDuplexReplay::open(
      artifact=session_test_committed_artifact(),
      expected_capabilities_digest=202L,
      expected_decorator_pipeline_digest=303L,
      view=WireView,
    ),
  ) catch {
    error => Err(error)
  }
  guard view_result is Err(SessionTraceError::ReplayMismatch(_)) else {
    fail("expected replay view mismatch")
  }
  let pipeline_result : Result[StrictDuplexReplay, Error] = Result::Ok(
    StrictDuplexReplay::open(
      artifact=session_test_committed_artifact(),
      expected_capabilities_digest=202L,
      expected_decorator_pipeline_digest=404L,
      view=ProtocolView,
    ),
  ) catch {
    error => Err(error)
  }
  guard pipeline_result is Err(SessionTraceError::ReplayMismatch(_)) else {
    fail("expected decorator pipeline digest mismatch")
  }
}

///|
test "Forensic transcript records four stages while replay selects one view" {
  let recorder = SessionRecorder::new(
    header=session_test_header(policy=@session.Forensic, view=ProtocolView),
    budget=session_test_budget(),
    failure_policy=AbortOnLoss,
    sink=MemoryTraceSink::new(),
  )
  ignore(
    recorder.record(
      session_test_event(@session.ProtocolTx, TranscriptTx, 10L, 1L, b"\x01"),
    ),
  )
  ignore(
    recorder.record(
      session_test_event(@session.WireTx, TranscriptTx, 11L, 2L, b"\x02"),
    ),
  )
  ignore(
    recorder.record(
      session_test_event(@session.WireRx, TranscriptRx, 19L, 3L, b"\x03"),
    ),
  )
  ignore(
    recorder.record(
      session_test_event(@session.ProtocolRx, TranscriptRx, 20L, 4L, b"\x04"),
    ),
  )
  let artifact = recorder.commit()
  assert_eq(artifact.event_count(), 4)
  let replay = StrictDuplexReplay::open(
    artifact~,
    expected_capabilities_digest=202L,
    expected_decorator_pipeline_digest=303L,
    view=ProtocolView,
  )
  replay.expect_tx(@session.ProtocolTx, 10L, b"\x01")
  assert_eq(replay.next_rx(20L).payload, b"\x04")
  replay.finish()
}

///|
test "Trace Budget aborts by default and ContinueIncomplete cannot Commit" {
  let aborting = SessionRecorder::new(
    header=session_test_header(),
    budget=session_test_budget(max_events=1),
    failure_policy=AbortOnLoss,
    sink=MemoryTraceSink::new(),
  )
  ignore(
    aborting.record(
      session_test_event(@session.ProtocolTx, TranscriptTx, 1L, 1L, b"\x01"),
    ),
  )
  let abort_result : Result[RecordOutcome, Error] = Result::Ok(
    aborting.record(
      session_test_event(@session.ProtocolRx, TranscriptRx, 2L, 2L, b"\x02"),
    ),
  ) catch {
    error => Err(error)
  }
  guard abort_result is Err(SessionTraceError::AbortRequired(_)) else {
    fail("expected Trace Budget abort")
  }
  let diagnostic = SessionRecorder::new(
    header=session_test_header(),
    budget=session_test_budget(max_events=1),
    failure_policy=ContinueIncomplete,
    sink=MemoryTraceSink::new(),
  )
  ignore(
    diagnostic.record(
      session_test_event(@session.ProtocolTx, TranscriptTx, 1L, 1L, b"\x01"),
    ),
  )
  let dropped = diagnostic.record(
    session_test_event(@session.ProtocolRx, TranscriptRx, 2L, 2L, b"\x02"),
  )
  guard dropped is DroppedIncomplete(dropped_count=1, ..) else {
    fail("expected ContinueIncomplete downgrade")
  }
  let commit_result : Result[SessionTraceArtifact, Error] = Result::Ok(
    diagnostic.commit(),
  ) catch {
    error => Err(error)
  }
  guard commit_result is Err(SessionTraceError::TranscriptIncomplete(_)) else {
    fail("incomplete transcript must not Commit")
  }
  let aborted = diagnostic.abort("budget exhausted")
  assert_false(aborted.is_complete())
  assert_eq(aborted.terminal().kind, TranscriptAbort)
  assert_true(aborted.loss() is Some(_))
}

///|
test "flush_recorded refuses a ContinueIncomplete sink loss" {
  let recorder = SessionRecorder::new(
    header=session_test_header(),
    budget=session_test_budget(chunk_event_count=8),
    failure_policy=ContinueIncomplete,
    sink=MemoryTraceSink::new(fail_at_flush=0),
  )
  ignore(
    recorder.record(
      session_test_event(@session.ProtocolTx, TranscriptTx, 1L, 1L, b"\x01"),
    ),
  )
  let result : Result[Unit, Error] = Result::Ok(recorder.flush_recorded()) catch {
    error => Err(error)
  }
  assert_true(result is Err(SessionTraceError::TranscriptIncomplete(_)))
  assert_true(recorder.loss() is Some(_))
}

///|
test "bounded pending chunks and sink failure never silently lose trace" {
  let saturated = SessionRecorder::new(
    header=session_test_header(),
    budget=session_test_budget(chunk_event_count=1, max_pending_chunks=1),
    failure_policy=ContinueIncomplete,
    sink=MemoryTraceSink::new(),
  )
  ignore(
    saturated.record(
      session_test_event(@session.ProtocolTx, TranscriptTx, 1L, 1L, b"\x01"),
    ),
  )
  ignore(
    saturated.record(
      session_test_event(@session.ProtocolRx, TranscriptRx, 2L, 2L, b"\x02"),
    ),
  )
  let saturated_outcome = saturated.record(
    session_test_event(@session.ProtocolTx, TranscriptTx, 3L, 3L, b"\x03"),
  )
  guard saturated_outcome is DroppedIncomplete(..) else {
    fail("expected bounded pending chunk saturation")
  }
  let failing = SessionRecorder::new(
    header=session_test_header(),
    budget=session_test_budget(chunk_event_count=1),
    failure_policy=AbortOnLoss,
    sink=MemoryTraceSink::new(fail_at_flush=0),
  )
  ignore(
    failing.record(
      session_test_event(@session.ProtocolTx, TranscriptTx, 1L, 1L, b"\x01"),
    ),
  )
  ignore(
    failing.record(
      session_test_event(@session.ProtocolRx, TranscriptRx, 2L, 2L, b"\x02"),
    ),
  )
  let sink_result : Result[Unit, Error] = Result::Ok(failing.flush_next()) catch {
    error => Err(error)
  }
  guard sink_result is Err(SessionTraceError::AbortRequired(_)) else {
    fail("expected sink failure to require abort")
  }
}

///|
test "Session pcapng stores real packet bytes and round trips joint authority" {
  let artifact = session_test_committed_artifact()
  let bytes = artifact.to_session_pcapng()
  let parsed = parse_session_trace_pcapng(bytes)
  assert_true(parsed.is_complete())
  assert_eq(parsed.event_count(), 2)
  guard parsed.packet_at(0) is Some(first) else { fail("missing first packet") }
  assert_eq(first.payload, b"\x01\x02\x03")
  assert_eq(first.payload.length(), 3)
  assert_eq(
    parsed.terminal().transcript_digest,
    artifact.terminal().transcript_digest,
  )
}

///|
test "offline Ethernet pcapng fixture exposes a real 60-byte packet block" {
  let parsed = parse_session_trace_pcapng(session_pcapng_ethernet_fixture())
  assert_true(parsed.is_complete())
  assert_eq(parsed.packet_count(), 1)
  let packet = parsed.packet_at(0).unwrap()
  assert_eq(packet.payload.length(), 60)
  assert_eq(packet.payload[0], b'\x02')
  assert_eq(packet.payload[5], b'\x02')
  assert_eq(packet.payload[12], b'\x88')
  assert_eq(packet.payload[13], b'\xb5')
}

///|
test "Session pcapng rejects payload tamper and non-final terminal" {
  let encoded = session_test_committed_artifact().to_session_pcapng()
  let tampered = session_copy_bytes_to_array(encoded)
  let payload_offset = session_find_subsequence(tampered, [
    b'\x01', b'\x02', b'\x03',
  ])
  assert_true(payload_offset >= 0)
  tampered[payload_offset + 1] = b'\x09'
  let tamper_result : Result[SessionTraceArtifact, Error] = Result::Ok(
    parse_session_trace_pcapng(Bytes::from_array(tampered)),
  ) catch {
    error => Err(error)
  }
  guard tamper_result is Err(SessionTraceError::InvalidArtifact(_)) else {
    fail("expected packet/event digest mismatch")
  }
  let with_trailing = session_copy_bytes_to_array(encoded)
  append_block(with_trailing, 0x00000001, [
    b'\x01', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
  ])
  let trailing_result : Result[SessionTraceArtifact, Error] = Result::Ok(
    parse_session_trace_pcapng(Bytes::from_array(with_trailing)),
  ) catch {
    error => Err(error)
  }
  guard trailing_result is Err(SessionTraceError::InvalidArtifact(_)) else {
    fail("expected terminal-not-final rejection")
  }
}

///|
test "joint authority rejects duplicate packet reference and legacy artifact" {
  let artifact = session_test_committed_artifact()
  let duplicate : SessionTraceArtifact = {
    header: artifact.header,
    events: artifact.events,
    packets: [artifact.packets[0], artifact.packets[0]],
    terminal: artifact.terminal,
    loss: None,
  }
  let duplicate_result : Result[Unit, Error] = Result::Ok(
    validate_session_trace_artifact(duplicate),
  ) catch {
    error => Err(error)
  }
  guard duplicate_result is Err(SessionTraceError::InvalidArtifact(_)) else {
    fail("expected duplicate packet authority rejection")
  }
  let legacy = TraceLog::new().to_pcapng(seed=1)
  let legacy_result : Result[SessionTraceArtifact, Error] = Result::Ok(
    parse_session_trace_pcapng(legacy),
  ) catch {
    error => Err(error)
  }
  guard legacy_result is Err(SessionTraceError::InvalidArtifact(_)) else {
    fail("legacy TraceArtifact must not become strict replay authority")
  }
}

///|
test "B7 rejects raw LiveFaultFact and caller fault lineage fields" {
  let artifact = session_test_committed_artifact()
  let live_fact : SessionTraceArtifact = {
    header: artifact.header,
    events: [
      session_test_event_with_authority_fields(
        artifact.events[0],
        LiveFaultFact,
        None,
      ),
    ],
    packets: artifact.packets,
    terminal: artifact.terminal,
    loss: artifact.loss,
  }
  let live_fact_result : Result[Unit, Error] = Result::Ok(
    validate_session_trace_artifact(live_fact),
  ) catch {
    error => Err(error)
  }
  guard live_fact_result is Err(SessionTraceError::InvalidArtifact(reason)) &&
    reason.contains("provider fault fact") else {
    fail("raw LiveFaultFact must fail before terminal validation")
  }
  let fault_lineage : SessionTraceArtifact = {
    header: artifact.header,
    events: [
      session_test_event_with_authority_fields(
        artifact.events[0],
        PacketEvent,
        Some(91L),
      ),
    ],
    packets: artifact.packets,
    terminal: artifact.terminal,
    loss: artifact.loss,
  }
  let fault_lineage_result : Result[Unit, Error] = Result::Ok(
    validate_session_trace_artifact(fault_lineage),
  ) catch {
    error => Err(error)
  }
  guard fault_lineage_result is Err(SessionTraceError::InvalidArtifact(reason)) &&
    reason.contains("provider fault fact") else {
    fail("caller-supplied fault lineage must fail before terminal validation")
  }
}

///|
fn session_test_event_with_authority_fields(
  event : SessionTraceEvent,
  event_kind : SessionTraceEventKind,
  fault_input_digest : Int64?,
) -> SessionTraceEvent {
  {
    event_kind,
    sequence: event.sequence,
    truth_point: event.truth_point,
    direction: event.direction,
    logical_ns: event.logical_ns,
    task_id: event.task_id,
    channel_id: event.channel_id,
    local_sequence: event.local_sequence,
    parent_event_id: event.parent_event_id,
    packet_ref: event.packet_ref,
    payload_length: event.payload_length,
    payload_digest: event.payload_digest,
    label: event.label,
    fault_input_digest,
    fault_output_digest: event.fault_output_digest,
    fault_epoch_generation: event.fault_epoch_generation,
    fault_target: event.fault_target,
    fault_plan_digest: event.fault_plan_digest,
    fault_applied_at_ns: event.fault_applied_at_ns,
    fault_completed_at_ns: event.fault_completed_at_ns,
    fault_copied: event.fault_copied,
    fault_held: event.fault_held,
    fault_dropped: event.fault_dropped,
    live_fault_authorization_digest: event.live_fault_authorization_digest,
    live_fault_scope_digest: event.live_fault_scope_digest,
    live_fault_mechanism: event.live_fault_mechanism,
    live_fault_used_hits: event.live_fault_used_hits,
    live_fault_remaining_hits: event.live_fault_remaining_hits,
    live_fault_used_octets: event.live_fault_used_octets,
    live_fault_remaining_octets: event.live_fault_remaining_octets,
  }
}

///|
fn session_copy_bytes_to_array(bytes : Bytes) -> Array[Byte] {
  let out : Array[Byte] = []
  for index in 0..<bytes.length() {
    out.push(bytes[index])
  }
  out
}

///|
fn session_find_subsequence(bytes : Array[Byte], needle : Array[Byte]) -> Int {
  if needle.is_empty() || needle.length() > bytes.length() {
    return -1
  }
  for offset in 0..<=(bytes.length() - needle.length()) {
    let mut matches = true
    for index in 0..<needle.length() {
      if bytes[offset + index] != needle[index] {
        matches = false
      }
    }
    if matches {
      return offset
    }
  }
  -1
}
