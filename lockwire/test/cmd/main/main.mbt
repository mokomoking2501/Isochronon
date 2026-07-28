///|
/// Unified oracle-check entry point for D77 script thinning.
///
/// Transitional checker PowerShell scripts keep only their external actions
/// (invoke tshark, read a pcap/JSON file, compute SHA256) and delegate the
/// schema/field/policy validation to the MoonBit oracle packages. Oracle
/// correctness is verified by `moon test` fixtures in each owner package
/// (tshark: 22 tests, pcap: 7 tests, ...); this command is the runtime
/// dispatch surface thin ps1 wrappers call to apply an already-verified
/// oracle to a live artifact:
///
///   moon run lockwire/test/cmd/main -- oracle-check \
///     --oracle tshark-fields --fields-file <path> \
///     [--ether-type 0x88b5] [--min-packets N] [--allow-empty]
///   moon run lockwire/test/cmd/main -- oracle-check \
///     --oracle pcap-artifact --pcap-path <path> [...]
///   moon run lockwire/test/cmd/main -- oracle-check \
///     --oracle native-bundle|native-session|native-guarded-run| \
///              native-live-plan|native-handoff \
///     --json-file <path> [--require-ready] [--require-no-live]
///
/// Output is `oracle_check=PASS|FAIL ...` lines. Exit code 1 on FAIL.

///|
fn main {
  let args = @env.args()
  if args.length() >= 2 && args[1] == "oracle-check" {
    let oracle = parse_text_option(args, "--oracle", default="")
    match oracle {
      "tshark-fields" => run_tshark_fields_oracle(args)
      "pcap-artifact" => run_pcap_artifact_oracle(args)
      "native-bundle" => run_native_bundle_oracle(args)
      "native-session" => run_native_session_oracle(args)
      "native-guarded-run" => run_native_guarded_run_oracle(args)
      "native-live-plan" => run_native_live_plan_oracle(args)
      "native-handoff" => run_native_handoff_oracle(args)
      "native-stub-catalog" => run_native_stub_catalog_oracle(args)
      "native-preflight-manifest" => run_native_preflight_manifest_oracle(args)
      "threadx-board-evidence" => run_threadx_board_evidence_oracle(args)
      "target-handoff" => run_target_handoff_oracle(args)
      "verification-kit" => run_verification_kit_oracle(args)
      "intake-closeout" => run_intake_closeout_oracle(args)
      "live-request" => run_live_request_oracle(args)
      "live-transcript" => run_live_transcript_oracle(args)
      "threadx-handoff" => run_threadx_handoff_oracle(args)
      "live-completion" => run_live_completion_oracle(args)
      "multitarget-suite" => run_multitarget_suite_oracle(args)
      "package-boundaries" => run_package_boundary_oracle(args)
      _ => println("oracle_check=FAIL reason=unknown-oracle oracle=\{oracle}")
    }
    return
  }
  println(
    "usage: moon run lockwire/test/cmd/main -- oracle-check --oracle <name> ...",
  )
  println(
    "oracles: tshark-fields, pcap-artifact, native-bundle, native-session, native-guarded-run, native-live-plan, native-handoff, native-stub-catalog, native-preflight-manifest, threadx-board-evidence, target-handoff, verification-kit, intake-closeout, live-request, live-transcript, threadx-handoff, live-completion, multitarget-suite, package-boundaries",
  )
}

///|
fn run_tshark_fields_oracle(args : Array[String]) -> Unit {
  let fields_file = parse_text_option(args, "--fields-file", default="")
  if fields_file == "" {
    println("oracle_check=FAIL reason=missing-fields-file oracle=tshark-fields")
    return
  }
  let text = @fs.read_file_to_string(fields_file) catch {
    _ =>
      return println(
        "oracle_check=FAIL reason=read-failed oracle=tshark-fields file=\{fields_file}",
      )
  }
  let requirement = build_tshark_requirement(args)
  let report = @tshark.tshark_fields_policy_report_from_text(text, requirement~)
  let status = if report.passes() { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=tshark-fields schema=\{@tshark.tshark_fields_policy_schema()}",
  )
  println(
    "frame_count=\{report.frame_count} total_frame_bytes=\{report.total_frame_bytes} ether_type_matches=\{report.ether_type_matches}",
  )
  println(
    "min_packets=\{report.min_packets} required_ether_type=\{report.required_ether_type} allow_empty=\{report.allow_empty}",
  )
  println(
    "parse_error_count=\{report.parse_error_count} requirement_error_count=\{report.requirement_error_count}",
  )
  if !report.passes() {
    @sys.exit(1)
  }
}

