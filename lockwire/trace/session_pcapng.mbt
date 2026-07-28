///|
/// pcapng writer/reader for the canonical Link Session transcript.

///|
/// Builds a deterministic, offline-only Ethernet Session transcript fixture.
///
/// The Enhanced Packet Block contains the actual 60-byte Ethernet frame. The
/// Session header/event/Commit remain in Lockwire Custom Blocks and are jointly
/// validated by `parse_session_trace_pcapng`.
pub fn session_pcapng_ethernet_fixture() -> Bytes raise SessionTraceError {
  let frame = FixedArray::make(60, b'\x00')
  frame[0] = b'\x02'
  frame[5] = b'\x02'
  frame[6] = b'\x02'
  frame[11] = b'\x01'
  frame[12] = b'\x88'
  frame[13] = b'\xb5'
  frame[14] = b'\x4c'
  frame[15] = b'\x57'
  frame[16] = b'\x42'
  frame[17] = b'\x36'
  let recorder = SessionRecorder::new(
    header=SessionTraceHeader::new(
      epoch_id=6L,
      epoch_generation=1L,
      run_config_digest=601L,
      negotiated_capabilities_digest=602L,
      decorator_pipeline_digest=603L,
      recording_policy=@session.Replayable,
      replay_view=WireView,
      link_family=@session.Ethernet,
    ),
    budget=TraceBudget::new(
      max_events=2,
      max_payload_octets=128,
      chunk_event_count=1,
      chunk_octets=128,
      max_pending_chunks=2,
    ),
    failure_policy=AbortOnLoss,
    sink=MemoryTraceSink::new(),
  )
  ignore(
    recorder.record(
      SessionTraceEventInput::new(
        truth_point=@session.WireTx,
        direction=TranscriptTx,
        logical_ns=100L,
        task_id=1,
        channel_id=0,
        local_sequence=1L,
        parent_event_id=None,
        payload=Bytes::from_array(frame),
        label="b6.offline.ethernet",
      ),
    ),
  )
  recorder.commit().to_session_pcapng()
}

///|
priv struct RawSessionPacket {
  packet_ref : Int64
  payload : Bytes
}

///|
pub fn SessionTraceArtifact::to_session_pcapng(
  self : SessionTraceArtifact,
) -> Bytes raise SessionTraceError {
  validate_session_trace_artifact(self)
  let out : Array[Byte] = []
  session_append_section_header(out)
  session_append_interface_description(out, self.header.link_family)
  session_append_custom_text(out, session_header_line(self.header))
  for event in self.events {
    match event.packet_ref {
      Some(packet_ref) => {
        let packet = require_session_packet(self.packets, packet_ref)
        session_append_enhanced_packet(
          out,
          packet.packet_ref,
          event.logical_ns,
          packet.payload,
        )
      }
      None => ()
    }
    session_append_custom_text(out, session_event_line(event))
  }
  match self.loss {
    Some(loss) => session_append_custom_text(out, session_loss_line(loss))
    None => ()
  }
  session_append_custom_text(out, session_terminal_line(self.terminal))
  Bytes::from_array(out)
}

