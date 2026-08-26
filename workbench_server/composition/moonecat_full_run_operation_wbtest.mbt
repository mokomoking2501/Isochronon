///|
fn full_run_fixture_digest(value : Char) -> String {
  let builder = StringBuilder::new()
  for _ in 0..<64 {
    builder.write_char(value)
  }
  builder.to_string()
}

///|
struct FullRunFixtureClock {
  now_ns : Int64
}

///|
impl @verification_run.VerificationAdmissionClockPort for FullRunFixtureClock with fn now_ns(
  self,
) {
  self.now_ns
}

///|
struct FullRunFixtureLeasePort {
  log : Array[String]
}

///|
impl @verification_run.VerificationLeasePort for FullRunFixtureLeasePort with fn acquire(
  self,
  request,
) {
  self.log.push("lease-acquire")
  @verification_run.VerificationRunLease::new(
    "full-run-lease." + request.session_id(),
  )
}

///|
impl @verification_run.VerificationLeasePort for FullRunFixtureLeasePort with fn release(
  self,
  _lease,
) {
  self.log.push("lease-release")
}

///|
struct FullRunFixtureCapturePort {
  log : Array[String]
}

///|
impl @verification_run.VerificationCapturePort for FullRunFixtureCapturePort with fn start(
  self,
  request,
  _lease,
) {
  self.log.push("capture-start")
  @verification_run.VerificationCaptureHandle::new(
    "full-run-capture." + request.session_id(),
  )
}

///|
impl @verification_run.VerificationCapturePort for FullRunFixtureCapturePort with fn await_ready(
  self,
  _capture,
  _deadline_ns,
) {
  self.log.push("capture-ready")
}

///|
impl @verification_run.VerificationCapturePort for FullRunFixtureCapturePort with fn finish(
  self,
  _capture,
) {
  self.log.push("capture-finish")
  @verification_run.VerificationEvidenceArtifact::new(
    owner="fixture.capture",
    schema_id="isochronon.fixture-capture.v1",
    canonical_bytes=b"no-live-fixture-capture",
  )
}

///|
impl @verification_run.VerificationCapturePort for FullRunFixtureCapturePort with fn abort(
  self,
  _capture,
) {
  self.log.push("capture-abort")
  Some(
    @verification_run.VerificationEvidenceArtifact::new(
      owner="fixture.capture.partial",
      schema_id="isochronon.fixture-capture.v1",
      canonical_bytes=b"no-live-fixture-capture-partial",
    ),
  )
}

///|
struct FullRunFixtureEnvironmentPort {
  log : Array[String]
}

///|
impl @verification_run.VerificationEnvironmentPort for FullRunFixtureEnvironmentPort with fn sample(
  self,
  _request,
  _lease,
) {
  self.log.push("environment")
  @verification_run.VerificationEvidenceArtifact::new(
    owner="fixture.environment",
    schema_id="isochronon.fixture-environment.v1",
    canonical_bytes=b"no-live-fixture-environment",
  )
}

///|
struct FullRunFixtureVerifierPort {
  log : Array[String]
}

///|
impl @verification_run.VerificationVerifierPort for FullRunFixtureVerifierPort with fn assess(
  self,
  request,
  bundle,
) {
  self.log.push("verifier")
  request
  .expected_scopes()
  .map(scope => {
    try! @isoassurance.AssuranceAssessment::new(
      status=Incomplete,
      scope~,
      policy=request.runnable().activated().plan().assurance_policy(),
      verifier_id=request.verifier_id(),
      assessed_at_ns=request.now_ns(),
      artifact_digests=[bundle.digest_hex()],
      detail="fixture evidence is not external verification",
    )
  })
}

///|
fn full_run_fixture_source(
  mode : @model.RunMode,
) -> @isochronon_provider.ProviderExecutionSource {
  match mode {
    Simulation => SimulationFixture
    Replay => ReplayFixture
    Fault => FaultFixture
    Native => RuntimeUnverified
  }
}

///|
fn full_run_fixture_backend_id(mode : @model.RunMode) -> String {
  match mode {
    Simulation => "lockwire.simulation"
    Replay => "lockwire.replay"
    Fault => "lockwire.fault-over-simulation"
    Native => "native.npcap"
  }
}

