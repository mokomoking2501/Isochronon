///|
pub let moonecat_full_run_file_oracle_root : String = "C:\\Users\\afate\\Repos\\Isochronon\\_build\\moonecat-full-run\\oracle"

///|
pub struct MoonEcatFullRunNativeOperatorAuthorization {
  priv operator_id : String
  priv procedure_digest : String
  priv confirmation_evidence_digest : String
  priv oracle_id : String
  priv oracle_revision : Int
  priv oracle_binding_digest : String
}

///|
priv struct MoonEcatFullRunNativeSafetyReady {
  confirmed_at_ns : Int64
  expires_at_ns : Int64
}

///|
fn[F : @storage.StorageFileSystem] moonecat_full_run_native_store_preflight(
  filesystem : F,
  preflight : @fixed_target.FixedNpcapPreflightArtifact,
) -> Unit raise MoonEcatFullRunNativeError {
  @storage.StorageFileSystem::write_file(
    filesystem,
    "preflight.current",
    preflight.canonical_bytes(),
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "persist preflight artifact: \{Repr(error)}",
      )
  }
  @storage.StorageFileSystem::flush_file(filesystem, "preflight.current") catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "flush preflight artifact: \{Repr(error)}",
      )
  }
  @storage.StorageFileSystem::write_file(
    filesystem,
    "preflight.current.digest",
    @utf8.encode(preflight.digest_hex()),
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "persist preflight digest: \{Repr(error)}",
      )
  }
  @storage.StorageFileSystem::flush_file(filesystem, "preflight.current.digest") catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "flush preflight digest: \{Repr(error)}",
      )
  }
}

///|
fn[F : @storage.StorageFileSystem] moonecat_full_run_native_load_preflight(
  filesystem : F,
) -> @fixed_target.FixedNpcapPreflightArtifact raise MoonEcatFullRunNativeError {
  let artifact = @storage.StorageFileSystem::read_file(
    filesystem, "preflight.current",
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "load persisted preflight: \{Repr(error)}",
      )
  }
  let digest = @storage.StorageFileSystem::read_file(
    filesystem, "preflight.current.digest",
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "load persisted preflight digest: \{Repr(error)}",
      )
  }
  guard artifact is Some(bytes) && digest is Some(digest_bytes) else {
    raise InvalidMoonEcatFullRunNative(
      "persisted preflight artifact/digest is missing; run dry-run first",
    )
  }
  let expected_digest = @utf8.decode(digest_bytes) catch {
    _ =>
      raise InvalidMoonEcatFullRunNative(
        "persisted preflight digest is not UTF-8",
      )
  }
  let reopened = @fixed_target.FixedNpcapPreflightArtifact::from_canonical_bytes(
    bytes,
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "persisted preflight reopen: \{Repr(error)}",
      )
  }
  if reopened.digest_hex() != expected_digest {
    raise InvalidMoonEcatFullRunNative(
      "persisted preflight artifact/digest mismatch",
    )
  }
  reopened
}

///|
fn[F : @storage.StorageFileSystem] moonecat_full_run_native_safety_ready(
  filesystem : F,
  preflight_digest~ : String,
  preflight_observed_at_ns~ : Int64,
  authorization : MoonEcatFullRunNativeOperatorAuthorization,
  now_ns~ : Int64,
) -> MoonEcatFullRunNativeSafetyReady raise MoonEcatFullRunNativeError {
  let ready = @storage.StorageFileSystem::read_file(filesystem, "safety.ready") catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "safety ready descriptor: \{Repr(error)}",
      )
  }
  guard ready is Some(bytes) else {
    raise InvalidMoonEcatFullRunNative(
      "fresh safety ready descriptor is missing",
    )
  }
  let fields = moonecat_full_run_native_launch_parse_fields(bytes, 14)
  let confirmed_at_ns = moonecat_full_run_native_launch_parse_int64(
    "safety confirmation instant",
    fields[12],
  )
  let expires_at_ns = moonecat_full_run_native_launch_parse_int64(
    "safety confirmation expiry",
    fields[13],
  )
  if fields[0] != "isochronon.moonecat-full-run-safety-ready.v1" ||
    fields[1] != preflight_digest ||
    fields[2] != authorization.operator_id ||
    fields[3] != authorization.procedure_digest ||
    fields[4] != authorization.confirmation_evidence_digest ||
    fields[5] != authorization.oracle_id ||
    fields[6] != authorization.oracle_revision.to_string() ||
    fields[7] != authorization.oracle_binding_digest ||
    fields[8] != "true" ||
    fields[9] != "true" ||
    fields[10] != "true" ||
    fields[11] != "true" ||
    confirmed_at_ns < preflight_observed_at_ns ||
    confirmed_at_ns - preflight_observed_at_ns > 900_000_000_000L ||
    now_ns < confirmed_at_ns ||
    now_ns - preflight_observed_at_ns > 900_000_000_000L ||
    expires_at_ns <= now_ns ||
    expires_at_ns - confirmed_at_ns > 900_000_000_000L {
    raise InvalidMoonEcatFullRunNative(
      "safety ready descriptor is stale or does not match the fresh preflight and startup authorization",
    )
  }
  { confirmed_at_ns, expires_at_ns }
}