///|
pub fn parse_session_trace_pcapng(
  bytes : Bytes,
) -> SessionTraceArtifact raise SessionTraceError {
  let mut offset = 0
  let mut saw_section = false
  let mut saw_interface = false
  let mut parsed_linktype : Int? = None
  let mut header : SessionTraceHeader? = None
  let events : Array[SessionTraceEvent] = []
  let raw_packets : Array[RawSessionPacket] = []
  let mut loss : TranscriptLoss? = None
  let mut terminal : SessionTraceTerminal? = None
  let mut terminal_seen = false
  while offset < bytes.length() {
    if terminal_seen {
      raise SessionTraceError::InvalidArtifact(
        "terminal Commit/Abort is not the final pcapng block",
      )
    }
    if offset + 12 > bytes.length() {
      raise SessionTraceError::InvalidArtifact(
        "truncated Session pcapng block header",
      )
    }
    let block_type = session_read_u32(bytes, offset)
    let block_len = session_read_u32(bytes, offset + 4)
    if block_len < 12 ||
      block_len % 4 != 0 ||
      offset + block_len > bytes.length() {
      raise SessionTraceError::InvalidArtifact(
        "invalid Session pcapng block length",
      )
    }
    if session_read_u32(bytes, offset + block_len - 4) != block_len {
      raise SessionTraceError::InvalidArtifact(
        "Session pcapng trailing length mismatch",
      )
    }
    if block_type == 0x0A0D0D0A {
      if saw_section || offset != 0 {
        raise SessionTraceError::InvalidArtifact(
          "duplicate or misplaced pcapng section",
        )
      }
      session_validate_section(bytes, offset, block_len)
      saw_section = true
    } else if block_type == 0x00000001 {
      if !saw_section || saw_interface {
        raise SessionTraceError::InvalidArtifact(
          "duplicate or misplaced pcapng interface",
        )
      }
      parsed_linktype = Some(
        session_validate_interface(bytes, offset, block_len),
      )
      saw_interface = true
    } else if block_type == 0x00000006 {
      if !saw_interface || header is None {
        raise SessionTraceError::InvalidArtifact(
          "packet block precedes Session header/interface",
        )
      }
      let packet = session_parse_enhanced_packet(bytes, offset, block_len)
      if raw_packets.any(fn(item) { item.packet_ref == packet.packet_ref }) {
        raise SessionTraceError::InvalidArtifact(
          "duplicate packet block reference",
        )
      }
      raw_packets.push(packet)
    } else if block_type == pcapng_custom_block_type() {
      let line = session_parse_custom_text(bytes, offset, block_len)
      let parts = split_escaped(line, '|')
      if parts.is_empty() {
        raise SessionTraceError::InvalidArtifact("empty Session custom block")
      }
      match parts[0] {
        "LWSH" => {
          if header is Some(_) || !events.is_empty() || !raw_packets.is_empty() {
            raise SessionTraceError::InvalidArtifact(
              "duplicate or misplaced Session header",
            )
          }
          header = Some(session_parse_header(parts))
        }
        "LWSE" => {
          if header is None {
            raise SessionTraceError::InvalidArtifact(
              "Session event precedes header",
            )
          }
          events.push(session_parse_event(parts))
        }
        "LWSL" => {
          if loss is Some(_) {
            raise SessionTraceError::InvalidArtifact(
              "duplicate transcript loss block",
            )
          }
          loss = Some(session_parse_loss(parts))
        }
        "LWSC" | "LWSA" => {
          if terminal is Some(_) {
            raise SessionTraceError::InvalidArtifact(
              "duplicate terminal Commit/Abort",
            )
          }
          terminal = Some(session_parse_terminal(parts))
          terminal_seen = true
        }
        "# lockwire-trace-artifact-v1" =>
          raise SessionTraceError::InvalidArtifact(
            "legacy TraceArtifact is not a strict Session transcript",
          )
        other =>
          raise SessionTraceError::InvalidArtifact(
            "unknown Lockwire Session custom block " + other,
          )
      }
    } else {
      raise SessionTraceError::InvalidArtifact(
        "unsupported block inside canonical Session pcapng",
      )
    }
    offset += block_len
  }
  if !saw_section || !saw_interface {
    raise SessionTraceError::InvalidArtifact(
      "missing pcapng section or interface",
    )
  }
  guard header is Some(parsed_header) else {
    raise SessionTraceError::InvalidArtifact("missing Session trace header")
  }
  guard terminal is Some(parsed_terminal) else {
    raise SessionTraceError::InvalidArtifact(
      "missing terminal Commit/Abort block",
    )
  }
  if parsed_linktype != Some(session_linktype(parsed_header.link_family)) {
    raise SessionTraceError::InvalidArtifact(
      "pcapng linktype does not match Session link family",
    )
  }
  let packets : Array[SessionPacketRecord] = []
  for raw in raw_packets {
    guard find_session_event_by_packet_ref(events, raw.packet_ref)
      is Some(event) else {
      raise SessionTraceError::InvalidArtifact(
        "packet block has no transcript event",
      )
    }
    packets.push({
      packet_ref: raw.packet_ref,
      event_sequence: event.sequence,
      truth_point: event.truth_point,
      direction: event.direction,
      payload: raw.payload,
      payload_digest: session_payload_digest(raw.payload),
    })
  }
  let artifact : SessionTraceArtifact = {
    header: parsed_header,
    events,
    packets,
    terminal: parsed_terminal,
    loss,
  }
  validate_session_trace_artifact(artifact)
  artifact
}