///|
fn run_pcap_artifact_oracle(args : Array[String]) -> Unit {
  let pcap_path = parse_text_option(args, "--pcap-path", default="")
  if pcap_path == "" {
    println("oracle_check=FAIL reason=missing-pcap-path oracle=pcap-artifact")
    return
  }
  let bytes = @fs.read_file_to_bytes(pcap_path) catch {
    _ =>
      return println(
        "oracle_check=FAIL reason=read-failed oracle=pcap-artifact file=\{pcap_path}",
      )
  }
  let requirement = build_pcap_requirement(args)
  let report = @pcap.pcap_artifact_policy_report_from_bytes(bytes, requirement~)
  let status = if report.passes() { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=pcap-artifact schema=\{@pcap.pcap_artifact_policy_schema()}",
  )
  println(
    "pcap_path=\{pcap_path} file_bytes=\{report.file_bytes} packet_count=\{report.packet_count}",
  )
  println(
    "linktype=\{report.linktype} ether_type_matches=\{report.ether_type_matches}",
  )
  println(
    "header_error_count=\{report.header_error_count} packet_error_count=\{report.packet_error_count} requirement_error_count=\{report.requirement_error_count}",
  )
  if !report.passes() {
    @sys.exit(1)
  }
}

// ─── JSON-summary oracles (native evidence chain) ──────────────────────────
// Each oracle has its own requirement struct; we construct per-oracle with
// defaults then flip the flags the ps1 surfaces. Correctness of the oracle
// itself is covered by `moon test` fixtures in the owner package.

///|
fn read_json_arg(args : Array[String], oracle_name : String) -> String? {
  let json_file = parse_text_option(args, "--json-file", default="")
  if json_file == "" {
    println("oracle_check=FAIL reason=missing-json-file oracle=\{oracle_name}")
    @sys.exit(1)
    return None
  }
  let bytes = @fs.read_file_to_bytes(json_file) catch {
    _ => {
      println(
        "oracle_check=FAIL reason=read-failed oracle=\{oracle_name} file=\{json_file}",
      )
      @sys.exit(1)
      Bytes::from_array([])
    }
  }
  let json = decode_json_file_bytes(bytes) catch {
    _ => {
      println(
        "oracle_check=FAIL reason=utf8-decode-failed oracle=\{oracle_name} file=\{json_file}",
      )
      @sys.exit(1)
      ""
    }
  }
  Some(json)
}

///|
fn decode_json_file_bytes(bytes : Bytes) -> String raise {
  let mut offset = 0
  if bytes.length() >= 3 &&
    bytes[0].to_int() == 0xef &&
    bytes[1].to_int() == 0xbb &&
    bytes[2].to_int() == 0xbf {
    offset = 3
  }
  if offset == 0 {
    @utf8.decode(bytes)
  } else {
    let out : Array[Byte] = []
    for i in offset..<bytes.length() {
      out.push(bytes[i])
    }
    @utf8.decode(Bytes::from_array(out))
  }
}

///|
fn finish_json_oracle(
  oracle_name : String,
  schema : String,
  passes : Bool,
) -> Unit {
  let status = if passes { "PASS" } else { "FAIL" }
  println("oracle_check=\{status} oracle=\{oracle_name} schema=\{schema}")
  if !passes {
    @sys.exit(1)
  }
}

///|
fn run_native_bundle_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "native-bundle") {
    Some(j) => j
    None => return
  }
  let base = @bundle.native_bundle_default_requirement()
  let req = {
    ..base,
    require_ready: has_flag(args, "--require-ready"),
    allow_unlisted_interface: has_flag(args, "--allow-unlisted-interface"),
    require_pcap_artifact_checks: has_flag(
      args, "--require-pcap-artifact-checks",
    ),
    require_pcap_tshark_checks: has_flag(args, "--require-pcap-tshark-checks"),
  }
  let report = @bundle.native_bundle_policy_report_from_json(
    json,
    requirement=req,
  )
  finish_json_oracle(
    "native-bundle",
    @bundle.native_bundle_policy_schema(),
    report.passes(),
  )
}

///|
fn run_native_session_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "native-session") {
    Some(j) => j
    None => return
  }
  let base = @session.native_session_default_no_live_requirement()
  let req = {
    ..base,
    require_ready: has_flag(args, "--require-ready"),
    allow_unlisted_interface: has_flag(args, "--allow-unlisted-interface"),
    require_pcap_artifact_checks: has_flag(
      args, "--require-pcap-artifact-checks",
    ),
    require_pcap_tshark_checks: has_flag(args, "--require-pcap-tshark-checks"),
  }
  let report = @session.native_session_policy_report_from_json(
    json,
    requirement=req,
  )
  finish_json_oracle(
    "native-session",
    @session.native_session_policy_schema(),
    report.passes(),
  )
}

///|
fn run_native_guarded_run_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "native-guarded-run") {
    Some(j) => j
    None => return
  }
  let base = @guarded.native_guarded_run_default_requirement()
  let req = {
    ..base,
    require_live_execution: has_flag(args, "--require-live-execution"),
    require_ready_bundle: has_flag(args, "--require-ready-bundle"),
    require_executed_live_commands: has_flag(
      args, "--require-executed-live-commands",
    ),
    require_pcap_artifact_checks: has_flag(
      args, "--require-pcap-artifact-checks",
    ),
    require_pcap_tshark_checks: has_flag(args, "--require-pcap-tshark-checks"),
  }
  let report = @guarded.native_guarded_run_policy_report_from_json(
    json,
    requirement=req,
  )
  finish_json_oracle(
    "native-guarded-run",
    @guarded.native_guarded_run_policy_schema(),
    report.passes(),
  )
}

