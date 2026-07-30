///|
fn parallel_interaction(
  from : String,
  to : String,
  label : String,
) -> @protocol.Interaction {
  try! @protocol.Interaction::new(
    from=try! @protocol.role(name=from),
    to=try! @protocol.role(name=to),
    label~,
    contract_id=try! @contract.ContractId::new("axis.actual_position"),
  )
}

///|
fn two_step_branch(
  first : @protocol.Interaction,
  second : @protocol.Interaction,
) -> @protocol.ProtocolNode {
  @protocol.ProtocolNode::send(
    first,
    @protocol.ProtocolNode::send(second, @protocol.ProtocolNode::end()),
  )
}

///|
fn parallel_protocol_and_interactions() -> (
  @protocol.GlobalProtocol,
  Array[@protocol.Interaction],
) {
  let first_a = parallel_interaction("sensor_a", "sink_a", "parallel.a.first")
  let second_a = parallel_interaction("sensor_a", "sink_a", "parallel.a.second")
  let first_b = parallel_interaction("sensor_b", "sink_b", "parallel.b.first")
  let second_b = parallel_interaction("sensor_b", "sink_b", "parallel.b.second")
  let body = try! @protocol.ProtocolNode::parallel(
    [two_step_branch(first_a, second_a), two_step_branch(first_b, second_b)],
    @protocol.ProtocolNode::end(),
  )
  (
    try! @protocol.GlobalProtocol::new(protocol_id="parallel.multi_step", body~),
    [first_a, second_a, first_b, second_b],
  )
}

///|
fn parallel_run(
  order : Array[Int],
) -> (@protocol.GlobalProtocol, @isoconformance.NormalizedRun) {
  let (protocol, interactions) = parallel_protocol_and_interactions()
  let recorder = @trace.TraceRecorder::fixture(
    seed=804,
    source="parallel-normalizer",
  )
  let domain = @clock.DomainId::new(name="simulation")
  let objects : Array[@isoconformance.ObjectObservation] = []
  let facts : Array[@isoconformance.InteractionObservation] = []
  for event_index, interaction_index in order {
    let interaction = interactions[interaction_index]
    let at = @clock.DomainInstant::new(domain~, ns=event_index.to_int64() * 10L)
    let event_id = try! recorder.record(
      parent_id=None,
      at~,
      kind=@trace.TxSubmitted,
      backend_mode=@core.SimulationMode,
      lease_id=None,
      blob_digest=None,
      source=interaction.from().label(),
      medium="fixture",
      channel_id=None,
      direction=@trace.TxDirection,
      observed_ns=Some(at.ns()),
      detail=interaction.label(),
    )
    facts.push(
      try! @isoconformance.InteractionObservation::message(
        event_id~,
        at~,
        interaction~,
      ),
    )
    objects.push(
      try! @isoconformance.ObjectObservation::new(
        event_id~,
        at~,
        contract_id=interaction.contract_id(),
        producer=interaction.from(),
        value=@contract.Integer(event_index.to_int64()),
        observed_ns=Some(at.ns()),
      ),
    )
  }
  let trace = try! recorder.finish_committed()
  (
    protocol,
    try! @isoconformance.NormalizedRun::new(
      trace~,
      objects~,
      interactions=facts,
    ),
  )
}

///|
test "parallel matcher accepts multi-step branch interleavings" {
  for order in [[0, 2, 1, 3], [2, 0, 3, 1]] {
    let (protocol, run) = parallel_run(order)
    let verdict = try! @isoconformance.ConformanceChecker::new(
      contracts=@contract.axis_authority_contracts(),
      protocol~,
    ).evaluate(run)
    assert_true(verdict.passes())
    assert_eq(verdict.matched_interaction_count(), 4)
  }
}

///|
test "parallel matcher rejects order violation inside one branch" {
  let (protocol, run) = parallel_run([1, 2, 0, 3])
  let verdict = try! @isoconformance.ConformanceChecker::new(
    contracts=@contract.axis_authority_contracts(),
    protocol~,
  ).evaluate(run)
  assert_true(verdict.status() is @isoconformance.Fail)
  assert_true(
    verdict
    .violations()
    .any(violation => violation.kind == @isoconformance.UnexpectedInteraction),
  )
}