///|
fn full_run_fixture_permit(
  binding : MoonEcatFullRunOperationBinding,
  expires_at_ns : Int64,
) -> @activation.RunPermit {
  try! @activation.RunPermit::new(
    purpose=VerificationRun,
    activated_pin=binding.runnable().activated().pin(),
    runnable_digest=binding.runnable().pin().digest_hex(),
    backend_id=binding.backend_id(),
    subject=try! @activation.RunPermitSubject::provider_operation(
      binding.operation_id(),
    ),
    resolved_backend_binding_digest=binding.resolved_backend_binding_digest(),
    run_configuration_digest=binding.run_configuration_digest(),
    target_identity=binding.target_identity(),
    effects=binding.effects(),
    expires_at_ns~,
    nonce=binding.session_id(),
  )
}

///|
fn full_run_fixture_execute(
  mode : @model.RunMode,
  inject_cyclic_wkc_failure? : Bool = false,
  reject_output_authority? : Bool = false,
  mismatch_output_authority? : Bool = false,
  via_cli? : Bool = false,
) -> (
  @verification_run.VerificationRunResult,
  @fixtures.MainDeviceFixtureHarness,
  Array[String],
) {
  let composition = try! exact_vt_ex_ca20_full_run_project_composition(mode)
  let plan = composition.network_plan()
  let program = try! MoonEcatFullRunProgram::new(
    composition,
    cycle_count=8,
    run_nonce="root-full-run-" + mode.label(),
  )
  let domain = @clock.DomainId::new(name="root-full-run-" + mode.label())
  let session_id = program.session_id()
  let harness = try! @fixtures.MainDeviceFixtureHarness::new(
    plan~,
    source=full_run_fixture_source(mode),
    domain~,
    current_mac=b"\xc8\xff\xbf\x03\x53\xaf",
    backend_id=full_run_fixture_backend_id(mode),
    session_id~,
  )
  if inject_cyclic_wkc_failure {
    try! harness.inject_fault(CorruptNextLogicalReadWkc)
  }
  let preliminary = try! MoonEcatFullRunOperationBinding::new(
    composition,
    harness.link_session(),
    program,
  )
  let permit = full_run_fixture_permit(preliminary, 10_000_000_000L)
  let permit_digest = permit.digest_hex()
  let authority = @isochronon_provider.EtherCatOutputAuthority::from_host_authority(consume_fn=(
      plan_digest,
      provider_session_digest,
      effects,
    ) => {
      if plan_digest != plan.digest() ||
        provider_session_digest.length() != 64 ||
        effects != composition.operation_contract().effects() {
        raise InvalidProviderOutputAuthority(
          "root full-run authority binding changed",
        )
      }
      if reject_output_authority {
        "invalid-output-authority-receipt"
      } else if mismatch_output_authority {
        full_run_fixture_digest('f')
      } else {
        permit_digest
      }
    },
  )
  let operation = try! MoonEcatFullRunOperationPort::new(
    composition,
    harness.link_session(),
    authority,
    program~,
  )
  let binding = operation.binding()
  let now_ns = harness.now().ns()
  let request = try! binding.verification_request(
    permit,
    now_ns~,
    deadline_ns=9_000_000_000L,
  )
  let log : Array[String] = []
  let entry = @verification_run.VerificationRunApplicationEntry::new(
    clock_port=FullRunFixtureClock::{ now_ns, },
    lease_port=FullRunFixtureLeasePort::{ log, },
    capture_port=FullRunFixtureCapturePort::{ log, },
    environment_port=FullRunFixtureEnvironmentPort::{ log, },
    operation_port=operation,
    persistence_port=@verification_run.InMemoryVerificationPersistence::new(),
    verifier_port=FullRunFixtureVerifierPort::{ log, },
    claim_issuer=@verification_run.NoVerificationClaimIssuer::new(),
  )
  let result = if via_cli {
    try! @verification_run.execute_verification_from_cli(entry, request)
  } else {
    try! @verification_run.VerificationRunEntryPoint::execute(entry, request)
  }
  (result, harness, log)
}

