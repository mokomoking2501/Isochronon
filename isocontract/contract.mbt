///|
/// Pure logical Object Contract kernel.

///|
pub fn package_id() -> String {
  "isocontract"
}

///|
pub fn interface_version() -> Int {
  1
}

///|
pub(all) suberror ContractError {
  InvalidIdentity(String)
  InvalidTemporalPolicy(String)
  InvalidConstraint(String)
  InvalidContract(String)
  DuplicateContract(String)
} derive(Eq, Debug)

///|
pub struct ContractId {
  priv value : String
} derive(Eq, Debug)

///|
pub fn ContractId::new(value : String) -> ContractId raise ContractError {
  if !valid_identity(value) {
    raise InvalidIdentity(value)
  }
  { value, }
}

///|
pub fn ContractId::value(self : ContractId) -> String {
  self.value
}

///|
pub(all) enum ObjectKind {
  Signal
  Command
  Query
  Event
  Lifecycle
} derive(Eq, Debug)

///|
pub fn ObjectKind::label(self : ObjectKind) -> String {
  match self {
    Signal => "signal"
    Command => "command"
    Query => "query"
    Event => "event"
    Lifecycle => "lifecycle"
  }
}

///|
pub(all) enum ValueSchema {
  BoolValue
  I8Value
  I16Value
  I32Value
  U16Value
  StateValue
  TextValue
} derive(Eq, Debug)

///|
pub fn ValueSchema::label(self : ValueSchema) -> String {
  match self {
    BoolValue => "bool"
    I8Value => "i8"
    I16Value => "i16"
    I32Value => "i32"
    U16Value => "u16"
    StateValue => "state"
    TextValue => "text"
  }
}

///|
pub(all) enum ContractValue {
  Bool(Bool)
  Integer(Int64)
  State(String)
  Text(String)
} derive(Eq, Debug)

///|
pub fn ContractValue::schema_matches(
  self : ContractValue,
  schema : ValueSchema,
) -> Bool {
  match (self, schema) {
    (Bool(_), BoolValue) => true
    (Integer(value), I8Value) => value >= -128L && value <= 127L
    (Integer(value), I16Value) => value >= -32_768L && value <= 32_767L
    (Integer(value), I32Value) =>
      value >= -2_147_483_648L && value <= 2_147_483_647L
    (Integer(value), U16Value) => value >= 0L && value <= 65_535L
    (State(_), StateValue) => true
    (Text(_), TextValue) => true
    _ => false
  }
}

///|
pub(all) enum ValueConstraint {
  IntegerRange(Int64, Int64)
  TextLength(Int)
  AllowedStates(Array[String])
} derive(Eq, Debug)

///|
pub fn ValueConstraint::integer_range(
  minimum : Int64,
  maximum : Int64,
) -> ValueConstraint raise ContractError {
  if minimum > maximum {
    raise InvalidConstraint("integer range minimum exceeds maximum")
  }
  IntegerRange(minimum, maximum)
}

///|
pub fn ValueConstraint::text_length(
  maximum : Int,
) -> ValueConstraint raise ContractError {
  if maximum <= 0 {
    raise InvalidConstraint("text length must be positive")
  }
  TextLength(maximum)
}

///|
pub fn ValueConstraint::allowed_states(
  values : Array[String],
) -> ValueConstraint raise ContractError {
  if values.is_empty() {
    raise InvalidConstraint("allowed state set must not be empty")
  }
  let copied : Array[String] = []
  for value in values {
    if !valid_identity(value) {
      raise InvalidConstraint("allowed state identity is invalid: " + value)
    }
    if copied.contains(value) {
      raise InvalidConstraint("duplicate allowed state: " + value)
    }
    copied.push(value)
  }
  AllowedStates(copied)
}

///|
pub fn ValueConstraint::accepts(
  self : ValueConstraint,
  value : ContractValue,
) -> Bool {
  match (self, value) {
    (IntegerRange(minimum, maximum), Integer(actual)) =>
      actual >= minimum && actual <= maximum
    (TextLength(maximum), Text(actual)) => actual.length() <= maximum
    (AllowedStates(values), State(actual)) => values.contains(actual)
    _ => false
  }
}

