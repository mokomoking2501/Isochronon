///|
fn live_fault_config(
  domain : @clock.DomainId,
  epoch_value? : Int64 = 41L,
  recording_policy? : RecordingPolicy = Forensic,
) -> RunEpochConfig[@clock.SimTruth] raise SessionError {
  RunEpochConfig::new(
    epoch_id=EpochId::new(epoch_value),
    seed=77,
    started_at=test_instant(domain, 100L),
    decorator_pipeline=DecoratorPipeline::new([
      RecordingDecorator,
      FaultDecorator,
      SessionBackend,
    ]),
    fault_plan=FaultPlanBinding::new(digest=FaultPlanDigest::new(707L), required_mechanisms=[
      Drop,
    ]),
    recording_policy~,
    resource_budget=RunResourceBudget::new(max_leases=4, max_in_flight=2),
    execution=LiveRun,
    backend_id="test.live.backend",
    endpoint="eth:test",
  )
}

///|
fn live_fault_requirements() -> CapabilityRequirements raise SessionError {
  CapabilityRequirements::new(
    schema=capability_schema_v1(),
    family=Ethernet,
    minimum_frame_octets=1,
    minimum_leases=1,
    minimum_in_flight=1,
    required_truth_points=[WireTx],
    allowed_recording_policies=[Forensic],
    required_fault_mechanisms=[Drop],
    required_copy_paths=[MaterializedBytes],
    require_monotonic=true,
    require_typed_deadline=true,
    require_seeded_ordering=true,
    required_execution_class=LiveCapable,
  )
}

///|
fn begin_live_fault_epoch(
  session : LinkSession[EthernetEnvelope, @clock.SimTruth],
  capabilities : SessionCapabilities,
  config : RunEpochConfig[@clock.SimTruth],
) -> RunEpoch[@clock.SimTruth] raise SessionError {
  session.begin_epoch(
    config,
    live_fault_requirements(),
    CapabilityEvidence::new(
      capability_digest=capabilities.digest(),
      level=Verified,
      provenance="test-only no-NIC capability evidence",
    ),
    RunAuthorization::live_io(
      authorization_id="live-io-only",
      endpoint="eth:test",
      issued_at_ns=90L,
      expires_at_ns=200L,
      nonce="io-nonce",
    ),
  )
}

///|
fn live_fault_scope() -> LiveFaultScope raise SessionError {
  LiveFaultScope::new(
    truth_point=WireTx,
    direction=FaultTx,
    target="station:1",
    mechanisms=[Drop],
    max_hits=2,
    max_octets=128,
    max_hold_ns=0L,
  )
}

///|
fn live_fault_authorization(
  epoch : RunEpoch[@clock.SimTruth],
  scope : LiveFaultScope,
  nonce? : String = "fault-nonce",
  backend_id? : String = "test.live.backend",
  endpoint? : String = "eth:test",
  fault_plan_digest_value? : Int64 = 707L,
  issued_at_ns? : Int64 = 90L,
  expires_at_ns? : Int64 = 200L,
) -> LiveFaultAuthorization raise SessionError {
  LiveFaultAuthorization::new(
    authorization_id="live-fault",
    epoch_id=epoch.epoch_id(),
    run_config_digest=epoch.config_digest(),
    backend_id~,
    endpoint~,
    fault_plan_digest=FaultPlanDigest::new(fault_plan_digest_value),
    scope~,
    operator_identity="operator:test",
    authorization_source="signed:test",
    issued_at_ns~,
    expires_at_ns~,
    nonce~,
  )
}

///|
fn validate_test_drop(
  session : LinkSession[EthernetEnvelope, @clock.SimTruth],
  epoch : RunEpoch[@clock.SimTruth],
  grant : LiveFaultGrant,
  target : String,
  octets : Int,
) -> Unit raise SessionError {
  session.validate_live_fault_use(
    epoch,
    grant,
    WireTx,
    FaultTx,
    target,
    Drop,
    octets,
    0L,
  )
}

