///|
fn native_cli_digest(char : Char) -> String {
  let builder = StringBuilder()
  for _ in 0..<64 {
    builder.write_char(char)
  }
  builder.to_string()
}

///|
fn native_cli_execute_args() -> Array[String] {
  [
    "native",
    "--execute-once",
    "--operator-id",
    "operator-1",
    "--procedure-digest",
    native_cli_digest('a'),
    "--confirmation-digest",
    native_cli_digest('b'),
    "--oracle-id",
    "oracle.motion-sensor-1",
    "--oracle-revision",
    "1",
    "--oracle-binding-digest",
    native_cli_digest('c'),
    "--emergency-stop-verified",
    "--axis-mechanically-secured",
    "--load-path-safe",
    "--personnel-clear",
  ]
}

///|
test "native CLI defaults to dry-run and requires exact execute-once safety set" {
  assert_true(moonecat_full_run_native_cli_command(["native"]) is NativeDryRun)
  assert_true(
    moonecat_full_run_native_cli_command(["native", "--dry-run"])
    is NativeDryRun,
  )
  assert_true(
    moonecat_full_run_native_cli_command(["native", "--help"]) is NativeShowHelp,
  )
  assert_true(
    moonecat_full_run_native_cli_command(native_cli_execute_args())
    is NativeExecuteOnce(_),
  )
  assert_true(moonecat_full_run_native_help.contains("never opens Npcap"))
  assert_true(moonecat_full_run_native_help.contains("server-owned"))
}

///|
test "native CLI rejects omissions duplicates and client authority fields" {
  let missing = native_cli_execute_args()
  ignore(missing.pop())
  assert_true(moonecat_full_run_native_cli_command(missing) is NativeReject(_))
  let duplicate = native_cli_execute_args()
  duplicate.push("--execute-once")
  assert_true(
    moonecat_full_run_native_cli_command(duplicate) is NativeReject(_),
  )
  for field in ["--manifest-digest", "--grant", "--oracle-path"] {
    let client = native_cli_execute_args()
    client.push(field)
    client.push("client-value")
    assert_true(moonecat_full_run_native_cli_command(client) is NativeReject(_))
  }
}

///|
test "native CLI live state never turns post-permit failure into false" {
  @debug.assert_eq(
    moonecat_full_run_native_live_state([
      (
        @verification_run.ProviderOperationStage,
        @verification_run.StageCompleted,
      ),
    ]),
    ("provider-executed", "true"),
  )
  @debug.assert_eq(
    moonecat_full_run_native_live_state([
      (@verification_run.BackendOpenStage, @verification_run.StageCompleted),
      (
        @verification_run.ProviderOperationStage,
        @verification_run.StageFailedAfterPermit,
      ),
    ]),
    ("provider-attempted", "unknown"),
  )
  @debug.assert_eq(
    moonecat_full_run_native_live_state([
      (@verification_run.CaptureStartStage, @verification_run.StageCompleted),
    ]),
    ("capture-started", "true"),
  )
  @debug.assert_eq(
    moonecat_full_run_native_live_state([]),
    ("not-started", "false"),
  )
  assert_true(
    moonecat_full_run_native_effectful_failure(
      @native_entry.InvalidMoonEcatFullRunNative("fixture"),
    ).contains("live_executed=unknown"),
  )
}
