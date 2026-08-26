///|
let ar7v_key_root : String = "C:\\Users\\afate\\Repos\\Isochronon\\_build\\ar7v\\key"

///|
fn main {
  let action = match @env.args().get(1) {
    Some(value) => value
    None => "missing-action"
  }
  let response = try {
    match action {
      "init-key" => ar7v_verifier_init_key()
      "assess" =>
        ar7v_verifier_assess(
          read_input_digest(),
          read_expected_verifier_sha256(),
        )
      "sign" =>
        ar7v_verifier_sign(read_input_digest(), read_expected_verifier_sha256())
      _ => raise @verification_run.VerifierRejected("unknown verifier action")
    }
  } catch {
    error => @contract.ar7v_error_response_text(action, "\{Repr(error)}")
  }
  println(response)
}

///|
fn read_expected_verifier_sha256() -> String raise @verification_run.VerificationRunError {
  let value = match @env.args().get(2) {
    Some(value) => value
    None =>
      raise @verification_run.VerifierRejected(
        "expected verifier SHA-256 is missing",
      )
  }
  if value.length() != 64 ||
    !value.all(char => {
      (char >= '0' && char <= '9') || (char >= 'a' && char <= 'f')
    }) {
    raise @verification_run.VerifierRejected(
      "expected verifier SHA-256 is invalid",
    )
  }
  value
}

///|
fn read_input_digest() -> String raise @verification_run.VerificationRunError {
  let raw = @native_process.host_process_read_standard_input(4096) catch {
    error => raise @verification_run.VerifierRejected("stdin: \{Repr(error)}")
  }
  let value = @utf8.decode(raw) catch {
    _ => raise @verification_run.VerifierRejected("stdin digest is not UTF-8")
  }
  let digest = value.trim().to_owned()
  if digest.length() != 64 ||
    !digest.all(char => {
      (char >= '0' && char <= '9') || (char >= 'a' && char <= 'f')
    }) {
    raise @verification_run.VerifierRejected("stdin digest is invalid")
  }
  digest
}

///|
fn open_cas() -> @storage.FileStorage[
  @storage_native.NativeDirectoryStorageFileSystem,
] raise @verification_run.VerificationRunError {
  let filesystem = @storage_native.NativeDirectoryStorageFileSystem::open(
    @contract.ar7v_cas_root,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected("CAS root: \{Repr(error)}")
  }
  @storage.FileStorage::new(filesystem)
}

///|
fn load_node(
  storage : @storage.FileStorage[
    @storage_native.NativeDirectoryStorageFileSystem,
  ],
  digest : String,
  kind : @storage.ArtifactNodeKind,
) -> @storage.ArtifactGraphNode raise @verification_run.VerificationRunError {
  let node = @storage.ArtifactStore::get(storage, digest) catch {
    error =>
      raise @verification_run.VerifierRejected("CAS read: \{Repr(error)}")
  }
  guard node is Some(value) else {
    raise @verification_run.VerifierRejected("CAS artifact is missing")
  }
  if value.kind() != kind || value.artifact_digest() != digest {
    raise @verification_run.VerifierRejected("CAS artifact identity mismatch")
  }
  value
}

