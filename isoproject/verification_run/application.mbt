///|
pub struct VerificationRunLease {
  priv identity : String
}

///|
pub fn VerificationRunLease::new(
  identity : String,
) -> VerificationRunLease raise VerificationRunError {
  if !verification_identity_valid(identity) {
    raise InvalidVerificationRequest("verification lease identity is invalid")
  }
  { identity, }
}

///|
pub fn VerificationRunLease::identity(self : VerificationRunLease) -> String {
  self.identity
}

///|
pub struct VerificationCaptureHandle {
  priv identity : String
}

///|
pub fn VerificationCaptureHandle::new(
  identity : String,
) -> VerificationCaptureHandle raise VerificationRunError {
  if !verification_identity_valid(identity) {
    raise InvalidVerificationRequest("verification capture identity is invalid")
  }
  { identity, }
}

///|
pub fn VerificationCaptureHandle::identity(
  self : VerificationCaptureHandle,
) -> String {
  self.identity
}

///|
pub struct VerificationBackendHandle {
  priv identity : String
}

///|
pub fn VerificationBackendHandle::new(
  identity : String,
) -> VerificationBackendHandle raise VerificationRunError {
  if !verification_identity_valid(identity) {
    raise InvalidVerificationRequest("verification backend identity is invalid")
  }
  { identity, }
}

///|
pub fn VerificationBackendHandle::identity(
  self : VerificationBackendHandle,
) -> String {
  self.identity
}

///|
/// Supplies the admission instant from the composition-owned clock. Request
/// payload time is evidence context and never authorizes an unexpired permit.
pub(open) trait VerificationAdmissionClockPort {
  fn now_ns(Self) -> Int64 raise VerificationRunError
}

///|
/// Owns the cooperative run/interface lease. Implementations must make
/// acquire/release idempotent for one session and must not open the interface.
pub(open) trait VerificationLeasePort {
  fn acquire(Self, VerificationRunRequest) -> VerificationRunLease raise VerificationRunError
  fn release(Self, VerificationRunLease) -> Unit raise VerificationRunError
}

///|
/// Owns independent packet capture lifecycle, not protocol decoding.
pub(open) trait VerificationCapturePort {
  fn start(Self, VerificationRunRequest, VerificationRunLease) -> VerificationCaptureHandle raise VerificationRunError
  fn await_ready(Self, VerificationCaptureHandle, Int64) -> Unit raise VerificationRunError
  fn finish(Self, VerificationCaptureHandle) -> VerificationEvidenceArtifact raise VerificationRunError
  fn abort(Self, VerificationCaptureHandle) -> VerificationEvidenceArtifact? raise VerificationRunError
}

///|
/// Samples immutable host/tool/interface facts after capture starts.
pub(open) trait VerificationEnvironmentPort {
  fn sample(Self, VerificationRunRequest, VerificationRunLease) -> VerificationEvidenceArtifact raise VerificationRunError
}

///|
/// Bounded evidence returned atomically with one operation lifecycle step.
/// A failed execute or terminal step retains all evidence produced before the
/// failure while the application still owns cleanup and bundle disposition.
pub struct VerificationOperationStepResult {
  priv artifacts : Array[VerificationEvidenceArtifact]
  priv failure_detail : String?
}

///|
fn VerificationOperationStepResult::make(
  artifacts : Array[VerificationEvidenceArtifact],
  failure_detail : String?,
) -> VerificationOperationStepResult raise VerificationRunError {
  if artifacts.length() > 16 ||
    Set::Set(artifacts.map(value => value.digest_hex())).length() !=
    artifacts.length() ||
    failure_detail
    .map(value => value.is_empty() || @utf8.encode(value).length() > 4096)
    .unwrap_or(false) {
    raise InvalidVerificationRequest(
      "verification operation step result is invalid or unbounded",
    )
  }
  { artifacts: artifacts.copy(), failure_detail }
}

