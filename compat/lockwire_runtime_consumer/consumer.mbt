///|
pub fn runtime_package_ids() -> Array[String] {
  @lockwire.package_ids()
}

///|
pub fn run_simulation_fixture() -> String raise @lockwire.BackendError {
  let registration = @lockwire.simulation_backend_registration(
    id=@lockwire.BackendId::new("external.sim.segment"),
    seed=17,
    propagation_ns=25L,
  )
  let catalog = @lockwire.BackendCatalog::new([registration])
  let plan = @lockwire.FaultPlan::new(seed=17)
  let configuration = @lockwire.RunConfiguration::new(
    session_id="external-consumer",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = @lockwire.LinkSession::prepare(configuration, catalog)
  session.open()
  let tx = session.acquire_tx(64)
  tx.write(b"protocol-neutral-frame")
  session.submit_tx(tx)
  guard session.poll_rx(
      deadline=session.now().add(@lockwire.Duration::from_ns(1_000_000L)),
    )
    is Some(rx) else {
    abort("expected protocol-neutral RX")
  }
  if rx.read() != b"protocol-neutral-frame" {
    abort("unexpected protocol-neutral frame")
  }
  session.release_rx(rx)
  let artifact = session.finish()
  if !@lockwire.TraceChecker::new(artifact).passes() {
    abort("external consumer received an invalid run trace")
  }
  artifact.digest().to_hex()
}

///|
pub fn configured_decorator_labels() -> Array[String] {
  let labels : Array[String] = []
  for stage in @lockwire.fixed_trace_decorator_order() {
    labels.push(stage.label())
  }
  labels
}