///|
fn ar7v_verifier_assess(
  bundle_digest : String,
  expected_verifier_sha256 : String,
) -> String raise @verification_run.VerificationRunError {
  let storage = open_cas()
  let bundle_node = load_node(storage, bundle_digest, @storage.RunArtifactNode)
  let bundle = @verification_run.VerificationRunBundleView::from_canonical_bytes(
    bundle_node.canonical_payload(),
  )
  if bundle.digest_hex() != bundle_digest ||
    bundle.terminal_label() != "completed" ||
    bundle.target_identity() != @contract.ar7v_target_identity {
    raise @verification_run.VerifierRejected(
      "bundle identity or terminal mismatch",
    )
  }
  if bundle.operation_id() ==
    @composition.moonecat_full_run_verification_operation_id() {
    return moonecat_full_run_verifier_assess(
      storage,
      bundle,
      bundle_digest,
      expected_verifier_sha256,
      ar7v_full_run_utc_now_ns(),
    )
  }
  let operation_catalog = @moonecat.production_operation_catalog()
  let identity_operation = operation_catalog.inspect_bus_identity()
  if bundle.operation_id() != identity_operation.operation_id() ||
    bundle.verifier_id() != @contract.ar7v_verifier_id {
    raise @verification_run.VerifierRejected(
      "identity operation or verifier mismatch",
    )
  }
  let scopes = bundle.scopes()
  if scopes.length() != 2 ||
    !scopes.any(scope => {
      scope.operation() == @contract.ar7v_link_scope_operation
    }) ||
    !scopes.any(scope => {
      scope.operation() == identity_operation.assurance_scopes()[0]
    }) ||
    scopes.any(scope => {
      scope.subject() != bundle.runnable_digest() ||
      scope.environment() != @contract.ar7v_target_identity
    }) {
    raise @verification_run.VerifierRejected("bundle atomic scope set mismatch")
  }
  let evidence = bundle.evidence()
  if evidence.length() != 4 {
    raise @verification_run.VerifierRejected("bundle evidence set is not exact")
  }
  let environment_ref = exact_evidence(
    evidence, "lockwire.native.npcap.environment", "isochronon.ar7v.windows-npcap-environment.v1",
  )
  let result_ref = exact_evidence(
    evidence,
    @moonecat.isochronon_provider_package_id(),
    identity_operation.result_schema_id(),
  )
  let trace_ref = exact_evidence(
    evidence, "lockwire.trace", "lockwire.run-trace-artifact.v2",
  )
  let capture_ref = exact_evidence(
    evidence, "lockwire.capture.pcapng", "lockwire.pcapng-capture.v1",
  )
  let environment_bytes = load_node(
    storage,
    environment_ref.digest_hex(),
    @storage.EvidenceBlobNode,
  ).canonical_payload()
  if @contract.ar7v_raw_sha256_hex(environment_bytes) !=
    environment_ref.digest_hex() {
    raise @verification_run.VerifierRejected("environment digest mismatch")
  }
  let environment = @contract.Ar7vEnvironmentEvidence::parse(environment_bytes)
  if environment.verifier_sha256() != expected_verifier_sha256 {
    raise @verification_run.VerifierRejected(
      "environment verifier SHA-256 mismatch",
    )
  }
  let result_bytes = load_node(
    storage,
    result_ref.digest_hex(),
    @storage.EvidenceBlobNode,
  ).canonical_payload()
  let trace_bytes = load_node(
    storage,
    trace_ref.digest_hex(),
    @storage.EvidenceBlobNode,
  ).canonical_payload()
  let capture_bytes = load_node(
    storage,
    capture_ref.digest_hex(),
    @storage.EvidenceBlobNode,
  ).canonical_payload()
  let capture_policy = @pcapng.PcapngCapturePolicy::verification_target(
    environment.capture_interface(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected("capture policy: \{Repr(error)}")
  }
  let tshark_stdout = run_tshark(
    capture_bytes,
    capture_policy,
    @moonecat_verification.identity_tshark_fields(),
  )
  let report = @moonecat_verification.verify_identity_external_evidence(
    result_bytes~,
    result_digest=result_ref.digest_hex(),
    trace_bytes~,
    trace_digest=trace_ref.digest_hex(),
    capture_bytes~,
    capture_digest=capture_ref.digest_hex(),
    capture_interface=environment.capture_interface(),
    tshark_stdout~,
    expected_topology_digest=environment.expected_topology_digest(),
    expected_policy_digest=environment.expected_policy_digest(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected("external join: \{Repr(error)}")
  }
  let assessed_at_ns = @os_native.native_utc_now_ns() catch {
    error =>
      raise @verification_run.VerifierRejected("UTC clock: \{Repr(error)}")
  }
  let artifacts = [bundle_digest]
  for reference in evidence {
    artifacts.push(reference.digest_hex())
  }
  let assessments = scopes.map(scope => {
    @isoassurance.AssuranceAssessment::new(
      status=@isoassurance.Passed,
      scope~,
      policy=bundle.assurance_policy(),
      verifier_id=bundle.verifier_id(),
      assessed_at_ns~,
      artifact_digests=artifacts,
      detail=report.detail() +
        "; mapping=" +
        report.mapping_digest() +
        "; packets=" +
        report.packet_count().to_string() +
        "; transactions=" +
        report.transaction_count().to_string(),
    ) catch {
      error =>
        raise @verification_run.VerifierRejected("assessment: \{Repr(error)}")
    }
  })
  @contract.ar7v_assess_response_text(assessments)
}

///|
fn exact_evidence(
  evidence : Array[@verification_run.VerificationEvidenceReference],
  owner : String,
  schema : String,
) -> @verification_run.VerificationEvidenceReference raise @verification_run.VerificationRunError {
  let matches = evidence.filter(item => {
    item.owner() == owner && item.schema_id() == schema
  })
  if matches.length() != 1 {
    raise @verification_run.VerifierRejected(
      "missing or ambiguous evidence: " + owner,
    )
  }
  matches[0]
}

///|
fn run_tshark(
  capture_bytes : Bytes,
  policy : @pcapng.PcapngCapturePolicy,
  fields : Array[String],
) -> Bytes raise @verification_run.VerificationRunError {
  let capture = @pcapng.parse_pcapng_capture(capture_bytes, policy) catch {
    error =>
      raise @verification_run.VerifierRejected("capture parse: \{Repr(error)}")
  }
  let tool = @pcapng.HostToolIdentity::windows_tshark(
    absolute_path="C:\\Program Files\\Wireshark\\tshark.exe",
    version="4.6.3",
    sha256="c578828b63b0c37d9bf56d59351fff86b00aa61d8d54170ca881138f25ac8703",
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "tshark identity: \{Repr(error)}",
      )
  }
  let plan = @pcapng.TsharkOraclePlan::new(tool~, capture~, fields~) catch {
    error =>
      raise @verification_run.VerifierRejected("tshark plan: \{Repr(error)}")
  }
  let process = @native_process.NativeHostProcessPort::new()
  let deadline = @clock.DomainInstant::new(
    domain=@clock.DomainId::new(name="native-monotonic"),
    ns=@native_process.host_process_now_ns() + 5_000_000_000L,
  )
  let id = @pcapng.HostProcessPort::spawn(process, plan.request(deadline)) catch {
    error =>
      raise @verification_run.VerifierRejected("tshark spawn: \{Repr(error)}")
  }
  let stdout : Array[Byte] = []
  let stderr : Array[Byte] = []
  try {
    while true {
      append_bounded(
        stdout,
        verifier_read_stdout(process, id, 64 * 1024),
        1024 * 1024,
      )
      append_bounded(stderr, verifier_read_stderr(process, id, 4096), 64 * 1024)
      match verifier_wait(process, id, deadline) {
        Some(exit) => {
          verifier_drain_process_output(process, id, deadline, stdout, stderr)
          guard verifier_wait(process, id, deadline) is Some(final_exit) else {
            raise @verification_run.VerifierRejected(
              "tshark exit observation regressed",
            )
          }
          if exit.exit_code() != 0 ||
            exit.timed_out() ||
            !final_exit.succeeded() {
            raise @verification_run.VerifierRejected(
              "tshark failed: exit=" +
              exit.exit_code().to_string() +
              ";final-exit=" +
              final_exit.exit_code().to_string() +
              ";stdout-complete=" +
              final_exit.stdout_complete().to_string() +
              ";stderr-complete=" +
              final_exit.stderr_complete().to_string() +
              ";stderr=" +
              @utf8.decode_lossy(Bytes::from_array(stderr)),
            )
          }
          return Bytes::from_array(stdout)
        }
        None => @native_process.host_process_pause_one_millisecond()
      }
    }
    raise @verification_run.VerifierRejected("tshark loop terminated")
  } catch {
    error => {
      ignore(@pcapng.HostProcessPort::terminate(process, id) catch { _ => () })
      raise error
    }
  }
}

///|
fn verifier_drain_process_output(
  process : @native_process.NativeHostProcessPort,
  id : @pcapng.HostProcessId,
  deadline : @clock.DomainInstant,
  stdout : Array[Byte],
  stderr : Array[Byte],
) -> Unit raise @verification_run.VerificationRunError {
  for ;; {
    append_bounded(
      stdout,
      verifier_read_stdout(process, id, 64 * 1024),
      1024 * 1024,
    )
    append_bounded(stderr, verifier_read_stderr(process, id, 4096), 64 * 1024)
    match verifier_wait(process, id, deadline) {
      Some(exit) if exit.stdout_complete() && exit.stderr_complete() => return
      _ => ()
    }
    if @native_process.host_process_now_ns() >= deadline.ns() {
      raise @verification_run.VerifierRejected("tshark output drain deadline")
    }
    @native_process.host_process_pause_one_millisecond()
  }
}

///|
fn verifier_read_stdout(
  process : @native_process.NativeHostProcessPort,
  id : @pcapng.HostProcessId,
  limit : Int,
) -> Bytes raise @verification_run.VerificationRunError {
  @pcapng.HostProcessPort::read_stdout(process, id, limit) catch {
    error =>
      raise @verification_run.VerifierRejected("process stdout: \{Repr(error)}")
  }
}

///|
fn verifier_read_stderr(
  process : @native_process.NativeHostProcessPort,
  id : @pcapng.HostProcessId,
  limit : Int,
) -> Bytes raise @verification_run.VerificationRunError {
  @pcapng.HostProcessPort::read_stderr(process, id, limit) catch {
    error =>
      raise @verification_run.VerifierRejected("process stderr: \{Repr(error)}")
  }
}

///|
fn verifier_wait(
  process : @native_process.NativeHostProcessPort,
  id : @pcapng.HostProcessId,
  deadline : @clock.DomainInstant,
) -> @pcapng.HostProcessExit? raise @verification_run.VerificationRunError {
  @pcapng.HostProcessPort::wait(process, id, deadline) catch {
    error =>
      raise @verification_run.VerifierRejected("process wait: \{Repr(error)}")
  }
}

///|
fn append_bounded(
  output : Array[Byte],
  chunk : Bytes,
  limit : Int,
) -> Unit raise @verification_run.VerificationRunError {
  if chunk.length() > limit - output.length() {
    raise @verification_run.VerifierRejected("process output exceeded bound")
  }
  for byte in chunk {
    output.push(byte)
  }
}

///|
fn ar7v_verifier_init_key() -> String raise @verification_run.VerificationRunError {
  let filesystem = open_key_root()
  let seed = match verifier_read_key(filesystem) {
    Some(existing) => existing
    None => {
      let generated = @os_native.native_secure_random_32() catch {
        error =>
          raise @verification_run.VerifierRejected("CSPRNG: \{Repr(error)}")
      }
      if generated.length() != 32 {
        raise @verification_run.VerifierRejected("CSPRNG failed")
      }
      verifier_write_key(filesystem, generated)
      generated
    }
  }
  if seed.length() != 32 {
    raise @verification_run.VerifierRejected("persisted signing seed length")
  }
  let public_key = @ed25519.derive_public_key(seed) catch {
    error =>
      raise @verification_run.VerifierRejected("public key: \{Repr(error)}")
  }
  let pinned_public_key = @contract.ar7v_public_key_from_hex(
    @contract.ar7v_verifier_public_key_hex,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "pinned public key: \{Repr(error)}",
      )
  }
  if public_key != pinned_public_key {
    raise @verification_run.VerifierRejected(
      "persisted signing key does not match the deployment trust pin",
    )
  }
  @contract.ar7v_init_response_text(public_key)
}

