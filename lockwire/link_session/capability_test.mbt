///|
fn test_capabilities(
  domain : @clock.DomainId,
  execution_class? : ExecutionClass = Offline,
  truth_points? : Array[TruthPoint] = [ProtocolTx, WireTx, WireRx, ProtocolRx],
  copy_paths? : Array[CopyPath] = [MaterializedBytes, PooledCopy],
) -> SessionCapabilities raise SessionError {
  SessionCapabilities::new(
    schema=capability_schema_v1(),
    family=Ethernet,
    limits=LinkLimits::new(
      max_frame_octets=1518,
      max_leases=8,
      max_in_flight=4,
      alignment_octets=8,
    ),
    timing=TimingCapabilities::new(
      clock_domain=domain,
      resolution_ns=1L,
      monotonic=true,
      typed_deadline=true,
    ),
    truth_points~,
    recording_policies=[DigestOnly, Replayable, Forensic],
    fault_mechanisms=[Delay, Drop, Corrupt],
    copy_paths~,
    determinism=DeterminismCapabilities::new(
      seeded_ordering=true,
      strict_replay=true,
      stable_digest=true,
    ),
    execution_class~,
  )
}

///|
test "capability negotiation is canonical and immutable" {
  let domain = @clock.DomainId::new(name="sim")
  let first_truth : Array[TruthPoint] = [ProtocolRx, WireTx, ProtocolTx, WireRx]
  let first_paths : Array[CopyPath] = [PooledCopy, MaterializedBytes]
  let first = test_capabilities(
    domain,
    truth_points=first_truth,
    copy_paths=first_paths,
  )
  let second = test_capabilities(domain)
  assert_eq(first.digest(), second.digest())
  first_truth[0] = ProtocolTx
  first_paths[0] = DeviceOwnedBuffer
  assert_eq(first.digest(), second.digest())
  let negotiated = match
    negotiate_capabilities(first, CapabilityRequirements::minimum(Ethernet)) {
    Ok(value) => value
    Err(_) => fail("expected compatible capability negotiation")
  }
  assert_eq(negotiated.source_capability_digest(), first.digest())
  assert_eq(negotiated.family(), Ethernet)
  assert_eq(negotiated.truth_point_count(), 2)
  assert_eq(negotiated.truth_point_at(0), Some(ProtocolTx))
  assert_true(negotiated.supports_recording(Forensic))
  assert_true(negotiated.supports_copy_path(MaterializedBytes))
  assert_true(!negotiated.supports_copy_path(PooledCopy))
  assert_eq(negotiated.execution_class(), Offline)
  assert_true(negotiated.determinism().has_seeded_ordering())
  assert_true(negotiated.determinism().has_strict_replay())
  assert_true(negotiated.determinism().has_stable_digest())
  assert_eq(negotiated.limits().alignment_octets(), 8)
  assert_eq(negotiated.timing().resolution_ns(), 1L)
  assert_true(negotiated.timing().is_monotonic())
  assert_true(negotiated.timing().has_typed_deadline())
  assert_eq(negotiated.recording_policy_count(), 3)
  assert_eq(negotiated.recording_policy_at(2), Some(Forensic))
}

///|
test "unknown capability schema fails closed" {
  let domain = @clock.DomainId::new(name="sim")
  let capabilities = SessionCapabilities::new(
    schema=CapabilitySchema::from_wire(
      schema_id="lockwire.link-session-capability",
      version=99,
    ),
    family=Ethernet,
    limits=LinkLimits::new(max_frame_octets=1518, max_leases=8, max_in_flight=4),
    timing=TimingCapabilities::new(
      clock_domain=domain,
      resolution_ns=1L,
      monotonic=true,
      typed_deadline=true,
    ),
    truth_points=[ProtocolTx, ProtocolRx],
    recording_policies=[DigestOnly],
    copy_paths=[MaterializedBytes],
    determinism=DeterminismCapabilities::new(
      seeded_ordering=true,
      strict_replay=false,
      stable_digest=true,
    ),
  )
  guard negotiate_capabilities(
      capabilities,
      CapabilityRequirements::minimum(Ethernet),
    )
    is Err(mismatch) else {
    fail("unknown capability schema must not negotiate")
  }
  assert_true(
    mismatch.reasons.any(fn(reason) { reason is UnknownCapabilitySchema(_, 99) }),
  )
}