///|
test "full-run operation adapter preserves provider and trace evidence in four modes" {
  for index, mode in [@model.Simulation, Replay, Fault, Native] {
    let (result, harness, log) = full_run_fixture_execute(
      mode,
      via_cli=index % 2 == 1,
    )
    let bundle = result.bundle().unwrap()
    @debug.assert_eq(bundle.terminal(), VerificationCompleted)
    @debug.assert_eq(bundle.failure_stage(), None)
    @debug.assert_eq(result.claims().length(), 0)
    @debug.assert_eq(result.assessments().length(), 9)
    for assessment in result.assessments() {
      @debug.assert_eq(assessment.status(), Incomplete)
    }
    let evidence = bundle.evidence()
    guard evidence.filter(item => {
        item.owner() == "mokomoking2501/MoonECAT/isochronon_provider"
      })
      is [provider] else {
      fail("expected one provider full-run artifact")
    }
    let reopened = try! @isochronon_provider.ProviderMainDeviceEvidenceArtifact::from_canonical_bytes(
      provider.canonical_bytes(),
      expected_digest=provider.digest_hex(),
    )
    @debug.assert_eq(reopened.cycles().length(), 8)
    @debug.assert_eq(reopened.disposition(), "completed")
    @debug.assert_eq(reopened.backend_id(), full_run_fixture_backend_id(mode))
    @debug.assert_eq(reopened.external_evidence_complete(), false)
    @debug.assert_eq(reopened.live_connected(), false)
    @debug.assert_eq(reopened.runtime_verified(), false)
    @debug.assert_eq(reopened.physical_output_verified(), false)
    @debug.assert_eq(reopened.wire_timing_verified(), false)
    @debug.assert_eq(
      evidence.filter(item => item.owner() == "lockwire.trace").length(),
      1,
    )
    @debug.assert_eq(harness.session_state(), SessionTerminal)
    assert_true(log.contains("capture-finish"))
    assert_true(log.contains("lease-release"))
  }
}

///|
test "cyclic provider failure retains P2-010 terminal artifact and abort trace" {
  let (result, harness, log) = full_run_fixture_execute(
    Simulation,
    inject_cyclic_wkc_failure=true,
  )
  let bundle = result.bundle().unwrap()
  @debug.assert_eq(bundle.terminal(), VerificationIncomplete)
  @debug.assert_eq(bundle.failure_stage(), Some(ProviderOperationStage))
  let evidence = bundle.evidence()
  guard evidence.filter(item => {
      item.owner() == "mokomoking2501/MoonECAT/isochronon_provider"
    })
    is [provider] else {
    fail("provider failure artifact was lost")
  }
  let reopened = try! @isochronon_provider.ProviderMainDeviceEvidenceArtifact::from_canonical_bytes(
    provider.canonical_bytes(),
    expected_digest=provider.digest_hex(),
  )
  @debug.assert_eq(reopened.disposition(), "failed")
  @debug.assert_eq(reopened.cleanup_complete(), true)
  @debug.assert_eq(
    evidence.filter(item => item.owner() == "lockwire.trace").length(),
    1,
  )
  @debug.assert_eq(harness.session_state(), SessionTerminal)
  assert_true(log.contains("capture-abort"))
  assert_true(log.contains("lease-release"))
}

///|
test "output authority failure stops provider and aborts LinkSession without inventing a run result" {
  let (result, harness, log) = full_run_fixture_execute(
    Simulation,
    reject_output_authority=true,
  )
  let bundle = result.bundle().unwrap()
  @debug.assert_eq(bundle.terminal(), VerificationIncomplete)
  @debug.assert_eq(bundle.failure_stage(), Some(ProviderOperationStage))
  assert_true(bundle.failure_detail().contains("output"))
  let evidence = bundle.evidence()
  @debug.assert_eq(
    evidence
    .filter(item => {
      item.owner() == @isochronon_provider.isochronon_provider_package_id()
    })
    .length(),
    0,
  )
  @debug.assert_eq(
    evidence.filter(item => item.owner() == "lockwire.trace").length(),
    1,
  )
  @debug.assert_eq(harness.session_state(), SessionTerminal)
  assert_true(log.contains("capture-abort"))
  assert_true(log.contains("lease-release"))
}

