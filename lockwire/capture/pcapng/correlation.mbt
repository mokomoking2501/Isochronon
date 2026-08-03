///|
pub(all) enum CaptureRelationKind {
  WirePacketObservation
  LocalTxEchoObservation
} derive(Eq, Debug)

///|
pub fn CaptureRelationKind::label(self : CaptureRelationKind) -> String {
  match self {
    WirePacketObservation => "wire-packet-observation"
    LocalTxEchoObservation => "local-tx-echo-observation"
  }
}

///|
pub struct CaptureTraceMappingEntry {
  priv trace_event_id : Int64
  priv capture_ordinal : Int
  priv relation : CaptureRelationKind
}

///|
pub fn CaptureTraceMappingEntry::new(
  trace_event_id~ : Int64,
  capture_ordinal~ : Int,
  relation~ : CaptureRelationKind,
) -> CaptureTraceMappingEntry raise PcapngError {
  if trace_event_id <= 0L || capture_ordinal < 0 {
    raise InvalidCorrelation("capture mapping identity is invalid")
  }
  { trace_event_id, capture_ordinal, relation }
}

///|
pub fn CaptureTraceMappingEntry::wire_packet(
  trace_event_id~ : Int64,
  capture_ordinal~ : Int,
) -> CaptureTraceMappingEntry raise PcapngError {
  CaptureTraceMappingEntry::new(
    trace_event_id~,
    capture_ordinal~,
    relation=WirePacketObservation,
  )
}

///|
pub fn CaptureTraceMappingEntry::local_tx_echo(
  trace_event_id~ : Int64,
  capture_ordinal~ : Int,
) -> CaptureTraceMappingEntry raise PcapngError {
  CaptureTraceMappingEntry::new(
    trace_event_id~,
    capture_ordinal~,
    relation=LocalTxEchoObservation,
  )
}

///|
pub fn CaptureTraceMappingEntry::trace_event_id(
  self : CaptureTraceMappingEntry,
) -> Int64 {
  self.trace_event_id
}

///|
pub fn CaptureTraceMappingEntry::capture_ordinal(
  self : CaptureTraceMappingEntry,
) -> Int {
  self.capture_ordinal
}

///|
pub fn CaptureTraceMappingEntry::relation(
  self : CaptureTraceMappingEntry,
) -> CaptureRelationKind {
  self.relation
}

///|
pub struct CaptureCorrelationReport {
  priv trace_io_event_count : Int
  priv capture_packet_count : Int
  priv mapping_count : Int
  priv unconsumed_trace_event_count : Int
  priv unconsumed_capture_packet_count : Int
  priv invalid_mapping_count : Int
  priv ambiguous_mapping_count : Int
  priv direction_mismatch_count : Int
  priv frame_mismatch_count : Int
  priv order_mismatch_count : Int
  priv cross_clock_comparison_count : Int
  priv runtime_clock_domain : String
  priv capture_clock_domain : String
  priv canonical_mapping : Bytes
  priv mapping_digest : @isocontent.ContentDigest[CaptureMappingDomain]
}

///|
pub fn CaptureCorrelationReport::trace_io_event_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.trace_io_event_count
}

///|
pub fn CaptureCorrelationReport::capture_packet_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.capture_packet_count
}

///|
pub fn CaptureCorrelationReport::mapping_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.mapping_count
}

///|
pub fn CaptureCorrelationReport::unconsumed_trace_event_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.unconsumed_trace_event_count
}

///|
pub fn CaptureCorrelationReport::unconsumed_capture_packet_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.unconsumed_capture_packet_count
}

///|
pub fn CaptureCorrelationReport::invalid_mapping_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.invalid_mapping_count
}

///|
pub fn CaptureCorrelationReport::ambiguous_mapping_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.ambiguous_mapping_count
}

///|
pub fn CaptureCorrelationReport::direction_mismatch_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.direction_mismatch_count
}

///|
pub fn CaptureCorrelationReport::frame_mismatch_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.frame_mismatch_count
}