///|
pub fn VerificationOperationStepResult::completed(
  artifacts : Array[VerificationEvidenceArtifact],
) -> VerificationOperationStepResult raise VerificationRunError {
  VerificationOperationStepResult::make(artifacts, None)
}

///|
pub fn VerificationOperationStepResult::failed(
  artifacts : Array[VerificationEvidenceArtifact],
  detail~ : String,
) -> VerificationOperationStepResult raise VerificationRunError {
  VerificationOperationStepResult::make(artifacts, Some(detail))
}

///|
pub fn VerificationOperationStepResult::artifacts(
  self : VerificationOperationStepResult,
) -> Array[VerificationEvidenceArtifact] {
  self.artifacts.copy()
}

///|
pub fn VerificationOperationStepResult::failure_detail(
  self : VerificationOperationStepResult,
) -> String? {
  self.failure_detail
}

///|
/// Evidence-preserving backend-open result. A completed result transfers one
/// handle to the application; a failed result transfers no handle but retains
/// every bounded artifact produced before the open failure.
pub struct VerificationBackendOpenResult {
  priv handle : VerificationBackendHandle?
  priv step : VerificationOperationStepResult
}

///|
pub fn VerificationBackendOpenResult::completed(
  handle : VerificationBackendHandle,
  artifacts? : Array[VerificationEvidenceArtifact] = [],
) -> VerificationBackendOpenResult raise VerificationRunError {
  {
    handle: Some(handle),
    step: VerificationOperationStepResult::completed(artifacts),
  }
}

///|
pub fn VerificationBackendOpenResult::failed(
  artifacts : Array[VerificationEvidenceArtifact],
  detail~ : String,
) -> VerificationBackendOpenResult raise VerificationRunError {
  {
    handle: None,
    step: VerificationOperationStepResult::failed(artifacts, detail~),
  }
}

///|
pub fn VerificationBackendOpenResult::handle(
  self : VerificationBackendOpenResult,
) -> VerificationBackendHandle? {
  self.handle
}

///|
pub fn VerificationBackendOpenResult::artifacts(
  self : VerificationBackendOpenResult,
) -> Array[VerificationEvidenceArtifact] {
  self.step.artifacts()
}

///|
pub fn VerificationBackendOpenResult::failure_detail(
  self : VerificationBackendOpenResult,
) -> String? {
  self.step.failure_detail()
}

///|
fn VerificationBackendOpenResult::step_result(
  self : VerificationBackendOpenResult,
) -> VerificationOperationStepResult {
  self.step
}

///|
/// Bridges one selected provider operation. The application owns permit,
/// capture, backend lifecycle, persistence and assurance policy. Once a step
/// has produced evidence, the port must return a failed open/step result instead
/// of raising and discarding it. A failed execute or reach-terminal result keeps
/// the handle abortable; abort returns only after relinquishing handle ownership.
pub(open) trait VerificationOperationPort {
  fn open_backend(Self, VerificationRunRequest, VerificationRunLease) -> VerificationBackendOpenResult raise VerificationRunError
  fn execute(
    Self,
    VerificationRunRequest,
    @activation.ConsumedRunPermit,
    VerificationBackendHandle,
  ) -> VerificationOperationStepResult raise VerificationRunError
  fn reach_terminal(Self, VerificationBackendHandle) -> VerificationOperationStepResult raise VerificationRunError
  /// Returning from abort transfers terminal ownership back to the
  /// application even when the result reports cleanup failure.
  fn abort_backend(Self, VerificationBackendHandle) -> VerificationOperationStepResult raise VerificationRunError
}