///|
fn session_append_section_header(out : Array[Byte]) -> Unit {
  let body : Array[Byte] = []
  append_u32_le(body, 0x1A2B3C4D)
  append_u16_le(body, 1)
  append_u16_le(body, 0)
  for _ in 0..<8 {
    body.push(b'\xFF')
  }
  append_block(out, 0x0A0D0D0A, body)
}

///|
fn session_append_interface_description(
  out : Array[Byte],
  family : @session.LinkFamily,
) -> Unit {
  let body : Array[Byte] = []
  append_u16_le(body, session_linktype(family))
  append_u16_le(body, 0)
  append_u32_le(body, 65535)
  append_block(out, 0x00000001, body)
}

///|
fn session_append_enhanced_packet(
  out : Array[Byte],
  packet_ref : Int64,
  logical_ns : Int64,
  payload : Bytes,
) -> Unit {
  let timestamp_us = if logical_ns <= 0L { 0L } else { logical_ns / 1000L }
  let body : Array[Byte] = []
  append_u32_le(body, 0)
  append_u32_le(body, int64_high_u32(timestamp_us))
  append_u32_le(body, int64_low_u32(timestamp_us))
  append_u32_le(body, payload.length())
  append_u32_le(body, payload.length())
  append_bytes(body, payload)
  append_padding(body, payload.length())
  let comment = @utf8.encode("lockwire.packet_ref=" + packet_ref.to_string())
  append_u16_le(body, 1)
  append_u16_le(body, comment.length())
  append_bytes(body, comment)
  append_padding(body, comment.length())
  append_u16_le(body, 0)
  append_u16_le(body, 0)
  append_block(out, 0x00000006, body)
}

///|
fn session_append_custom_text(out : Array[Byte], line : String) -> Unit {
  let payload = @utf8.encode(line)
  let body : Array[Byte] = []
  append_u32_le(body, 0)
  append_u32_le(body, payload.length())
  append_bytes(body, payload)
  append_padding(body, payload.length())
  append_block(out, pcapng_custom_block_type(), body)
}

///|
fn session_validate_section(
  bytes : Bytes,
  offset : Int,
  block_len : Int,
) -> Unit raise SessionTraceError {
  if block_len < 28 || session_read_u32(bytes, offset + 8) != 0x1A2B3C4D {
    raise SessionTraceError::InvalidArtifact("invalid pcapng section header")
  }
}

///|
fn session_validate_interface(
  bytes : Bytes,
  offset : Int,
  block_len : Int,
) -> Int raise SessionTraceError {
  if block_len < 20 {
    raise SessionTraceError::InvalidArtifact("short pcapng interface block")
  }
  let linktype = session_read_u16(bytes, offset + 8)
  if linktype != 1 && linktype != 227 && linktype != 147 {
    raise SessionTraceError::InvalidArtifact(
      "unsupported Session pcapng linktype",
    )
  }
  linktype
}

///|
fn session_parse_enhanced_packet(
  bytes : Bytes,
  offset : Int,
  block_len : Int,
) -> RawSessionPacket raise SessionTraceError {
  if block_len < 36 {
    raise SessionTraceError::InvalidArtifact("short enhanced packet block")
  }
  let captured_len = session_read_u32(bytes, offset + 20)
  let original_len = session_read_u32(bytes, offset + 24)
  if captured_len != original_len {
    raise SessionTraceError::InvalidArtifact(
      "truncated packet blocks are not canonical",
    )
  }
  let payload_offset = offset + 28
  let payload_end = payload_offset + captured_len
  if payload_end > offset + block_len - 4 {
    raise SessionTraceError::InvalidArtifact("truncated packet payload")
  }
  let payload : Array[Byte] = []
  for index in payload_offset..<payload_end {
    payload.push(bytes[index])
  }
  let mut option_offset = payload_offset + padded_len(captured_len)
  let option_limit = offset + block_len - 4
  let mut packet_ref : Int64? = None
  while option_offset + 4 <= option_limit {
    let code = session_read_u16(bytes, option_offset)
    let length = session_read_u16(bytes, option_offset + 2)
    option_offset += 4
    if code == 0 {
      if length != 0 {
        raise SessionTraceError::InvalidArtifact(
          "invalid packet option terminator",
        )
      }
      break
    }
    if option_offset + length > option_limit {
      raise SessionTraceError::InvalidArtifact("truncated packet option")
    }
    if code == 1 {
      let value = session_decode_utf8(bytes, option_offset, length)
      guard value.split_once("=") is Some((key, raw)) else {
        raise SessionTraceError::InvalidArtifact(
          "invalid packet reference comment",
        )
      }
      if key != "lockwire.packet_ref" || packet_ref is Some(_) {
        raise SessionTraceError::InvalidArtifact(
          "missing or duplicate packet reference comment",
        )
      }
      packet_ref = Some(session_parse_int64(raw.to_owned(), "packet_ref"))
    }
    option_offset += padded_len(length)
  }
  guard packet_ref is Some(reference) else {
    raise SessionTraceError::InvalidArtifact(
      "enhanced packet lacks Lockwire packet reference",
    )
  }
  { packet_ref: reference, payload: Bytes::from_array(payload) }
}