///|
pub fn CaptureCorrelationReport::order_mismatch_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.order_mismatch_count
}

///|
pub fn CaptureCorrelationReport::cross_clock_comparison_count(
  self : CaptureCorrelationReport,
) -> Int {
  self.cross_clock_comparison_count
}

///|
pub fn CaptureCorrelationReport::runtime_clock_domain(
  self : CaptureCorrelationReport,
) -> String {
  self.runtime_clock_domain
}

///|
pub fn CaptureCorrelationReport::capture_clock_domain(
  self : CaptureCorrelationReport,
) -> String {
  self.capture_clock_domain
}

///|
pub fn CaptureCorrelationReport::canonical_mapping(
  self : CaptureCorrelationReport,
) -> Bytes {
  copy_capture_bytes(self.canonical_mapping)
}

///|
pub fn CaptureCorrelationReport::mapping_digest_hex(
  self : CaptureCorrelationReport,
) -> String {
  self.mapping_digest.to_hex()
}

///|
pub fn CaptureCorrelationReport::passes(
  self : CaptureCorrelationReport,
) -> Bool {
  self.trace_io_event_count > 0 &&
  self.capture_packet_count > 0 &&
  self.mapping_count == self.trace_io_event_count &&
  self.unconsumed_trace_event_count == 0 &&
  self.unconsumed_capture_packet_count == 0 &&
  self.invalid_mapping_count == 0 &&
  self.ambiguous_mapping_count == 0 &&
  self.direction_mismatch_count == 0 &&
  self.frame_mismatch_count == 0 &&
  self.order_mismatch_count == 0 &&
  self.cross_clock_comparison_count == 0
}

///|
pub fn correlate_capture_trace(
  trace : @trace.RunTraceArtifact,
  capture : PcapngCaptureArtifact,
  mapping : Array[CaptureTraceMappingEntry],
) -> CaptureCorrelationReport {
  let required_events = trace
    .events()
    .filter(event => {
      event.kind() == @trace.TxAcceptedByBackend ||
      event.kind() == @trace.RxPolled
    })
  let sorted = canonical_mapping_order(mapping)
  let canonical = canonical_mapping_bytes(sorted)
  let canonical_content = try! @isocontent.CanonicalBytes::new(
    CaptureMappingContent,
    schema_version=1,
    canonical,
  )
  let mapped_event_ids : Array[Int64] = []
  let used_ordinals : Array[Int] = []
  let mut invalid_mapping_count = 0
  let mut ambiguous_mapping_count = 0
  let mut direction_mismatch_count = 0
  let mut frame_mismatch_count = 0
  for entry in sorted {
    let event = find_required_event(required_events, entry.trace_event_id())
    let packet = capture.packet_at(entry.capture_ordinal())
    if event is None || packet is None {
      invalid_mapping_count += 1
      continue
    }
    if mapped_event_ids.contains(entry.trace_event_id()) {
      ambiguous_mapping_count += 1
      continue
    }
    guard event is Some(io_event) && packet is Some(captured_packet) else {
      continue
    }
    if entry.relation() == LocalTxEchoObservation &&
      io_event.kind() != @trace.RxPolled {
      invalid_mapping_count += 1
      continue
    }
    mapped_event_ids.push(entry.trace_event_id())
    if !used_ordinals.contains(entry.capture_ordinal()) {
      used_ordinals.push(entry.capture_ordinal())
    }
    match io_event.kind() {
      @trace.TxAcceptedByBackend =>
        if captured_packet.direction() == DirectionInbound {
          direction_mismatch_count += 1
        }
      @trace.RxPolled =>
        if entry.relation() != LocalTxEchoObservation &&
          captured_packet.direction() == DirectionOutbound {
          direction_mismatch_count += 1
        }
      _ => ()
    }
    match trace.event_blob(io_event) {
      Some(frame) if frame != captured_packet.frame() =>
        frame_mismatch_count += 1
      None => invalid_mapping_count += 1
      _ => ()
    }
  }
  let mut order_mismatch_count = 0
  let mut previous_ordinal = -1
  for event in required_events {
    match find_mapping_for_event(sorted, event.event_id()) {
      Some(entry) => {
        if entry.capture_ordinal() < previous_ordinal {
          order_mismatch_count += 1
        }
        previous_ordinal = entry.capture_ordinal()
      }
      None => ()
    }
  }
  {
    trace_io_event_count: required_events.length(),
    capture_packet_count: capture.packet_count(),
    mapping_count: sorted.length(),
    unconsumed_trace_event_count: required_events.length() -
    mapped_event_ids.length(),
    unconsumed_capture_packet_count: capture.packet_count() -
    used_ordinals.length(),
    invalid_mapping_count,
    ambiguous_mapping_count,
    direction_mismatch_count,
    frame_mismatch_count,
    order_mismatch_count,
    cross_clock_comparison_count: 0,
    runtime_clock_domain: trace.header().clock_domain().name(),
    capture_clock_domain: "pcapng.interface-timestamp",
    canonical_mapping: canonical,
    mapping_digest: canonical_content.digest(),
  }
}

