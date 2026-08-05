///|
test "stream parser becomes ready only after exact target IDB" {
  let policy = fixture_policy()
  assert_eq(policy.max_duration_seconds(), 30)
  assert_eq(policy.max_packets(), 8192)
  assert_eq(policy.max_blocks(), 16_384)
  assert_eq(policy.max_capture_bytes(), 16 * 1024 * 1024)
  let capture = fixture_capture(LittleEndian, [
    fixture_packet(b"first", 100L, 2),
  ])
  let shb_length = read_u32(capture, 4, LittleEndian).to_int()
  let idb_length = read_u32(capture, shb_length + 4, LittleEndian).to_int()
  let parser = PcapngStreamParser::new(policy)
  parser.push(capture[:shb_length].to_owned())
  assert_true(!parser.is_ready())
  parser.push(capture[shb_length:shb_length + idb_length - 1].to_owned())
  assert_true(!parser.is_ready())
  parser.push(capture[shb_length + idb_length - 1:].to_owned())
  assert_true(parser.is_ready())
  let artifact = parser.finish()
  assert_eq(artifact.packet_count(), 1)
}

///|
test "little endian capture preserves packet facts and defensive bytes" {
  let source_array = fixture_capture(LittleEndian, [
    fixture_packet(b"frame-a", 100L, 0),
  ]).to_array()
  let source = Bytes::from_array(source_array)
  let artifact = parse_pcapng_capture(source, fixture_policy())
  assert_true(artifact.byte_order() == LittleEndian)
  assert_eq(artifact.interface().name(), fixture_interface())
  assert_eq(artifact.interface().link_type(), 1)
  assert_eq(artifact.interface().snaplen(), 262144)
  assert_eq(artifact.interface().timestamp_resolution(), 6)
  assert_eq(artifact.packet_count(), 1)
  guard artifact.packet_at(0) is Some(packet) else { fail("missing packet") }
  assert_eq(packet.ordinal(), 0)
  assert_eq(packet.frame(), b"frame-a")
  assert_true(packet.direction() == DirectionUnknown)
  assert_true(artifact.interface_drop_count().is_zero())
  guard artifact.os_drop_count() is Some(os_drop_count) else {
    fail("fixture osdrop is missing")
  }
  assert_true(os_drop_count.is_zero())
  assert_true(artifact.all_bytes_consumed())
  let first_digest = artifact.digest_hex()
  source_array[0] = b'X'
  assert_eq(artifact.raw_bytes()[0], b'\x0a')
  let exported = artifact.raw_bytes()
  assert_eq(exported, source)
  assert_eq(artifact.raw_bytes()[0], b'\x0a')
  assert_eq(artifact.digest_hex(), first_digest)
}

///|
test "big endian capture preserves outbound direction" {
  let artifact = parse_pcapng_capture(
    fixture_capture(BigEndian, [fixture_packet(b"frame-b", 200L, 2)]),
    fixture_policy(),
  )
  assert_true(artifact.byte_order() == BigEndian)
  guard artifact.packet_at(0) is Some(packet) else { fail("missing packet") }
  assert_true(packet.direction() == DirectionOutbound)
  assert_eq(packet.timestamp().low_word(), 200L)
}

///|
test "parser rejects block trailer mismatch" {
  let capture_array = fixture_capture(LittleEndian, [
    fixture_packet(b"x", 1L, 0),
  ]).to_array()
  capture_array[capture_array.length() - 1] = b'\xff'
  let capture = Bytes::from_array(capture_array)
  try parse_pcapng_capture(capture, fixture_policy()) catch {
    InvalidCapture(_) => ()
    _ => fail("unexpected trailer error")
  } noraise {
    _ => fail("expected trailer mismatch")
  }
}

///|
test "parser rejects missing and duplicate target interfaces" {
  let no_idb = fixture_capture_without_idb()
  try parse_pcapng_capture(no_idb, fixture_policy()) catch {
    InvalidCapture(_) | IncompleteCapture(_) => ()
    _ => fail("unexpected missing IDB error")
  } noraise {
    _ => fail("expected missing IDB rejection")
  }
  let duplicate = fixture_capture_with_duplicate_idb()
  try parse_pcapng_capture(duplicate, fixture_policy()) catch {
    InvalidCapture(_) => ()
    _ => fail("unexpected duplicate IDB error")
  } noraise {
    _ => fail("expected duplicate IDB rejection")
  }
}

