///|
test "native wasm diff policy accepts matching digest stdout" {
  let report = native_wasm_diff_policy_report_from_stdout(
    m5_stdout(
      "native",
      seed=42,
      digest="-3983161364793250984",
      rng_steps=1,
      event_count=2,
    ),
    m5_stdout(
      "wasm",
      seed=42,
      digest="-3983161364793250984",
      rng_steps=1,
      event_count=2,
    ),
  )
  assert_true(report.passes())
  assert_eq(report.schema, native_wasm_diff_policy_schema())
  assert_eq(report.scenario, "p2p")
  assert_eq(report.seed, 42)
  assert_eq(report.trace_digest, "-3983161364793250984")
  assert_eq(report.rng_steps, 1)
  assert_eq(report.event_count, 2)
  assert_eq(report.native_digest_line_count, 1)
  assert_eq(report.wasm_digest_line_count, 1)
  assert_true(!report.replaces_moon_run)
  assert_true(!report.replaces_vsdevcmd)
  assert_true(!report.live_io_evidence)
}

///|
test "native wasm diff policy selects last digest line" {
  let first = digest_line(seed=1, digest="111", rng_steps=1, event_count=1)
  let second = digest_line(seed=2, digest="222", rng_steps=2, event_count=2)
  let output = first + "\nnoise\n" + second + "\n"
  let report = native_wasm_diff_policy_report_from_stdout(output, output)
  assert_true(report.passes())
  assert_eq(report.native_digest_line_count, 2)
  assert_eq(report.seed, 2)
  assert_eq(report.trace_digest, "222")
}

///|
test "native wasm diff policy rejects missing digest line" {
  let report = native_wasm_diff_policy_report_from_stdout(
    "native command produced only noise\n",
    m5_stdout("wasm", seed=42, digest="92837465", rng_steps=3, event_count=4),
  )
  assert_true(!report.passes())
  assert_eq(report.missing_line_count, 1)
}

///|
test "native wasm diff policy rejects trace digest mismatch" {
  let report = native_wasm_diff_policy_report_from_stdout(
    m5_stdout("native", seed=42, digest="92837465", rng_steps=3, event_count=4),
    m5_stdout("wasm", seed=42, digest="92837466", rng_steps=3, event_count=4),
  )
  assert_true(!report.passes())
  assert_eq(report.mismatch_count, 1)
}

///|
test "native wasm diff policy rejects seed mismatch" {
  let report = native_wasm_diff_policy_report_from_stdout(
    m5_stdout("native", seed=42, digest="92837465", rng_steps=3, event_count=4),
    m5_stdout("wasm", seed=43, digest="92837465", rng_steps=3, event_count=4),
  )
  assert_true(!report.passes())
  assert_eq(report.mismatch_count, 1)
}

///|
test "native wasm diff policy rejects rng step mismatch" {
  let report = native_wasm_diff_policy_report_from_stdout(
    m5_stdout("native", seed=42, digest="92837465", rng_steps=3, event_count=4),
    m5_stdout("wasm", seed=42, digest="92837465", rng_steps=4, event_count=4),
  )
  assert_true(!report.passes())
  assert_eq(report.mismatch_count, 1)
}

///|
test "native wasm diff policy rejects event count mismatch" {
  let report = native_wasm_diff_policy_report_from_stdout(
    m5_stdout("native", seed=42, digest="92837465", rng_steps=3, event_count=4),
    m5_stdout("wasm", seed=42, digest="92837465", rng_steps=3, event_count=5),
  )
  assert_true(!report.passes())
  assert_eq(report.mismatch_count, 1)
}

///|
test "native wasm diff policy rejects malformed digest line" {
  let malformed = "scenario=p2p|seed=42|trace_digest=92837465|rng_steps=three|event_count=4"
  let report = native_wasm_diff_policy_report_from_stdout(malformed, malformed)
  assert_true(!report.passes())
  assert_eq(report.parse_error_count, 2)
}

///|
fn m5_stdout(
  label : String,
  seed~ : Int,
  digest~ : String,
  rng_steps~ : Int,
  event_count~ : Int,
) -> String {
  "running " +
  label +
  "\n" +
  digest_line(seed~, digest~, rng_steps~, event_count~) +
  "\n"
}

///|
fn digest_line(
  seed~ : Int,
  digest~ : String,
  rng_steps~ : Int,
  event_count~ : Int,
) -> String {
  "scenario=p2p|seed=" +
  seed.to_string() +
  "|trace_digest=" +
  digest +
  "|rng_steps=" +
  rng_steps.to_string() +
  "|event_count=" +
  event_count.to_string()
}