///|
fn session_parse_custom_text(
  bytes : Bytes,
  offset : Int,
  block_len : Int,
) -> String raise SessionTraceError {
  if block_len < 20 || session_read_u32(bytes, offset + 8) != 0 {
    raise SessionTraceError::InvalidArtifact("invalid Session custom block")
  }
  let payload_len = session_read_u32(bytes, offset + 12)
  if offset + 16 + payload_len > offset + block_len - 4 {
    raise SessionTraceError::InvalidArtifact("truncated Session custom payload")
  }
  session_decode_utf8(bytes, offset + 16, payload_len)
}

///|
fn session_header_line(header : SessionTraceHeader) -> String {
  "LWSH|2|" +
  header.epoch_id.to_string() +
  "|" +
  header.epoch_generation.to_string() +
  "|" +
  header.run_config_digest.to_string() +
  "|" +
  header.negotiated_capabilities_digest.to_string() +
  "|" +
  header.decorator_pipeline_digest.to_string() +
  "|" +
  session_recording_policy_code(header.recording_policy).to_string() +
  "|" +
  session_view_code(header.replay_view).to_string() +
  "|" +
  session_family_code(header.link_family).to_string()
}

///|
fn session_event_line(event : SessionTraceEvent) -> String {
  "LWSE|" +
  (match event.event_kind {
    PacketEvent => "1"
    LiveFaultFact => "2"
    FaultOutcomeFact => "3"
  }) +
  "|" +
  event.sequence.to_string() +
  "|" +
  session_truth_point_code(event.truth_point).to_string() +
  "|" +
  session_direction_code(event.direction).to_string() +
  "|" +
  event.logical_ns.to_string() +
  "|" +
  event.task_id.to_string() +
  "|" +
  event.channel_id.to_string() +
  "|" +
  event.local_sequence.to_string() +
  "|" +
  session_int64_option_text(event.parent_event_id) +
  "|" +
  session_int64_option_text(event.packet_ref) +
  "|" +
  event.payload_length.to_string() +
  "|" +
  event.payload_digest.to_string() +
  "|" +
  escape_text(event.label) +
  "|" +
  session_int64_option_text(event.fault_input_digest) +
  "|" +
  session_int64_option_text(event.fault_output_digest) +
  "|" +
  session_int64_option_text(event.fault_epoch_generation) +
  "|" +
  session_string_option_text(event.fault_target) +
  "|" +
  session_int64_option_text(event.fault_plan_digest) +
  "|" +
  session_int64_option_text(event.fault_applied_at_ns) +
  "|" +
  session_int64_option_text(event.fault_completed_at_ns) +
  "|" +
  session_bool_option_text(event.fault_copied) +
  "|" +
  session_bool_option_text(event.fault_held) +
  "|" +
  session_bool_option_text(event.fault_dropped) +
  "|" +
  session_int64_option_text(event.live_fault_authorization_digest) +
  "|" +
  session_int64_option_text(event.live_fault_scope_digest) +
  "|" +
  session_fault_mechanism_option_text(event.live_fault_mechanism) +
  "|" +
  session_int64_option_text(event.live_fault_used_hits) +
  "|" +
  session_int64_option_text(event.live_fault_remaining_hits) +
  "|" +
  session_int64_option_text(event.live_fault_used_octets) +
  "|" +
  session_int64_option_text(event.live_fault_remaining_octets)
}

