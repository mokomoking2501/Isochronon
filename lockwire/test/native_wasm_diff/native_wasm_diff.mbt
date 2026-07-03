///|
/// MoonBit policy tests for M5 native/wasm digest stdout comparison.
///
/// This package owns the text oracle that used to live inside
/// `scripts/m5-native-wasm-diff.ps1`: selecting the last `scenario=p2p|...`
/// digest line from native and wasm command output, validating the line shape,
/// and comparing backend-neutral digest fields. It does not run `moon`, load
/// Visual Studio build environments, or prove live I/O.

///|
pub fn native_wasm_diff_policy_schema() -> String {
  "lockwire.native-wasm-diff-policy.v1"
}

///|
pub(all) struct NativeWasmDiffPolicyReport {
  schema : String
  native_digest_line : String
  wasm_digest_line : String
  native_digest_line_count : Int
  wasm_digest_line_count : Int
  scenario : String
  seed : Int
  trace_digest : String
  rng_steps : Int
  event_count : Int
  missing_line_count : Int
  parse_error_count : Int
  mismatch_count : Int
  replaces_moon_run : Bool
  replaces_vsdevcmd : Bool
  live_io_evidence : Bool
} derive(Eq, Debug)

///|
pub fn native_wasm_diff_policy_report_from_stdout(
  native_output : String,
  wasm_output : String,
) -> NativeWasmDiffPolicyReport {
  let native = select_last_m5_digest_line(native_output)
  let wasm = select_last_m5_digest_line(wasm_output)
  let native_fields = parse_m5_digest_line(native.line)
  let wasm_fields = parse_m5_digest_line(wasm.line)
  let missing = bool_count(native.line == "") + bool_count(wasm.line == "")
  let parse_errors = native_fields.parse_error_count +
    wasm_fields.parse_error_count
  let mismatch = count_m5_digest_mismatches(native_fields, wasm_fields)
  {
    schema: native_wasm_diff_policy_schema(),
    native_digest_line: native.line,
    wasm_digest_line: wasm.line,
    native_digest_line_count: native.match_count,
    wasm_digest_line_count: wasm.match_count,
    scenario: native_fields.scenario,
    seed: native_fields.seed,
    trace_digest: native_fields.trace_digest,
    rng_steps: native_fields.rng_steps,
    event_count: native_fields.event_count,
    missing_line_count: missing,
    parse_error_count: parse_errors,
    mismatch_count: mismatch,
    replaces_moon_run: false,
    replaces_vsdevcmd: false,
    live_io_evidence: false,
  }
}

///|
pub fn NativeWasmDiffPolicyReport::passes(
  self : NativeWasmDiffPolicyReport,
) -> Bool {
  self.schema == native_wasm_diff_policy_schema() &&
  self.native_digest_line_count > 0 &&
  self.wasm_digest_line_count > 0 &&
  self.scenario == "p2p" &&
  self.trace_digest != "" &&
  self.rng_steps >= 0 &&
  self.event_count >= 0 &&
  self.missing_line_count == 0 &&
  self.parse_error_count == 0 &&
  self.mismatch_count == 0 &&
  !self.replaces_moon_run &&
  !self.replaces_vsdevcmd &&
  !self.live_io_evidence
}

///|
priv struct M5DigestSelection {
  line : String
  match_count : Int
}

///|
priv struct M5DigestLineFields {
  scenario : String
  seed : Int
  trace_digest : String
  rng_steps : Int
  event_count : Int
  parse_error_count : Int
}

///|
fn select_last_m5_digest_line(output : String) -> M5DigestSelection {
  let mut selected = ""
  let mut count = 0
  for raw_line in output.split("\n") {
    let line = raw_line.trim().to_owned()
    if starts_with(line, "scenario=p2p|") {
      selected = line
      count += 1
    }
  }
  { line: selected, match_count: count }
}

///|
fn parse_m5_digest_line(line : String) -> M5DigestLineFields {
  if line == "" {
    return m5_digest_line_error()
  }
  let parts = line.split("|").to_array()
  if parts.length() != 5 {
    return m5_digest_line_error()
  }
  let scenario = value_after_prefix(parts[0].to_owned(), "scenario=")
  let seed = parse_int_after_prefix(parts[1].to_owned(), "seed=")
  let trace_digest = value_after_prefix(parts[2].to_owned(), "trace_digest=")
  let rng_steps = parse_int_after_prefix(parts[3].to_owned(), "rng_steps=")
  let event_count = parse_int_after_prefix(parts[4].to_owned(), "event_count=")
  let mut errors = 0
  if scenario != "p2p" {
    errors += 1
  }
  if seed < 0 {
    errors += 1
  }
  if trace_digest == "" {
    errors += 1
  }
  if rng_steps < 0 {
    errors += 1
  }
  if event_count < 0 {
    errors += 1
  }
  {
    scenario,
    seed,
    trace_digest,
    rng_steps,
    event_count,
    parse_error_count: errors,
  }
}

///|
fn m5_digest_line_error() -> M5DigestLineFields {
  {
    scenario: "",
    seed: -1,
    trace_digest: "",
    rng_steps: -1,
    event_count: -1,
    parse_error_count: 1,
  }
}

///|
fn count_m5_digest_mismatches(
  native : M5DigestLineFields,
  wasm : M5DigestLineFields,
) -> Int {
  bool_count(native.scenario != wasm.scenario) +
  bool_count(native.seed != wasm.seed) +
  bool_count(native.trace_digest != wasm.trace_digest) +
  bool_count(native.rng_steps != wasm.rng_steps) +
  bool_count(native.event_count != wasm.event_count)
}

///|
fn value_after_prefix(value : String, prefix : String) -> String {
  if starts_with(value, prefix) {
    value[prefix.length():].to_owned()
  } else {
    ""
  }
}

///|
fn parse_int_after_prefix(value : String, prefix : String) -> Int {
  let raw = value_after_prefix(value, prefix)
  if raw == "" {
    return -1
  }
  @string.parse_int(raw[:]) catch {
    _ => -1
  }
}

///|
fn starts_with(value : String, prefix : String) -> Bool {
  value.length() >= prefix.length() && value[:prefix.length()] == prefix
}

///|
fn bool_count(value : Bool) -> Int {
  if value {
    1
  } else {
    0
  }
}
