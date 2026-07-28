///|
/// Portable companion contracts for Concord choreographies.

///|
pub fn package_id() -> String {
  "concord/choreo_contract"
}

///|
/// Binds a moonchor-style location name to one Concord protocol role.
pub(all) struct LocationRoleBinding {
  location_name : String
  role : @protocol_ast.Role
} derive(Eq, Debug)

///|
pub fn LocationRoleBinding::make(
  location_name~ : String,
  role~ : @protocol_ast.Role,
) -> LocationRoleBinding {
  { location_name, role }
}

///|
/// Describes one labeled `ChoreoContext::comm` companion operation.
pub(all) struct ChoreographyStep {
  from_location : String
  to_location : String
  label : String
  object_id : String
  payload_schema : @isocontract.Schema
} derive(Eq, Debug)

///|
pub fn ChoreographyStep::make(
  from_location~ : String,
  to_location~ : String,
  label~ : String,
  object_id~ : String,
  payload_schema~ : @isocontract.Schema,
) -> ChoreographyStep {
  { from_location, to_location, label, object_id, payload_schema }
}

///|
/// Explicit static companion for an independently implemented choreography.
///
/// It does not inspect or execute an opaque moonchor function. Instead, the
/// implementation and this contract share stable step metadata intentionally.
pub(all) struct ChoreographyContract {
  protocol_id : String
  location_bindings : Array[LocationRoleBinding]
  steps : Array[ChoreographyStep]
} derive(Eq, Debug)

///|
pub fn ChoreographyContract::new(protocol_id~ : String) -> ChoreographyContract {
  { protocol_id, location_bindings: [], steps: [] }
}

///|
pub fn ChoreographyContract::copy(
  self : ChoreographyContract,
) -> ChoreographyContract {
  {
    protocol_id: self.protocol_id,
    location_bindings: copy_location_bindings(self.location_bindings),
    steps: copy_choreography_steps(self.steps),
  }
}

///|
pub fn ChoreographyContract::bind_location(
  self : ChoreographyContract,
  location_name~ : String,
  role~ : @protocol_ast.Role,
) -> ChoreographyContract {
  let location_bindings = copy_location_bindings(self.location_bindings)
  location_bindings.push(LocationRoleBinding::make(location_name~, role~))
  {
    protocol_id: self.protocol_id,
    location_bindings,
    steps: copy_choreography_steps(self.steps),
  }
}

///|
pub fn ChoreographyContract::comm(
  self : ChoreographyContract,
  from_location~ : String,
  to_location~ : String,
  label~ : String,
  object_id~ : String,
  payload_schema~ : @isocontract.Schema,
) -> ChoreographyContract {
  let steps = copy_choreography_steps(self.steps)
  steps.push(
    ChoreographyStep::make(
      from_location~,
      to_location~,
      label~,
      object_id~,
      payload_schema~,
    ),
  )
  {
    protocol_id: self.protocol_id,
    location_bindings: copy_location_bindings(self.location_bindings),
    steps,
  }
}

///|
/// Stable categories emitted by choreography/Protocol AST alignment.
pub(all) enum ChoreographyAlignmentIssueKind {
  EmptyProtocolId
  ProtocolIdMismatch
  EmptyLocationName
  EmptyRoleName
  DuplicateLocationName
  DuplicateRoleBinding
  MissingRoleBinding
  ExtraRoleBinding
  EmptyStepLabel
  EmptyObjectId
  SelfCommunication
  ReorderedChoreographyStep
  MissingChoreographyStep
  ExtraChoreographyStep
  MissingLocationBinding
  AmbiguousLocationBinding
  FromRoleMismatch
  ToRoleMismatch
  LabelMismatch
  ObjectIdMismatch
  UnknownObjectContract
  AmbiguousObjectContract
  PayloadSchemaMismatch
} derive(Eq, Debug)

