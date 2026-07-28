///|
fn axis_alignment(
  contract : @choreo_contract.ChoreographyContract,
) -> @choreo_contract.ChoreographyAlignmentReport {
  contract.align(
    @protocol_ast.axis_authority_protocol(),
    @isocontract.axis_authority_contracts(),
  )
}

///|
fn has_issue(
  report : @choreo_contract.ChoreographyAlignmentReport,
  kind : @choreo_contract.ChoreographyAlignmentIssueKind,
) -> Bool {
  let mut found = false
  for issue in report.issues {
    if issue.kind == kind {
      found = true
    }
  }
  found
}

///|
fn assert_issue_kinds(
  report : @choreo_contract.ChoreographyAlignmentReport,
  expected : Array[@choreo_contract.ChoreographyAlignmentIssueKind],
) -> Unit raise {
  assert_eq(report.issues.length(), expected.length())
  for index, kind in expected {
    assert_true(report.issues[index].kind == kind)
  }
}

///|
test "AxisAuthority choreography contract aligns with protocol and objects" {
  let contract = @choreo_contract.axis_authority_choreography_contract()
  let report = axis_alignment(contract)
  assert_true(report.passes())
  assert_eq(report.protocol_id, "AxisAuthority")
  assert_eq(report.checked_steps, 4)
  assert_eq(report.matched_steps, 4)
  assert_eq(contract.location_bindings.length(), 2)
  assert_eq(contract.steps.length(), 4)
  assert_eq(contract.steps[0].payload_schema.label(), "state")
  assert_eq(contract.steps[1].payload_schema.label(), "u16")
  assert_eq(contract.steps[2].payload_schema.label(), "i32")
}

///|
test "contract copy and builders own defensive arrays" {
  let empty = @choreo_contract.ChoreographyContract::new(protocol_id="p")
  let bound = empty.bind_location(
    location_name="controller",
    role=@protocol_ast.role(name="controller"),
  )
  assert_eq(empty.location_bindings.length(), 0)
  assert_eq(bound.location_bindings.length(), 1)
  let with_step = bound.comm(
    from_location="controller",
    to_location="drive",
    label="l",
    object_id="o",
    payload_schema=@isocontract.Text,
  )
  assert_eq(bound.steps.length(), 0)
  assert_eq(with_step.steps.length(), 1)

  let original = @choreo_contract.axis_authority_choreography_contract()
  let copied = original.copy()
  original.location_bindings.clear()
  original.steps.clear()
  assert_eq(copied.location_bindings.length(), 2)
  assert_eq(copied.steps.length(), 4)
  assert_true(axis_alignment(copied).passes())
}

///|
test "alignment rejects empty and duplicate location bindings" {
  let empty_location = @choreo_contract.axis_authority_choreography_contract()
  empty_location.location_bindings[0] = @choreo_contract.LocationRoleBinding::make(
    location_name="",
    role=@protocol_ast.role(name="controller"),
  )
  let empty_report = axis_alignment(empty_location)
  assert_issue_kinds(empty_report, [
    @choreo_contract.EmptyLocationName,
    @choreo_contract.MissingLocationBinding,
  ])

  let empty_role = @choreo_contract.axis_authority_choreography_contract()
  empty_role.location_bindings[0] = @choreo_contract.LocationRoleBinding::make(
    location_name="controller",
    role=@protocol_ast.role(name=""),
  )
  let empty_role_report = axis_alignment(empty_role)
  assert_issue_kinds(empty_role_report, [
    @choreo_contract.EmptyRoleName,
    @choreo_contract.MissingRoleBinding,
  ])

  let duplicate_location = @choreo_contract.axis_authority_choreography_contract()
  duplicate_location.location_bindings[1] = @choreo_contract.LocationRoleBinding::make(
    location_name="controller",
    role=@protocol_ast.role(name="drive"),
  )
  let duplicate_location_report = axis_alignment(duplicate_location)
  assert_issue_kinds(duplicate_location_report, [
    @choreo_contract.DuplicateLocationName,
    @choreo_contract.AmbiguousLocationBinding,
    @choreo_contract.MissingLocationBinding,
  ])

  let duplicate_role = @choreo_contract.axis_authority_choreography_contract()
  duplicate_role.location_bindings[1] = @choreo_contract.LocationRoleBinding::make(
    location_name="drive",
    role=@protocol_ast.role(name="controller"),
  )
  let duplicate_role_report = axis_alignment(duplicate_role)
  assert_issue_kinds(duplicate_role_report, [
    @choreo_contract.DuplicateRoleBinding,
    @choreo_contract.MissingRoleBinding,
  ])
}

