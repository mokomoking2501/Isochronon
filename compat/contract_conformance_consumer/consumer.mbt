///|
pub fn public_interface_versions() -> Array[Int] {
  [
    @isocontract.interface_version(),
    @concord.interface_version(),
    @isoconformance.interface_version(),
  ]
}

///|
pub fn persistent_truth_digests() -> Array[String] {
  let contracts = @isocontract.axis_authority_contracts()
  let decoded_contracts = try! @isocontract.contract_set_from_canonical_json(
    contracts.to_canonical_json(),
  )
  let protocol = @concord.axis_authority_protocol()
  let decoded_protocol = try! @concord.global_protocol_from_canonical_json(
    protocol.to_canonical_json(),
  )
  [decoded_contracts.digest_hex(), decoded_protocol.digest_hex()]
}

///|
pub fn external_conformance_fixture() -> @isoconformance.ConformanceVerdict {
  let recorder = @trace.TraceRecorder::fixture(
    seed=3_003,
    source="external-conformance-consumer",
  )
  let domain = @clock.DomainId::new(name="simulation")
  let protocol = @concord.axis_authority_protocol()
  let interactions = protocol.interactions()
  let values = [
    @isocontract.State("enabled"),
    @isocontract.Integer(0x21L),
    @isocontract.Integer(120L),
    @isocontract.Integer(118L),
  ]
  let objects : Array[@isoconformance.ObjectObservation] = []
  let messages : Array[@isoconformance.InteractionObservation] = []
  for index, interaction in interactions {
    let at = @clock.DomainInstant::new(
      domain~,
      ns=index.to_int64() * 10L,
    )
    let event_id = try! recorder.record(
      parent_id=None,
      at~,
      kind=@trace.ScenarioTransition,
      backend_mode=@core.SimulationMode,
      lease_id=None,
      blob_digest=None,
      source=interaction.from().label(),
      medium="external-fixture",
      channel_id=None,
      direction=@trace.MetaDirection,
      observed_ns=Some(at.ns()),
      detail=interaction.label(),
    )
    objects.push(
      try! @isoconformance.ObjectObservation::new(
        event_id~,
        at~,
        contract_id=interaction.contract_id(),
        producer=interaction.from(),
        value=values[index],
        observed_ns=Some(at.ns()),
      ),
    )
    messages.push(
      try! @isoconformance.InteractionObservation::message(
        event_id~,
        at~,
        interaction~,
      ),
    )
  }
  let trace = try! recorder.finish_committed()
  let run = try! @isoconformance.NormalizedRun::new(
    trace~,
    objects~,
    interactions=messages,
  )
  try! @isoconformance.ConformanceChecker::new(
    contracts=@isocontract.axis_authority_contracts(),
    protocol~,
  ).evaluate(run)
}