///|
pub fn ChoreographyAlignmentIssueKind::label(
  self : ChoreographyAlignmentIssueKind,
) -> String {
  match self {
    EmptyProtocolId => "empty-protocol-id"
    ProtocolIdMismatch => "protocol-id-mismatch"
    EmptyLocationName => "empty-location-name"
    EmptyRoleName => "empty-role-name"
    DuplicateLocationName => "duplicate-location-name"
    DuplicateRoleBinding => "duplicate-role-binding"
    MissingRoleBinding => "missing-role-binding"
    ExtraRoleBinding => "extra-role-binding"
    EmptyStepLabel => "empty-step-label"
    EmptyObjectId => "empty-object-id"
    SelfCommunication => "self-communication"
    ReorderedChoreographyStep => "reordered-choreography-step"
    MissingChoreographyStep => "missing-choreography-step"
    ExtraChoreographyStep => "extra-choreography-step"
    MissingLocationBinding => "missing-location-binding"
    AmbiguousLocationBinding => "ambiguous-location-binding"
    FromRoleMismatch => "from-role-mismatch"
    ToRoleMismatch => "to-role-mismatch"
    LabelMismatch => "label-mismatch"
    ObjectIdMismatch => "object-id-mismatch"
    UnknownObjectContract => "unknown-object-contract"
    AmbiguousObjectContract => "ambiguous-object-contract"
    PayloadSchemaMismatch => "payload-schema-mismatch"
  }
}

///|
pub(all) struct ChoreographyAlignmentIssue {
  kind : ChoreographyAlignmentIssueKind
  step_index : Int?
  location_name : String?
  expected : String
  observed : String
} derive(Eq, Debug)

///|
pub(all) struct ChoreographyAlignmentReport {
  protocol_id : String
  checked_steps : Int
  matched_steps : Int
  issues : Array[ChoreographyAlignmentIssue]
} derive(Eq, Debug)

///|
pub fn ChoreographyAlignmentReport::passes(
  self : ChoreographyAlignmentReport,
) -> Bool {
  self.issues.length() == 0
}

///|
/// Aligns a choreography companion with the explicit Protocol AST and Object
/// Contract registry in deterministic diagnostic order.
pub fn ChoreographyContract::align(
  self : ChoreographyContract,
  protocol : @protocol_ast.GlobalProtocol,
  registry : @isocontract.ContractRegistry,
) -> ChoreographyAlignmentReport {
  let issues : Array[ChoreographyAlignmentIssue] = []
  validate_protocol_id(issues, self.protocol_id, protocol.protocol_id)
  validate_location_bindings(issues, self.location_bindings)
  let protocol_roles = collect_protocol_roles(protocol)
  validate_protocol_role_coverage(
    issues,
    self.location_bindings,
    protocol_roles,
  )
  validate_step_location_coverage(issues, self.steps, self.location_bindings)
  let bindings_valid = location_bindings_are_valid(
    self.location_bindings,
    protocol_roles,
    self.steps,
  )
  let common_steps = if self.steps.length() < protocol.messages.length() {
    self.steps.length()
  } else {
    protocol.messages.length()
  }
  let report_reordering = can_report_reordering(
    self.steps,
    protocol.messages,
    self.location_bindings,
    bindings_valid,
  )
  let mut matched_steps = 0
  for index in 0..<common_steps {
    let issue_count = issues.length()
    match
      reordered_message_index(
        self.steps[index],
        index,
        protocol.messages,
        self.location_bindings,
        report_reordering,
      ) {
      Some(observed_index) => {
        push_issue(
          issues,
          ReorderedChoreographyStep,
          Some(index),
          None,
          "\{index}",
          "\{observed_index}",
        )
        if self.steps[index].object_id != "" {
          align_payload_schema(
            issues,
            index,
            self.steps[index].object_id,
            self.steps[index].payload_schema,
            registry,
          )
        }
      }
      None =>
        align_step(
          issues,
          index,
          self.steps[index],
          protocol.messages[index],
          self.location_bindings,
          registry,
          bindings_valid,
        )
    }
    if bindings_valid && issues.length() == issue_count {
      matched_steps += 1
    }
  }
  if self.steps.length() < protocol.messages.length() {
    for index in self.steps.length()..<protocol.messages.length() {
      push_issue(
        issues,
        MissingChoreographyStep,
        Some(index),
        None,
        protocol.messages[index].label,
        "",
      )
    }
  } else if self.steps.length() > protocol.messages.length() {
    for index in protocol.messages.length()..<self.steps.length() {
      push_issue(
        issues,
        ExtraChoreographyStep,
        Some(index),
        None,
        "",
        self.steps[index].label,
      )
    }
  }
  {
    protocol_id: self.protocol_id,
    checked_steps: common_steps,
    matched_steps,
    issues,
  }
}