///|
/// Adapts the existing RunJournalStore and ArtifactStore truth. An error from
/// commit_bundle means the bundle was not made visible, so the application may
/// retry exactly once with an Incomplete terminal bundle.
pub(open) trait VerificationPersistencePort {
  /// Read-only replay gate. A durable session with the permit nonce must be
  /// rejected before lease acquisition and permit consumption.
  fn ensure_session_available(Self, VerificationRunRequest) -> Unit raise VerificationRunError
  fn record_authorization(Self, VerificationAuthorizationAudit) -> Unit raise VerificationRunError
  fn record_admission(
    Self,
    VerificationRunRequest,
    @activation.ConsumedRunPermit,
    VerificationRunLease,
  ) -> Unit raise VerificationRunError
  fn commit_bundle(Self, VerificationRunBundle) -> Unit raise VerificationRunError
  fn append_assessment(
    Self,
    VerificationRunBundle,
    @isoassurance.AssuranceAssessment,
  ) -> Unit raise VerificationRunError
  fn append_claim(Self, VerificationRunBundle, @isoassurance.VerificationClaim) -> Unit raise VerificationRunError
}

///|
pub(open) trait VerificationVerifierPort {
  fn assess(Self, VerificationRunRequest, VerificationRunBundle) -> Array[
    @isoassurance.AssuranceAssessment,
  ] raise VerificationRunError
}

///|
pub(open) trait VerificationClaimIssuerPort {
  fn issue(
    Self,
    VerificationRunRequest,
    VerificationRunBundle,
    @isoassurance.AssuranceAssessment,
  ) -> @isoassurance.VerificationClaim? raise VerificationRunError
}

///|
pub struct NoVerificationClaimIssuer {
  priv marker : Unit
}

///|
pub fn NoVerificationClaimIssuer::new() -> NoVerificationClaimIssuer {
  { marker: () }
}

///|
pub impl VerificationClaimIssuerPort for NoVerificationClaimIssuer with fn issue(
  self,
  _request,
  _bundle,
  _assessment,
) {
  let _ = self.marker
  None
}

///|
pub struct VerificationRunApplication {
  priv marker : Unit
}

///|
pub fn VerificationRunApplication::new() -> VerificationRunApplication {
  { marker: () }
}

