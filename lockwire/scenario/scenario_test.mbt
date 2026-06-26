///|
test "timeout supports peek step and checkpoint" {
  let env = @scenario.SimEnv::new(seed=7)
  let ev = @scenario.timeout(env, @core.Duration::from_ns(5L))
  assert_true(env.peek() is Some(@core.VTime::VTime(5L)))
  let before = env.checkpoint()
  assert_true(before.event_count > 0)
  match env.step() {
    @scenario.StepProcessed(event_id~, time~) => {
      assert_eq(event_id, ev.id())
      assert_eq(time.ns(), 5L)
    }
    @scenario.Idle => abort("expected timeout step")
  }
  assert_true(ev.state() is @scenario.Processed)
  assert_eq(env.now().ns(), 5L)
  let after = env.checkpoint()
  assert_true(before != after)
}

///|
test "run until event handles process and timeout race" {
  let env = @scenario.SimEnv::new(seed=11)
  let value_process = @scenario.spawn(env, name="value", fn(_env) { 42 })
  assert_eq(env.run_until_event(value_process.event()), 42)
  let slow = @scenario.timeout(env, @core.Duration::from_ns(10L))
  let process = @scenario.spawn(env, name="produce", fn(_env) { () })
  let race = @scenario.any_of(env, [slow, process.event()])
  let result = env.run_until_event(race)
  assert_eq(result.winner_id, process.event().id())
  assert_eq(result.winner_index, 1)
  assert_eq(result.pending_ids.length(), 1)
  assert_eq(result.pending_ids[0], slow.id())
  assert_true(slow.is_pending())
}

///|
test "all of preserves input order" {
  let env = @scenario.SimEnv::new(seed=13)
  let first = @scenario.timeout(env, @core.Duration::from_ns(3L))
  let second : @scenario.Event[Int] = @scenario.event(env)
  let third = @scenario.spawn(env, name="third", fn(_env) { 3 }).event()
  let all = @scenario.all_of(env, [second, third])
  @scenario.succeed(second, 2)
  ignore(env.run_until_event(first))
  let values = env.run_until_event(all)
  assert_eq(values.length(), 2)
  assert_eq(values[0], 2)
  assert_eq(values[1], 3)
  assert_eq(env.now().ns(), 3L)
}

///|
test "cancelled event is not completed by scheduled timeout" {
  let env = @scenario.SimEnv::new(seed=17)
  let ev = @scenario.timeout(env, @core.Duration::from_ns(1L))
  @scenario.cancel(ev, @scenario.UserCancelled("manual"))
  env.run()
  assert_true(ev.state() is @scenario.Cancelled(_))
  assert_true(ev.value() is None)
}
