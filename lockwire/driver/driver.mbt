///|
/// Link-driver catalog for Lockwire's run-test substrate.

///|
pub fn package_id() -> String {
  "lockwire/driver"
}

///|
pub(all) enum LinkDriverSource {
  MoonEcatHalNative
  ProfinetRawNet
  ProfinetUdpNet
  ProfinetPcapDump
} derive(Eq, Debug)

///|
pub fn LinkDriverSource::label(self : LinkDriverSource) -> String {
  match self {
    MoonEcatHalNative => "moonecat-hal-native"
    ProfinetRawNet => "profinet-rawnet"
    ProfinetUdpNet => "profinet-udpnet"
    ProfinetPcapDump => "profinet-pcapdump"
  }
}

///|
pub(all) enum LinkDriverKind {
  RawEthernetSocket
  UdpDatagramSocket
  PacketCaptureWriter
  InterfaceListing
  HighResolutionClock
  ZeroCopyFramePool
} derive(Eq, Debug)

///|
pub fn LinkDriverKind::label(self : LinkDriverKind) -> String {
  match self {
    RawEthernetSocket => "raw-ethernet-socket"
    UdpDatagramSocket => "udp-datagram-socket"
    PacketCaptureWriter => "packet-capture-writer"
    InterfaceListing => "interface-listing"
    HighResolutionClock => "high-resolution-clock"
    ZeroCopyFramePool => "zero-copy-frame-pool"
  }
}

///|
pub(all) enum LinkDriverRuntime {
  WindowsNpcap
  LinuxRawSocket
  WinsockUdp
  BsdUdpSocket
  PcapFileWriter
  MoonEcatFramePool
  NativeClock
} derive(Eq, Debug)

///|
pub fn LinkDriverRuntime::label(self : LinkDriverRuntime) -> String {
  match self {
    WindowsNpcap => "windows-npcap"
    LinuxRawSocket => "linux-raw-socket"
    WinsockUdp => "winsock-udp"
    BsdUdpSocket => "bsd-udp-socket"
    PcapFileWriter => "pcap-file-writer"
    MoonEcatFramePool => "moonecat-frame-pool"
    NativeClock => "native-clock"
  }
}

///|
pub(all) enum LinkMasterStackKind {
  EtherCatMasterControl
  ProfinetMasterControl
} derive(Eq, Debug)

///|
pub fn LinkMasterStackKind::label(self : LinkMasterStackKind) -> String {
  match self {
    EtherCatMasterControl => "ethercat-master-control"
    ProfinetMasterControl => "profinet-master-control"
  }
}

///|
pub(all) struct LinkDriverSpec {
  id : String
  source : LinkDriverSource
  kind : LinkDriverKind
  runtime : LinkDriverRuntime
  reference_path : String
  operations : Array[String]
  requires_native : Bool
  requires_runtime : Bool
  has_non_native_fallback : Bool
  zero_copy : Bool
  live_validation_locked : Bool
  protocol_import_free : Bool
} derive(Eq, Debug)

///|
pub(all) struct LinkMasterHarness {
  id : String
  stack_kind : LinkMasterStackKind
  protocol_stack_path : String
  master_control_path : String
  driver_ids : Array[String]
  supports_scan : Bool
  supports_cyclic_io : Bool
  supports_recording : Bool
  minimal_master_candidate : Bool
  live_validation_locked : Bool
  lockwire_owns_protocol_semantics : Bool
} derive(Eq, Debug)

///|
pub fn LinkMasterHarness::driver_count(self : LinkMasterHarness) -> Int {
  self.driver_ids.length()
}

///|
pub fn LinkMasterHarness::uses_driver(
  self : LinkMasterHarness,
  driver_id : String,
) -> Bool {
  self.driver_ids.any(fn(item) { item == driver_id })
}

///|
pub fn LinkMasterHarness::passes(self : LinkMasterHarness) -> Bool {
  self.minimal_master_candidate &&
  self.live_validation_locked &&
  !self.lockwire_owns_protocol_semantics &&
  self.supports_scan &&
  self.supports_cyclic_io &&
  self.supports_recording &&
  self.driver_count() > 0
}

///|
pub fn LinkDriverSpec::operation_count(self : LinkDriverSpec) -> Int {
  self.operations.length()
}

///|
pub fn LinkDriverSpec::has_operation(
  self : LinkDriverSpec,
  operation : String,
) -> Bool {
  self.operations.any(fn(item) { item == operation })
}

///|
pub fn LinkDriverSpec::is_native_gate(self : LinkDriverSpec) -> Bool {
  self.requires_native && self.requires_runtime
}

