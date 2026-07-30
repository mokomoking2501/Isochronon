///|
/// Closed Global Protocol AST and derived local projection.

///|
pub fn package_id() -> String {
  "concord/protocol_ast"
}

///|
pub fn interface_version() -> Int {
  1
}

///|
pub(all) suberror ProtocolError {
  InvalidIdentity(String)
  InvalidNode(String)
  ProjectionRejected(String)
} derive(Eq, Debug)

///|
pub struct Role {
  priv value : String
} derive(Eq, Debug)

///|
pub fn role(name~ : String) -> Role raise ProtocolError {
  if !valid_identity(name) {
    raise InvalidIdentity(name)
  }
  { value: name }
}

///|
pub fn Role::label(self : Role) -> String {
  self.value
}

///|
pub struct Interaction {
  priv from : Role
  priv to : Role
  priv label : String
  priv contract_id : @isocontract.ContractId
} derive(Eq, Debug)

///|
pub fn Interaction::new(
  from~ : Role,
  to~ : Role,
  label~ : String,
  contract_id~ : @isocontract.ContractId,
) -> Interaction raise ProtocolError {
  if from == to {
    raise InvalidNode("self send is not allowed")
  }
  if !valid_identity(label) {
    raise InvalidIdentity(label)
  }
  { from, to, label, contract_id }
}

///|
pub fn Interaction::from(self : Interaction) -> Role {
  self.from
}

///|
pub fn Interaction::to(self : Interaction) -> Role {
  self.to
}

///|
pub fn Interaction::label(self : Interaction) -> String {
  self.label
}

///|
pub fn Interaction::contract_id(self : Interaction) -> @isocontract.ContractId {
  self.contract_id
}

///|
pub struct ProtocolBranch {
  priv label : String
  priv body : ProtocolNode
}

///|
pub fn ProtocolBranch::new(
  label~ : String,
  body~ : ProtocolNode,
) -> ProtocolBranch raise ProtocolError {
  if !valid_identity(label) {
    raise InvalidIdentity(label)
  }
  { label, body: copy_node(body) }
}

///|
pub fn ProtocolBranch::label(self : ProtocolBranch) -> String {
  self.label
}

///|
pub fn ProtocolBranch::body(self : ProtocolBranch) -> ProtocolNode {
  copy_node(self.body)
}

///|
pub(all) enum ProtocolNode {
  End
  Send(Interaction, ProtocolNode)
  Choice(Role, Array[ProtocolBranch])
  Rec(String, ProtocolNode)
  Continue(String)
  Timeout(Int64, ProtocolNode, ProtocolNode)
  Fault(String, ProtocolNode, ProtocolNode)
  Parallel(Array[ProtocolNode], ProtocolNode)
}

///|
pub fn ProtocolNode::end() -> ProtocolNode {
  End
}

///|
pub fn ProtocolNode::send(
  interaction : Interaction,
  next : ProtocolNode,
) -> ProtocolNode {
  Send(interaction, copy_node(next))
}

///|
pub fn ProtocolNode::choice(
  selector : Role,
  branches : Array[ProtocolBranch],
) -> ProtocolNode raise ProtocolError {
  if branches.length() < 2 {
    raise InvalidNode("choice requires at least two branches")
  }
  Choice(selector, branches.map(copy_branch))
}

///|
pub fn ProtocolNode::rec(
  name : String,
  body : ProtocolNode,
) -> ProtocolNode raise ProtocolError {
  if !valid_identity(name) {
    raise InvalidIdentity(name)
  }
  Rec(name, copy_node(body))
}

///|
pub fn ProtocolNode::continue_rec(
  name : String,
) -> ProtocolNode raise ProtocolError {
  if !valid_identity(name) {
    raise InvalidIdentity(name)
  }
  Continue(name)
}

///|
pub fn ProtocolNode::timeout(
  after_ns : Int64,
  body : ProtocolNode,
  fallback : ProtocolNode,
) -> ProtocolNode raise ProtocolError {
  if after_ns <= 0L {
    raise InvalidNode("timeout duration must be positive")
  }
  Timeout(after_ns, copy_node(body), copy_node(fallback))
}

