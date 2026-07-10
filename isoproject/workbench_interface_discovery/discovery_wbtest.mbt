///|
fn native_interface(
  name : String,
  description? : String = "Ethernet adapter",
) -> @native.NativeNpcapInterfaceInfo {
  { name, description }
}

///|
fn native_report(
  interfaces? : Array[@native.NativeNpcapInterfaceInfo] = [],
  native_backend_present? : Bool = true,
  npcap_runtime_available? : Bool = true,
  interface_listing_supported? : Bool = true,
  interface_count? : Int = -1,
  listing_digest? : Int = 17,
  live_capture_evidence? : Bool = false,
  last_error_code? : Int = 1,
  last_error_message? : String = "ok",
  evidence_label? : String = "native.npcap.interface-list",
) -> @native.NativeNpcapInterfaceListReport {
  {
    native_backend_present,
    npcap_runtime_available,
    interface_listing_supported,
    interfaces,
    interface_count: if interface_count < 0 {
      interfaces.length()
    } else {
      interface_count
    },
    listing_digest,
    live_capture_evidence,
    last_error_code,
    last_error_message,
    evidence_label,
  }
}

///|
test "actual discovery store always preserves no-open boundary" {
  let store = WorkbenchInterfaceDiscoveryStore::new()
  let snapshot = store.snapshot()
  assert_eq(snapshot.sequence, 1)
  assert_true(snapshot.enumeration_attempted)
  assert_true(snapshot.passes_no_open_boundary())
  assert_true(!snapshot.server_opens_nic_now)
  assert_true(!snapshot.device_scan_performed)
  assert_true(!snapshot.capture_performed)
  assert_true(!snapshot.live_evidence_claim)
}

///|
test "normalizer sorts deduplicates rejects and truncates bounded inventory" {
  let inputs : Array[@native.NativeNpcapInterfaceInfo] = []
  inputs.push(native_interface("invalid", description="ignored"))
  inputs.push(native_interface("  \\Device\\NPF_{0}  ", description=" z "))
  for index in 0..<70 {
    inputs.push(
      native_interface(
        "\\Device\\NPF_{" + index.to_string() + "}",
        description=" adapter " + index.to_string() + " ",
      ),
    )
  }
  let snapshot = snapshot_from_native_report(
    native_report(interfaces=inputs),
    7,
  )
  assert_eq(snapshot.status, "available")
  assert_eq(snapshot.sequence, 7)
  assert_eq(snapshot.raw_interface_count, 72)
  assert_eq(snapshot.retained_interface_count, 64)
  assert_eq(snapshot.dropped_interface_count, 8)
  assert_eq(snapshot.invalid_interface_count, 1)
  assert_eq(snapshot.duplicate_interface_count, 1)
  assert_eq(snapshot.truncated_interface_count, 6)
  assert_true(snapshot.interfaces_observed)
  assert_eq(snapshot.interfaces[0].name, "\\Device\\NPF_{0}")
  assert_true(snapshot.contains_exact("\\Device\\NPF_{0}"))
  assert_true(discovery_status_is_valid(snapshot))
  assert_true(interfaces_are_normalized(snapshot.interfaces))
  assert_true(snapshot.passes_no_open_boundary())
  assert_true(
    snapshot.interfaces[0].name.compare(snapshot.interfaces[1].name) < 0,
  )
  let mut duplicate_description = ""
  for interface in snapshot.interfaces {
    if interface.name == "\\Device\\NPF_{0}" {
      duplicate_description = interface.description
    }
  }
  assert_eq(duplicate_description, "z")
}

///|
test "unsupported empty failed and invalid owner states stay distinct" {
  let unsupported = snapshot_from_native_report(
    native_report(
      native_backend_present=false,
      npcap_runtime_available=false,
      interface_listing_supported=false,
      last_error_code=-30,
      last_error_message="Npcap listing is only available on Windows",
    ),
    1,
  )
  assert_eq(unsupported.status, "unsupported")
  assert_true(unsupported.passes_no_open_boundary())
  let empty = snapshot_from_native_report(native_report(), 2)
  assert_eq(empty.status, "empty")
  assert_true(empty.passes_no_open_boundary())
  let failed = snapshot_from_native_report(
    native_report(last_error_code=-33, last_error_message="findalldevs failed"),
    3,
  )
  assert_eq(failed.status, "failed")
  assert_true(failed.passes_no_open_boundary())
  let failed_with_inventory = snapshot_from_native_report(
    native_report(
      interfaces=[native_interface("\\Device\\NPF_{STALE}")],
      last_error_code=-33,
      last_error_message="findalldevs failed after stale inventory",
    ),
    4,
  )
  assert_eq(failed_with_inventory.status, "invalid-owner-report")
  assert_eq(failed_with_inventory.invalid_interface_count, 1)
  assert_eq(failed_with_inventory.dropped_interface_count, 1)
  assert_true(failed_with_inventory.passes_no_open_boundary())
  let invalid = snapshot_from_native_report(
    native_report(
      interfaces=[native_interface("\\Device\\NPF_{A}")],
      interface_count=2,
    ),
    5,
  )
  assert_eq(invalid.status, "invalid-owner-report")
  assert_eq(invalid.retained_interface_count, 0)
  assert_eq(invalid.invalid_interface_count, 1)
  assert_true(invalid.passes_no_open_boundary())
}

///|
test "refresh sequence advances and snapshots are defensive copies" {
  let store = store_from_native_report(
    native_report(interfaces=[native_interface("\\Device\\NPF_{A}")]),
  )
  let before = store.snapshot()
  before.interfaces.clear()
  assert_eq(store.snapshot().retained_interface_count, 1)
  let refreshed = store.refresh_from_native_report(
    native_report(interfaces=[native_interface("\\Device\\NPF_{B}")]),
  )
  assert_eq(refreshed.sequence, 2)
  assert_true(refreshed.contains_exact("\\Device\\NPF_{B}"))
  assert_true(!refreshed.contains_exact("\\Device\\NPF_{A}"))
  assert_true(refreshed.passes_no_open_boundary())
}
