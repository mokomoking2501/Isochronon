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

///|
test "preemptive resource records interrupt cancel and trace" {
  let resource = @resource.PreemptiveResource::new(name="rt-cpu", capacity=1)
  let low = @resource.PriorityResourceRequest::make(
    owner_id="low-cycle",
    priority=5,
    deadline=@core.VTime::from_ns(100L),
  )
  let low_lease = resource.request(low, at=@core.VTime::from_ns(0L))
  assert_true(low_lease is Some(_))
  assert_eq(resource.in_use(), 1)

  let high = @resource.PriorityResourceRequest::make(
    owner_id="high-cycle",
    priority=-10,
    deadline=@core.VTime::from_ns(40L),
  )
  let high_lease = resource.request(high, at=@core.VTime::from_ns(10L))
  assert_true(high_lease is Some(_))
  assert_eq(resource.in_use(), 1)

  let report = resource.report(scenario="unit.preempt", seed=744)
  assert_eq(report.preemption_count, 1)
  assert_eq(report.interrupt_count, 1)
  assert_eq(report.cancel_count, 1)
  let text = report.to_text()
  assert_true(text.contains("label=resource.rt-cpu.interrupt.low-cycle"))
  assert_true(text.contains("label=resource.rt-cpu.cancel.low-cycle"))
  assert_true(text.contains("label=resource.rt-cpu.preempt.high-cycle"))
}

///|
test "preemptive resource fixture reports deadline and exhaustion" {
  let report = @resource.preemptive_resource_contention_fixture(seed=744)
  assert_true(report.passes())
  assert_eq(report.deadline_overrun_count, 1)
  assert_eq(report.resource_exhaustion_count, 1)
  assert_eq(report.max_queue_length, 1)
  assert_false(report.real_os_scheduler)
  let text = report.to_text()
  assert_true(text.contains("schema=lockwire.preemptive-resource-report.v1"))
  assert_true(text.contains("deadline_overrun_count=1"))
  assert_true(text.contains("resource_exhaustion_count=1"))
}

///|
test "preemptive resource fixture digest is stable for same seed" {
  let first = @resource.preemptive_resource_contention_fixture(seed=744)
  let second = @resource.preemptive_resource_contention_fixture(seed=744)
  assert_eq(first.digest.state_digest, second.digest.state_digest)
  assert_eq(first.digest.event_count, second.digest.event_count)
  assert_eq(first.to_text(), second.to_text())
}

///|
test "priority resource queues without preempting active lease" {
  let resource = @resource.PriorityResource::new(
    name="priority-cpu",
    capacity=1,
  )
  ignore(
    resource.request(
      @resource.PriorityResourceRequest::make(owner_id="low-cycle", priority=5),
      at=@core.VTime::from_ns(0L),
    ),
  )
  let high = resource.request(
    @resource.PriorityResourceRequest::make(owner_id="high-cycle", priority=-10),
    at=@core.VTime::from_ns(5L),
  )
  assert_true(high is None)
  let queued = resource.report(scenario="unit.priority", seed=745)
  assert_eq(queued.queue_count, 1)
  assert_eq(queued.preemption_count, 0)
  assert_eq(queued.interrupt_count, 0)
}

///|
test "preemptive resource avoids partial victim cancellation" {
  let resource = @resource.PreemptiveResource::new(
    name="dma-window",
    capacity=4,
  )
  ignore(
    resource.request(
      @resource.PriorityResourceRequest::make(
        owner_id="low-a",
        priority=5,
        amount=1,
      ),
      at=@core.VTime::from_ns(0L),
    ),
  )
  ignore(
    resource.request(
      @resource.PriorityResourceRequest::make(
        owner_id="low-b",
        priority=6,
        amount=1,
      ),
      at=@core.VTime::from_ns(1L),
    ),
  )
  let high = resource.request(
    @resource.PriorityResourceRequest::make(
      owner_id="high-wide",
      priority=-10,
      amount=4,
    ),
    at=@core.VTime::from_ns(2L),
  )
  assert_true(high is None)
  assert_eq(resource.in_use(), 2)
  let report = resource.report(scenario="unit.partial-preempt", seed=746)
  assert_eq(report.queue_count, 1)
  assert_eq(report.preemption_count, 0)
  assert_eq(report.cancel_count, 0)
}