///|
pub fn[
  T : VerificationAdmissionClockPort,
  L : VerificationLeasePort,
  C : VerificationCapturePort,
  E : VerificationEnvironmentPort,
  O : VerificationOperationPort,
  P : VerificationPersistencePort,
  V : VerificationVerifierPort,
  I : VerificationClaimIssuerPort,
] VerificationRunApplication::run(
  self : VerificationRunApplication,
  request : VerificationRunRequest,
  clock_port~ : T,
  lease_port~ : L,
  capture_port~ : C,
  environment_port~ : E,
  operation_port~ : O,
  persistence_port~ : P,
  verifier_port~ : V,
  claim_issuer~ : I,
) -> VerificationRunResult raise VerificationRunError {
  let _ = self.marker
  let admission_now_ns = VerificationAdmissionClockPort::now_ns(clock_port) catch {
    error => {
      let authorization = VerificationAuthorizationAudit::new(
        request,
        false,
        "admission clock: \{Repr(error)}",
      )
      VerificationPersistencePort::record_authorization(
        persistence_port, authorization,
      ) catch {
        persistence_error =>
          raise PersistenceRejected("\{Repr(persistence_error)}")
      }
      return VerificationRunResult::make(authorization, None, [], [])
    }
  }
  let admission_error = if admission_now_ns < 0L {
    Some("admission clock returned a negative instant")
  } else if admission_now_ns >= request.deadline_ns() {
    Some("verification application deadline expired before admission")
  } else {
    None
  }
  match admission_error {
    Some(detail) => {
      let authorization = VerificationAuthorizationAudit::new(
        request, false, detail,
      )
      VerificationPersistencePort::record_authorization(
        persistence_port, authorization,
      ) catch {
        persistence_error =>
          raise PersistenceRejected("\{Repr(persistence_error)}")
      }
      return VerificationRunResult::make(authorization, None, [], [])
    }
    None => ()
  }
  request.validate_permit(admission_now_ns) catch {
    error => {
      let authorization = VerificationAuthorizationAudit::new(
        request,
        false,
        "\{Repr(error)}",
      )
      VerificationPersistencePort::record_authorization(
        persistence_port, authorization,
      ) catch {
        persistence_error =>
          raise PersistenceRejected("\{Repr(persistence_error)}")
      }
      return VerificationRunResult::make(authorization, None, [], [])
    }
  }
  VerificationPersistencePort::ensure_session_available(
    persistence_port, request,
  ) catch {
    error => {
      let authorization = VerificationAuthorizationAudit::new(
        request,
        false,
        "session-replay-before-permit: \{Repr(error)}",
      )
      VerificationPersistencePort::record_authorization(
        persistence_port, authorization,
      ) catch {
        persistence_error =>
          raise PersistenceRejected("\{Repr(persistence_error)}")
      }
      return VerificationRunResult::make(authorization, None, [], [])
    }
  }
  let acquired = VerificationLeasePort::acquire(lease_port, request) catch {
    error => {
      let authorization = VerificationAuthorizationAudit::new(
        request,
        false,
        "lease-unavailable-before-permit: \{Repr(error)}",
      )
      VerificationPersistencePort::record_authorization(
        persistence_port, authorization,
      ) catch {
        persistence_error =>
          raise PersistenceRejected("\{Repr(persistence_error)}")
      }
      return VerificationRunResult::make(authorization, None, [], [])
    }
  }
  let consume_now_ns = VerificationAdmissionClockPort::now_ns(clock_port) catch {
    error =>
      return verification_reject_after_lease(
        request,
        acquired,
        lease_port,
        persistence_port,
        "admission clock after lease: \{Repr(error)}",
      )
  }
  if consume_now_ns < 0L || consume_now_ns >= request.deadline_ns() {
    return verification_reject_after_lease(
      request, acquired, lease_port, persistence_port, "verification application deadline expired while acquiring lease",
    )
  }
  VerificationPersistencePort::ensure_session_available(
    persistence_port, request,
  ) catch {
    error =>
      return verification_reject_after_lease(
        request,
        acquired,
        lease_port,
        persistence_port,
        "session-replay-after-lease-before-permit: \{Repr(error)}",
      )
  }
  let consumed = request.consume_permit(consume_now_ns) catch {
    error =>
      return verification_reject_after_lease(
        request,
        acquired,
        lease_port,
        persistence_port,
        "\{Repr(error)}",
      )
  }
  let authorization = VerificationAuthorizationAudit::new(
    request, true, "permit-consumed",
  )
  let evidence : Array[VerificationEvidenceArtifact] = []
  let records : Array[VerificationStageRecord] = []
  let mut failure_stage : VerificationRunStage? = None
  let mut failure_detail = ""
  let mut lease : VerificationRunLease? = Some(acquired)
  let mut capture : VerificationCaptureHandle? = None
  let mut backend : VerificationBackendHandle? = None

  VerificationPersistencePort::record_authorization(
    persistence_port, authorization,
  ) catch {
    error => {
      failure_stage = Some(AdmissionStage)
      failure_detail = "authorization persistence failed: \{Repr(error)}"
    }
  }
  if failure_stage is None {
    try {
      VerificationPersistencePort::record_admission(
        persistence_port, request, consumed, acquired,
      )
      records.push(
        VerificationStageRecord::new(
          AdmissionStage,
          StageCompleted,
          "permit-validated-lease-acquired-and-consumed",
        ),
      )
    } catch {
      error => {
        failure_stage = Some(AdmissionStage)
        failure_detail = "\{Repr(error)}"
        records.push(
          VerificationStageRecord::new(
            AdmissionStage,
            StageFailedAfterPermit,
            failure_detail,
          ),
        )
      }
    }
  }

  if failure_stage is None {
    guard lease is Some(active_lease) else {
      raise InvalidVerificationRequest("verification admission lost lease")
    }
    try {
      capture = Some(
        VerificationCapturePort::start(capture_port, request, active_lease),
      )
      records.push(
        VerificationStageRecord::new(
          CaptureStartStage,
          StageCompleted,
          "capture-started",
        ),
      )
    } catch {
      error => {
        failure_stage = Some(CaptureStartStage)
        failure_detail = "\{Repr(error)}"
        records.push(
          VerificationStageRecord::new(
            CaptureStartStage,
            StageFailedAfterPermit,
            failure_detail,
          ),
        )
      }
    }
  }

  if failure_stage is None {
    guard lease is Some(active_lease) else {
      raise InvalidVerificationRequest("verification environment lost lease")
    }
    try {
      verification_push_evidence(
        evidence,
        VerificationEnvironmentPort::sample(
          environment_port, request, active_lease,
        ),
        EnvironmentSampleStage,
      )
      records.push(
        VerificationStageRecord::new(
          EnvironmentSampleStage,
          StageCompleted,
          "environment-sampled",
        ),
      )
    } catch {
      error => {
        failure_stage = Some(EnvironmentSampleStage)
        failure_detail = "\{Repr(error)}"
        records.push(
          VerificationStageRecord::new(
            EnvironmentSampleStage,
            StageFailedAfterPermit,
            failure_detail,
          ),
        )
      }
    }
  }

  if failure_stage is None {
    guard capture is Some(active_capture) else {
      raise InvalidVerificationRequest("verification readiness lost capture")
    }
    try {
      VerificationCapturePort::await_ready(
        capture_port,
        active_capture,
        request.deadline_ns(),
      )
      records.push(
        VerificationStageRecord::new(
          CaptureReadyStage,
          StageCompleted,
          "capture-ready",
        ),
      )
    } catch {
      error => {
        failure_stage = Some(CaptureReadyStage)
        failure_detail = "\{Repr(error)}"
        records.push(
          VerificationStageRecord::new(
            CaptureReadyStage,
            StageFailedAfterPermit,
            failure_detail,
          ),
        )
      }
    }
  }

  if failure_stage is None {
    guard lease is Some(active_lease) else {
      raise InvalidVerificationRequest("verification backend lost lease")
    }
    try {
      let opened = VerificationOperationPort::open_backend(
        operation_port, request, active_lease,
      )
      backend = opened.handle()
      let open_failure = verification_merge_operation_step(
        evidence,
        opened.step_result(),
        BackendOpenStage,
      )
      match open_failure {
        Some(detail) => {
          failure_stage = Some(BackendOpenStage)
          failure_detail = detail
          records.push(
            VerificationStageRecord::new(
              BackendOpenStage,
              StageFailedAfterPermit,
              detail,
            ),
          )
        }
        None => {
          if backend is None {
            raise InvalidVerificationRequest(
              "completed backend open did not transfer a handle",
            )
          }
          records.push(
            VerificationStageRecord::new(
              BackendOpenStage,
              StageCompleted,
              "backend-opened",
            ),
          )
        }
      }
    } catch {
      error => {
        failure_stage = Some(BackendOpenStage)
        failure_detail = "\{Repr(error)}"
        records.push(
          VerificationStageRecord::new(
            BackendOpenStage,
            StageFailedAfterPermit,
            failure_detail,
          ),
        )
      }
    }
  }

  if failure_stage is None {
    guard backend is Some(active_backend) else {
      raise InvalidVerificationRequest("verification operation lost backend")
    }
    try {
      let step = VerificationOperationPort::execute(
        operation_port, request, consumed, active_backend,
      )
      let step_failure = verification_merge_operation_step(
        evidence,
        step,
        ProviderOperationStage,
      )
      match step_failure {
        Some(detail) => {
          failure_stage = Some(ProviderOperationStage)
          failure_detail = detail
          records.push(
            VerificationStageRecord::new(
              ProviderOperationStage,
              StageFailedAfterPermit,
              detail,
            ),
          )
        }
        None =>
          records.push(
            VerificationStageRecord::new(
              ProviderOperationStage,
              StageCompleted,
              "provider-operation-completed",
            ),
          )
      }
    } catch {
      error => {
        failure_stage = Some(ProviderOperationStage)
        failure_detail = "\{Repr(error)}"
        records.push(
          VerificationStageRecord::new(
            ProviderOperationStage,
            StageFailedAfterPermit,
            failure_detail,
          ),
        )
      }
    }
  }

  if failure_stage is None {
    guard backend is Some(active_backend) else {
      raise InvalidVerificationRequest("verification terminal lost backend")
    }
    try {
      let step = VerificationOperationPort::reach_terminal(
        operation_port, active_backend,
      )
      if step.failure_detail() is None {
        // A successful terminal step has already relinquished the handle. Mark
        // that ownership transfer before validating/merging its evidence so a
        // duplicate artifact cannot trigger a second abort on a closed backend.
        backend = None
      }
      let step_failure = verification_merge_operation_step(
        evidence,
        step,
        BackendTerminalStage,
      )
      match step_failure {
        Some(detail) => {
          failure_stage = Some(BackendTerminalStage)
          failure_detail = detail
          records.push(
            VerificationStageRecord::new(
              BackendTerminalStage,
              StageFailedAfterPermit,
              detail,
            ),
          )
        }
        None =>
          records.push(
            VerificationStageRecord::new(
              BackendTerminalStage,
              StageCompleted,
              "backend-terminal-and-closed",
            ),
          )
      }
    } catch {
      error => {
        failure_stage = Some(BackendTerminalStage)
        failure_detail = "\{Repr(error)}"
        records.push(
          VerificationStageRecord::new(
            BackendTerminalStage,
            StageFailedAfterPermit,
            failure_detail,
          ),
        )
      }
    }
  }

  if failure_stage is None {
    guard capture is Some(active_capture) else {
      raise InvalidVerificationRequest("verification finalize lost capture")
    }
    try {
      verification_push_evidence(
        evidence,
        VerificationCapturePort::finish(capture_port, active_capture),
        CaptureFinalizeStage,
      )
      capture = None
      records.push(
        VerificationStageRecord::new(
          CaptureFinalizeStage,
          StageCompleted,
          "capture-finalized",
        ),
      )
    } catch {
      error => {
        failure_stage = Some(CaptureFinalizeStage)
        failure_detail = "\{Repr(error)}"
        records.push(
          VerificationStageRecord::new(
            CaptureFinalizeStage,
            StageFailedAfterPermit,
            failure_detail,
          ),
        )
      }
    }
  }

  match backend {
    Some(active_backend) =>
      try {
        let step = VerificationOperationPort::abort_backend(
          operation_port, active_backend,
        )
        backend = None
        match
          verification_merge_operation_step(
            evidence,
            step,
            BackendTerminalStage,
          ) {
          Some(detail) => {
            if failure_stage is None {
              failure_stage = Some(BackendTerminalStage)
            }
            failure_detail = verification_join_failure(
              failure_detail,
              "backend cleanup failed: " + detail,
            )
          }
          None => ()
        }
      } catch {
        error => {
          if failure_stage is None {
            failure_stage = Some(BackendTerminalStage)
          }
          failure_detail = verification_join_failure(
            failure_detail,
            "backend cleanup failed: \{Repr(error)}",
          )
        }
      }
    None => ()
  }
  match capture {
    Some(active_capture) =>
      try {
        match VerificationCapturePort::abort(capture_port, active_capture) {
          Some(artifact) =>
            verification_push_evidence(evidence, artifact, CaptureFinalizeStage)
          None => ()
        }
        capture = None
      } catch {
        error => {
          if failure_stage is None {
            failure_stage = Some(CaptureFinalizeStage)
          }
          failure_detail = verification_join_failure(
            failure_detail,
            "capture cleanup failed: \{Repr(error)}",
          )
        }
      }
    None => ()
  }
  match lease {
    Some(active_lease) =>
      try {
        VerificationLeasePort::release(lease_port, active_lease)
        lease = None
      } catch {
        error => {
          if failure_stage is None {
            failure_stage = Some(CaptureFinalizeStage)
          }
          failure_detail = verification_join_failure(
            failure_detail,
            "lease cleanup failed: \{Repr(error)}",
          )
        }
      }
    None => ()
  }

  let terminal = if failure_stage is Some(_) {
    VerificationIncomplete
  } else {
    VerificationCompleted
  }
  let mut bundle = VerificationRunBundle::new(
    request,
    consumed.permit_digest(),
    authorization,
    terminal,
    failure_stage,
    failure_detail,
    evidence,
    records,
  )
  VerificationPersistencePort::commit_bundle(persistence_port, bundle) catch {
    first_error => {
      let commit_detail = "bundle commit failed: \{Repr(first_error)}"
      records.push(
        VerificationStageRecord::new(
          BundleCommitStage,
          StageFailedAfterPermit,
          commit_detail,
        ),
      )
      bundle = VerificationRunBundle::new(
        request,
        consumed.permit_digest(),
        authorization,
        VerificationIncomplete,
        Some(BundleCommitStage),
        verification_join_failure(failure_detail, commit_detail),
        evidence,
        records,
      )
      VerificationPersistencePort::commit_bundle(persistence_port, bundle) catch {
        second_error => raise PersistenceRejected("\{Repr(second_error)}")
      }
    }
  }

  let verifier_assessments = VerificationVerifierPort::assess(
    verifier_port, request, bundle,
  ) catch {
    error =>
      verification_incomplete_assessments(request, bundle, "\{Repr(error)}")
  }
  let assessments = verification_validate_assessments(
    request, bundle, verifier_assessments,
  ) catch {
    error => {
      let replacements = verification_incomplete_assessments(
        request,
        bundle,
        "invalid verifier assessment set: \{Repr(error)}",
      )
      for replacement in replacements {
        VerificationPersistencePort::append_assessment(
          persistence_port, bundle, replacement,
        ) catch {
          persistence_error =>
            raise PersistenceRejected("\{Repr(persistence_error)}")
        }
      }
      return VerificationRunResult::make(
        authorization,
        Some(bundle),
        replacements,
        [],
      )
    }
  }
  for assessment in assessments {
    VerificationPersistencePort::append_assessment(
      persistence_port, bundle, assessment,
    ) catch {
      error => raise PersistenceRejected("\{Repr(error)}")
    }
  }
  let claims : Array[@isoassurance.VerificationClaim] = []
  for assessment in assessments {
    if assessment.status() == @isoassurance.Passed {
      let claim = VerificationClaimIssuerPort::issue(
        claim_issuer, request, bundle, assessment,
      ) catch {
        error => raise ClaimIssuerRejected("\{Repr(error)}")
      }
      match claim {
        Some(value) => {
          verification_validate_claim(bundle, assessment, value)
          VerificationPersistencePort::append_claim(
            persistence_port, bundle, value,
          ) catch {
            error => raise PersistenceRejected("\{Repr(error)}")
          }
          claims.push(value)
        }
        None => ()
      }
    }
  }
  VerificationRunResult::make(authorization, Some(bundle), assessments, claims)
}

