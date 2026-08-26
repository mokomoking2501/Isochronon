///|
priv enum MoonEcatFullRunNativeCliCommand {
  NativeShowHelp
  NativeDryRun
  NativeExecuteOnce(@native_entry.MoonEcatFullRunNativeOperatorAuthorization)
  NativeReject(String)
}

///|
let moonecat_full_run_native_help : String =
  #|Usage: moonecat_full_run_native
  #|       moonecat_full_run_native --dry-run
  #|       moonecat_full_run_native --execute-once --operator-id ID
  #|         --procedure-digest SHA256 --confirmation-digest SHA256
  #|         --oracle-id ID --oracle-revision N --oracle-binding-digest SHA256
  #|         --emergency-stop-verified --axis-mechanically-secured
  #|         --load-path-safe --personnel-clear
  #|
  #|Default is dry-run and never opens Npcap or starts capture. execute-once is
  #|accepted only with all server-owned startup safety inputs and an exact ready file
  #|oracle deployment; browser/client manifest, grant or path inputs are absent.

///|
fn moonecat_full_run_native_cli_command(
  args : Array[String],
) -> MoonEcatFullRunNativeCliCommand {
  if args.length() == 1 {
    return NativeDryRun
  }
  if args.length() == 2 && args[1] == "--help" {
    return NativeShowHelp
  }
  if args.length() == 2 && args[1] == "--dry-run" {
    return NativeDryRun
  }
  if !args.contains("--execute-once") ||
    args.filter(value => value == "--execute-once").length() != 1 {
    return NativeReject("exactly one --execute-once is required")
  }
  let known_values = [
    "--operator-id", "--procedure-digest", "--confirmation-digest", "--oracle-id",
    "--oracle-revision", "--oracle-binding-digest",
  ]
  let known_flags = [
    "--execute-once", "--emergency-stop-verified", "--axis-mechanically-secured",
    "--load-path-safe", "--personnel-clear",
  ]
  let mut index = 1
  while index < args.length() {
    let value = args[index]
    if known_flags.contains(value) {
      index = index + 1
    } else if known_values.contains(value) {
      if index + 1 >= args.length() || args[index + 1].has_prefix("--") {
        return NativeReject("missing value for " + value)
      }
      index = index + 2
    } else {
      return NativeReject("unknown native execution argument")
    }
  }
  for name in known_values {
    if args.filter(value => value == name).length() != 1 {
      return NativeReject("required option is missing or duplicated: " + name)
    }
  }
  for name in known_flags {
    if args.filter(value => value == name).length() != 1 {
      return NativeReject(
        "required safety flag is missing or duplicated: " + name,
      )
    }
  }
  let revision_text = moonecat_full_run_native_cli_value(
    args, "--oracle-revision",
  )
  let revision = @string.parse_int(revision_text[:]) catch {
    _ => return NativeReject("oracle revision is not an integer")
  }
  if revision.to_string() != revision_text {
    return NativeReject("oracle revision is not canonical")
  }
  let authorization = @native_entry.MoonEcatFullRunNativeOperatorAuthorization::new(
    operator_id=moonecat_full_run_native_cli_value(args, "--operator-id"),
    procedure_digest=moonecat_full_run_native_cli_value(
      args, "--procedure-digest",
    ),
    confirmation_evidence_digest=moonecat_full_run_native_cli_value(
      args, "--confirmation-digest",
    ),
    oracle_id=moonecat_full_run_native_cli_value(args, "--oracle-id"),
    oracle_revision=revision,
    oracle_binding_digest=moonecat_full_run_native_cli_value(
      args, "--oracle-binding-digest",
    ),
    emergency_stop_verified=true,
    axis_mechanically_secured=true,
    load_path_safe=true,
    personnel_clear=true,
  ) catch {
    error => return NativeReject("operator authorization: \{Repr(error)}")
  }
  NativeExecuteOnce(authorization)
}

///|
fn moonecat_full_run_native_cli_value(
  args : Array[String],
  name : String,
) -> String {
  for index in 1..<(args.length() - 1) {
    if args[index] == name {
      return args[index + 1]
    }
  }
  ""
}

///|
fn moonecat_full_run_native_nonce() -> String raise @native_entry.MoonEcatFullRunNativeError {
  let random = @os_native.native_secure_random_32() catch {
    error =>
      raise @native_entry.InvalidMoonEcatFullRunNative(
        "session CSPRNG: \{Repr(error)}",
      )
  }
  if random.length() != 32 {
    raise @native_entry.InvalidMoonEcatFullRunNative(
      "session CSPRNG did not return 32 octets",
    )
  }
  let builder = StringBuilder()
  for byte in random {
    builder.write_string(byte.to_hex())
  }
  "moonecat-full-run." + builder.to_string()
}

