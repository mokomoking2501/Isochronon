///|
fn conformance_trace(
  terminal : @trace.RunTerminalKind,
  stale_event_index? : Int = -1,
) -> (@trace.RunTraceArtifact, Array[@trace.RunEvent]) {
  let recorder = @trace.TraceRecorder::fixture(seed=73, source="controller")
  let domain = @clock.DomainId::new(name="simulation")
  let specs = [
    ("axis.lifecycle.enable", @trace.TxDirection, "controller"),
    ("axis.statusword.ack", @trace.RxDirection, "drive"),
    ("axis.target_position.command", @trace.TxDirection, "controller"),
    ("axis.actual_position.signal", @trace.RxDirection, "drive"),
  ]
  for index, spec in specs {
    let (label, direction, source) = spec
    let observed_ns = index.to_int64() * 10L +
      (if index == stale_event_index { 2_000_001L } else { 0L })
    ignore(
      try! recorder.record(
        parent_id=None,
        at=@clock.DomainInstant::new(domain~, ns=index.to_int64() * 10L),
        kind=if direction == @trace.TxDirection {
          @trace.TxSubmitted
        } else {
          @trace.RxPolled
        },
        backend_mode=@core.SimulationMode,
        lease_id=None,
        blob_digest=None,
        source~,
        medium="fixture",
        channel_id=None,
        direction~,
        observed_ns=Some(observed_ns),
        detail=label,
      ),
    )
  }
  let artifact = try! recorder.finish(
    try! @trace.RunTraceTerminal::new(
      kind=terminal,
      reason=if terminal is @trace.Incomplete { "interrupted" } else { "" },
      loss_count=0,
    ),
  )
  (artifact, artifact.events())
}

///|
fn normalized_axis_run(
  terminal : @trace.RunTerminalKind,
  wrong_value? : Bool = false,
  stale_event_index? : Int = -1,
  omit_object_index? : Int = -1,
  wrong_producer_index? : Int = -1,
) -> @isoconformance.NormalizedRun {
  let (trace, events) = conformance_trace(terminal, stale_event_index~)
  let protocol = @protocol.axis_authority_protocol()
  let interactions : Array[@isoconformance.InteractionObservation] = []
  let objects : Array[@isoconformance.ObjectObservation] = []
  let producers = [
    try! @protocol.role(name="controller"),
    try! @protocol.role(name="drive"),
    try! @protocol.role(name="controller"),
    try! @protocol.role(name="drive"),
  ]
  let values = [
    @contract.State("enabled"),
    @contract.Integer(0x21L),
    if wrong_value {
      @contract.Text("bad")
    } else {
      @contract.Integer(100L)
    },
    @contract.Integer(95L),
  ]
  let mut node = protocol.body()
  for index in 0..<events.length() {
    guard node is @protocol.Send(interaction, next) else {
      abort("axis fixture must be linear")
    }
    interactions.push(
      try! @isoconformance.InteractionObservation::message(
        event_id=events[index].event_id(),
        at=events[index].at(),
        interaction~,
      ),
    )
    if index != omit_object_index {
      objects.push(
        try! @isoconformance.ObjectObservation::new(
          event_id=events[index].event_id(),
          at=events[index].at(),
          contract_id=interaction.contract_id(),
          producer=if index == wrong_producer_index {
            producers[0]
          } else {
            producers[index]
          },
          value=values[index],
          observed_ns=events[index].observed_ns(),
        ),
      )
    }
    node = next
  }
  try! @isoconformance.NormalizedRun::new(trace~, objects~, interactions~)
}

///|
test "committed normalized run passes with exact trace provenance" {
  let checker = try! @isoconformance.ConformanceChecker::new(
    contracts=@contract.axis_authority_contracts(),
    protocol=@protocol.axis_authority_protocol(),
  )
  let verdict = checker.evaluate(normalized_axis_run(@trace.Committed))
  assert_true(verdict.passes())
  assert_true(verdict.status() is @isoconformance.Pass)
  assert_eq(verdict.checked_object_fact_count(), 4)
  assert_eq(verdict.matched_interaction_count(), 4)
  assert_eq(verdict.evidence().length(), 8)
  assert_eq(verdict.trace_digest().length(), 64)
}

