///|
/// Static catalog for the split native C stubs.

///|
pub(all) enum NativeStubTargetGate {
  StubTargetNativeAll
  StubTargetWindowsOnly
  StubTargetLinuxOnly
  StubTargetPosixLike
  StubTargetNonWindowsUnsupported
} derive(Eq, Debug)

///|
pub fn NativeStubTargetGate::label(self : NativeStubTargetGate) -> String {
  match self {
    StubTargetNativeAll => "native-all"
    StubTargetWindowsOnly => "native-windows"
    StubTargetLinuxOnly => "native-linux"
    StubTargetPosixLike => "native-posix-like"
    StubTargetNonWindowsUnsupported => "native-non-windows-unsupported"
  }
}

///|
pub(all) enum NativeStubFallbackBehavior {
  StubFallbackMoonBitOnly
  StubFallbackNativeUnsupportedSymbols
  StubFallbackMoonBitAndNativeUnsupported
} derive(Eq, Debug)

///|
pub fn NativeStubFallbackBehavior::label(
  self : NativeStubFallbackBehavior,
) -> String {
  match self {
    StubFallbackMoonBitOnly => "moonbit-fallback"
    StubFallbackNativeUnsupportedSymbols => "native-unsupported-symbols"
    StubFallbackMoonBitAndNativeUnsupported =>
      "moonbit-fallback+native-unsupported-symbols"
  }
}

///|
pub(all) enum NativeStubLiveBoundary {
  StubNoLiveIo
  StubLocalArtifactOnly
  StubLocalLoopbackOnly
  StubRuntimeProbeOnly
  StubLiveAdapterSurfaceOnly
  StubLocalBufferOnly
  StubUnsupportedOnly
} derive(Eq, Debug)

///|
pub fn NativeStubLiveBoundary::label(self : NativeStubLiveBoundary) -> String {
  match self {
    StubNoLiveIo => "no-live-io"
    StubLocalArtifactOnly => "local-artifact-only"
    StubLocalLoopbackOnly => "local-loopback-only"
    StubRuntimeProbeOnly => "runtime-probe-only"
    StubLiveAdapterSurfaceOnly => "live-adapter-surface-only"
    StubLocalBufferOnly => "local-buffer-only"
    StubUnsupportedOnly => "unsupported-only"
  }
}

///|
pub(all) struct NativeStubModuleDescriptor {
  id : String
  c_files : Array[String]
  support_files : Array[String]
  native_ffi_files : Array[String]
  fallback_ffi_files : Array[String]
  symbol_family : String
  target_gate : NativeStubTargetGate
  fallback_behavior : NativeStubFallbackBehavior
  live_boundary : NativeStubLiveBoundary
  moonbit_fallback_available : Bool
  raw_adapter_implemented : Bool
  live_adapter_implemented : Bool
} derive(Eq, Debug)

///|
pub(all) struct NativeStubModuleReport {
  module_count : Int
  catalog_c_file_count : Int
  moon_pkg_native_stub_file_count : Int
  catalog_native_ffi_file_count : Int
  moon_pkg_native_ffi_file_count : Int
  catalog_fallback_ffi_file_count : Int
  moon_pkg_fallback_ffi_file_count : Int
  missing_from_catalog_count : Int
  extra_in_catalog_count : Int
  missing_native_ffi_from_catalog_count : Int
  extra_native_ffi_in_catalog_count : Int
  missing_fallback_ffi_from_catalog_count : Int
  extra_fallback_ffi_in_catalog_count : Int
  fallback_gap_count : Int
  raw_adapter_count : Int
  live_adapter_count : Int
  runtime_probe_only_count : Int
} derive(Eq, Debug)

///|
pub fn NativeStubModuleDescriptor::c_file_count(
  self : NativeStubModuleDescriptor,
) -> Int {
  self.c_files.length()
}

///|
pub fn NativeStubModuleDescriptor::respects_no_live_boundary(
  self : NativeStubModuleDescriptor,
) -> Bool {
  !self.raw_adapter_implemented &&
  !self.live_adapter_implemented &&
  self.moonbit_fallback_available
}

///|
pub fn NativeStubModuleDescriptor::respects_declared_boundary(
  self : NativeStubModuleDescriptor,
) -> Bool {
  if !self.moonbit_fallback_available {
    return false
  }
  match self.live_boundary {
    StubLiveAdapterSurfaceOnly =>
      self.raw_adapter_implemented && self.live_adapter_implemented
    _ => !self.raw_adapter_implemented && !self.live_adapter_implemented
  }
}