///|
fn session_loss_line(loss : TranscriptLoss) -> String {
  "LWSL|" +
  loss.first_loss_sequence.to_string() +
  "|" +
  escape_text(loss.reason) +
  "|" +
  loss.dropped_count.to_string()
}

///|
fn session_terminal_line(terminal : SessionTraceTerminal) -> String {
  let prefix = match terminal.kind {
    TranscriptCommit => "LWSC"
    TranscriptAbort => "LWSA"
  }
  prefix +
  "|" +
  terminal.final_event_sequence.to_string() +
  "|" +
  terminal.event_count.to_string() +
  "|" +
  terminal.packet_count.to_string() +
  "|" +
  terminal.payload_octets.to_string() +
  "|" +
  terminal.transcript_digest.to_string() +
  "|" +
  terminal.negotiated_capabilities_digest.to_string() +
  "|" +
  session_recording_policy_code(terminal.recording_policy).to_string() +
  "|" +
  (if terminal.complete { "1" } else { "0" }) +
  "|" +
  escape_text(terminal.reason)
}

///|
fn session_parse_header(
  parts : Array[String],
) -> SessionTraceHeader raise SessionTraceError {
  if parts.length() != 10 || parts[1] != "2" {
    raise SessionTraceError::InvalidArtifact(
      "unknown Session transcript header schema",
    )
  }
  SessionTraceHeader::new(
    epoch_id=session_parse_int64(parts[2], "epoch_id"),
    epoch_generation=session_parse_int64(parts[3], "epoch_generation"),
    run_config_digest=session_parse_int64(parts[4], "config_digest"),
    negotiated_capabilities_digest=session_parse_int64(
      parts[5],
      "capability_digest",
    ),
    decorator_pipeline_digest=session_parse_int64(parts[6], "pipeline_digest"),
    recording_policy=session_parse_recording_policy(parts[7]),
    replay_view=session_parse_view(parts[8]),
    link_family=session_parse_family(parts[9]),
  ) catch {
    SessionTraceError::InvalidConfig(reason) =>
      raise SessionTraceError::InvalidArtifact(reason)
    error => raise error
  }
}

///|
fn session_parse_event(
  parts : Array[String],
) -> SessionTraceEvent raise SessionTraceError {
  if parts.length() != 31 {
    raise SessionTraceError::InvalidArtifact(
      "invalid Session transcript event block",
    )
  }
  {
    event_kind: match parts[1] {
      "1" => PacketEvent
      "2" => LiveFaultFact
      "3" => FaultOutcomeFact
      _ =>
        raise SessionTraceError::InvalidArtifact(
          "unknown Session trace event kind",
        )
    },
    sequence: session_parse_int64(parts[2], "event_sequence"),
    truth_point: session_parse_truth_point(parts[3]),
    direction: session_parse_direction(parts[4]),
    logical_ns: session_parse_int64(parts[5], "logical_ns"),
    task_id: session_parse_int(parts[6], "task_id"),
    channel_id: session_parse_int(parts[7], "channel_id"),
    local_sequence: session_parse_int64(parts[8], "local_sequence"),
    parent_event_id: session_parse_int64_option(parts[9], "parent_event_id"),
    packet_ref: session_parse_int64_option(parts[10], "packet_ref"),
    payload_length: session_parse_int(parts[11], "payload_length"),
    payload_digest: session_parse_int64(parts[12], "payload_digest"),
    label: unescape_artifact_text(parts[13]),
    fault_input_digest: session_parse_int64_option(
      parts[14],
      "fault_input_digest",
    ),
    fault_output_digest: session_parse_int64_option(
      parts[15],
      "fault_output_digest",
    ),
    fault_epoch_generation: session_parse_int64_option(
      parts[16],
      "fault_epoch_generation",
    ),
    fault_target: session_parse_string_option(parts[17]),
    fault_plan_digest: session_parse_int64_option(
      parts[18],
      "fault_plan_digest",
    ),
    fault_applied_at_ns: session_parse_int64_option(
      parts[19],
      "fault_applied_at_ns",
    ),
    fault_completed_at_ns: session_parse_int64_option(
      parts[20],
      "fault_completed_at_ns",
    ),
    fault_copied: session_parse_bool_option(parts[21], "fault_copied"),
    fault_held: session_parse_bool_option(parts[22], "fault_held"),
    fault_dropped: session_parse_bool_option(parts[23], "fault_dropped"),
    live_fault_authorization_digest: session_parse_int64_option(
      parts[24],
      "live_fault_authorization_digest",
    ),
    live_fault_scope_digest: session_parse_int64_option(
      parts[25],
      "live_fault_scope_digest",
    ),
    live_fault_mechanism: session_parse_fault_mechanism_option(parts[26]),
    live_fault_used_hits: session_parse_int64_option(
      parts[27],
      "live_fault_used_hits",
    ),
    live_fault_remaining_hits: session_parse_int64_option(
      parts[28],
      "live_fault_remaining_hits",
    ),
    live_fault_used_octets: session_parse_int64_option(
      parts[29],
      "live_fault_used_octets",
    ),
    live_fault_remaining_octets: session_parse_int64_option(
      parts[30],
      "live_fault_remaining_octets",
    ),
  }
}

