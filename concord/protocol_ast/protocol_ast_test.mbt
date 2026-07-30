///|
fn contract_id(value : String) -> @isocontract.ContractId {
  try! @isocontract.ContractId::new(value)
}

///|
fn interaction(
  from : @protocol_ast.Role,
  to : @protocol_ast.Role,
  label : String,
  object : String,
) -> @protocol_ast.Interaction {
  try! @protocol_ast.Interaction::new(
    from~,
    to~,
    label~,
    contract_id=contract_id(object),
  )
}

///|
fn axis_roles() -> (@protocol_ast.Role, @protocol_ast.Role) {
  (
    try! @protocol_ast.role(name="controller"),
    try! @protocol_ast.role(name="drive"),
  )
}

///|
test "global protocol is closed and local protocol is derived" {
  let protocol = @protocol_ast.axis_authority_protocol()
  let contracts = @isocontract.axis_authority_contracts()
  assert_true(protocol.lint(contracts).passes())
  assert_eq(protocol.roles().map(role => role.label()), ["controller", "drive"])
  let controller = try! protocol.project(
    try! @protocol_ast.role(name="controller"),
  )
  guard controller.body() is @protocol_ast.LocalAction(first, _) else {
    fail("expected projected first action")
  }
  assert_true(first.direction() is @protocol_ast.SendDirection)
  assert_eq(first.peer().label(), "drive")
  assert_eq(first.contract_id().value(), "axis.lifecycle")
}

///|
test "global protocol canonical codec round trips with stable typed digest" {
  let protocol = @protocol_ast.axis_authority_protocol()
  let canonical = protocol.to_canonical_json()
  let decoded = try! @protocol_ast.global_protocol_from_canonical_json(
    canonical,
  )
  assert_eq(decoded.to_canonical_json(), canonical)
  assert_eq(decoded.digest_hex(), protocol.digest_hex())
  assert_eq(protocol.digest_hex().length(), 64)
  try
    @protocol_ast.global_protocol_from_canonical_json("\n" + canonical)
  catch {
    @protocol_ast.ProtocolCodecError::NonCanonicalJson => ()
    _ => fail("expected non-canonical JSON rejection")
  } noraise {
    _ => fail("expected non-canonical JSON rejection")
  }
}

///|
test "global protocol codec preserves every closed AST node kind" {
  let (controller, drive) = axis_roles()
  let sensor = try! @protocol_ast.role(name="sensor")
  let logger = try! @protocol_ast.role(name="logger")
  let choice = try! @protocol_ast.ProtocolNode::choice(controller, [
    try! @protocol_ast.ProtocolBranch::new(
      label="enable",
      body=@protocol_ast.ProtocolNode::send(
        interaction(controller, drive, "enable", "axis.lifecycle"),
        @protocol_ast.End,
      ),
    ),
    try! @protocol_ast.ProtocolBranch::new(
      label="disable",
      body=@protocol_ast.ProtocolNode::send(
        interaction(controller, drive, "disable", "axis.lifecycle"),
        @protocol_ast.End,
      ),
    ),
  ])
  let recursion = try! @protocol_ast.ProtocolNode::rec(
    "cycle",
    @protocol_ast.ProtocolNode::send(
      interaction(
        controller, drive, "axis.target_position.command", "axis.target_position",
      ),
      try! @protocol_ast.ProtocolNode::continue_rec("cycle"),
    ),
  )
  let timeout = try! @protocol_ast.ProtocolNode::timeout(10L, recursion, choice)
  let fault = try! @protocol_ast.ProtocolNode::fault(
    "drive.fault",
    timeout,
    @protocol_ast.ProtocolNode::send(
      interaction(drive, controller, "axis.statusword.ack", "axis.statusword"),
      @protocol_ast.End,
    ),
  )
  let body = try! @protocol_ast.ProtocolNode::parallel(
    [
      @protocol_ast.ProtocolNode::send(
        interaction(
          sensor, logger, "axis.actual_position.signal", "axis.actual_position",
        ),
        @protocol_ast.End,
      ),
      fault,
    ],
    @protocol_ast.End,
  )
  let protocol = try! @protocol_ast.GlobalProtocol::new(
    protocol_id="codec.complete",
    body~,
  )
  let canonical = protocol.to_canonical_json()
  let decoded = try! @protocol_ast.global_protocol_from_canonical_json(
    canonical,
  )
  assert_eq(decoded.to_canonical_json(), canonical)
}