///|
fn copy_constraint(value : ValueConstraint) -> ValueConstraint {
  match value {
    AllowedStates(values) => AllowedStates(values.copy())
    other => other
  }
}

///|
pub(all) enum AuthorityPolicy {
  AnyProducer
  ReadOnly
  ProducerRole(String)
} derive(Eq, Debug)

///|
pub fn AuthorityPolicy::producer_role(
  role : String,
) -> AuthorityPolicy raise ContractError {
  if !valid_identity(role) {
    raise InvalidIdentity(role)
  }
  ProducerRole(role)
}

///|
pub fn AuthorityPolicy::allows_producer(
  self : AuthorityPolicy,
  role : String,
) -> Bool {
  match self {
    AnyProducer | ReadOnly => valid_identity(role)
    ProducerRole(expected) => expected == role
  }
}

///|
pub fn AuthorityPolicy::allows_command_from(
  self : AuthorityPolicy,
  role : String,
) -> Bool {
  match self {
    AnyProducer => valid_identity(role)
    ReadOnly => false
    ProducerRole(expected) => expected == role
  }
}

///|
pub fn AuthorityPolicy::label(self : AuthorityPolicy) -> String {
  match self {
    AnyProducer => "any-producer"
    ReadOnly => "read-only"
    ProducerRole(role) => "producer-role:" + role
  }
}

///|
pub(all) enum ClockRequirement {
  LogicalClock
  PhysicalClock
} derive(Eq, Debug)

///|
pub fn ClockRequirement::label(self : ClockRequirement) -> String {
  match self {
    LogicalClock => "logical"
    PhysicalClock => "physical"
  }
}

///|
pub(all) enum TimeoutPolicy {
  NoTimeoutAction
  HoldLast
  Reject
  TransitionTo(String)
} derive(Eq, Debug)

///|
pub fn TimeoutPolicy::transition_to(
  lifecycle_state : String,
) -> TimeoutPolicy raise ContractError {
  if !valid_identity(lifecycle_state) {
    raise InvalidIdentity(lifecycle_state)
  }
  TransitionTo(lifecycle_state)
}

///|
pub fn TimeoutPolicy::label(self : TimeoutPolicy) -> String {
  match self {
    NoTimeoutAction => "none"
    HoldLast => "hold_last"
    Reject => "reject"
    TransitionTo(state) => "transition_to:" + state
  }
}

///|
pub(all) enum ValidityPolicy {
  AlwaysValid
  UntilReplaced
  ValidFor(Int64)
} derive(Eq, Debug)

///|
pub fn ValidityPolicy::valid_for(
  duration_ns : Int64,
) -> ValidityPolicy raise ContractError {
  if duration_ns <= 0L {
    raise InvalidTemporalPolicy("validity duration must be positive")
  }
  ValidFor(duration_ns)
}

///|
pub struct TemporalPolicy {
  priv freshness_ns : Int64?
  priv timeout_ns : Int64?
  priv validity : ValidityPolicy
  priv timeout_action : TimeoutPolicy
  priv clock_requirement : ClockRequirement
} derive(Eq, Debug)

///|
pub fn TemporalPolicy::new(
  freshness_ns? : Int64,
  timeout_ns? : Int64,
  validity? : ValidityPolicy = AlwaysValid,
  timeout_action? : TimeoutPolicy = NoTimeoutAction,
  clock_requirement? : ClockRequirement = LogicalClock,
) -> TemporalPolicy raise ContractError {
  match freshness_ns {
    Some(value) if value <= 0L =>
      raise InvalidTemporalPolicy("freshness must be positive")
    _ => ()
  }
  match timeout_ns {
    Some(value) if value <= 0L =>
      raise InvalidTemporalPolicy("timeout must be positive")
    _ => ()
  }
  match validity {
    ValidFor(value) if value <= 0L =>
      raise InvalidTemporalPolicy("validity duration must be positive")
    _ => ()
  }
  match timeout_action {
    TransitionTo(value) if !valid_identity(value) =>
      raise InvalidTemporalPolicy("timeout transition identity is invalid")
    _ => ()
  }
  if timeout_ns is None && timeout_action != NoTimeoutAction {
    raise InvalidTemporalPolicy(
      "timeout action requires an explicit timeout duration",
    )
  }
  { freshness_ns, timeout_ns, validity, timeout_action, clock_requirement }
}