///|
pub fn ProtocolNode::fault(
  fault_id : String,
  body : ProtocolNode,
  recovery : ProtocolNode,
) -> ProtocolNode raise ProtocolError {
  if !valid_identity(fault_id) {
    raise InvalidIdentity(fault_id)
  }
  Fault(fault_id, copy_node(body), copy_node(recovery))
}

///|
pub fn ProtocolNode::parallel(
  branches : Array[ProtocolNode],
  next : ProtocolNode,
) -> ProtocolNode raise ProtocolError {
  if branches.length() < 2 {
    raise InvalidNode("parallel requires at least two branches")
  }
  Parallel(branches.map(copy_node), copy_node(next))
}

///|
pub struct GlobalProtocol {
  priv protocol_id : String
  priv body : ProtocolNode
}

///|
pub fn GlobalProtocol::new(
  protocol_id~ : String,
  body~ : ProtocolNode,
) -> GlobalProtocol raise ProtocolError {
  if !valid_identity(protocol_id) {
    raise InvalidIdentity(protocol_id)
  }
  { protocol_id, body: copy_node(body) }
}

///|
pub fn GlobalProtocol::linear(
  protocol_id~ : String,
  interactions~ : Array[Interaction],
) -> GlobalProtocol raise ProtocolError {
  let mut body = End
  for index = interactions.length() - 1; index >= 0; index = index - 1 {
    body = Send(interactions[index], body)
  }
  GlobalProtocol::new(protocol_id~, body~)
}

///|
pub fn GlobalProtocol::protocol_id(self : GlobalProtocol) -> String {
  self.protocol_id
}

///|
pub fn GlobalProtocol::body(self : GlobalProtocol) -> ProtocolNode {
  copy_node(self.body)
}

///|
pub fn GlobalProtocol::roles(self : GlobalProtocol) -> Array[Role] {
  let roles : Array[Role] = []
  collect_roles(self.body, roles)
  roles.sort_by((left, right) => compare_text(left.label(), right.label()))
  roles
}

///|
pub fn GlobalProtocol::interactions(
  self : GlobalProtocol,
) -> Array[Interaction] {
  let values : Array[Interaction] = []
  collect_interactions(self.body, values)
  values
}

///|
pub(all) enum ProtocolIssueKind {
  UnknownContract
  SelfSend
  InvalidChoice
  DuplicateChoiceBranch
  MixedChoice
  UndefinedContinue
  UnguardedRecursion
  ShadowedRecursion
  InvalidTimeoutRecovery
  InvalidFaultRecovery
  InvalidParallel
  InterferingParallel
} derive(Eq, Debug)

///|
pub fn ProtocolIssueKind::label(self : ProtocolIssueKind) -> String {
  match self {
    UnknownContract => "unknown-contract"
    SelfSend => "self-send"
    InvalidChoice => "invalid-choice"
    DuplicateChoiceBranch => "duplicate-choice-branch"
    MixedChoice => "mixed-choice"
    UndefinedContinue => "undefined-continue"
    UnguardedRecursion => "unguarded-recursion"
    ShadowedRecursion => "shadowed-recursion"
    InvalidTimeoutRecovery => "invalid-timeout-recovery"
    InvalidFaultRecovery => "invalid-fault-recovery"
    InvalidParallel => "invalid-parallel"
    InterferingParallel => "interfering-parallel"
  }
}

///|
pub(all) struct ProtocolLintIssue {
  kind : ProtocolIssueKind
  path : String
  message : String
} derive(Eq, Debug)

///|
pub(all) struct ProtocolLintReport {
  protocol_id : String
  issues : Array[ProtocolLintIssue]
} derive(Eq, Debug)

///|
pub fn ProtocolLintReport::passes(self : ProtocolLintReport) -> Bool {
  self.issues.is_empty()
}

///|
pub fn GlobalProtocol::lint(
  self : GlobalProtocol,
  contracts : @isocontract.ContractSet,
) -> ProtocolLintReport {
  let issues : Array[ProtocolLintIssue] = []
  lint_node(self.body, contracts, issues, path="root", recursion_names=[], guarded_names=[])
  { protocol_id: self.protocol_id, issues }
}