///|
test "pre-execute cancellation aborts LinkSession and releases the operation handle" {
  let composition = try! exact_vt_ex_ca20_full_run_project_composition(
    Simulation,
  )
  let plan = composition.network_plan()
  let program = try! MoonEcatFullRunProgram::new(
    composition,
    cycle_count=8,
    run_nonce="root-full-run-pre-execute-cancel",
  )
  let domain = @clock.DomainId::new(name="root-full-run-pre-execute-cancel")
  let harness = try! @fixtures.MainDeviceFixtureHarness::new(
    plan~,
    source=SimulationFixture,
    domain~,
    current_mac=b"\xc8\xff\xbf\x03\x53\xaf",
    backend_id="lockwire.simulation",
    session_id=program.session_id(),
  )
  let binding = try! MoonEcatFullRunOperationBinding::new(
    composition,
    harness.link_session(),
    program,
  )
  let permit = full_run_fixture_permit(binding, 10_000_000_000L)
  let authority = @isochronon_provider.EtherCatOutputAuthority::from_host_authority(consume_fn=(
      _plan_digest,
      _provider_session_digest,
      _effects,
    ) => permit.digest_hex(),
  )
  let operation = try! MoonEcatFullRunOperationPort::new(
    composition,
    harness.link_session(),
    authority,
    program~,
  )
  let now_ns = harness.now().ns()
  let request = try! binding.verification_request(
    permit,
    now_ns~,
    deadline_ns=9_000_000_000L,
  )
  let opened = try! @verification_run.VerificationOperationPort::open_backend(
    operation,
    request,
    @verification_run.VerificationRunLease::new(
      "root-full-run-pre-execute-cancel",
    ),
  )
  let handle = opened.handle().unwrap()
  let step = try! @verification_run.VerificationOperationPort::abort_backend(
    operation, handle,
  )
  @debug.assert_eq(step.failure_detail(), None)
  guard step.artifacts() is [trace] else {
    fail("pre-execute cancellation did not return one trace artifact")
  }
  @debug.assert_eq(trace.owner(), "lockwire.trace")
  @debug.assert_eq(harness.session_state(), SessionTerminal)
  try
    @verification_run.VerificationOperationPort::abort_backend(
      operation, handle,
    )
  catch {
    StageRejected(BackendTerminalStage, detail) =>
      assert_true(detail.contains("unknown"))
    error => fail("unexpected repeated abort error: \{Repr(error)}")
  } noraise {
    _ => fail("released operation handle was accepted twice")
  }
}

///|
test "request substitution is rejected before opening an operation handle" {
  let composition = try! exact_vt_ex_ca20_full_run_project_composition(
    Simulation,
  )
  let plan = composition.network_plan()
  let program = try! MoonEcatFullRunProgram::new(
    composition,
    cycle_count=8,
    run_nonce="root-full-run-request-substitution",
  )
  let domain = @clock.DomainId::new(name="root-full-run-request-substitution")
  let harness = try! @fixtures.MainDeviceFixtureHarness::new(
    plan~,
    source=SimulationFixture,
    domain~,
    current_mac=b"\xc8\xff\xbf\x03\x53\xaf",
    backend_id="lockwire.simulation",
    session_id=program.session_id(),
  )
  let binding = try! MoonEcatFullRunOperationBinding::new(
    composition,
    harness.link_session(),
    program,
  )
  let permit = full_run_fixture_permit(binding, 10_000_000_000L)
  let authority = @isochronon_provider.EtherCatOutputAuthority::from_host_authority(consume_fn=(
      _plan_digest,
      provider_session_digest,
      _effects,
    ) => {
      if provider_session_digest.length() != 64 {
        raise InvalidProviderOutputAuthority(
          "provider session digest is not canonical",
        )
      }
      permit.digest_hex()
    },
  )
  let operation = try! MoonEcatFullRunOperationPort::new(
    composition,
    harness.link_session(),
    authority,
    program~,
  )
  let now_ns = harness.now().ns()
  let request = try! @verification_run.VerificationRunRequest::new(
    session_id=binding.session_id(),
    runnable=binding.runnable(),
    permit~,
    operation_id=binding.operation_id(),
    backend_id=binding.backend_id(),
    resolved_backend_binding_digest=binding.resolved_backend_binding_digest(),
    run_configuration_digest=binding.run_configuration_digest(),
    target_identity=binding.target_identity(),
    verifier_id="foreign.verifier",
    expected_scopes=binding.expected_scopes(),
    effects=binding.effects(),
    now_ns~,
    deadline_ns=9_000_000_000L,
  )
  try
    @verification_run.VerificationOperationPort::open_backend(
      operation,
      request,
      @verification_run.VerificationRunLease::new(
        "root-full-run-request-substitution",
      ),
    )
  catch {
    StageRejected(BackendOpenStage, detail) =>
      assert_true(detail.contains("exact operation binding"))
    error => fail("unexpected request substitution error: \{Repr(error)}")
  } noraise {
    _ => fail("operation port accepted a substituted request")
  }
  @debug.assert_eq(authority.is_consumed(), false)
  @debug.assert_eq(harness.session_state(), SessionRunning)
  harness.finish()
}

