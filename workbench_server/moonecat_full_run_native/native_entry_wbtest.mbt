///|
test "native deadline is bounded by budget and safety manifest" {
  @debug.assert_eq(
    moonecat_full_run_native_deadline(1_000L, 10_000L, 2_000L),
    3_000L,
  )
  @debug.assert_eq(
    moonecat_full_run_native_deadline(1_000L, 2_500L, 2_000L),
    2_500L,
  )
  try moonecat_full_run_native_deadline(2_500L, 2_500L, 2_000L) catch {
    InvalidMoonEcatFullRunNative(detail) =>
      assert_true(detail.contains("expired"))
  } noraise {
    _ => fail("expired manifest produced a native deadline")
  }
}

///|
test "native canonical field encoding is byte exact and order sensitive" {
  let first = moonecat_full_run_native_fields(["alpha", "beta"])
  let second = moonecat_full_run_native_fields(["beta", "alpha"])
  @debug.assert_eq(first, b"5:alpha4:beta")
  assert_true(first != second)
}

///|
fn native_test_digest(char : Char) -> String {
  let builder = StringBuilder()
  for _ in 0..<64 {
    builder.write_char(char)
  }
  builder.to_string()
}

///|
test "file oracle requires ready identity and consumes only request-addressed response" {
  let oracle = try! @profile_cia402.Cia402EffectOracleIdentity::new(
    oracle_id="fixture.file-motion-sensor",
    revision=1,
    evidence_class=TransportEvidenceOnly,
    binding_digest=native_test_digest('a'),
  )
  let filesystem = @storage.MemoryStorageFileSystem::new()
  try! @storage.StorageFileSystem::write_file(
    filesystem,
    "oracle.ready",
    moonecat_full_run_native_fields([
      "isochronon.moonecat-full-run-file-oracle-ready.v1",
      oracle.digest_hex(),
      oracle.binding_digest(),
      oracle.evidence_class().label(),
    ]),
  )
  let port = try! MoonEcatFullRunFileOraclePort::new(
    filesystem~,
    oracle~,
    pause_one_millisecond=() => (),
    now_ns=() => 150L,
  )
  let expectation = try! @profile_cia402.Cia402SafeOutputEffectExpectation::new(
    axis_id="ethercat-axis",
    profile_manifest_digest=native_test_digest('b'),
    safe_output_digest=native_test_digest('c'),
    expected_effect=NoObservedMotion,
    oracle~,
  )
  let request = try! @profile_cia402.Cia402SafeOutputEffectOracleRequest::new(
    session_id="file-oracle-session",
    runnable_digest=native_test_digest('d'),
    program_digest=native_test_digest('e'),
    safety_manifest_digest=native_test_digest('f'),
    expectation~,
    observation_clock_domain="native-monotonic",
    observation_not_before_ns=100L,
    observation_deadline_ns=200L,
  )
  let evidence = try! @profile_cia402.Cia402EffectOracleEvidence::new(
    owner="fixture.motion-sensor",
    schema_id="fixture.motion-sensor.v1",
    canonical_bytes=b"no-motion-confirmed",
  )
  let observation = try! @profile_cia402.Cia402SafeOutputEffectObservation::new(
    request~,
    oracle~,
    status=EffectConfirmed,
    observed_at_ns=125L,
    evidence_digest=Some(evidence.digest_hex()),
    detail="fixture sensor confirmed no motion",
  )
  let prefix = "response." + request.digest_hex()
  for
    pair in [
      (prefix + ".observation", observation.canonical_bytes()),
      (prefix + ".observation.digest", @utf8.encode(observation.digest_hex())),
      (prefix + ".evidence.owner", @utf8.encode(evidence.owner())),
      (prefix + ".evidence.schema", @utf8.encode(evidence.schema_id())),
      (prefix + ".evidence.digest", @utf8.encode(evidence.digest_hex())),
      (prefix + ".evidence", evidence.canonical_bytes()),
    ] {
    try! @storage.StorageFileSystem::write_file(filesystem, pair.0, pair.1)
  }
  let result = try! @profile_cia402.Cia402SafeOutputEffectOraclePort::observe(
    port, request,
  )
  assert_false(result.physical_effect_pass_eligible(request, oracle))
  @debug.assert_eq(
    try! @storage.StorageFileSystem::read_file(
      filesystem, "request.current.digest",
    ),
    Some(@utf8.encode(request.digest_hex())),
  )
}