///|
pub(all) enum LocalDirection {
  SendDirection
  ReceiveDirection
} derive(Eq, Debug)

///|
pub fn LocalDirection::label(self : LocalDirection) -> String {
  match self {
    SendDirection => "send"
    ReceiveDirection => "receive"
  }
}

///|
pub struct LocalInteraction {
  priv direction : LocalDirection
  priv peer : Role
  priv label : String
  priv contract_id : @isocontract.ContractId
} derive(Eq, Debug)

///|
pub fn LocalInteraction::direction(self : LocalInteraction) -> LocalDirection {
  self.direction
}

///|
pub fn LocalInteraction::peer(self : LocalInteraction) -> Role {
  self.peer
}

///|
pub fn LocalInteraction::label(self : LocalInteraction) -> String {
  self.label
}

///|
pub fn LocalInteraction::contract_id(
  self : LocalInteraction,
) -> @isocontract.ContractId {
  self.contract_id
}

///|
pub struct LocalBranch {
  priv label : String
  priv body : LocalNode
}

///|
pub fn LocalBranch::label(self : LocalBranch) -> String {
  self.label
}

///|
pub fn LocalBranch::body(self : LocalBranch) -> LocalNode {
  copy_local_node(self.body)
}

///|
pub(all) enum LocalNode {
  LocalEnd
  LocalAction(LocalInteraction, LocalNode)
  LocalChoice(Role, Array[LocalBranch])
  LocalRec(String, LocalNode)
  LocalContinue(String)
  LocalTimeout(Int64, LocalNode, LocalNode)
  LocalFault(String, LocalNode, LocalNode)
  LocalParallel(Array[LocalNode], LocalNode)
}

///|
pub struct LocalProtocol {
  priv protocol_id : String
  priv role : Role
  priv body : LocalNode
}

///|
pub fn LocalProtocol::protocol_id(self : LocalProtocol) -> String {
  self.protocol_id
}

///|
pub fn LocalProtocol::role(self : LocalProtocol) -> Role {
  self.role
}

///|
pub fn LocalProtocol::body(self : LocalProtocol) -> LocalNode {
  copy_local_node(self.body)
}

///|
pub fn GlobalProtocol::project(
  self : GlobalProtocol,
  role : Role,
) -> LocalProtocol raise ProtocolError {
  if !self.roles().contains(role) {
    raise ProjectionRejected(
      "role is not a protocol participant: " + role.label(),
    )
  }
  { protocol_id: self.protocol_id, role, body: project_node(self.body, role) }
}

///|
pub fn axis_authority_protocol() -> GlobalProtocol {
  let controller = try! role(name="controller")
  let drive = try! role(name="drive")
  try! GlobalProtocol::linear(protocol_id="AxisAuthority", interactions=[
    try! Interaction::new(
      from=controller,
      to=drive,
      label="axis.lifecycle.enable",
      contract_id=try! @isocontract.ContractId::new("axis.lifecycle"),
    ),
    try! Interaction::new(
      from=drive,
      to=controller,
      label="axis.statusword.ack",
      contract_id=try! @isocontract.ContractId::new("axis.statusword"),
    ),
    try! Interaction::new(
      from=controller,
      to=drive,
      label="axis.target_position.command",
      contract_id=try! @isocontract.ContractId::new("axis.target_position"),
    ),
    try! Interaction::new(
      from=drive,
      to=controller,
      label="axis.actual_position.signal",
      contract_id=try! @isocontract.ContractId::new("axis.actual_position"),
    ),
  ])
}

