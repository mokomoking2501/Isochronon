///|
test "root package re-exports protocol ast" {
  let protocol = @concord.axis_authority_protocol()
  let projection = protocol.project(@concord.role(name="controller"))
  assert_eq(projection.protocol_id, "AxisAuthority")
  assert_eq(projection.steps.length(), 4)
}