///|
test "foreign consumed permit receipt is rejected before provider execution" {
  let composition = try! exact_vt_ex_ca20_full_run_project_composition(
    Simulation,
  )
  let plan = composition.network_plan()
  let program = try! MoonEcatFullRunProgram::new(
    composition,
    cycle_count=8,
    run_nonce="root-full-run-consumed-substitution",
  )
  let domain = @clock.DomainId::new(name="root-full-run-consumed-substitution")
  let harness = try! @fixtures.MainDeviceFixtureHarness::new(
    plan~,
    source=SimulationFixture,
    domain~,
    current_mac=b"\xc8\xff\xbf\x03\x53\xaf",
    backend_id="lockwire.simulation",
    session_id=program.session_id(),
  )
  let binding = try! MoonEcatFullRunOperationBinding::new(
    composition,
    harness.link_session(),
    program,
  )
  let request_permit = full_run_fixture_permit(binding, 10_000_000_000L)
  let foreign_permit = full_run_fixture_permit(binding, 11_000_000_000L)
  assert_true(request_permit.digest_hex() != foreign_permit.digest_hex())
  let authority = @isochronon_provider.EtherCatOutputAuthority::from_host_authority(consume_fn=(
      _plan_digest,
      _provider_session_digest,
      _effects,
    ) => request_permit.digest_hex(),
  )
  let operation = try! MoonEcatFullRunOperationPort::new(
    composition,
    harness.link_session(),
    authority,
    program~,
  )
  let now_ns = harness.now().ns()
  let request = try! binding.verification_request(
    request_permit,
    now_ns~,
    deadline_ns=9_000_000_000L,
  )
  let consumed = try! foreign_permit.consume_for_provider_operation(
    purpose=VerificationRun,
    runnable=binding.runnable(),
    operation_id=binding.operation_id(),
    backend_id=binding.backend_id(),
    resolved_backend_binding_digest=binding.resolved_backend_binding_digest(),
    run_configuration_digest=binding.run_configuration_digest(),
    target_identity=binding.target_identity(),
    effects=binding.effects(),
    now_ns~,
  )
  let opened = try! @verification_run.VerificationOperationPort::open_backend(
    operation,
    request,
    @verification_run.VerificationRunLease::new(
      "root-full-run-consumed-substitution",
    ),
  )
  let handle = opened.handle().unwrap()
  let step = try! @verification_run.VerificationOperationPort::execute(
    operation, request, consumed, handle,
  )
  guard step.failure_detail() is Some(detail) else {
    fail("foreign consumed permit did not fail the provider step")
  }
  assert_true(detail.contains("consumed permit"))
  @debug.assert_eq(step.artifacts().length(), 0)
  @debug.assert_eq(authority.is_consumed(), false)
  @debug.assert_eq(harness.session_state(), SessionRunning)
  let abort = try! @verification_run.VerificationOperationPort::abort_backend(
    operation, handle,
  )
  @debug.assert_eq(abort.failure_detail(), None)
  @debug.assert_eq(abort.artifacts().length(), 1)
  @debug.assert_eq(harness.session_state(), SessionTerminal)
}

