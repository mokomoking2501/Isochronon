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