///|
fn session_parse_loss(
  parts : Array[String],
) -> TranscriptLoss raise SessionTraceError {
  if parts.length() != 4 {
    raise SessionTraceError::InvalidArtifact("invalid transcript loss block")
  }
  {
    first_loss_sequence: session_parse_int64(parts[1], "loss_sequence"),
    reason: unescape_artifact_text(parts[2]),
    dropped_count: session_parse_int(parts[3], "dropped_count"),
  }
}

///|
fn session_parse_terminal(
  parts : Array[String],
) -> SessionTraceTerminal raise SessionTraceError {
  if parts.length() != 10 {
    raise SessionTraceError::InvalidArtifact(
      "invalid transcript terminal block",
    )
  }
  {
    kind: if parts[0] == "LWSC" {
      TranscriptCommit
    } else {
      TranscriptAbort
    },
    final_event_sequence: session_parse_int64(parts[1], "final_event_sequence"),
    event_count: session_parse_int(parts[2], "event_count"),
    packet_count: session_parse_int(parts[3], "packet_count"),
    payload_octets: session_parse_int(parts[4], "payload_octets"),
    transcript_digest: session_parse_int64(parts[5], "transcript_digest"),
    negotiated_capabilities_digest: session_parse_int64(
      parts[6],
      "capability_digest",
    ),
    recording_policy: session_parse_recording_policy(parts[7]),
    complete: match parts[8] {
      "1" => true
      "0" => false
      _ =>
        raise SessionTraceError::InvalidArtifact(
          "invalid transcript complete flag",
        )
    },
    reason: unescape_artifact_text(parts[9]),
  }
}

///|
fn session_parse_recording_policy(
  value : String,
) -> @session.RecordingPolicy raise SessionTraceError {
  match value {
    "1" => @session.DigestOnly
    "2" => @session.Replayable
    "3" => @session.Forensic
    _ => raise SessionTraceError::InvalidArtifact("unknown RecordingPolicy")
  }
}

///|
fn session_parse_view(value : String) -> TranscriptView raise SessionTraceError {
  match value {
    "1" => ProtocolView
    "2" => WireView
    _ => raise SessionTraceError::InvalidArtifact("unknown replay view")
  }
}

///|
fn session_parse_family(
  value : String,
) -> @session.LinkFamily raise SessionTraceError {
  match value {
    "1" => @session.Ethernet
    "2" => @session.Can
    "3" => @session.Serial
    _ => raise SessionTraceError::InvalidArtifact("unknown link family")
  }
}

///|
fn session_parse_truth_point(
  value : String,
) -> @session.TruthPoint raise SessionTraceError {
  match value {
    "1" => @session.ProtocolTx
    "2" => @session.WireTx
    "3" => @session.WireRx
    "4" => @session.ProtocolRx
    _ => raise SessionTraceError::InvalidArtifact("unknown truth point")
  }
}

///|
fn session_parse_direction(
  value : String,
) -> TranscriptDirection raise SessionTraceError {
  match value {
    "1" => TranscriptTx
    "2" => TranscriptRx
    _ =>
      raise SessionTraceError::InvalidArtifact("unknown transcript direction")
  }
}

