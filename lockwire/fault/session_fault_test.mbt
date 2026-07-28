///|
fn bounded_test_budget(
  max_frames? : Int = 4,
  max_octets? : Int = 64,
  max_hold_ns? : Int64 = 100L,
  overflow_policy? : @fault.FaultOverflowPolicy = @fault.RejectFaultOnOverflow,
) -> @fault.FaultBufferBudget raise @fault.SessionFaultError {
  @fault.FaultBufferBudget::new(
    max_frames~,
    max_octets~,
    max_hold_ns~,
    overflow_policy~,
  )
}

///|
test "bounded fault corruption is copy-on-write with explicit lineage" {
  let plan = @fault.BoundedFaultPlan::new(
    seed=11,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Corrupt(offset=1, value=b'\x09'),
        schedule=@fault.Once,
      ),
    ],
    budget=bounded_test_budget(),
  )
  let input = b"\x01\x02\x03"
  let outcome = plan.apply(input, 0L)
  assert_eq(input, b"\x01\x02\x03")
  assert_eq(outcome.frame_count(), 1)
  assert_eq(outcome.frame_at(0), Some(b"\x01\x09\x03"))
  guard outcome.lineage() is Some(lineage) else {
    fail("missing fault lineage")
  }
  assert_eq(lineage.mechanism(), @session.Corrupt)
  assert_true(lineage.copied())
  assert_eq(lineage.input_frame_digest(), @trace.session_payload_digest(input))
  assert_eq(lineage.output_frame_digest_count(), 1)
  plan.finish()
}

///|
test "bounded duplicate and drop have deterministic outputs" {
  let duplicate = @fault.BoundedFaultPlan::new(
    seed=12,
    rules=[
      @fault.SessionFaultRule::new(kind=@fault.Duplicate, schedule=@fault.Once),
    ],
    budget=bounded_test_budget(),
  )
  let duplicated = duplicate.apply(b"x", 0L)
  assert_eq(duplicated.frame_count(), 2)
  assert_eq(duplicated.frame_at(0), Some(b"x"))
  assert_eq(duplicated.frame_at(1), Some(b"x"))
  let drop = @fault.BoundedFaultPlan::new(
    seed=13,
    rules=[@fault.SessionFaultRule::new(kind=@fault.Drop, schedule=@fault.Once)],
    budget=bounded_test_budget(),
  )
  let dropped = drop.apply(b"x", 0L)
  assert_true(dropped.is_dropped())
  assert_eq(dropped.frame_count(), 0)
}

///|
test "bounded corruption rejects out-of-range and unchanged writes" {
  let cases = [
    @fault.Corrupt(offset=2, value=b'\x09'),
    @fault.Corrupt(offset=0, value=b'\x01'),
  ]
  for kind in cases {
    let plan = @fault.BoundedFaultPlan::new(
      seed=113,
      rules=[@fault.SessionFaultRule::new(kind~, schedule=@fault.Once)],
      budget=bounded_test_budget(),
    )
    let rejected : Result[@fault.SessionFaultOutcome, Error] = Result::Ok(
      plan.apply(b"\x01", 0L),
    ) catch {
      error => Err(error)
    }
    guard rejected is Err(@fault.SessionFaultError::RejectFault(_)) else {
      fail("no-op corruption must not produce a fault lineage")
    }
  }
}

///|
test "delay and reorder use a finite drainable FaultBuffer" {
  let delay = @fault.BoundedFaultPlan::new(
    seed=14,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Delay(@core.Duration::from_ns(10L)),
        schedule=@fault.Once,
      ),
    ],
    budget=bounded_test_budget(),
  )
  let held = delay.apply(b"delayed", 5L)
  assert_true(held.is_held())
  assert_eq(delay.buffered_frame_count(), 1)
  assert_eq(delay.release_ready(14L).length(), 0)
  assert_eq(delay.release_ready(15L), [b"delayed"])
  delay.finish()
  let reorder = @fault.BoundedFaultPlan::new(
    seed=15,
    rules=[
      @fault.SessionFaultRule::new(kind=@fault.Reorder, schedule=@fault.Once),
    ],
    budget=bounded_test_budget(),
  )
  assert_true(reorder.apply(b"first", 1L).is_held())
  let released = reorder.apply(b"second", 2L)
  assert_eq(released.frame_count(), 2)
  assert_eq(released.frame_at(0), Some(b"second"))
  assert_eq(released.frame_at(1), Some(b"first"))
  reorder.finish()
}