///|
/// Static companion for the `AxisAuthority` protocol and its independently
/// implemented choreography.
pub fn axis_authority_choreography_contract() -> ChoreographyContract {
  ChoreographyContract::new(protocol_id="AxisAuthority")
  .bind_location(
    location_name="controller",
    role=@protocol_ast.role(name="controller"),
  )
  .bind_location(location_name="drive", role=@protocol_ast.role(name="drive"))
  .comm(
    from_location="controller",
    to_location="drive",
    label="axis.lifecycle.enable",
    object_id="axis.lifecycle",
    payload_schema=@isocontract.State,
  )
  .comm(
    from_location="drive",
    to_location="controller",
    label="axis.statusword.ack",
    object_id="axis.statusword",
    payload_schema=@isocontract.U16,
  )
  .comm(
    from_location="controller",
    to_location="drive",
    label="axis.target_position.command",
    object_id="axis.target_position",
    payload_schema=@isocontract.I32,
  )
  .comm(
    from_location="drive",
    to_location="controller",
    label="axis.actual_position.signal",
    object_id="axis.actual_position",
    payload_schema=@isocontract.I32,
  )
}

///|
fn validate_protocol_id(
  issues : Array[ChoreographyAlignmentIssue],
  observed : String,
  expected : String,
) -> Unit {
  if observed == "" {
    push_issue(issues, EmptyProtocolId, None, None, expected, observed)
  }
  if observed != expected {
    push_issue(issues, ProtocolIdMismatch, None, None, expected, observed)
  }
}

///|
fn validate_location_bindings(
  issues : Array[ChoreographyAlignmentIssue],
  bindings : Array[LocationRoleBinding],
) -> Unit {
  for index, binding in bindings {
    let role_name = binding.role.label()
    if binding.location_name == "" {
      push_issue(
        issues,
        EmptyLocationName,
        None,
        Some(binding.location_name),
        "non-empty location",
        binding.location_name,
      )
    }
    if role_name == "" {
      push_issue(
        issues,
        EmptyRoleName,
        None,
        Some(binding.location_name),
        "non-empty role",
        role_name,
      )
    }
    if location_seen_before(bindings, index, binding.location_name) {
      push_issue(
        issues,
        DuplicateLocationName,
        None,
        Some(binding.location_name),
        "unique location",
        binding.location_name,
      )
    }
    if role_seen_before(bindings, index, role_name) {
      push_issue(
        issues,
        DuplicateRoleBinding,
        None,
        Some(binding.location_name),
        "unique role binding",
        role_name,
      )
    }
  }
}

///|
fn validate_protocol_role_coverage(
  issues : Array[ChoreographyAlignmentIssue],
  bindings : Array[LocationRoleBinding],
  protocol_roles : Array[String],
) -> Unit {
  for role_name in protocol_roles {
    if role_binding_count(bindings, role_name) == 0 {
      push_issue(issues, MissingRoleBinding, None, None, role_name, "")
    }
  }
  for binding in bindings {
    let role_name = binding.role.label()
    if role_name != "" && !contains_string(protocol_roles, role_name) {
      push_issue(
        issues,
        ExtraRoleBinding,
        None,
        Some(binding.location_name),
        "protocol participant",
        role_name,
      )
    }
  }
}

///|
fn validate_step_location_coverage(
  issues : Array[ChoreographyAlignmentIssue],
  steps : Array[ChoreographyStep],
  bindings : Array[LocationRoleBinding],
) -> Unit {
  let seen : Array[String] = []
  for index, step in steps {
    validate_step_location_once(
      issues,
      seen,
      bindings,
      index,
      step.from_location,
    )
    validate_step_location_once(issues, seen, bindings, index, step.to_location)
  }
}

///|
fn validate_step_location_once(
  issues : Array[ChoreographyAlignmentIssue],
  seen : Array[String],
  bindings : Array[LocationRoleBinding],
  index : Int,
  location_name : String,
) -> Unit {
  if contains_string(seen, location_name) {
    return
  }
  seen.push(location_name)
  let count = location_binding_count(bindings, location_name)
  if count == 0 {
    push_issue(
      issues,
      MissingLocationBinding,
      Some(index),
      Some(location_name),
      "one location binding",
      "0",
    )
  } else if count > 1 {
    push_issue(
      issues,
      AmbiguousLocationBinding,
      Some(index),
      Some(location_name),
      "one location binding",
      "\{count}",
    )
  }
}

///|
fn location_bindings_are_valid(
  bindings : Array[LocationRoleBinding],
  protocol_roles : Array[String],
  steps : Array[ChoreographyStep],
) -> Bool {
  let mut valid = true
  for binding in bindings {
    let role_name = binding.role.label()
    if binding.location_name == "" ||
      role_name == "" ||
      location_binding_count(bindings, binding.location_name) != 1 ||
      role_binding_count(bindings, role_name) != 1 ||
      !contains_string(protocol_roles, role_name) {
      valid = false
    }
  }
  for role_name in protocol_roles {
    if role_binding_count(bindings, role_name) != 1 {
      valid = false
    }
  }
  for step in steps {
    if location_binding_count(bindings, step.from_location) != 1 ||
      location_binding_count(bindings, step.to_location) != 1 {
      valid = false
    }
  }
  valid
}

