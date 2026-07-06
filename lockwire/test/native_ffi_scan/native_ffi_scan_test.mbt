///|
test "native ffi shim policy accepts expected facts" {
  let facts = expected_native_ffi_shim_facts()
  let report = native_ffi_shim_policy_report(facts)
  assert_eq(
    native_ffi_shim_policy_schema(),
    "lockwire.native-ffi-shim-policy.v1",
  )
  assert_true(report.passes())
  assert_eq(report.expected_fact_count, 106)
  assert_eq(report.actual_fact_count, report.expected_fact_count)
  assert_eq(report.native_fact_count, 53)
  assert_eq(report.fallback_fact_count, 53)
  assert_eq(report.missing_fact_count, 0)
  assert_eq(report.extra_fact_count, 0)
  assert_eq(report.duplicate_fact_count, 0)
  assert_eq(report.fallback_native_binding_violation_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_wrapper_extraction)
  assert_true(!report.replaces_extern_target_extraction)
  assert_true(!report.live_io_evidence)
}

///|
test "native ffi shim policy rejects missing wrapper fact" {
  let report = native_ffi_shim_policy_report(facts_without_first_ffi_fact())
  assert_true(!report.passes())
  assert_eq(report.missing_fact_count, 1)
  assert_eq(report.extra_fact_count, 0)
}

///|
test "native ffi shim policy rejects wrong native extern target" {
  let report = native_ffi_shim_policy_report(
    facts_with_wrong_first_native_target(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_fact_count, 1)
  assert_eq(report.extra_fact_count, 1)
}

///|
test "native ffi shim policy rejects fallback native binding" {
  let report = native_ffi_shim_policy_report(
    facts_with_fallback_native_binding(),
  )
  assert_true(!report.passes())
  assert_eq(report.fallback_native_binding_violation_count, 1)
  assert_eq(report.missing_fact_count, 1)
  assert_eq(report.extra_fact_count, 1)
}

///|
test "native ffi shim policy rejects extra wrapper fact" {
  let report = native_ffi_shim_policy_report(facts_with_extra_ffi_fact())
  assert_true(!report.passes())
  assert_eq(report.extra_fact_count, 1)
}

///|
test "native ffi shim policy rejects duplicate wrapper fact" {
  let report = native_ffi_shim_policy_report(facts_with_duplicate_first_fact())
  assert_true(!report.passes())
  assert_eq(report.duplicate_fact_count, 1)
}

///|
fn facts_without_first_ffi_fact() -> Array[@native.NativeStubFfiShimFact] {
  let base = expected_native_ffi_shim_facts()
  let facts : Array[@native.NativeStubFfiShimFact] = []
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
fn facts_with_wrong_first_native_target() -> Array[
  @native.NativeStubFfiShimFact,
] {
  let base = expected_native_ffi_shim_facts()
  let facts : Array[@native.NativeStubFfiShimFact] = []
  let mut changed = false
  for fact in base {
    if changed || !fact.file.contains("_native.mbt") {
      facts.push(fact)
    } else {
      facts.push(
        ffi_shim_fact(
          fact.file,
          fact.wrapper,
          "lockwire_native_unexpected_target",
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_with_fallback_native_binding() -> Array[@native.NativeStubFfiShimFact] {
  let base = expected_native_ffi_shim_facts()
  let facts : Array[@native.NativeStubFfiShimFact] = []
  let mut changed = false
  for fact in base {
    if changed || !fact.file.contains("_fallback.mbt") {
      facts.push(fact)
    } else {
      facts.push(
        ffi_shim_fact(
          fact.file,
          fact.wrapper,
          "lockwire_native_unexpected_binding",
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_with_extra_ffi_fact() -> Array[@native.NativeStubFfiShimFact] {
  let facts = copy_expected_ffi_shim_facts()
  facts.push(
    ffi_shim_fact(
      "ffi_unlisted_native.mbt", "ffi_unlisted", "lockwire_native_unlisted",
    ),
  )
  facts
}

///|
fn facts_with_duplicate_first_fact() -> Array[@native.NativeStubFfiShimFact] {
  let facts = copy_expected_ffi_shim_facts()
  let base = expected_native_ffi_shim_facts()
  facts.push(base[0])
  facts
}

///|
fn copy_expected_ffi_shim_facts() -> Array[@native.NativeStubFfiShimFact] {
  let facts : Array[@native.NativeStubFfiShimFact] = []
  for fact in expected_native_ffi_shim_facts() {
    facts.push(fact)
  }
  facts
}

///|
fn ffi_shim_fact(
  file : String,
  wrapper : String,
  extern_target : String,
) -> @native.NativeStubFfiShimFact {
  { file, wrapper, extern_target }
}
