///|
/// Target-neutral offline helpers for the wasm artifact route.

///|
pub fn package_id() -> String {
  "lockwire/wasm"
}

///|
/// Produce a deterministic SimulationKernel fingerprint without a parallel
/// time or trace executor.
pub fn offline_kernel_fingerprint(seed~ : Int) -> @core.SimulationFingerprint {
  let kernel = @sim.SimulationKernel::new(
    domain=@clock.DomainId::new(name="simulation"),
    seed~,
  )
  for index in 0..<3 {
    ignore(
      try! kernel.schedule(
        logical_time_ns=Int64::from_int(index + 1),
        priority=index,
        label="wasm.offline-step",
      ),
    )
  }
  for time_ns in 1L..<4L {
    try! kernel.advance(time_ns)
    ignore(kernel.next_ready())
  }
  ignore(try! kernel.choose(7))
  kernel.fingerprint()
}

///|
/// Stable line retained as the native/wasm CI comparison entrypoint.
pub fn p2p_digest_line(seed~ : Int) -> String {
  let fingerprint = offline_kernel_fingerprint(seed~)
  "scenario=kernel" +
  "|seed=" +
  seed.to_string() +
  "|trace_digest=" +
  fingerprint.state.to_string() +
  "|rng_steps=" +
  fingerprint.choice_count.to_string() +
  "|event_count=" +
  fingerprint.event_count.to_string()
}