///|
fn ar7v_claim_signer_accepts_verifier_id(verifier_id : String) -> Bool {
  verifier_id == @contract.ar7v_verifier_id
}

///|
fn ar7v_claim_signer_accepts_assessment(
  assessment : @isoassurance.AssuranceAssessment,
  assessment_digest : String,
) -> Bool {
  assessment.digest_hex() == assessment_digest &&
  assessment.status() == @isoassurance.Passed &&
  ar7v_claim_signer_accepts_verifier_id(assessment.verifier_id())
}

///|
fn ar7v_verifier_sign(
  assessment_digest : String,
  expected_verifier_sha256 : String,
) -> String raise @verification_run.VerificationRunError {
  let storage = open_cas()
  let node = load_node(
    storage,
    assessment_digest,
    @storage.AssuranceAssessmentNode,
  )
  let assessment = @isoassurance.AssuranceAssessment::from_canonical_bytes(
    node.canonical_payload(),
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "assessment reopen: \{Repr(error)}",
      )
  }
  let eligible = if assessment.verifier_id() ==
    @composition.moonecat_full_run_verifier_identity() {
    ar7v_full_run_signer_accepts_assessment(
      storage, assessment, assessment_digest, expected_verifier_sha256,
    )
  } else {
    ar7v_claim_signer_accepts_assessment(assessment, assessment_digest)
  }
  if !eligible {
    raise @verification_run.VerifierRejected("assessment is not claim eligible")
  }
  let issued_at_ns = @os_native.native_utc_now_ns() catch {
    error =>
      raise @verification_run.VerifierRejected("UTC clock: \{Repr(error)}")
  }
  let expires_at_ns = issued_at_ns + 3_600_000_000_000L
  let body = @isoassurance.VerificationClaimBody::from_passed_assessment(
    assessment~,
    key_id=@contract.ar7v_verifier_key_id,
    issued_at_ns~,
    expires_at_ns~,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected("claim body: \{Repr(error)}")
  }
  let key_filesystem = open_key_root()
  guard verifier_read_key(key_filesystem) is Some(seed) else {
    raise @verification_run.VerifierRejected("signing key is not initialized")
  }
  if seed.length() != 32 {
    raise @verification_run.VerifierRejected("signing key length")
  }
  let signer_public_key = @ed25519.derive_public_key(seed) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "signing public key: \{Repr(error)}",
      )
  }
  let pinned_public_key = @contract.ar7v_public_key_from_hex(
    @contract.ar7v_verifier_public_key_hex,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "pinned public key: \{Repr(error)}",
      )
  }
  if signer_public_key != pinned_public_key {
    raise @verification_run.VerifierRejected(
      "signing key does not match the deployment trust pin",
    )
  }
  let signature = @ed25519.sign(seed, body.signing_bytes()) catch {
    error =>
      raise @verification_run.VerifierRejected("signature: \{Repr(error)}")
  }
  @contract.ar7v_sign_response_text(
    key_id=@contract.ar7v_verifier_key_id,
    issued_at_ns~,
    expires_at_ns~,
    signature~,
  )
}

