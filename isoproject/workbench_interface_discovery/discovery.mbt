///|
/// Npcap host discovery projection and process-local current snapshot.

///|
const WORKBENCH_INTERFACE_CAPACITY : Int = 64

///|
const WORKBENCH_INTERFACE_NAME_LIMIT : Int = 256

///|
const WORKBENCH_INTERFACE_DESCRIPTION_LIMIT : Int = 512

///|
pub fn workbench_interface_capacity() -> Int {
  WORKBENCH_INTERFACE_CAPACITY
}

///|
pub struct WorkbenchInterfaceDiscoveryStore {
  priv mut current : WorkbenchInterfaceDiscoverySnapshot
}

///|
pub fn WorkbenchInterfaceDiscoveryStore::new() -> WorkbenchInterfaceDiscoveryStore {
  store_from_native_report(@native.native_npcap_interface_list_report())
}

///|
pub fn WorkbenchInterfaceDiscoveryStore::snapshot(
  self : WorkbenchInterfaceDiscoveryStore,
) -> WorkbenchInterfaceDiscoverySnapshot {
  copy_discovery_snapshot(self.current)
}

///|
pub fn WorkbenchInterfaceDiscoveryStore::refresh(
  self : WorkbenchInterfaceDiscoveryStore,
) -> WorkbenchInterfaceDiscoverySnapshot {
  self.refresh_from_native_report(@native.native_npcap_interface_list_report())
}

///|
fn WorkbenchInterfaceDiscoveryStore::refresh_from_native_report(
  self : WorkbenchInterfaceDiscoveryStore,
  report : @native.NativeNpcapInterfaceListReport,
) -> WorkbenchInterfaceDiscoverySnapshot {
  self.current = snapshot_from_native_report(report, self.current.sequence + 1)
  self.snapshot()
}

///|
fn store_from_native_report(
  report : @native.NativeNpcapInterfaceListReport,
) -> WorkbenchInterfaceDiscoveryStore {
  { current: snapshot_from_native_report(report, 1) }
}

///|
fn snapshot_from_native_report(
  report : @native.NativeNpcapInterfaceListReport,
  sequence : Int,
) -> WorkbenchInterfaceDiscoverySnapshot {
  let owner_valid = native_owner_report_valid(report)
  let normalized : Array[WorkbenchNpcapInterface] = []
  let mut invalid = 0
  let mut duplicates = 0
  let mut truncated = 0
  if owner_valid &&
    report.native_backend_present &&
    report.npcap_runtime_available &&
    report.interface_listing_supported &&
    report.last_error_code > 0 {
    let candidates : Array[WorkbenchNpcapInterface] = []
    for interface in report.interfaces {
      let name = interface.name.trim().to_owned()
      let description = bounded_description(interface.description)
      if valid_npcap_interface_name(name) {
        candidates.push({
          name,
          description,
          display_label: interface_display_label(name, description),
          selectable: true,
          observed: true,
        })
      } else {
        invalid += 1
      }
    }
    candidates.sort_by(fn(left, right) {
      let by_name = left.name.compare(right.name)
      if by_name == 0 {
        left.description.compare(right.description)
      } else {
        by_name
      }
    })
    let mut previous = ""
    for candidate in candidates {
      if candidate.name == previous {
        duplicates += 1
      } else {
        previous = candidate.name
        if normalized.length() >= WORKBENCH_INTERFACE_CAPACITY {
          truncated += 1
        } else {
          normalized.push(candidate)
        }
      }
    }
  } else if !owner_valid {
    invalid = report.interfaces.length()
  }
  let raw_count = report.interfaces.length()
  let dropped = raw_count - normalized.length()
  let status = discovery_status(report, owner_valid, normalized.length())
  {
    schema: "isoproject.workbench.npcap-interfaces.v1",
    status,
    sequence,
    source: "lockwire.native.npcap.interface-list",
    adapter: "windows-npcap",
    enumeration_attempted: true,
    native_backend_present: report.native_backend_present,
    npcap_runtime_available: report.npcap_runtime_available,
    interface_listing_supported: report.interface_listing_supported,
    owner_report_valid: owner_valid,
    raw_interface_count: raw_count,
    retained_interface_count: normalized.length(),
    dropped_interface_count: dropped,
    invalid_interface_count: invalid,
    duplicate_interface_count: duplicates,
    truncated_interface_count: truncated,
    listing_digest: if report.listing_digest < 0 {
      0
    } else {
      report.listing_digest
    },
    last_error_code: report.last_error_code,
    last_error_message: bounded_description(report.last_error_message),
    interfaces_observed: !normalized.is_empty(),
    server_opens_nic_now: false,
    server_executes_live_io_now: false,
    device_scan_performed: false,
    capture_performed: false,
    runtime_observation_verified: false,
    live_evidence_claim: false,
    interfaces: normalized,
  }
}

///|
fn native_owner_report_valid(
  report : @native.NativeNpcapInterfaceListReport,
) -> Bool {
  report.interface_count >= 0 &&
  report.interface_count == report.interfaces.length() &&
  report.listing_digest >= 0 &&
  !report.live_capture_evidence &&
  report.evidence_label == "native.npcap.interface-list" &&
  (report.last_error_code > 0 || report.interfaces.is_empty()) &&
  (!report.npcap_runtime_available || report.native_backend_present) &&
  (!report.interface_listing_supported || report.npcap_runtime_available) &&
  (
    report.interfaces.is_empty() ||
    (
      report.native_backend_present &&
      report.npcap_runtime_available &&
      report.interface_listing_supported
    )
  )
}

///|
fn discovery_status(
  report : @native.NativeNpcapInterfaceListReport,
  owner_valid : Bool,
  retained_count : Int,
) -> String {
  if !owner_valid {
    "invalid-owner-report"
  } else if !report.native_backend_present ||
    !report.npcap_runtime_available ||
    !report.interface_listing_supported {
    "unsupported"
  } else if report.last_error_code <= 0 {
    "failed"
  } else if retained_count > 0 {
    "available"
  } else {
    "empty"
  }
}

///|
fn valid_npcap_interface_name(name : String) -> Bool {
  name.length() > "\\Device\\NPF_".length() &&
  name.length() <= WORKBENCH_INTERFACE_NAME_LIMIT &&
  name.has_prefix("\\Device\\NPF_")
}

///|
fn bounded_description(text : String) -> String {
  let trimmed = text.trim().to_owned()
  let buf = StringBuilder::new()
  let mut count = 0
  for char in trimmed {
    if count < WORKBENCH_INTERFACE_DESCRIPTION_LIMIT {
      buf.write_char(char)
      count += 1
    }
  }
  buf.to_string()
}

///|
fn interface_display_label(name : String, description : String) -> String {
  if description.length() == 0 {
    name
  } else {
    description + " - " + name
  }
}

///|
fn copy_discovery_snapshot(
  snapshot : WorkbenchInterfaceDiscoverySnapshot,
) -> WorkbenchInterfaceDiscoverySnapshot {
  { ..snapshot, interfaces: snapshot.interfaces.copy() }
}