///|
fn lint_node(
  node : ProtocolNode,
  contracts : @isocontract.ContractSet,
  issues : Array[ProtocolLintIssue],
  path~ : String,
  recursion_names~ : Array[String],
  guarded_names~ : Array[String],
) -> Unit {
  match node {
    End => ()
    Send(interaction, next) => {
      if interaction.from() == interaction.to() {
        push_issue(issues, SelfSend, path, "self send is not allowed")
      }
      if !contracts.contains(interaction.contract_id()) {
        push_issue(
          issues,
          UnknownContract,
          path,
          "interaction references unknown contract " +
          interaction.contract_id().value(),
        )
      }
      let guarded = guarded_names.copy()
      for name in recursion_names {
        if !guarded.contains(name) {
          guarded.push(name)
        }
      }
      lint_node(
        next,
        contracts,
        issues,
        path=path + ".next",
        recursion_names~,
        guarded_names=guarded,
      )
    }
    Choice(selector, branches) => {
      if branches.length() < 2 {
        push_issue(
          issues,
          InvalidChoice,
          path,
          "choice requires at least two branches",
        )
      }
      let labels : Array[String] = []
      let mut first_peer : Role? = None
      for index, branch in branches {
        if labels.contains(branch.label()) {
          push_issue(
            issues,
            DuplicateChoiceBranch,
            path + ".branch[" + index.to_string() + "]",
            "choice branch label must be unique",
          )
        }
        labels.push(branch.label())
        match first_send(branch.body()) {
          Some(interaction) => {
            if interaction.from() != selector ||
              interaction.label() != branch.label() {
              push_issue(
                issues,
                MixedChoice,
                path + ".branch[" + index.to_string() + "]",
                "choice selector must announce each branch with its branch label",
              )
            }
            match first_peer {
              None => first_peer = Some(interaction.to())
              Some(peer) if peer != interaction.to() =>
                push_issue(
                  issues,
                  MixedChoice,
                  path + ".branch[" + index.to_string() + "]",
                  "choice branches announce to different first recipients",
                )
              _ => ()
            }
          }
          None =>
            push_issue(
              issues,
              MixedChoice,
              path + ".branch[" + index.to_string() + "]",
              "choice branch must begin with selector announcement",
            )
        }
        lint_node(
          branch.body(),
          contracts,
          issues,
          path=path + ".branch[" + index.to_string() + "]",
          recursion_names~,
          guarded_names~,
        )
      }
      let participants : Array[Role] = []
      for branch in branches {
        collect_roles(branch.body(), participants)
      }
      for participant in participants {
        if participant == selector {
          continue
        }
        for index, branch in branches {
          let first_actions = first_interactions_for_role(
            branch.body(),
            participant,
          )
          if first_actions.is_empty() ||
            first_actions.any(interaction => {
              interaction.from() != selector ||
              interaction.to() != participant ||
              interaction.label() != branch.label()
            }) {
            push_issue(
              issues,
              MixedChoice,
              path + ".branch[" + index.to_string() + "]",
              "choice participant " +
              participant.label() +
              " cannot distinguish branch " +
              branch.label(),
            )
          }
        }
      }
    }
    Rec(name, body) => {
      if recursion_names.contains(name) {
        push_issue(
          issues,
          ShadowedRecursion,
          path,
          "recursion name is already active: " + name,
        )
      }
      let names = recursion_names.copy()
      names.push(name)
      lint_node(
        body,
        contracts,
        issues,
        path=path + ".rec(" + name + ")",
        recursion_names=names,
        guarded_names~,
      )
    }
    Continue(name) =>
      if !recursion_names.contains(name) {
        push_issue(
          issues,
          UndefinedContinue,
          path,
          "continue target is not active: " + name,
        )
      } else if !guarded_names.contains(name) {
        push_issue(
          issues,
          UnguardedRecursion,
          path,
          "continue must be guarded by an interaction: " + name,
        )
      }
    Timeout(after_ns, body, fallback) => {
      if after_ns <= 0L || body is End || fallback is End {
        push_issue(
          issues,
          InvalidTimeoutRecovery,
          path,
          "timeout needs positive duration and non-empty body/fallback",
        )
      }
      lint_node(
        body,
        contracts,
        issues,
        path=path + ".body",
        recursion_names~,
        guarded_names~,
      )
      lint_node(
        fallback,
        contracts,
        issues,
        path=path + ".fallback",
        recursion_names~,
        guarded_names~,
      )
    }
    Fault(fault_id, body, recovery) => {
      if !valid_identity(fault_id) || body is End || recovery is End {
        push_issue(
          issues,
          InvalidFaultRecovery,
          path,
          "fault needs identity and non-empty body/recovery",
        )
      }
      lint_node(
        body,
        contracts,
        issues,
        path=path + ".body",
        recursion_names~,
        guarded_names~,
      )
      lint_node(
        recovery,
        contracts,
        issues,
        path=path + ".recovery",
        recursion_names~,
        guarded_names~,
      )
    }
    Parallel(branches, next) => {
      if branches.length() < 2 {
        push_issue(
          issues,
          InvalidParallel,
          path,
          "parallel requires at least two branches",
        )
      }
      let role_sets = branches.map(branch => {
        let roles : Array[Role] = []
        collect_roles(branch, roles)
        roles
      })
      for left in 0..<role_sets.length() {
        for right in (left + 1)..<role_sets.length() {
          if role_sets[left].any(value => role_sets[right].contains(value)) {
            push_issue(
              issues,
              InterferingParallel,
              path,
              "parallel branches share a role",
            )
          }
        }
      }
      for index, branch in branches {
        lint_node(
          branch,
          contracts,
          issues,
          path=path + ".parallel[" + index.to_string() + "]",
          recursion_names~,
          guarded_names~,
        )
      }
      lint_node(
        next,
        contracts,
        issues,
        path=path + ".next",
        recursion_names~,
        guarded_names~,
      )
    }
  }
}