///|
fn run_native_live_plan_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "native-live-plan") {
    Some(j) => j
    None => return
  }
  let base = @live_plan.native_live_plan_default_requirement()
  let req = {
    ..base,
    require_ready: has_flag(args, "--require-ready"),
    allow_unlisted_interface: has_flag(args, "--allow-unlisted-interface"),
    require_pcap_artifact_checks: has_flag(
      args, "--require-pcap-artifact-checks",
    ),
    require_pcap_tshark_checks: has_flag(args, "--require-pcap-tshark-checks"),
  }
  let report = @live_plan.native_live_plan_policy_report_from_json(
    json,
    requirement=req,
  )
  finish_json_oracle(
    "native-live-plan",
    @live_plan.native_live_plan_policy_schema(),
    report.passes(),
  )
}

///|
fn run_native_handoff_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "native-handoff") {
    Some(j) => j
    None => return
  }
  let base = @handoff.native_handoff_default_requirement()
  let req = {
    ..base,
    require_ready: has_flag(args, "--require-ready"),
    require_pcap_artifact_checks: has_flag(
      args, "--require-pcap-artifact-checks",
    ),
    require_pcap_tshark_checks: has_flag(args, "--require-pcap-tshark-checks"),
  }
  let report = @handoff.native_handoff_policy_report_from_json(
    json,
    requirement=req,
  )
  finish_json_oracle(
    "native-handoff",
    @handoff.native_handoff_policy_schema(),
    report.passes(),
  )
}

///|
/// Self-contained stub-catalog oracle: the catalog is hardcoded in the owner
/// package and the oracle verifies it without external input. The ps1 wrapper
/// just invokes this and surfaces PASS/FAIL; all moon.pkg parsing / C source
/// export / FFI source / include lattice / platform gate / header guard scans
/// are owned by the oracle (see NativeStubCatalogPolicyReport.replaces_*).
fn run_native_stub_catalog_oracle(args : Array[String]) -> Unit {
  let report = @native_stub_catalog.native_stub_catalog_policy_report()
  let status = if report.passes() { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=native-stub-catalog schema=\{@native_stub_catalog.native_stub_catalog_policy_schema()}",
  )
  println(
    "module_count=\{report.module_count} declared_c_file_count=\{report.declared_c_file_count} catalog_c_file_count=\{report.catalog_c_file_count} ledger_entry_count=\{report.ledger_entry_count}",
  )
  println(
    "module_report_failure_count=\{report.module_report_failure_count} ledger_report_failure_count=\{report.ledger_report_failure_count} helper_policy_failure_count=\{report.helper_policy_failure_count} fallback_policy_failure_count=\{report.fallback_policy_failure_count} roster_policy_failure_count=\{report.roster_policy_failure_count}",
  )
  // args accepted for CLI symmetry (no flags currently consumed)
  ignore(args)
  if !report.passes() {
    @sys.exit(1)
  }
}

///|
fn run_native_preflight_manifest_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "native-preflight-manifest") {
    Some(j) => j
    None => return
  }
  let req = build_native_preflight_manifest_requirement(args)
  let report = @native_preflight.native_preflight_manifest_policy_report_from_json(
    json,
    requirement=req,
  )
  println(
    "native_preflight_failures required_command=\{report.required_command_failure_count} command_shape=\{report.command_shape_failure_count} command_state=\{report.command_state_failure_count} no_live=\{report.no_live_policy_failure_count} live=\{report.live_policy_failure_count}",
  )
  finish_json_oracle(
    "native-preflight-manifest",
    @native_preflight.native_preflight_manifest_schema(),
    report.passes(),
  )
}

///|
fn build_native_preflight_manifest_requirement(
  args : Array[String],
) -> @native_preflight.NativePreflightPolicyRequirement {
  {
    require_no_live_attempt: has_flag(args, "--require-no-live-attempt"),
    require_live_attempt: has_flag(args, "--require-live-attempt"),
    allow_failed_commands: has_flag(args, "--allow-failed-commands"),
    require_udp_loopback_smoke: has_flag(args, "--require-udp-loopback-smoke"),
    require_npcap_interface_discovery: has_flag(
      args, "--require-npcap-interface-discovery",
    ),
    require_npcap_no_live_dry_runs: has_flag(
      args, "--require-npcap-no-live-dry-runs",
    ),
    require_raw_socket_interface_discovery: has_flag(
      args, "--require-raw-socket-interface-discovery",
    ),
    require_raw_socket_no_live_dry_runs: has_flag(
      args, "--require-raw-socket-no-live-dry-runs",
    ),
  }
}

///|
fn run_threadx_board_evidence_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "threadx-board-evidence") {
    Some(j) => j
    None => return
  }
  let req : @threadx_board.ThreadxBoardEvidencePolicyRequirement = {
    require_blocked_plan: has_flag(args, "--require-blocked-plan"),
    require_complete_evidence: has_flag(args, "--require-complete-evidence"),
    require_no_live_evidence: has_flag(args, "--require-no-live-evidence"),
  }
  let report = @threadx_board.threadx_board_evidence_policy_report_from_json(
    json,
    requirement=req,
  )
  finish_json_oracle(
    "threadx-board-evidence",
    @threadx_board.threadx_board_evidence_policy_schema(),
    report.passes(),
  )
}

