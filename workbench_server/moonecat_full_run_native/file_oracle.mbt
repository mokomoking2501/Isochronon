///|
/// Fixed filesystem handoff to an independently deployed physical sensor.
/// Construction requires an exact ready descriptor; observing writes the
/// request before polling only request-addressed response files.
pub struct MoonEcatFullRunFileOraclePort[F] {
  priv filesystem : F
  priv oracle : @profile_cia402.Cia402EffectOracleIdentity
  priv pause_one_millisecond : () -> Unit
  priv now_ns : () -> Int64
}

///|
pub fn[F : @storage.StorageFileSystem] MoonEcatFullRunFileOraclePort::new(
  filesystem~ : F,
  oracle~ : @profile_cia402.Cia402EffectOracleIdentity,
  pause_one_millisecond~ : () -> Unit,
  now_ns~ : () -> Int64,
) -> MoonEcatFullRunFileOraclePort[F] raise MoonEcatFullRunNativeError {
  if oracle.evidence_class() != TransportEvidenceOnly {
    raise InvalidMoonEcatFullRunNative(
      "file oracle is transport-only and cannot impersonate a physical sensor",
    )
  }
  let ready = @storage.StorageFileSystem::read_file(filesystem, "oracle.ready") catch {
    error =>
      raise InvalidMoonEcatFullRunNative(
        "file oracle ready descriptor: \{Repr(error)}",
      )
  }
  guard ready is Some(bytes) else {
    raise InvalidMoonEcatFullRunNative(
      "file oracle ready descriptor is missing",
    )
  }
  let expected = moonecat_full_run_native_fields([
    "isochronon.moonecat-full-run-file-oracle-ready.v1",
    oracle.digest_hex(),
    oracle.binding_digest(),
    oracle.evidence_class().label(),
  ])
  if bytes != expected {
    raise InvalidMoonEcatFullRunNative(
      "file oracle ready descriptor does not match the exact identity",
    )
  }
  { filesystem, oracle, pause_one_millisecond, now_ns }
}

///|
pub impl[F : @storage.StorageFileSystem] @profile_cia402.Cia402SafeOutputEffectOraclePort for MoonEcatFullRunFileOraclePort[
  F,
] with fn observe(self, request) {
  let prefix = "response." + request.digest_hex()
  moonecat_full_run_oracle_write(
    self.filesystem,
    "request.current",
    request.canonical_bytes(),
  )
  moonecat_full_run_oracle_write(
    self.filesystem,
    "request.current.digest",
    @utf8.encode(request.digest_hex()),
  )
  for ;; {
    let observation = moonecat_full_run_oracle_read_optional(
      self.filesystem,
      prefix + ".observation",
    )
    match observation {
      Some(observation_bytes) => {
        guard moonecat_full_run_oracle_read_optional(
            self.filesystem,
            prefix + ".observation.digest",
          )
          is Some(observation_digest_bytes) else {
          raise InvalidCia402EffectOracle(
            "file oracle observation digest is missing",
          )
        }
        let observation_digest = @utf8.decode(observation_digest_bytes) catch {
          _ =>
            raise InvalidCia402EffectOracle(
              "file oracle observation digest is not UTF-8",
            )
        }
        let reopened = @profile_cia402.Cia402SafeOutputEffectObservation::from_canonical_bytes(
          observation_bytes,
          request~,
          oracle=self.oracle,
          expected_digest=observation_digest,
        )
        guard moonecat_full_run_oracle_read_optional(
            self.filesystem,
            prefix + ".evidence.owner",
          )
          is Some(owner_bytes) &&
          moonecat_full_run_oracle_read_optional(
            self.filesystem,
            prefix + ".evidence.schema",
          )
          is Some(schema_bytes) &&
          moonecat_full_run_oracle_read_optional(
            self.filesystem,
            prefix + ".evidence.digest",
          )
          is Some(evidence_digest_bytes) &&
          moonecat_full_run_oracle_read_optional(
            self.filesystem,
            prefix + ".evidence",
          )
          is Some(evidence_bytes) else {
          raise InvalidCia402EffectOracle(
            "file oracle external evidence join is incomplete",
          )
        }
        let owner = @utf8.decode(owner_bytes) catch {
          _ => raise InvalidCia402EffectOracle("file oracle owner is not UTF-8")
        }
        let schema = @utf8.decode(schema_bytes) catch {
          _ =>
            raise InvalidCia402EffectOracle("file oracle schema is not UTF-8")
        }
        let evidence_digest = @utf8.decode(evidence_digest_bytes) catch {
          _ =>
            raise InvalidCia402EffectOracle(
              "file oracle evidence digest is not UTF-8",
            )
        }
        let evidence = @profile_cia402.Cia402EffectOracleEvidence::from_canonical_bytes(
          owner~,
          schema_id=schema,
          canonical_bytes=evidence_bytes,
          expected_digest=evidence_digest,
        )
        return @profile_cia402.Cia402SafeOutputEffectOracleResult::new(
          observation=reopened,
          evidence=Some(evidence),
        )
      }
      None => ()
    }
    let now = (self.now_ns)()
    if now >= request.observation_deadline_ns() {
      let observed_at_ns = request.observation_deadline_ns()
      let observation = @profile_cia402.Cia402SafeOutputEffectObservation::new(
        request~,
        oracle=self.oracle,
        status=EffectNotObserved,
        observed_at_ns~,
        evidence_digest=None,
        detail="file oracle response deadline elapsed",
      )
      return @profile_cia402.Cia402SafeOutputEffectOracleResult::new(
        observation~,
        evidence=None,
      )
    }
    (self.pause_one_millisecond)()
  }
  raise InvalidCia402EffectOracle("file oracle loop terminated")
}

///|
fn[F : @storage.StorageFileSystem] moonecat_full_run_oracle_write(
  filesystem : F,
  path : String,
  bytes : Bytes,
) -> Unit raise @profile_cia402.Cia402EffectOracleError {
  @storage.StorageFileSystem::write_file(filesystem, path, bytes) catch {
    error =>
      raise InvalidCia402EffectOracle(
        "file oracle write \{path}: \{Repr(error)}",
      )
  }
  @storage.StorageFileSystem::flush_file(filesystem, path) catch {
    error =>
      raise InvalidCia402EffectOracle(
        "file oracle flush \{path}: \{Repr(error)}",
      )
  }
}

///|
fn[F : @storage.StorageFileSystem] moonecat_full_run_oracle_read_optional(
  filesystem : F,
  path : String,
) -> Bytes? raise @profile_cia402.Cia402EffectOracleError {
  @storage.StorageFileSystem::read_file(filesystem, path) catch {
    error =>
      raise InvalidCia402EffectOracle(
        "file oracle read \{path}: \{Repr(error)}",
      )
  }
}
