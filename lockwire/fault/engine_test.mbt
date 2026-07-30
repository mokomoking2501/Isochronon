///|
test "FaultPlan compiles once and FaultEngine owns run state" {
  let plan = @fault.FaultPlan::new(seed=17)
  plan.add_rule(@fault.FaultRule::new(@fault.Duplicate, @fault.Once))
  let program = plan.compile()
  let left = @fault.FaultEngine::offline(program)
  let right = @fault.FaultEngine::offline(program)
  assert_eq(left.apply(@fault.TxFaultLane, b"x").frames.length(), 2)
  assert_eq(left.apply(@fault.TxFaultLane, b"x").frames.length(), 1)
  assert_eq(right.apply(@fault.TxFaultLane, b"x").frames.length(), 2)
}

///|
test "live FaultEngine rejects a permit for another program" {
  let plan = @fault.FaultPlan::new(seed=17)
  plan.add_rule(@fault.FaultRule::new(@fault.Drop, @fault.Once))
  let program = plan.compile()
  let other = @fault.FaultPlan::new(seed=18).compile()
  let permit = @fault.FaultPermit::new(
    backend_id="native.contract",
    session_id="fault-test",
    generation=1L,
    program_digest=other.digest(),
    max_hits=1,
  )
  try
    @fault.FaultEngine::live(
      program,
      backend_id="native.contract",
      session_id="fault-test",
      generation=1L,
      permit=Some(permit),
    )
  catch {
    @fault.ProgramMismatch => ()
    _ => fail("unexpected fault engine error")
  } noraise {
    _ => fail("expected permit mismatch")
  }
}

///|
test "exhausted live permit cannot consume a rule and bypass retry" {
  let plan = @fault.FaultPlan::new(seed=20)
  plan.add_rule(@fault.FaultRule::new(@fault.Drop, @fault.Always))
  let program = plan.compile()
  let engine = @fault.FaultEngine::live(
    program,
    backend_id="native.contract",
    session_id="fault-test",
    generation=1L,
    permit=Some(
      @fault.FaultPermit::new(
        backend_id="native.contract",
        session_id="fault-test",
        generation=1L,
        program_digest=program.digest(),
        max_hits=1,
      ),
    ),
  )
  assert_true(engine.apply(@fault.TxFaultLane, b"first").dropped)
  for _ in 0..<2 {
    try engine.apply(@fault.TxFaultLane, b"retry") catch {
      @fault.PermitExhausted => ()
      _ => fail("unexpected exhausted permit error")
    } noraise {
      _ => fail("expected exhausted permit rejection")
    }
  }
  assert_eq(engine.step(), 1)
  assert_eq(engine.used_hits(), 1)
}

///|
test "live FaultPermit is consumed by exactly one run" {
  let plan = @fault.FaultPlan::new(seed=21)
  plan.add_rule(@fault.FaultRule::new(@fault.Drop, @fault.Once))
  let program = plan.compile()
  let permit = @fault.FaultPermit::new(
    backend_id="native.contract",
    session_id="one-run",
    generation=1L,
    program_digest=program.digest(),
    max_hits=1,
  )
  ignore(
    @fault.FaultEngine::live(
      program,
      backend_id="native.contract",
      session_id="one-run",
      generation=1L,
      permit=Some(permit),
    ),
  )
  try
    @fault.FaultEngine::live(
      program,
      backend_id="native.contract",
      session_id="one-run",
      generation=1L,
      permit=Some(permit),
    )
  catch {
    @fault.PermitAlreadyConsumed => ()
    _ => fail("unexpected reused permit error")
  } noraise {
    _ => fail("expected reused permit rejection")
  }
}

///|
test "fault program identity covers fault parameters" {
  let left = @fault.FaultPlan::new(seed=17)
  left.add_rule(
    @fault.FaultRule::new(
      @fault.Delay(@core.Duration::from_ns(10L)),
      @fault.Once,
    ),
  )
  let right = @fault.FaultPlan::new(seed=17)
  right.add_rule(
    @fault.FaultRule::new(
      @fault.Delay(@core.Duration::from_ns(11L)),
      @fault.Once,
    ),
  )
  assert_true(
    left.compile().digest().to_hex() != right.compile().digest().to_hex(),
  )
}

///|
test "reorder is lane-local and swaps adjacent payloads" {
  let plan = @fault.FaultPlan::new(seed=19)
  plan.add_rule(@fault.FaultRule::new(@fault.Reorder, @fault.Once))
  let engine = @fault.FaultEngine::offline(plan.compile())
  assert_eq(engine.apply(@fault.TxFaultLane, b"first").frames.length(), 0)
  assert_eq(engine.pending_count(), 1)
  assert_eq(engine.apply(@fault.TxFaultLane, b"second").frames, [
    b"second", b"first",
  ])
  assert_eq(engine.pending_count(), 0)
  assert_eq(engine.apply(@fault.RxFaultLane, b"rx").frames, [b"rx"])
}
