///|
/// Strict canonical codec for persistent Object Contract sets.

///|
const CONTRACT_SET_SCHEMA : String = "isochronon.contract-set"

///|
const CONTRACT_SET_SCHEMA_VERSION : Int = 1

///|
pub(all) suberror ContractCodecError {
  InvalidJson(String)
  NonCanonicalJson
  UnsupportedSchema(String, Int)
  InvalidDocument(String)
} derive(Eq, Debug)

///|
pub(all) enum ContractSetContentDomain {
  ContractSetContent
}

///|
pub impl @isocontent.ContentDomain for ContractSetContentDomain with fn separator(
  _self,
) {
  "isochronon.contract-set"
}

///|
priv struct ContractSetDocument {
  schema : String
  version : Int
  contracts : Array[ContractDocument]
} derive(ToJson, FromJson)

///|
priv struct ContractDocument {
  id : String
  kind : String
  value_schema : String
  constraints : Array[ConstraintDocument]
  authority : String
  freshness_ns : String
  timeout_ns : String
  clock_requirement : String
  timeout_action : String
  validity : String
} derive(ToJson, FromJson)

///|
priv struct ConstraintDocument {
  kind : String
  first : String
  second : String
  states : Array[String]
} derive(ToJson, FromJson)

///|
pub fn ContractSet::to_canonical_json(self : ContractSet) -> String {
  ToJson::to_json(contract_set_document(self)).stringify()
}

///|
pub fn ContractSet::canonical_content(
  self : ContractSet,
) -> @isocontent.CanonicalBytes[ContractSetContentDomain] {
  try! @isocontent.CanonicalBytes::new(
    ContractSetContent,
    schema_version=CONTRACT_SET_SCHEMA_VERSION,
    @utf8.encode(self.to_canonical_json()),
  )
}

///|
pub fn ContractSet::digest_hex(self : ContractSet) -> String {
  self.canonical_content().digest().to_hex()
}

///|
pub fn contract_set_from_canonical_json(
  text : String,
) -> ContractSet raise ContractCodecError {
  let parsed = @json.parse(text[:]) catch {
    error => raise InvalidJson("\{Repr(error)}")
  }
  let document : ContractSetDocument = @json.from_json(parsed) catch {
    error => raise InvalidJson("\{Repr(error)}")
  }
  if ToJson::to_json(document).stringify() != text {
    raise NonCanonicalJson
  }
  if document.schema != CONTRACT_SET_SCHEMA ||
    document.version != CONTRACT_SET_SCHEMA_VERSION {
    raise UnsupportedSchema(document.schema, document.version)
  }
  let contracts : Array[ObjectContract] = []
  for item in document.contracts {
    contracts.push(decode_contract_document(item))
  }
  let decoded = ContractSet::new(contracts) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
  if decoded.to_canonical_json() != text {
    raise NonCanonicalJson
  }
  decoded
}

///|
fn contract_set_document(contracts : ContractSet) -> ContractSetDocument {
  {
    schema: CONTRACT_SET_SCHEMA,
    version: CONTRACT_SET_SCHEMA_VERSION,
    contracts: contracts.contracts().map(contract_document),
  }
}

///|
fn contract_document(contract : ObjectContract) -> ContractDocument {
  {
    id: contract.id().value(),
    kind: contract.kind().label(),
    value_schema: contract.schema().label(),
    constraints: contract.constraints().map(constraint_document),
    authority: contract.authority().label(),
    freshness_ns: optional_int64_text(contract.temporal().freshness_ns()),
    timeout_ns: optional_int64_text(contract.temporal().timeout_ns()),
    clock_requirement: contract.temporal().clock_requirement().label(),
    timeout_action: contract.temporal().timeout_action().label(),
    validity: validity_text(contract.temporal().validity()),
  }
}

///|
fn constraint_document(constraint : ValueConstraint) -> ConstraintDocument {
  match constraint {
    IntegerRange(minimum, maximum) =>
      {
        kind: "integer-range",
        first: minimum.to_string(),
        second: maximum.to_string(),
        states: [],
      }
    TextLength(maximum) =>
      {
        kind: "text-length",
        first: maximum.to_string(),
        second: "",
        states: [],
      }
    AllowedStates(states) =>
      { kind: "allowed-states", first: "", second: "", states: states.copy() }
  }
}

