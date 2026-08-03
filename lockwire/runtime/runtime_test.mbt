///|
fn contract_registration(
  id : String,
  mode : @core.BackendMode,
  rx : Array[Bytes],
  deterministic? : Bool = true,
  live_io? : Bool = false,
  rx_timestamp_ns? : Int64 = 10L,
) -> @runtime.BackendRegistration raise @runtime.BackendError {
  let clock = @clock.DomainId::new(name="contract")
  @runtime.BackendRegistration::new(
    id=@runtime.BackendId::new(id),
    interface_version=1,
    mode~,
    clock_domain=clock,
    capabilities=@runtime.BackendCapabilities::new(
      max_frame_octets=256,
      max_tx_leases=8,
      max_rx_leases=8,
      minimum_wire_octets=0,
      copy_capability=@runtime.Copied,
      deterministic~,
      live_io~,
    ),
    construct_fn=fn(_generation, _binding) {
      let pending = rx.copy()
      let next_sequence = [1L]
      @runtime.BackendDriver::new(
        open_fn=fn() { () },
        delay_fn=fn(_duration) { () },
        submit_fn=fn(payload) { pending.push(payload) },
        poll_fn=_deadline => {
          if pending.is_empty() {
            None
          } else {
            let payload = pending.remove(0)
            let sequence = next_sequence[0]
            next_sequence[0] += 1L
            Some(
              @runtime.RxObservation::new(
                payload~,
                captured_length=payload.length(),
                original_length=payload.length(),
                logical_length=payload.length(),
                timestamp=@clock.DomainInstant::new(
                  domain=clock,
                  ns=rx_timestamp_ns,
                ),
                direction=@runtime.UnknownDirection,
                backend_sequence=sequence,
                provenance=@runtime.CopiedBuffer,
              ),
            )
          }
        },
        drain_fn=fn() { () },
        close_fn=fn() { () },
        now_fn=fn() { @clock.DomainInstant::new(domain=clock, ns=10L) },
      )
    },
  )
}

///|
fn contract_deadline() -> @clock.DomainInstant {
  @clock.DomainInstant::new(
    domain=@clock.DomainId::new(name="contract"),
    ns=1_000L,
  )
}

///|
fn explicit_binding(
  registration : @runtime.BackendRegistration,
) -> @runtime.ResolvedBackendBinding raise @runtime.BackendError {
  @runtime.ResolvedBackendBinding::for_static_registration(
    backend_id=registration.id(),
    interface_version=registration.interface_version(),
  )
}

///|
test "backend catalog is defensive and order independent" {
  let left = contract_registration("sim.a", @core.SimulationMode, [])
  let right = contract_registration("replay.a", @core.ReplayMode, [])
  let source = [left, right]
  let catalog = @runtime.BackendCatalog::new(source)
  source.clear()
  let reversed = @runtime.BackendCatalog::new([right, left])
  assert_eq(catalog.count(), 2)
  assert_eq(catalog.digest().to_hex(), reversed.digest().to_hex())
  assert_eq(
    catalog.resolve(@runtime.BackendId::new("sim.a")).id().value(),
    "sim.a",
  )
}

///|
test "backend catalog identity covers execution capabilities" {
  let deterministic = contract_registration(
    "native.identity",
    @core.NativeMode,
    [],
  )
  let live = contract_registration(
    "native.identity",
    @core.NativeMode,
    [],
    deterministic=false,
    live_io=true,
  )
  let left = @runtime.BackendCatalog::new([deterministic])
  let right = @runtime.BackendCatalog::new([live])
  assert_true(left.digest().to_hex() != right.digest().to_hex())
}

