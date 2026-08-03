///|
fn run_protocol_neutral_fixture(
  registration : @runtime.BackendRegistration,
  plan : @fault.FaultPlan,
  expected_rx? : Bytes = b"protocol-neutral-frame",
) -> @trace.RunTraceArtifact raise @runtime.BackendError {
  let catalog = @runtime.BackendCatalog::new([registration])
  let configuration = @runtime.RunConfiguration::new(
    session_id="protocol-neutral",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  session.open()
  let tx = session.acquire_tx(64)
  tx.write(b"protocol-neutral-frame")
  session.submit_tx(tx)
  guard session.poll_rx(
      deadline=session.now().add(@core.Duration::from_ns(1_000_000L)),
    )
    is Some(rx) else {
    abort("expected protocol-neutral RX")
  }
  if rx.read() != expected_rx {
    abort("unexpected protocol-neutral frame")
  }
  session.release_rx(rx)
  session.finish()
}

///|
test "same fixture crosses sim replay fault and native-contract" {
  let plain = @fault.FaultPlan::new(seed=1)
  let sim = @backends.simulation_backend_registration(
    id=@runtime.BackendId::new("sim.segment"),
    seed=1,
    propagation_ns=5L,
  )
  let sim_artifact = run_protocol_neutral_fixture(sim, plain)

  let replay = @backends.replay_backend_registration(
    id=@runtime.BackendId::new("replay.strict"),
    expected_tx=[b"protocol-neutral-frame"],
    replay_rx=[b"protocol-neutral-frame"],
  )
  let replay_artifact = run_protocol_neutral_fixture(replay, plain)

  let fault_plan = @fault.FaultPlan::new(seed=2)
  fault_plan.add_rule(
    @fault.FaultRule::new(@fault.Corrupt(offset=0, value=b'X'), @fault.Once),
  )
  let fault_sim = @backends.simulation_backend_registration(
    id=@runtime.BackendId::new("sim.fault"),
    seed=2,
    propagation_ns=5L,
  )
  let fault_artifact = run_protocol_neutral_fixture(
    fault_sim,
    fault_plan,
    expected_rx=b"Xrotocol-neutral-frame",
  )

  let native = @backends.native_contract_backend_registration(
    id=@runtime.BackendId::new("native.contract"),
  )
  let native_artifact = run_protocol_neutral_fixture(native, plain)

  for
    artifact in [sim_artifact, replay_artifact, fault_artifact, native_artifact] {
    assert_true(@trace.TraceChecker::new(artifact).passes())
    assert_eq(artifact.header().decorator_order().length(), 3)
    assert_eq(
      @trace.MetricProjection::new(artifact).count(@trace.TxSubmitted),
      1,
    )
  }
  assert_eq(
    @trace.MetricProjection::new(fault_artifact).count(@trace.FaultDecision),
    2,
  )
  assert_false(native_artifact.header().backend_mode() != @core.NativeMode)
}

///|
test "delay fault advances the registered simulation clock" {
  let plan = @fault.FaultPlan::new(seed=3)
  plan.add_rule(
    @fault.FaultRule::new(
      @fault.Delay(@core.Duration::from_ns(40L)),
      @fault.Once,
    ),
  )
  let artifact = run_protocol_neutral_fixture(
    @backends.simulation_backend_registration(
      id=@runtime.BackendId::new("sim.delay"),
      seed=3,
      propagation_ns=5L,
    ),
    plan,
  )
  let decisions = @trace.JournalProjection::new(artifact).events_of_kind(
    @trace.FaultDecision,
  )
  assert_eq(decisions[0].at().ns(), 40L)
  assert_eq(decisions[0].detail(), "delay|frames=1|delay-ns=40|dropped=false")
}