///|
/// target-handoff digest-fact oracle: ps1 reads the plan JSON + computes the
/// commands-text SHA256 (external actions), then passes both here. The oracle
/// applies schema/status/policy validation via
/// target_handoff_digest_fact_policy_report_from_json.
fn run_target_handoff_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "target-handoff") {
    Some(j) => j
    None => return
  }
  let commands_text_sha256 = parse_fact_option(
    args,
    "--commands-text-sha256",
    default="",
  )
  let facts : @target_handoff.TargetHandoffDigestFacts = {
    commands_text_sha256,
  }
  let req : @target_handoff.TargetHandoffPolicyRequirement = {
    expected_target: parse_text_option(args, "--target", default=""),
    require_no_live_execution: has_flag(args, "--require-no-live"),
    require_host_commands: has_flag(args, "--require-host-commands"),
    require_blocked_embedded: has_flag(args, "--require-blocked-embedded"),
  }
  let report = @target_handoff.target_handoff_digest_fact_policy_report_from_json(
    json, facts,
  )
  let policy_report = @target_handoff.target_handoff_policy_report_from_json(
    json,
    requirement=req,
  )
  let passes = report.passes() && policy_report.passes()
  let status = if passes { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=target-handoff schema=\{@target_handoff.target_handoff_digest_fact_policy_schema()}",
  )
  println("target=\{report.target}")
  println(
    "digest_source_line_count=\{report.digest_source_line_count} commands_text_fact_mismatch_count=\{report.commands_text_fact_mismatch_count} parse_error_count=\{report.parse_error_count}",
  )
  println(
    "summary_policy_pass=\{policy_report.passes()} command_count=\{policy_report.command_count} host_command_shape_failure_count=\{policy_report.host_command_shape_failure_count} embedded_policy_failure_count=\{policy_report.embedded_policy_failure_count}",
  )
  if !passes {
    @sys.exit(1)
  }
}

///|
/// verification-kit digest-fact oracle: ps1 reads the kit JSON and referenced
/// D70/D71 summaries, then passes their digest facts here. The oracle keeps
/// schema/status/no-live policy in MoonBit and leaves file reads/SHA256 to ps1.
fn run_verification_kit_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "verification-kit") {
    Some(j) => j
    None => return
  }
  let facts : @verification_kit.BottomLayerVerificationKitDigestFacts = {
    multitarget_digest: parse_fact_option(
      args,
      "--multitarget-digest",
      default="",
    ),
    provider_digest: parse_fact_option(args, "--provider-digest", default=""),
  }
  let req : @verification_kit.BottomLayerVerificationKitPolicyRequirement = {
    allow_failed: has_flag(args, "--allow-failed"),
    require_ready: has_flag(args, "--require-ready"),
    require_no_live_execution: has_flag(args, "--require-no-live"),
    require_multitarget_suite: has_flag(args, "--require-multitarget-suite"),
    require_provider_manifest: has_flag(args, "--require-provider-manifest"),
    require_blocked_live_evidence: has_flag(
      args, "--require-blocked-live-evidence",
    ),
    require_provider_live_cli_migration: has_flag(
      args, "--require-provider-live-cli-migration",
    ),
  }
  let digest_report = @verification_kit.bottom_layer_verification_kit_digest_fact_policy_report_from_json(
    json, facts,
  )
  let policy_report = @verification_kit.bottom_layer_verification_kit_policy_report_from_json(
    json,
    requirement=req,
  )
  let passes = digest_report.passes() && policy_report.passes()
  let status = if passes { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=verification-kit schema=\{@verification_kit.bottom_layer_verification_kit_digest_fact_policy_schema()}",
  )
  println("status=\{policy_report.status}")
  println(
    "digest_source_line_count=\{digest_report.digest_source_line_count} digest_source_shape_failure_count=\{digest_report.digest_source_shape_failure_count} digest_source_mismatch_count=\{digest_report.digest_source_mismatch_count} cross_file_digest_mismatch_count=\{digest_report.cross_file_digest_mismatch_count} parse_error_count=\{digest_report.parse_error_count}",
  )
  println(
    "summary_policy_pass=\{policy_report.passes()} command_count=\{policy_report.command_count} blocked_live_evidence_failure_count=\{policy_report.blocked_live_evidence_failure_count} provider_live_cli_migration_failure_count=\{policy_report.provider_live_cli_migration_failure_count}",
  )
  if !passes {
    @sys.exit(1)
  }
}

