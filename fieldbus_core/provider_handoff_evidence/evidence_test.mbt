///|
test "provider handoff evidence report moves ps1 policy into mbt tests" {
  let report = provider_handoff_evidence_report()
  assert_true(report.passes())
  assert_eq(report.schema, provider_handoff_evidence_schema())
  assert_eq(report.provider_count, 2)
  assert_eq(report.handoff_count, 42)
  assert_eq(report.evidence_slot_count, report.handoff_count)
  assert_eq(report.live_default_open_allowed_count, 0)
  assert_eq(report.lockwire_dependency_count, 0)
  assert_eq(report.provider_boundary_failure_count, 0)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "provider handoff evidence canonical lines cover both providers" {
  let lines = provider_handoff_evidence_lines()
  assert_eq(lines.length(), 44)
  assert_true(lines[0].contains("provider=moonecat"))
  assert_true(lines.any(fn(line) { line.contains("command=list-if") }))
  assert_true(lines.any(fn(line) { line.contains("provider=profinet") }))
  assert_true(lines.any(fn(line) { line.contains("command=rpc-b4") }))
  assert_true(
    lines.all(fn(line) {
      !line.contains("live_evidence_present=true") &&
      !line.contains("lockwire_dependency_count=1") &&
      !line.contains("entry=MoonECAT/") &&
      !line.contains("entry=profinet_master/")
    }),
  )
}

///|
test "provider handoff evidence digest is deterministic" {
  let lines = provider_handoff_evidence_lines()
  let digest = stable_lines_digest(lines)
  assert_eq(digest, stable_lines_digest(provider_handoff_evidence_lines()))
  assert_eq(digest, provider_handoff_evidence_report().policy_digest)
  assert_true(digest > 0)
}

///|
test "multitarget bottom layer evidence policy covers windows linux and threadx" {
  let report = multitarget_bottom_layer_evidence_report(seed=757)
  assert_true(report.passes())
  assert_eq(report.target_count, 3)
  assert_eq(report.windows_target_count, 1)
  assert_eq(report.linux_target_count, 1)
  assert_eq(report.stm32_threadx_target_count, 1)
  assert_eq(report.host_no_live_plan_ready_count, 2)
  assert_eq(report.embedded_blocked_target_count, 1)
  assert_eq(report.threadx_requirement_count, 10)
  assert_eq(report.threadx_blocked_requirement_count, 10)
  assert_eq(report.expected_shell_command_log_count, 8)
  assert_true(!report.replaces_shell_execution)
  assert_true(!report.replaces_file_sha256)
  assert_true(!report.live_io_evidence)
}

///|
test "multitarget bottom layer evidence lines keep live claims blocked" {
  let lines = multitarget_bottom_layer_evidence_lines(seed=757)
  assert_eq(lines.length(), 4)
  assert_true(lines.any(fn(line) { line.contains("target=windows-npcap") }))
  assert_true(lines.any(fn(line) { line.contains("target=linux-raw") }))
  assert_true(lines.any(fn(line) { line.contains("target=stm32-threadx") }))
  assert_true(lines.any(fn(line) { line.contains("threadx requirements=10") }))
  assert_true(
    lines.all(fn(line) { !line.contains("live_evidence_present=true") }),
  )
  assert_true(
    lines.any(fn(line) {
      line.contains("target=stm32-threadx") &&
      line.contains("no_live_plan_ready=false")
    }),
  )
}

///|
test "multitarget bottom layer evidence digest is deterministic" {
  let first = multitarget_bottom_layer_evidence_report(seed=757)
  let second = multitarget_bottom_layer_evidence_report(seed=757)
  assert_eq(first.policy_digest, second.policy_digest)
  assert_eq(
    first.policy_digest,
    stable_lines_digest(multitarget_bottom_layer_evidence_lines(seed=757)),
  )
}