///|
pub fn MoonEcatFullRunNativeOperatorAuthorization::new(
  operator_id~ : String,
  procedure_digest~ : String,
  confirmation_evidence_digest~ : String,
  oracle_id~ : String,
  oracle_revision~ : Int,
  oracle_binding_digest~ : String,
  emergency_stop_verified~ : Bool,
  axis_mechanically_secured~ : Bool,
  load_path_safe~ : Bool,
  personnel_clear~ : Bool,
) -> MoonEcatFullRunNativeOperatorAuthorization raise MoonEcatFullRunNativeError {
  if operator_id.is_empty() ||
    operator_id.length() > 128 ||
    oracle_id.is_empty() ||
    oracle_id.length() > 128 ||
    oracle_revision <= 0 ||
    !moonecat_full_run_native_digest_valid(procedure_digest) ||
    !moonecat_full_run_native_digest_valid(confirmation_evidence_digest) ||
    !moonecat_full_run_native_digest_valid(oracle_binding_digest) ||
    !emergency_stop_verified ||
    !axis_mechanically_secured ||
    !load_path_safe ||
    !personnel_clear {
    raise InvalidMoonEcatFullRunNative(
      "native operator authorization requires exact identities, digests and four explicit safety confirmations",
    )
  }
  {
    operator_id,
    procedure_digest,
    confirmation_evidence_digest,
    oracle_id,
    oracle_revision,
    oracle_binding_digest,
  }
}

///|
pub struct MoonEcatFullRunPreparedNativeExecution {
  priv execution : MoonEcatFullRunNativeExecution[
    MoonEcatFullRunFileOraclePort[
      @storage_native.NativeDirectoryStorageFileSystem,
    ],
    @ar7v.Ar7vIndependentVerifierPort,
    @ar7v.Ar7vIndependentClaimIssuerPort,
  ]
}