///|
test "unknown requirement schema and semantic mismatch fail closed" {
  let domain = @clock.DomainId::new(name="sim")
  let capabilities = test_capabilities(domain)
  let requirements = CapabilityRequirements::new(
    schema=CapabilitySchema::from_wire(
      schema_id="lockwire.link-session-requirement",
      version=7,
    ),
    family=Ethernet,
    minimum_frame_octets=9000,
    minimum_leases=1,
    minimum_in_flight=1,
    required_truth_points=[ProtocolTx, ProtocolRx],
    allowed_recording_policies=[DigestOnly],
    required_copy_paths=[DeviceOwnedBuffer],
    require_monotonic=true,
    require_typed_deadline=true,
    require_seeded_ordering=true,
  )
  guard negotiate_capabilities(capabilities, requirements) is Err(mismatch) else {
    fail("unknown requirements and unsupported semantics must not downgrade")
  }
  assert_true(
    mismatch.reasons.any(fn(reason) { reason is UnknownRequirementSchema(_, 7) }),
  )
  assert_true(
    mismatch.reasons.any(fn(reason) { reason is FrameLimitTooSmall(9000, 1518) }),
  )
  assert_true(
    mismatch.reasons.any(fn(reason) {
      reason is MissingCopyPath(DeviceOwnedBuffer)
    }),
  )
}

///|
test "capability evidence and run authorization stay distinct" {
  let domain = @clock.DomainId::new(name="sim")
  let capabilities = test_capabilities(domain)
  let evidence = CapabilityEvidence::new(
    capability_digest=capabilities.digest(),
    level=Verified,
    provenance="offline-test",
  )
  let authorization = RunAuthorization::live_io(
    authorization_id="grant-1",
    endpoint="eth:test",
    issued_at_ns=10L,
    expires_at_ns=20L,
    nonce="nonce-1",
  )
  assert_eq(evidence.level(), Verified)
  assert_eq(evidence.capability_digest(), capabilities.digest())
  assert_eq(evidence.provenance(), "offline-test")
  assert_eq(authorization.mode(), LiveIo)
  assert_eq(authorization.authorization_id(), "grant-1")
  assert_eq(authorization.endpoint(), "eth:test")
  assert_eq(authorization.issued_at_ns(), 10L)
  assert_eq(authorization.expires_at_ns(), 20L)
  assert_eq(authorization.nonce(), "nonce-1")
}

///|
test "opaque identifiers and fault digest reject invalid values" {
  let epoch : Result[EpochId, Error] = Result::Ok(EpochId::new(0L)) catch {
    error => Result::Err(error)
  }
  let task : Result[TaskId, Error] = Result::Ok(TaskId::new(-1)) catch {
    error => Result::Err(error)
  }
  let digest : Result[FaultPlanDigest, Error] = Result::Ok(
    FaultPlanDigest::new(0L),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(epoch is Err(SessionError::InvalidLifecycle(_)))
  assert_true(task is Err(SessionError::InvalidLifecycle(_)))
  assert_true(digest is Err(SessionError::InvalidLifecycle(_)))
}

///|
test "envelope constructors reject family-invalid data" {
  let invalid_mac : Result[EthernetEnvelope, Error] = Result::Ok(
    EthernetEnvelope::new(
      source_mac=[0, 1],
      destination_mac=[0, 1, 2, 3, 4, 5],
      ether_type=0x88b5,
      payload=[],
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(invalid_mac is Err(SessionError::InvalidEnvelope(_)))
  let invalid_can : Result[CanEnvelope, Error] = Result::Ok(
    CanEnvelope::new(
      arbitration_id=0x800,
      extended=false,
      remote=false,
      fd=false,
      dlc=1,
      payload=[1],
    ),
  ) catch {
    error => Result::Err(error)
  }
  assert_true(invalid_can is Err(SessionError::InvalidEnvelope(_)))
}
