///|
test "root facade exposes the derived protocol seam only" {
  let protocol = @concord.axis_authority_protocol()
  assert_eq(protocol.protocol_id(), "AxisAuthority")
  let projection = try! protocol.project(try! @concord.role(name="controller"))
  assert_eq(projection.role().label(), "controller")
}