///|
fn align_step(
  issues : Array[ChoreographyAlignmentIssue],
  index : Int,
  step : ChoreographyStep,
  message : @protocol_ast.ProtocolMessage,
  bindings : Array[LocationRoleBinding],
  registry : @isocontract.ContractRegistry,
  align_endpoints : Bool,
) -> Unit {
  if step.label == "" {
    push_issue(issues, EmptyStepLabel, Some(index), None, message.label, "")
  }
  if step.object_id == "" {
    push_issue(issues, EmptyObjectId, Some(index), None, message.object_id, "")
  }
  if step.from_location == step.to_location {
    push_issue(
      issues,
      SelfCommunication,
      Some(index),
      Some(step.from_location),
      "distinct locations",
      step.from_location,
    )
  }
  if align_endpoints {
    align_endpoint(
      issues,
      index,
      step.from_location,
      message.from,
      bindings,
      true,
    )
    align_endpoint(issues, index, step.to_location, message.to, bindings, false)
  }
  if step.label != message.label {
    push_issue(
      issues,
      LabelMismatch,
      Some(index),
      None,
      message.label,
      step.label,
    )
  }
  if step.object_id != message.object_id {
    push_issue(
      issues,
      ObjectIdMismatch,
      Some(index),
      None,
      message.object_id,
      step.object_id,
    )
  }
  if step.object_id != "" {
    align_payload_schema(
      issues,
      index,
      step.object_id,
      step.payload_schema,
      registry,
    )
  }
}

///|
fn align_endpoint(
  issues : Array[ChoreographyAlignmentIssue],
  index : Int,
  location_name : String,
  expected_role : @protocol_ast.Role,
  bindings : Array[LocationRoleBinding],
  is_from : Bool,
) -> Unit {
  guard binding_role(bindings, location_name) is Some(observed_role) else {
    return
  }
  if observed_role != expected_role {
    push_issue(
      issues,
      if is_from {
        FromRoleMismatch
      } else {
        ToRoleMismatch
      },
      Some(index),
      Some(location_name),
      expected_role.label(),
      observed_role.label(),
    )
  }
}

///|
fn align_payload_schema(
  issues : Array[ChoreographyAlignmentIssue],
  index : Int,
  object_id : String,
  observed_schema : @isocontract.Schema,
  registry : @isocontract.ContractRegistry,
) -> Unit {
  let count = object_contract_count(registry, object_id)
  if count == 0 {
    push_issue(issues, UnknownObjectContract, Some(index), None, object_id, "")
  } else if count > 1 {
    push_issue(
      issues,
      AmbiguousObjectContract,
      Some(index),
      None,
      "one object contract",
      "\{count}",
    )
  } else {
    guard object_schema(registry, object_id) is Some(expected_schema) else {
      return
    }
    if observed_schema != expected_schema {
      push_issue(
        issues,
        PayloadSchemaMismatch,
        Some(index),
        None,
        expected_schema.label(),
        observed_schema.label(),
      )
    }
  }
}

///|
fn reordered_message_index(
  step : ChoreographyStep,
  current_index : Int,
  messages : Array[@protocol_ast.ProtocolMessage],
  bindings : Array[LocationRoleBinding],
  report_reordering : Bool,
) -> Int? {
  if !report_reordering ||
    step_matches_message_identity(step, messages[current_index], bindings) {
    return None
  }
  let mut found : Int? = None
  let mut ambiguous = false
  for index, message in messages {
    if index != current_index &&
      step_matches_message_identity(step, message, bindings) {
      if found is Some(_) {
        ambiguous = true
      } else {
        found = Some(index)
      }
    }
  }
  if ambiguous {
    None
  } else {
    found
  }
}

///|
fn can_report_reordering(
  steps : Array[ChoreographyStep],
  messages : Array[@protocol_ast.ProtocolMessage],
  bindings : Array[LocationRoleBinding],
  bindings_valid : Bool,
) -> Bool {
  if !bindings_valid || steps.length() != messages.length() {
    return false
  }
  let mut unique_bijection = true
  for step in steps {
    if matching_message_count(step, messages, bindings) != 1 {
      unique_bijection = false
    }
  }
  for message in messages {
    if matching_step_count(message, steps, bindings) != 1 {
      unique_bijection = false
    }
  }
  unique_bijection
}