///|
pub fn NativeStubModuleReport::passes(self : NativeStubModuleReport) -> Bool {
  self.module_count > 0 &&
  self.catalog_c_file_count == self.moon_pkg_native_stub_file_count &&
  self.catalog_native_ffi_file_count == self.moon_pkg_native_ffi_file_count &&
  self.catalog_fallback_ffi_file_count == self.moon_pkg_fallback_ffi_file_count &&
  self.missing_from_catalog_count == 0 &&
  self.extra_in_catalog_count == 0 &&
  self.missing_native_ffi_from_catalog_count == 0 &&
  self.extra_native_ffi_in_catalog_count == 0 &&
  self.missing_fallback_ffi_from_catalog_count == 0 &&
  self.extra_fallback_ffi_in_catalog_count == 0 &&
  self.fallback_gap_count == 0 &&
  self.raw_adapter_count == 5 &&
  self.live_adapter_count == 5
}

///|
pub fn native_stub_declared_c_files() -> Array[String] {
  [
    "stub_common.c", "stub_clock.c", "stub_pcap.c", "stub_npcap_windows_loader.c",
    "stub_npcap_windows_listing.c", "stub_npcap_windows_common.c", "stub_npcap_windows_live.c",
    "stub_npcap_windows_live_send.c", "stub_npcap_windows_live_filter.c", "stub_npcap_windows_live_capture.c",
    "stub_npcap_unsupported.c", "stub_raw_socket_linux_common.c", "stub_raw_socket_linux_adapter.c",
    "stub_raw_socket_linux_send.c", "stub_raw_socket_linux_capture.c", "stub_raw_socket_linux_list.c",
    "stub_raw_socket_unsupported.c", "stub_frame_pool.c", "stub_udp_windows_common.c",
    "stub_udp_windows_adapter.c", "stub_udp_windows_send.c", "stub_udp_windows_recv.c",
    "stub_udp_posix_common.c", "stub_udp_posix_adapter.c", "stub_udp_posix_send.c",
    "stub_udp_posix_recv.c", "stub_udp_unsupported.c",
  ]
}

///|
pub fn native_stub_declared_native_ffi_files() -> Array[String] {
  [
    "ffi_common_native.mbt", "ffi_clock_native.mbt", "ffi_pcap_native.mbt", "ffi_npcap_native.mbt",
    "ffi_raw_socket_native.mbt", "ffi_udp_native.mbt", "ffi_frame_pool_native.mbt",
  ]
}

///|
pub fn native_stub_declared_fallback_ffi_files() -> Array[String] {
  [
    "ffi_common_fallback.mbt", "ffi_clock_fallback.mbt", "ffi_pcap_fallback.mbt",
    "ffi_npcap_fallback.mbt", "ffi_raw_socket_fallback.mbt", "ffi_udp_fallback.mbt",
    "ffi_frame_pool_fallback.mbt",
  ]
}

