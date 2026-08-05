///|
priv enum Ar7vCliCommand {
  Ar7vCliExecute
  Ar7vCliInspectAssessment(String)
  Ar7vCliInspectBundle(String)
  Ar7vCliReject(String)
}

///|
let ar7v_cli_usage : String = "expected no arguments or exactly --inspect-assessment DIGEST / --inspect-bundle DIGEST"

///|
fn ar7v_cli_command(args : Array[String]) -> Ar7vCliCommand {
  if args.length() == 1 {
    return Ar7vCliExecute
  }
  if args.length() != 3 || args[2].length() == 0 {
    return Ar7vCliReject(ar7v_cli_usage)
  }
  match args[1] {
    "--inspect-assessment" => Ar7vCliInspectAssessment(args[2])
    "--inspect-bundle" => Ar7vCliInspectBundle(args[2])
    _ => Ar7vCliReject(ar7v_cli_usage)
  }
}

///|
fn main {
  let output = try {
    let args = @env.args()
    match ar7v_cli_command(args) {
      Ar7vCliExecute => execute_ar7v()
      Ar7vCliInspectAssessment(digest) => inspect_ar7v_assessment(digest)
      Ar7vCliInspectBundle(digest) => inspect_ar7v_bundle(digest)
      Ar7vCliReject(detail) =>
        "schema=isochronon.ar7v.run-result.v1 status=error detail=" + detail
    }
  } catch {
    error =>
      "schema=isochronon.ar7v.run-result.v1 status=error detail=\{Repr(error)}"
  }
  println(output)
}

///|
fn inspect_ar7v_assessment(
  digest : String,
) -> String raise @verification_run.VerificationRunError {
  let filesystem = @storage_native.NativeDirectoryStorageFileSystem::open(
    @contract.ar7v_cas_root,
  ) catch {
    error =>
      raise @verification_run.PersistenceRejected("CAS root: \{Repr(error)}")
  }
  let storage = @storage.FileStorage::new(filesystem)
  let stored = @storage.ArtifactStore::get(storage, digest) catch {
    error =>
      raise @verification_run.PersistenceRejected(
        "assessment read: \{Repr(error)}",
      )
  }
  guard stored is Some(node) else {
    raise @verification_run.PersistenceRejected("assessment is missing")
  }
  if node.kind() != @storage.AssuranceAssessmentNode ||
    node.artifact_digest() != digest {
    raise @verification_run.PersistenceRejected("assessment identity mismatch")
  }
  let assessment = @isoassurance.AssuranceAssessment::from_canonical_bytes(
    node.canonical_payload(),
  ) catch {
    error =>
      raise @verification_run.PersistenceRejected(
        "assessment reopen: \{Repr(error)}",
      )
  }
  if assessment.digest_hex() != digest {
    raise @verification_run.PersistenceRejected("assessment digest mismatch")
  }
  "schema=isochronon.ar7v.assessment-inspection.v1 digest=" +
  digest +
  " status=" +
  assessment.status().label() +
  " operation=" +
  assessment.scope().operation() +
  " verifier=" +
  assessment.verifier_id() +
  " artifacts=" +
  assessment.artifact_digests().length().to_string() +
  " detail=" +
  assessment.detail()
}

///|
fn inspect_ar7v_bundle(
  digest : String,
) -> String raise @verification_run.VerificationRunError {
  let filesystem = @storage_native.NativeDirectoryStorageFileSystem::open(
    @contract.ar7v_cas_root,
  ) catch {
    error =>
      raise @verification_run.PersistenceRejected("CAS root: \{Repr(error)}")
  }
  let storage = @storage.FileStorage::new(filesystem)
  let bundle_node = @storage.ArtifactStore::get(storage, digest) catch {
    error =>
      raise @verification_run.PersistenceRejected("bundle read: \{Repr(error)}")
  }
  guard bundle_node is Some(node) else {
    raise @verification_run.PersistenceRejected("bundle is missing")
  }
  let view = @verification_run.VerificationRunBundleView::from_canonical_bytes(
    node.canonical_payload(),
  )
  if view.digest_hex() != digest {
    raise @verification_run.PersistenceRejected("bundle digest mismatch")
  }
  let lines = [
    "schema=isochronon.ar7v.bundle-inspection.v1 bundle=" +
    digest +
    " terminal=" +
    view.terminal_label() +
    " failure-stage=" +
    view.failure_stage_label() +
    " failure=" +
    view.failure_detail(),
  ]
  for reference in view.evidence() {
    let stored_evidence = @storage.ArtifactStore::get(
      storage,
      reference.digest_hex(),
    ) catch {
      error =>
        raise @verification_run.PersistenceRejected(
          "evidence read: \{Repr(error)}",
        )
    }
    guard stored_evidence is Some(evidence_node) else {
      raise @verification_run.PersistenceRejected("evidence is missing")
    }
    lines.push(
      "evidence owner=" +
      reference.owner() +
      " schema=" +
      reference.schema_id() +
      " digest=" +
      reference.digest_hex() +
      " octets=" +
      evidence_node.canonical_payload().length().to_string(),
    )
    if reference.owner() == "lockwire.trace" &&
      reference.schema_id() == "lockwire.run-trace-artifact.v2" {
      let trace = @trace.RunTraceArtifact::from_canonical_bytes(
        evidence_node.canonical_payload(),
      ) catch {
        error =>
          raise @verification_run.PersistenceRejected(
            "trace reopen: \{Repr(error)}",
          )
      }
      for event in trace.events() {
        if event.kind() == @trace.TxAcceptedByBackend ||
          event.kind() == @trace.RxPolled {
          let frame = match trace.event_blob(event) {
            Some(value) => ar7v_frame_hex(value)
            None => "none"
          }
          lines.push(
            "trace event=" +
            event.event_id().to_string() +
            " kind=" +
            event.kind().label() +
            " frame=" +
            frame,
          )
        }
      }
    }
  }
  lines.join("\n")
}