///|
test "parser rejects truncated packets and nonzero drops" {
  let truncated = fixture_capture_with_original_length(8, 9)
  try parse_pcapng_capture(truncated, fixture_policy()) catch {
    InvalidCapture(_) => ()
    _ => fail("unexpected truncation error")
  } noraise {
    _ => fail("expected truncation rejection")
  }
  for
    candidate in [
      fixture_capture_with_statistics_drop(1L, 0L),
      fixture_capture_with_statistics_drop(0L, 1L),
      fixture_capture_without_ifdrop(),
    ] {
    try parse_pcapng_capture(candidate, fixture_policy()) catch {
      IncompleteCapture(_) => ()
      _ => fail("unexpected drop error")
    } noraise {
      _ => fail("expected nonzero/missing drop rejection")
    }
  }
  let no_statistics = fixture_capture_without_statistics()
  try parse_pcapng_capture(no_statistics, fixture_policy()) catch {
    IncompleteCapture(_) => ()
    _ => fail("unexpected missing statistics error")
  } noraise {
    _ => fail("expected missing statistics rejection")
  }
}

///|
test "dumpcap aggregate ifdrop is sufficient when osdrop is unavailable" {
  let capture = parse_pcapng_capture(
    fixture_capture_without_osdrop(),
    fixture_policy(),
  )
  assert_true(capture.interface_drop_count().is_zero())
  assert_true(capture.os_drop_count() is None)
}

///|
test "parser rejects capture duration over thirty seconds" {
  let capture = fixture_capture(LittleEndian, [
    fixture_packet(b"first", 1L, 0),
    fixture_packet(b"late", 30000002L, 0),
  ])
  try parse_pcapng_capture(capture, fixture_policy()) catch {
    CaptureLimitExceeded(_) => ()
    _ => fail("unexpected duration error")
  } noraise {
    _ => fail("expected duration rejection")
  }
}

///|
test "parser reads little endian EPB timestamp high and low as ordered words" {
  let capture = fixture_capture(LittleEndian, [
    fixture_packet_words(b"first", 415784813L, 286594980L, 0),
    fixture_packet_words(b"last", 415784813L, 286616215L, 0),
  ])
  let artifact = parse_pcapng_capture(capture, fixture_policy())
  let packets = artifact.packets()
  assert_eq(packets[0].timestamp().high_word(), 415784813L)
  assert_eq(packets[0].timestamp().low_word(), 286594980L)
  assert_eq(packets[1].timestamp().high_word(), 415784813L)
  assert_eq(packets[1].timestamp().low_word(), 286616215L)
}

///|
test "parser enforces packet and stream byte ceilings" {
  let policy = fixture_policy()
  let packets : Array[FixturePacket] = []
  for index in 0..<(policy.max_packets() + 1) {
    packets.push(fixture_packet(b"x", index.to_int64(), 0))
  }
  try
    parse_pcapng_capture(fixture_capture(LittleEndian, packets), policy)
  catch {
    CaptureLimitExceeded(_) => ()
    _ => fail("unexpected packet ceiling error")
  } noraise {
    _ => fail("expected packet ceiling rejection")
  }
  let parser = PcapngStreamParser::new(policy)
  try
    parser.push(Bytes::from_array(Array::make(16 * 1024 * 1024 + 1, b'\x00')))
  catch {
    CaptureLimitExceeded(_) => ()
    _ => fail("unexpected stream byte ceiling error")
  } noraise {
    _ => fail("expected stream byte ceiling rejection")
  }
}

///|
test "parser rejects invalid section version direction and timestamp order" {
  let bad_version = fixture_capture(LittleEndian, [fixture_packet(b"x", 1L, 0)]).to_array()
  bad_version[12] = b'\x02'
  let bad_magic = fixture_capture(LittleEndian, [fixture_packet(b"x", 1L, 0)]).to_array()
  bad_magic[0] = b'\x00'
  for
    candidate in [
      Bytes::from_array(bad_version),
      Bytes::from_array(bad_magic),
      fixture_capture(LittleEndian, [fixture_packet(b"x", 1L, 3)]),
      fixture_capture(LittleEndian, [
        fixture_packet(b"first", 2L, 0),
        fixture_packet(b"backward", 1L, 0),
      ]),
      fixture_capture_with_simple_packet_block(),
      fixture_capture_with_second_section(),
    ] {
    try parse_pcapng_capture(candidate, fixture_policy()) catch {
      InvalidCapture(_) => ()
      _ => fail("unexpected malformed capture error")
    } noraise {
      _ => fail("expected malformed capture rejection")
    }
  }
}

///|
test "parser requires the exact resolved target interface name" {
  let other_policy = PcapngCapturePolicy::verification_target(
    "\\Device\\NPF_{aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee}",
  )
  try
    parse_pcapng_capture(
      fixture_capture(LittleEndian, [fixture_packet(b"x", 1L, 0)]),
      other_policy,
    )
  catch {
    InvalidCapture(_) => ()
    _ => fail("unexpected interface mismatch error")
  } noraise {
    _ => fail("expected exact target interface rejection")
  }
}