///|
test "schema violation produces typed fail verdict" {
  let checker = try! @isoconformance.ConformanceChecker::new(
    contracts=@contract.axis_authority_contracts(),
    protocol=@protocol.axis_authority_protocol(),
  )
  let verdict = checker.evaluate(
    normalized_axis_run(@trace.Committed, wrong_value=true),
  )
  assert_true(verdict.status() is @isoconformance.Fail)
  assert_true(
    verdict.violations().any(item => item.kind is @isoconformance.ObjectSchema),
  )
}

///|
test "freshness and exact message-object coupling produce typed violations" {
  let checker = try! @isoconformance.ConformanceChecker::new(
    contracts=@contract.axis_authority_contracts(),
    protocol=@protocol.axis_authority_protocol(),
  )
  let stale = checker.evaluate(
    normalized_axis_run(@trace.Committed, stale_event_index=1),
  )
  assert_true(
    stale.violations().any(item => item.kind == @isoconformance.Freshness),
  )
  let missing = checker.evaluate(
    normalized_axis_run(@trace.Committed, omit_object_index=2),
  )
  assert_true(
    missing
    .violations()
    .any(item => {
      item.kind == @isoconformance.MissingObjectObservation &&
      item.message.contains("exact normalized object observation")
    }),
  )
  let wrong_producer = checker.evaluate(
    normalized_axis_run(@trace.Committed, wrong_producer_index=1),
  )
  assert_true(
    wrong_producer
    .violations()
    .any(item => item.kind == @isoconformance.MissingObjectObservation),
  )
}

///|
test "timeout action facts are evaluated by the single conformance verdict" {
  let checker = try! @isoconformance.ConformanceChecker::new(
    contracts=@contract.axis_authority_contracts(),
    protocol=@protocol.axis_authority_protocol(),
  )
  let stale = normalized_axis_run(@trace.Committed, stale_event_index=1)
  let event = stale.trace().events()[1]
  let contract_id = try! @contract.ContractId::new("axis.statusword")
  let matched_action = try! @isoconformance.TimeoutActionObservation::new(
    trigger_event_id=event.event_id(),
    contract_id~,
    action=@contract.HoldLast,
  )
  let matched_run = try! @isoconformance.NormalizedRun::new(
    trace=stale.trace(),
    objects=stale.object_observations(),
    interactions=stale.interaction_observations(),
    timeout_actions=[matched_action],
  )
  let matched = checker.evaluate(matched_run)
  assert_eq(matched.checked_timeout_action_fact_count(), 1)
  assert_true(
    matched
    .timeout_action_evaluations()
    .any(evaluation => evaluation.status is @isoconformance.TimeoutActionMatched),
  )
  assert_false(
    matched
    .violations()
    .any(violation => violation.kind is @isoconformance.MissingTimeoutAction),
  )
  let missing = checker.evaluate(stale)
  assert_true(
    missing
    .violations()
    .any(violation => violation.kind is @isoconformance.MissingTimeoutAction),
  )
  let mismatched_run = try! @isoconformance.NormalizedRun::new(
    trace=matched_run.trace(),
    objects=matched_run.object_observations(),
    interactions=matched_run.interaction_observations(),
    timeout_actions=[
      try! @isoconformance.TimeoutActionObservation::new(
        trigger_event_id=event.event_id(),
        contract_id~,
        action=@contract.Reject,
      ),
    ],
  )
  let mismatched = checker.evaluate(mismatched_run)
  assert_true(
    mismatched
    .violations()
    .any(violation => violation.kind is @isoconformance.TimeoutActionMismatch),
  )
  let normal = normalized_axis_run(@trace.Committed)
  let orphan_run = try! @isoconformance.NormalizedRun::new(
    trace=normal.trace(),
    objects=normal.object_observations(),
    interactions=normal.interaction_observations(),
    timeout_actions=[
      try! @isoconformance.TimeoutActionObservation::new(
        trigger_event_id=normal.trace().events()[1].event_id(),
        contract_id~,
        action=@contract.HoldLast,
      ),
    ],
  )
  let orphan = checker.evaluate(orphan_run)
  assert_true(
    orphan
    .violations()
    .any(violation => violation.kind is @isoconformance.OrphanTimeoutAction),
  )
  try
    @isoconformance.NormalizedRun::new(trace=matched_run.trace(), timeout_actions=[
      matched_action, matched_action,
    ])
  catch {
    @isoconformance.ConformanceError::DuplicateTimeoutActionFact(_, id) =>
      assert_eq(id, "axis.statusword")
    _ => fail("expected duplicate timeout action fact")
  } noraise {
    _ => fail("expected duplicate timeout action rejection")
  }
}

