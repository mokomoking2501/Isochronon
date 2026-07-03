///|
test "native include policy accepts expected lattice facts" {
  let facts = expected_native_include_facts()
  let report = native_include_policy_report(facts)
  assert_eq(native_include_policy_schema(), "lockwire.native-include-policy.v1")
  assert_true(report.passes())
  assert_eq(report.rule_count, native_include_rules().length())
  assert_eq(report.rule_count, @native.native_stub_declared_c_files().length())
  assert_eq(report.rule_count, 35)
  assert_eq(report.actual_file_count, report.rule_count)
  assert_eq(report.required_include_count, 35)
  assert_eq(report.forbidden_include_count, 24)
  assert_eq(report.missing_file_count, 0)
  assert_eq(report.extra_file_count, 0)
  assert_eq(report.missing_required_include_count, 0)
  assert_eq(report.present_forbidden_include_count, 0)
  assert_eq(report.source_include_violation_count, 0)
  assert_eq(report.duplicate_include_fact_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_include_extraction)
  assert_true(!report.live_io_evidence)
}

///|
test "native include policy rejects missing required include" {
  let report = native_include_policy_report(facts_without_first_include())
  assert_true(!report.passes())
  assert_eq(report.missing_required_include_count, 1)
  assert_eq(report.present_forbidden_include_count, 0)
}

///|
test "native include policy rejects forbidden include" {
  let report = native_include_policy_report(facts_with_forbidden_include())
  assert_true(!report.passes())
  assert_eq(report.missing_required_include_count, 0)
  assert_eq(report.present_forbidden_include_count, 1)
}

///|
test "native include policy rejects source file include" {
  let report = native_include_policy_report(facts_with_source_include())
  assert_true(!report.passes())
  assert_eq(report.source_include_violation_count, 1)
}

///|
test "native include policy rejects extra file facts" {
  let report = native_include_policy_report(facts_with_extra_file())
  assert_true(!report.passes())
  assert_eq(report.extra_file_count, 1)
}

///|
test "native include policy rejects duplicate include facts" {
  let report = native_include_policy_report(
    facts_with_duplicate_first_include(),
  )
  assert_true(!report.passes())
  assert_eq(report.duplicate_include_fact_count, 1)
}

///|
fn facts_without_first_include() -> Array[@native.NativeStubSourceIncludeFact] {
  let base = expected_native_include_facts()
  let facts : Array[@native.NativeStubSourceIncludeFact] = []
  let mut skipped = false
  for fact in base {
    if skipped {
      facts.push(fact)
    } else {
      skipped = true
    }
  }
  facts
}

///|
fn facts_with_forbidden_include() -> Array[@native.NativeStubSourceIncludeFact] {
  let facts = copy_expected_include_facts()
  facts.push(
    include_fact("stub_raw_socket_unsupported.c", "stub_raw_socket_linux.h"),
  )
  facts
}

///|
fn facts_with_source_include() -> Array[@native.NativeStubSourceIncludeFact] {
  let facts = copy_expected_include_facts()
  facts.push(
    include_fact("stub_udp_windows_common.c", "stub_udp_windows_send.c"),
  )
  facts
}

///|
fn facts_with_extra_file() -> Array[@native.NativeStubSourceIncludeFact] {
  let facts = copy_expected_include_facts()
  facts.push(include_fact("stub_unlisted.c", "stub_common.h"))
  facts
}

///|
fn facts_with_duplicate_first_include() -> Array[
  @native.NativeStubSourceIncludeFact,
] {
  let facts = copy_expected_include_facts()
  let base = expected_native_include_facts()
  facts.push(base[0])
  facts
}

///|
fn copy_expected_include_facts() -> Array[@native.NativeStubSourceIncludeFact] {
  let facts : Array[@native.NativeStubSourceIncludeFact] = []
  for fact in expected_native_include_facts() {
    facts.push(fact)
  }
  facts
}

///|
fn include_fact(
  file : String,
  header : String,
) -> @native.NativeStubSourceIncludeFact {
  { file, header }
}