///|
test "alignment rejects missing and extra role bindings" {
  let missing = @choreo_contract.axis_authority_choreography_contract()
  ignore(missing.location_bindings.pop())
  let missing_report = axis_alignment(missing)
  assert_issue_kinds(missing_report, [
    @choreo_contract.MissingRoleBinding,
    @choreo_contract.MissingLocationBinding,
  ])
  assert_eq(missing_report.matched_steps, 0)

  let extra = @choreo_contract.axis_authority_choreography_contract()
  extra.location_bindings.push(
    @choreo_contract.LocationRoleBinding::make(
      location_name="observer",
      role=@protocol_ast.role(name="observer"),
    ),
  )
  let extra_report = axis_alignment(extra)
  assert_issue_kinds(extra_report, [@choreo_contract.ExtraRoleBinding])
  assert_eq(extra_report.matched_steps, 0)
}

///|
test "alignment rejects protocol id and step cardinality mismatch" {
  let source = @choreo_contract.axis_authority_choreography_contract()
  let wrong_id = @choreo_contract.ChoreographyContract::{
    protocol_id: "OtherProtocol",
    location_bindings: source.location_bindings,
    steps: source.steps,
  }
  assert_issue_kinds(axis_alignment(wrong_id), [
    @choreo_contract.ProtocolIdMismatch,
  ])

  let missing = @choreo_contract.axis_authority_choreography_contract()
  ignore(missing.steps.pop())
  let missing_report = axis_alignment(missing)
  assert_issue_kinds(missing_report, [@choreo_contract.MissingChoreographyStep])

  let extra = @choreo_contract.axis_authority_choreography_contract()
  extra.steps.push(extra.steps[3])
  let extra_report = axis_alignment(extra)
  assert_issue_kinds(extra_report, [@choreo_contract.ExtraChoreographyStep])
  assert_eq(extra_report.checked_steps, 4)
}

///|
test "alignment rejects reordered and endpoint-mismatched comm steps" {
  let reordered = @choreo_contract.axis_authority_choreography_contract()
  let first = reordered.steps[0]
  reordered.steps[0] = reordered.steps[1]
  reordered.steps[1] = first
  let reordered_report = axis_alignment(reordered)
  assert_issue_kinds(reordered_report, [
    @choreo_contract.ReorderedChoreographyStep,
    @choreo_contract.ReorderedChoreographyStep,
  ])
  assert_eq(reordered_report.issues[0].expected, "0")
  assert_eq(reordered_report.issues[0].observed, "1")
  assert_eq(reordered_report.issues[1].expected, "1")
  assert_eq(reordered_report.issues[1].observed, "0")

  let reordered_bad_schema = @choreo_contract.axis_authority_choreography_contract()
  let lifecycle = reordered_bad_schema.steps[0]
  reordered_bad_schema.steps[0] = @choreo_contract.ChoreographyStep::make(
    from_location="drive",
    to_location="controller",
    label="axis.statusword.ack",
    object_id="axis.statusword",
    payload_schema=@isocontract.Text,
  )
  reordered_bad_schema.steps[1] = lifecycle
  let reordered_schema_report = axis_alignment(reordered_bad_schema)
  assert_issue_kinds(reordered_schema_report, [
    @choreo_contract.ReorderedChoreographyStep,
    @choreo_contract.PayloadSchemaMismatch,
    @choreo_contract.ReorderedChoreographyStep,
  ])

  let duplicated = @choreo_contract.axis_authority_choreography_contract()
  duplicated.steps[0] = duplicated.steps[1]
  let duplicate_report = axis_alignment(duplicated)
  assert_false(
    has_issue(duplicate_report, @choreo_contract.ReorderedChoreographyStep),
  )
  assert_true(has_issue(duplicate_report, @choreo_contract.LabelMismatch))
  assert_true(has_issue(duplicate_report, @choreo_contract.ObjectIdMismatch))

  let short_reordered = @choreo_contract.axis_authority_choreography_contract()
  ignore(short_reordered.steps.remove(0))
  let short_report = axis_alignment(short_reordered)
  assert_false(
    has_issue(short_report, @choreo_contract.ReorderedChoreographyStep),
  )
  assert_true(has_issue(short_report, @choreo_contract.MissingChoreographyStep))

  let endpoint = @choreo_contract.axis_authority_choreography_contract()
  endpoint.steps[0] = @choreo_contract.ChoreographyStep::make(
    from_location="drive",
    to_location="controller",
    label="axis.lifecycle.enable",
    object_id="axis.lifecycle",
    payload_schema=@isocontract.State,
  )
  let endpoint_report = axis_alignment(endpoint)
  assert_issue_kinds(endpoint_report, [
    @choreo_contract.FromRoleMismatch,
    @choreo_contract.ToRoleMismatch,
  ])
}

