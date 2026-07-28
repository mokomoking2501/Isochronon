///|
test "root package re-exports protocol ast" {
  let protocol = @concord.axis_authority_protocol()
  let projection = protocol.project(@concord.role(name="controller"))
  assert_eq(projection.protocol_id, "AxisAuthority")
  assert_eq(projection.steps.length(), 4)
}

///|
test "root package re-exports choreography contract" {
  let contract = @concord.axis_authority_choreography_contract()
  assert_eq(contract.protocol_id, "AxisAuthority")
  assert_eq(contract.location_bindings.length(), 2)
  assert_eq(contract.steps.length(), 4)
  assert_eq(contract.steps[0].label, "axis.lifecycle.enable")
}
