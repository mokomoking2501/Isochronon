# Concord

`mokomoking2501/concord` owns the one persistent multi-role protocol truth.
`GlobalProtocol` is a closed `Send/Choice/Rec/Continue/Timeout/Fault/Parallel`
AST and `LocalProtocol` is derived by projection. Concord performs static lint;
it does not execute a provider or inspect a Lockwire trace.

Persistent global protocols use Concord's versioned canonical JSON codec and
`GlobalProtocolContentDomain` digest. There is no second choreography contract
artifact: a future moonchor integration may execute or compile from the global
truth, but cannot own another protocol-step registry.

```mbt check
///|
test "project a global protocol" {
  let protocol = axis_authority_protocol()
  let projection = try! protocol.project(try! role(name="controller"))
  assert_eq(projection.protocol_id(), "AxisAuthority")
  let decoded = try! global_protocol_from_canonical_json(
    protocol.to_canonical_json(),
  )
  assert_eq(decoded.digest_hex(), protocol.digest_hex())
}
```
