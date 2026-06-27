///|
/// Object Contract package for Isochronon W-1.

///|
pub fn package_id() -> String {
  "isocontract"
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
    Signal => "Signal"
    Command => "Command"
    Query => "Query"
    Event => "Event"
    Lifecycle => "Lifecycle"
  }
}

///|
pub(all) enum Schema {
  Bool
  I8
  I32
  U16
  State
  Text
} derive(Eq, Debug)

///|
pub fn Schema::label(self : Schema) -> String {
  match self {
    Bool => "bool"
    I8 => "i8"
    I32 => "i32"
    U16 => "u16"
    State => "state"
    Text => "text"
  }
}

///|
pub(all) enum Authority {
  Any
  ReadOnly
  Role(String)
} derive(Eq, Debug)

///|
pub fn Authority::label(self : Authority) -> String {
  match self {
    Any => "any"
    ReadOnly => "read_only"
    Role(name) => name
  }
}

///|
pub fn Authority::allows(self : Authority, node_id : String) -> Bool {
  match self {
    Any => true
    ReadOnly => false
    Role(name) => node_id == name
  }
}

///|
pub(all) struct TimingContract {
  period_ns : Int64?
  max_age_ns : Int64?
  deadline_ns : Int64?
  valid_for_ns : Int64?
} derive(Eq, Debug)

///|
pub fn TimingContract::make(
  period_ns? : Int64,
  max_age_ns? : Int64,
  deadline_ns? : Int64,
  valid_for_ns? : Int64,
) -> TimingContract {
  { period_ns, max_age_ns, deadline_ns, valid_for_ns }
}

///|
pub fn TimingContract::empty() -> TimingContract {
  TimingContract::make()
}

///|
pub(all) struct SafetyContract {
  authority : Authority
  min_payload_digest : Int?
  max_payload_digest : Int?
  timeout_action : String
} derive(Eq, Debug)

///|
pub fn SafetyContract::make(
  authority? : Authority = Any,
  min_payload_digest? : Int,
  max_payload_digest? : Int,
  timeout_action? : String = "hold_last",
) -> SafetyContract {
  { authority, min_payload_digest, max_payload_digest, timeout_action }
}

///|
pub(all) enum BindingKind {
  TraceLabel
  EtherCatPdo
  CoeSdo
  CanopenPdo
  ZenohKey
} derive(Eq, Debug)

///|
pub fn BindingKind::label(self : BindingKind) -> String {
  match self {
    TraceLabel => "trace_label"
    EtherCatPdo => "ethercat_pdo"
    CoeSdo => "coe_sdo"
    CanopenPdo => "canopen_pdo"
    ZenohKey => "zenoh_key"
  }
}

///|
pub(all) struct ObjectBinding {
  object_id : String
  binding_id : String
  medium_id : String
  label : String
  direction : @trace.TraceDirection?
  kind : BindingKind
  authority : Authority
} derive(Eq, Debug)

///|
pub fn ObjectBinding::make(
  object_id~ : String,
  binding_id~ : String,
  medium_id? : String = "",
  label~ : String,
  direction? : @trace.TraceDirection,
  kind? : BindingKind = TraceLabel,
  authority? : Authority = Any,
) -> ObjectBinding {
  { object_id, binding_id, medium_id, label, direction, kind, authority }
}

///|
pub fn ObjectBinding::matches(
  self : ObjectBinding,
  event : @trace.TraceEvent,
) -> Bool {
  let medium_ok = self.medium_id == "" || self.medium_id == event.medium_id
  let direction_ok = match self.direction {
    Some(direction) => direction == event.direction
    None => true
  }
  self.label == event.label && medium_ok && direction_ok
}

///|
pub(all) struct ObjectContract {
  id : String
  kind : ObjectKind
  schema : Schema
  timing : TimingContract
  safety : SafetyContract
  bindings : Array[ObjectBinding]
} derive(Eq, Debug)

///|
pub fn ObjectContract::make(
  id~ : String,
  kind~ : ObjectKind,
  schema~ : Schema,
  timing~ : TimingContract,
  safety~ : SafetyContract,
) -> ObjectContract {
  { id, kind, schema, timing, safety, bindings: [] }
}

///|
pub fn ObjectContract::with_binding(
  self : ObjectContract,
  binding : ObjectBinding,
) -> ObjectContract {
  let bindings : Array[ObjectBinding] = []
  for item in self.bindings {
    bindings.push(item)
  }
  bindings.push(binding)
  {
    id: self.id,
    kind: self.kind,
    schema: self.schema,
    timing: self.timing,
    safety: self.safety,
    bindings,
  }
}

///|
pub(all) struct ContractRegistry {
  objects : Array[ObjectContract]
} derive(Debug)

///|
pub fn ContractRegistry::new() -> ContractRegistry {
  { objects: [] }
}

///|
pub fn ContractRegistry::with_object(
  self : ContractRegistry,
  contract : ObjectContract,
) -> ContractRegistry {
  let objects : Array[ObjectContract] = []
  for item in self.objects {
    objects.push(item)
  }
  objects.push(contract)
  { objects, }
}

