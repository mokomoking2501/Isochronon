///|
priv enum Ar7m7CliDecision {
  Ar7m7CliExecute
  Ar7m7CliReject(String)
}

///|
let ar7m7_cli_usage : String = "expected no arguments"

///|
fn ar7m7_cli_decision(args : Array[String]) -> Ar7m7CliDecision {
  if args.length() == 1 {
    Ar7m7CliExecute
  } else {
    Ar7m7CliReject(ar7m7_cli_usage)
  }
}

///|
fn main {
  let output = try {
    match ar7m7_cli_decision(@env.args()) {
      Ar7m7CliExecute => execute_ar7m7()
      Ar7m7CliReject(detail) =>
        "schema=isochronon.ar7m7.run-result.v1 status=error detail=" + detail
    }
  } catch {
    error =>
      "schema=isochronon.ar7m7.run-result.v1 status=error detail=\{Repr(error)}"
  }
  println(output)
}

///|
fn execute_ar7m7() -> String raise @verification_run.VerificationRunError {
  let public_key = @deployment.ar7v_verifier_public_key() catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "public key: \{Repr(error)}",
      )
  }
  let now_ns = @native_process.host_process_now_ns()
  let session_id = "ar7m7-" + now_ns.to_string()
  let target = @ar7v_lib.Ar7vSafeOpTarget::fixed(
    session_id~,
    verifier_path=@contract.ar7v_verifier_path,
    verifier_sha256=@deployment.ar7v_verifier_sha256,
  )
  let composition = target.composition()
  let asset_bundle = composition.asset_bundle()
  let operation = asset_bundle.operation_contract()
  let capture_policy = @pcapng.PcapngCapturePolicy::verification_target(
    target.facts().npf_interface_name,
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "capture policy: \{Repr(error)}",
      )
  }
  let resolved_budget = composition
    .runnable()
    .activated()
    .plan()
    .resolved_budget()
  let capture_duration_ns = capture_policy.max_duration_seconds().to_int64() *
    1_000_000_000L
  if resolved_budget.max_duration_ns() != @contract.ar7m7_safeop_run_deadline_ns ||
    resolved_budget.max_duration_ns() > capture_duration_ns ||
    resolved_budget.max_trace_events() !=
    @contract.ar7m7_safeop_max_trace_events ||
    resolved_budget.max_frames() != @contract.ar7m7_safeop_max_frames ||
    resolved_budget.max_frames() != capture_policy.max_packets() ||
    asset_bundle.policy().max_evidence_events() !=
    @contract.ar7m7_safeop_max_evidence_events ||
    @contract.ar7m7_safeop_permit_ttl_ns <=
    @contract.ar7m7_safeop_run_deadline_ns {
    raise @verification_run.InvalidVerificationRequest(
      "SafeOp run/capture/permit budget mismatch",
    )
  }
  let capture_plan = @pcapng.DumpcapCapturePlan::new(
    tool=target.dumpcap(),
    policy=capture_policy,
    capture_filter=operation.capture_filter(),
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "capture plan: \{Repr(error)}",
      )
  }
  let capture_port = @verification_run.DumpcapVerificationCapturePort::new(
    process_port=@native_process.NativeHostProcessPort::new(),
    plan=capture_plan,
    clock_domain=target.run_configuration().clock_domain(),
    now_ns=@native_process.host_process_now_ns,
    pause_one_millisecond=@native_process.host_process_pause_one_millisecond,
  )
  let filesystem = @storage_native.NativeDirectoryStorageFileSystem::open(
    @contract.ar7v_cas_root,
  ) catch {
    error =>
      raise @verification_run.PersistenceRejected("CAS root: \{Repr(error)}")
  }
  let persistence = @verification_run.FileVerificationPersistence::new(
    @storage.FileStorage::new(filesystem),
  )
  let verifier_id = composition.verifier_id()
  let verifier = @ar7v_lib.Ar7vIndependentVerifierPort::new(
    target.verifier(),
    verifier_id~,
  )
  let issuer = @ar7v_lib.Ar7vIndependentClaimIssuerPort::new(
    target.verifier(),
    public_key,
    verifier_id~,
  )
  let effects = target.operation_effects()
  let backend_id = @model.backend_id("native.npcap") catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "backend id: \{Repr(error)}",
      )
  }
  let binding_digest = target.binding().digest().to_hex()
  let configuration_digest = target.run_configuration().digest().to_hex()
  let permit = @activation.RunPermit::new(
    purpose=@isoassurance.VerificationRun,
    activated_pin=target.runnable().activated().pin(),
    runnable_digest=target.runnable().pin().digest_hex(),
    backend_id~,
    subject=@activation.RunPermitSubject::provider_operation(
      operation.operation_id(),
    ),
    resolved_backend_binding_digest=binding_digest,
    run_configuration_digest=configuration_digest,
    target_identity=@contract.ar7v_target_identity,
    effects~,
    expires_at_ns=now_ns + @contract.ar7m7_safeop_permit_ttl_ns,
    nonce=session_id,
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "permit: \{Repr(error)}",
      )
  }
  let request = @verification_run.VerificationRunRequest::new(
    session_id~,
    runnable=target.runnable(),
    permit~,
    operation_id=operation.operation_id(),
    backend_id~,
    resolved_backend_binding_digest=binding_digest,
    run_configuration_digest=configuration_digest,
    target_identity=@contract.ar7v_target_identity,
    verifier_id~,
    expected_scopes=target.expected_scopes(),
    effects~,
    now_ns~,
    deadline_ns=now_ns + @contract.ar7m7_safeop_run_deadline_ns,
  )
  let entry = @verification_run.VerificationRunApplicationEntry::new(
    clock_port=@ar7v_lib.Ar7vAdmissionClock::new(),
    lease_port=@ar7v_lib.Ar7vLeasePort::new(),
    capture_port~,
    environment_port=@ar7v_lib.Ar7vSafeOpEnvironmentPort::new(target),
    operation_port=@ar7v_lib.Ar7vSafeOpOperationPort::new(target),
    persistence_port=persistence,
    verifier_port=verifier,
    claim_issuer=issuer,
  )
  let result = @verification_run.execute_verification_from_cli(entry, request)
  let bundle = match result.bundle() {
    Some(value) => value
    None =>
      return "schema=isochronon.ar7m7.run-result.v1 status=rejected session=" +
        session_id +
        " detail=" +
        result.authorization().detail()
  }
  let assessment_fields = result
    .assessments()
    .map(item => {
      item.scope().operation() +
      ":" +
      item.status().label() +
      ":" +
      item.digest_hex()
    })
  let claim_fields = result
    .claims()
    .map(item => item.body().scope().operation() + ":" + item.digest_hex())
  let status = if bundle.terminal() == @verification_run.VerificationCompleted &&
    result.assessments().length() == 3 &&
    result.assessments().all(item => item.status() == @isoassurance.Passed) &&
    result.claims().length() == 3 {
    "passed"
  } else {
    "not-passed"
  }
  "schema=isochronon.ar7m7.run-result.v1 status=" +
  status +
  " session=" +
  session_id +
  " terminal=" +
  bundle.terminal().label() +
  " bundle=" +
  bundle.digest_hex() +
  " assessments=" +
  assessment_fields.join(",") +
  " claims=" +
  claim_fields.join(",") +
  " failure=" +
  bundle.failure_detail()
}