///|
test "parser rejects invalid IDB text and every truncated fixture prefix" {
  try
    parse_pcapng_capture(
      fixture_capture_with_invalid_interface_utf8(),
      fixture_policy(),
    )
  catch {
    InvalidCapture(_) => ()
    _ => fail("unexpected invalid UTF-8 error")
  } noraise {
    _ => fail("expected invalid UTF-8 rejection")
  }
  let complete = fixture_capture(LittleEndian, [
    fixture_packet(b"bounded-fuzz", 1L, 0),
  ])
  for length in 0..<complete.length() {
    try
      parse_pcapng_capture(complete[:length].to_owned(), fixture_policy())
    catch {
      _ => ()
    } noraise {
      _ => fail("truncated prefix unexpectedly accepted at \{length}")
    }
  }
}

///|
test "parser rejects nonzero packet padding" {
  let malformed = fixture_capture(LittleEndian, [fixture_packet(b"x", 1L, 0)]).to_array()
  let bytes = Bytes::from_array(malformed)
  let shb_length = read_u32(bytes, 4, LittleEndian).to_int()
  let idb_length = read_u32(bytes, shb_length + 4, LittleEndian).to_int()
  let epb_data_start = shb_length + idb_length + 28
  malformed[epb_data_start + 1] = b'\xff'
  try
    parse_pcapng_capture(Bytes::from_array(malformed), fixture_policy())
  catch {
    InvalidCapture(_) => ()
    _ => fail("unexpected packet padding error")
  } noraise {
    _ => fail("expected packet padding rejection")
  }
}

///|
test "dumpcap plan owns exact argv bounds without shell" {
  let tool = fixture_tool(DumpcapTool)
  assert_eq(tool.version(), "4.6.7")
  assert_eq(tool.digest_hex().length(), 64)
  let plan = DumpcapCapturePlan::new(
    tool~,
    policy=fixture_policy(),
    capture_filter=fixture_capture_filter(),
  )
  let request = plan.request(fixture_deadline())
  assert_true(!request.uses_shell())
  assert_true(!request.inherits_environment())
  assert_eq(request.stdout_limit(), 16 * 1024 * 1024)
  assert_eq(request.stderr_limit(), 64 * 1024)
  assert_eq(request.stdin(), b"")
  assert_eq(request.argv(), [
    "-i",
    fixture_interface(),
    "-f",
    "ether broadcast",
    "-F",
    "pcapng",
    "-s",
    "0",
    "-a",
    "duration:30",
    "-a",
    "packets:8192",
    "-Q",
    "-w",
    "-",
  ])
  assert_eq(plan.capture_filter().provider_id(), "fixture.provider")
  assert_eq(plan.capture_filter().operation_id(), "inspect-link-identity")
  assert_eq(plan.capture_filter().digest_hex().length(), 64)
  let argv = request.argv()
  argv[0] = "--mutated"
  assert_eq(request.argv()[0], "-i")
}

///|
test "tshark plan reads capture from stdin with fixed fields" {
  let artifact = parse_pcapng_capture(
    fixture_capture(LittleEndian, [fixture_packet(b"x", 1L, 0)]),
    fixture_policy(),
  )
  let plan = TsharkOraclePlan::new(
    tool=fixture_tool(TsharkTool),
    capture=artifact,
  )
  let request = plan.request(fixture_deadline())
  assert_eq(request.stdin(), artifact.raw_bytes())
  assert_true(request.argv().contains("-r"))
  assert_true(request.argv().contains("-"))
  assert_true(request.argv().contains("frame.number"))
  assert_true(request.argv().contains("frame.time_epoch"))
  assert_true(request.argv().contains("separator=/t"))
  assert_true(!request.uses_shell())
  let protocol_plan = TsharkOraclePlan::new(
    tool=fixture_tool(TsharkTool),
    capture=artifact,
    fields=["frame.number", "eth.type", "ecat.cmd", "ecat.data"],
  )
  assert_eq(protocol_plan.fields(), [
    "frame.number", "eth.type", "ecat.cmd", "ecat.data",
  ])
}

///|
test "independent verifier identity is exact path and SHA only" {
  let tool = try! HostToolIdentity::windows_independent_verifier(
    absolute_path="C:\\Isochronon\\isochronon-ar7v-verifier.exe",
    sha256=fixture_sha256(),
  )
  assert_eq(tool.kind(), IndependentVerifierTool)
  assert_eq(tool.version(), "sha256-only")
}