///|
/// Derive the only order-preserving byte-exact mapping available from a
/// persisted trace and pcapng capture. A receive event that repeats the most
/// recent transmitted frame reuses that packet as an explicit local-TX echo;
/// all other events consume the next matching capture packet. The correlation
/// report remains the authority for extra traffic, missing events, direction,
/// order, and ambiguity rejection.
pub fn derive_exact_capture_trace_mapping(
  trace : @trace.RunTraceArtifact,
  capture : PcapngCaptureArtifact,
) -> Array[CaptureTraceMappingEntry] {
  let mapping : Array[CaptureTraceMappingEntry] = []
  let mut next_packet = 0
  let mut last_tx_frame : Bytes? = None
  let mut last_tx_ordinal = -1
  for event in trace.events() {
    if event.kind() != @trace.TxAcceptedByBackend &&
      event.kind() != @trace.RxPolled {
      continue
    }
    guard trace.event_blob(event) is Some(frame) else { continue }
    if event.kind() == @trace.RxPolled &&
      last_tx_ordinal >= 0 &&
      last_tx_frame == Some(frame) {
      mapping.push(
        try! CaptureTraceMappingEntry::local_tx_echo(
          trace_event_id=event.event_id(),
          capture_ordinal=last_tx_ordinal,
        ),
      )
      continue
    }
    let mut matched = -1
    for ordinal in next_packet..<capture.packet_count() {
      guard capture.packet_at(ordinal) is Some(packet) else { continue }
      if packet.frame() == frame &&
        direction_compatible(event.kind(), packet.direction()) {
        matched = ordinal
        break
      }
    }
    if matched < 0 {
      continue
    }
    mapping.push(
      try! CaptureTraceMappingEntry::wire_packet(
        trace_event_id=event.event_id(),
        capture_ordinal=matched,
      ),
    )
    next_packet = matched + 1
    if event.kind() == @trace.TxAcceptedByBackend {
      last_tx_frame = Some(frame)
      last_tx_ordinal = matched
    }
  }
  mapping
}

///|
fn direction_compatible(
  kind : @trace.RunEventKind,
  direction : PcapngDirection,
) -> Bool {
  match kind {
    @trace.TxAcceptedByBackend => direction != DirectionInbound
    @trace.RxPolled => direction != DirectionOutbound
    _ => false
  }
}

///|
pub struct CaptureReplayArtifact {
  priv trace_digest : String
  priv capture_digest : String
  priv mapping_digest : String
  priv canonical_bytes : Bytes
  priv digest : @isocontent.ContentDigest[CaptureReplayDomain]
}