///|
fn project_node(node : ProtocolNode, role : Role) -> LocalNode {
  match node {
    End => LocalEnd
    Send(interaction, next) =>
      if interaction.from() == role {
        LocalAction(
          {
            direction: SendDirection,
            peer: interaction.to(),
            label: interaction.label(),
            contract_id: interaction.contract_id(),
          },
          project_node(next, role),
        )
      } else if interaction.to() == role {
        LocalAction(
          {
            direction: ReceiveDirection,
            peer: interaction.from(),
            label: interaction.label(),
            contract_id: interaction.contract_id(),
          },
          project_node(next, role),
        )
      } else {
        project_node(next, role)
      }
    Choice(selector, branches) => {
      let projected : Array[LocalBranch] = branches.map(branch => {
        (
          { label: branch.label(), body: project_node(branch.body(), role) } :
          LocalBranch)
      })
      LocalChoice(selector, projected)
    }
    Rec(name, body) => LocalRec(name, project_node(body, role))
    Continue(name) => LocalContinue(name)
    Timeout(after_ns, body, fallback) =>
      LocalTimeout(
        after_ns,
        project_node(body, role),
        project_node(fallback, role),
      )
    Fault(fault_id, body, recovery) =>
      LocalFault(
        fault_id,
        project_node(body, role),
        project_node(recovery, role),
      )
    Parallel(branches, next) => {
      let projected : Array[LocalNode] = []
      for branch in branches {
        let projected_branch = project_node(branch, role)
        if !(projected_branch is LocalEnd) {
          projected.push(projected_branch)
        }
      }
      if projected.is_empty() {
        project_node(next, role)
      } else {
        LocalParallel(projected, project_node(next, role))
      }
    }
  }
}

///|
fn first_send(node : ProtocolNode) -> Interaction? {
  match node {
    Send(interaction, _) => Some(interaction)
    Rec(_, body) => first_send(body)
    _ => None
  }
}

///|
fn first_interactions_for_role(
  node : ProtocolNode,
  role : Role,
) -> Array[Interaction] {
  match node {
    End | Continue(_) => []
    Send(interaction, next) =>
      if interaction.from() == role || interaction.to() == role {
        [interaction]
      } else {
        first_interactions_for_role(next, role)
      }
    Choice(_, branches) => {
      let values : Array[Interaction] = []
      for branch in branches {
        for interaction in first_interactions_for_role(branch.body(), role) {
          if !values.contains(interaction) {
            values.push(interaction)
          }
        }
      }
      values
    }
    Rec(_, body) => first_interactions_for_role(body, role)
    Timeout(_, body, fallback) | Fault(_, body, fallback) => {
      let values = first_interactions_for_role(body, role)
      for interaction in first_interactions_for_role(fallback, role) {
        if !values.contains(interaction) {
          values.push(interaction)
        }
      }
      values
    }
    Parallel(branches, next) => {
      let values : Array[Interaction] = []
      for branch in branches {
        for interaction in first_interactions_for_role(branch, role) {
          if !values.contains(interaction) {
            values.push(interaction)
          }
        }
      }
      if values.is_empty() {
        first_interactions_for_role(next, role)
      } else {
        values
      }
    }
  }
}