///|
test "tool identity rejects search paths uppercase digest and wrong basename" {
  for
    candidate in [
      ("dumpcap.exe", fixture_sha256()),
      ("C:\\Tools\\dumpcap.exe", fixture_sha256().to_upper()),
      ("C:\\Tools\\tshark.exe", fixture_sha256()),
      ("C:\\Tools\\..\\dumpcap.exe", fixture_sha256()),
      ("C:\\Tools\\.\\dumpcap.exe", fixture_sha256()),
      ("C:\\Tools\\\\dumpcap.exe", fixture_sha256()),
      ("C:\\Tools:shadow\\dumpcap.exe", fixture_sha256()),
    ] {
    try
      HostToolIdentity::windows(
        kind=DumpcapTool,
        absolute_path=candidate.0,
        version="4.6.7",
        sha256=candidate.1,
      )
    catch {
      InvalidProcessPlan(_) => ()
      _ => fail("unexpected tool identity error")
    } noraise {
      _ => fail("expected tool identity rejection")
    }
  }
  try
    HostToolIdentity::windows_dumpcap(
      absolute_path="C:\\Tools\\dumpcap.exe",
      version="4.6.7\nforged",
      sha256=fixture_sha256(),
    )
  catch {
    InvalidProcessPlan(_) => ()
    _ => fail("unexpected tool version error")
  } noraise {
    _ => fail("expected invalid tool version rejection")
  }
}

///|
test "provider capture filter identity and canonical digest are closed" {
  let left = fixture_capture_filter()
  let right = fixture_capture_filter()
  assert_eq(left.digest_hex(), right.digest_hex())
  assert_eq(left.asset_id(), "link-identity-v1")
  try
    ProviderCaptureFilterAsset::new(
      provider_id="fixture.provider",
      operation_id="inspect bus",
      asset_id="link-identity-v1",
      canonical_bpf="ether broadcast",
    )
  catch {
    InvalidProcessPlan(_) => ()
    _ => fail("unexpected capture filter error")
  } noraise {
    _ => fail("expected invalid provider capture filter identity")
  }
}

///|
test "explicit correlation consumes all trace events and packets" {
  let tx = b"tx-frame"
  let rx = b"rx-frame"
  let (trace, tx_id, rx_id) = fixture_trace(tx, rx)
  let capture = parse_pcapng_capture(
    fixture_capture(LittleEndian, [
      fixture_packet(tx, 10L, 2),
      fixture_packet(rx, 11L, 1),
    ]),
    fixture_policy(),
  )
  let mapping = [
    CaptureTraceMappingEntry::new(
      trace_event_id=tx_id,
      capture_ordinal=0,
      relation=WirePacketObservation,
    ),
    CaptureTraceMappingEntry::new(
      trace_event_id=rx_id,
      capture_ordinal=1,
      relation=WirePacketObservation,
    ),
  ]
  let report = correlate_capture_trace(trace, capture, mapping)
  assert_true(report.passes())
  assert_eq(report.trace_io_event_count(), 2)
  assert_eq(report.capture_packet_count(), 2)
  assert_eq(report.cross_clock_comparison_count(), 0)
  assert_eq(report.runtime_clock_domain(), "simulation")
  assert_eq(report.capture_clock_domain(), "pcapng.interface-timestamp")
  let replay = CaptureReplayArtifact::from_correlation(
    trace~,
    capture~,
    mapping~,
  )
  assert_eq(replay.trace_digest(), trace.digest_hex())
  assert_eq(replay.capture_digest(), capture.digest_hex())
  assert_eq(replay.mapping_digest(), report.mapping_digest_hex())
}

///|
test "exact mapping is derived from reopened trace and consumes capture" {
  let tx = b"tx-frame"
  let rx = b"rx-frame"
  let (original, _, _) = fixture_trace(tx, rx)
  let trace = try! @trace.RunTraceArtifact::from_canonical_bytes(
    original.canonical_bytes(),
  )
  let capture = parse_pcapng_capture(
    fixture_capture(LittleEndian, [
      fixture_packet(tx, 10L, 2),
      fixture_packet(rx, 11L, 1),
    ]),
    fixture_policy(),
  )
  let mapping = derive_exact_capture_trace_mapping(trace, capture)
  assert_eq(mapping.length(), 2)
  assert_true(correlate_capture_trace(trace, capture, mapping).passes())
}

///|
test "exact mapping reuses one captured TX packet for local echo" {
  let frame = b"own-tx"
  let (trace, _, _) = fixture_trace(frame, frame)
  let capture = parse_pcapng_capture(
    fixture_capture(LittleEndian, [fixture_packet(frame, 10L, 2)]),
    fixture_policy(),
  )
  let mapping = derive_exact_capture_trace_mapping(trace, capture)
  assert_eq(mapping.length(), 2)
  assert_eq(mapping[0].capture_ordinal(), 0)
  assert_eq(mapping[1].capture_ordinal(), 0)
  assert_eq(mapping[1].relation(), LocalTxEchoObservation)
  assert_true(correlate_capture_trace(trace, capture, mapping).passes())
}