///|
fn ar7v_full_run_signer_accepts_assessment(
  storage : @storage.FileStorage[
    @storage_native.NativeDirectoryStorageFileSystem,
  ],
  assessment : @isoassurance.AssuranceAssessment,
  assessment_digest : String,
  expected_verifier_sha256 : String,
) -> Bool raise @verification_run.VerificationRunError {
  let composition = @composition.exact_vt_ex_ca20_full_run_project_composition(
    @model.Native,
  ) catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run signer composition: \{Repr(error)}",
      )
  }
  if assessment.digest_hex() != assessment_digest ||
    !ar7v_full_run_assessment_shape_is_claimable(assessment, composition) {
    return false
  }
  let now_ns = ar7v_full_run_utc_now_ns()
  if !ar7v_full_run_assessment_time_is_fresh(
      assessment.assessed_at_ns(),
      now_ns,
    ) {
    return false
  }
  let artifacts = assessment.artifact_digests()
  let typed_artifacts : Array[(@storage.ArtifactNodeKind, String)] = []
  for digest in artifacts {
    let node = @storage.ArtifactStore::get(storage, digest) catch {
      error =>
        raise @verification_run.VerifierRejected(
          "full-run signer CAS read: \{Repr(error)}",
        )
    }
    guard node is Some(value) else { return false }
    if value.artifact_digest() != digest {
      return false
    }
    typed_artifacts.push((value.kind(), digest))
  }
  guard ar7v_unique_run_artifact_digest(typed_artifacts) is Some(bundle_digest) else {
    return false
  }
  let bundle_node = load_node(storage, bundle_digest, @storage.RunArtifactNode)
  let bundle = @verification_run.VerificationRunBundleView::from_canonical_bytes(
    bundle_node.canonical_payload(),
  ) catch {
    _ => return false
  }
  if bundle.digest_hex() != bundle_digest ||
    bundle.verifier_id() != assessment.verifier_id() {
    return false
  }
  let response = moonecat_full_run_verifier_assess(
    storage,
    bundle,
    bundle_digest,
    expected_verifier_sha256,
    assessment.assessed_at_ns(),
  )
  let reassessed = @contract.decode_ar7v_assess_response(@utf8.encode(response)) catch {
    _ => return false
  }
  reassessed.any(value => value.digest_hex() == assessment_digest)
}

