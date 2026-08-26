///|
fn oracle_digest(byte : Char) -> String {
  String::make(64, byte)
}

///|
fn physical_oracle() -> @profile_cia402.Cia402EffectOracleIdentity {
  try! @profile_cia402.Cia402EffectOracleIdentity::new(
    oracle_id="fixture.independent-motion-sensor",
    revision=1,
    evidence_class=IndependentPhysicalSensor,
    binding_digest=oracle_digest('a'),
  )
}

///|
fn oracle_expectation(
  oracle : @profile_cia402.Cia402EffectOracleIdentity,
) -> @profile_cia402.Cia402SafeOutputEffectExpectation {
  try! @profile_cia402.Cia402SafeOutputEffectExpectation::new(
    axis_id="ethercat-axis",
    profile_manifest_digest=@profile_cia402.cia402_profile_manifest().digest_hex(),
    safe_output_digest=oracle_digest('b'),
    expected_effect=NoObservedMotion,
    oracle~,
  )
}

///|
fn oracle_request(
  oracle : @profile_cia402.Cia402EffectOracleIdentity,
) -> @profile_cia402.Cia402SafeOutputEffectOracleRequest {
  try! @profile_cia402.Cia402SafeOutputEffectOracleRequest::new(
    session_id="moonecat-full-run.fixture",
    runnable_digest=oracle_digest('c'),
    program_digest=oracle_digest('d'),
    safety_manifest_digest=oracle_digest('e'),
    expectation=oracle_expectation(oracle),
    observation_clock_domain="native-monotonic",
    observation_not_before_ns=7_000L,
    observation_deadline_ns=10_000L,
  )
}

///|
test "profile owns canonical independent physical effect oracle contract" {
  let oracle = physical_oracle()
  assert_eq(oracle.oracle_id(), "fixture.independent-motion-sensor")
  assert_eq(oracle.revision(), 1)
  assert_eq(oracle.binding_digest(), oracle_digest('a'))
  assert_true(oracle.evidence_class().physical_effect_eligible())
  assert_true(oracle.evidence_class().supports_effect(NoObservedMotion))
  assert_false(oracle.evidence_class().supports_effect(DriveDisabledFeedback))
  assert_eq(oracle.canonical_bytes().length() > 0, true)
  assert_eq(oracle.digest_hex().length(), 64)
  let reopened_oracle = try! @profile_cia402.Cia402EffectOracleIdentity::from_canonical_bytes(
    oracle.canonical_bytes(),
    expected_digest=oracle.digest_hex(),
  )
  assert_eq(reopened_oracle.digest_hex(), oracle.digest_hex())
  let expectation = oracle_expectation(oracle)
  assert_eq(expectation.axis_id(), "ethercat-axis")
  assert_eq(expectation.safe_output_digest(), oracle_digest('b'))
  assert_eq(expectation.expected_effect(), NoObservedMotion)
  assert_eq(expectation.oracle_identity_digest(), oracle.digest_hex())
  assert_eq(expectation.digest_hex().length(), 64)
  let reopened_expectation = try! @profile_cia402.Cia402SafeOutputEffectExpectation::from_canonical_bytes(
    expectation.canonical_bytes(),
    oracle~,
    expected_digest=expectation.digest_hex(),
  )
  assert_eq(reopened_expectation.digest_hex(), expectation.digest_hex())
  let request = oracle_request(oracle)
  assert_eq(request.session_id(), "moonecat-full-run.fixture")
  assert_eq(request.observation_clock_domain(), "native-monotonic")
  assert_eq(request.observation_not_before_ns(), 7_000L)
  assert_eq(request.expectation().digest_hex(), expectation.digest_hex())
  let reopened_request = try! @profile_cia402.Cia402SafeOutputEffectOracleRequest::from_canonical_bytes(
    request.canonical_bytes(),
    expectation~,
    expected_digest=request.digest_hex(),
  )
  assert_eq(reopened_request.digest_hex(), request.digest_hex())
  let evidence = try! @profile_cia402.Cia402EffectOracleEvidence::new(
    owner="fixture.independent-motion-sensor",
    schema_id="fixture.motion-window.v1",
    canonical_bytes=b"samples=7000:0,8000:0,9000:0",
  )
  let reopened_evidence = try! @profile_cia402.Cia402EffectOracleEvidence::from_canonical_bytes(
    owner=evidence.owner(),
    schema_id=evidence.schema_id(),
    canonical_bytes=evidence.canonical_bytes(),
    expected_digest=evidence.digest_hex(),
  )
  assert_eq(reopened_evidence.digest_hex(), evidence.digest_hex())
  let observation = try! @profile_cia402.Cia402SafeOutputEffectObservation::new(
    request~,
    oracle~,
    status=EffectConfirmed,
    observed_at_ns=9_000L,
    evidence_digest=Some(evidence.digest_hex()),
    detail="independent sensor observed no motion during the exact safe-output window",
  )
  assert_eq(observation.request_digest(), request.digest_hex())
  assert_eq(observation.evidence_digest(), Some(evidence.digest_hex()))
  assert_eq(observation.digest_hex().length(), 64)
  let reopened_observation = try! @profile_cia402.Cia402SafeOutputEffectObservation::from_canonical_bytes(
    observation.canonical_bytes(),
    request~,
    oracle~,
    expected_digest=observation.digest_hex(),
  )
  let result = try! @profile_cia402.Cia402SafeOutputEffectOracleResult::new(
    observation=reopened_observation,
    evidence=Some(evidence),
  )
  assert_true(result.physical_effect_pass_eligible(request, oracle))
}