///|
test "mapping digest is independent of declaration order" {
  let tx = b"tx"
  let rx = b"rx"
  let (trace, tx_id, rx_id) = fixture_trace(tx, rx)
  let capture = parse_pcapng_capture(
    fixture_capture(LittleEndian, [
      fixture_packet(tx, 10L, 0),
      fixture_packet(rx, 11L, 0),
    ]),
    fixture_policy(),
  )
  let first = [
    CaptureTraceMappingEntry::new(
      trace_event_id=tx_id,
      capture_ordinal=0,
      relation=WirePacketObservation,
    ),
    CaptureTraceMappingEntry::new(
      trace_event_id=rx_id,
      capture_ordinal=1,
      relation=LocalTxEchoObservation,
    ),
  ]
  let second = [first[1], first[0]]
  assert_eq(
    correlate_capture_trace(trace, capture, first).mapping_digest_hex(),
    correlate_capture_trace(trace, capture, second).mapping_digest_hex(),
  )
}

///|
test "correlation rejects duplicate event ambiguity and extra packet" {
  let tx = b"same"
  let rx = b"same"
  let (trace, tx_id, _rx_id) = fixture_trace(tx, rx)
  let capture = parse_pcapng_capture(
    fixture_capture(LittleEndian, [
      fixture_packet(tx, 10L, 0),
      fixture_packet(rx, 11L, 0),
    ]),
    fixture_policy(),
  )
  let duplicate = [
    CaptureTraceMappingEntry::new(
      trace_event_id=tx_id,
      capture_ordinal=0,
      relation=WirePacketObservation,
    ),
    CaptureTraceMappingEntry::new(
      trace_event_id=tx_id,
      capture_ordinal=1,
      relation=WirePacketObservation,
    ),
  ]
  let report = correlate_capture_trace(trace, capture, duplicate)
  assert_true(!report.passes())
  assert_eq(report.ambiguous_mapping_count(), 1)
  assert_eq(report.unconsumed_capture_packet_count(), 1)
  assert_eq(report.unconsumed_trace_event_count(), 1)
}

///|
test "correlation rejects frame direction and ordinal reordering" {
  let tx = b"tx"
  let rx = b"rx"
  let (trace, tx_id, rx_id) = fixture_trace(tx, rx)
  let capture = parse_pcapng_capture(
    fixture_capture(LittleEndian, [
      fixture_packet(rx, 10L, 2),
      fixture_packet(tx, 11L, 1),
    ]),
    fixture_policy(),
  )
  let mapping = [
    CaptureTraceMappingEntry::new(
      trace_event_id=tx_id,
      capture_ordinal=1,
      relation=WirePacketObservation,
    ),
    CaptureTraceMappingEntry::new(
      trace_event_id=rx_id,
      capture_ordinal=0,
      relation=WirePacketObservation,
    ),
  ]
  let report = correlate_capture_trace(trace, capture, mapping)
  assert_true(!report.passes())
  assert_eq(report.direction_mismatch_count(), 2)
  assert_eq(report.order_mismatch_count(), 1)
  try
    CaptureReplayArtifact::from_correlation(trace~, capture~, mapping~)
  catch {
    InvalidCorrelation(_) => ()
    _ => fail("unexpected replay derivation error")
  } noraise {
    _ => fail("expected replay derivation rejection")
  }
}

///|
priv struct FixturePacket {
  frame : Bytes
  timestamp_high : Int64
  timestamp_low : Int64
  direction_flags : Int
}

///|
fn fixture_packet(
  frame : Bytes,
  timestamp_low : Int64,
  direction_flags : Int,
) -> FixturePacket {
  { frame, timestamp_high: 0L, timestamp_low, direction_flags }
}

///|
fn fixture_packet_words(
  frame : Bytes,
  timestamp_high : Int64,
  timestamp_low : Int64,
  direction_flags : Int,
) -> FixturePacket {
  { frame, timestamp_high, timestamp_low, direction_flags }
}

///|
fn fixture_interface() -> String {
  "\\Device\\NPF_{11111111-2222-3333-4444-555555555555}"
}

///|
fn fixture_policy() -> PcapngCapturePolicy {
  try! PcapngCapturePolicy::verification_target(fixture_interface())
}

///|
fn fixture_capture(
  order : PcapngByteOrder,
  packets : Array[FixturePacket],
) -> Bytes {
  fixture_capture_parts(
    order,
    packets,
    include_idb=true,
    duplicate_idb=false,
    include_statistics=true,
    interface_drop=0L,
    os_drop=0L,
  )
}