///|
pub fn ContractRegistry::register(
  self : ContractRegistry,
  contract : ObjectContract,
) -> Unit {
  self.objects.push(contract)
}

///|
pub fn ContractRegistry::contains_object(
  self : ContractRegistry,
  object_id : String,
) -> Bool {
  let mut found = false
  for object in self.objects {
    if object.id == object_id {
      found = true
    }
  }
  found
}

///|
pub(all) struct ContractLintIssue {
  object_id : String?
  binding_id : String?
  message : String
} derive(Eq, Debug)

///|
pub(all) struct ContractLintReport {
  issues : Array[ContractLintIssue]
} derive(Eq, Debug)

///|
pub fn ContractLintReport::passes(self : ContractLintReport) -> Bool {
  self.issues.length() == 0
}

///|
pub fn ContractRegistry::lint(self : ContractRegistry) -> ContractLintReport {
  let issues : Array[ContractLintIssue] = []
  for i in 0..<self.objects.length() {
    for j in (i + 1)..<self.objects.length() {
      if self.objects[i].id == self.objects[j].id {
        issues.push({
          object_id: Some(self.objects[i].id),
          binding_id: None,
          message: "duplicate object id",
        })
      }
    }
  }
  for object in self.objects {
    lint_timing(issues, object)
    lint_safety(issues, object)
    for binding in object.bindings {
      if !self.contains_object(binding.object_id) {
        issues.push({
          object_id: Some(binding.object_id),
          binding_id: Some(binding.binding_id),
          message: "binding references unknown object",
        })
      }
      if binding.label == "" {
        issues.push({
          object_id: Some(object.id),
          binding_id: Some(binding.binding_id),
          message: "binding label is empty",
        })
      }
    }
  }
  { issues, }
}

///|
fn lint_timing(
  issues : Array[ContractLintIssue],
  object : ObjectContract,
) -> Unit {
  push_negative_timing(issues, object.id, "period_ns", object.timing.period_ns)
  push_negative_timing(
    issues,
    object.id,
    "max_age_ns",
    object.timing.max_age_ns,
  )
  push_negative_timing(
    issues,
    object.id,
    "deadline_ns",
    object.timing.deadline_ns,
  )
  push_negative_timing(
    issues,
    object.id,
    "valid_for_ns",
    object.timing.valid_for_ns,
  )
}

///|
fn push_negative_timing(
  issues : Array[ContractLintIssue],
  object_id : String,
  field : String,
  value : Int64?,
) -> Unit {
  match value {
    Some(v) if v < 0L =>
      issues.push({
        object_id: Some(object_id),
        binding_id: None,
        message: field + " must be >= 0",
      })
    _ => ()
  }
}

///|
fn lint_safety(
  issues : Array[ContractLintIssue],
  object : ObjectContract,
) -> Unit {
  if object.kind is Command && object.safety.authority is ReadOnly {
    issues.push({
      object_id: Some(object.id),
      binding_id: None,
      message: "command object cannot be read_only",
    })
  }
  match (object.safety.min_payload_digest, object.safety.max_payload_digest) {
    (Some(min_value), Some(max_value)) if min_value > max_value =>
      issues.push({
        object_id: Some(object.id),
        binding_id: None,
        message: "min_payload_digest exceeds max_payload_digest",
      })
    _ => ()
  }
}

///|
pub(all) struct ObjectViolation {
  object_id : String
  event_id : Int?
  reason : String
} derive(Eq, Debug)

///|
pub(all) struct ObjectMonitorReport {
  checked_events : Int
  violations : Array[ObjectViolation]
} derive(Eq, Debug)

///|
pub fn ObjectMonitorReport::passes(self : ObjectMonitorReport) -> Bool {
  self.violations.length() == 0
}

///|
pub(all) struct ObjectMonitor {
  registry : ContractRegistry
} derive(Debug)

///|
pub fn ObjectMonitor::new(registry~ : ContractRegistry) -> ObjectMonitor {
  { registry, }
}

///|
pub fn ObjectMonitor::check_trace(
  self : ObjectMonitor,
  log : @trace.TraceLog,
) -> ObjectMonitorReport {
  let violations : Array[ObjectViolation] = []
  let mut checked_events = 0
  let mut terminal_fault_seen = false
  for event in log.events {
    if event.direction == @trace.Fault {
      terminal_fault_seen = true
    }
    for object in self.registry.objects {
      for binding in object.bindings {
        if binding.matches(event) {
          checked_events += 1
          check_authority(violations, object, binding, event)
          check_timing(violations, object, event)
          check_payload_digest_range(violations, object, event)
          if object.kind is Command && terminal_fault_seen {
            violations.push({
              object_id: object.id,
              event_id: Some(event.event_id),
              reason: "command observed after terminal fault",
            })
          }
        }
      }
    }
  }
  { checked_events, violations }
}

