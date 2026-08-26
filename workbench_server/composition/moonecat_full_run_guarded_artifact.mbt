///|
fn guarded_open_failed(
  artifacts : Array[@verification_run.VerificationEvidenceArtifact],
  detail~ : String,
) -> @verification_run.VerificationBackendOpenResult {
  try! @verification_run.VerificationBackendOpenResult::failed(
    artifacts,
    detail=moonecat_full_run_bounded_failure_detail(detail),
  )
}

///|
fn guarded_failed_step(
  artifacts : Array[@verification_run.VerificationEvidenceArtifact],
  detail~ : String,
) -> @verification_run.VerificationOperationStepResult {
  try! @verification_run.VerificationOperationStepResult::failed(
    artifacts,
    detail=moonecat_full_run_bounded_failure_detail(detail),
  )
}

///|
fn guarded_append_step_artifacts(
  step : @verification_run.VerificationOperationStepResult,
  suffix : Array[@verification_run.VerificationEvidenceArtifact],
  additional_failure~ : String?,
) -> @verification_run.VerificationOperationStepResult {
  let artifacts = step.artifacts()
  let mut failure = step.failure_detail()
  for artifact in suffix {
    guarded_push_unique_artifact(artifacts, artifact, "oracle step") catch {
      error =>
        failure = Some(
          guarded_join_failure(failure.unwrap_or(""), "\{Repr(error)}"),
        )
    }
  }
  match additional_failure {
    Some(detail) =>
      failure = Some(guarded_join_failure(failure.unwrap_or(""), detail))
    None => ()
  }
  match failure {
    Some(detail) => guarded_failed_step(artifacts, detail~)
    None =>
      try! @verification_run.VerificationOperationStepResult::completed(
        artifacts,
      )
  }
}

///|
fn guarded_push_unique_artifact(
  artifacts : Array[@verification_run.VerificationEvidenceArtifact],
  artifact : @verification_run.VerificationEvidenceArtifact,
  label : String,
) -> Unit raise @verification_run.VerificationRunError {
  if artifacts.any(value => value.digest_hex() == artifact.digest_hex()) {
    raise InvalidVerificationRequest("duplicate \{label} content address")
  }
  artifacts.push(artifact)
}

///|
fn guarded_abort_unowned_session(
  session : @runtime.LinkSession,
  artifacts : Array[@verification_run.VerificationEvidenceArtifact],
) -> String? {
  if session.state() == SessionTerminal {
    return None
  }
  let trace = session.abort("guarded-full-run-open-failure") catch {
    error => return Some("LinkSession abort after open failure: \{Repr(error)}")
  }
  guarded_push_unique_artifact(
    artifacts,
    moonecat_full_run_trace_artifact(trace),
    "open-failure trace",
  ) catch {
    error => return Some("open-failure trace evidence: \{Repr(error)}")
  }
  None
}

///|
fn guarded_join_failure(left : String, right : String) -> String {
  if left.is_empty() {
    right
  } else if right.is_empty() {
    left
  } else {
    left + " | " + right
  }
}

///|
fn moonecat_full_run_oracle_identity_artifact(
  oracle : @profile_cia402.Cia402EffectOracleIdentity,
) -> @verification_run.VerificationEvidenceArtifact {
  try! @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="mokomoking2501/profile_cia402",
    schema_id="isochronon.cia402-effect-oracle-identity.v1",
    content_digest=oracle.digest_hex(),
    canonical_bytes=oracle.canonical_bytes(),
  )
}

///|
fn moonecat_full_run_verifier_deployment_artifact(
  deployment : MoonEcatFullRunVerifierDeployment,
) -> @verification_run.VerificationEvidenceArtifact {
  try! @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="mokomoking2501/workbench_server/composition",
    schema_id="isochronon.moonecat-full-run-verifier-deployment.v1",
    content_digest=deployment.digest_hex(),
    canonical_bytes=deployment.canonical_bytes(),
  )
}

///|
fn moonecat_full_run_program_artifact(
  program : MoonEcatFullRunProgram,
) -> @verification_run.VerificationEvidenceArtifact {
  try! @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="mokomoking2501/workbench_server/composition",
    schema_id="isochronon.moonecat-full-run-program.v2",
    content_digest=program.digest_hex(),
    canonical_bytes=program.canonical_bytes(),
  )
}

///|
fn moonecat_full_run_expectation_artifact(
  expectation : @profile_cia402.Cia402SafeOutputEffectExpectation,
) -> @verification_run.VerificationEvidenceArtifact {
  try! @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="mokomoking2501/profile_cia402",
    schema_id="isochronon.cia402-safe-output-effect-expectation.v1",
    content_digest=expectation.digest_hex(),
    canonical_bytes=expectation.canonical_bytes(),
  )
}

///|
fn moonecat_full_run_safety_manifest_artifact(
  manifest : MoonEcatFullRunSafetyManifest,
) -> @verification_run.VerificationEvidenceArtifact {
  try! @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="mokomoking2501/workbench_server/composition",
    schema_id="isochronon.moonecat-full-run-safety-manifest.v1",
    content_digest=manifest.digest_hex(),
    canonical_bytes=manifest.canonical_bytes(),
  )
}

///|
fn moonecat_full_run_guard_receipt_artifact(
  receipt : MoonEcatFullRunExecuteReceipt,
) -> @verification_run.VerificationEvidenceArtifact {
  try! @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="mokomoking2501/workbench_server/composition",
    schema_id="isochronon.moonecat-full-run-execute-receipt.v1",
    content_digest=receipt.digest_hex(),
    canonical_bytes=receipt.canonical_bytes(),
  )
}

///|
fn moonecat_full_run_oracle_request_artifact(
  request : @profile_cia402.Cia402SafeOutputEffectOracleRequest,
) -> @verification_run.VerificationEvidenceArtifact {
  try! @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="mokomoking2501/profile_cia402",
    schema_id="isochronon.cia402-effect-oracle-request.v1",
    content_digest=request.digest_hex(),
    canonical_bytes=request.canonical_bytes(),
  )
}

///|
fn moonecat_full_run_oracle_observation_artifact(
  observation : @profile_cia402.Cia402SafeOutputEffectObservation,
) -> @verification_run.VerificationEvidenceArtifact {
  try! @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner="mokomoking2501/profile_cia402",
    schema_id="isochronon.cia402-effect-oracle-observation.v1",
    content_digest=observation.digest_hex(),
    canonical_bytes=observation.canonical_bytes(),
  )
}

///|
fn moonecat_full_run_external_oracle_artifact(
  evidence : @profile_cia402.Cia402EffectOracleEvidence,
) -> @verification_run.VerificationEvidenceArtifact {
  try! @verification_run.VerificationEvidenceArtifact::from_content_address(
    owner=evidence.owner(),
    schema_id=evidence.schema_id(),
    content_digest=evidence.digest_hex(),
    canonical_bytes=evidence.canonical_bytes(),
  )
}