///|
fn fixture_capture_without_idb() -> Bytes {
  fixture_capture_parts(
    LittleEndian,
    [],
    include_idb=false,
    duplicate_idb=false,
    include_statistics=false,
    interface_drop=0L,
    os_drop=0L,
  )
}

///|
fn fixture_capture_with_duplicate_idb() -> Bytes {
  fixture_capture_parts(
    LittleEndian,
    [],
    include_idb=true,
    duplicate_idb=true,
    include_statistics=true,
    interface_drop=0L,
    os_drop=0L,
  )
}

///|
fn fixture_capture_without_statistics() -> Bytes {
  fixture_capture_parts(
    LittleEndian,
    [fixture_packet(b"x", 1L, 0)],
    include_idb=true,
    duplicate_idb=false,
    include_statistics=false,
    interface_drop=0L,
    os_drop=0L,
  )
}

///|
fn fixture_capture_with_statistics_drop(
  interface_drop : Int64,
  os_drop : Int64,
) -> Bytes {
  fixture_capture_parts(
    LittleEndian,
    [fixture_packet(b"x", 1L, 0)],
    include_idb=true,
    duplicate_idb=false,
    include_statistics=true,
    interface_drop~,
    os_drop~,
  )
}

///|
fn fixture_capture_without_osdrop() -> Bytes {
  let output : Array[Byte] = []
  fixture_append(output, fixture_shb(LittleEndian))
  fixture_append(output, fixture_idb(LittleEndian))
  fixture_append(
    output,
    fixture_epb_with_lengths(LittleEndian, b"x", 1, 0L, 1L, 0),
  )
  fixture_append(output, fixture_isb_without_osdrop(LittleEndian, 0L))
  Bytes::from_array(output)
}

///|
fn fixture_capture_without_ifdrop() -> Bytes {
  let output : Array[Byte] = []
  fixture_append(output, fixture_shb(LittleEndian))
  fixture_append(output, fixture_idb(LittleEndian))
  fixture_append(
    output,
    fixture_epb_with_lengths(LittleEndian, b"x", 1, 0L, 1L, 0),
  )
  fixture_append(output, fixture_isb_without_ifdrop(LittleEndian, 0L))
  Bytes::from_array(output)
}

///|
fn fixture_capture_with_original_length(
  captured_length : Int,
  original_length : Int,
) -> Bytes {
  let output : Array[Byte] = []
  fixture_append(output, fixture_shb(LittleEndian))
  fixture_append(output, fixture_idb(LittleEndian))
  fixture_append(
    output,
    fixture_epb_with_lengths(
      LittleEndian,
      Bytes::from_array(Array::make(captured_length, b'x')),
      original_length,
      0L,
      1L,
      0,
    ),
  )
  fixture_append(output, fixture_isb(LittleEndian, 0L, 0L))
  Bytes::from_array(output)
}

///|
fn fixture_capture_with_simple_packet_block() -> Bytes {
  let output : Array[Byte] = []
  fixture_append(output, fixture_shb(LittleEndian))
  fixture_append(output, fixture_idb(LittleEndian))
  fixture_append(
    output,
    fixture_block(3L, [b'\x00', b'\x00', b'\x00', b'\x00'], LittleEndian),
  )
  fixture_append(output, fixture_isb(LittleEndian, 0L, 0L))
  Bytes::from_array(output)
}

///|
fn fixture_capture_with_second_section() -> Bytes {
  let output : Array[Byte] = []
  fixture_append(output, fixture_shb(LittleEndian))
  fixture_append(output, fixture_idb(LittleEndian))
  fixture_append(output, fixture_shb(LittleEndian))
  fixture_append(output, fixture_isb(LittleEndian, 0L, 0L))
  Bytes::from_array(output)
}

///|
fn fixture_capture_with_invalid_interface_utf8() -> Bytes {
  let body : Array[Byte] = []
  fixture_push_u16(body, 1, LittleEndian)
  fixture_push_u16(body, 0, LittleEndian)
  fixture_push_u32(body, 262144L, LittleEndian)
  fixture_push_option(body, 2, [b'\xff'], LittleEndian)
  fixture_push_option(body, 9, [b'\x06'], LittleEndian)
  fixture_push_end_option(body, LittleEndian)
  let output : Array[Byte] = []
  fixture_append(output, fixture_shb(LittleEndian))
  fixture_append(output, fixture_block(1L, body, LittleEndian))
  fixture_append(output, fixture_isb(LittleEndian, 0L, 0L))
  Bytes::from_array(output)
}

