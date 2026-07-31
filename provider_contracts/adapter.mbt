///|
/// Provider-neutral normalization contract.
///
/// Concrete address/codec/label bindings belong to provider release modules;
/// this package only transforms an explicit resolved binding set and Lockwire
/// trace into `isoconformance` input.

///|
pub fn package_id() -> String {
  "provider_contracts"
}

///|
pub(all) suberror ProviderNormalizationError {
  InvalidBinding(String)
  AmbiguousBinding(String)
  MissingValue(String)
  ConformanceInput(String)
} derive(Eq, Debug)

///|
pub(all) enum ProviderValueSource {
  BlobInteger
  BlobBoolean
  BlobText
  FixedState(String)
} derive(Eq, Debug)

///|
pub struct ResolvedProviderBinding {
  priv contract_id : @contract.ContractId
  priv binding_id : String
  priv provider_id : String
  priv medium_id : String
  priv label : String
  priv direction : @trace.RunDirection?
  priv producer : @protocol.Role
  priv address : String
  priv codec : String
  priv value_source : ProviderValueSource
} derive(Eq, Debug)

///|
pub fn ResolvedProviderBinding::new(
  contract_id~ : @contract.ContractId,
  binding_id~ : String,
  provider_id~ : String,
  medium_id? : String = "",
  label~ : String,
  direction? : @trace.RunDirection,
  producer~ : @protocol.Role,
  address? : String = "",
  codec? : String = "",
  value_source~ : ProviderValueSource,
) -> ResolvedProviderBinding raise ProviderNormalizationError {
  if binding_id.is_empty() ||
    provider_id.is_empty() ||
    label.is_empty() ||
    codec.is_empty() {
    raise InvalidBinding("binding/provider/label/codec must not be empty")
  }
  match value_source {
    FixedState(value) if value.is_empty() =>
      raise InvalidBinding("fixed state must not be empty")
    _ => ()
  }
  {
    contract_id,
    binding_id,
    provider_id,
    medium_id,
    label,
    direction,
    producer,
    address,
    codec,
    value_source,
  }
}

///|
pub fn ResolvedProviderBinding::contract_id(
  self : ResolvedProviderBinding,
) -> @contract.ContractId {
  self.contract_id
}

///|
pub fn ResolvedProviderBinding::binding_id(
  self : ResolvedProviderBinding,
) -> String {
  self.binding_id
}

///|
pub fn ResolvedProviderBinding::provider_id(
  self : ResolvedProviderBinding,
) -> String {
  self.provider_id
}

///|
pub fn ResolvedProviderBinding::medium_id(
  self : ResolvedProviderBinding,
) -> String {
  self.medium_id
}

///|
pub fn ResolvedProviderBinding::label(self : ResolvedProviderBinding) -> String {
  self.label
}

///|
pub fn ResolvedProviderBinding::direction(
  self : ResolvedProviderBinding,
) -> @trace.RunDirection? {
  self.direction
}

///|
pub fn ResolvedProviderBinding::producer(
  self : ResolvedProviderBinding,
) -> @protocol.Role {
  self.producer
}

///|
pub fn ResolvedProviderBinding::address(
  self : ResolvedProviderBinding,
) -> String {
  self.address
}

///|
pub fn ResolvedProviderBinding::codec(self : ResolvedProviderBinding) -> String {
  self.codec
}

///|
pub fn ResolvedProviderBinding::value_source(
  self : ResolvedProviderBinding,
) -> ProviderValueSource {
  self.value_source
}

///|
pub fn ResolvedProviderBinding::matches(
  self : ResolvedProviderBinding,
  event : @trace.RunEvent,
) -> Bool {
  let medium_ok = self.medium_id.is_empty() || self.medium_id == event.medium()
  let direction_ok = match self.direction {
    Some(expected) => expected == event.direction()
    None => true
  }
  self.label == event.detail() && medium_ok && direction_ok
}