///|
test "transport-only evidence cannot pass the physical effect scope" {
  let oracle = try! @profile_cia402.Cia402EffectOracleIdentity::new(
    oracle_id="fixture.transport-only",
    revision=1,
    evidence_class=TransportEvidenceOnly,
    binding_digest=oracle_digest('1'),
  )
  assert_false(oracle.evidence_class().physical_effect_eligible())
  let request = oracle_request(oracle)
  let evidence = try! @profile_cia402.Cia402EffectOracleEvidence::new(
    owner="fixture.transport-capture",
    schema_id="fixture.transport-evidence.v1",
    canonical_bytes=b"txpdo-feedback-only",
  )
  let observation = try! @profile_cia402.Cia402SafeOutputEffectObservation::new(
    request~,
    oracle~,
    status=EffectConfirmed,
    observed_at_ns=8_000L,
    evidence_digest=Some(evidence.digest_hex()),
    detail="transport feedback matched the safe image",
  )
  let result = try! @profile_cia402.Cia402SafeOutputEffectOracleResult::new(
    observation~,
    evidence=Some(evidence),
  )
  assert_false(result.physical_effect_pass_eligible(request, oracle))
}

///|
test "effect oracle contract rejects unbound or unobservable evidence" {
  try
    @profile_cia402.Cia402EffectOracleIdentity::new(
      oracle_id="bad oracle id",
      revision=0,
      evidence_class=IndependentHardwiredFeedback,
      binding_digest="not-a-digest",
    )
  catch {
    InvalidCia402EffectOracle(_) => ()
  } noraise {
    _ => fail("expected invalid oracle identity")
  }
  let oracle = physical_oracle()
  try
    @profile_cia402.Cia402SafeOutputEffectExpectation::new(
      axis_id="ethercat-axis",
      profile_manifest_digest=@profile_cia402.cia402_profile_manifest().digest_hex(),
      safe_output_digest=oracle_digest('b'),
      expected_effect=DriveDisabledFeedback,
      oracle~,
    )
  catch {
    InvalidCia402EffectOracle(_) => ()
  } noraise {
    _ => fail("expected incompatible physical oracle rejection")
  }
  let request = oracle_request(oracle)
  try
    @profile_cia402.Cia402SafeOutputEffectObservation::new(
      request~,
      oracle~,
      status=EffectConfirmed,
      observed_at_ns=1L,
      evidence_digest=None,
      detail="missing evidence",
    )
  catch {
    InvalidCia402EffectOracle(_) => ()
  } noraise {
    _ => fail("expected missing external evidence rejection")
  }
  let unjoined = try! @profile_cia402.Cia402SafeOutputEffectObservation::new(
    request~,
    oracle~,
    status=EffectConfirmed,
    observed_at_ns=8_000L,
    evidence_digest=Some(oracle_digest('9')),
    detail="declared evidence is absent from the oracle result",
  )
  try
    @profile_cia402.Cia402SafeOutputEffectOracleResult::new(
      observation=unjoined,
      evidence=None,
    )
  catch {
    InvalidCia402EffectOracle(_) => ()
  } noraise {
    _ => fail("expected dangling evidence rejection")
  }
  let wrong_evidence = try! @profile_cia402.Cia402EffectOracleEvidence::new(
    owner="fixture.wrong-sensor",
    schema_id="fixture.wrong-evidence.v1",
    canonical_bytes=b"different-evidence",
  )
  try
    @profile_cia402.Cia402SafeOutputEffectOracleResult::new(
      observation=unjoined,
      evidence=Some(wrong_evidence),
    )
  catch {
    InvalidCia402EffectOracle(_) => ()
  } noraise {
    _ => fail("expected mismatched evidence rejection")
  }
  try
    @profile_cia402.Cia402SafeOutputEffectObservation::new(
      request~,
      oracle~,
      status=EffectNotObserved,
      observed_at_ns=10_001L,
      evidence_digest=None,
      detail="deadline exceeded",
    )
  catch {
    InvalidCia402EffectOracle(_) => ()
  } noraise {
    _ => fail("expected observation deadline rejection")
  }
  try
    @profile_cia402.Cia402SafeOutputEffectObservation::new(
      request~,
      oracle~,
      status=EffectNotObserved,
      observed_at_ns=6_999L,
      evidence_digest=None,
      detail="stale pre-run observation",
    )
  catch {
    InvalidCia402EffectOracle(_) => ()
  } noraise {
    _ => fail("expected stale observation rejection")
  }
  let tampered = request.canonical_bytes().to_array()
  tampered[tampered.length() - 1] = b'1'
  try
    @profile_cia402.Cia402SafeOutputEffectOracleRequest::from_canonical_bytes(
      Bytes::from_array(tampered),
      expectation=request.expectation(),
      expected_digest=request.digest_hex(),
    )
  catch {
    InvalidCia402EffectOracle(_) => ()
  } noraise {
    _ => fail("expected tampered request rejection")
  }
}