///|
fn matching_message_count(
  step : ChoreographyStep,
  messages : Array[@protocol_ast.ProtocolMessage],
  bindings : Array[LocationRoleBinding],
) -> Int {
  let mut count = 0
  for message in messages {
    if step_matches_message_identity(step, message, bindings) {
      count += 1
    }
  }
  count
}

///|
fn matching_step_count(
  message : @protocol_ast.ProtocolMessage,
  steps : Array[ChoreographyStep],
  bindings : Array[LocationRoleBinding],
) -> Int {
  let mut count = 0
  for step in steps {
    if step_matches_message_identity(step, message, bindings) {
      count += 1
    }
  }
  count
}

///|
fn step_matches_message_identity(
  step : ChoreographyStep,
  message : @protocol_ast.ProtocolMessage,
  bindings : Array[LocationRoleBinding],
) -> Bool {
  guard binding_role(bindings, step.from_location) is Some(from_role) else {
    return false
  }
  guard binding_role(bindings, step.to_location) is Some(to_role) else {
    return false
  }
  from_role == message.from &&
  to_role == message.to &&
  step.label == message.label &&
  step.object_id == message.object_id
}

///|
fn collect_protocol_roles(
  protocol : @protocol_ast.GlobalProtocol,
) -> Array[String] {
  let roles : Array[String] = []
  for message in protocol.messages {
    let from = message.from.label()
    let to = message.to.label()
    if !contains_string(roles, from) {
      roles.push(from)
    }
    if !contains_string(roles, to) {
      roles.push(to)
    }
  }
  roles
}

///|
fn binding_role(
  bindings : Array[LocationRoleBinding],
  location_name : String,
) -> @protocol_ast.Role? {
  let mut found : @protocol_ast.Role? = None
  for binding in bindings {
    if binding.location_name == location_name {
      found = Some(binding.role)
    }
  }
  found
}

///|
fn location_binding_count(
  bindings : Array[LocationRoleBinding],
  location_name : String,
) -> Int {
  let mut count = 0
  for binding in bindings {
    if binding.location_name == location_name {
      count += 1
    }
  }
  count
}

///|
fn role_binding_count(
  bindings : Array[LocationRoleBinding],
  role_name : String,
) -> Int {
  let mut count = 0
  for binding in bindings {
    if binding.role.label() == role_name {
      count += 1
    }
  }
  count
}

///|
fn location_seen_before(
  bindings : Array[LocationRoleBinding],
  end : Int,
  location_name : String,
) -> Bool {
  let mut found = false
  for index in 0..<end {
    if bindings[index].location_name == location_name {
      found = true
    }
  }
  found
}

///|
fn role_seen_before(
  bindings : Array[LocationRoleBinding],
  end : Int,
  role_name : String,
) -> Bool {
  let mut found = false
  for index in 0..<end {
    if bindings[index].role.label() == role_name {
      found = true
    }
  }
  found
}

///|
fn object_contract_count(
  registry : @isocontract.ContractRegistry,
  object_id : String,
) -> Int {
  let mut count = 0
  for object in registry.objects {
    if object.id == object_id {
      count += 1
    }
  }
  count
}

///|
fn object_schema(
  registry : @isocontract.ContractRegistry,
  object_id : String,
) -> @isocontract.Schema? {
  let mut schema : @isocontract.Schema? = None
  for object in registry.objects {
    if object.id == object_id {
      schema = Some(object.schema)
    }
  }
  schema
}

///|
fn contains_string(values : Array[String], expected : String) -> Bool {
  let mut found = false
  for value in values {
    if value == expected {
      found = true
    }
  }
  found
}

///|
fn push_issue(
  issues : Array[ChoreographyAlignmentIssue],
  kind : ChoreographyAlignmentIssueKind,
  step_index : Int?,
  location_name : String?,
  expected : String,
  observed : String,
) -> Unit {
  issues.push({ kind, step_index, location_name, expected, observed })
}

///|
fn copy_location_bindings(
  values : Array[LocationRoleBinding],
) -> Array[LocationRoleBinding] {
  let out : Array[LocationRoleBinding] = []
  for value in values {
    out.push(value)
  }
  out
}

///|
fn copy_choreography_steps(
  values : Array[ChoreographyStep],
) -> Array[ChoreographyStep] {
  let out : Array[ChoreographyStep] = []
  for value in values {
    out.push(value)
  }
  out
}
