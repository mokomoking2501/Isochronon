///|
test "larger retry timeout cannot renew or expand a frozen deadline" {
  let nic = LinkSessionNic::sim_one_slave()
  let first = nic.freeze_deadline(100L)
  nic.clock.advance(@core.Duration::from_ns(10L)) |> ignore
  let second = nic.freeze_deadline(1_000L)
  assert_eq(first.ns(), second.ns())
  assert_eq(nic.deadline_conversion_count, 1)
  assert_eq(nic.requested_relative_timeout_ns, 100L)
  assert_true(!nic.deadline_renewed)
  assert_true(!nic.budget_expanded)
}
