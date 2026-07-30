///|
test "backend modes are terminal pre-run selections" {
  assert_eq(@core.SimulationMode.label(), "simulation")
  assert_eq(@core.ReplayMode.label(), "replay")
  assert_eq(@core.NativeMode.label(), "native")
}

///|
test "simulation fingerprint separates choices from events" {
  let initial = @core.SimulationFingerprint::initial(42)
  let chosen = initial.choose(7L)
  let mixed = chosen.mix(9L)
  assert_eq(initial.choice_count, 0)
  assert_eq(initial.event_count, 0)
  assert_eq(chosen.choice_count, 1)
  assert_eq(chosen.event_count, 0)
  assert_eq(mixed.choice_count, 1)
  assert_eq(mixed.event_count, 1)
  assert_true(mixed.state != initial.state)
}

///|
test "duration and channel identity remain small value types" {
  assert_eq(@core.Duration::from_ns(5L).ns(), 5L)
  assert_eq(@core.ChannelId(3).value(), 3)
}
