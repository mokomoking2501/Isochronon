///|
test "native stub catalog policy accepts current public catalog reports" {
  let report = native_stub_catalog_policy_report()
  assert_true(report.passes())
  assert_eq(report.schema, native_stub_catalog_policy_schema())
  assert_true(report.module_report_passes)
  assert_true(report.ledger_report_passes)
  assert_true(report.module_count > 0)
  assert_true(report.declared_c_file_count > 0)
  assert_eq(report.catalog_c_file_count, report.declared_c_file_count)
  assert_eq(report.ledger_entry_count, report.declared_c_file_count)
  assert_eq(
    report.present_required_capability_family_count,
    report.required_capability_family_count,
  )
  assert_eq(report.helper_only_count, 8)
  assert_eq(report.fallback_mirror_count, 4)
  assert_eq(report.raw_roster_count, 6)
  assert_eq(report.udp_roster_count, 5)
  assert_true(!report.replaces_moon_pkg_file_parsing)
  assert_true(!report.replaces_c_source_export_scan)
  assert_true(!report.replaces_native_ffi_source_scan)
  assert_true(!report.replaces_include_lattice_scan)
  assert_true(!report.replaces_platform_gate_scan)
  assert_true(!report.replaces_header_guard_scan)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.live_io_evidence)
}

///|
test "native stub catalog policy rejects missing capability family" {
  let report = native_stub_catalog_policy_report_from_input(
    input_with_families(["common-status"]),
  )
  assert_true(!report.passes())
  assert_true(report.missing_required_capability_family_count > 0)
}

///|
test "native stub catalog policy rejects failed module report" {
  let report = native_stub_catalog_policy_report_from_input(
    input_with_module_report(false),
  )
  assert_true(!report.passes())
  assert_eq(report.module_report_failure_count, 1)
}

///|
test "native stub catalog policy rejects failed ledger report" {
  let report = native_stub_catalog_policy_report_from_input(
    input_with_ledger_report(false),
  )
  assert_true(!report.passes())
  assert_eq(report.ledger_report_failure_count, 1)
}

///|
test "native stub catalog policy rejects helper and fallback count drift" {
  let report = native_stub_catalog_policy_report_from_input(
    input_with_helper_and_fallback_counts(7, 3),
  )
  assert_true(!report.passes())
  assert_eq(report.helper_policy_failure_count, 1)
  assert_eq(report.fallback_policy_failure_count, 1)
}

///|
test "native stub catalog policy rejects raw and udp roster drift" {
  let report = native_stub_catalog_policy_report_from_input(
    input_with_roster_counts(5, 4),
  )
  assert_true(!report.passes())
  assert_eq(report.roster_policy_failure_count, 2)
}

///|
fn input_with_families(
  families : Array[String],
) -> NativeStubCatalogPolicyInput {
  let base = native_stub_catalog_policy_input()
  {
    module_report_passes: base.module_report_passes,
    ledger_report_passes: base.ledger_report_passes,
    module_count: base.module_count,
    declared_c_file_count: base.declared_c_file_count,
    catalog_c_file_count: base.catalog_c_file_count,
    ledger_entry_count: base.ledger_entry_count,
    helper_only_count: base.helper_only_count,
    fallback_mirror_count: base.fallback_mirror_count,
    raw_roster_count: base.raw_roster_count,
    udp_roster_count: base.udp_roster_count,
    capability_families: families,
  }
}

///|
fn input_with_module_report(passes : Bool) -> NativeStubCatalogPolicyInput {
  let base = native_stub_catalog_policy_input()
  {
    module_report_passes: passes,
    ledger_report_passes: base.ledger_report_passes,
    module_count: base.module_count,
    declared_c_file_count: base.declared_c_file_count,
    catalog_c_file_count: base.catalog_c_file_count,
    ledger_entry_count: base.ledger_entry_count,
    helper_only_count: base.helper_only_count,
    fallback_mirror_count: base.fallback_mirror_count,
    raw_roster_count: base.raw_roster_count,
    udp_roster_count: base.udp_roster_count,
    capability_families: base.capability_families,
  }
}

///|
fn input_with_ledger_report(passes : Bool) -> NativeStubCatalogPolicyInput {
  let base = native_stub_catalog_policy_input()
  {
    module_report_passes: base.module_report_passes,
    ledger_report_passes: passes,
    module_count: base.module_count,
    declared_c_file_count: base.declared_c_file_count,
    catalog_c_file_count: base.catalog_c_file_count,
    ledger_entry_count: base.ledger_entry_count,
    helper_only_count: base.helper_only_count,
    fallback_mirror_count: base.fallback_mirror_count,
    raw_roster_count: base.raw_roster_count,
    udp_roster_count: base.udp_roster_count,
    capability_families: base.capability_families,
  }
}

///|
fn input_with_helper_and_fallback_counts(
  helper_only_count : Int,
  fallback_mirror_count : Int,
) -> NativeStubCatalogPolicyInput {
  let base = native_stub_catalog_policy_input()
  {
    module_report_passes: base.module_report_passes,
    ledger_report_passes: base.ledger_report_passes,
    module_count: base.module_count,
    declared_c_file_count: base.declared_c_file_count,
    catalog_c_file_count: base.catalog_c_file_count,
    ledger_entry_count: base.ledger_entry_count,
    helper_only_count,
    fallback_mirror_count,
    raw_roster_count: base.raw_roster_count,
    udp_roster_count: base.udp_roster_count,
    capability_families: base.capability_families,
  }
}

///|
fn input_with_roster_counts(
  raw_roster_count : Int,
  udp_roster_count : Int,
) -> NativeStubCatalogPolicyInput {
  let base = native_stub_catalog_policy_input()
  {
    module_report_passes: base.module_report_passes,
    ledger_report_passes: base.ledger_report_passes,
    module_count: base.module_count,
    declared_c_file_count: base.declared_c_file_count,
    catalog_c_file_count: base.catalog_c_file_count,
    ledger_entry_count: base.ledger_entry_count,
    helper_only_count: base.helper_only_count,
    fallback_mirror_count: base.fallback_mirror_count,
    raw_roster_count,
    udp_roster_count,
    capability_families: base.capability_families,
  }
}