///|
fn ar7v_full_run_utc_now_ns() -> Int64 raise @verification_run.VerificationRunError {
  @os_native.native_utc_now_ns() catch {
    error =>
      raise @verification_run.VerifierRejected(
        "full-run UTC clock: \{Repr(error)}",
      )
  }
}

///|
fn ar7v_full_run_assessment_time_is_fresh(
  assessed_at_ns : Int64,
  now_ns : Int64,
) -> Bool {
  assessed_at_ns >= 1_577_836_800_000_000_000L &&
  assessed_at_ns <= now_ns &&
  now_ns - assessed_at_ns <= 60_000_000_000L
}

///|
fn ar7v_full_run_assessment_shape_is_claimable(
  assessment : @isoassurance.AssuranceAssessment,
  composition : @composition.MoonEcatFullRunProjectComposition,
) -> Bool {
  let scope = assessment.scope()
  let v1_operations = composition
    .live_assurance_plan()
    .entries_for_track(@composition.V1OpPdoCoeTrack)
    .map(entry => entry.operation())
  let artifacts = assessment.artifact_digests()
  assessment.status() == @isoassurance.Passed &&
  assessment.verifier_id() == composition.verifier_id() &&
  assessment.policy() == composition.assurance_policy().reference() &&
  scope.subject() == composition.runnable().pin().digest_hex() &&
  scope.environment() == composition.target_identity() &&
  v1_operations.contains(scope.operation()) &&
  (artifacts.length() == 13 || artifacts.length() == 14)
}