///|
struct FixtureEffectOraclePort {
  identity : @profile_cia402.Cia402EffectOracleIdentity
}

///|
impl @profile_cia402.Cia402SafeOutputEffectOraclePort for FixtureEffectOraclePort with fn observe(
  self,
  request,
) {
  let observation = @profile_cia402.Cia402SafeOutputEffectObservation::new(
    request~,
    oracle=self.identity,
    status=EffectNotObserved,
    observed_at_ns=request.observation_deadline_ns(),
    evidence_digest=None,
    detail="fixture intentionally produced no physical observation",
  )
  @profile_cia402.Cia402SafeOutputEffectOracleResult::new(
    observation~,
    evidence=None,
  )
}

///|
fn[O : @profile_cia402.Cia402SafeOutputEffectOraclePort] invoke_effect_oracle(
  oracle : O,
  request : @profile_cia402.Cia402SafeOutputEffectOracleRequest,
) -> @profile_cia402.Cia402SafeOutputEffectOracleResult raise @profile_cia402.Cia402EffectOracleError {
  @profile_cia402.Cia402SafeOutputEffectOraclePort::observe(oracle, request)
}

///|
test "effect oracle port is replaceable and preserves not-observed" {
  let identity = physical_oracle()
  let request = oracle_request(identity)
  let result = try! invoke_effect_oracle(
    FixtureEffectOraclePort::{ identity, },
    request,
  )
  assert_eq(result.observation().status(), EffectNotObserved)
  assert_true(result.evidence() is None)
  assert_false(result.physical_effect_pass_eligible(request, identity))
}
