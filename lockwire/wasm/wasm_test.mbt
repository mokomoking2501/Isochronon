///|
test "p2p native and wasm portable digests match" {
  assert_true(@wasm.p2p_native_wasm_match(seed=42))
  assert_true(@wasm.p2p_native_wasm_match(seed=43))
}

///|
test "p2p digest line is backend neutral" {
  let line = @wasm.p2p_digest_line(seed=42)
  assert_true(line.contains("scenario=p2p|seed=42|trace_digest="))
  assert_true(line.contains("|rng_steps=1|event_count=2"))
  assert_false(line.contains("sim-native"))
  assert_false(line.contains("sim-wasm"))
}

///|
test "p2p benchmark report is comparable across native and wasm profiles" {
  assert_true(@wasm.p2p_native_wasm_benchmark_match(seed=42))
  let native = @wasm.p2p_benchmark_report(seed=42, backend=@core.SimNative)
  let wasm = @wasm.p2p_benchmark_report(seed=42, backend=@core.SimWasm)
  assert_true(native.digest == wasm.digest)
  assert_true(
    native.metric_value("events/run") == wasm.metric_value("events/run"),
  )
  assert_true(
    native.metric_value("trace-bytes/run") ==
    wasm.metric_value("trace-bytes/run"),
  )
  let line = @wasm.p2p_benchmark_line(seed=42)
  assert_true(line.contains("benchmark=p2p|seed=42|backend=sim-native"))
  assert_true(line.contains("metric=events/s|status=unsupported"))
  assert_false(line.contains("hard_realtime_claim=true"))
  assert_false(line.contains("live_io_evidence=true"))
}