///|
fn verification_join_failure(left : String, right : String) -> String {
  if left.is_empty() {
    right
  } else {
    left + " | " + right
  }
}

///|
fn[L : VerificationLeasePort, P : VerificationPersistencePort] verification_reject_after_lease(
  request : VerificationRunRequest,
  acquired : VerificationRunLease,
  lease_port : L,
  persistence_port : P,
  initial_detail : String,
) -> VerificationRunResult raise VerificationRunError {
  let mut detail = initial_detail
  VerificationLeasePort::release(lease_port, acquired) catch {
    release_error =>
      detail = detail + "; lease-release-failed: \{Repr(release_error)}"
  }
  let authorization = VerificationAuthorizationAudit::new(
    request, false, detail,
  )
  VerificationPersistencePort::record_authorization(
    persistence_port, authorization,
  ) catch {
    persistence_error => raise PersistenceRejected("\{Repr(persistence_error)}")
  }
  VerificationRunResult::make(authorization, None, [], [])
}

///|
fn verification_push_evidence(
  evidence : Array[VerificationEvidenceArtifact],
  artifact : VerificationEvidenceArtifact,
  stage : VerificationRunStage,
) -> Unit raise VerificationRunError {
  if evidence.any(existing => existing.digest_hex() == artifact.digest_hex()) {
    raise StageRejected(stage, "duplicate evidence content address")
  }
  evidence.push(artifact)
}

