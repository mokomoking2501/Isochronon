///|
test "resource request waits then release grants in fifo order" {
  let env = @scenario.SimEnv::new(seed=41)
  let cpu = @resource.Resource::new(name="rt-cpu", capacity=1)
  let first = cpu.request(env, amount=1)
  let first_lease = env.run_until_event(first)
  assert_eq(first_lease.resource_name, "rt-cpu")
  assert_eq(cpu.in_use(), 1)

  let second = cpu.request(env, amount=1)
  assert_true(second.is_pending())
  assert_eq(cpu.queue_length(), 1)
  assert_eq(cpu.max_queue_length(), 1)

  cpu.release(env, first_lease)
  let second_lease = env.run_until_event(second)
  assert_eq(second_lease.amount, 1)
  assert_eq(cpu.queue_length(), 0)
  assert_eq(cpu.in_use(), 1)
}

///|
test "resource preemption count and trace snapshot are observable" {
  let env = @scenario.SimEnv::new(seed=43)
  let resource = @resource.Resource::new(name="rx-pool", capacity=2)
  let lease = env.run_until_event(resource.request(env, amount=2))
  assert_eq(resource.available(), 0)
  resource.preempt(env, amount=1)
  assert_eq(resource.preemption_count(), 1)
  assert_eq(resource.in_use(), 1)
  resource.release(env, lease)
  assert_eq(resource.in_use(), 0)

  let snapshot = resource.snapshot()
  assert_eq(snapshot.name, "rx-pool")
  assert_eq(snapshot.preemption_count, 1)
  let trace_event = snapshot.to_trace_event(
    event_id=7,
    vtime=env.now(),
    clock_domain="sim",
    node_id="node-a",
    medium_id="resource",
    seed=43,
    rng_step=1,
    backend=@core.SimNative,
  )
  assert_true(trace_event.direction is @trace.Resource)
  assert_eq(trace_event.label, "rx-pool")
}

///|
test "container enforces capacity and level" {
  let pool = @resource.Container::new(name="rx-frame-pool", capacity=3, init=2)
  assert_eq(pool.level(), 2)
  assert_true(pool.get(amount=2))
  assert_eq(pool.level(), 0)
  assert_false(pool.get())
  pool.put(amount=5)
  assert_eq(pool.level(), 3)
  assert_eq(pool.capacity(), 3)
}

///|
test "store is bounded fifo" {
  let store : @resource.Store[Int] = @resource.Store::new(
    name="txq",
    capacity=2,
  )
  assert_true(store.put(10))
  assert_true(store.put(20))
  assert_false(store.put(30))
  assert_eq(store.len(), 2)
  guard store.get() is Some(first) else { abort("expected first store item") }
  assert_eq(first, 10)
  guard store.get() is Some(second) else { abort("expected second store item") }
  assert_eq(second, 20)
  assert_true(store.get() is None)
}