///|
fn collect_roles(node : ProtocolNode, roles : Array[Role]) -> Unit {
  match node {
    End | Continue(_) => ()
    Send(interaction, next) => {
      push_role(roles, interaction.from())
      push_role(roles, interaction.to())
      collect_roles(next, roles)
    }
    Choice(selector, branches) => {
      push_role(roles, selector)
      for branch in branches {
        collect_roles(branch.body(), roles)
      }
    }
    Rec(_, body) => collect_roles(body, roles)
    Timeout(_, body, fallback) => {
      collect_roles(body, roles)
      collect_roles(fallback, roles)
    }
    Fault(_, body, recovery) => {
      collect_roles(body, roles)
      collect_roles(recovery, roles)
    }
    Parallel(branches, next) => {
      for branch in branches {
        collect_roles(branch, roles)
      }
      collect_roles(next, roles)
    }
  }
}

///|
fn collect_interactions(
  node : ProtocolNode,
  values : Array[Interaction],
) -> Unit {
  match node {
    End | Continue(_) => ()
    Send(interaction, next) => {
      values.push(interaction)
      collect_interactions(next, values)
    }
    Choice(_, branches) =>
      for branch in branches {
        collect_interactions(branch.body(), values)
      }
    Rec(_, body) => collect_interactions(body, values)
    Timeout(_, body, fallback) => {
      collect_interactions(body, values)
      collect_interactions(fallback, values)
    }
    Fault(_, body, recovery) => {
      collect_interactions(body, values)
      collect_interactions(recovery, values)
    }
    Parallel(branches, next) => {
      for branch in branches {
        collect_interactions(branch, values)
      }
      collect_interactions(next, values)
    }
  }
}

///|
fn push_role(roles : Array[Role], role : Role) -> Unit {
  if !roles.contains(role) {
    roles.push(role)
  }
}

///|
fn push_issue(
  issues : Array[ProtocolLintIssue],
  kind : ProtocolIssueKind,
  path : String,
  message : String,
) -> Unit {
  issues.push({ kind, path, message })
}

///|
fn copy_branch(branch : ProtocolBranch) -> ProtocolBranch {
  { label: branch.label, body: copy_node(branch.body) }
}

///|
fn copy_node(node : ProtocolNode) -> ProtocolNode {
  match node {
    End => End
    Send(interaction, next) => Send(interaction, copy_node(next))
    Choice(selector, branches) => Choice(selector, branches.map(copy_branch))
    Rec(name, body) => Rec(name, copy_node(body))
    Continue(name) => Continue(name)
    Timeout(after_ns, body, fallback) =>
      Timeout(after_ns, copy_node(body), copy_node(fallback))
    Fault(fault_id, body, recovery) =>
      Fault(fault_id, copy_node(body), copy_node(recovery))
    Parallel(branches, next) =>
      Parallel(branches.map(copy_node), copy_node(next))
  }
}

///|
fn copy_local_branch(branch : LocalBranch) -> LocalBranch {
  { label: branch.label, body: copy_local_node(branch.body) }
}

///|
fn copy_local_node(node : LocalNode) -> LocalNode {
  match node {
    LocalEnd => LocalEnd
    LocalAction(interaction, next) =>
      LocalAction(interaction, copy_local_node(next))
    LocalChoice(selector, branches) =>
      LocalChoice(selector, branches.map(copy_local_branch))
    LocalRec(name, body) => LocalRec(name, copy_local_node(body))
    LocalContinue(name) => LocalContinue(name)
    LocalTimeout(after_ns, body, fallback) =>
      LocalTimeout(after_ns, copy_local_node(body), copy_local_node(fallback))
    LocalFault(fault_id, body, recovery) =>
      LocalFault(fault_id, copy_local_node(body), copy_local_node(recovery))
    LocalParallel(branches, next) =>
      LocalParallel(branches.map(copy_local_node), copy_local_node(next))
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