///|
fn session_fault_mechanism_option_text(
  value : @session.FaultMechanism?,
) -> String {
  match value {
    Some(mechanism) => session_fault_mechanism_code(mechanism).to_string()
    None => "none"
  }
}

///|
fn session_parse_fault_mechanism_option(
  value : String,
) -> @session.FaultMechanism? raise SessionTraceError {
  match value {
    "none" => None
    "1" => Some(@session.Delay)
    "2" => Some(@session.Drop)
    "3" => Some(@session.Corrupt)
    "4" => Some(@session.Duplicate)
    "5" => Some(@session.Reorder)
    _ =>
      raise SessionTraceError::InvalidArtifact("unknown live fault mechanism")
  }
}

///|
fn session_int64_option_text(value : Int64?) -> String {
  match value {
    Some(item) => item.to_string()
    None => "none"
  }
}

///|
fn session_string_option_text(value : String?) -> String {
  match value {
    Some(item) => escape_text(item)
    None => ""
  }
}

///|
fn session_parse_string_option(value : String) -> String? {
  if value == "" {
    None
  } else {
    Some(unescape_artifact_text(value))
  }
}

///|
fn session_bool_option_text(value : Bool?) -> String {
  match value {
    Some(true) => "1"
    Some(false) => "0"
    None => "none"
  }
}

///|
fn session_parse_bool_option(
  value : String,
  name : String,
) -> Bool? raise SessionTraceError {
  match value {
    "none" => None
    "1" => Some(true)
    "0" => Some(false)
    _ =>
      raise SessionTraceError::InvalidArtifact(
        "invalid optional boolean " + name,
      )
  }
}

///|
fn session_parse_int64_option(
  value : String,
  name : String,
) -> Int64? raise SessionTraceError {
  if value == "none" {
    None
  } else {
    Some(session_parse_int64(value, name))
  }
}

///|
fn session_parse_int(
  value : String,
  name : String,
) -> Int raise SessionTraceError {
  @string.parse_int(value[:]) catch {
    _ =>
      raise SessionTraceError::InvalidArtifact("invalid integer field " + name)
  }
}

///|
fn session_parse_int64(
  value : String,
  name : String,
) -> Int64 raise SessionTraceError {
  @string.parse_int64(value[:]) catch {
    _ => raise SessionTraceError::InvalidArtifact("invalid Int64 field " + name)
  }
}

///|
fn session_decode_utf8(
  bytes : Bytes,
  offset : Int,
  length : Int,
) -> String raise SessionTraceError {
  if offset < 0 || length < 0 || offset + length > bytes.length() {
    raise SessionTraceError::InvalidArtifact("invalid UTF-8 byte range")
  }
  let payload : Array[Byte] = []
  for index in 0..<length {
    payload.push(bytes[offset + index])
  }
  @utf8.decode(Bytes::from_array(payload)) catch {
    _ =>
      raise SessionTraceError::InvalidArtifact("malformed Session custom UTF-8")
  }
}

///|
fn session_read_u16(bytes : Bytes, offset : Int) -> Int raise SessionTraceError {
  if offset < 0 || offset + 2 > bytes.length() {
    raise SessionTraceError::InvalidArtifact("truncated Session pcapng u16")
  }
  bytes[offset].to_int() | (bytes[offset + 1].to_int() << 8)
}

///|
fn session_read_u32(bytes : Bytes, offset : Int) -> Int raise SessionTraceError {
  if offset < 0 || offset + 4 > bytes.length() {
    raise SessionTraceError::InvalidArtifact("truncated Session pcapng u32")
  }
  bytes[offset].to_int() |
  (bytes[offset + 1].to_int() << 8) |
  (bytes[offset + 2].to_int() << 16) |
  (bytes[offset + 3].to_int() << 24)
}

///|
fn session_linktype(family : @session.LinkFamily) -> Int {
  match family {
    @session.Ethernet => 1
    @session.Can => 227
    @session.Serial => 147
  }
}

///|
fn find_session_event_by_packet_ref(
  events : Array[SessionTraceEvent],
  packet_ref : Int64,
) -> SessionTraceEvent? {
  for event in events {
    if event.packet_ref == Some(packet_ref) {
      return Some(event)
    }
  }
  None
}