///|
pub fn LinkDriverSpec::catalog_label(self : LinkDriverSpec) -> String {
  "driver.catalog." +
  self.source.label() +
  "." +
  self.kind.label() +
  "." +
  self.runtime.label()
}

///|
pub(all) struct LinkDriverMergeReport {
  catalog_count : Int
  raw_ethernet_count : Int
  udp_datagram_count : Int
  pcap_count : Int
  zero_copy_count : Int
  native_gate_count : Int
  protocol_import_free : Bool
  live_adapter_evidence : Bool
  minimal_master_harness_count : Int
  lockwire_protocol_semantics_owned : Bool
  trace_event_count : Int
  replay_count : Int
  same_seed_stable : Bool
  digest : @core.SimDigest
} derive(Eq, Debug)

///|
pub fn LinkDriverMergeReport::passes(self : LinkDriverMergeReport) -> Bool {
  self.catalog_count >= 7 &&
  self.raw_ethernet_count >= 2 &&
  self.udp_datagram_count >= 2 &&
  self.pcap_count >= 1 &&
  self.zero_copy_count >= 1 &&
  self.native_gate_count == self.catalog_count &&
  self.protocol_import_free &&
  !self.live_adapter_evidence &&
  self.minimal_master_harness_count >= 2 &&
  !self.lockwire_protocol_semantics_owned &&
  self.trace_event_count == self.catalog_count &&
  self.replay_count == self.trace_event_count &&
  self.same_seed_stable
}

///|
pub fn moonecat_link_driver_specs() -> Array[LinkDriverSpec] {
  [
    {
      id: "moonecat.windows_npcap.raw_frame",
      source: MoonEcatHalNative,
      kind: RawEthernetSocket,
      runtime: WindowsNpcap,
      reference_path: "MoonECAT/hal/native/windows_npcap_ffi.mbt",
      operations: ["open", "send", "recv", "close", "list_interfaces"],
      requires_native: true,
      requires_runtime: true,
      has_non_native_fallback: true,
      zero_copy: false,
      live_validation_locked: true,
      protocol_import_free: true,
    },
    {
      id: "moonecat.linux_raw_socket.raw_frame",
      source: MoonEcatHalNative,
      kind: RawEthernetSocket,
      runtime: LinuxRawSocket,
      reference_path: "MoonECAT/hal/native/linux_raw_socket_ffi.mbt",
      operations: ["open", "send", "recv", "close", "list_interfaces"],
      requires_native: true,
      requires_runtime: true,
      has_non_native_fallback: true,
      zero_copy: false,
      live_validation_locked: true,
      protocol_import_free: true,
    },
    {
      id: "moonecat.native.zero_copy_frame_pool",
      source: MoonEcatHalNative,
      kind: ZeroCopyFramePool,
      runtime: MoonEcatFramePool,
      reference_path: "MoonECAT/hal/native/native_zero_copy_nic.mbt",
      operations: [
        "acquire_tx", "tx_buffer", "submit", "recv", "rx_buffer", "release", "close",
      ],
      requires_native: true,
      requires_runtime: true,
      has_non_native_fallback: true,
      zero_copy: true,
      live_validation_locked: true,
      protocol_import_free: true,
    },
  ]
}