///|
pub fn native_stub_module_catalog() -> Array[NativeStubModuleDescriptor] {
  [
    {
      id: "native.stub.common",
      c_files: ["stub_common.c"],
      support_files: ["stub_common.h"],
      native_ffi_files: ["ffi_common_native.mbt"],
      fallback_ffi_files: ["ffi_common_fallback.mbt"],
      symbol_family: "lockwire_native_stub_version/last_error/handle",
      target_gate: StubTargetNativeAll,
      fallback_behavior: StubFallbackMoonBitOnly,
      live_boundary: StubNoLiveIo,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.clock",
      c_files: ["stub_clock.c"],
      support_files: ["stub_common.h"],
      native_ffi_files: ["ffi_clock_native.mbt"],
      fallback_ffi_files: ["ffi_clock_fallback.mbt"],
      symbol_family: "lockwire_native_highres_micros",
      target_gate: StubTargetNativeAll,
      fallback_behavior: StubFallbackMoonBitOnly,
      live_boundary: StubNoLiveIo,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.pcap_writer",
      c_files: ["stub_pcap.c"],
      support_files: ["stub_common.h"],
      native_ffi_files: ["ffi_pcap_native.mbt"],
      fallback_ffi_files: ["ffi_pcap_fallback.mbt"],
      symbol_family: "lockwire_native_pcap_*",
      target_gate: StubTargetNativeAll,
      fallback_behavior: StubFallbackMoonBitOnly,
      live_boundary: StubLocalArtifactOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.udp_windows_common",
      c_files: ["stub_udp_windows_common.c"],
      support_files: ["stub_common.h", "stub_udp_windows.h"],
      native_ffi_files: ["ffi_udp_native.mbt"],
      fallback_ffi_files: ["ffi_udp_fallback.mbt"],
      symbol_family: "lockwire_native_udp_windows_ensure/fill_sockaddr/handle",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitOnly,
      live_boundary: StubLocalLoopbackOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.udp_windows_adapter",
      c_files: ["stub_udp_windows_adapter.c"],
      support_files: ["stub_common.h", "stub_udp_windows.h"],
      native_ffi_files: ["ffi_udp_native.mbt"],
      fallback_ffi_files: ["ffi_udp_fallback.mbt"],
      symbol_family: "lockwire_native_udp_open/bound_port/close",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitOnly,
      live_boundary: StubLocalLoopbackOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.udp_windows_send",
      c_files: ["stub_udp_windows_send.c"],
      support_files: ["stub_common.h", "stub_udp_windows.h"],
      native_ffi_files: ["ffi_udp_native.mbt"],
      fallback_ffi_files: ["ffi_udp_fallback.mbt"],
      symbol_family: "lockwire_native_udp_sendto",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitOnly,
      live_boundary: StubLocalLoopbackOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.udp_windows_receive",
      c_files: ["stub_udp_windows_recv.c"],
      support_files: ["stub_common.h", "stub_udp_windows.h"],
      native_ffi_files: ["ffi_udp_native.mbt"],
      fallback_ffi_files: ["ffi_udp_fallback.mbt"],
      symbol_family: "lockwire_native_udp_receive",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitOnly,
      live_boundary: StubLocalLoopbackOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.udp_posix_common",
      c_files: ["stub_udp_posix_common.c"],
      support_files: ["stub_common.h", "stub_udp_posix.h"],
      native_ffi_files: ["ffi_udp_native.mbt"],
      fallback_ffi_files: ["ffi_udp_fallback.mbt"],
      symbol_family: "lockwire_native_udp_posix_fill_sockaddr/handle",
      target_gate: StubTargetPosixLike,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubLocalLoopbackOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.udp_posix_adapter",
      c_files: ["stub_udp_posix_adapter.c"],
      support_files: ["stub_common.h", "stub_udp_posix.h"],
      native_ffi_files: ["ffi_udp_native.mbt"],
      fallback_ffi_files: ["ffi_udp_fallback.mbt"],
      symbol_family: "lockwire_native_udp_open/bound_port/close",
      target_gate: StubTargetPosixLike,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubLocalLoopbackOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.udp_posix_send",
      c_files: ["stub_udp_posix_send.c"],
      support_files: ["stub_common.h", "stub_udp_posix.h"],
      native_ffi_files: ["ffi_udp_native.mbt"],
      fallback_ffi_files: ["ffi_udp_fallback.mbt"],
      symbol_family: "lockwire_native_udp_sendto",
      target_gate: StubTargetPosixLike,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubLocalLoopbackOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.udp_posix_receive",
      c_files: ["stub_udp_posix_recv.c"],
      support_files: ["stub_common.h", "stub_udp_posix.h"],
      native_ffi_files: ["ffi_udp_native.mbt"],
      fallback_ffi_files: ["ffi_udp_fallback.mbt"],
      symbol_family: "lockwire_native_udp_receive",
      target_gate: StubTargetPosixLike,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubLocalLoopbackOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.udp_unsupported",
      c_files: ["stub_udp_unsupported.c"],
      support_files: ["stub_common.h"],
      native_ffi_files: ["ffi_udp_native.mbt"],
      fallback_ffi_files: ["ffi_udp_fallback.mbt"],
      symbol_family: "lockwire_native_udp_*",
      target_gate: StubTargetNonWindowsUnsupported,
      fallback_behavior: StubFallbackNativeUnsupportedSymbols,
      live_boundary: StubUnsupportedOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.npcap_windows_loader",
      c_files: ["stub_npcap_windows_loader.c"],
      support_files: ["stub_common.h", "stub_npcap_windows.h"],
      native_ffi_files: ["ffi_npcap_native.mbt"],
      fallback_ffi_files: ["ffi_npcap_fallback.mbt"],
      symbol_family: "lockwire_native_npcap_probe/runtime",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubRuntimeProbeOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.npcap_windows_listing",
      c_files: ["stub_npcap_windows_listing.c"],
      support_files: ["stub_common.h", "stub_npcap_windows.h"],
      native_ffi_files: ["ffi_npcap_native.mbt"],
      fallback_ffi_files: ["ffi_npcap_fallback.mbt"],
      symbol_family: "lockwire_native_npcap_list_interfaces_text",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubRuntimeProbeOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.npcap_windows_common",
      c_files: ["stub_npcap_windows_common.c"],
      support_files: ["stub_common.h", "stub_npcap_windows.h"],
      native_ffi_files: ["ffi_npcap_native.mbt"],
      fallback_ffi_files: ["ffi_npcap_fallback.mbt"],
      symbol_family: "lockwire_native_npcap_live_handle/copy_bytes",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubNoLiveIo,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.npcap_windows_live",
      c_files: ["stub_npcap_windows_live.c"],
      support_files: ["stub_common.h", "stub_npcap_windows.h"],
      native_ffi_files: ["ffi_npcap_native.mbt"],
      fallback_ffi_files: ["ffi_npcap_fallback.mbt"],
      symbol_family: "lockwire_native_npcap_live_adapter_implemented/open_live/close_live/session",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubLiveAdapterSurfaceOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: true,
      live_adapter_implemented: true,
    },
    {
      id: "native.stub.npcap_windows_live_send",
      c_files: ["stub_npcap_windows_live_send.c"],
      support_files: ["stub_common.h", "stub_npcap_windows.h"],
      native_ffi_files: ["ffi_npcap_native.mbt"],
      fallback_ffi_files: ["ffi_npcap_fallback.mbt"],
      symbol_family: "lockwire_native_npcap_send_packet",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubLiveAdapterSurfaceOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: true,
      live_adapter_implemented: true,
    },
    {
      id: "native.stub.npcap_windows_live_filter",
      c_files: ["stub_npcap_windows_live_filter.c"],
      support_files: ["stub_common.h", "stub_npcap_windows.h"],
      native_ffi_files: ["ffi_npcap_native.mbt"],
      fallback_ffi_files: ["ffi_npcap_fallback.mbt"],
      symbol_family: "lockwire_native_npcap_set_filter",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubLiveAdapterSurfaceOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: true,
      live_adapter_implemented: true,
    },
    {
      id: "native.stub.npcap_windows_live_capture",
      c_files: ["stub_npcap_windows_live_capture.c"],
      support_files: ["stub_common.h", "stub_npcap_windows.h"],
      native_ffi_files: ["ffi_npcap_native.mbt"],
      fallback_ffi_files: ["ffi_npcap_fallback.mbt"],
      symbol_family: "lockwire_native_npcap_capture_one",
      target_gate: StubTargetWindowsOnly,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubLiveAdapterSurfaceOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: true,
      live_adapter_implemented: true,
    },
    {
      id: "native.stub.npcap_unsupported",
      c_files: ["stub_npcap_unsupported.c"],
      support_files: ["stub_common.h"],
      native_ffi_files: ["ffi_npcap_native.mbt"],
      fallback_ffi_files: ["ffi_npcap_fallback.mbt"],
      symbol_family: "lockwire_native_npcap_*",
      target_gate: StubTargetNonWindowsUnsupported,
      fallback_behavior: StubFallbackNativeUnsupportedSymbols,
      live_boundary: StubUnsupportedOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
    {
      id: "native.stub.raw_socket_linux",
      c_files: [
        "stub_raw_socket_linux_common.c", "stub_raw_socket_linux_adapter.c", "stub_raw_socket_linux_send.c",
        "stub_raw_socket_linux_capture.c", "stub_raw_socket_linux_list.c", "stub_raw_socket_unsupported.c",
      ],
      support_files: ["stub_common.h"],
      native_ffi_files: ["ffi_raw_socket_native.mbt"],
      fallback_ffi_files: ["ffi_raw_socket_fallback.mbt"],
      symbol_family: "lockwire_native_raw_socket_*",
      target_gate: StubTargetLinuxOnly,
      fallback_behavior: StubFallbackMoonBitAndNativeUnsupported,
      live_boundary: StubLiveAdapterSurfaceOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: true,
      live_adapter_implemented: true,
    },
    {
      id: "native.stub.frame_pool",
      c_files: ["stub_frame_pool.c"],
      support_files: ["stub_common.h"],
      native_ffi_files: ["ffi_frame_pool_native.mbt"],
      fallback_ffi_files: ["ffi_frame_pool_fallback.mbt"],
      symbol_family: "lockwire_native_frame_pool_*",
      target_gate: StubTargetNativeAll,
      fallback_behavior: StubFallbackMoonBitOnly,
      live_boundary: StubLocalBufferOnly,
      moonbit_fallback_available: true,
      raw_adapter_implemented: false,
      live_adapter_implemented: false,
    },
  ]
}

///|
pub fn native_stub_catalog_native_ffi_files() -> Array[String] {
  let files : Array[String] = []
  for entry in native_stub_module_catalog() {
    for file in entry.native_ffi_files {
      push_unique_string(files, file)
    }
  }
  files
}

///|
pub fn native_stub_catalog_fallback_ffi_files() -> Array[String] {
  let files : Array[String] = []
  for entry in native_stub_module_catalog() {
    for file in entry.fallback_ffi_files {
      push_unique_string(files, file)
    }
  }
  files
}

///|
pub fn native_stub_catalog_c_files() -> Array[String] {
  let files : Array[String] = []
  for entry in native_stub_module_catalog() {
    for file in entry.c_files {
      files.push(file)
    }
  }
  files
}

///|
pub fn native_stub_raw_socket_symbol_roster() -> Array[String] {
  [
    "lockwire_native_raw_socket_adapter_implemented", "lockwire_native_raw_socket_list_interfaces_text",
    "lockwire_native_raw_socket_open", "lockwire_native_raw_socket_send_packet",
    "lockwire_native_raw_socket_capture_one", "lockwire_native_raw_socket_close",
  ]
}

///|
pub fn native_stub_udp_symbol_roster() -> Array[String] {
  [
    "lockwire_native_udp_open", "lockwire_native_udp_bound_port", "lockwire_native_udp_sendto",
    "lockwire_native_udp_receive", "lockwire_native_udp_close",
  ]
}

///|
pub fn native_stub_module_report() -> NativeStubModuleReport {
  let catalog = native_stub_module_catalog()
  let declared = native_stub_declared_c_files()
  let declared_native_ffi = native_stub_declared_native_ffi_files()
  let declared_fallback_ffi = native_stub_declared_fallback_ffi_files()
  let catalog_files = native_stub_catalog_c_files()
  let catalog_native_ffi = native_stub_catalog_native_ffi_files()
  let catalog_fallback_ffi = native_stub_catalog_fallback_ffi_files()
  {
    module_count: catalog.length(),
    catalog_c_file_count: catalog_files.length(),
    moon_pkg_native_stub_file_count: declared.length(),
    catalog_native_ffi_file_count: catalog_native_ffi.length(),
    moon_pkg_native_ffi_file_count: declared_native_ffi.length(),
    catalog_fallback_ffi_file_count: catalog_fallback_ffi.length(),
    moon_pkg_fallback_ffi_file_count: declared_fallback_ffi.length(),
    missing_from_catalog_count: count_missing(declared, catalog_files),
    extra_in_catalog_count: count_missing(catalog_files, declared),
    missing_native_ffi_from_catalog_count: count_missing(
      declared_native_ffi, catalog_native_ffi,
    ),
    extra_native_ffi_in_catalog_count: count_missing(
      catalog_native_ffi, declared_native_ffi,
    ),
    missing_fallback_ffi_from_catalog_count: count_missing(
      declared_fallback_ffi, catalog_fallback_ffi,
    ),
    extra_fallback_ffi_in_catalog_count: count_missing(
      catalog_fallback_ffi, declared_fallback_ffi,
    ),
    fallback_gap_count: count_fallback_gaps(catalog),
    raw_adapter_count: count_raw_adapters(catalog),
    live_adapter_count: count_live_adapters(catalog),
    runtime_probe_only_count: count_runtime_probe_only(catalog),
  }
}

///|
fn push_unique_string(items : Array[String], item : String) -> Unit {
  if !contains_string(items, item) {
    items.push(item)
  }
}

///|
fn count_missing(expected : Array[String], actual : Array[String]) -> Int {
  let mut missing = 0
  for item in expected {
    if !contains_string(actual, item) {
      missing = missing + 1
    }
  }
  missing
}

///|
fn contains_string(items : Array[String], item : String) -> Bool {
  for got in items {
    if got == item {
      return true
    }
  }
  false
}

///|
fn count_fallback_gaps(catalog : Array[NativeStubModuleDescriptor]) -> Int {
  let mut count = 0
  for entry in catalog {
    if !entry.moonbit_fallback_available {
      count = count + 1
    }
  }
  count
}

///|
fn count_raw_adapters(catalog : Array[NativeStubModuleDescriptor]) -> Int {
  let mut count = 0
  for entry in catalog {
    if entry.raw_adapter_implemented {
      count = count + 1
    }
  }
  count
}

///|
fn count_live_adapters(catalog : Array[NativeStubModuleDescriptor]) -> Int {
  let mut count = 0
  for entry in catalog {
    if entry.live_adapter_implemented {
      count = count + 1
    }
  }
  count
}

///|
fn count_runtime_probe_only(catalog : Array[NativeStubModuleDescriptor]) -> Int {
  let mut count = 0
  for entry in catalog {
    if entry.live_boundary == StubRuntimeProbeOnly {
      count = count + 1
    }
  }
  count
}