///|
fn run_intake_closeout_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "intake-closeout") {
    Some(j) => j
    None => return
  }
  let facts : @intake_closeout.BottomLayerLiveIntakeCloseoutDigestFacts = {
    transcript_digest: parse_fact_option(
      args,
      "--transcript-digest",
      default="",
    ),
    completion_digest: parse_fact_option(
      args,
      "--completion-digest",
      default="",
    ),
  }
  let req : @intake_closeout.BottomLayerLiveIntakeCloseoutPolicyRequirement = {
    allow_failed: has_flag(args, "--allow-failed"),
    require_complete: has_flag(args, "--require-complete"),
    require_blocked: has_flag(args, "--require-blocked"),
    require_no_live_execution: has_flag(args, "--require-no-live"),
    require_transcript: has_flag(args, "--require-transcript"),
    require_completion: has_flag(args, "--require-completion"),
    require_alignment: !has_flag(args, "--allow-alignment-drift"),
  }
  let digest_report = @intake_closeout.bottom_layer_live_intake_closeout_digest_fact_policy_report_from_json(
    json, facts,
  )
  let policy_report = @intake_closeout.bottom_layer_live_intake_closeout_policy_report_from_json(
    json,
    requirement=req,
  )
  let passes = digest_report.passes() && policy_report.passes()
  let status = if passes { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=intake-closeout schema=\{@intake_closeout.bottom_layer_live_intake_closeout_digest_fact_policy_schema()}",
  )
  println("closeout_status=\{policy_report.closeout_status}")
  println(
    "digest_source_line_count=\{digest_report.digest_source_line_count} digest_source_shape_failure_count=\{digest_report.digest_source_shape_failure_count} digest_source_mismatch_count=\{digest_report.digest_source_mismatch_count} cross_file_digest_mismatch_count=\{digest_report.cross_file_digest_mismatch_count} parse_error_count=\{digest_report.parse_error_count}",
  )
  println(
    "summary_policy_pass=\{policy_report.passes()} command_count=\{policy_report.command_count} transcript_policy_failure_count=\{policy_report.transcript_policy_failure_count} completion_policy_failure_count=\{policy_report.completion_policy_failure_count}",
  )
  if !passes {
    @sys.exit(1)
  }
}

///|
fn run_live_request_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "live-request") {
    Some(j) => j
    None => return
  }
  let facts : @request.BottomLayerLiveRequestDigestFacts = {
    verification_kit_sha256: parse_fact_option(
      args,
      "--verification-kit-sha256",
      default="",
    ),
    verification_kit_digest: parse_fact_option(
      args,
      "--verification-kit-digest",
      default="",
    ),
    commands_text_sha256: parse_fact_option(
      args,
      "--commands-text-sha256",
      default="",
    ),
  }
  let req : @request.BottomLayerLiveRequestPolicyRequirement = {
    require_verification_kit: has_flag(args, "--require-verification-kit"),
    require_no_live_execution: has_flag(args, "--require-no-live"),
    require_all_targets: has_flag(args, "--require-all-targets"),
    require_completion_command: has_flag(args, "--require-completion-command"),
  }
  let digest_report = @request.bottom_layer_live_request_digest_fact_policy_report_from_json(
    json, facts,
  )
  let policy_report = @request.bottom_layer_live_request_policy_report_from_json(
    json,
    requirement=req,
  )
  let passes = digest_report.passes() && policy_report.passes()
  let status = if passes { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=live-request schema=\{@request.bottom_layer_live_request_digest_fact_policy_schema()}",
  )
  println("status=\{policy_report.status}")
  println(
    "digest_source_line_count=\{digest_report.digest_source_line_count} digest_source_shape_failure_count=\{digest_report.digest_source_shape_failure_count} digest_source_mismatch_count=\{digest_report.digest_source_mismatch_count} cross_file_digest_mismatch_count=\{digest_report.cross_file_digest_mismatch_count} parse_error_count=\{digest_report.parse_error_count}",
  )
  println(
    "summary_policy_pass=\{policy_report.passes()} target_count=\{policy_report.target_count} command_count=\{policy_report.command_count} completion_command_failure_count=\{policy_report.completion_command_failure_count}",
  )
  if !passes {
    @sys.exit(1)
  }
}

///|
fn run_live_transcript_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "live-transcript") {
    Some(j) => j
    None => return
  }
  let facts : @transcript.BottomLayerLiveTranscriptDigestFacts = {
    request_sha256: parse_fact_option(args, "--request-sha256", default=""),
    request_digest: parse_fact_option(args, "--request-digest", default=""),
    request_commands_text_sha256: parse_fact_option(
      args,
      "--request-commands-text-sha256",
      default="",
    ),
  }
  let req : @transcript.BottomLayerLiveTranscriptPolicyRequirement = {
    require_no_live_execution: has_flag(args, "--require-no-live"),
    require_pending_template: has_flag(args, "--require-pending-template"),
    require_complete_transcript: has_flag(args, "--require-complete-transcript"),
    require_request: has_flag(args, "--require-request"),
  }
  let digest_report = @transcript.bottom_layer_live_transcript_digest_fact_policy_report_from_json(
    json, facts,
  )
  let policy_report = @transcript.bottom_layer_live_transcript_policy_report_from_json(
    json,
    requirement=req,
  )
  let passes = digest_report.passes() && policy_report.passes()
  let status = if passes { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=live-transcript schema=\{@transcript.bottom_layer_live_transcript_digest_fact_policy_schema()}",
  )
  println("status=\{policy_report.status}")
  println(
    "digest_source_line_count=\{digest_report.digest_source_line_count} digest_source_shape_failure_count=\{digest_report.digest_source_shape_failure_count} digest_source_mismatch_count=\{digest_report.digest_source_mismatch_count} cross_file_digest_mismatch_count=\{digest_report.cross_file_digest_mismatch_count} parse_error_count=\{digest_report.parse_error_count}",
  )
  println(
    "summary_policy_pass=\{policy_report.passes()} command_slot_count=\{policy_report.command_slot_count} request_policy_failure_count=\{policy_report.request_policy_failure_count} slot_shape_failure_count=\{policy_report.slot_shape_failure_count}",
  )
  if !passes {
    @sys.exit(1)
  }
}