///|
pub fn profinet_link_driver_specs() -> Array[LinkDriverSpec] {
  [
    {
      id: "profinet.rawnet.raw_ethernet",
      source: ProfinetRawNet,
      kind: RawEthernetSocket,
      runtime: LinuxRawSocket,
      reference_path: "profinet_master/ffi/rawnet/rawnet.mbt",
      operations: [
        "open", "send", "receive", "local_mac", "set_nonblock", "list_interfaces",
      ],
      requires_native: true,
      requires_runtime: true,
      has_non_native_fallback: false,
      zero_copy: false,
      live_validation_locked: true,
      protocol_import_free: true,
    },
    {
      id: "profinet.rawnet.highres_clock",
      source: ProfinetRawNet,
      kind: HighResolutionClock,
      runtime: NativeClock,
      reference_path: "profinet_master/ffi/rawnet/rawnet.mbt",
      operations: [
        "monotonic_millis", "highres_micros", "sleep_until_micros", "set_realtime_process_priority",
        "set_process_affinity_mask", "set_thread_affinity_mask",
      ],
      requires_native: true,
      requires_runtime: true,
      has_non_native_fallback: false,
      zero_copy: false,
      live_validation_locked: true,
      protocol_import_free: true,
    },
    {
      id: "profinet.udpnet.winsock_udp",
      source: ProfinetUdpNet,
      kind: UdpDatagramSocket,
      runtime: WinsockUdp,
      reference_path: "profinet_master/ffi/udpnet/udpnet.mbt",
      operations: ["open", "send_to", "receive", "close"],
      requires_native: true,
      requires_runtime: true,
      has_non_native_fallback: false,
      zero_copy: false,
      live_validation_locked: true,
      protocol_import_free: true,
    },
    {
      id: "profinet.udpnet.bsd_udp",
      source: ProfinetUdpNet,
      kind: UdpDatagramSocket,
      runtime: BsdUdpSocket,
      reference_path: "profinet_master/ffi/udpnet/udpnet.mbt",
      operations: ["open", "send_to", "receive", "close"],
      requires_native: true,
      requires_runtime: true,
      has_non_native_fallback: false,
      zero_copy: false,
      live_validation_locked: true,
      protocol_import_free: true,
    },
    {
      id: "profinet.pcapdump.capture_writer",
      source: ProfinetPcapDump,
      kind: PacketCaptureWriter,
      runtime: PcapFileWriter,
      reference_path: "profinet_master/ffi/pcapdump/pcapdump.mbt",
      operations: ["open", "write_packet", "write_packet_at", "close"],
      requires_native: true,
      requires_runtime: true,
      has_non_native_fallback: false,
      zero_copy: false,
      live_validation_locked: true,
      protocol_import_free: true,
    },
  ]
}

///|
pub fn native_link_driver_catalog() -> Array[LinkDriverSpec] {
  let catalog : Array[LinkDriverSpec] = []
  for spec in moonecat_link_driver_specs() {
    catalog.push(spec)
  }
  for spec in profinet_link_driver_specs() {
    catalog.push(spec)
  }
  catalog
}

///|
pub fn minimal_master_harnesses() -> Array[LinkMasterHarness] {
  [
    {
      id: "moonecat.minimal_ethercat_master",
      stack_kind: EtherCatMasterControl,
      protocol_stack_path: "MoonECAT/runtime",
      master_control_path: "MoonECAT/runtime/run.mbt",
      driver_ids: [
        "moonecat.windows_npcap.raw_frame", "moonecat.linux_raw_socket.raw_frame",
        "moonecat.native.zero_copy_frame_pool",
      ],
      supports_scan: true,
      supports_cyclic_io: true,
      supports_recording: true,
      minimal_master_candidate: true,
      live_validation_locked: true,
      lockwire_owns_protocol_semantics: false,
    },
    {
      id: "profinet_master.minimal_controller",
      stack_kind: ProfinetMasterControl,
      protocol_stack_path: "profinet_master",
      master_control_path: "profinet_master/cmd/main/rpc_connect.mbt",
      driver_ids: [
        "profinet.rawnet.raw_ethernet", "profinet.rawnet.highres_clock", "profinet.udpnet.winsock_udp",
        "profinet.udpnet.bsd_udp", "profinet.pcapdump.capture_writer",
      ],
      supports_scan: true,
      supports_cyclic_io: true,
      supports_recording: true,
      minimal_master_candidate: true,
      live_validation_locked: true,
      lockwire_owns_protocol_semantics: false,
    },
  ]
}

///|
pub fn native_link_driver_trace_fixture(seed? : Int = 701) -> @trace.TraceLog {
  let log = @trace.TraceLog::new()
  for i, spec in native_link_driver_catalog() {
    log.append(
      @trace.TraceEvent::make(
        event_id=i + 1,
        parent_id=None,
        vtime=@core.VTime::from_ns(Int64::from_int(i + 1) * 100L),
        clock_domain="driver-catalog",
        raw_ns=Int64::from_int(i + 1) * 100L,
        node_id="lockwire-driver",
        medium_id="link-driver-layer",
        channel_id=Some(@core.ChannelId(i + 1)),
        direction=@trace.Meta,
        payload_digest=Some(spec.digest_code()),
        rng_step=i + 1,
        seed~,
        backend=@core.Replay,
        label=spec.catalog_label(),
      ),
    )
  }
  log
}