///|
test "live fault grant preflight is exact bounded and revocable without opening NIC" {
  let domain = @clock.DomainId::new(name="live-test")
  let capabilities = test_capabilities(domain, execution_class=LiveCapable)
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let epoch = begin_live_fault_epoch(
    session,
    capabilities,
    live_fault_config(domain),
  )
  assert_eq(epoch.backend_id(), "test.live.backend")
  assert_eq(epoch.endpoint(), "eth:test")
  assert_eq(epoch.recording_policy(), Forensic)
  assert_eq(epoch.fault_plan_digest(), Some(FaultPlanDigest::new(707L)))
  let scope = live_fault_scope()
  let grant = session.authorize_live_fault(
    epoch,
    live_fault_authorization(epoch, scope),
    scope,
    now_ns=110L,
  )
  validate_test_drop(session, epoch, grant, "station:1", 60)
  let exhausted : Result[Unit, Error] = Result::Ok(
    validate_test_drop(session, epoch, grant, "station:1", 257),
  ) catch {
    error => Err(error)
  }
  guard exhausted is Err(SessionError::ResourceExhausted(_)) else {
    fail("expected live fault grant budget exhaustion")
  }
  session.revoke_live_fault_grant(epoch, grant)
  let after_revoke : Result[Unit, Error] = Result::Ok(
    validate_test_drop(session, epoch, grant, "station:1", 1),
  ) catch {
    error => Err(error)
  }
  guard after_revoke is Err(SessionError::PermissionDenied(_)) else {
    fail("revoked live fault grant must fail closed")
  }
  ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
}

///|
test "live I/O authorization cannot replace independent live fault grant" {
  let domain = @clock.DomainId::new(name="live-test")
  let capabilities = test_capabilities(domain, execution_class=LiveCapable)
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let epoch = begin_live_fault_epoch(
    session,
    capabilities,
    live_fault_config(domain),
  )
  let scope = live_fault_scope()
  let foreign_session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let foreign_epoch = begin_live_fault_epoch(
    foreign_session,
    capabilities,
    live_fault_config(domain, epoch_value=42L),
  )
  let foreign_scope = live_fault_scope()
  let foreign_grant = foreign_session.authorize_live_fault(
    foreign_epoch,
    live_fault_authorization(
      foreign_epoch,
      foreign_scope,
      nonce="foreign-fault-nonce",
    ),
    foreign_scope,
    now_ns=110L,
  )
  let io_only : Result[Unit, Error] = Result::Ok(
    validate_test_drop(session, epoch, foreign_grant, scope.target(), 1),
  ) catch {
    error => Err(error)
  }
  guard io_only is Err(SessionError::PermissionDenied(_)) else {
    fail("live I/O epoch must not accept a foreign fault grant")
  }
  ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
  ignore(
    foreign_session.drain(
      foreign_epoch,
      Deadline::at(test_instant(domain, 200L)),
    ),
  )
}

///|
test "live fault authorization rejects scope backend plan and time mismatch" {
  let domain = @clock.DomainId::new(name="live-test")
  let capabilities = test_capabilities(domain, execution_class=LiveCapable)
  let cases : Array[LiveFaultAuthorization] = []
  for index in 0..<4 {
    let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
      capabilities,
    )
    let epoch = begin_live_fault_epoch(
      session,
      capabilities,
      live_fault_config(domain, epoch_value=Int64::from_int(50 + index)),
    )
    let scope = live_fault_scope()
    let authorization = match index {
      0 => live_fault_authorization(epoch, scope, backend_id="wrong.backend")
      1 => live_fault_authorization(epoch, scope, fault_plan_digest_value=708L)
      2 =>
        live_fault_authorization(
          epoch,
          LiveFaultScope::new(
            truth_point=WireTx,
            direction=FaultTx,
            target="station:other",
            mechanisms=[Drop],
            max_hits=2,
            max_octets=128,
            max_hold_ns=0L,
          ),
        )
      _ =>
        live_fault_authorization(
          epoch,
          scope,
          issued_at_ns=120L,
          expires_at_ns=200L,
        )
    }
    cases.push(authorization)
    let result : Result[LiveFaultGrant, Error] = Result::Ok(
      session.authorize_live_fault(epoch, authorization, scope, now_ns=110L),
    ) catch {
      error => Err(error)
    }
    guard result is Err(SessionError::PermissionDenied(_)) else {
      fail("mismatched live fault authorization must fail closed")
    }
    ignore(session.drain(epoch, Deadline::at(test_instant(domain, 200L))))
  }
  assert_eq(cases.length(), 4)
}