///|
pub fn prepare_moonecat_full_run_native_execution(
  run_nonce~ : String,
  authorization~ : MoonEcatFullRunNativeOperatorAuthorization,
) -> MoonEcatFullRunPreparedNativeExecution raise MoonEcatFullRunNativeError {
  let oracle_filesystem = @storage_native.NativeDirectoryStorageFileSystem::open(
    moonecat_full_run_file_oracle_root,
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("oracle root: \{Repr(error)}")
  }
  let preflight = moonecat_full_run_native_load_preflight(oracle_filesystem)
  if preflight.status() != FixedNpcapPreflightReady {
    raise InvalidMoonEcatFullRunNative(
      "persisted fixed Npcap preflight is not Ready; execute-once remains blocked",
    )
  }
  let target = preflight.ready_target() catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "persisted fixed target: \{Repr(error)}",
      )
  }
  let composition = @composition.exact_vt_ex_ca20_full_run_project_composition(
    @model.Native,
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("composition: \{Repr(error)}")
  }
  let program = @composition.MoonEcatFullRunProgram::new(
    composition,
    cycle_count=@composition.moonecat_full_run_verification_cycle_count,
    run_nonce~,
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("program: \{Repr(error)}")
  }
  let oracle = @profile_cia402.Cia402EffectOracleIdentity::new(
    oracle_id=authorization.oracle_id,
    revision=authorization.oracle_revision,
    // This directory handoff is diagnostic transport, not an authenticated
    // independently deployed sensor. V1V must inject the real physical oracle.
    evidence_class=TransportEvidenceOnly,
    binding_digest=authorization.oracle_binding_digest,
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative("oracle identity: \{Repr(error)}")
  }
  let expectation = @profile_cia402.Cia402SafeOutputEffectExpectation::new(
    axis_id="ethercat-axis",
    profile_manifest_digest=@profile_cia402.cia402_profile_manifest().digest_hex(),
    safe_output_digest=@composition.moonecat_full_run_compiled_safe_output_digest(
      composition,
    ) catch {
      error =>
        raise InvalidMoonEcatFullRunNative("safe output digest: \{Repr(error)}")
    },
    expected_effect=NoObservedMotion,
    oracle~,
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative("effect expectation: \{Repr(error)}")
  }
  let now_ns = @native_process.host_process_now_ns()
  let safety_ready = moonecat_full_run_native_safety_ready(
    oracle_filesystem,
    preflight_digest=preflight.digest_hex(),
    preflight_observed_at_ns=preflight.observed_at_ns(),
    authorization,
    now_ns~,
  )
  let manifest = @composition.MoonEcatFullRunSafetyManifest::new(
    composition,
    program,
    preflight,
    target,
    expectation~,
    oracle~,
    manifest_id="moonecat-full-run." + run_nonce,
    revision=1,
    procedure_digest=authorization.procedure_digest,
    confirmation_evidence_digest=authorization.confirmation_evidence_digest,
    operator_id=authorization.operator_id,
    emergency_stop_verified=true,
    axis_mechanically_secured=true,
    load_path_safe=true,
    personnel_clear=true,
    confirmed_at_ns=safety_ready.confirmed_at_ns,
    expires_at_ns=safety_ready.expires_at_ns,
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative("safety manifest: \{Repr(error)}")
  }
  let execute_guard = @composition.MoonEcatFullRunExecuteGuard::new(
    composition,
    program,
    target,
    manifest~,
    oracle~,
    execute_nonce=run_nonce + ".execute-once",
    armed_at_ns=now_ns,
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("execute guard: \{Repr(error)}")
  }
  let tool = @ar7v_deployment.ar7v_verifier_tool() catch {
    error => raise InvalidMoonEcatFullRunNative("verifier tool: \{Repr(error)}")
  }
  let public_key = @ar7v_deployment.ar7v_verifier_public_key() catch {
    error =>
      raise InvalidMoonEcatFullRunNative("verifier public key: \{Repr(error)}")
  }
  let verifier_deployment = @composition.MoonEcatFullRunVerifierDeployment::new(
    tool,
    target.tshark(),
    public_key~,
  ) catch {
    error =>
      raise InvalidMoonEcatFullRunNative("verifier deployment: \{Repr(error)}")
  }
  let cas_filesystem = @storage_native.NativeDirectoryStorageFileSystem::open(
    @ar7v_contract.ar7v_cas_root,
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("CAS root: \{Repr(error)}")
  }
  let oracle_port = MoonEcatFullRunFileOraclePort::new(
    filesystem=oracle_filesystem,
    oracle~,
    pause_one_millisecond=@native_process.host_process_pause_one_millisecond,
    now_ns=@native_process.host_process_now_ns,
  )
  let verifier_port = @ar7v.Ar7vIndependentVerifierPort::new(
    tool,
    verifier_id=composition.verifier_id(),
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("verifier port: \{Repr(error)}")
  }
  let claim_issuer = @ar7v.Ar7vIndependentClaimIssuerPort::new(
    tool,
    public_key,
    verifier_id=composition.verifier_id(),
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("claim issuer: \{Repr(error)}")
  }
  let execution = MoonEcatFullRunNativeExecution::new(
    preflight,
    target,
    composition,
    program,
    manifest~,
    oracle~,
    verifier_deployment~,
    execute_guard~,
    oracle_port~,
    verifier_port~,
    claim_issuer~,
    filesystem=cas_filesystem,
  )
  { execution, }
}

