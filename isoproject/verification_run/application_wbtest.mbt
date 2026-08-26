///|
fn verification_test_digest(char : Char) -> String {
  char.to_string().repeat(64)
}

///|
fn verification_test_policy() -> @isoassurance.AssurancePolicyRef {
  try! @isoassurance.AssurancePolicyRef::new(
    policy_id="policy.live.fixture",
    revision=1,
    digest_hex=verification_test_digest('a'),
  )
}

///|
fn verification_test_runnable() -> @activation.RunnableRevision {
  let project = try! @model.ProjectDocument::new(
    id="verification-project",
    name="Verification Project",
    devices=[try! @model.DeviceNode::new(id="host", label="Host")],
    applications=[try! @model.Application::new(id="app", label="App")],
    deployments=[
      try! @model.ApplicationDeployment::new(
        id="deployment",
        application_id="app",
        device_id="host",
        task_bindings=[
          try! @model.TaskBinding::new(
            id="binding",
            task_config_id="task",
            link_requirement_id="link",
          ),
        ],
      ),
    ],
    timing_requirements=[
      try! @model.TimingRequirement::new(id="timing", period_ns=1_000L),
    ],
    tasks=[
      try! @model.TaskConfig::new(id="task", timing_requirement_id="timing"),
    ],
    link_requirements=[
      try! @model.LinkRequirement::new(
        id="link",
        single_initiator=true,
        bounded_delay=true,
        total_order_delivery=true,
        partition_possible=false,
        clock_sync=@model.Causal,
        max_frame_octets=1518,
      ),
    ],
    dependencies=try! @model.ProjectDependencies::new(),
    run_presets=[
      try! @model.RunPreset::new(
        id="live",
        mode=@model.Native,
        target=@model.NativeHost,
        deployment_ids=["deployment"],
        assurance_policy=verification_test_policy(),
        budget=try! @model.RunBudget::new(
          max_trace_events=128,
          max_frames=64,
          max_frame_octets=1518,
          max_duration_ns=10_000_000_000L,
        ),
      ),
    ],
  )
  let backend = try! @activation.BackendOffer::new(
    backend_id="native.npcap",
    mode=@model.Native,
    target=@model.NativeHost,
    single_initiator=true,
    bounded_delay=true,
    total_order_delivery=true,
    partition_possible=false,
    clock_sync=@model.Causal,
    budget=try! @model.RunBudget::new(
      max_trace_events=256,
      max_frames=128,
      max_frame_octets=2048,
      max_duration_ns=20_000_000_000L,
    ),
  )
  let catalog = try! @activation.ProjectCompilationCatalog::new(
    generation=1L,
    backends=[backend],
    runners=[],
  )
  let activated = try! @activation.activate_project(
    @activation.inspect_project(
      project,
      try! @document.ProjectRevision::new(1L),
      catalog,
      "live",
    ),
  )
  try! @activation.promote_runnable_revision(
    activated,
    try! @activation.RuntimeAvailability::new(
      composition_pin=catalog.pin(),
      backend_ids=[try! @model.backend_id("native.npcap")],
      runner_ids=[],
      service_budget=try! @model.RunBudget::new(
        max_trace_events=256,
        max_frames=128,
        max_frame_octets=2048,
        max_duration_ns=20_000_000_000L,
      ),
    ),
    now_ns=1L,
  )
}

///|
fn verification_test_request(
  nonce? : String = "verification-session-1",
  expires_at_ns? : Int64 = 1_000L,
  now_ns? : Int64 = 100L,
  expected_scopes? : Array[@isoassurance.AssuranceScope] = [
    try! @isoassurance.AssuranceScope::new(
      subject=verification_test_digest('d'),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
    ),
  ],
) -> VerificationRunRequest {
  let runnable = verification_test_runnable()
  let effects = [
    @activation.OpenExternalInterface,
    @activation.TransmitExternalData,
    @activation.MutateVolatileExternalState,
  ]
  let permit = try! @activation.RunPermit::new(
    purpose=@isoassurance.VerificationRun,
    activated_pin=runnable.activated().pin(),
    runnable_digest=runnable.pin().digest_hex(),
    backend_id=try! @model.backend_id("native.npcap"),
    subject=try! @activation.RunPermitSubject::provider_operation(
      "inspect-bus-identity",
    ),
    resolved_backend_binding_digest=verification_test_digest('b'),
    run_configuration_digest=verification_test_digest('c'),
    target_identity="windows-npcap.i226v-2",
    effects~,
    expires_at_ns~,
    nonce~,
  )
  try! VerificationRunRequest::new(
    session_id=nonce,
    runnable~,
    permit~,
    operation_id="inspect-bus-identity",
    backend_id=try! @model.backend_id("native.npcap"),
    resolved_backend_binding_digest=verification_test_digest('b'),
    run_configuration_digest=verification_test_digest('c'),
    target_identity="windows-npcap.i226v-2",
    verifier_id="verifier.fixture",
    expected_scopes~,
    effects~,
    now_ns~,
    deadline_ns=900L,
  )
}

///|
fn verification_test_artifact(owner : String) -> VerificationEvidenceArtifact {
  try! VerificationEvidenceArtifact::new(
    owner~,
    schema_id="fixture.v1",
    canonical_bytes=@utf8.encode(owner + "-evidence"),
  )
}

///|
struct FixedAdmissionClock {
  now_ns : Int64
}

///|
impl VerificationAdmissionClockPort for FixedAdmissionClock with fn now_ns(self) {
  self.now_ns
}

///|
struct AdvancingAdmissionClock {
  instants : Array[Int64]
  mut index : Int
}

///|
impl VerificationAdmissionClockPort for AdvancingAdmissionClock with fn now_ns(
  self,
) {
  if self.index >= self.instants.length() {
    raise AuthorizationRejected("fixture clock exhausted")
  }
  let value = self.instants[self.index]
  self.index = self.index + 1
  value
}

///|
struct ScriptedLeasePort {
  log : Array[String]
  fail_stage : VerificationRunStage?
}