///|
fn ar7v_unique_run_artifact_digest(
  artifacts : Array[(@storage.ArtifactNodeKind, String)],
) -> String? {
  let matches = artifacts.filter(item => item.0 == @storage.RunArtifactNode)
  match matches {
    [item] => Some(item.1)
    _ => None
  }
}

///|
fn open_key_root() -> @storage_native.NativeDirectoryStorageFileSystem raise @verification_run.VerificationRunError {
  @storage_native.NativeDirectoryStorageFileSystem::open(ar7v_key_root) catch {
    error =>
      raise @verification_run.VerifierRejected("key root: \{Repr(error)}")
  }
}

///|
fn verifier_read_key(
  filesystem : @storage_native.NativeDirectoryStorageFileSystem,
) -> Bytes? raise @verification_run.VerificationRunError {
  @storage.StorageFileSystem::read_file(filesystem, "verifier.seed") catch {
    error =>
      raise @verification_run.VerifierRejected("key read: \{Repr(error)}")
  }
}

///|
fn verifier_write_key(
  filesystem : @storage_native.NativeDirectoryStorageFileSystem,
  seed : Bytes,
) -> Unit raise @verification_run.VerificationRunError {
  @storage.StorageFileSystem::write_file(filesystem, "verifier.seed", seed) catch {
    error =>
      raise @verification_run.VerifierRejected("key write: \{Repr(error)}")
  }
  @storage.StorageFileSystem::flush_file(filesystem, "verifier.seed") catch {
    error =>
      raise @verification_run.VerifierRejected("key flush: \{Repr(error)}")
  }
}