///|
fn run_threadx_handoff_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "threadx-handoff") {
    Some(j) => j
    None => return
  }
  let facts : @threadx_handoff.ThreadxBoardEvidenceHandoffDigestFacts = {
    commands_text_sha256: parse_fact_option(
      args,
      "--commands-text-sha256",
      default="",
    ),
    source_summary_sha256: parse_fact_option(
      args,
      "--source-summary-sha256",
      default="",
    ),
    source_summary_digest: parse_fact_option(
      args,
      "--source-summary-digest",
      default="",
    ),
    template_stdout_sha256: parse_fact_option(
      args,
      "--template-stdout-sha256",
      default="",
    ),
    blocked_check_stdout_sha256: parse_fact_option(
      args,
      "--blocked-check-stdout-sha256",
      default="",
    ),
  }
  let req : @threadx_handoff.ThreadxBoardEvidenceHandoffPolicyRequirement = {
    require_blocked_template: has_flag(args, "--require-blocked-template"),
    require_no_live_execution: has_flag(args, "--require-no-live"),
  }
  let digest_report = @threadx_handoff.threadx_board_evidence_handoff_digest_fact_policy_report_from_json(
    json, facts,
  )
  let policy_report = @threadx_handoff.threadx_board_evidence_handoff_policy_report_from_json(
    json,
    requirement=req,
  )
  let passes = digest_report.passes() && policy_report.passes()
  let status = if passes { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=threadx-handoff schema=\{@threadx_handoff.threadx_board_evidence_handoff_digest_fact_policy_schema()}",
  )
  println("target=\{policy_report.target} status=\{policy_report.status}")
  println(
    "digest_source_line_count=\{digest_report.digest_source_line_count} digest_source_shape_failure_count=\{digest_report.digest_source_shape_failure_count} digest_source_mismatch_count=\{digest_report.digest_source_mismatch_count} cross_file_fact_mismatch_count=\{digest_report.cross_file_fact_mismatch_count} parse_error_count=\{digest_report.parse_error_count}",
  )
  println(
    "summary_policy_pass=\{policy_report.passes()} command_count=\{policy_report.command_count} check_count=\{policy_report.check_count} artifact_count=\{policy_report.artifact_count}",
  )
  if !passes {
    @sys.exit(1)
  }
}

///|
fn run_live_completion_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "live-completion") {
    Some(j) => j
    None => return
  }
  let facts : @completion.BottomLayerLiveCompletionDigestFacts = {
    verification_kit_sha256: parse_fact_option(
      args,
      "--verification-kit-sha256",
      default="",
    ),
    verification_kit_digest: parse_fact_option(
      args,
      "--verification-kit-digest",
      default="",
    ),
    windows_npcap_summary_sha256: parse_fact_option(
      args,
      "--windows-npcap-summary-sha256",
      default="",
    ),
    linux_raw_summary_sha256: parse_fact_option(
      args,
      "--linux-raw-summary-sha256",
      default="",
    ),
    stm32_threadx_board_sha256: parse_fact_option(
      args,
      "--stm32-threadx-board-sha256",
      default="",
    ),
  }
  let req : @completion.BottomLayerLiveCompletionPolicyRequirement = {
    allow_failed: has_flag(args, "--allow-failed"),
    require_complete: has_flag(args, "--require-complete"),
    require_blocked: has_flag(args, "--require-blocked"),
    require_no_live_execution: has_flag(args, "--require-no-live"),
    require_verification_kit: has_flag(args, "--require-verification-kit"),
    require_all_targets: has_flag(args, "--require-all-targets"),
    require_pcap_artifact_checks: has_flag(
      args, "--require-pcap-artifact-checks",
    ),
    require_pcap_tshark_checks: has_flag(args, "--require-pcap-tshark-checks"),
  }
  let digest_report = @completion.bottom_layer_live_completion_digest_fact_policy_report_from_json(
    json, facts,
  )
  let policy_report = @completion.bottom_layer_live_completion_policy_report_from_json(
    json,
    requirement=req,
  )
  let passes = digest_report.passes() && policy_report.passes()
  let status = if passes { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=live-completion schema=\{@completion.bottom_layer_live_completion_digest_fact_policy_schema()}",
  )
  println("completion_status=\{policy_report.completion_status}")
  println(
    "digest_source_line_count=\{digest_report.digest_source_line_count} digest_source_shape_failure_count=\{digest_report.digest_source_shape_failure_count} digest_source_mismatch_count=\{digest_report.digest_source_mismatch_count} cross_file_digest_mismatch_count=\{digest_report.cross_file_digest_mismatch_count} parse_error_count=\{digest_report.parse_error_count}",
  )
  println(
    "summary_policy_pass=\{policy_report.passes()} target_count=\{policy_report.target_count} command_count=\{policy_report.command_count} target_policy_failure_count=\{policy_report.target_policy_failure_count}",
  )
  if !passes {
    @sys.exit(1)
  }
}