///|
pub fn MoonEcatFullRunPreparedNativeExecution::execute_once(
  self : MoonEcatFullRunPreparedNativeExecution,
) -> @verification_run.VerificationRunResult raise MoonEcatFullRunNativeError {
  self.execution.execute_once(explicit_execute_once=true)
}

///|
pub fn moonecat_full_run_native_dry_run(
  run_nonce~ : String,
) -> @composition.MoonEcatFullRunGuardedDryRunReport raise MoonEcatFullRunNativeError {
  let preflight_result = @fixed_target.run_fixed_npcap_preflight() catch {
    error => raise InvalidMoonEcatFullRunNative("preflight: \{Repr(error)}")
  }
  let preflight = preflight_result.artifact()
  let oracle_filesystem = @storage_native.NativeDirectoryStorageFileSystem::open(
    moonecat_full_run_file_oracle_root,
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("oracle root: \{Repr(error)}")
  }
  moonecat_full_run_native_store_preflight(oracle_filesystem, preflight)
  let composition = @composition.exact_vt_ex_ca20_full_run_project_composition(
    @model.Native,
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("composition: \{Repr(error)}")
  }
  let program = @composition.MoonEcatFullRunProgram::new(
    composition,
    cycle_count=@composition.moonecat_full_run_verification_cycle_count,
    run_nonce~,
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("program: \{Repr(error)}")
  }
  @composition.MoonEcatFullRunGuardedDryRunReport::new(
    composition,
    program,
    preflight,
    manifest=None,
    oracle=None,
    now_ns=@native_process.host_process_now_ns(),
  ) catch {
    error => raise InvalidMoonEcatFullRunNative("dry-run: \{Repr(error)}")
  }
}

///|
fn moonecat_full_run_native_digest_valid(value : String) -> Bool {
  value.length() == 64 &&
  value.all(char => (char >= '0' && char <= '9') || (char >= 'a' && char <= 'f'))
}

///|
fn moonecat_full_run_native_launch_parse_fields(
  bytes : Bytes,
  expected_count : Int,
) -> Array[String] raise MoonEcatFullRunNativeError {
  if bytes.is_empty() || bytes.length() > 64 * 1024 {
    raise InvalidMoonEcatFullRunNative("canonical launch descriptor size")
  }
  let fields : Array[String] = []
  let mut cursor = 0
  while cursor < bytes.length() {
    if fields.length() >= expected_count {
      raise InvalidMoonEcatFullRunNative(
        "canonical launch descriptor has trailing fields",
      )
    }
    let start = cursor
    let mut length = 0
    while cursor < bytes.length() && bytes[cursor] != b':' {
      let digit = bytes[cursor].to_int() - b'0'.to_int()
      if digit < 0 || digit > 9 || cursor - start > 6 {
        raise InvalidMoonEcatFullRunNative(
          "canonical launch descriptor field length",
        )
      }
      length = length * 10 + digit
      cursor += 1
    }
    if cursor == start ||
      cursor >= bytes.length() ||
      (cursor - start > 1 && bytes[start] == b'0') {
      raise InvalidMoonEcatFullRunNative(
        "canonical launch descriptor field length is not minimal",
      )
    }
    cursor += 1
    if length > 16 * 1024 || cursor + length > bytes.length() {
      raise InvalidMoonEcatFullRunNative(
        "canonical launch descriptor field is truncated",
      )
    }
    fields.push(
      @utf8.decode(Bytes::makei(length, index => bytes[cursor + index])) catch {
        _ =>
          raise InvalidMoonEcatFullRunNative(
            "canonical launch descriptor field is not UTF-8",
          )
      },
    )
    cursor += length
  }
  if fields.length() != expected_count {
    raise InvalidMoonEcatFullRunNative(
      "canonical launch descriptor field count",
    )
  }
  fields
}

///|
fn moonecat_full_run_native_launch_parse_int64(
  label : String,
  value : String,
) -> Int64 raise MoonEcatFullRunNativeError {
  let parsed = @string.parse_int64(value[:]) catch {
    _ => raise InvalidMoonEcatFullRunNative(label + " is not an integer")
  }
  if parsed.to_string() != value {
    raise InvalidMoonEcatFullRunNative(label + " is not canonical")
  }
  parsed
}