///|
fn decode_contract_document(
  document : ContractDocument,
) -> ObjectContract raise ContractCodecError {
  let temporal = decode_temporal_policy(document)
  ObjectContract::new(
    id=ContractId::new(document.id) catch {
      error => raise InvalidDocument("\{Repr(error)}")
    },
    kind=decode_object_kind(document.kind),
    schema=decode_value_schema(document.value_schema),
    constraints=document.constraints.map(decode_constraint_document),
    authority=decode_authority(document.authority),
    temporal~,
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn decode_temporal_policy(
  document : ContractDocument,
) -> TemporalPolicy raise ContractCodecError {
  let freshness = decode_optional_int64(document.freshness_ns)
  let timeout = decode_optional_int64(document.timeout_ns)
  let clock_requirement = decode_clock_requirement(document.clock_requirement)
  let validity = decode_validity(document.validity)
  let timeout_action = decode_timeout_policy(document.timeout_action)
  match (freshness, timeout) {
    (Some(freshness_ns), Some(timeout_ns)) =>
      TemporalPolicy::new(
        freshness_ns~,
        timeout_ns~,
        clock_requirement~,
        validity~,
        timeout_action~,
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    (Some(freshness_ns), None) =>
      TemporalPolicy::new(
        freshness_ns~,
        clock_requirement~,
        validity~,
        timeout_action~,
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    (None, Some(timeout_ns)) =>
      TemporalPolicy::new(
        timeout_ns~,
        clock_requirement~,
        validity~,
        timeout_action~,
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    (None, None) =>
      TemporalPolicy::new(clock_requirement~, validity~, timeout_action~) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
  }
}

///|
fn decode_constraint_document(
  document : ConstraintDocument,
) -> ValueConstraint raise ContractCodecError {
  match document.kind {
    "integer-range" =>
      ValueConstraint::integer_range(
        decode_required_int64(document.first),
        decode_required_int64(document.second),
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    "text-length" =>
      ValueConstraint::text_length(decode_required_int(document.first)) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    "allowed-states" =>
      ValueConstraint::allowed_states(document.states) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    value => raise InvalidDocument("unknown constraint kind " + value)
  }
}

///|
fn decode_object_kind(value : String) -> ObjectKind raise ContractCodecError {
  match value {
    "command" => Command
    "query" => Query
    "signal" => Signal
    "event" => Event
    "lifecycle" => Lifecycle
    _ => raise InvalidDocument("unknown object kind " + value)
  }
}

///|
fn decode_value_schema(value : String) -> ValueSchema raise ContractCodecError {
  match value {
    "bool" => BoolValue
    "i8" => I8Value
    "i16" => I16Value
    "i32" => I32Value
    "u16" => U16Value
    "state" => StateValue
    "text" => TextValue
    _ => raise InvalidDocument("unknown value schema " + value)
  }
}

///|
fn decode_authority(value : String) -> AuthorityPolicy raise ContractCodecError {
  if value == "any-producer" {
    AnyProducer
  } else if value == "read-only" {
    ReadOnly
  } else {
    let prefix = "producer-role:"
    if value.has_prefix(prefix) && value.length() > prefix.length() {
      AuthorityPolicy::producer_role(value[prefix.length():].to_owned()) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    } else {
      raise InvalidDocument("unknown authority " + value)
    }
  }
}

///|
fn decode_clock_requirement(
  value : String,
) -> ClockRequirement raise ContractCodecError {
  match value {
    "logical" => LogicalClock
    "physical" => PhysicalClock
    _ => raise InvalidDocument("unknown clock requirement " + value)
  }
}

///|
fn decode_timeout_policy(
  value : String,
) -> TimeoutPolicy raise ContractCodecError {
  match value {
    "none" => NoTimeoutAction
    "hold_last" => HoldLast
    "reject" => Reject
    _ => {
      let prefix = "transition_to:"
      if value.has_prefix(prefix) && value.length() > prefix.length() {
        TimeoutPolicy::transition_to(value[prefix.length():].to_owned()) catch {
          error => raise InvalidDocument("\{Repr(error)}")
        }
      } else {
        raise InvalidDocument("unknown timeout action " + value)
      }
    }
  }
}

///|
fn validity_text(value : ValidityPolicy) -> String {
  match value {
    AlwaysValid => "always"
    UntilReplaced => "until-replaced"
    ValidFor(duration_ns) => "valid-for:" + duration_ns.to_string()
  }
}

///|
fn decode_validity(value : String) -> ValidityPolicy raise ContractCodecError {
  if value == "always" {
    AlwaysValid
  } else if value == "until-replaced" {
    UntilReplaced
  } else {
    let prefix = "valid-for:"
    if value.has_prefix(prefix) && value.length() > prefix.length() {
      ValidityPolicy::valid_for(
        decode_required_int64(value[prefix.length():].to_owned()),
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    } else {
      raise InvalidDocument("unknown validity " + value)
    }
  }
}

///|
fn optional_int64_text(value : Int64?) -> String {
  value.map(number => number.to_string()).unwrap_or("")
}

///|
fn decode_optional_int64(value : String) -> Int64? raise ContractCodecError {
  if value.is_empty() {
    None
  } else {
    Some(decode_required_int64(value))
  }
}

///|
fn decode_required_int64(value : String) -> Int64 raise ContractCodecError {
  @string.parse_int64(value[:]) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn decode_required_int(value : String) -> Int raise ContractCodecError {
  @string.parse_int(value[:]) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}