///|
test "global protocol codec rejects semantically non-canonical duration" {
  let (controller, drive) = axis_roles()
  let protocol = try! @protocol_ast.GlobalProtocol::new(
    protocol_id="codec.duration",
    body=try! @protocol_ast.ProtocolNode::timeout(
      10L,
      @protocol_ast.ProtocolNode::send(
        interaction(
          controller, drive, "axis.lifecycle.enable", "axis.lifecycle",
        ),
        @protocol_ast.End,
      ),
      @protocol_ast.ProtocolNode::send(
        interaction(drive, controller, "axis.statusword.ack", "axis.statusword"),
        @protocol_ast.End,
      ),
    ),
  )
  let noncanonical = protocol
    .to_canonical_json()
    .replace(old="\"10\"", new="\"010\"")
  try @protocol_ast.global_protocol_from_canonical_json(noncanonical) catch {
    @protocol_ast.ProtocolCodecError::NonCanonicalJson => ()
    _ => fail("expected semantic non-canonical JSON rejection")
  } noraise {
    _ => fail("expected semantic non-canonical JSON rejection")
  }
}

///|
test "lint rejects unknown contract and interfering parallel" {
  let (controller, drive) = axis_roles()
  let observer = try! @protocol_ast.role(name="observer")
  let unknown = @protocol_ast.ProtocolNode::send(
    interaction(controller, drive, "unknown.send", "unknown.contract"),
    @protocol_ast.End,
  )
  let parallel = try! @protocol_ast.ProtocolNode::parallel(
    [
      @protocol_ast.ProtocolNode::send(
        interaction(
          controller, drive, "axis.lifecycle.enable", "axis.lifecycle",
        ),
        @protocol_ast.End,
      ),
      @protocol_ast.ProtocolNode::send(
        interaction(
          controller, observer, "axis.statusword.ack", "axis.statusword",
        ),
        @protocol_ast.End,
      ),
    ],
    unknown,
  )
  let report = (try! @protocol_ast.GlobalProtocol::new(
    protocol_id="invalid.parallel",
    body=parallel,
  )).lint(@isocontract.axis_authority_contracts())
  assert_true(
    report.issues.any(issue => issue.kind is @protocol_ast.InterferingParallel),
  )
  assert_true(
    report.issues.any(issue => issue.kind is @protocol_ast.UnknownContract),
  )
}

///|
test "lint rejects mixed choice and duplicate branch" {
  let (controller, drive) = axis_roles()
  let branch = try! @protocol_ast.ProtocolBranch::new(
    label="enable",
    body=@protocol_ast.ProtocolNode::send(
      interaction(drive, controller, "enable", "axis.lifecycle"),
      @protocol_ast.End,
    ),
  )
  let body = try! @protocol_ast.ProtocolNode::choice(controller, [
    branch, branch,
  ])
  let report = (try! @protocol_ast.GlobalProtocol::new(
    protocol_id="invalid.choice",
    body~,
  )).lint(@isocontract.axis_authority_contracts())
  assert_true(
    report.issues.any(issue => issue.kind is @protocol_ast.MixedChoice),
  )
  assert_true(
    report.issues.any(issue => issue.kind is @protocol_ast.DuplicateChoiceBranch),
  )
}

///|
test "lint rejects choice when another participant cannot distinguish branches" {
  let (controller, drive) = axis_roles()
  let logger = try! @protocol_ast.role(name="logger")
  let branch = fn(label, tail_label) {
    try! @protocol_ast.ProtocolBranch::new(
      label~,
      body=@protocol_ast.ProtocolNode::send(
        interaction(controller, drive, label, "axis.lifecycle"),
        @protocol_ast.ProtocolNode::send(
          interaction(drive, logger, tail_label, "axis.actual_position"),
          @protocol_ast.End,
        ),
      ),
    )
  }
  let protocol = try! @protocol_ast.GlobalProtocol::new(
    protocol_id="invalid.choice.knowledge",
    body=try! @protocol_ast.ProtocolNode::choice(controller, [
      branch("enable", "logger.enable"),
      branch("disable", "logger.disable"),
    ]),
  )
  assert_true(
    protocol.lint(@isocontract.axis_authority_contracts()).issues.any(issue => {
      issue.kind is @protocol_ast.MixedChoice &&
      issue.message.contains("logger")
    }),
  )
}