///|
test "file oracle rejects a physical-sensor identity" {
  let oracle = try! @profile_cia402.Cia402EffectOracleIdentity::new(
    oracle_id="fixture.masquerading-file-sensor",
    revision=1,
    evidence_class=IndependentPhysicalSensor,
    binding_digest=native_test_digest('a'),
  )
  let filesystem = @storage.MemoryStorageFileSystem::new()
  try! @storage.StorageFileSystem::write_file(
    filesystem,
    "oracle.ready",
    moonecat_full_run_native_fields([
      "isochronon.moonecat-full-run-file-oracle-ready.v1",
      oracle.digest_hex(),
      oracle.binding_digest(),
      oracle.evidence_class().label(),
    ]),
  )
  try
    MoonEcatFullRunFileOraclePort::new(
      filesystem~,
      oracle~,
      pause_one_millisecond=() => (),
      now_ns=() => 0L,
    )
  catch {
    InvalidMoonEcatFullRunNative(detail) =>
      assert_true(detail.contains("transport-only"))
  } noraise {
    _ => fail("file transport impersonated an independent physical sensor")
  }
}

///|
test "file oracle rejects missing ready deployment before any request" {
  let oracle = try! @profile_cia402.Cia402EffectOracleIdentity::new(
    oracle_id="fixture.missing-file-sensor",
    revision=1,
    evidence_class=TransportEvidenceOnly,
    binding_digest=native_test_digest('a'),
  )
  try
    MoonEcatFullRunFileOraclePort::new(
      filesystem=@storage.MemoryStorageFileSystem::new(),
      oracle~,
      pause_one_millisecond=() => (),
      now_ns=() => 0L,
    )
  catch {
    InvalidMoonEcatFullRunNative(detail) =>
      assert_true(detail.contains("missing"))
  } noraise {
    _ => fail("missing file oracle deployment was accepted")
  }
}

///|
test "native safety ready is fresh and bound to preflight plus startup authorization" {
  let authorization = try! MoonEcatFullRunNativeOperatorAuthorization::new(
    operator_id="operator-1",
    procedure_digest=native_test_digest('a'),
    confirmation_evidence_digest=native_test_digest('b'),
    oracle_id="oracle.motion-sensor-1",
    oracle_revision=1,
    oracle_binding_digest=native_test_digest('c'),
    emergency_stop_verified=true,
    axis_mechanically_secured=true,
    load_path_safe=true,
    personnel_clear=true,
  )
  let filesystem = @storage.MemoryStorageFileSystem::new()
  try! @storage.StorageFileSystem::write_file(
    filesystem,
    "safety.ready",
    moonecat_full_run_native_fields([
      "isochronon.moonecat-full-run-safety-ready.v1",
      native_test_digest('d'),
      "operator-1",
      native_test_digest('a'),
      native_test_digest('b'),
      "oracle.motion-sensor-1",
      "1",
      native_test_digest('c'),
      "true",
      "true",
      "true",
      "true",
      "120",
      "500",
    ]),
  )
  let ready = try! moonecat_full_run_native_safety_ready(
    filesystem,
    preflight_digest=native_test_digest('d'),
    preflight_observed_at_ns=110L,
    authorization,
    now_ns=150L,
  )
  @debug.assert_eq(ready.confirmed_at_ns, 120L)
  @debug.assert_eq(ready.expires_at_ns, 500L)
  try
    moonecat_full_run_native_safety_ready(
      filesystem,
      preflight_digest=native_test_digest('e'),
      preflight_observed_at_ns=110L,
      authorization,
      now_ns=150L,
    )
  catch {
    InvalidMoonEcatFullRunNative(detail) =>
      assert_true(detail.contains("stale"))
  } noraise {
    _ => fail("safety ready accepted a different preflight")
  }
  try
    moonecat_full_run_native_safety_ready(
      filesystem,
      preflight_digest=native_test_digest('d'),
      preflight_observed_at_ns=-900_000_000_000L,
      authorization,
      now_ns=150L,
    )
  catch {
    InvalidMoonEcatFullRunNative(detail) =>
      assert_true(detail.contains("stale"))
  } noraise {
    _ => fail("safety ready accepted a stale preflight")
  }
}