///|
impl VerificationLeasePort for ScriptedLeasePort with fn acquire(self, _request) {
  self.log.push("lease-acquire")
  if self.fail_stage == Some(AdmissionStage) {
    raise StageRejected(AdmissionStage, "injected lease failure")
  }
  VerificationRunLease::new("lease-1")
}

///|
impl VerificationLeasePort for ScriptedLeasePort with fn release(self, _lease) {
  self.log.push("lease-release")
  if self.fail_stage == Some(CaptureFinalizeStage) {
    raise StageRejected(CaptureFinalizeStage, "injected lease cleanup failure")
  }
}

///|
struct ScriptedCapturePort {
  log : Array[String]
  fail_stage : VerificationRunStage?
}

///|
impl VerificationCapturePort for ScriptedCapturePort with fn start(
  self,
  _request,
  _lease,
) {
  self.log.push("capture-start")
  if self.fail_stage == Some(CaptureStartStage) {
    raise StageRejected(CaptureStartStage, "injected capture start failure")
  }
  VerificationCaptureHandle::new("capture-1")
}

///|
impl VerificationCapturePort for ScriptedCapturePort with fn await_ready(
  self,
  _capture,
  _deadline_ns,
) {
  self.log.push("capture-ready")
  if self.fail_stage == Some(CaptureReadyStage) {
    raise StageRejected(CaptureReadyStage, "injected capture ready failure")
  }
}

///|
impl VerificationCapturePort for ScriptedCapturePort with fn finish(
  self,
  _capture,
) {
  self.log.push("capture-finish")
  if self.fail_stage == Some(CaptureFinalizeStage) {
    raise StageRejected(CaptureFinalizeStage, "injected capture finish failure")
  }
  verification_test_artifact("capture")
}

///|
impl VerificationCapturePort for ScriptedCapturePort with fn abort(
  self,
  _capture,
) {
  self.log.push("capture-abort")
  if self.fail_stage == Some(EnvironmentSampleStage) {
    raise StageRejected(
      CaptureFinalizeStage,
      "injected capture cleanup failure",
    )
  }
  Some(verification_test_artifact("partial-capture"))
}

///|
struct ScriptedEnvironmentPort {
  log : Array[String]
  fail_stage : VerificationRunStage?
}

///|
impl VerificationEnvironmentPort for ScriptedEnvironmentPort with fn sample(
  self,
  _request,
  _lease,
) {
  self.log.push("environment-sample")
  if self.fail_stage == Some(EnvironmentSampleStage) {
    raise StageRejected(EnvironmentSampleStage, "injected environment failure")
  }
  verification_test_artifact("environment")
}

///|
struct ScriptedOperationPort {
  log : Array[String]
  fail_stage : VerificationRunStage?
  duplicate_evidence : Bool
  duplicate_terminal_evidence : Bool
}

///|
impl VerificationOperationPort for ScriptedOperationPort with fn open_backend(
  self,
  _request,
  _lease,
) {
  self.log.push("backend-open")
  if self.fail_stage == Some(BackendOpenStage) {
    return VerificationBackendOpenResult::failed(
      [verification_test_artifact("backend-open-partial")],
      detail="injected backend open failure",
    )
  }
  VerificationBackendOpenResult::completed(
    VerificationBackendHandle::new("backend-1"),
  )
}

///|
impl VerificationOperationPort for ScriptedOperationPort with fn execute(
  self,
  _request,
  _consumed,
  _backend,
) {
  self.log.push("provider-operation")
  if self.fail_stage == Some(ProviderOperationStage) {
    return VerificationOperationStepResult::failed(
      if self.duplicate_evidence {
        [
          verification_test_artifact("provider-partial"),
          verification_test_artifact("environment"),
        ]
      } else {
        [verification_test_artifact("provider-partial")]
      },
      detail="injected provider operation failure",
    )
  }
  VerificationOperationStepResult::completed(
    if self.duplicate_evidence {
      [
        verification_test_artifact("provider-sidecar"),
        verification_test_artifact("environment"),
      ]
    } else {
      [
        verification_test_artifact("provider"),
        verification_test_artifact("provider-sidecar"),
      ]
    },
  )
}

///|
impl VerificationOperationPort for ScriptedOperationPort with fn reach_terminal(
  self,
  _backend,
) {
  self.log.push("backend-terminal")
  if self.fail_stage == Some(BackendTerminalStage) {
    return VerificationOperationStepResult::failed(
      [verification_test_artifact("backend-terminal-partial")],
      detail="injected backend terminal failure",
    )
  }
  VerificationOperationStepResult::completed([
    verification_test_artifact(
      if self.duplicate_terminal_evidence {
        "environment"
      } else {
        "backend-terminal"
      },
    ),
  ])
}

///|
impl VerificationOperationPort for ScriptedOperationPort with fn abort_backend(
  self,
  _backend,
) {
  self.log.push("backend-abort")
  if self.fail_stage == Some(ProviderOperationStage) {
    return VerificationOperationStepResult::failed(
      [verification_test_artifact("backend-abort")],
      detail="injected backend cleanup failure",
    )
  }
  VerificationOperationStepResult::completed([
    verification_test_artifact("backend-abort"),
  ])
}

///|
struct ScriptedPersistencePort {
  log : Array[String]
  mut commit_failures_remaining : Int
  bundles : Array[VerificationRunBundle]
  assessments : Array[@isoassurance.AssuranceAssessment]
  claims : Array[@isoassurance.VerificationClaim]
}

///|
fn ScriptedPersistencePort::new(
  log : Array[String],
  commit_failures? : Int = 0,
) -> ScriptedPersistencePort {
  {
    log,
    commit_failures_remaining: commit_failures,
    bundles: [],
    assessments: [],
    claims: [],
  }
}

///|
impl VerificationPersistencePort for ScriptedPersistencePort with fn record_authorization(
  self,
  _authorization,
) {
  self.log.push("authorization")
}

///|
impl VerificationPersistencePort for ScriptedPersistencePort with fn ensure_session_available(
  _self,
  _request,
) {
  ()
}

///|
impl VerificationPersistencePort for ScriptedPersistencePort with fn record_admission(
  self,
  _request,
  _consumed,
  _lease,
) {
  self.log.push("admission-record")
}