///|
pub fn TemporalPolicy::unbounded() -> TemporalPolicy {
  try! TemporalPolicy::new()
}

///|
pub fn TemporalPolicy::freshness_ns(self : TemporalPolicy) -> Int64? {
  self.freshness_ns
}

///|
pub fn TemporalPolicy::timeout_ns(self : TemporalPolicy) -> Int64? {
  self.timeout_ns
}

///|
pub fn TemporalPolicy::validity(self : TemporalPolicy) -> ValidityPolicy {
  self.validity
}

///|
pub fn TemporalPolicy::timeout_action(self : TemporalPolicy) -> TimeoutPolicy {
  self.timeout_action
}

///|
pub fn TemporalPolicy::clock_requirement(
  self : TemporalPolicy,
) -> ClockRequirement {
  self.clock_requirement
}

///|
pub struct ObjectContract {
  priv id : ContractId
  priv kind : ObjectKind
  priv schema : ValueSchema
  priv constraints : Array[ValueConstraint]
  priv authority : AuthorityPolicy
  priv temporal : TemporalPolicy
} derive(Eq, Debug)

///|
pub fn ObjectContract::new(
  id~ : ContractId,
  kind~ : ObjectKind,
  schema~ : ValueSchema,
  constraints? : Array[ValueConstraint] = [],
  authority? : AuthorityPolicy = AnyProducer,
  temporal? : TemporalPolicy = TemporalPolicy::unbounded(),
) -> ObjectContract raise ContractError {
  let copied : Array[ValueConstraint] = []
  for constraint in constraints {
    validate_constraint_for_schema(constraint, schema)
    copied.push(copy_constraint(constraint))
  }
  if kind == Command && authority == ReadOnly {
    raise InvalidContract("command contract cannot be read-only")
  }
  match authority {
    ProducerRole(role) if !valid_identity(role) =>
      raise InvalidContract("producer authority identity is invalid")
    _ => ()
  }
  { id, kind, schema, constraints: copied, authority, temporal }
}

///|
pub fn ObjectContract::id(self : ObjectContract) -> ContractId {
  self.id
}

///|
pub fn ObjectContract::kind(self : ObjectContract) -> ObjectKind {
  self.kind
}

///|
pub fn ObjectContract::schema(self : ObjectContract) -> ValueSchema {
  self.schema
}

///|
pub fn ObjectContract::constraints(
  self : ObjectContract,
) -> Array[ValueConstraint] {
  self.constraints.map(copy_constraint)
}

///|
pub fn ObjectContract::authority(self : ObjectContract) -> AuthorityPolicy {
  self.authority
}

///|
pub fn ObjectContract::temporal(self : ObjectContract) -> TemporalPolicy {
  self.temporal
}

///|
pub fn ObjectContract::accepts_value(
  self : ObjectContract,
  value : ContractValue,
) -> Bool {
  if !value.schema_matches(self.schema) {
    return false
  }
  self.constraints.all(constraint => constraint.accepts(value))
}

///|
fn copy_contract(contract : ObjectContract) -> ObjectContract {
  {
    id: contract.id,
    kind: contract.kind,
    schema: contract.schema,
    constraints: contract.constraints.map(copy_constraint),
    authority: contract.authority,
    temporal: contract.temporal,
  }
}

///|
pub struct ContractSet {
  priv contracts : Array[ObjectContract]
} derive(Debug)

///|
pub fn ContractSet::new(
  contracts : Array[ObjectContract],
) -> ContractSet raise ContractError {
  if contracts.is_empty() {
    raise InvalidContract("contract set must not be empty")
  }
  let copied : Array[ObjectContract] = []
  for contract in contracts {
    let value = contract.id().value()
    if copied.any(existing => existing.id().value() == value) {
      raise DuplicateContract(value)
    }
    copied.push(copy_contract(contract))
  }
  copied.sort_by((left, right) => {
    compare_text(left.id().value(), right.id().value())
  })
  { contracts: copied }
}

