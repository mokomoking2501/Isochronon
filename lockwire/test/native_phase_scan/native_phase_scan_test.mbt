///|
test "native source phase policy accepts expected Npcap facts" {
  let facts = expected_native_source_phase_facts()
  let report = native_source_phase_policy_report(facts)
  assert_eq(
    native_source_phase_policy_schema(),
    "lockwire.native-source-phase-policy.v1",
  )
  assert_true(report.passes())
  assert_eq(report.rule_count, native_source_phase_rules().length())
  assert_eq(report.rule_count, 3)
  assert_eq(report.actual_fact_count, 45)
  assert_eq(report.actual_phase_count, 3)
  assert_eq(report.expected_symbol_count, 45)
  assert_eq(report.phase1_symbol_count, 25)
  assert_eq(report.phase2_symbol_count, 10)
  assert_eq(report.phase3_symbol_count, 10)
  assert_eq(report.missing_symbol_count, 0)
  assert_eq(report.extra_symbol_count, 0)
  assert_eq(report.unknown_file_count, 0)
  assert_eq(report.duplicate_symbol_fact_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_function_extraction)
  assert_true(!report.live_io_evidence)
}

///|
test "native source phase policy rejects missing phase symbol" {
  let report = native_source_phase_policy_report(
    facts_without_first_phase_fact(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_symbol_count, 1)
  assert_eq(report.extra_symbol_count, 0)
}

///|
test "native source phase policy rejects extra phase symbol" {
  let report = native_source_phase_policy_report(
    facts_with_extra_phase_symbol(),
  )
  assert_true(!report.passes())
  assert_eq(report.extra_symbol_count, 1)
}

///|
test "native source phase policy rejects unknown phase file" {
  let report = native_source_phase_policy_report(
    facts_with_unknown_phase_file(),
  )
  assert_true(!report.passes())
  assert_eq(report.unknown_file_count, 1)
}

///|
test "native source phase policy rejects duplicate source fact" {
  let report = native_source_phase_policy_report(
    facts_with_duplicate_first_phase_fact(),
  )
  assert_true(!report.passes())
  assert_eq(report.duplicate_symbol_fact_count, 1)
}

///|
test "native source phase policy rejects phase drift" {
  let report = native_source_phase_policy_report(
    facts_with_phase2_symbol_in_phase1(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_symbol_count, 1)
  assert_eq(report.extra_symbol_count, 1)
}

///|
fn facts_without_first_phase_fact() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let base = expected_native_source_phase_facts()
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
fn facts_with_extra_phase_symbol() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let facts = copy_expected_source_phase_facts()
  facts.push(
    source_phase_fact(
      "stub_npcap_windows_loader.c", "lockwire_native_npcap_unexpected",
    ),
  )
  facts
}

///|
fn facts_with_unknown_phase_file() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let facts = copy_expected_source_phase_facts()
  facts.push(
    source_phase_fact(
      "stub_npcap_windows_unlisted.c", "lockwire_native_npcap_probe_implemented",
    ),
  )
  facts
}

///|
fn facts_with_duplicate_first_phase_fact() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let facts = copy_expected_source_phase_facts()
  let base = expected_native_source_phase_facts()
  facts.push(base[0])
  facts
}

///|
fn facts_with_phase2_symbol_in_phase1() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let base = expected_native_source_phase_facts()
  let facts : Array[@native.NativeStubSourceFunctionFact] = []
  let mut changed = false
  for fact in base {
    if changed || fact.symbol != "lockwire_native_npcap_list_interfaces_text" {
      facts.push(fact)
    } else {
      facts.push(source_phase_fact("stub_npcap_windows_loader.c", fact.symbol))
      changed = true
    }
  }
  facts
}

///|
fn copy_expected_source_phase_facts() -> Array[
  @native.NativeStubSourceFunctionFact,
] {
  let facts : Array[@native.NativeStubSourceFunctionFact] = []
  for fact in expected_native_source_phase_facts() {
    facts.push(fact)
  }
  facts
}

///|
fn source_phase_fact(
  file : String,
  symbol : String,
) -> @native.NativeStubSourceFunctionFact {
  { file, symbol }
}