///|
impl VerificationPersistencePort for ScriptedPersistencePort with fn commit_bundle(
  self,
  bundle,
) {
  self.log.push("bundle-commit")
  if self.commit_failures_remaining > 0 {
    self.commit_failures_remaining = self.commit_failures_remaining - 1
    raise PersistenceRejected("injected bundle commit failure")
  }
  self.bundles.push(bundle)
}

///|
impl VerificationPersistencePort for ScriptedPersistencePort with fn append_assessment(
  self,
  _bundle,
  assessment,
) {
  self.log.push("assessment-append")
  self.assessments.push(assessment)
}

///|
impl VerificationPersistencePort for ScriptedPersistencePort with fn append_claim(
  self,
  _bundle,
  claim,
) {
  self.log.push("claim-append")
  self.claims.push(claim)
}

///|
struct ScriptedVerifierPort {
  log : Array[String]
  reject : Bool
  status_override : @isoassurance.AssuranceAssessmentStatus?
}

///|
impl VerificationVerifierPort for ScriptedVerifierPort with fn assess(
  self,
  request,
  bundle,
) {
  self.log.push("verifier")
  if self.reject {
    raise VerifierRejected("injected verifier failure")
  }
  request
  .expected_scopes()
  .map(scope => {
    try! @isoassurance.AssuranceAssessment::new(
      status=match self.status_override {
        Some(status) => status
        None =>
          if bundle.terminal() == VerificationCompleted {
            @isoassurance.Passed
          } else {
            @isoassurance.Incomplete
          }
      },
      scope~,
      policy=request.runnable().activated().plan().assurance_policy(),
      verifier_id=request.verifier_id(),
      assessed_at_ns=request.now_ns(),
      artifact_digests=[bundle.digest_hex()],
      detail="scripted independent assessment",
    )
  })
}

///|
enum ScriptedAssessmentBatchMode {
  ExactReversedBatch
  MixedBatch
  MissingBatch
  DuplicateBatch
  ExtraBatch
} derive(Eq, Debug)

///|
struct ScriptedAssessmentBatchVerifier {
  log : Array[String]
  mode : ScriptedAssessmentBatchMode
}

///|
fn scripted_scope_assessment(
  request : VerificationRunRequest,
  bundle : VerificationRunBundle,
  scope : @isoassurance.AssuranceScope,
  status : @isoassurance.AssuranceAssessmentStatus,
) -> @isoassurance.AssuranceAssessment {
  try! @isoassurance.AssuranceAssessment::new(
    status~,
    scope~,
    policy=request.runnable().activated().plan().assurance_policy(),
    verifier_id=request.verifier_id(),
    assessed_at_ns=request.now_ns(),
    artifact_digests=[bundle.digest_hex()],
    detail="scripted bounded scope assessment",
  )
}

///|
impl VerificationVerifierPort for ScriptedAssessmentBatchVerifier with fn assess(
  self,
  request,
  bundle,
) {
  self.log.push("verifier")
  let scopes = request.expected_scopes()
  guard scopes.length() == 2 else {
    raise VerifierRejected("batch fixture requires two expected scopes")
  }
  let first = scripted_scope_assessment(
    request,
    bundle,
    scopes[0],
    @isoassurance.Passed,
  )
  let second = scripted_scope_assessment(
    request,
    bundle,
    scopes[1],
    if self.mode == MixedBatch {
      @isoassurance.Failed
    } else {
      @isoassurance.Passed
    },
  )
  match self.mode {
    ExactReversedBatch | MixedBatch => [second, first]
    MissingBatch => [first]
    DuplicateBatch => [first, first]
    ExtraBatch => {
      let extra = scripted_scope_assessment(
        request,
        bundle,
        try! @isoassurance.AssuranceScope::new(
          subject="unexpected-scope",
          operation="unexpected.operation",
          environment="windows-npcap.i226v-2",
        ),
        @isoassurance.Passed,
      )
      [first, second, extra]
    }
  }
}

///|
struct ScriptedClaimIssuer {
  log : Array[String]
}

///|
impl VerificationClaimIssuerPort for ScriptedClaimIssuer with fn issue(
  self,
  _request,
  _bundle,
  assessment,
) {
  self.log.push("claim-issue")
  let body = try! @isoassurance.VerificationClaimBody::from_passed_assessment(
    assessment~,
    key_id="fixture-key",
    issued_at_ns=assessment.assessed_at_ns(),
    expires_at_ns=assessment.assessed_at_ns() + 100L,
  )
  Some(
    try! @isoassurance.VerificationClaim::new(
      body~,
      signature=Bytes::make(64, b'\x00'),
    ),
  )
}

///|
fn verification_scripted_run(
  request : VerificationRunRequest,
  failure? : VerificationRunStage,
  commit_failures? : Int = 0,
  verifier_reject? : Bool = false,
  duplicate_evidence? : Bool = false,
  duplicate_terminal_evidence? : Bool = false,
  assessment_status? : @isoassurance.AssuranceAssessmentStatus,
  admission_now_ns? : Int64,
) -> (VerificationRunResult, Array[String], ScriptedPersistencePort) {
  let log : Array[String] = []
  let persistence = ScriptedPersistencePort::new(log, commit_failures~)
  let lease : ScriptedLeasePort = { log, fail_stage: failure }
  let capture : ScriptedCapturePort = { log, fail_stage: failure }
  let environment : ScriptedEnvironmentPort = { log, fail_stage: failure }
  let operation : ScriptedOperationPort = {
    log,
    fail_stage: failure,
    duplicate_evidence,
    duplicate_terminal_evidence,
  }
  let verifier : ScriptedVerifierPort = {
    log,
    reject: verifier_reject,
    status_override: assessment_status,
  }
  let issuer : ScriptedClaimIssuer = { log, }
  let result = try! VerificationRunApplication::new().run(
    request,
    clock_port=FixedAdmissionClock::{
      now_ns: admission_now_ns.unwrap_or(request.now_ns()),
    },
    lease_port=lease,
    capture_port=capture,
    environment_port=environment,
    operation_port=operation,
    persistence_port=persistence,
    verifier_port=verifier,
    claim_issuer=issuer,
  )
  (result, log, persistence)
}