///|
fn verification_merge_operation_step(
  evidence : Array[VerificationEvidenceArtifact],
  step : VerificationOperationStepResult,
  stage : VerificationRunStage,
) -> String? {
  let mut failure_detail = step.failure_detail()
  for artifact in step.artifacts() {
    verification_push_evidence(evidence, artifact, stage) catch {
      error =>
        failure_detail = Some(
          verification_join_failure(
            failure_detail.unwrap_or(""),
            "\{Repr(error)}",
          ),
        )
    }
  }
  failure_detail
}

///|
fn verification_incomplete_assessments(
  request : VerificationRunRequest,
  bundle : VerificationRunBundle,
  detail : String,
) -> Array[@isoassurance.AssuranceAssessment] {
  request
  .expected_scopes()
  .map(scope => {
    try! @isoassurance.AssuranceAssessment::new(
      status=@isoassurance.Incomplete,
      scope~,
      policy=request.runnable().activated().plan().assurance_policy(),
      verifier_id=request.verifier_id(),
      assessed_at_ns=request.now_ns(),
      artifact_digests=[bundle.digest_hex()],
      detail="verification application could not obtain a valid assessment: " +
        detail,
    )
  })
}

///|
fn verification_validate_assessments(
  request : VerificationRunRequest,
  bundle : VerificationRunBundle,
  assessments : Array[@isoassurance.AssuranceAssessment],
) -> Array[@isoassurance.AssuranceAssessment] raise VerificationRunError {
  let expected = request.expected_scopes()
  if assessments.length() != expected.length() {
    raise VerifierRejected(
      "verifier assessment set does not match expected scope count",
    )
  }
  let sorted = assessments.copy()
  sorted.sort_by((left, right) => {
    verification_text_compare(
      verification_scope_key(left.scope()),
      verification_scope_key(right.scope()),
    )
  })
  for index, assessment in sorted {
    if assessment.scope() != expected[index] ||
      assessment.policy() !=
      request.runnable().activated().plan().assurance_policy() ||
      assessment.verifier_id() != request.verifier_id() ||
      !assessment.artifact_digests().contains(bundle.digest_hex()) ||
      (
        bundle.terminal() == VerificationIncomplete &&
        assessment.status() == @isoassurance.Passed
      ) {
      raise VerifierRejected(
        "verifier assessment set does not match frozen bundle",
      )
    }
  }
  sorted
}

///|
fn verification_validate_claim(
  bundle : VerificationRunBundle,
  assessment : @isoassurance.AssuranceAssessment,
  claim : @isoassurance.VerificationClaim,
) -> Unit raise VerificationRunError {
  let body = claim.body()
  if body.assessment_digest() != assessment.digest_hex() ||
    body.scope() != assessment.scope() ||
    body.policy() != assessment.policy() ||
    body.verifier_id() != assessment.verifier_id() ||
    !body.artifact_digests().contains(bundle.digest_hex()) {
    raise ClaimIssuerRejected("claim does not match passed assessment")
  }
}