///|
test "live fault scope rejects direction that contradicts its truth point" {
  let result : Result[LiveFaultScope, Error] = Result::Ok(
    LiveFaultScope::new(
      truth_point=WireRx,
      direction=FaultTx,
      target="station:direction-mismatch",
      mechanisms=[Drop],
      max_hits=1,
      max_octets=128,
      max_hold_ns=0L,
    ),
  ) catch {
    error => Err(error)
  }
  assert_true(result is Err(SessionError::PermissionDenied(_)))
}

///|
test "live fault grant requires Forensic Recording and nonce is one-shot" {
  let domain = @clock.DomainId::new(name="live-test")
  let capabilities = test_capabilities(domain, execution_class=LiveCapable)
  let non_forensic : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let digest_config = live_fault_config(
    domain,
    epoch_value=60L,
    recording_policy=DigestOnly,
  )
  let digest_epoch = non_forensic.begin_epoch(
    digest_config,
    CapabilityRequirements::new(
      schema=capability_schema_v1(),
      family=Ethernet,
      minimum_frame_octets=1,
      minimum_leases=1,
      minimum_in_flight=1,
      required_truth_points=[WireTx],
      allowed_recording_policies=[DigestOnly],
      required_fault_mechanisms=[Drop],
      required_copy_paths=[MaterializedBytes],
      require_monotonic=true,
      require_typed_deadline=true,
      require_seeded_ordering=true,
      required_execution_class=LiveCapable,
    ),
    CapabilityEvidence::new(
      capability_digest=capabilities.digest(),
      level=Verified,
      provenance="test-only no-NIC capability evidence",
    ),
    RunAuthorization::live_io(
      authorization_id="live-io-only",
      endpoint="eth:test",
      issued_at_ns=90L,
      expires_at_ns=200L,
      nonce="io-nonce-digest",
    ),
  )
  let digest_scope = live_fault_scope()
  let forensic_required : Result[LiveFaultGrant, Error] = Result::Ok(
    non_forensic.authorize_live_fault(
      digest_epoch,
      live_fault_authorization(digest_epoch, digest_scope),
      digest_scope,
      now_ns=110L,
    ),
  ) catch {
    error => Err(error)
  }
  guard forensic_required is Err(SessionError::PermissionDenied(_)) else {
    fail("live fault must require Forensic Recording")
  }
  ignore(
    non_forensic.drain(digest_epoch, Deadline::at(test_instant(domain, 200L))),
  )
  let session : LinkSession[EthernetEnvelope, @clock.SimTruth] = LinkSession::new(
    capabilities,
  )
  let first_epoch = begin_live_fault_epoch(
    session,
    capabilities,
    live_fault_config(domain, epoch_value=61L),
  )
  let first_scope = live_fault_scope()
  ignore(
    session.authorize_live_fault(
      first_epoch,
      live_fault_authorization(first_epoch, first_scope, nonce="once-only"),
      first_scope,
      now_ns=110L,
    ),
  )
  ignore(session.drain(first_epoch, Deadline::at(test_instant(domain, 200L))))
  let second_epoch = begin_live_fault_epoch(
    session,
    capabilities,
    live_fault_config(domain, epoch_value=62L),
  )
  let second_scope = live_fault_scope()
  let reused : Result[LiveFaultGrant, Error] = Result::Ok(
    session.authorize_live_fault(
      second_epoch,
      live_fault_authorization(second_epoch, second_scope, nonce="once-only"),
      second_scope,
      now_ns=110L,
    ),
  ) catch {
    error => Err(error)
  }
  guard reused is Err(SessionError::PermissionDenied(_)) else {
    fail("live fault nonce must be one-shot across epochs")
  }
  ignore(session.drain(second_epoch, Deadline::at(test_instant(domain, 200L))))
}
