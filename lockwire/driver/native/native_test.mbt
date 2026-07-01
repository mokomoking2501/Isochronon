///|
test "native link stub report keeps live adapters locked" {
  let report = native_link_stub_report()
  assert_true(report.passes_local_smoke_boundary())
  assert_true(report.lockwire_owns_c_stubs)
  assert_true(report.local_pcap_writer_smoke_safe)
  assert_true(report.live_nic_smoke_locked)
  assert_true(!report.raw_socket_adapter_implemented)
  assert_eq(report.frame_pool_available, report.native_backend_present)
  assert_eq(
    report.udp_socket_adapter_implemented,
    report.native_backend_present,
  )
  assert_true(!report.npcap_runtime_adapter_implemented)
}

///|
test "native stub module catalog mirrors declared C files" {
  let report = native_stub_module_report()
  assert_true(report.passes())
  assert_eq(report.module_count, 9)
  assert_eq(report.catalog_c_file_count, 9)
  assert_eq(report.moon_pkg_native_stub_file_count, 9)
  assert_eq(report.catalog_native_ffi_file_count, 6)
  assert_eq(report.moon_pkg_native_ffi_file_count, 6)
  assert_eq(report.catalog_fallback_ffi_file_count, 6)
  assert_eq(report.moon_pkg_fallback_ffi_file_count, 6)
  assert_eq(report.missing_from_catalog_count, 0)
  assert_eq(report.extra_in_catalog_count, 0)
  assert_eq(report.missing_native_ffi_from_catalog_count, 0)
  assert_eq(report.extra_native_ffi_in_catalog_count, 0)
  assert_eq(report.missing_fallback_ffi_from_catalog_count, 0)
  assert_eq(report.extra_fallback_ffi_in_catalog_count, 0)
  assert_eq(report.fallback_gap_count, 0)
  assert_eq(report.raw_adapter_count, 0)
  assert_eq(report.live_adapter_count, 0)
  assert_eq(report.runtime_probe_only_count, 2)
  assert_true(contains_catalog_file("stub_common.c"))
  assert_true(contains_catalog_file("stub_npcap_windows_loader.c"))
  assert_true(contains_catalog_file("stub_npcap_windows_listing.c"))
  assert_true(contains_catalog_file("stub_npcap_unsupported.c"))
  assert_true(contains_catalog_file("stub_frame_pool.c"))
  assert_true(contains_native_ffi_file("ffi_common_native.mbt"))
  assert_true(contains_native_ffi_file("ffi_npcap_native.mbt"))
  assert_true(contains_native_ffi_file("ffi_frame_pool_native.mbt"))
  assert_true(contains_fallback_ffi_file("ffi_common_fallback.mbt"))
  assert_true(contains_fallback_ffi_file("ffi_npcap_fallback.mbt"))
  assert_true(contains_fallback_ffi_file("ffi_frame_pool_fallback.mbt"))
}

///|
test "native stub module catalog keeps raw and live work out" {
  for entry in native_stub_module_catalog() {
    assert_true(entry.respects_no_live_boundary())
    assert_true(entry.moonbit_fallback_available)
    assert_true(!entry.raw_adapter_implemented)
    assert_true(!entry.live_adapter_implemented)
  }
  let loader = find_module("native.stub.npcap_windows_loader")
  assert_true(contains_file(loader.native_ffi_files, "ffi_npcap_native.mbt"))
  assert_true(
    contains_file(loader.fallback_ffi_files, "ffi_npcap_fallback.mbt"),
  )
  assert_true(loader.live_boundary == StubRuntimeProbeOnly)
  assert_true(loader.target_gate == StubTargetWindowsOnly)
  assert_true(
    loader.fallback_behavior == StubFallbackMoonBitAndNativeUnsupported,
  )
  let unsupported = find_module("native.stub.npcap_unsupported")
  assert_true(unsupported.live_boundary == StubUnsupportedOnly)
  assert_true(unsupported.target_gate == StubTargetNonWindowsUnsupported)
  assert_true(
    unsupported.fallback_behavior == StubFallbackNativeUnsupportedSymbols,
  )
}

///|
fn contains_catalog_file(file : String) -> Bool {
  for got in native_stub_catalog_c_files() {
    if got == file {
      return true
    }
  }
  false
}

///|
fn contains_native_ffi_file(file : String) -> Bool {
  for got in native_stub_catalog_native_ffi_files() {
    if got == file {
      return true
    }
  }
  false
}

///|
fn contains_fallback_ffi_file(file : String) -> Bool {
  for got in native_stub_catalog_fallback_ffi_files() {
    if got == file {
      return true
    }
  }
  false
}

///|
fn contains_file(files : Array[String], file : String) -> Bool {
  for got in files {
    if got == file {
      return true
    }
  }
  false
}

///|
fn find_module(id : String) -> NativeStubModuleDescriptor raise {
  for entry in native_stub_module_catalog() {
    if entry.id == id {
      return entry
    }
  }
  fail("missing native stub module")
}