///|
fn verification_expect_invalid_operation_step(
  action : () -> Unit raise,
) -> Unit raise {
  try action() catch {
    InvalidVerificationRequest(_) => ()
    error => fail("unexpected step-result error: \{Repr(error)}")
  } noraise {
    _ => fail("invalid operation step result was accepted")
  }
}

///|
fn verification_batch_run(
  request : VerificationRunRequest,
  mode : ScriptedAssessmentBatchMode,
) -> (VerificationRunResult, Array[String], ScriptedPersistencePort) {
  let log : Array[String] = []
  let persistence = ScriptedPersistencePort::new(log)
  let result = try! VerificationRunApplication::new().run(
    request,
    clock_port=FixedAdmissionClock::{ now_ns: request.now_ns() },
    lease_port=ScriptedLeasePort::{ log, fail_stage: None },
    capture_port=ScriptedCapturePort::{ log, fail_stage: None },
    environment_port=ScriptedEnvironmentPort::{ log, fail_stage: None },
    operation_port=ScriptedOperationPort::{
      log,
      fail_stage: None,
      duplicate_evidence: false,
      duplicate_terminal_evidence: false,
    },
    persistence_port=persistence,
    verifier_port=ScriptedAssessmentBatchVerifier::{ log, mode },
    claim_issuer=ScriptedClaimIssuer::{ log, },
  )
  (result, log, persistence)
}

///|
fn[P : VerificationPersistencePort] verification_run_with_persistence(
  request : VerificationRunRequest,
  persistence : P,
) -> VerificationRunResult {
  let log : Array[String] = []
  let lease : ScriptedLeasePort = { log, fail_stage: None }
  let capture : ScriptedCapturePort = { log, fail_stage: None }
  let environment : ScriptedEnvironmentPort = { log, fail_stage: None }
  let operation : ScriptedOperationPort = {
    log,
    fail_stage: None,
    duplicate_evidence: false,
    duplicate_terminal_evidence: false,
  }
  let verifier : ScriptedVerifierPort = {
    log,
    reject: false,
    status_override: None,
  }
  let issuer : ScriptedClaimIssuer = { log, }
  try! VerificationRunApplication::new().run(
    request,
    clock_port=FixedAdmissionClock::{ now_ns: request.now_ns() },
    lease_port=lease,
    capture_port=capture,
    environment_port=environment,
    operation_port=operation,
    persistence_port=persistence,
    verifier_port=verifier,
    claim_issuer=issuer,
  )
}

///|
test "verification application owns fixed success lifecycle and freezes before verifier" {
  let (result, log, persistence) = verification_scripted_run(
    verification_test_request(),
  )
  assert_eq(log, [
    "lease-acquire", "authorization", "admission-record", "capture-start", "environment-sample",
    "capture-ready", "backend-open", "provider-operation", "backend-terminal", "capture-finish",
    "lease-release", "bundle-commit", "verifier", "assessment-append", "claim-issue",
    "claim-append",
  ])
  assert_true(result.authorization().accepted())
  assert_eq(result.bundle().unwrap().terminal(), VerificationCompleted)
  let evidence_owners = result
    .bundle()
    .unwrap()
    .evidence()
    .map(artifact => artifact.owner())
  assert_true(evidence_owners.contains("provider"))
  assert_true(evidence_owners.contains("provider-sidecar"))
  assert_eq(result.assessments()[0].status(), @isoassurance.Passed)
  assert_eq(result.claims().length(), 1)
  assert_eq(persistence.bundles.length(), 1)
  assert_eq(persistence.assessments.length(), 1)
  assert_eq(persistence.claims.length(), 1)
  let reopened = VerificationRunBundleView::from_canonical_bytes(
    result.bundle().unwrap().canonical_bytes(),
  ) catch {
    error => fail("bundle reopen: \{Repr(error)}")
  }
  assert_eq(reopened.digest_hex(), result.bundle().unwrap().digest_hex())
  assert_eq(reopened.scopes(), result.bundle().unwrap().expected_scopes())
  assert_eq(reopened.assurance_policy(), result.assessments()[0].policy())
  assert_eq(
    reopened.stage_records().map(record => record.stage().label()),
    result
    .bundle()
    .unwrap()
    .stage_records()
    .map(record => record.stage().label()),
  )
  let authorization = try! VerificationAuthorizationAuditView::from_canonical_bytes(
    result.authorization().canonical_bytes(),
  )
  assert_eq(authorization.digest_hex(), result.authorization().digest_hex())
  assert_eq(authorization.session_id(), result.authorization().session_id())
  assert_eq(
    authorization.permit_digest(),
    result.authorization().permit_digest(),
  )
  assert_true(authorization.accepted())
}

///|
test "operation step result is bounded unique and defensive" {
  let source = [
    verification_test_artifact("step-a"),
    verification_test_artifact("step-b"),
  ]
  let completed = try! VerificationOperationStepResult::completed(source)
  source.clear()
  assert_eq(completed.artifacts().length(), 2)
  let detached = completed.artifacts()
  detached.clear()
  assert_eq(completed.artifacts().length(), 2)
  assert_true(completed.failure_detail() is None)
  let failed = try! VerificationOperationStepResult::failed(
    [verification_test_artifact("step-partial")],
    detail="provider terminal result retained",
  )
  assert_eq(failed.artifacts().length(), 1)
  assert_eq(failed.failure_detail(), Some("provider terminal result retained"))

  verification_expect_invalid_operation_step(fn() raise {
    ignore(
      VerificationOperationStepResult::completed([
        verification_test_artifact("duplicate-step"),
        verification_test_artifact("duplicate-step"),
      ]),
    )
  })
  verification_expect_invalid_operation_step(fn() raise {
    let values : Array[VerificationEvidenceArtifact] = []
    for index in 0..<17 {
      values.push(
        verification_test_artifact("too-many-step-" + index.to_string()),
      )
    }
    ignore(VerificationOperationStepResult::completed(values))
  })
  verification_expect_invalid_operation_step(fn() raise {
    ignore(VerificationOperationStepResult::failed([], detail=""))
  })
  verification_expect_invalid_operation_step(fn() raise {
    ignore(VerificationOperationStepResult::failed([], detail="x".repeat(4097)))
  })
}