///|
test "catalog and run identities frame arbitrary clock and session text" {
  let registration = @runtime.BackendRegistration::new(
    id=@runtime.BackendId::new("sim.framed"),
    interface_version=1,
    mode=@core.SimulationMode,
    clock_domain=@clock.DomainId::new(name="clock|domain\nnext"),
    capabilities=@runtime.BackendCapabilities::new(
      max_frame_octets=256,
      max_tx_leases=8,
      max_rx_leases=8,
      minimum_wire_octets=0,
      copy_capability=@runtime.Copied,
      deterministic=true,
      live_io=false,
    ),
    construct_fn=fn(_generation, _binding) {
      @runtime.BackendDriver::new(
        open_fn=fn() { () },
        delay_fn=fn(_duration) { () },
        submit_fn=fn(_payload) { () },
        poll_fn=fn(_deadline) { None },
        drain_fn=fn() { () },
        close_fn=fn() { () },
        now_fn=fn() {
          @clock.DomainInstant::new(
            domain=@clock.DomainId::new(name="clock|domain\nnext"),
            ns=0L,
          )
        },
      )
    },
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  let first = @runtime.RunConfiguration::new(
    session_id="session\ngeneration=2",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let second = @runtime.RunConfiguration::new(
    session_id="session",
    generation=2L,
    backend_id=registration.id(),
    catalog~,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  assert_true(first.digest().to_hex() != second.digest().to_hex())
}

///|
test "run configuration identity covers exact live fault permit" {
  let registration = contract_registration(
    "native.permit",
    @core.NativeMode,
    [],
    deterministic=false,
    live_io=true,
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  let plan = @fault.FaultPlan::new(seed=8)
  plan.add_rule(@fault.FaultRule::new(@fault.Drop, @fault.Once))
  let program = plan.compile()
  let one = @runtime.RunConfiguration::new(
    session_id="permit-fixture",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=program,
    fault_permit=Some(
      @fault.FaultPermit::new(
        backend_id="native.permit",
        session_id="permit-fixture",
        generation=1L,
        program_digest=program.digest(),
        max_hits=1,
      ),
    ),
    allow_native_execution=true,
    backend_binding=Some(explicit_binding(registration)),
  )
  let two = @runtime.RunConfiguration::new(
    session_id="permit-fixture",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=program,
    fault_permit=Some(
      @fault.FaultPermit::new(
        backend_id="native.permit",
        session_id="permit-fixture",
        generation=1L,
        program_digest=program.digest(),
        max_hits=2,
      ),
    ),
    allow_native_execution=true,
    backend_binding=Some(explicit_binding(registration)),
  )
  assert_true(one.digest().to_hex() != two.digest().to_hex())
}

///|
test "LinkSession enforces lease path and emits one RunTrace" {
  let registration = contract_registration("sim.loop", @core.SimulationMode, [
    b"initial",
  ])
  let catalog = @runtime.BackendCatalog::new([registration])
  let plan = @fault.FaultPlan::new(seed=4)
  let configuration = @runtime.RunConfiguration::new(
    session_id="runtime-fixture",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  session.open()
  let tx = session.acquire_tx(32)
  tx.write(b"request")
  session.submit_tx(tx)
  guard session.poll_rx(deadline=contract_deadline()) is Some(rx) else {
    fail("expected initial RX")
  }
  assert_eq(rx.read(), b"initial")
  session.release_rx(rx)
  let artifact = session.finish()
  assert_true(@trace.TraceChecker::new(artifact).passes())
  assert_eq(@trace.MetricProjection::new(artifact).count(@trace.TxSubmitted), 1)
  assert_eq(
    @trace.MetricProjection::new(artifact).count(@trace.TxAcceptedByBackend),
    1,
  )
  assert_eq(artifact.header().decorator_order().length(), 3)
}

///|
test "lease ownership rejects same-generation cross-session handles" {
  let registration = contract_registration(
    "sim.ownership",
    @core.SimulationMode,
    [b"initial"],
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  let plan = @fault.FaultPlan::new(seed=5)
  let configuration = @runtime.RunConfiguration::new(
    session_id="ownership-fixture",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let left = @runtime.LinkSession::prepare(configuration, catalog)
  let right = @runtime.LinkSession::prepare(configuration, catalog)
  left.open()
  right.open()
  let foreign_tx = left.acquire_tx(32)
  foreign_tx.write(b"request")
  try right.submit_tx(foreign_tx) catch {
    @runtime.InvalidLease(_) => ()
    _ => fail("unexpected cross-session TX error")
  } noraise {
    _ => fail("expected cross-session TX rejection")
  }
  left.submit_tx(foreign_tx)
  guard left.poll_rx(deadline=contract_deadline()) is Some(left_rx) else {
    fail("expected left RX")
  }
  try right.release_rx(left_rx) catch {
    @runtime.InvalidLease(_) => ()
    _ => fail("unexpected cross-session RX error")
  } noraise {
    _ => fail("expected cross-session RX rejection")
  }
  left.release_rx(left_rx)
  ignore(left.finish())
  ignore(right.finish())
}

///|
test "dropped submissions consume outer TX leases without capacity leak" {
  let registration = contract_registration(
    "sim.drop-capacity",
    @core.SimulationMode,
    [],
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  let plan = @fault.FaultPlan::new(seed=6)
  plan.add_rule(@fault.FaultRule::new(@fault.Drop, @fault.Always))
  let configuration = @runtime.RunConfiguration::new(
    session_id="drop-capacity",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  session.open()
  for index in 0..<16 {
    let lease = session.acquire_tx(8)
    lease.write(Bytes::from_array([index.to_byte()]))
    session.submit_tx(lease)
  }
  assert_true(session.poll_rx(deadline=contract_deadline()) is None)
  let artifact = session.finish()
  assert_eq(
    @trace.MetricProjection::new(artifact).count(@trace.TxAcceptedByBackend),
    0,
  )
}

///|
test "RX duplicate outcomes remain leased and observable" {
  let registration = contract_registration(
    "sim.rx-duplicate",
    @core.SimulationMode,
    [b"input"],
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  let plan = @fault.FaultPlan::new(seed=7)
  plan.add_rule(@fault.FaultRule::new(@fault.Duplicate, @fault.AtStep(0)))
  let configuration = @runtime.RunConfiguration::new(
    session_id="rx-duplicate",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  session.open()
  guard session.poll_rx(deadline=contract_deadline()) is Some(first) else {
    fail("expected first duplicate")
  }
  assert_eq(first.read(), b"input")
  session.release_rx(first)
  try
    session.poll_rx(
      deadline=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="other-clock"),
        ns=100L,
      ),
    )
  catch {
    @runtime.InvalidCapabilities(_) => ()
    _ => fail("unexpected pending deadline-domain error")
  } noraise {
    _ => fail("pending RX must reject another clock domain")
  }
  assert_true(
    session.poll_rx(
      deadline=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="contract"),
        ns=-1L,
      ),
    )
    is None,
  )
  guard session.poll_rx(deadline=contract_deadline()) is Some(second) else {
    fail("expected queued duplicate")
  }
  assert_eq(second.read(), b"input")
  session.release_rx(second)
  assert_true(session.poll_rx(deadline=contract_deadline()) is None)
  ignore(session.finish())
}

///|
test "reorder swaps adjacent TX payloads and abort records held loss" {
  let registration = contract_registration(
    "sim.reorder",
    @core.SimulationMode,
    [],
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  let plan = @fault.FaultPlan::new(seed=9)
  plan.add_rule(@fault.FaultRule::new(@fault.Reorder, @fault.Once))
  let configuration = @runtime.RunConfiguration::new(
    session_id="reorder",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  session.open()
  let first = session.acquire_tx(8)
  first.write(b"first")
  session.submit_tx(first)
  let second = session.acquire_tx(8)
  second.write(b"second")
  session.submit_tx(second)
  guard session.poll_rx(deadline=contract_deadline()) is Some(second_rx) else {
    fail("expected reordered second payload")
  }
  assert_eq(second_rx.read(), b"second")
  session.release_rx(second_rx)
  guard session.poll_rx(deadline=contract_deadline()) is Some(first_rx) else {
    fail("expected reordered first payload")
  }
  assert_eq(first_rx.read(), b"first")
  session.release_rx(first_rx)
  let reordered_artifact = session.finish()
  assert_eq(
    @trace.MetricProjection::new(reordered_artifact).count(
      @trace.TxAcceptedByBackend,
    ),
    2,
  )

  let held = @runtime.LinkSession::prepare(configuration, catalog)
  held.open()
  let only = held.acquire_tx(8)
  only.write(b"only")
  held.submit_tx(only)
  let artifact = held.abort("explicit-abort")
  assert_eq(artifact.terminal().loss_count(), 1)
  assert_true(@trace.TraceChecker::new(artifact).passes())
}

///|
test "abort revokes outstanding TX and RX leases into explicit loss" {
  let registration = contract_registration("sim.abort", @core.SimulationMode, [])
  let catalog = @runtime.BackendCatalog::new([registration])
  let configuration = @runtime.RunConfiguration::new(
    session_id="abort-revokes-leases",
    generation=9L,
    backend_id=registration.id(),
    catalog~,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  session.open()
  let tx = session.acquire_tx(8)
  tx.write(b"pending")
  let submitted = session.acquire_tx(8)
  submitted.write(b"rx")
  session.submit_tx(submitted)
  guard session.poll_rx(deadline=contract_deadline()) is Some(_rx) else {
    abort("expected outstanding RX lease")
  }
  let artifact = session.abort("caller-cancelled")
  assert_eq(artifact.terminal().kind(), @trace.Aborted)
  assert_eq(artifact.terminal().loss_count(), 2)
  assert_true(@trace.TraceChecker::new(artifact).passes())
  assert_eq(session.state(), @runtime.SessionTerminal)
}

///|
test "resolved binding is immutable and part of run identity" {
  let registration = contract_registration(
    "sim.binding",
    @core.SimulationMode,
    [],
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  let mutable_config : Array[Byte] = [b'a']
  let first_binding = @runtime.ResolvedBackendBinding::new(
    backend_id=registration.id(),
    interface_version=registration.interface_version(),
    schema_id="fixture.binding.v1",
    canonical_config=Bytes::from_array(mutable_config),
  )
  mutable_config[0] = b'z'
  assert_eq(first_binding.canonical_config(), b"a")
  let second_binding = @runtime.ResolvedBackendBinding::new(
    backend_id=registration.id(),
    interface_version=registration.interface_version(),
    schema_id="fixture.binding.v1",
    canonical_config=b"b",
  )
  let first = @runtime.RunConfiguration::new(
    session_id="binding-fixture",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=false,
    backend_binding=Some(first_binding),
  )
  let second = @runtime.RunConfiguration::new(
    session_id="binding-fixture",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=false,
    backend_binding=Some(second_binding),
  )
  assert_true(first.digest().to_hex() != second.digest().to_hex())
  try
    @runtime.RunConfiguration::new(
      session_id="binding-mismatch",
      generation=1L,
      backend_id=registration.id(),
      catalog~,
      fault_program=@fault.FaultPlan::new(seed=0).compile(),
      fault_permit=None,
      allow_native_execution=false,
      backend_binding=Some(
        @runtime.ResolvedBackendBinding::for_static_registration(
          backend_id=@runtime.BackendId::new("sim.other"),
          interface_version=1,
        ),
      ),
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected binding mismatch error")
  } noraise {
    _ => fail("expected exact binding identity rejection")
  }
}

///|
test "live registration requires an explicit pre-run binding" {
  let registration = contract_registration(
    "native.explicit-binding",
    @core.NativeMode,
    [],
    deterministic=false,
    live_io=true,
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  try
    @runtime.RunConfiguration::new(
      session_id="live-binding-required",
      generation=1L,
      backend_id=registration.id(),
      catalog~,
      fault_program=@fault.FaultPlan::new(seed=0).compile(),
      fault_permit=None,
      allow_native_execution=true,
    )
  catch {
    @runtime.InvalidIdentity(_) => ()
    _ => fail("unexpected live binding error")
  } noraise {
    _ => fail("expected missing live binding rejection")
  }
}

///|
test "RX observation preserves deadline domain lengths and provenance" {
  let registration = contract_registration(
    "sim.observation",
    @core.SimulationMode,
    [b"observed"],
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  let configuration = @runtime.RunConfiguration::new(
    session_id="observation-fixture",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  session.open()
  assert_true(
    session.poll_rx(
      deadline=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="contract"),
        ns=9L,
      ),
    )
    is None,
  )
  try
    session.poll_rx(
      deadline=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="other-clock"),
        ns=100L,
      ),
    )
  catch {
    @runtime.InvalidCapabilities(_) => ()
    _ => fail("unexpected deadline-domain error")
  } noraise {
    _ => fail("expected deadline-domain rejection")
  }
  guard session.poll_rx(deadline=contract_deadline()) is Some(rx) else {
    fail("expected observation")
  }
  let observation = rx.observation()
  assert_eq(observation.payload(), b"observed")
  assert_eq(observation.captured_length(), 8)
  assert_eq(observation.original_length(), 8)
  assert_eq(observation.logical_length(), 8)
  assert_eq(observation.timestamp().domain().name(), "contract")
  assert_eq(observation.direction(), @runtime.UnknownDirection)
  assert_eq(observation.backend_sequence(), 1L)
  assert_eq(observation.provenance(), @runtime.CopiedBuffer)
  session.release_rx(rx)
  ignore(session.finish())
}

///|
test "RX observation after the caller deadline is rejected" {
  let registration = contract_registration(
    "sim.late-observation",
    @core.SimulationMode,
    [b"late"],
    rx_timestamp_ns=12L,
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  let configuration = @runtime.RunConfiguration::new(
    session_id="late-observation",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  session.open()
  try
    session.poll_rx(
      deadline=@clock.DomainInstant::new(
        domain=@clock.DomainId::new(name="contract"),
        ns=11L,
      ),
    )
  catch {
    @runtime.InvalidLease(_) => ()
    _ => fail("unexpected late-observation error")
  } noraise {
    _ => fail("expected observation after deadline rejection")
  }
  ignore(session.abort("late-observation"))
}

///|
test "Ethernet TX lease separates logical wire length and tailroom" {
  let clock = @clock.DomainId::new(name="ethernet-contract")
  let accepted : Array[Bytes] = []
  let registration = @runtime.BackendRegistration::new(
    id=@runtime.BackendId::new("sim.ethernet-padding"),
    interface_version=1,
    mode=@core.SimulationMode,
    clock_domain=clock,
    capabilities=@runtime.BackendCapabilities::new(
      max_frame_octets=1518,
      max_tx_leases=8,
      max_rx_leases=8,
      minimum_wire_octets=60,
      copy_capability=@runtime.Copied,
      deterministic=true,
      live_io=false,
    ),
    construct_fn=fn(_generation, _binding) {
      @runtime.BackendDriver::new(
        open_fn=fn() { () },
        delay_fn=fn(_duration) { () },
        submit_fn=fn(payload) { accepted.push(payload) },
        poll_fn=fn(_deadline) { None },
        drain_fn=fn() { () },
        close_fn=fn() { () },
        now_fn=fn() { @clock.DomainInstant::new(domain=clock, ns=0L) },
      )
    },
  )
  let catalog = @runtime.BackendCatalog::new([registration])
  let configuration = @runtime.RunConfiguration::new(
    session_id="ethernet-padding",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=@fault.FaultPlan::new(seed=0).compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  session.open()
  let lease = session.acquire_tx(8)
  assert_eq(lease.capacity(), 60)
  lease.write(b"tiny")
  assert_eq(lease.logical_length(), 4)
  assert_eq(lease.wire_length(), 4)
  assert_eq(lease.tailroom(), 56)
  session.submit_tx(lease)
  assert_eq(lease.logical_length(), 4)
  assert_eq(lease.wire_length(), 60)
  assert_eq(lease.tailroom(), 0)
  assert_eq(accepted.length(), 1)
  assert_eq(accepted[0].length(), 60)
  assert_eq(accepted[0][:4], b"tiny")
  for byte in accepted[0][4:] {
    assert_eq(byte, b'\x00')
  }
  let artifact = session.finish()
  let accepted_events = @trace.JournalProjection::new(artifact).events_of_kind(
    @trace.TxAcceptedByBackend,
  )
  assert_eq(accepted_events.length(), 1)
  guard accepted_events[0].blob_digest() is Some(wire_digest) else {
    fail("accepted TX must pin exact backend bytes")
  }
  guard artifact.blob(wire_digest) is Some(wire_blob) else {
    fail("accepted TX wire blob is missing")
  }
  assert_eq(wire_blob.length(), 60)
  assert_eq(wire_blob[:4], b"tiny")
}