///|
fn run_multitarget_suite_oracle(args : Array[String]) -> Unit {
  let json = match read_json_arg(args, "multitarget-suite") {
    Some(j) => j
    None => return
  }
  let facts : @multitarget_suite.MultitargetSuiteDigestFacts = {
    windows_npcap_plan_sha256: parse_fact_option(
      args,
      "--windows-npcap-plan-sha256",
      default="",
    ),
    windows_npcap_plan_digest: parse_fact_option(
      args,
      "--windows-npcap-plan-digest",
      default="",
    ),
    linux_raw_plan_sha256: parse_fact_option(
      args,
      "--linux-raw-plan-sha256",
      default="",
    ),
    linux_raw_plan_digest: parse_fact_option(
      args,
      "--linux-raw-plan-digest",
      default="",
    ),
    stm32_threadx_plan_sha256: parse_fact_option(
      args,
      "--stm32-threadx-plan-sha256",
      default="",
    ),
    stm32_threadx_plan_digest: parse_fact_option(
      args,
      "--stm32-threadx-plan-digest",
      default="",
    ),
    threadx_handoff_plan_sha256: parse_fact_option(
      args,
      "--threadx-handoff-plan-sha256",
      default="",
    ),
    threadx_handoff_plan_digest: parse_fact_option(
      args,
      "--threadx-handoff-plan-digest",
      default="",
    ),
    commands_text_sha256: parse_fact_option(
      args,
      "--commands-text-sha256",
      default="",
    ),
  }
  let req : @multitarget_suite.MultitargetSuitePolicyRequirement = {
    allow_failed: has_flag(args, "--allow-failed"),
    require_ready: has_flag(args, "--require-ready"),
    require_no_live_execution: has_flag(args, "--require-no-live"),
    require_host_targets: has_flag(args, "--require-host-targets"),
    require_embedded_blocked: has_flag(args, "--require-embedded-blocked"),
    require_threadx_handoff: has_flag(args, "--require-threadx-handoff"),
  }
  let digest_report = @multitarget_suite.multitarget_suite_digest_fact_policy_report_from_json(
    json, facts,
  )
  let policy_report = @multitarget_suite.multitarget_suite_policy_report_from_json(
    json,
    requirement=req,
  )
  let passes = digest_report.passes() && policy_report.passes()
  let status = if passes { "PASS" } else { "FAIL" }
  println(
    "oracle_check=\{status} oracle=multitarget-suite schema=\{@multitarget_suite.multitarget_suite_digest_fact_policy_schema()}",
  )
  println("status=\{policy_report.status}")
  println(
    "digest_source_line_count=\{digest_report.digest_source_line_count} digest_source_shape_failure_count=\{digest_report.digest_source_shape_failure_count} digest_source_mismatch_count=\{digest_report.digest_source_mismatch_count} cross_file_digest_mismatch_count=\{digest_report.cross_file_digest_mismatch_count} parse_error_count=\{digest_report.parse_error_count}",
  )
  println(
    "summary_policy_pass=\{policy_report.passes()} target_count=\{policy_report.target_count} command_count=\{policy_report.command_count} threadx_policy_failure_count=\{policy_report.threadx_policy_failure_count}",
  )
  if !passes {
    @sys.exit(1)
  }
}