///|
test "persisted bundle view rejects a non-canonical section count" {
  let (result, _, _) = verification_scripted_run(verification_test_request())
  let canonical = result.bundle().unwrap().canonical_bytes()
  let text = try! @utf8.decode(canonical)
  let tampered = @utf8.encode(text.replace(old="1:1", new="2:01"))
  ignore(VerificationRunBundleView::from_canonical_bytes(tampered)) catch {
    InvalidVerificationRequest(_) => return
    _ => fail("unexpected bundle view rejection")
  }
  fail("non-canonical bundle count must be rejected")
}

///|
test "each consumed lifecycle failure commits one incomplete terminal bundle" {
  for
    stage in [
      CaptureStartStage,
      EnvironmentSampleStage,
      CaptureReadyStage,
      BackendOpenStage,
      ProviderOperationStage,
      BackendTerminalStage,
      CaptureFinalizeStage,
    ] {
    let (result, log, persistence) = verification_scripted_run(
      verification_test_request(nonce="session-" + stage.label()),
      failure=stage,
    )
    assert_true(result.authorization().accepted())
    assert_eq(result.bundle().unwrap().terminal(), VerificationIncomplete)
    assert_eq(result.assessments()[0].status(), @isoassurance.Incomplete)
    assert_true(result.claims().is_empty())
    assert_eq(persistence.bundles.length(), 1)
    assert_true(log.contains("bundle-commit"))
    if stage == ProviderOperationStage || stage == BackendTerminalStage {
      assert_true(log.contains("backend-abort"))
    }
    if stage == BackendOpenStage {
      assert_true(
        result
        .bundle()
        .unwrap()
        .evidence()
        .any(artifact => artifact.owner() == "backend-open-partial"),
      )
      assert_false(log.contains("backend-abort"))
    }
    if stage != CaptureStartStage {
      assert_true(log.contains("capture-abort"))
    }
    if stage == ProviderOperationStage {
      let owners = result
        .bundle()
        .unwrap()
        .evidence()
        .map(artifact => artifact.owner())
      assert_true(owners.contains("provider-partial"))
      assert_true(owners.contains("backend-abort"))
      assert_true(owners.contains("partial-capture"))
      assert_true(
        result
        .bundle()
        .unwrap()
        .failure_detail()
        .contains("backend cleanup failed"),
      )
      assert_true(log.contains("capture-abort"))
      assert_true(log.contains("lease-release"))
    }
    if stage == BackendTerminalStage {
      let owners = result
        .bundle()
        .unwrap()
        .evidence()
        .map(artifact => artifact.owner())
      assert_true(owners.contains("provider"))
      assert_true(owners.contains("backend-terminal-partial"))
      assert_true(owners.contains("backend-abort"))
      assert_true(owners.contains("partial-capture"))
    }
    if stage == EnvironmentSampleStage {
      assert_true(
        result
        .bundle()
        .unwrap()
        .failure_detail()
        .contains("capture cleanup failed"),
      )
      assert_true(log.contains("lease-release"))
    }
    if stage == CaptureFinalizeStage {
      assert_true(
        result
        .bundle()
        .unwrap()
        .failure_detail()
        .contains("lease cleanup failed"),
      )
    }
  }
}

///|
test "lease failure stays before permit consumption and records audit only" {
  let request = verification_test_request(nonce="lease-rejected-session")
  let (rejected, log, persistence) = verification_scripted_run(
    request,
    failure=AdmissionStage,
  )
  assert_false(rejected.authorization().accepted())
  assert_false(request.permit.is_consumed())
  assert_true(rejected.bundle() is None)
  assert_eq(log, ["lease-acquire", "authorization"])
  assert_eq(persistence.bundles.length(), 0)
}

///|
test "duplicate evidence address fails the owning stage and freezes incomplete" {
  let (result, _, persistence) = verification_scripted_run(
    verification_test_request(nonce="duplicate-evidence-session"),
    duplicate_evidence=true,
  )
  let bundle = result.bundle().unwrap()
  assert_eq(bundle.terminal(), VerificationIncomplete)
  assert_eq(bundle.failure_stage(), Some(ProviderOperationStage))
  assert_true(bundle.failure_detail().contains("duplicate evidence"))
  assert_true(
    bundle.evidence().any(artifact => artifact.owner() == "provider-sidecar"),
  )
  assert_eq(persistence.bundles.length(), 1)
}

///|
test "duplicate partial evidence does not mask the provider failure" {
  let (result, log, persistence) = verification_scripted_run(
    verification_test_request(nonce="duplicate-provider-failure-session"),
    failure=ProviderOperationStage,
    duplicate_evidence=true,
  )
  let bundle = result.bundle().unwrap()
  assert_eq(bundle.terminal(), VerificationIncomplete)
  assert_eq(bundle.failure_stage(), Some(ProviderOperationStage))
  assert_true(
    bundle.failure_detail().contains("injected provider operation failure"),
  )
  assert_true(bundle.failure_detail().contains("duplicate evidence"))
  assert_true(
    bundle.evidence().any(artifact => artifact.owner() == "provider-partial"),
  )
  assert_true(log.contains("backend-abort"))
  assert_eq(persistence.bundles.length(), 1)
}

///|
test "invalid terminal evidence never aborts an already closed backend" {
  let (result, log, persistence) = verification_scripted_run(
    verification_test_request(nonce="duplicate-terminal-evidence-session"),
    duplicate_terminal_evidence=true,
  )
  let bundle = result.bundle().unwrap()
  assert_eq(bundle.terminal(), VerificationIncomplete)
  assert_eq(bundle.failure_stage(), Some(BackendTerminalStage))
  assert_true(bundle.failure_detail().contains("duplicate evidence"))
  assert_false(log.contains("backend-abort"))
  assert_eq(persistence.bundles.length(), 1)
}