///|
pub fn ContractSet::contracts(self : ContractSet) -> Array[ObjectContract] {
  self.contracts.map(copy_contract)
}

///|
pub fn ContractSet::resolve(
  self : ContractSet,
  id : ContractId,
) -> ObjectContract? {
  for contract in self.contracts {
    if contract.id() == id {
      return Some(copy_contract(contract))
    }
  }
  None
}

///|
pub fn ContractSet::contains(self : ContractSet, id : ContractId) -> Bool {
  self.resolve(id) is Some(_)
}

///|
pub fn ContractSet::contract_count(self : ContractSet) -> Int {
  self.contracts.length()
}

///|
pub fn axis_authority_contracts() -> ContractSet {
  let controller = try! AuthorityPolicy::producer_role("controller")
  try! ContractSet::new([
    try! ObjectContract::new(
      id=try! ContractId::new("axis.actual_position"),
      kind=Signal,
      schema=I32Value,
      authority=ReadOnly,
      temporal=try! TemporalPolicy::new(
        freshness_ns=2_000_000L,
        timeout_ns=2_000_000L,
        timeout_action=HoldLast,
      ),
    ),
    try! ObjectContract::new(
      id=try! ContractId::new("axis.target_position"),
      kind=Command,
      schema=I32Value,
      authority=controller,
      temporal=try! TemporalPolicy::new(
        freshness_ns=1_000_000L,
        timeout_ns=1_000_000L,
        validity=try! ValidityPolicy::valid_for(1_000_000L),
        timeout_action=HoldLast,
      ),
    ),
    try! ObjectContract::new(
      id=try! ContractId::new("axis.statusword"),
      kind=Signal,
      schema=U16Value,
      authority=ReadOnly,
      temporal=try! TemporalPolicy::new(
        freshness_ns=2_000_000L,
        timeout_ns=2_000_000L,
        timeout_action=HoldLast,
      ),
    ),
    try! ObjectContract::new(
      id=try! ContractId::new("axis.lifecycle"),
      kind=Lifecycle,
      schema=StateValue,
      constraints=[
        try! ValueConstraint::allowed_states(["disabled", "enabled", "fault"]),
      ],
      authority=controller,
      temporal=try! TemporalPolicy::new(
        timeout_ns=5_000_000L,
        timeout_action=try! TimeoutPolicy::transition_to("fault"),
      ),
    ),
  ])
}

///|
fn validate_constraint_for_schema(
  constraint : ValueConstraint,
  schema : ValueSchema,
) -> Unit raise ContractError {
  match (constraint, schema) {
    (IntegerRange(minimum, maximum), I8Value | I32Value | U16Value) =>
      if minimum > maximum {
        raise InvalidConstraint("integer range minimum exceeds maximum")
      }
    (TextLength(maximum), TextValue) =>
      if maximum <= 0 {
        raise InvalidConstraint("text length must be positive")
      }
    (AllowedStates(values), StateValue) => {
      if values.is_empty() {
        raise InvalidConstraint("allowed state set must not be empty")
      }
      let seen : Array[String] = []
      for value in values {
        if !valid_identity(value) || seen.contains(value) {
          raise InvalidConstraint("allowed state set is invalid")
        }
        seen.push(value)
      }
    }
    _ => raise InvalidConstraint("constraint does not match value schema")
  }
}

///|
fn valid_identity(value : String) -> Bool {
  if value.is_empty() || value.length() > 256 {
    return false
  }
  for char in value {
    if !((char >= 'a' && char <= 'z') ||
      (char >= 'A' && char <= 'Z') ||
      (char >= '0' && char <= '9') ||
      char == '.' ||
      char == '-' ||
      char == '_' ||
      char == ':') {
      return false
    }
  }
  true
}

///|
fn compare_text(left : String, right : String) -> Int {
  if left < right {
    1
  } else if left > right {
    -1
  } else {
    0
  }
}