///|
pub fn normalize_run(
  trace~ : @trace.RunTraceArtifact,
  contracts~ : @contract.ContractSet,
  protocol~ : @protocol.GlobalProtocol,
  bindings~ : Array[ResolvedProviderBinding],
) -> @isoconformance.NormalizedRun raise ProviderNormalizationError {
  validate_bindings(contracts, bindings)
  let object_facts : Array[@isoconformance.ObjectObservation] = []
  let interaction_facts : Array[@isoconformance.InteractionObservation] = []
  let interactions = protocol.interactions()
  for event in trace.events() {
    if event.direction() == @trace.FaultDirection {
      interaction_facts.push(
        @isoconformance.InteractionObservation::fault(
          event_id=event.event_id(),
          at=event.at(),
          fault_id=event.detail(),
        ) catch {
          err => raise ConformanceInput("\{Repr(err)}")
        },
      )
      continue
    }
    let matches = bindings.filter(binding => binding.matches(event))
    if matches.length() > 1 {
      raise AmbiguousBinding(event.detail())
    }
    guard matches is [binding] else { continue }
    let object = contracts.resolve(binding.contract_id())
    guard object is Some(_) else {
      raise InvalidBinding(
        "binding references unknown contract " + binding.contract_id().value(),
      )
    }
    let value = decode_value(trace, event, binding)
    object_facts.push(
      @isoconformance.ObjectObservation::new(
        event_id=event.event_id(),
        at=event.at(),
        contract_id=binding.contract_id(),
        producer=binding.producer(),
        value~,
        observed_ns=event.observed_ns(),
      ) catch {
        err => raise ConformanceInput("\{Repr(err)}")
      },
    )
    let candidates = interactions.filter(interaction => {
      interaction.label() == binding.label() &&
      interaction.contract_id() == binding.contract_id()
    })
    if candidates.is_empty() {
      continue
    }
    let shape = candidates[0]
    if candidates.any(candidate => {
        candidate.from() != shape.from() || candidate.to() != shape.to()
      }) {
      raise AmbiguousBinding(
        "protocol label has more than one role shape: " + binding.label(),
      )
    }
    interaction_facts.push(
      @isoconformance.InteractionObservation::message(
        event_id=event.event_id(),
        at=event.at(),
        interaction=shape,
      ) catch {
        err => raise ConformanceInput("\{Repr(err)}")
      },
    )
  }
  @isoconformance.NormalizedRun::new(
    trace~,
    objects=object_facts,
    interactions=interaction_facts,
  ) catch {
    err => raise ConformanceInput("\{Repr(err)}")
  }
}

///|
pub fn check_trace(
  trace~ : @trace.RunTraceArtifact,
  contracts~ : @contract.ContractSet,
  protocol~ : @protocol.GlobalProtocol,
  bindings~ : Array[ResolvedProviderBinding],
) -> @isoconformance.ConformanceVerdict raise ProviderNormalizationError {
  let checker = @isoconformance.ConformanceChecker::new(contracts~, protocol~) catch {
    err => raise ConformanceInput("\{Repr(err)}")
  }
  checker.evaluate(normalize_run(trace~, contracts~, protocol~, bindings~))
}

///|
fn validate_bindings(
  contracts : @contract.ContractSet,
  bindings : ArrayView[ResolvedProviderBinding],
) -> Unit raise ProviderNormalizationError {
  let ids : Array[String] = []
  for binding in bindings {
    if !contracts.contains(binding.contract_id()) {
      raise InvalidBinding("unknown contract " + binding.contract_id().value())
    }
    if ids.contains(binding.binding_id()) {
      raise InvalidBinding("duplicate binding " + binding.binding_id())
    }
    ids.push(binding.binding_id())
  }
}

///|
fn decode_value(
  trace : @trace.RunTraceArtifact,
  event : @trace.RunEvent,
  binding : ResolvedProviderBinding,
) -> @contract.ContractValue raise ProviderNormalizationError {
  match binding.value_source() {
    BlobInteger =>
      match trace.event_blob_int(event) {
        Some(actual) => @contract.Integer(actual.to_int64())
        None => raise MissingValue(binding.binding_id())
      }
    BlobBoolean =>
      match trace.event_blob_int(event) {
        Some(actual) => @contract.Bool(actual != 0)
        None => raise MissingValue(binding.binding_id())
      }
    BlobText =>
      match trace.event_blob_text(event) {
        Some(actual) => @contract.Text(actual)
        None => raise MissingValue(binding.binding_id())
      }
    FixedState(actual) => @contract.State(actual)
  }
}
