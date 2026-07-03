///|
test "native fallback lockdown policy accepts expected facts" {
  let facts = expected_native_fallback_lockdown_facts()
  let report = native_fallback_lockdown_policy_report(facts)
  assert_eq(
    native_fallback_lockdown_policy_schema(),
    "lockwire.native-fallback-lockdown-policy.v1",
  )
  assert_true(report.passes())
  assert_eq(report.rule_count, native_fallback_lockdown_rules().length())
  assert_eq(report.rule_count, 3)
  assert_eq(report.actual_file_count, report.rule_count)
  assert_eq(report.required_include_count, 3)
  assert_eq(report.required_token_count, 10)
  assert_eq(report.forbidden_token_count, 61)
  assert_eq(report.ffi_export_count_mismatch_count, 0)
  assert_eq(report.set_error_call_count_mismatch_count, 0)
  assert_eq(report.helper_call_count_mismatch_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_token_extraction)
  assert_true(!report.live_io_evidence)
}

///|
test "native fallback lockdown policy rejects include drift" {
  let report = native_fallback_lockdown_policy_report(
    facts_with_wrong_first_include(),
  )
  assert_true(!report.passes())
  assert_eq(report.include_exact_set_mismatch_count, 1)
}

///|
test "native fallback lockdown policy rejects missing required token" {
  let report = native_fallback_lockdown_policy_report(
    facts_missing_first_required_token(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_required_token_count, 1)
}

///|
test "native fallback lockdown policy rejects present forbidden token" {
  let report = native_fallback_lockdown_policy_report(
    facts_with_present_forbidden_token(),
  )
  assert_true(!report.passes())
  assert_eq(report.present_forbidden_token_count, 1)
}

///|
test "native fallback lockdown policy rejects count drift" {
  let report = native_fallback_lockdown_policy_report(facts_with_count_drift())
  assert_true(!report.passes())
  assert_eq(report.ffi_export_count_mismatch_count, 1)
  assert_eq(report.set_error_call_count_mismatch_count, 1)
  assert_eq(report.helper_call_count_mismatch_count, 1)
}

///|
test "native fallback lockdown policy rejects extra file" {
  let report = native_fallback_lockdown_policy_report(
    facts_with_extra_fallback_file(),
  )
  assert_true(!report.passes())
  assert_eq(report.extra_file_count, 1)
}

///|
test "native fallback lockdown policy rejects duplicate file fact" {
  let report = native_fallback_lockdown_policy_report(
    facts_with_duplicate_first_file(),
  )
  assert_true(!report.passes())
  assert_eq(report.duplicate_file_fact_count, 1)
}

///|
fn facts_with_wrong_first_include() -> Array[
  @native.NativeStubFallbackLockdownFact,
] {
  let base = expected_native_fallback_lockdown_facts()
  let facts : Array[@native.NativeStubFallbackLockdownFact] = []
  let mut changed = false
  for fact in base {
    if changed {
      facts.push(fact)
    } else {
      facts.push(
        lockdown_fact(
          fact.file,
          ["stub_unexpected.h"],
          fact.present_tokens,
          fact.present_forbidden_tokens,
          fact.ffi_export_count,
          fact.set_error_call_count,
          fact.helper_call_count,
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_missing_first_required_token() -> Array[
  @native.NativeStubFallbackLockdownFact,
] {
  let base = expected_native_fallback_lockdown_facts()
  let facts : Array[@native.NativeStubFallbackLockdownFact] = []
  let mut changed = false
  for fact in base {
    if changed {
      facts.push(fact)
    } else {
      facts.push(
        lockdown_fact(
          fact.file,
          fact.includes,
          drop_first_string(fact.present_tokens),
          fact.present_forbidden_tokens,
          fact.ffi_export_count,
          fact.set_error_call_count,
          fact.helper_call_count,
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_with_present_forbidden_token() -> Array[
  @native.NativeStubFallbackLockdownFact,
] {
  let base = expected_native_fallback_lockdown_facts()
  let rules = native_fallback_lockdown_rules()
  let facts : Array[@native.NativeStubFallbackLockdownFact] = []
  let mut changed = false
  for fact in base {
    if changed {
      facts.push(fact)
    } else {
      facts.push(
        lockdown_fact(
          fact.file,
          fact.includes,
          fact.present_tokens,
          [rules[0].forbidden_tokens[0]],
          fact.ffi_export_count,
          fact.set_error_call_count,
          fact.helper_call_count,
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_with_count_drift() -> Array[@native.NativeStubFallbackLockdownFact] {
  let base = expected_native_fallback_lockdown_facts()
  let facts : Array[@native.NativeStubFallbackLockdownFact] = []
  let mut changed = false
  for fact in base {
    if changed {
      facts.push(fact)
    } else {
      facts.push(
        lockdown_fact(
          fact.file,
          fact.includes,
          fact.present_tokens,
          fact.present_forbidden_tokens,
          fact.ffi_export_count + 1,
          fact.set_error_call_count + 1,
          fact.helper_call_count + 1,
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_with_extra_fallback_file() -> Array[
  @native.NativeStubFallbackLockdownFact,
] {
  let facts = copy_expected_fallback_lockdown_facts()
  facts.push(
    lockdown_fact(
      "stub_unlisted_unsupported.c",
      ["stub_common.h"],
      ["MOONBIT_FFI_EXPORT"],
      [],
      1,
      1,
      1,
    ),
  )
  facts
}

///|
fn facts_with_duplicate_first_file() -> Array[
  @native.NativeStubFallbackLockdownFact,
] {
  let facts = copy_expected_fallback_lockdown_facts()
  let base = expected_native_fallback_lockdown_facts()
  facts.push(base[0])
  facts
}

///|
fn copy_expected_fallback_lockdown_facts() -> Array[
  @native.NativeStubFallbackLockdownFact,
] {
  let facts : Array[@native.NativeStubFallbackLockdownFact] = []
  for fact in expected_native_fallback_lockdown_facts() {
    facts.push(fact)
  }
  facts
}

///|
fn drop_first_string(items : Array[String]) -> Array[String] {
  let result : Array[String] = []
  let mut skipped = false
  for item in items {
    if skipped {
      result.push(item)
    } else {
      skipped = true
    }
  }
  result
}

///|
fn lockdown_fact(
  file : String,
  includes : Array[String],
  present_tokens : Array[String],
  present_forbidden_tokens : Array[String],
  ffi_export_count : Int,
  set_error_call_count : Int,
  helper_call_count : Int,
) -> @native.NativeStubFallbackLockdownFact {
  {
    file,
    includes,
    present_tokens,
    present_forbidden_tokens,
    ffi_export_count,
    set_error_call_count,
    helper_call_count,
  }
}
