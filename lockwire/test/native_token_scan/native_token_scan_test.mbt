///|
test "native source token policy accepts expected token facts" {
  let facts = expected_native_source_token_facts()
  let report = native_source_token_policy_report(facts)
  assert_eq(
    native_source_token_policy_schema(),
    "lockwire.native-source-token-policy.v1",
  )
  assert_true(report.passes())
  assert_eq(report.rule_count, native_source_token_rules().length())
  assert_eq(report.rule_count, 18)
  assert_eq(report.actual_file_count, report.rule_count)
  assert_eq(report.required_token_count, 60)
  assert_eq(report.forbidden_token_count, 20)
  assert_eq(report.missing_file_count, 0)
  assert_eq(report.extra_file_count, 0)
  assert_eq(report.missing_required_token_count, 0)
  assert_eq(report.present_forbidden_token_count, 0)
  assert_eq(report.unexpected_token_fact_count, 0)
  assert_eq(report.duplicate_token_fact_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_token_extraction)
  assert_true(!report.live_io_evidence)
}

///|
test "native source token policy rejects missing required token" {
  let report = native_source_token_policy_report(
    facts_with_first_required_token_absent(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_required_token_count, 1)
  assert_eq(report.present_forbidden_token_count, 0)
}

///|
test "native source token policy rejects present forbidden token" {
  let report = native_source_token_policy_report(
    facts_with_first_forbidden_token_present(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_required_token_count, 0)
  assert_eq(report.present_forbidden_token_count, 1)
}

///|
test "native source token policy rejects extra file facts" {
  let report = native_source_token_policy_report(facts_with_extra_token_file())
  assert_true(!report.passes())
  assert_eq(report.extra_file_count, 1)
}

///|
test "native source token policy rejects unexpected token facts" {
  let report = native_source_token_policy_report(facts_with_unexpected_token())
  assert_true(!report.passes())
  assert_eq(report.unexpected_token_fact_count, 1)
}

///|
test "native source token policy rejects duplicate token facts" {
  let report = native_source_token_policy_report(
    facts_with_duplicate_first_token(),
  )
  assert_true(!report.passes())
  assert_eq(report.duplicate_token_fact_count, 1)
}

///|
fn facts_with_first_required_token_absent() -> Array[
  @native.NativeStubSourceTokenFact,
] {
  let base = expected_native_source_token_facts()
  let facts : Array[@native.NativeStubSourceTokenFact] = []
  let mut changed = false
  for fact in base {
    if changed || !fact.present {
      facts.push(fact)
    } else {
      facts.push(source_token_fact(fact.file, fact.token, false))
      changed = true
    }
  }
  facts
}

///|
fn facts_with_first_forbidden_token_present() -> Array[
  @native.NativeStubSourceTokenFact,
] {
  let base = expected_native_source_token_facts()
  let facts : Array[@native.NativeStubSourceTokenFact] = []
  let mut changed = false
  for fact in base {
    if changed || fact.present {
      facts.push(fact)
    } else {
      facts.push(source_token_fact(fact.file, fact.token, true))
      changed = true
    }
  }
  facts
}

///|
fn facts_with_extra_token_file() -> Array[@native.NativeStubSourceTokenFact] {
  let facts = copy_expected_source_token_facts()
  facts.push(source_token_fact("stub_unlisted.h", "#define UNLISTED 1", true))
  facts
}

///|
fn facts_with_unexpected_token() -> Array[@native.NativeStubSourceTokenFact] {
  let facts = copy_expected_source_token_facts()
  facts.push(source_token_fact("stub_common.h", "#define UNEXPECTED 1", true))
  facts
}

///|
fn facts_with_duplicate_first_token() -> Array[
  @native.NativeStubSourceTokenFact,
] {
  let facts = copy_expected_source_token_facts()
  let base = expected_native_source_token_facts()
  facts.push(source_token_fact(base[0].file, base[0].token, !base[0].present))
  facts
}

///|
fn copy_expected_source_token_facts() -> Array[
  @native.NativeStubSourceTokenFact,
] {
  let facts : Array[@native.NativeStubSourceTokenFact] = []
  for fact in expected_native_source_token_facts() {
    facts.push(fact)
  }
  facts
}

///|
fn source_token_fact(
  file : String,
  token : String,
  present : Bool,
) -> @native.NativeStubSourceTokenFact {
  { file, token, present }
}
