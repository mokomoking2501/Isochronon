///|
test "provider harness command lines include both providers by default" {
  let lines = provider_handoff_lines("all")
  assert_true(lines.any(fn(line) { line.contains("provider=moonecat") }))
  assert_true(lines.any(fn(line) { line.contains("provider=profinet") }))
  assert_true(lines.any(fn(line) { line.contains("command=list-if") }))
  assert_true(lines.any(fn(line) { line.contains("command=rpc-b4") }))
}

///|
test "provider harness command lines keep no-live boundary visible" {
  let moonecat = provider_handoff_lines("moonecat")
  assert_true(moonecat[0].contains("live_default_open_allowed_count=0"))
  assert_true(moonecat[0].contains("lockwire_dependency_count=0"))
  assert_true(moonecat[0].contains("live_evidence_present=false"))
  assert_true(
    moonecat.all(fn(line) { !line.contains("live_evidence_present=true") }),
  )
}

///|
test "unknown provider is rejected without fallback execution" {
  let lines = provider_handoff_lines("ethernet-ip")
  assert_eq(lines.length(), 1)
  assert_true(lines[0].contains("unknown-provider=ethernet-ip"))
}