///|
test "failed and untrusted assessments never invoke the optional claim issuer" {
  for status in [@isoassurance.Failed, @isoassurance.Untrusted] {
    let (result, log, persistence) = verification_scripted_run(
      verification_test_request(nonce="assessment-" + status.label()),
      assessment_status=status,
    )
    assert_eq(result.assessments()[0].status(), status)
    assert_true(result.claims().is_empty())
    assert_false(log.contains("claim-issue"))
    assert_eq(persistence.claims.length(), 0)
  }
}

///|
test "verification result collections and canonical bytes are defensive" {
  let (result, _, _) = verification_scripted_run(
    verification_test_request(nonce="defensive-copy-session"),
  )
  let bundle = result.bundle().unwrap()
  let evidence = bundle.evidence()
  let evidence_count = evidence.length()
  evidence.clear()
  assert_eq(bundle.evidence().length(), evidence_count)
  let records = bundle.stage_records()
  let record_count = records.length()
  records.clear()
  assert_eq(bundle.stage_records().length(), record_count)
  let canonical = bundle.canonical_bytes().to_array()
  let first = canonical[0]
  canonical[0] = b'X'
  assert_eq(bundle.canonical_bytes()[0], first)
  let assessments = result.assessments()
  assessments.clear()
  assert_eq(result.assessments().length(), 1)
  let claims = result.claims()
  claims.clear()
  assert_eq(result.claims().length(), 1)
  let claim_signature = result.claims()[0].signature().to_array()
  claim_signature[0] = b'X'
  assert_eq(result.claims()[0].signature()[0], b'\x00')
}

///|
test "authorization rejection records audit only and permit replay stays rejected" {
  let expired = verification_test_request(
    nonce="expired-session",
    expires_at_ns=100L,
    now_ns=100L,
  )
  let (rejected, log, persistence) = verification_scripted_run(expired)
  assert_false(rejected.authorization().accepted())
  assert_true(rejected.bundle() is None)
  assert_eq(log, ["authorization"])
  assert_eq(persistence.bundles.length(), 0)

  let request = verification_test_request(nonce="one-time-session")
  let (first, _, _) = verification_scripted_run(request)
  assert_true(first.authorization().accepted())
  let (second, replay_log, replay_persistence) = verification_scripted_run(
    request,
  )
  assert_false(second.authorization().accepted())
  assert_eq(replay_log, ["authorization"])
  assert_eq(replay_persistence.bundles.length(), 0)
}

///|
test "trusted admission clock rejects a stale caller timestamp before lease" {
  let stale = verification_test_request(
    nonce="stale-request-time-session",
    expires_at_ns=150L,
    now_ns=100L,
  )
  let (rejected, log, persistence) = verification_scripted_run(
    stale,
    admission_now_ns=200L,
  )
  assert_false(rejected.authorization().accepted())
  assert_false(stale.permit.is_consumed())
  assert_eq(log, ["authorization"])
  assert_eq(persistence.bundles.length(), 0)
}

///|
test "permit remains reusable when the deadline expires while acquiring lease" {
  let request = verification_test_request(nonce="lease-expiry-session")
  let log : Array[String] = []
  let persistence = ScriptedPersistencePort::new(log)
  let result = try! VerificationRunApplication::new().run(
    request,
    clock_port=AdvancingAdmissionClock::{
      instants: [100L, request.deadline_ns()],
      index: 0,
    },
    lease_port=ScriptedLeasePort::{ log, fail_stage: None },
    capture_port=ScriptedCapturePort::{ log, fail_stage: None },
    environment_port=ScriptedEnvironmentPort::{ log, fail_stage: None },
    operation_port=ScriptedOperationPort::{
      log,
      fail_stage: None,
      duplicate_evidence: false,
      duplicate_terminal_evidence: false,
    },
    persistence_port=persistence,
    verifier_port=ScriptedVerifierPort::{
      log,
      reject: false,
      status_override: None,
    },
    claim_issuer=ScriptedClaimIssuer::{ log, },
  )
  assert_false(result.authorization().accepted())
  assert_false(request.permit.is_consumed())
  assert_eq(log, ["lease-acquire", "lease-release", "authorization"])
  assert_eq(persistence.bundles.length(), 0)
}

///|
test "failed first bundle commit retries only as incomplete" {
  let (result, log, persistence) = verification_scripted_run(
    verification_test_request(nonce="commit-failure-session"),
    commit_failures=1,
  )
  assert_eq(result.bundle().unwrap().terminal(), VerificationIncomplete)
  assert_eq(log.filter(item => item == "bundle-commit").length(), 2)
  assert_eq(persistence.bundles.length(), 1)
  assert_eq(persistence.bundles[0].terminal(), VerificationIncomplete)
  assert_eq(persistence.assessments[0].status(), @isoassurance.Incomplete)
}

///|
test "verifier rejection appends incomplete assessment without rewriting frozen bundle" {
  let (result, _, persistence) = verification_scripted_run(
    verification_test_request(nonce="verifier-failure-session"),
    verifier_reject=true,
  )
  assert_eq(result.bundle().unwrap().terminal(), VerificationCompleted)
  assert_eq(result.assessments()[0].status(), @isoassurance.Incomplete)
  assert_true(result.claims().is_empty())
  assert_eq(persistence.bundles.length(), 1)
  assert_eq(persistence.assessments.length(), 1)
}

///|
test "one frozen bundle preserves a bounded declaration-order-independent scope set" {
  let link_scope = try! @isoassurance.AssuranceScope::new(
    subject=verification_test_digest('e'),
    operation="lockwire.windows-npcap.link-io",
    environment="windows-npcap.i226v-2",
  )
  let identity_scope = try! @isoassurance.AssuranceScope::new(
    subject=verification_test_digest('d'),
    operation="moonecat.inspect-bus-identity",
    environment="windows-npcap.i226v-2",
  )
  let declared = [link_scope, identity_scope]
  let request = verification_test_request(
    nonce="two-scope-exact-session",
    expected_scopes=declared,
  )
  declared.clear()
  assert_eq(request.expected_scopes(), [identity_scope, link_scope])
  let (result, log, persistence) = verification_batch_run(
    request,
    ExactReversedBatch,
  )
  let bundle = result.bundle().unwrap()
  assert_eq(bundle.expected_scopes(), [identity_scope, link_scope])
  let bundle_scopes = bundle.expected_scopes()
  bundle_scopes.clear()
  assert_eq(bundle.expected_scopes().length(), 2)
  assert_eq(result.assessments().map(value => value.scope()), [
    identity_scope, link_scope,
  ])
  assert_eq(result.claims().length(), 2)
  assert_eq(persistence.assessments.length(), 2)
  assert_eq(persistence.claims.length(), 2)
  assert_eq(log.filter(item => item == "assessment-append").length(), 2)
  assert_eq(log.filter(item => item == "claim-issue").length(), 2)
  assert_eq(log.filter(item => item == "claim-append").length(), 2)
}

