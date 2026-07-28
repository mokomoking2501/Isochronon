///|
test "external family vocabulary requires negotiation before executor construction" {
  let capability = @fault.FamilyFaultCapability::new(
    extension_id="test.family",
    schema_version=1,
    family=@test_family_vocab.test_family(),
    kind_ids=["test.noop"],
    truth_points=[@session.WireTx],
    max_hits=1,
    max_frame_octets=8,
    max_hold_ns=0L,
  )
  let negotiated = @fault.negotiate_family_fault(
    capability,
    @fault.FamilyFaultRequirement::new(
      extension_id="test.family",
      schema_version=1,
      family=@test_family_vocab.test_family(),
      kind_id="test.noop",
      truth_point=@session.WireTx,
      max_hits=1,
      max_frame_octets=8,
      max_hold_ns=0L,
    ),
  )
  let executor : @fault.FamilyFaultExecutor[@session.CanEnvelope] = @fault.FamilyFaultExecutor::new(
    negotiated~,
    execute_fn=fn(_request, envelope) { [envelope] },
  )
  assert_eq(executor.capability_digest(), capability.digest())
  assert_eq(
    executor.binding().capability_digest(),
    negotiated.binding().capability_digest(),
  )
  let envelope = @session.CanEnvelope::new(
    arbitration_id=0x123,
    extended=false,
    dlc=1,
    payload=b"\x01",
  )
  let request = @fault.FamilyFaultRequest::new(
    extension_id="test.family",
    schema_version=1,
    kind_id="test.noop",
    kind=@test_family_vocab.test_noop_fault(),
    truth_point=@session.WireTx,
  )
  guard request.kind() is @test_family_vocab.TestNoopFault else {
    fail("test vocabulary did not construct its external FaultKind")
  }
  assert_eq(executor.execute(request, envelope).length(), 1)
  let wrong = @fault.FamilyFaultRequest::new(
    extension_id="other.family",
    schema_version=1,
    kind_id="test.noop",
    kind=@test_family_vocab.test_noop_fault(),
    truth_point=@session.WireTx,
  )
  let wrong_result : Result[Array[@session.CanEnvelope], Error] = Result::Ok(
    executor.execute(wrong, envelope),
  ) catch {
    error => Err(error)
  }
  guard wrong_result is Err(@fault.SessionFaultError::UnsupportedFamilyFault(_)) else {
    fail("foreign family request must fail closed")
  }
}

///|
test "generic bounded engine refuses externally extended family fault kinds" {
  let rejected : Result[@fault.BoundedFaultPlan, Error] = Result::Ok(
    @fault.BoundedFaultPlan::new(
      seed=1,
      rules=[
        @fault.SessionFaultRule::new(
          kind=@test_family_vocab.test_noop_fault(),
          schedule=@fault.Once,
        ),
      ],
      budget=@fault.FaultBufferBudget::new(
        max_frames=1,
        max_octets=8,
        max_hold_ns=0L,
      ),
    ),
  ) catch {
    error => Err(error)
  }
  guard rejected is Err(@fault.SessionFaultError::UnsupportedFamilyFault(_)) else {
    fail("generic fault engine must delegate family kinds before execution")
  }
}