///|
fn ar7v_frame_hex(bytes : Bytes) -> String {
  let output = StringBuilder::new()
  for byte in bytes {
    output.write_string(byte.to_hex())
  }
  output.to_string()
}

///|
fn execute_ar7v() -> String raise @verification_run.VerificationRunError {
  let public_key = @deployment.ar7v_verifier_public_key() catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "public key: \{Repr(error)}",
      )
  }
  let now_ns = @native_process.host_process_now_ns()
  let session_id = "ar7v-" + now_ns.to_string()
  let target = @ar7v_lib.Ar7vTarget::fixed(
    session_id~,
    verifier_path=@contract.ar7v_verifier_path,
    verifier_sha256=@deployment.ar7v_verifier_sha256,
  )
  let policy = @pcapng.PcapngCapturePolicy::verification_target(
    target.facts().npf_interface_name,
  ) catch {
    error =>
      raise @verification_run.InvalidVerificationRequest(
        "capture policy: \{Repr(error)}",
      )
  }
  let capture_plan = @pcapng.DumpcapCapturePlan::new(
    tool=target.dumpcap(),
    policy~,
    capture_filter=target.composition().capture_filter(),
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
  let verifier = @ar7v_lib.Ar7vIndependentVerifierPort::new(
    target.verifier(),
    verifier_id=@contract.ar7v_verifier_id,
  )
  let issuer = @ar7v_lib.Ar7vIndependentClaimIssuerPort::new(
    target.verifier(),
    public_key,
    verifier_id=@contract.ar7v_verifier_id,
  )
  let effects = [
    @activation.OpenExternalInterface,
    @activation.TransmitExternalData,
    @activation.MutateVolatileExternalState,
  ]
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
      target.composition().operation_id(),
    ),
    resolved_backend_binding_digest=binding_digest,
    run_configuration_digest=configuration_digest,
    target_identity=@contract.ar7v_target_identity,
    effects~,
    expires_at_ns=now_ns + 20_000_000_000L,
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
    operation_id=target.composition().operation_id(),
    backend_id~,
    resolved_backend_binding_digest=binding_digest,
    run_configuration_digest=configuration_digest,
    target_identity=@contract.ar7v_target_identity,
    verifier_id=@contract.ar7v_verifier_id,
    expected_scopes=target.expected_scopes(),
    effects~,
    now_ns~,
    deadline_ns=now_ns + 15_000_000_000L,
  )
  let entry = @verification_run.VerificationRunApplicationEntry::new(
    clock_port=@ar7v_lib.Ar7vAdmissionClock::new(),
    lease_port=@ar7v_lib.Ar7vLeasePort::new(),
    capture_port~,
    environment_port=@ar7v_lib.Ar7vEnvironmentPort::new(target),
    operation_port=@ar7v_lib.Ar7vOperationPort::new(target),
    persistence_port=persistence,
    verifier_port=verifier,
    claim_issuer=issuer,
  )
  let result = @verification_run.execute_verification_from_cli(entry, request)
  let bundle = match result.bundle() {
    Some(value) => value
    None =>
      return "schema=isochronon.ar7v.run-result.v1 status=rejected session=" +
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
  let claim_fields = result.claims().map(item => item.digest_hex())
  let status = if bundle.terminal() == @verification_run.VerificationCompleted &&
    result.assessments().length() == 2 &&
    result.assessments().all(item => item.status() == @isoassurance.Passed) &&
    result.claims().length() == 2 {
    "passed"
  } else {
    "not-passed"
  }
  "schema=isochronon.ar7v.run-result.v1 status=" +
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