///|
pub fn CaptureReplayArtifact::from_correlation(
  trace~ : @trace.RunTraceArtifact,
  capture~ : PcapngCaptureArtifact,
  mapping~ : Array[CaptureTraceMappingEntry],
) -> CaptureReplayArtifact raise PcapngError {
  let report = correlate_capture_trace(trace, capture, mapping)
  if !report.passes() {
    raise InvalidCorrelation("trace/pcap/mapping correlation is incomplete")
  }
  let builder = StringBuilder::new()
  capture_canonical_field(builder, "trace", trace.digest_hex())
  capture_canonical_field(builder, "pcapng", capture.digest_hex())
  capture_canonical_field(builder, "mapping", report.mapping_digest_hex())
  capture_canonical_field(
    builder,
    "mapping-bytes",
    @utf8.decode(report.canonical_mapping()) catch {
      _ => raise InvalidCorrelation("canonical mapping is not UTF-8")
    },
  )
  let canonical_bytes = @utf8.encode(builder.to_string())
  let canonical = try! @isocontent.CanonicalBytes::new(
    CaptureReplayContent,
    schema_version=1,
    canonical_bytes,
  )
  {
    trace_digest: trace.digest_hex(),
    capture_digest: capture.digest_hex(),
    mapping_digest: report.mapping_digest_hex(),
    canonical_bytes: copy_capture_bytes(canonical_bytes),
    digest: canonical.digest(),
  }
}

///|
pub fn CaptureReplayArtifact::trace_digest(
  self : CaptureReplayArtifact,
) -> String {
  self.trace_digest
}

///|
pub fn CaptureReplayArtifact::capture_digest(
  self : CaptureReplayArtifact,
) -> String {
  self.capture_digest
}

///|
pub fn CaptureReplayArtifact::mapping_digest(
  self : CaptureReplayArtifact,
) -> String {
  self.mapping_digest
}

///|
pub fn CaptureReplayArtifact::canonical_bytes(
  self : CaptureReplayArtifact,
) -> Bytes {
  copy_capture_bytes(self.canonical_bytes)
}

///|
pub fn CaptureReplayArtifact::digest_hex(
  self : CaptureReplayArtifact,
) -> String {
  self.digest.to_hex()
}

///|
fn canonical_mapping_order(
  mapping : Array[CaptureTraceMappingEntry],
) -> Array[CaptureTraceMappingEntry] {
  let sorted = mapping.copy()
  sorted.sort_by((left, right) => {
    let event_order = left.trace_event_id().compare(right.trace_event_id())
    if event_order != 0 {
      event_order
    } else {
      let ordinal_order = left
        .capture_ordinal()
        .compare(right.capture_ordinal())
      if ordinal_order != 0 {
        ordinal_order
      } else {
        left.relation().label().compare(right.relation().label())
      }
    }
  })
  sorted
}

///|
fn canonical_mapping_bytes(mapping : Array[CaptureTraceMappingEntry]) -> Bytes {
  let builder = StringBuilder::new()
  for entry in mapping {
    capture_canonical_field(
      builder,
      "event",
      entry.trace_event_id().to_string(),
    )
    capture_canonical_field(
      builder,
      "packet",
      entry.capture_ordinal().to_string(),
    )
    capture_canonical_field(builder, "relation", entry.relation().label())
  }
  @utf8.encode(builder.to_string())
}

///|
fn find_required_event(
  events : Array[@trace.RunEvent],
  event_id : Int64,
) -> @trace.RunEvent? {
  for event in events {
    if event.event_id() == event_id {
      return Some(event)
    }
  }
  None
}

///|
fn find_mapping_for_event(
  mapping : Array[CaptureTraceMappingEntry],
  event_id : Int64,
) -> CaptureTraceMappingEntry? {
  for entry in mapping {
    if entry.trace_event_id() == event_id {
      return Some(entry)
    }
  }
  None
}

///|
fn capture_canonical_field(
  builder : StringBuilder,
  name : String,
  value : String,
) -> Unit {
  builder.write_string(name)
  builder.write_char(':')
  builder.write_string(value.length().to_string())
  builder.write_char(':')
  builder.write_string(value)
  builder.write_char('\n')
}