///|
fn check_authority(
  violations : Array[ObjectViolation],
  object : ObjectContract,
  binding : ObjectBinding,
  event : @trace.TraceEvent,
) -> Unit {
  if object.kind is Command {
    let authority = match binding.authority {
      Any => object.safety.authority
      other => other
    }
    if !authority.allows(event.node_id) {
      violations.push({
        object_id: object.id,
        event_id: Some(event.event_id),
        reason: "authority denied for node " + event.node_id,
      })
    }
  }
}

///|
fn check_timing(
  violations : Array[ObjectViolation],
  object : ObjectContract,
  event : @trace.TraceEvent,
) -> Unit {
  let age_ns = event_age_ns(event)
  match object.timing.max_age_ns {
    Some(limit) if age_ns > limit =>
      violations.push({
        object_id: object.id,
        event_id: Some(event.event_id),
        reason: "max_age_ns exceeded",
      })
    _ => ()
  }
  match object.timing.valid_for_ns {
    Some(limit) if age_ns > limit =>
      violations.push({
        object_id: object.id,
        event_id: Some(event.event_id),
        reason: "valid_for_ns exceeded",
      })
    _ => ()
  }
  match object.timing.deadline_ns {
    Some(deadline) if event.raw_ns > deadline =>
      violations.push({
        object_id: object.id,
        event_id: Some(event.event_id),
        reason: "deadline_ns exceeded",
      })
    _ => ()
  }
}

///|
fn check_payload_digest_range(
  violations : Array[ObjectViolation],
  object : ObjectContract,
  event : @trace.TraceEvent,
) -> Unit {
  match event.payload_digest {
    Some(digest) => {
      match object.safety.min_payload_digest {
        Some(min_value) if digest < min_value =>
          violations.push({
            object_id: object.id,
            event_id: Some(event.event_id),
            reason: "payload digest below range",
          })
        _ => ()
      }
      match object.safety.max_payload_digest {
        Some(max_value) if digest > max_value =>
          violations.push({
            object_id: object.id,
            event_id: Some(event.event_id),
            reason: "payload digest above range",
          })
        _ => ()
      }
    }
    None => ()
  }
}

///|
fn event_age_ns(event : @trace.TraceEvent) -> Int64 {
  let age = event.raw_ns - event.vtime.ns()
  if age < 0L {
    0L
  } else {
    age
  }
}

///|
pub fn axis_authority_contracts() -> ContractRegistry {
  let controller = Role("controller")
  let actual_position = ObjectContract::make(
    id="axis.actual_position",
    kind=Signal,
    schema=I32,
    timing=TimingContract::make(period_ns=1_000_000L, max_age_ns=2_000_000L),
    safety=SafetyContract::make(authority=ReadOnly),
  ).with_binding(
    ObjectBinding::make(
      object_id="axis.actual_position",
      binding_id="trace.axis.actual_position",
      medium_id="trace",
      label="axis.actual_position.signal",
      direction=@trace.Rx,
    ),
  )
  let target_position = ObjectContract::make(
    id="axis.target_position",
    kind=Command,
    schema=I32,
    timing=TimingContract::make(max_age_ns=1_000_000L, valid_for_ns=1_000_000L),
    safety=SafetyContract::make(
      authority=controller,
      min_payload_digest=0,
      max_payload_digest=1_000_000,
      timeout_action="hold_last",
    ),
  ).with_binding(
    ObjectBinding::make(
      object_id="axis.target_position",
      binding_id="trace.axis.target_position",
      medium_id="trace",
      label="axis.target_position.command",
      direction=@trace.Tx,
      authority=controller,
    ),
  )
  let statusword = ObjectContract::make(
    id="axis.statusword",
    kind=Signal,
    schema=U16,
    timing=TimingContract::make(period_ns=1_000_000L, max_age_ns=2_000_000L),
    safety=SafetyContract::make(authority=ReadOnly),
  ).with_binding(
    ObjectBinding::make(
      object_id="axis.statusword",
      binding_id="trace.axis.statusword",
      medium_id="trace",
      label="axis.statusword.ack",
      direction=@trace.Rx,
    ),
  )
  let lifecycle = ObjectContract::make(
      id="axis.lifecycle",
      kind=Lifecycle,
      schema=State,
      timing=TimingContract::make(max_age_ns=5_000_000L),
      safety=SafetyContract::make(authority=controller),
    )
    .with_binding(
      ObjectBinding::make(
        object_id="axis.lifecycle",
        binding_id="trace.axis.lifecycle.enable",
        medium_id="trace",
        label="axis.lifecycle.enable",
        direction=@trace.Tx,
        authority=controller,
      ),
    )
    .with_binding(
      ObjectBinding::make(
        object_id="axis.lifecycle",
        binding_id="trace.axis.lifecycle.fault",
        medium_id="trace",
        label="axis.lifecycle.fault",
        direction=@trace.Fault,
      ),
    )
  ContractRegistry::new()
  .with_object(actual_position)
  .with_object(target_position)
  .with_object(statusword)
  .with_object(lifecycle)
}