///|
test "valid but foreign output authority receipt preserves evidence and fails the permit join" {
  let (result, harness, log) = full_run_fixture_execute(
    Simulation,
    mismatch_output_authority=true,
  )
  let bundle = result.bundle().unwrap()
  @debug.assert_eq(bundle.terminal(), VerificationIncomplete)
  @debug.assert_eq(bundle.failure_stage(), Some(ProviderOperationStage))
  assert_true(bundle.failure_detail().contains("consumed permit"))
  let evidence = bundle.evidence()
  guard evidence.filter(item => {
      item.owner() == @isochronon_provider.isochronon_provider_package_id()
    })
    is [provider] else {
    fail("foreign authority receipt lost the provider artifact")
  }
  let reopened = try! @isochronon_provider.ProviderMainDeviceEvidenceArtifact::from_canonical_bytes(
    provider.canonical_bytes(),
    expected_digest=provider.digest_hex(),
  )
  @debug.assert_eq(reopened.disposition(), "completed")
  @debug.assert_eq(
    reopened.authority_receipt_digest(),
    Some(full_run_fixture_digest('f')),
  )
  @debug.assert_eq(
    evidence.filter(item => item.owner() == "lockwire.trace").length(),
    1,
  )
  @debug.assert_eq(harness.session_state(), SessionTerminal)
  assert_true(log.contains("capture-abort"))
}

///|
test "full-run binding rejects session and mode substitution before permit" {
  let composition = try! exact_vt_ex_ca20_full_run_project_composition(Replay)
  let plan = composition.network_plan()
  let program = try! MoonEcatFullRunProgram::new(
    composition,
    cycle_count=8,
    run_nonce="root-full-run-substitution",
  )
  let domain = @clock.DomainId::new(name="root-full-run-substitution")
  let harness = try! @fixtures.MainDeviceFixtureHarness::new(
    plan~,
    source=SimulationFixture,
    domain~,
    current_mac=b"\xc8\xff\xbf\x03\x53\xaf",
    backend_id="lockwire.replay",
    session_id=program.session_id(),
  )
  try
    MoonEcatFullRunOperationBinding::new(
      composition,
      harness.link_session(),
      program,
    )
  catch {
    InvalidComposition(detail) => assert_true(detail.contains("backend mode"))
    error => fail("unexpected binding substitution error: \{Repr(error)}")
  } noraise {
    _ => fail("replay composition accepted a simulation LinkSession")
  }
  harness.finish()
}

///|
test "full-run program rejects counts outside the exact provider probe budget" {
  let composition = try! exact_vt_ex_ca20_full_run_project_composition(
    Simulation,
  )
  for cycle_count in [7, 9, 1_001] {
    try
      MoonEcatFullRunProgram::new(
        composition,
        cycle_count~,
        run_nonce="root-full-run-cycle-bound",
      )
    catch {
      InvalidComposition(detail) =>
        assert_true(detail.contains("cycle program"))
      error => fail("unexpected cycle binding error: \{Repr(error)}")
    } noraise {
      _ => fail("program accepted a non-exact provider probe cycle count")
    }
  }
}