///|
test "incomplete trace never becomes pass" {
  let checker = try! @isoconformance.ConformanceChecker::new(
    contracts=@contract.axis_authority_contracts(),
    protocol=@protocol.axis_authority_protocol(),
  )
  let verdict = checker.evaluate(normalized_axis_run(@trace.Incomplete))
  assert_true(verdict.status() is @isoconformance.Incomplete)
  assert_false(verdict.passes())
}

///|
test "normalization rejects missing and time-drifted provenance" {
  let (trace, events) = conformance_trace(@trace.Committed)
  let interaction = try! @protocol.Interaction::new(
    from=try! @protocol.role(name="controller"),
    to=try! @protocol.role(name="drive"),
    label="axis.lifecycle.enable",
    contract_id=try! @contract.ContractId::new("axis.lifecycle"),
  )
  try
    @isoconformance.NormalizedRun::new(trace~, interactions=[
      try! @isoconformance.InteractionObservation::message(
        event_id=99L,
        at=events[0].at(),
        interaction~,
      ),
    ])
  catch {
    @isoconformance.ConformanceError::MissingTraceEvent(99L) => ()
    _ => fail("expected missing provenance")
  } noraise {
    _ => fail("expected missing provenance rejection")
  }
  try
    @isoconformance.NormalizedRun::new(trace~, interactions=[
      try! @isoconformance.InteractionObservation::message(
        event_id=events[0].event_id(),
        at=@clock.DomainInstant::new(
          domain=events[0].at().domain(),
          ns=events[0].at().ns() + 1L,
        ),
        interaction~,
      ),
    ])
  catch {
    @isoconformance.ConformanceError::TraceTimeMismatch(_) => ()
    _ => fail("expected time mismatch")
  } noraise {
    _ => fail("expected time mismatch rejection")
  }
  try
    @isoconformance.NormalizedRun::new(trace~, objects=[
      try! @isoconformance.ObjectObservation::new(
        event_id=events[0].event_id(),
        at=events[0].at(),
        contract_id=interaction.contract_id(),
        producer=interaction.from(),
        value=@contract.State("enabled"),
        observed_ns=Some(events[0].at().ns() + 1L),
      ),
    ])
  catch {
    @isoconformance.ConformanceError::TraceObservationTimeMismatch(_) => ()
    _ => fail("expected observed-time mismatch")
  } noraise {
    _ => fail("expected observed-time mismatch rejection")
  }
}

///|
test "one trace event may prove distinct object facts but not duplicates" {
  let (trace, events) = conformance_trace(@trace.Committed)
  let controller = try! @protocol.role(name="controller")
  let lifecycle = try! @contract.ContractId::new("axis.lifecycle")
  let target = try! @contract.ContractId::new("axis.target_position")
  let first = try! @isoconformance.ObjectObservation::new(
    event_id=events[0].event_id(),
    at=events[0].at(),
    contract_id=lifecycle,
    producer=controller,
    value=@contract.State("enabled"),
    observed_ns=events[0].observed_ns(),
  )
  let second = try! @isoconformance.ObjectObservation::new(
    event_id=events[0].event_id(),
    at=events[0].at(),
    contract_id=target,
    producer=controller,
    value=@contract.Integer(7L),
    observed_ns=events[0].observed_ns(),
  )
  let run = try! @isoconformance.NormalizedRun::new(trace~, objects=[
    first, second,
  ])
  assert_eq(run.object_observations().length(), 2)
  try @isoconformance.NormalizedRun::new(trace~, objects=[first, first]) catch {
    @isoconformance.ConformanceError::DuplicateObjectFact(_, id) =>
      assert_eq(id, "axis.lifecycle")
    _ => fail("expected duplicate object fact")
  } noraise {
    _ => fail("expected duplicate object fact rejection")
  }
}