///|
pub fn minimal_master_harness_trace_fixture(
  seed? : Int = 701,
) -> @trace.TraceLog {
  let log = @trace.TraceLog::new()
  for i, harness in minimal_master_harnesses() {
    log.append(
      @trace.TraceEvent::make(
        event_id=i + 1,
        parent_id=None,
        vtime=@core.VTime::from_ns(Int64::from_int(i + 1) * 1_000L),
        clock_domain="driver-catalog",
        raw_ns=Int64::from_int(i + 1) * 1_000L,
        node_id="minimal-master-harness",
        medium_id="link-driver-layer",
        channel_id=Some(@core.ChannelId(i + 1)),
        direction=@trace.Meta,
        payload_digest=Some(harness.digest_code()),
        rng_step=i + 1,
        seed~,
        backend=@core.Replay,
        label="driver.master." + harness.stack_kind.label() + "." + harness.id,
      ),
    )
  }
  log
}

///|
pub fn native_link_driver_merge_report(
  seed? : Int = 701,
) -> LinkDriverMergeReport {
  let catalog = native_link_driver_catalog()
  let trace = native_link_driver_trace_fixture(seed~)
  let digest = trace.portable_digest(seed~)
  let harnesses = minimal_master_harnesses()
  {
    catalog_count: catalog.length(),
    raw_ethernet_count: count_kind(catalog, RawEthernetSocket),
    udp_datagram_count: count_kind(catalog, UdpDatagramSocket),
    pcap_count: count_kind(catalog, PacketCaptureWriter),
    zero_copy_count: count_kind(catalog, ZeroCopyFramePool),
    native_gate_count: count_native_gates(catalog),
    protocol_import_free: catalog.all(fn(spec) { spec.protocol_import_free }),
    live_adapter_evidence: false,
    minimal_master_harness_count: count_passing_master_harnesses(harnesses),
    lockwire_protocol_semantics_owned: harnesses.any(fn(harness) {
      harness.lockwire_owns_protocol_semantics
    }),
    trace_event_count: trace.len(),
    replay_count: replay_count(trace),
    same_seed_stable: digest ==
    native_link_driver_trace_fixture(seed~).portable_digest(seed~),
    digest,
  }
}

///|
fn count_passing_master_harnesses(
  harnesses : ArrayView[LinkMasterHarness],
) -> Int {
  let mut count = 0
  for harness in harnesses {
    if harness.passes() {
      count += 1
    }
  }
  count
}

///|
fn count_kind(
  catalog : ArrayView[LinkDriverSpec],
  kind : LinkDriverKind,
) -> Int {
  let mut count = 0
  for spec in catalog {
    if spec.kind == kind {
      count += 1
    }
  }
  count
}

///|
fn count_native_gates(catalog : ArrayView[LinkDriverSpec]) -> Int {
  let mut count = 0
  for spec in catalog {
    if spec.is_native_gate() && spec.live_validation_locked {
      count += 1
    }
  }
  count
}

///|
fn replay_count(log : @trace.TraceLog) -> Int {
  let replay = @trace.Replay::from_log(log)
  let mut count = 0
  while !replay.is_exhausted() {
    ignore(replay.next_event())
    count += 1
  }
  count
}

///|
fn LinkDriverSpec::digest_code(self : LinkDriverSpec) -> Int {
  string_digest(self.id) +
  self.source.code() * 1_000 +
  self.kind.code() * 10_000 +
  self.runtime.code() * 100_000
}

///|
fn LinkMasterHarness::digest_code(self : LinkMasterHarness) -> Int {
  string_digest(self.id) +
  self.stack_kind.code() * 1_000 +
  self.driver_count() * 10_000
}

///|
fn string_digest(value : String) -> Int {
  let mut digest = 17
  for c in value {
    digest = digest * 31 + c.to_int()
  }
  digest
}

///|
fn LinkMasterStackKind::code(self : LinkMasterStackKind) -> Int {
  match self {
    EtherCatMasterControl => 1
    ProfinetMasterControl => 2
  }
}

///|
fn LinkDriverSource::code(self : LinkDriverSource) -> Int {
  match self {
    MoonEcatHalNative => 1
    ProfinetRawNet => 2
    ProfinetUdpNet => 3
    ProfinetPcapDump => 4
  }
}

///|
fn LinkDriverKind::code(self : LinkDriverKind) -> Int {
  match self {
    RawEthernetSocket => 1
    UdpDatagramSocket => 2
    PacketCaptureWriter => 3
    InterfaceListing => 4
    HighResolutionClock => 5
    ZeroCopyFramePool => 6
  }
}

///|
fn LinkDriverRuntime::code(self : LinkDriverRuntime) -> Int {
  match self {
    WindowsNpcap => 1
    LinuxRawSocket => 2
    WinsockUdp => 3
    BsdUdpSocket => 4
    PcapFileWriter => 5
    MoonEcatFramePool => 6
    NativeClock => 7
  }
}