///|
test "mixed atomic assessments issue a claim only for the passed scope" {
  let request = verification_test_request(nonce="two-scope-mixed-session", expected_scopes=[
    try! @isoassurance.AssuranceScope::new(
      subject=verification_test_digest('e'),
      operation="lockwire.windows-npcap.link-io",
      environment="windows-npcap.i226v-2",
    ),
    try! @isoassurance.AssuranceScope::new(
      subject=verification_test_digest('d'),
      operation="moonecat.inspect-bus-identity",
      environment="windows-npcap.i226v-2",
    ),
  ])
  let (result, log, persistence) = verification_batch_run(request, MixedBatch)
  assert_eq(result.assessments().map(value => value.status()), [
    @isoassurance.Passed,
    @isoassurance.Failed,
  ])
  assert_eq(result.claims().length(), 1)
  assert_eq(result.claims()[0].body().scope(), result.assessments()[0].scope())
  assert_eq(persistence.assessments.length(), 2)
  assert_eq(persistence.claims.length(), 1)
  assert_eq(log.filter(item => item == "claim-issue").length(), 1)
}

///|
test "missing duplicate and extra verifier scopes fail closed as per-scope incomplete" {
  for index, mode in [MissingBatch, DuplicateBatch, ExtraBatch] {
    let request = verification_test_request(
      nonce="invalid-scope-batch-" + index.to_string(),
      expected_scopes=[
        try! @isoassurance.AssuranceScope::new(
          subject=verification_test_digest('e'),
          operation="lockwire.windows-npcap.link-io",
          environment="windows-npcap.i226v-2",
        ),
        try! @isoassurance.AssuranceScope::new(
          subject=verification_test_digest('d'),
          operation="moonecat.inspect-bus-identity",
          environment="windows-npcap.i226v-2",
        ),
      ],
    )
    let (result, log, persistence) = verification_batch_run(request, mode)
    assert_eq(result.bundle().unwrap().terminal(), VerificationCompleted)
    assert_eq(result.assessments().length(), 2)
    assert_true(
      result
      .assessments()
      .all(value => value.status() == @isoassurance.Incomplete),
    )
    assert_true(result.claims().is_empty())
    assert_eq(persistence.assessments.length(), 2)
    assert_eq(persistence.claims.length(), 0)
    assert_false(log.contains("claim-issue"))
  }
}

///|
test "request binds durable session key to one-time permit nonce" {
  let runnable = verification_test_runnable()
  let permit = try! @activation.RunPermit::new(
    purpose=@isoassurance.VerificationRun,
    activated_pin=runnable.activated().pin(),
    runnable_digest=runnable.pin().digest_hex(),
    backend_id=try! @model.backend_id("native.npcap"),
    subject=try! @activation.RunPermitSubject::provider_operation(
      "inspect-bus-identity",
    ),
    resolved_backend_binding_digest=verification_test_digest('b'),
    run_configuration_digest=verification_test_digest('c'),
    target_identity="windows-npcap.i226v-2",
    effects=[@activation.OpenExternalInterface],
    expires_at_ns=1_000L,
    nonce="permit-nonce",
  )
  try
    VerificationRunRequest::new(
      session_id="different-session",
      runnable~,
      permit~,
      operation_id="inspect-bus-identity",
      backend_id=try! @model.backend_id("native.npcap"),
      resolved_backend_binding_digest=verification_test_digest('b'),
      run_configuration_digest=verification_test_digest('c'),
      target_identity="windows-npcap.i226v-2",
      verifier_id="verifier.fixture",
      expected_scopes=[
        try! @isoassurance.AssuranceScope::new(
          subject=verification_test_digest('d'),
          operation="moonecat.inspect-bus-identity",
          environment="windows-npcap.i226v-2",
        ),
      ],
      effects=[@activation.OpenExternalInterface],
      now_ns=100L,
      deadline_ns=900L,
    )
  catch {
    InvalidVerificationRequest(_) => ()
    error => fail("unexpected session binding error: \{Repr(error)}")
  } noraise {
    _ => fail("request accepted a session different from permit nonce")
  }
}

///|
test "request rejects duplicate and over-limit expected scope sets" {
  let original = verification_test_request(nonce="scope-request-template")
  let scope = original.expected_scopes()[0]
  try
    VerificationRunRequest::new(
      session_id=original.session_id(),
      runnable=original.runnable(),
      permit=original.permit,
      operation_id=original.operation_id(),
      backend_id=original.backend_id(),
      resolved_backend_binding_digest=original.resolved_backend_binding_digest(),
      run_configuration_digest=original.run_configuration_digest(),
      target_identity=original.target_identity(),
      verifier_id=original.verifier_id(),
      expected_scopes=[scope, scope],
      effects=original.effects(),
      now_ns=original.now_ns(),
      deadline_ns=original.deadline_ns(),
    )
  catch {
    InvalidVerificationRequest(_) => ()
    error => fail("unexpected duplicate scope error: \{Repr(error)}")
  } noraise {
    _ => fail("request accepted duplicate expected scopes")
  }
  let too_many : Array[@isoassurance.AssuranceScope] = []
  for index in 0..<17 {
    let suffix = if index < 10 {
      "0" + index.to_string()
    } else {
      index.to_string()
    }
    too_many.push(
      try! @isoassurance.AssuranceScope::new(
        subject="0".repeat(62) + suffix,
        operation="scope.operation",
        environment="windows-npcap.i226v-2",
      ),
    )
  }
  try
    VerificationRunRequest::new(
      session_id=original.session_id(),
      runnable=original.runnable(),
      permit=original.permit,
      operation_id=original.operation_id(),
      backend_id=original.backend_id(),
      resolved_backend_binding_digest=original.resolved_backend_binding_digest(),
      run_configuration_digest=original.run_configuration_digest(),
      target_identity=original.target_identity(),
      verifier_id=original.verifier_id(),
      expected_scopes=too_many,
      effects=original.effects(),
      now_ns=original.now_ns(),
      deadline_ns=original.deadline_ns(),
    )
  catch {
    InvalidVerificationRequest(_) => ()
    error => fail("unexpected over-limit scope error: \{Repr(error)}")
  } noraise {
    _ => fail("request accepted more than sixteen expected scopes")
  }
}