///|
fn fixture_capture_parts(
  order : PcapngByteOrder,
  packets : Array[FixturePacket],
  include_idb~ : Bool,
  duplicate_idb~ : Bool,
  include_statistics~ : Bool,
  interface_drop~ : Int64,
  os_drop~ : Int64,
) -> Bytes {
  let output : Array[Byte] = []
  fixture_append(output, fixture_shb(order))
  if include_idb {
    fixture_append(output, fixture_idb(order))
  }
  if duplicate_idb {
    fixture_append(output, fixture_idb(order))
  }
  for packet in packets {
    fixture_append(
      output,
      fixture_epb_with_lengths(
        order,
        packet.frame,
        packet.frame.length(),
        packet.timestamp_high,
        packet.timestamp_low,
        packet.direction_flags,
      ),
    )
  }
  if include_statistics {
    fixture_append(output, fixture_isb(order, interface_drop, os_drop))
  }
  Bytes::from_array(output)
}

///|
fn fixture_shb(order : PcapngByteOrder) -> Bytes {
  let body : Array[Byte] = []
  fixture_push_u32(body, 0x1a2b3c4dL, order)
  fixture_push_u16(body, 1, order)
  fixture_push_u16(body, 0, order)
  fixture_push_u64_words(body, 4294967295L, 4294967295L, order)
  fixture_block(0x0a0d0d0aL, body, order)
}

///|
fn fixture_idb(order : PcapngByteOrder) -> Bytes {
  let body : Array[Byte] = []
  fixture_push_u16(body, 1, order)
  fixture_push_u16(body, 0, order)
  fixture_push_u32(body, 262144L, order)
  fixture_push_option(body, 2, @utf8.encode(fixture_interface()), order)
  fixture_push_option(body, 9, Bytes::from_array([b'\x06']), order)
  fixture_push_end_option(body, order)
  fixture_block(1L, body, order)
}

///|
fn fixture_epb_with_lengths(
  order : PcapngByteOrder,
  frame : Bytes,
  original_length : Int,
  timestamp_high : Int64,
  timestamp_low : Int64,
  direction_flags : Int,
) -> Bytes {
  let body : Array[Byte] = []
  fixture_push_u32(body, 0L, order)
  fixture_push_u32(body, timestamp_high, order)
  fixture_push_u32(body, timestamp_low, order)
  fixture_push_u32(body, frame.length().to_int64(), order)
  fixture_push_u32(body, original_length.to_int64(), order)
  fixture_append(body, frame)
  fixture_pad4(body)
  let flags : Array[Byte] = []
  fixture_push_u32(flags, direction_flags.to_int64(), order)
  fixture_push_option(body, 2, Bytes::from_array(flags), order)
  let zero : Array[Byte] = []
  fixture_push_u64_words(zero, 0L, 0L, order)
  fixture_push_option(body, 4, Bytes::from_array(zero), order)
  fixture_push_end_option(body, order)
  fixture_block(6L, body, order)
}

///|
fn fixture_isb(
  order : PcapngByteOrder,
  interface_drop : Int64,
  os_drop : Int64,
) -> Bytes {
  let body : Array[Byte] = []
  fixture_push_u32(body, 0L, order)
  fixture_push_u64_words(body, 0L, 0L, order)
  let ifdrop : Array[Byte] = []
  fixture_push_u64_words(ifdrop, 0L, interface_drop, order)
  fixture_push_option(body, 5, Bytes::from_array(ifdrop), order)
  let osdrop : Array[Byte] = []
  fixture_push_u64_words(osdrop, 0L, os_drop, order)
  fixture_push_option(body, 7, Bytes::from_array(osdrop), order)
  fixture_push_end_option(body, order)
  fixture_block(5L, body, order)
}

///|
fn fixture_isb_without_osdrop(
  order : PcapngByteOrder,
  interface_drop : Int64,
) -> Bytes {
  let body : Array[Byte] = []
  fixture_push_u32(body, 0L, order)
  fixture_push_u64_words(body, 0L, 0L, order)
  let ifdrop : Array[Byte] = []
  fixture_push_u64_words(ifdrop, 0L, interface_drop, order)
  fixture_push_option(body, 5, Bytes::from_array(ifdrop), order)
  fixture_push_end_option(body, order)
  fixture_block(5L, body, order)
}

///|
fn fixture_isb_without_ifdrop(
  order : PcapngByteOrder,
  os_drop : Int64,
) -> Bytes {
  let body : Array[Byte] = []
  fixture_push_u32(body, 0L, order)
  fixture_push_u64_words(body, 0L, 0L, order)
  let osdrop : Array[Byte] = []
  fixture_push_u64_words(osdrop, 0L, os_drop, order)
  fixture_push_option(body, 7, Bytes::from_array(osdrop), order)
  fixture_push_end_option(body, order)
  fixture_block(5L, body, order)
}

