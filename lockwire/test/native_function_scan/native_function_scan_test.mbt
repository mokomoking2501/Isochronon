///|
test "native source function policy accepts expected helper facts" {
  let facts = expected_native_source_function_facts()
  let report = native_source_function_policy_report(facts)
  assert_eq(
    native_source_function_policy_schema(),
    "lockwire.native-source-function-policy.v1",
  )
  assert_true(report.passes())
  assert_eq(report.rule_count, native_source_function_rules().length())
  assert_eq(report.rule_count, 30)
  assert_eq(report.actual_file_count, report.rule_count)
  assert_eq(report.expected_symbol_count, 104)
  assert_eq(report.missing_file_count, 0)
  assert_eq(report.extra_file_count, 0)
  assert_eq(report.missing_symbol_count, 0)
  assert_eq(report.extra_symbol_count, 0)
  assert_eq(report.duplicate_symbol_fact_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_function_extraction)
  assert_true(!report.live_io_evidence)
}

///|
test "native source function policy rejects missing symbol" {
  let report = native_source_function_policy_report(
    facts_without_first_function_symbol(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_symbol_count, 1)
  assert_eq(report.extra_symbol_count, 0)
}

///|
test "native source function policy rejects extra symbol" {
  let report = native_source_function_policy_report(
    facts_with_extra_function_symbol(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_symbol_count, 0)
  assert_eq(report.extra_symbol_count, 1)
}

///|
test "native source function policy rejects extra file" {
  let report = native_source_function_policy_report(
    facts_with_extra_function_file(),
  )
  assert_true(!report.passes())
  assert_eq(report.extra_file_count, 1)
}

///|
test "native source function policy rejects duplicate symbol fact" {
  let report = native_source_function_policy_report(
    facts_with_duplicate_first_function_symbol(),
  )
  assert_true(!report.passes())
  assert_eq(report.duplicate_symbol_fact_count, 1)
}

///|
fn facts_without_first_function_symbol() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let base = expected_native_source_function_facts()
  let facts : Array[@native.NativeStubSourceFunctionFact] = []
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
fn facts_with_extra_function_symbol() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let facts = copy_expected_source_function_facts()
  let base = expected_native_source_function_facts()
  facts.push(source_function_fact(base[0].file, "lockwire_native_unexpected"))
  facts
}

///|
fn facts_with_extra_function_file() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let facts = copy_expected_source_function_facts()
  facts.push(source_function_fact("stub_unlisted_common.c", "unlisted_helper"))
  facts
}

///|
fn facts_with_duplicate_first_function_symbol() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let facts = copy_expected_source_function_facts()
  let base = expected_native_source_function_facts()
  facts.push(base[0])
  facts
}

///|
fn copy_expected_source_function_facts() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let facts : Array[@native.NativeStubSourceFunctionFact] = []
  for fact in expected_native_source_function_facts() {
    facts.push(fact)
  }
  facts
}

///|
fn source_function_fact(
  file : String,
  symbol : String,
) -> @native.NativeStubSourceFunctionFact {
  { file, symbol }
}