///|
fn recovery_trace() -> (@trace.RunTraceArtifact, Array[@trace.RunEvent]) {
  let recorder = @trace.TraceRecorder::fixture(seed=91, source="recovery")
  let domain = @clock.DomainId::new(name="simulation")
  for index, label in ["control-signal", "axis.statusword.ack"] {
    let at = @clock.DomainInstant::new(domain~, ns=index.to_int64() * 10L)
    ignore(
      try! recorder.record(
        parent_id=None,
        at~,
        kind=@trace.ScenarioTransition,
        backend_mode=@core.SimulationMode,
        lease_id=None,
        blob_digest=None,
        source=if index == 0 { "runtime" } else { "drive" },
        medium="fixture",
        channel_id=None,
        direction=if index == 0 {
          @trace.MetaDirection
        } else {
          @trace.RxDirection
        },
        observed_ns=Some(at.ns()),
        detail=label,
      ),
    )
  }
  let trace = try! recorder.finish_committed()
  (trace, trace.events())
}

///|
test "timeout fallback and fault recovery consume explicit control facts" {
  let controller = try! @protocol.role(name="controller")
  let drive = try! @protocol.role(name="drive")
  let normal = try! @protocol.Interaction::new(
    from=controller,
    to=drive,
    label="axis.lifecycle.enable",
    contract_id=try! @contract.ContractId::new("axis.lifecycle"),
  )
  let recovery = try! @protocol.Interaction::new(
    from=drive,
    to=controller,
    label="axis.statusword.ack",
    contract_id=try! @contract.ContractId::new("axis.statusword"),
  )
  let recovery_body = @protocol.ProtocolNode::send(recovery, @protocol.End)
  let timeout_protocol = try! @protocol.GlobalProtocol::new(
    protocol_id="timeout.recovery",
    body=try! @protocol.ProtocolNode::timeout(
      10L,
      @protocol.ProtocolNode::send(normal, @protocol.End),
      recovery_body,
    ),
  )
  let fault_protocol = try! @protocol.GlobalProtocol::new(
    protocol_id="fault.recovery",
    body=try! @protocol.ProtocolNode::fault(
      "drive.fault",
      @protocol.ProtocolNode::send(normal, @protocol.End),
      recovery_body,
    ),
  )
  let (trace, events) = recovery_trace()
  let object = try! @isoconformance.ObjectObservation::new(
    event_id=events[1].event_id(),
    at=events[1].at(),
    contract_id=recovery.contract_id(),
    producer=drive,
    value=@contract.Integer(0x21L),
    observed_ns=events[1].observed_ns(),
  )
  let message = try! @isoconformance.InteractionObservation::message(
    event_id=events[1].event_id(),
    at=events[1].at(),
    interaction=recovery,
  )
  let timeout_run = try! @isoconformance.NormalizedRun::new(
    trace~,
    objects=[object],
    interactions=[
      try! @isoconformance.InteractionObservation::timeout(
        event_id=events[0].event_id(),
        at=events[0].at(),
      ),
      message,
    ],
  )
  assert_true(
    (try! @isoconformance.ConformanceChecker::new(
      contracts=@contract.axis_authority_contracts(),
      protocol=timeout_protocol,
    ))
    .evaluate(timeout_run)
    .passes(),
  )
  let fault_run = try! @isoconformance.NormalizedRun::new(
    trace~,
    objects=[object],
    interactions=[
      try! @isoconformance.InteractionObservation::fault(
        event_id=events[0].event_id(),
        at=events[0].at(),
        fault_id="drive.fault",
      ),
      message,
    ],
  )
  assert_true(
    (try! @isoconformance.ConformanceChecker::new(
      contracts=@contract.axis_authority_contracts(),
      protocol=fault_protocol,
    ))
    .evaluate(fault_run)
    .passes(),
  )
}