///|
/// package-boundaries oracle: the ps1 wrapper keeps `git ls-files` discovery
/// and `moon.pkg` parsing, runs `moon info`, then passes workspace source and
/// required generated-interface facts here. MoonBit owns dependency,
/// production-vocabulary, and root-facade structure policy.
fn run_package_boundary_oracle(args : Array[String]) -> Unit {
  let descriptors_file = parse_text_option(
    args,
    "--descriptors-file",
    default="",
  )
  if descriptors_file == "" {
    println(
      "oracle_check=FAIL reason=missing-descriptors-file oracle=package-boundaries",
    )
    return
  }
  let sources_file = parse_text_option(args, "--sources-file", default="")
  if sources_file == "" {
    println(
      "oracle_check=FAIL reason=missing-sources-file oracle=package-boundaries",
    )
    return
  }
  let text = @fs.read_file_to_string(descriptors_file) catch {
    _ =>
      return println(
        "oracle_check=FAIL reason=read-failed oracle=package-boundaries file=\{descriptors_file}",
      )
  }
  let source_text = @fs.read_file_to_string(sources_file) catch {
    _ =>
      return println(
        "oracle_check=FAIL reason=read-failed oracle=package-boundaries file=\{sources_file}",
      )
  }
  let report = @package_boundary.package_boundary_policy_report_from_json(text)
  let vocabulary = @package_boundary.lockwire_production_vocabulary_report_from_json(
    source_text,
  )
  let passes = report.passes() && vocabulary.passes()
  let status = if passes { "PASS" } else { "FAIL" }
  println("oracle_check=\{status} oracle=package-boundaries")
  println(
    "package_count=\{report.package_count} lockwire_reverse_dependency_count=\{report.lockwire_reverse_dependency_count} deterministic_runtime_dependency_count=\{report.deterministic_runtime_dependency_count} wasm_live_runtime_dependency_count=\{report.wasm_live_runtime_dependency_count}",
  )
  println(
    "wasm_zenoh_runtime_dependency_count=\{report.wasm_zenoh_runtime_dependency_count} fieldbus_protocol_runtime_dependency_count=\{report.fieldbus_protocol_runtime_dependency_count} provider_harness_descriptor_dependency_count=\{report.provider_harness_descriptor_dependency_count} lockwire_core_dependency_count=\{report.lockwire_core_dependency_count}",
  )
  println(
    "native_stub_placement_count=\{report.native_stub_placement_count} native_ffi_target_placement_count=\{report.native_ffi_target_placement_count} test_import_count=\{report.test_import_count} replaces_git_discovery=\{report.replaces_git_discovery} replaces_moon_pkg_parsing=\{report.replaces_moon_pkg_parsing}",
  )
  println(
    "lockwire_source_count=\{vocabulary.source_count} lockwire_production_source_count=\{vocabulary.production_source_count} lockwire_vocabulary_exempt_source_count=\{vocabulary.exempt_source_count} lockwire_production_vocabulary_violation_count=\{vocabulary.violation_count}",
  )
  println(
    "lockwire_generated_interface_requirement_count=\{vocabulary.generated_interface_requirement_count} lockwire_generated_interface_present_count=\{vocabulary.generated_interface_present_count} lockwire_missing_generated_interface_count=\{vocabulary.missing_generated_interface_count} lockwire_root_facade_interface_count=\{vocabulary.root_facade_interface_count} lockwire_root_facade_lockwire_import_count=\{vocabulary.root_facade_lockwire_import_count} lockwire_root_facade_allowed_import_count=\{vocabulary.root_facade_allowed_import_count} lockwire_root_facade_import_violation_count=\{vocabulary.root_facade_import_violation_count} lockwire_root_facade_surface_violation_count=\{vocabulary.root_facade_surface_violation_count} lockwire_root_facade_structural_violation_count=\{vocabulary.root_facade_structural_violation_count}",
  )
  for path in vocabulary.violation_paths {
    println("lockwire_production_vocabulary_violation_path=\{path}")
  }
  for path in vocabulary.root_facade_structural_violation_paths {
    println("lockwire_root_facade_structural_violation_path=\{path}")
  }
  if !passes {
    @sys.exit(1)
  }
}

// ─── requirement builders for tshark/pcap ───────────────────────────────────

///|
fn build_tshark_requirement(
  args : Array[String],
) -> @tshark.TSharkFieldsRequirement {
  let ether_type = parse_int_option(args, "--ether-type", -1)
  let min_packets = parse_int_option(args, "--min-packets", 1)
  let allow_empty = has_flag(args, "--allow-empty")
  if ether_type >= 0 {
    @tshark.tshark_fields_ether_type_requirement(ether_type)
  } else {
    let base = @tshark.tshark_fields_default_requirement()
    { ..base, min_packets, allow_empty }
  }
}

///|
fn build_pcap_requirement(
  args : Array[String],
) -> @pcap.PcapArtifactRequirement {
  let ether_type = parse_int_option(args, "--ether-type", -1)
  let min_packets = parse_int_option(args, "--min-packets", 1)
  let allow_empty = has_flag(args, "--allow-empty")
  if ether_type >= 0 {
    let base = @pcap.pcap_artifact_ethernet_requirement(ether_type)
    { ..base, min_packets, allow_empty }
  } else {
    let base = @pcap.pcap_artifact_default_requirement()
    { ..base, min_packets, allow_empty }
  }
}

// ─── minimal arg helpers (mirror fieldbus_core/cmd/main) ───────────────────

///|
fn parse_text_option(
  args : ArrayView[String],
  name : String,
  default? : String = "",
) -> String {
  let mut i = 0
  while i < args.length() - 1 {
    if args[i] == name {
      return args[i + 1]
    }
    i += 1
  }
  default
}

///|
fn parse_fact_option(
  args : ArrayView[String],
  name : String,
  default? : String = "",
) -> String {
  let mut i = 0
  while i < args.length() {
    if args[i] == name {
      if i + 1 >= args.length() {
        return default
      }
      let value = args[i + 1]
      if value == "__empty__" || starts_with(value, "--") {
        return default
      }
      return value
    }
    i += 1
  }
  default
}

///|
fn parse_int_option(
  args : ArrayView[String],
  name : String,
  default : Int,
) -> Int {
  let s = parse_text_option(args, name, default="")
  if s == "" {
    return default
  }
  match parse_int_hex(s) {
    Some(n) => n
    None => default
  }
}

///|
fn parse_int_hex(s : String) -> Int? {
  Some(@string.parse_int(s, base=0)) catch {
    _ => None
  }
}

///|
fn has_flag(args : ArrayView[String], name : String) -> Bool {
  let mut i = 0
  while i < args.length() {
    if args[i] == name {
      return true
    }
    i += 1
  }
  false
}

///|
fn starts_with(value : String, prefix : String) -> Bool {
  value.length() >= prefix.length() && value[:prefix.length()] == prefix
}