///|
test "FaultBuffer overflow rejects fault or fails epoch exactly as configured" {
  let reject = @fault.BoundedFaultPlan::new(
    seed=16,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Delay(@core.Duration::from_ns(10L)),
        schedule=@fault.Always,
      ),
    ],
    budget=bounded_test_budget(max_frames=1),
  )
  ignore(reject.apply(b"a", 0L))
  let reject_result : Result[@fault.SessionFaultOutcome, Error] = Result::Ok(
    reject.apply(b"b", 1L),
  ) catch {
    error => Err(error)
  }
  guard reject_result is Err(@fault.SessionFaultError::RejectFault(_)) else {
    fail("expected RejectFault overflow")
  }
  let fail_epoch = @fault.BoundedFaultPlan::new(
    seed=17,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Delay(@core.Duration::from_ns(101L)),
        schedule=@fault.Once,
      ),
    ],
    budget=bounded_test_budget(overflow_policy=@fault.FailEpochOnOverflow),
  )
  let fail_result : Result[@fault.SessionFaultOutcome, Error] = Result::Ok(
    fail_epoch.apply(b"a", 0L),
  ) catch {
    error => Err(error)
  }
  guard fail_result is Err(@fault.SessionFaultError::FaultResourceExhausted(_)) else {
    fail("expected fault resource exhaustion")
  }
}

///|
test "family capability negotiation rejects unknown schema kind and limits" {
  let capability = @fault.FamilyFaultCapability::new(
    extension_id="test.family",
    schema_version=1,
    family=@session.Can,
    kind_ids=["test.kind"],
    truth_points=[@session.WireTx],
    max_hits=2,
    max_frame_octets=64,
    max_hold_ns=10L,
  )
  let negotiated = @fault.negotiate_family_fault(
    capability,
    @fault.FamilyFaultRequirement::new(
      extension_id="test.family",
      schema_version=1,
      family=@session.Can,
      kind_id="test.kind",
      truth_point=@session.WireTx,
      max_hits=2,
      max_frame_octets=64,
      max_hold_ns=10L,
    ),
  )
  assert_eq(negotiated.capability_digest(), capability.digest())
  let unknown : Result[@fault.NegotiatedFamilyFault, Error] = Result::Ok(
    @fault.negotiate_family_fault(
      capability,
      @fault.FamilyFaultRequirement::new(
        extension_id="test.family",
        schema_version=2,
        family=@session.Can,
        kind_id="unknown",
        truth_point=@session.WireTx,
        max_hits=3,
        max_frame_octets=65,
        max_hold_ns=11L,
      ),
    ),
  ) catch {
    error => Err(error)
  }
  guard unknown is Err(@fault.SessionFaultError::UnsupportedFamilyFault(_)) else {
    fail("unsupported family fault must fail closed")
  }
}

///|
test "fault plan digest covers parameters and invalid schedules fail closed" {
  let delay_10 = @fault.BoundedFaultPlan::new(
    seed=19,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Delay(@core.Duration::from_ns(10L)),
        schedule=@fault.Once,
      ),
    ],
    budget=bounded_test_budget(),
  )
  let delay_11 = @fault.BoundedFaultPlan::new(
    seed=19,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Delay(@core.Duration::from_ns(11L)),
        schedule=@fault.Once,
      ),
    ],
    budget=bounded_test_budget(),
  )
  let corrupt_1 = @fault.BoundedFaultPlan::new(
    seed=19,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Corrupt(offset=1, value=b'\x01'),
        schedule=@fault.Once,
      ),
    ],
    budget=bounded_test_budget(),
  )
  let corrupt_2 = @fault.BoundedFaultPlan::new(
    seed=19,
    rules=[
      @fault.SessionFaultRule::new(
        kind=@fault.Corrupt(offset=2, value=b'\x02'),
        schedule=@fault.Once,
      ),
    ],
    budget=bounded_test_budget(),
  )
  assert_true(delay_10.digest() != delay_11.digest())
  assert_true(corrupt_1.digest() != corrupt_2.digest())
  let invalid : Result[@fault.BoundedFaultPlan, Error] = Result::Ok(
    @fault.BoundedFaultPlan::new(
      seed=19,
      rules=[
        @fault.SessionFaultRule::new(
          kind=@fault.Drop,
          schedule=@fault.CountDown(0),
        ),
      ],
      budget=bounded_test_budget(),
    ),
  ) catch {
    error => Err(error)
  }
  guard invalid is Err(@fault.SessionFaultError::InvalidFaultConfig(_)) else {
    fail("invalid fault schedule must fail closed")
  }
}