///|
test "alignment rejects label object and payload schema mismatch" {
  let wrong_label = @choreo_contract.axis_authority_choreography_contract()
  wrong_label.steps[0] = @choreo_contract.ChoreographyStep::make(
    from_location="controller",
    to_location="drive",
    label="axis.lifecycle.wrong",
    object_id="axis.lifecycle",
    payload_schema=@isocontract.State,
  )
  assert_issue_kinds(axis_alignment(wrong_label), [
    @choreo_contract.LabelMismatch,
  ])

  let wrong_object = @choreo_contract.axis_authority_choreography_contract()
  wrong_object.steps[0] = @choreo_contract.ChoreographyStep::make(
    from_location="controller",
    to_location="drive",
    label="axis.lifecycle.enable",
    object_id="axis.statusword",
    payload_schema=@isocontract.State,
  )
  assert_issue_kinds(axis_alignment(wrong_object), [
    @choreo_contract.ObjectIdMismatch,
    @choreo_contract.PayloadSchemaMismatch,
  ])

  let wrong_schema = @choreo_contract.axis_authority_choreography_contract()
  wrong_schema.steps[0] = @choreo_contract.ChoreographyStep::make(
    from_location="controller",
    to_location="drive",
    label="axis.lifecycle.enable",
    object_id="axis.lifecycle",
    payload_schema=@isocontract.Text,
  )
  let schema_report = axis_alignment(wrong_schema)
  assert_issue_kinds(schema_report, [@choreo_contract.PayloadSchemaMismatch])
  let issue = schema_report.issues[0]
  assert_eq(issue.expected, "state")
  assert_eq(issue.observed, "text")
}

///|
test "alignment rejects unknown and ambiguous object contract" {
  let protocol = @protocol_ast.axis_authority_protocol()
  let contract = @choreo_contract.axis_authority_choreography_contract()
  let empty_registry = @isocontract.ContractRegistry::new()
  let unknown_report = contract.align(protocol, empty_registry)
  assert_true(has_issue(unknown_report, @choreo_contract.UnknownObjectContract))

  let registry = @isocontract.axis_authority_contracts()
  registry.objects.push(registry.objects[0])
  let ambiguous_report = contract.align(
    @protocol_ast.axis_authority_protocol(),
    registry,
  )
  assert_true(
    has_issue(ambiguous_report, @choreo_contract.AmbiguousObjectContract),
  )
}

///|
test "alignment rejects empty metadata and self communication" {
  let bad = @choreo_contract.axis_authority_choreography_contract()
  bad.steps[0] = @choreo_contract.ChoreographyStep::make(
    from_location="controller",
    to_location="controller",
    label="",
    object_id="",
    payload_schema=@isocontract.State,
  )
  let report = axis_alignment(bad)
  assert_true(has_issue(report, @choreo_contract.EmptyStepLabel))
  assert_true(has_issue(report, @choreo_contract.EmptyObjectId))
  assert_true(has_issue(report, @choreo_contract.SelfCommunication))
}