///|
fn main {
  match moonecat_full_run_native_cli_command(@env.args()) {
    NativeShowHelp => println(moonecat_full_run_native_help)
    NativeReject(detail) =>
      println(
        "schema=isochronon.moonecat-full-run-native-cli.v1 status=rejected live_executed=false detail=\"" +
        detail +
        "\"",
      )
    NativeDryRun => {
      let result = try {
        let nonce = moonecat_full_run_native_nonce()
        let report = @native_entry.moonecat_full_run_native_dry_run(
          run_nonce=nonce,
        )
        "schema=isochronon.moonecat-full-run-native-cli.v1 mode=dry-run status=completed live_executed=false ready=" +
        report.ready_for_execute_once().to_string() +
        " report=" +
        report.digest_hex() +
        " issues=" +
        report.issues().length().to_string()
      } catch {
        error =>
          "schema=isochronon.moonecat-full-run-native-cli.v1 mode=dry-run status=failed live_executed=false detail=\"\{Repr(error)}\""
      }
      println(result)
    }
    NativeExecuteOnce(authorization) => {
      let nonce = moonecat_full_run_native_nonce() catch {
        error => {
          println(moonecat_full_run_native_prepare_failure(error))
          return
        }
      }
      let prepared = @native_entry.prepare_moonecat_full_run_native_execution(
        run_nonce=nonce,
        authorization~,
      ) catch {
        error => {
          println(moonecat_full_run_native_prepare_failure(error))
          return
        }
      }
      let result = try {
        let executed = prepared.execute_once()
        guard executed.bundle() is Some(bundle) else {
          raise @native_entry.InvalidMoonEcatFullRunNative(
            "execute-once did not produce a terminal bundle",
          )
        }
        let (live_state, live_executed) = moonecat_full_run_native_live_state(
          bundle
          .stage_records()
          .map(record => (record.stage(), record.disposition())),
        )
        "schema=isochronon.moonecat-full-run-native-cli.v1 mode=execute-once status=completed live_state=" +
        live_state +
        " live_executed=" +
        live_executed +
        " terminal=" +
        bundle.terminal().label() +
        " bundle=" +
        bundle.digest_hex() +
        " assessments=" +
        executed.assessments().length().to_string() +
        " claims=" +
        executed.claims().length().to_string()
      } catch {
        error => moonecat_full_run_native_effectful_failure(error)
      }
      println(result)
    }
  }
}

///|
fn moonecat_full_run_native_live_state(
  stages : Array[
    (
      @verification_run.VerificationRunStage,
      @verification_run.VerificationStageDisposition,
    ),
  ],
) -> (String, String) {
  if stages.any(record => {
      record.0 == @verification_run.ProviderOperationStage &&
      record.1 == @verification_run.StageCompleted
    }) {
    ("provider-executed", "true")
  } else if stages.any(record => {
      record.0 == @verification_run.ProviderOperationStage &&
      record.1 == @verification_run.StageFailedAfterPermit
    }) {
    ("provider-attempted", "unknown")
  } else if stages.any(record => {
      record.0 == @verification_run.BackendOpenStage &&
      record.1 == @verification_run.StageCompleted
    }) {
    ("backend-opened", "true")
  } else if stages.any(record => {
      record.0 == @verification_run.BackendOpenStage &&
      record.1 == @verification_run.StageFailedAfterPermit
    }) {
    ("backend-open-attempted", "unknown")
  } else if stages.any(record => {
      (
        record.0 == @verification_run.CaptureStartStage ||
        record.0 == @verification_run.CaptureReadyStage
      ) &&
      record.1 == @verification_run.StageCompleted
    }) {
    ("capture-started", "true")
  } else if stages.any(record => {
      (
        record.0 == @verification_run.CaptureStartStage ||
        record.0 == @verification_run.CaptureReadyStage
      ) &&
      record.1 == @verification_run.StageFailedAfterPermit
    }) {
    ("capture-attempted", "unknown")
  } else {
    ("not-started", "false")
  }
}

///|
fn moonecat_full_run_native_prepare_failure(error : Error) -> String {
  "schema=isochronon.moonecat-full-run-native-cli.v1 mode=execute-once status=failed live_state=not-started live_executed=false detail=\"\{Repr(error)}\""
}

///|
fn moonecat_full_run_native_effectful_failure(error : Error) -> String {
  "schema=isochronon.moonecat-full-run-native-cli.v1 mode=execute-once status=failed live_state=unknown-after-effectful-attempt live_executed=unknown detail=\"\{Repr(error)}\""
}