///|
test "in-memory adapter closes journal and stores the complete claim graph" {
  let persistence = InMemoryVerificationPersistence::new()
  let result = verification_run_with_persistence(
    verification_test_request(nonce="memory-storage-session"),
    persistence,
  )
  let bundle = result.bundle().unwrap()
  let assessment = result.assessments()[0]
  let claim = result.claims()[0]
  let entries = try! persistence.journal_entries("memory-storage-session")
  assert_eq(entries.length(), 2)
  assert_false(entries[0].is_terminal())
  assert_true(entries[1].is_terminal())
  assert_eq(
    try! persistence.artifact(bundle.digest_hex()).unwrap().kind(),
    @storage.RunArtifactNode,
  )
  assert_eq(
    try! persistence.artifact(assessment.digest_hex()).unwrap().kind(),
    @storage.AssuranceAssessmentNode,
  )
  assert_eq(
    try! persistence.artifact(claim.digest_hex()).unwrap().kind(),
    @storage.VerificationClaimNode,
  )
  let reachable = try! persistence
    .resolve_claim_graph(claim.digest_hex())
    .reachable_digests()
  assert_true(reachable.contains(bundle.digest_hex()))
  assert_true(reachable.contains(bundle.authorization_digest()))
  for artifact in bundle.evidence() {
    assert_true(reachable.contains(artifact.digest_hex()))
  }
}

///|
test "basic filesystem adapter survives reboot with one terminal bundle" {
  let filesystem = @storage.MemoryStorageFileSystem::new()
  let persistence = FileVerificationPersistence::new(
    @storage.FileStorage::new(filesystem),
  )
  let result = verification_run_with_persistence(
    verification_test_request(nonce="file-storage-session"),
    persistence,
  )
  let bundle = result.bundle().unwrap()
  let claim = result.claims()[0]
  let reopened = FileVerificationPersistence::new(
    @storage.FileStorage::new(filesystem.reboot()),
  )
  let entries = try! reopened.journal_entries("file-storage-session")
  assert_eq(entries.length(), 2)
  assert_true(entries[1].is_terminal())
  assert_eq(
    try! reopened.artifact(bundle.digest_hex()).unwrap().canonical_payload(),
    bundle.canonical_bytes(),
  )
  assert_true(
    (try! reopened.resolve_claim_graph(claim.digest_hex()))
    .reachable_digests()
    .contains(bundle.digest_hex()),
  )
}

///|
test "reopened file storage rejects a recreated permit nonce before lease and consumption" {
  let filesystem = @storage.MemoryStorageFileSystem::new()
  let first_persistence = FileVerificationPersistence::new(
    @storage.FileStorage::new(filesystem),
  )
  ignore(
    verification_run_with_persistence(
      verification_test_request(nonce="durable-replay-session"),
      first_persistence,
    ),
  )
  let reopened = FileVerificationPersistence::new(
    @storage.FileStorage::new(filesystem.reboot()),
  )
  let replay_request = verification_test_request(nonce="durable-replay-session")
  let log : Array[String] = []
  let replay = try! VerificationRunApplication::new().run(
    replay_request,
    clock_port=FixedAdmissionClock::{ now_ns: 100L },
    lease_port=ScriptedLeasePort::{ log, fail_stage: None },
    capture_port=ScriptedCapturePort::{ log, fail_stage: None },
    environment_port=ScriptedEnvironmentPort::{ log, fail_stage: None },
    operation_port=ScriptedOperationPort::{
      log,
      fail_stage: None,
      duplicate_evidence: false,
      duplicate_terminal_evidence: false,
    },
    persistence_port=reopened,
    verifier_port=ScriptedVerifierPort::{
      log,
      reject: false,
      status_override: None,
    },
    claim_issuer=ScriptedClaimIssuer::{ log, },
  )
  assert_false(replay.authorization().accepted())
  assert_true(replay.bundle() is None)
  assert_false(replay_request.permit.is_consumed())
  assert_false(log.contains("lease-acquire"))
  assert_eq(try! reopened.journal_entries("durable-replay-session").length(), 2)
}

///|
test "CLI adapter executes the same application entry point" {
  let log : Array[String] = []
  let persistence = ScriptedPersistencePort::new(log)
  let entry = VerificationRunApplicationEntry::new(
    clock_port=FixedAdmissionClock::{ now_ns: 100L },
    lease_port=ScriptedLeasePort::{ log, fail_stage: None },
    capture_port=ScriptedCapturePort::{ log, fail_stage: None },
    environment_port=ScriptedEnvironmentPort::{ log, fail_stage: None },
    operation_port=ScriptedOperationPort::{
      log,
      fail_stage: None,
      duplicate_evidence: false,
      duplicate_terminal_evidence: false,
    },
    persistence_port=persistence,
    verifier_port=ScriptedVerifierPort::{
      log,
      reject: false,
      status_override: None,
    },
    claim_issuer=ScriptedClaimIssuer::{ log, },
  )
  let result = try! execute_verification_from_cli(
    entry,
    verification_test_request(nonce="cli-entry-session"),
  )
  assert_eq(result.bundle().unwrap().terminal(), VerificationCompleted)
  assert_eq(log[0], "lease-acquire")
  assert_eq(log[1], "authorization")
  assert_true(log.contains("provider-operation"))
  assert_true(log.contains("verifier"))
}
