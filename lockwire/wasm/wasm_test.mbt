///|
test "wasm helper delegates deterministic state to SimulationKernel" {
  let first = @wasm.offline_kernel_fingerprint(seed=42)
  let second = @wasm.offline_kernel_fingerprint(seed=42)
  assert_eq(first, second)
  assert_eq(first.choice_count, 1)
  assert_eq(first.event_count, 3)
  assert_true(@wasm.p2p_digest_line(seed=42).contains("scenario=kernel"))
}