///|
test "program digest is transitively pinned by session configuration and permit" {
  let composition = try! exact_vt_ex_ca20_full_run_project_composition(
    Simulation,
  )
  let plan = composition.network_plan()
  let program_eight = try! MoonEcatFullRunProgram::new(
    composition,
    cycle_count=8,
    run_nonce="root-full-run-program-pin",
  )
  let program_other = try! MoonEcatFullRunProgram::new(
    composition,
    cycle_count=8,
    run_nonce="root-full-run-program-pin-other",
  )
  assert_true(program_eight.digest_hex() != program_other.digest_hex())
  @debug.assert_eq(
    program_eight.base_coe_probe_digest(),
    composition.base_coe_probe().digest(),
  )
  let reopened = try! MoonEcatFullRunProgram::from_canonical_bytes(
    program_eight.canonical_bytes(),
    composition,
    expected_digest=program_eight.digest_hex(),
  )
  @debug.assert_eq(reopened.digest_hex(), program_eight.digest_hex())
  @debug.assert_eq(reopened.session_id(), program_eight.session_id())
  let tampered = program_eight.canonical_bytes().to_array()
  tampered[tampered.length() - 1] = b'x'
  try
    MoonEcatFullRunProgram::from_canonical_bytes(
      Bytes::from_array(tampered),
      composition,
      expected_digest=program_eight.digest_hex(),
    )
  catch {
    InvalidComposition(detail) => assert_true(detail.contains("not exact"))
    error => fail("unexpected program tamper error: \{Repr(error)}")
  } noraise {
    _ => fail("program canonical tamper was accepted")
  }
  try
    MoonEcatFullRunProgram::from_canonical_bytes(
      program_eight.canonical_bytes(),
      try! exact_vt_ex_ca20_full_run_project_composition(Replay),
      expected_digest=program_eight.digest_hex(),
    )
  catch {
    InvalidComposition(detail) => assert_true(detail.contains("not exact"))
    error => fail("unexpected program composition error: \{Repr(error)}")
  } noraise {
    _ => fail("program canonical bytes reopened under a foreign composition")
  }
  assert_true(program_eight.session_id().contains(program_eight.digest_hex()))
  let domain_eight = @clock.DomainId::new(name="root-full-run-program-eight")
  let harness_eight = try! @fixtures.MainDeviceFixtureHarness::new(
    plan~,
    source=SimulationFixture,
    domain=domain_eight,
    current_mac=b"\xc8\xff\xbf\x03\x53\xaf",
    backend_id="lockwire.simulation",
    session_id=program_eight.session_id(),
  )
  let binding_eight = try! MoonEcatFullRunOperationBinding::new(
    composition,
    harness_eight.link_session(),
    program_eight,
  )
  let permit_eight = full_run_fixture_permit(binding_eight, 10_000_000_000L)
  @debug.assert_eq(binding_eight.program_digest(), program_eight.digest_hex())
  @debug.assert_eq(permit_eight.nonce(), program_eight.session_id())
  try
    MoonEcatFullRunOperationBinding::new(
      composition,
      harness_eight.link_session(),
      program_other,
    )
  catch {
    InvalidComposition(detail) => assert_true(detail.contains("exact program"))
    error => fail("unexpected program substitution error: \{Repr(error)}")
  } noraise {
    _ => fail("session accepted a different bounded cycle program")
  }
  let domain_other = @clock.DomainId::new(name="root-full-run-program-other")
  let harness_other = try! @fixtures.MainDeviceFixtureHarness::new(
    plan~,
    source=SimulationFixture,
    domain=domain_other,
    current_mac=b"\xc8\xff\xbf\x03\x53\xaf",
    backend_id="lockwire.simulation",
    session_id=program_other.session_id(),
  )
  let binding_other = try! MoonEcatFullRunOperationBinding::new(
    composition,
    harness_other.link_session(),
    program_other,
  )
  let permit_other = full_run_fixture_permit(binding_other, 10_000_000_000L)
  assert_true(
    binding_eight.run_configuration_digest() !=
    binding_other.run_configuration_digest(),
  )
  assert_true(permit_eight.digest_hex() != permit_other.digest_hex())
  harness_eight.finish()
  harness_other.finish()
}

///|
test "full-run binding collections and oversized failure detail are defensive and bounded" {
  let composition = try! exact_vt_ex_ca20_full_run_project_composition(
    Simulation,
  )
  let plan = composition.network_plan()
  let program = try! MoonEcatFullRunProgram::new(
    composition,
    cycle_count=8,
    run_nonce="root-full-run-defensive",
  )
  let domain = @clock.DomainId::new(name="root-full-run-defensive")
  let harness = try! @fixtures.MainDeviceFixtureHarness::new(
    plan~,
    source=SimulationFixture,
    domain~,
    current_mac=b"\xc8\xff\xbf\x03\x53\xaf",
    backend_id="lockwire.simulation",
    session_id=program.session_id(),
  )
  let binding = try! MoonEcatFullRunOperationBinding::new(
    composition,
    harness.link_session(),
    program,
  )
  let scopes = binding.expected_scopes()
  let effects = binding.effects()
  scopes.clear()
  effects.clear()
  @debug.assert_eq(binding.expected_scopes().length(), 9)
  @debug.assert_eq(binding.expected_scopes().map(scope => scope.operation()), [
    "cia402.safe-output-effect", "lockwire.windows-npcap.link-io", "moonecat.base-coe",
    "moonecat.cyclic-rxpdo", "moonecat.cyclic-txpdo", "moonecat.cyclic-wkc", "moonecat.dc-register-configuration",
    "moonecat.dc-register-lock", "moonecat.esm-op",
  ])
  @debug.assert_eq(binding.effects().length(), 4)
  let bounded = moonecat_full_run_bounded_failure_detail("x".repeat(5_000))
  assert_true(@utf8.encode(bounded).length() <= 4_096)
  assert_true(bounded.contains("digest="))
  harness.finish()
}
