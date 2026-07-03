///|
test "native platform gate policy accepts expected source facts" {
  let facts = expected_native_platform_gate_facts()
  let report = native_platform_gate_policy_report(facts)
  assert_eq(
    native_platform_gate_policy_schema(),
    "lockwire.native-platform-gate-policy.v1",
  )
  assert_true(report.passes())
  assert_eq(report.rule_count, native_platform_gate_rules().length())
  assert_eq(report.rule_count, 26)
  assert_eq(report.actual_file_count, report.rule_count)
  assert_eq(report.required_gate_count, 26)
  assert_eq(report.forbidden_gate_count, 26)
  assert_eq(report.required_export_count, 22)
  assert_eq(report.missing_file_count, 0)
  assert_eq(report.extra_file_count, 0)
  assert_eq(report.missing_required_gate_count, 0)
  assert_eq(report.present_forbidden_gate_count, 0)
  assert_eq(report.unclosed_gate_count, 0)
  assert_eq(report.missing_required_export_count, 0)
  assert_eq(report.export_before_gate_count, 0)
  assert_eq(report.duplicate_gate_fact_count, 0)
  assert_true(!report.replaces_file_reading)
  assert_true(!report.replaces_gate_extraction)
  assert_true(!report.live_io_evidence)
}

///|
test "native platform gate policy rejects missing required gate" {
  let report = native_platform_gate_policy_report(
    facts_with_first_required_gate_missing(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_required_gate_count, 1)
  assert_eq(report.present_forbidden_gate_count, 0)
}

///|
test "native platform gate policy rejects forbidden gate" {
  let report = native_platform_gate_policy_report(
    facts_with_first_forbidden_gate(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_required_gate_count, 0)
  assert_eq(report.present_forbidden_gate_count, 1)
}

///|
test "native platform gate policy rejects unclosed gate" {
  let report = native_platform_gate_policy_report(
    facts_with_first_unclosed_gate(),
  )
  assert_true(!report.passes())
  assert_eq(report.unclosed_gate_count, 1)
}

///|
test "native platform gate policy rejects missing required export" {
  let report = native_platform_gate_policy_report(
    facts_with_first_required_export_missing(),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_required_export_count, 1)
}

///|
test "native platform gate policy rejects export before gate" {
  let report = native_platform_gate_policy_report(
    facts_with_first_export_before_gate(),
  )
  assert_true(!report.passes())
  assert_eq(report.export_before_gate_count, 1)
}

///|
test "native platform gate policy rejects extra file facts" {
  let report = native_platform_gate_policy_report(
    facts_with_extra_platform_file(),
  )
  assert_true(!report.passes())
  assert_eq(report.extra_file_count, 1)
}

///|
test "native platform gate policy rejects duplicate file facts" {
  let report = native_platform_gate_policy_report(
    facts_with_duplicate_first_platform_file(),
  )
  assert_true(!report.passes())
  assert_eq(report.duplicate_gate_fact_count, 1)
}

///|
fn facts_with_first_required_gate_missing() -> Array[
  @native.NativeStubSourcePlatformGateFact,
] {
  let base = expected_native_platform_gate_facts()
  let facts : Array[@native.NativeStubSourcePlatformGateFact] = []
  let mut changed = false
  for fact in base {
    if changed {
      facts.push(fact)
    } else {
      facts.push(
        platform_fact(
          fact.file,
          required_gate_present=false,
          forbidden_gate_present=fact.forbidden_gate_present,
          gate_closed=fact.gate_closed,
          export_present=fact.export_present,
          export_before_required_gate=fact.export_before_required_gate,
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_with_first_forbidden_gate() -> Array[
  @native.NativeStubSourcePlatformGateFact,
] {
  let base = expected_native_platform_gate_facts()
  let facts : Array[@native.NativeStubSourcePlatformGateFact] = []
  let mut changed = false
  for fact in base {
    if changed {
      facts.push(fact)
    } else {
      facts.push(
        platform_fact(
          fact.file,
          required_gate_present=fact.required_gate_present,
          forbidden_gate_present=true,
          gate_closed=fact.gate_closed,
          export_present=fact.export_present,
          export_before_required_gate=fact.export_before_required_gate,
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_with_first_unclosed_gate() -> Array[
  @native.NativeStubSourcePlatformGateFact,
] {
  let base = expected_native_platform_gate_facts()
  let facts : Array[@native.NativeStubSourcePlatformGateFact] = []
  let mut changed = false
  for fact in base {
    if changed {
      facts.push(fact)
    } else {
      facts.push(
        platform_fact(
          fact.file,
          required_gate_present=fact.required_gate_present,
          forbidden_gate_present=fact.forbidden_gate_present,
          gate_closed=false,
          export_present=fact.export_present,
          export_before_required_gate=fact.export_before_required_gate,
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_with_first_required_export_missing() -> Array[
  @native.NativeStubSourcePlatformGateFact,
] {
  let base = expected_native_platform_gate_facts()
  let facts : Array[@native.NativeStubSourcePlatformGateFact] = []
  let mut changed = false
  for fact in base {
    if changed {
      facts.push(fact)
    } else {
      facts.push(
        platform_fact(
          fact.file,
          required_gate_present=fact.required_gate_present,
          forbidden_gate_present=fact.forbidden_gate_present,
          gate_closed=fact.gate_closed,
          export_present=false,
          export_before_required_gate=fact.export_before_required_gate,
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_with_first_export_before_gate() -> Array[
  @native.NativeStubSourcePlatformGateFact,
] {
  let base = expected_native_platform_gate_facts()
  let facts : Array[@native.NativeStubSourcePlatformGateFact] = []
  let mut changed = false
  for fact in base {
    if changed {
      facts.push(fact)
    } else {
      facts.push(
        platform_fact(
          fact.file,
          required_gate_present=fact.required_gate_present,
          forbidden_gate_present=fact.forbidden_gate_present,
          gate_closed=fact.gate_closed,
          export_present=fact.export_present,
          export_before_required_gate=true,
        ),
      )
      changed = true
    }
  }
  facts
}

///|
fn facts_with_extra_platform_file() -> Array[
  @native.NativeStubSourcePlatformGateFact,
] {
  let facts = copy_expected_platform_gate_facts()
  facts.push(
    platform_fact(
      "stub_unlisted.c",
      required_gate_present=true,
      forbidden_gate_present=false,
      gate_closed=true,
      export_present=false,
      export_before_required_gate=false,
    ),
  )
  facts
}

///|
fn facts_with_duplicate_first_platform_file() -> Array[
  @native.NativeStubSourcePlatformGateFact,
] {
  let facts = copy_expected_platform_gate_facts()
  let base = expected_native_platform_gate_facts()
  facts.push(base[0])
  facts
}

///|
fn copy_expected_platform_gate_facts() -> Array[
  @native.NativeStubSourcePlatformGateFact,
] {
  let facts : Array[@native.NativeStubSourcePlatformGateFact] = []
  for fact in expected_native_platform_gate_facts() {
    facts.push(fact)
  }
  facts
}

///|
fn platform_fact(
  file : String,
  required_gate_present~ : Bool,
  forbidden_gate_present~ : Bool,
  gate_closed~ : Bool,
  export_present~ : Bool,
  export_before_required_gate~ : Bool,
) -> @native.NativeStubSourcePlatformGateFact {
  {
    file,
    required_gate_present,
    forbidden_gate_present,
    gate_closed,
    export_present,
    export_before_required_gate,
  }
}
