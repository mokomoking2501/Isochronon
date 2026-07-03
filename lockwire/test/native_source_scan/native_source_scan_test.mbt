///|
test "native source symbol policy accepts expected ledger-derived facts" {
  let facts = expected_native_source_symbol_facts()
  let report = native_source_symbol_policy_report(facts)
  let ledger_report = @native.native_stub_capability_ledger_report()
  assert_eq(
    native_source_symbol_policy_schema(),
    "lockwire.native-source-symbol-policy.v1",
  )
  assert_true(report.passes())
  assert_eq(report.expected_owner_count, ledger_report.public_symbol_count)
  assert_eq(report.actual_owner_count, report.expected_owner_count)
  assert_eq(report.missing_owner_count, 0)
  assert_eq(report.extra_owner_count, 0)
  assert_eq(report.duplicate_owner_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_symbol_extraction)
  assert_true(!report.live_io_evidence)
}

///|
test "native source symbol policy rejects missing owner fact" {
  let report = native_source_symbol_policy_report(facts_without_first_owner())
  assert_true(!report.passes())
  assert_eq(report.missing_owner_count, 1)
  assert_eq(report.extra_owner_count, 0)
}

///|
test "native source symbol policy rejects extra owner fact" {
  let report = native_source_symbol_policy_report(facts_with_extra_owner())
  assert_true(!report.passes())
  assert_eq(report.missing_owner_count, 0)
  assert_eq(report.extra_owner_count, 1)
}

///|
test "native source symbol policy rejects wrong owner file" {
  let report = native_source_symbol_policy_report(
    facts_with_wrong_first_owner(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_owner_count, 1)
  assert_eq(report.extra_owner_count, 1)
}

///|
test "native source symbol policy rejects duplicate owner fact" {
  let report = native_source_symbol_policy_report(
    facts_with_duplicate_first_owner(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_owner_count, 0)
  assert_eq(report.extra_owner_count, 0)
  assert_eq(report.duplicate_owner_count, 1)
}

///|
fn facts_without_first_owner() -> Array[@native.NativeStubSourceSymbolFact] {
  let base = expected_native_source_symbol_facts()
  let facts : Array[@native.NativeStubSourceSymbolFact] = []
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
fn facts_with_extra_owner() -> Array[@native.NativeStubSourceSymbolFact] {
  let facts = copy_expected_facts()
  facts.push(
    source_fact(
      "lockwire_native_unexpected_source_symbol", "stub_unexpected_owner.c",
    ),
  )
  facts
}

///|
fn facts_with_wrong_first_owner() -> Array[@native.NativeStubSourceSymbolFact] {
  let base = expected_native_source_symbol_facts()
  let facts : Array[@native.NativeStubSourceSymbolFact] = []
  let mut changed = false
  for fact in base {
    if changed {
      facts.push(fact)
    } else {
      facts.push(source_fact(fact.symbol, "stub_wrong_owner.c"))
      changed = true
    }
  }
  facts
}

///|
fn facts_with_duplicate_first_owner() -> Array[
  @native.NativeStubSourceSymbolFact,
] {
  let facts = copy_expected_facts()
  let base = expected_native_source_symbol_facts()
  facts.push(base[0])
  facts
}

///|
fn copy_expected_facts() -> Array[@native.NativeStubSourceSymbolFact] {
  let facts : Array[@native.NativeStubSourceSymbolFact] = []
  for fact in expected_native_source_symbol_facts() {
    facts.push(fact)
  }
  facts
}

///|
fn source_fact(
  symbol : String,
  file : String,
) -> @native.NativeStubSourceSymbolFact {
  { symbol, file }
}
