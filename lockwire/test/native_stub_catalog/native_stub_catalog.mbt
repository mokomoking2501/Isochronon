///|
/// MoonBit policy tests for native stub catalog evidence.
///
/// This package owns catalog-level correctness that used to be mixed into
/// `check-native-stub-catalog.ps1`: module/ledger report pass state, required
/// capability families, helper/fallback mirror counts, and raw/UDP roster
/// counts. Scripts still own `moon.pkg` text parsing, C source export scans,
/// include lattice checks, platform gates, header guards, and fallback source
/// token lockdown.

///|
pub fn native_stub_catalog_policy_schema() -> String {
  "lockwire.native-stub-catalog-policy.v1"
}

///|
pub(all) struct NativeStubCatalogPolicyInput {
  module_report_passes : Bool
  ledger_report_passes : Bool
  module_count : Int
  declared_c_file_count : Int
  catalog_c_file_count : Int
  ledger_entry_count : Int
  helper_only_count : Int
  fallback_mirror_count : Int
  raw_roster_count : Int
  udp_roster_count : Int
  capability_families : Array[String]
} derive(Eq, Debug)

///|
pub(all) struct NativeStubCatalogPolicyReport {
  schema : String
  module_report_passes : Bool
  ledger_report_passes : Bool
  module_count : Int
  declared_c_file_count : Int
  catalog_c_file_count : Int
  ledger_entry_count : Int
  required_capability_family_count : Int
  present_required_capability_family_count : Int
  missing_required_capability_family_count : Int
  helper_only_count : Int
  fallback_mirror_count : Int
  raw_roster_count : Int
  udp_roster_count : Int
  module_report_failure_count : Int
  ledger_report_failure_count : Int
  helper_policy_failure_count : Int
  fallback_policy_failure_count : Int
  roster_policy_failure_count : Int
  replaces_moon_pkg_file_parsing : Bool
  replaces_c_source_export_scan : Bool
  replaces_native_ffi_source_scan : Bool
  replaces_include_lattice_scan : Bool
  replaces_platform_gate_scan : Bool
  replaces_header_guard_scan : Bool
  replaces_shell_execution : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn native_stub_catalog_policy_input() -> NativeStubCatalogPolicyInput {
  let module_report = @native.native_stub_module_report()
  let ledger_report = @native.native_stub_capability_ledger_report()
  let families = native_stub_capability_families()
  {
    module_report_passes: module_report.passes(),
    ledger_report_passes: ledger_report.passes(),
    module_count: module_report.module_count,
    declared_c_file_count: module_report.moon_pkg_native_stub_file_count,
    catalog_c_file_count: module_report.catalog_c_file_count,
    ledger_entry_count: ledger_report.entry_count,
    helper_only_count: ledger_report.helper_only_count,
    fallback_mirror_count: ledger_report.fallback_mirror_count,
    raw_roster_count: @native.native_stub_raw_socket_symbol_roster().length(),
    udp_roster_count: @native.native_stub_udp_symbol_roster().length(),
    capability_families: families,
  }
}

///|
pub fn native_stub_catalog_policy_report() -> NativeStubCatalogPolicyReport {
  native_stub_catalog_policy_report_from_input(
    native_stub_catalog_policy_input(),
  )
}

///|
pub fn native_stub_catalog_policy_report_from_input(
  input : NativeStubCatalogPolicyInput,
) -> NativeStubCatalogPolicyReport {
  let required = required_capability_families()
  let present = count_present_required_families(input.capability_families)
  {
    schema: native_stub_catalog_policy_schema(),
    module_report_passes: input.module_report_passes,
    ledger_report_passes: input.ledger_report_passes,
    module_count: input.module_count,
    declared_c_file_count: input.declared_c_file_count,
    catalog_c_file_count: input.catalog_c_file_count,
    ledger_entry_count: input.ledger_entry_count,
    required_capability_family_count: required.length(),
    present_required_capability_family_count: present,
    missing_required_capability_family_count: required.length() - present,
    helper_only_count: input.helper_only_count,
    fallback_mirror_count: input.fallback_mirror_count,
    raw_roster_count: input.raw_roster_count,
    udp_roster_count: input.udp_roster_count,
    module_report_failure_count: bool_count(!input.module_report_passes),
    ledger_report_failure_count: bool_count(!input.ledger_report_passes),
    helper_policy_failure_count: bool_count(input.helper_only_count != 8),
    fallback_policy_failure_count: bool_count(input.fallback_mirror_count != 4),
    roster_policy_failure_count: count_roster_policy_failures(input),
    replaces_moon_pkg_file_parsing: false,
    replaces_c_source_export_scan: false,
    replaces_native_ffi_source_scan: false,
    replaces_include_lattice_scan: false,
    replaces_platform_gate_scan: false,
    replaces_header_guard_scan: false,
    replaces_shell_execution: false,
    live_io_evidence: false,
  }
}

///|
pub fn NativeStubCatalogPolicyReport::passes(
  self : NativeStubCatalogPolicyReport,
) -> Bool {
  self.schema == native_stub_catalog_policy_schema() &&
  self.module_count > 0 &&
  self.declared_c_file_count > 0 &&
  self.catalog_c_file_count == self.declared_c_file_count &&
  self.ledger_entry_count == self.declared_c_file_count &&
  self.missing_required_capability_family_count == 0 &&
  self.module_report_failure_count == 0 &&
  self.ledger_report_failure_count == 0 &&
  self.helper_policy_failure_count == 0 &&
  self.fallback_policy_failure_count == 0 &&
  self.roster_policy_failure_count == 0 &&
  !self.replaces_moon_pkg_file_parsing &&
  !self.replaces_c_source_export_scan &&
  !self.replaces_native_ffi_source_scan &&
  !self.replaces_include_lattice_scan &&
  !self.replaces_platform_gate_scan &&
  !self.replaces_header_guard_scan &&
  !self.replaces_shell_execution &&
  !self.live_io_evidence
}

///|
fn native_stub_capability_families() -> Array[String] {
  let families : Array[String] = []
  for entry in @native.native_stub_capability_ledger() {
    push_unique_string(families, entry.capability_family)
  }
  families
}

///|
fn required_capability_families() -> Array[String] {
  [
    "common-status", "common-handle", "common-bytes", "common", "loader", "listing",
    "adapter", "session", "send", "receive", "capture", "filter", "pcap-common",
    "pcap", "frame-pool-common", "frame-pool-lifecycle", "frame-pool-state", "frame-pool-io",
    "fallback", "clock-windows", "clock-posix", "clock-unsupported",
  ]
}

///|
fn count_present_required_families(families : Array[String]) -> Int {
  let mut count = 0
  for required in required_capability_families() {
    if contains_string(families, required) {
      count += 1
    }
  }
  count
}

///|
fn count_roster_policy_failures(input : NativeStubCatalogPolicyInput) -> Int {
  bool_count(input.raw_roster_count != 6) +
  bool_count(input.udp_roster_count != 5)
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}

///|
fn push_unique_string(items : Array[String], item : String) -> Unit {
  if !contains_string(items, item) {
    items.push(item)
  }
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