///|
fn fixture_block(
  block_type : Int64,
  body : Array[Byte],
  order : PcapngByteOrder,
) -> Bytes {
  let output : Array[Byte] = []
  fixture_push_u32(output, block_type, order)
  let length = 12 + body.length()
  fixture_push_u32(output, length.to_int64(), order)
  for byte in body {
    output.push(byte)
  }
  fixture_push_u32(output, length.to_int64(), order)
  Bytes::from_array(output)
}

///|
fn fixture_push_option(
  output : Array[Byte],
  code : Int,
  data : Bytes,
  order : PcapngByteOrder,
) -> Unit {
  fixture_push_u16(output, code, order)
  fixture_push_u16(output, data.length(), order)
  fixture_append(output, data)
  fixture_pad4(output)
}

///|
fn fixture_push_end_option(
  output : Array[Byte],
  order : PcapngByteOrder,
) -> Unit {
  fixture_push_u16(output, 0, order)
  fixture_push_u16(output, 0, order)
}

///|
fn fixture_push_u16(
  output : Array[Byte],
  value : Int,
  order : PcapngByteOrder,
) -> Unit {
  if order == LittleEndian {
    output.push((value & 0xff).to_byte())
    output.push(((value >> 8) & 0xff).to_byte())
  } else {
    output.push(((value >> 8) & 0xff).to_byte())
    output.push((value & 0xff).to_byte())
  }
}

///|
fn fixture_push_u32(
  output : Array[Byte],
  value : Int64,
  order : PcapngByteOrder,
) -> Unit {
  if order == LittleEndian {
    for shift in [0, 8, 16, 24] {
      output.push(((value >> shift) & 0xffL).to_int().to_byte())
    }
  } else {
    for shift in [24, 16, 8, 0] {
      output.push(((value >> shift) & 0xffL).to_int().to_byte())
    }
  }
}

///|
fn fixture_push_u64_words(
  output : Array[Byte],
  high : Int64,
  low : Int64,
  order : PcapngByteOrder,
) -> Unit {
  if order == LittleEndian {
    fixture_push_u32(output, low, order)
    fixture_push_u32(output, high, order)
  } else {
    fixture_push_u32(output, high, order)
    fixture_push_u32(output, low, order)
  }
}

///|
fn fixture_append(output : Array[Byte], bytes : Bytes) -> Unit {
  for byte in bytes {
    output.push(byte)
  }
}

///|
fn fixture_pad4(output : Array[Byte]) -> Unit {
  while output.length() % 4 != 0 {
    output.push(b'\x00')
  }
}

///|
fn fixture_sha256() -> String {
  "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
}

///|
fn fixture_capture_filter() -> ProviderCaptureFilterAsset {
  try! ProviderCaptureFilterAsset::new(
    provider_id="fixture.provider",
    operation_id="inspect-link-identity",
    asset_id="link-identity-v1",
    canonical_bpf="ether broadcast",
  )
}

///|
fn fixture_tool(kind : HostToolKind) -> HostToolIdentity {
  let basename = match kind {
    DumpcapTool => "dumpcap.exe"
    TsharkTool => "tshark.exe"
    IndependentVerifierTool => "isochronon-ar7v-verifier.exe"
  }
  try! HostToolIdentity::windows(
    kind~,
    absolute_path="C:\\Program Files\\Wireshark\\\{basename}",
    version="4.6.7",
    sha256=fixture_sha256(),
  )
}

///|
fn fixture_deadline() -> @clock.DomainInstant {
  @clock.DomainInstant::new(
    domain=@clock.DomainId::new(name="host-monotonic"),
    ns=10000000000L,
  )
}

///|
fn fixture_trace(
  tx : Bytes,
  rx : Bytes,
) -> (@trace.RunTraceArtifact, Int64, Int64) raise @trace.RunTraceError {
  let recorder = @trace.TraceRecorder::fixture(seed=7)
  let domain = @clock.DomainId::new(name="simulation")
  let tx_blob = recorder.record_blob(tx)
  let tx_id = recorder.record(
    parent_id=None,
    at=@clock.DomainInstant::new(domain~, ns=1L),
    kind=@trace.TxAcceptedByBackend,
    backend_mode=@core.SimulationMode,
    lease_id=Some(1L),
    blob_digest=Some(tx_blob),
    direction=@trace.TxDirection,
    detail="tx",
  )
  let rx_blob = recorder.record_blob(rx)
  let rx_id = recorder.record(
    parent_id=Some(tx_id),
    at=@clock.DomainInstant::new(domain~, ns=2L),
    kind=@trace.RxPolled,
    backend_mode=@core.SimulationMode,
    lease_id=Some(2L),
    blob_digest=Some(rx_blob),
    direction=@trace.RxDirection,
    detail="rx",
  )
  (recorder.finish_committed(), tx_id, rx_id)
}