///|
test "lint rejects malformed node cardinality and recovery" {
  let (controller, _) = axis_roles()
  let choice = try! @protocol_ast.GlobalProtocol::new(
    protocol_id="invalid.choice.cardinality",
    body=@protocol_ast.Choice(controller, []),
  )
  let parallel = try! @protocol_ast.GlobalProtocol::new(
    protocol_id="invalid.parallel.cardinality",
    body=@protocol_ast.Parallel([], @protocol_ast.End),
  )
  let recovery = try! @protocol_ast.GlobalProtocol::new(
    protocol_id="invalid.recovery",
    body=@protocol_ast.Timeout(
      0L,
      @protocol_ast.End,
      @protocol_ast.Fault("", @protocol_ast.End, @protocol_ast.End),
    ),
  )
  let contracts = @isocontract.axis_authority_contracts()
  assert_true(
    choice.lint(contracts).issues.any(issue => {
      issue.kind is @protocol_ast.InvalidChoice
    }),
  )
  assert_true(
    parallel.lint(contracts).issues.any(issue => {
      issue.kind is @protocol_ast.InvalidParallel
    }),
  )
  let issues = recovery.lint(contracts).issues
  assert_true(
    issues.any(issue => issue.kind is @protocol_ast.InvalidTimeoutRecovery),
  )
  assert_true(
    issues.any(issue => issue.kind is @protocol_ast.InvalidFaultRecovery),
  )
}

///|
test "interaction construction rejects self send" {
  let controller = try! @protocol_ast.role(name="controller")
  try
    @protocol_ast.Interaction::new(
      from=controller,
      to=controller,
      label="axis.lifecycle.enable",
      contract_id=contract_id("axis.lifecycle"),
    )
  catch {
    @protocol_ast.ProtocolError::InvalidNode(_) => ()
    _ => fail("expected self-send rejection")
  } noraise {
    _ => fail("expected self-send rejection")
  }
}

///|
test "lint rejects undefined and unguarded recursion" {
  let undefined = try! @protocol_ast.GlobalProtocol::new(
    protocol_id="undefined.rec",
    body=try! @protocol_ast.ProtocolNode::continue_rec("loop"),
  )
  let unguarded = try! @protocol_ast.GlobalProtocol::new(
    protocol_id="unguarded.rec",
    body=try! @protocol_ast.ProtocolNode::rec(
      "loop",
      try! @protocol_ast.ProtocolNode::continue_rec("loop"),
    ),
  )
  assert_true(
    undefined.lint(@isocontract.axis_authority_contracts()).issues.any(issue => {
      issue.kind is @protocol_ast.UndefinedContinue
    }),
  )
  assert_true(
    unguarded.lint(@isocontract.axis_authority_contracts()).issues.any(issue => {
      issue.kind is @protocol_ast.UnguardedRecursion
    }),
  )
}

///|
test "lint accepts guarded recursion timeout fault and independent parallel" {
  let (controller, drive) = axis_roles()
  let sensor = try! @protocol_ast.role(name="sensor")
  let logger = try! @protocol_ast.role(name="logger")
  let recursion = try! @protocol_ast.ProtocolNode::rec(
    "cycle",
    @protocol_ast.ProtocolNode::send(
      interaction(
        controller, drive, "axis.target_position.command", "axis.target_position",
      ),
      try! @protocol_ast.ProtocolNode::continue_rec("cycle"),
    ),
  )
  let timeout = try! @protocol_ast.ProtocolNode::timeout(
    10L,
    recursion,
    @protocol_ast.ProtocolNode::send(
      interaction(drive, controller, "axis.statusword.ack", "axis.statusword"),
      @protocol_ast.End,
    ),
  )
  let fault = try! @protocol_ast.ProtocolNode::fault(
    "drive.fault",
    timeout,
    @protocol_ast.ProtocolNode::send(
      interaction(controller, drive, "axis.lifecycle.enable", "axis.lifecycle"),
      @protocol_ast.End,
    ),
  )
  let body = try! @protocol_ast.ProtocolNode::parallel(
    [
      @protocol_ast.ProtocolNode::send(
        interaction(
          sensor, logger, "axis.actual_position.signal", "axis.actual_position",
        ),
        @protocol_ast.End,
      ),
      fault,
    ],
    @protocol_ast.End,
  )
  let report = (try! @protocol_ast.GlobalProtocol::new(
    protocol_id="complete.ast",
    body~,
  )).lint(@isocontract.axis_authority_contracts())
  assert_true(report.passes())
}
