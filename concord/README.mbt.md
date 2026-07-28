# Concord

`mokomoking2501/concord` is the local Protocol Contract package for Isochronon. It re-exports `protocol_ast`, local projection, trace-backed protocol monitoring, and a portable moonchor choreography companion contract.

```mbt check
///|
test "axis authority projection smoke" {
  let projection = axis_authority_protocol().project(role(name="controller"))
  assert_eq(projection.steps.length(), 4)
}
```

The choreography companion records moonchor-style location bindings and ordered labeled `comm` operations independently from the Protocol AST. Its alignment report also checks each operation's Object Contract payload schema.

```mbt check
///|
test "axis authority choreography companion smoke" {
  let choreography = axis_authority_choreography_contract()
  assert_eq(choreography.protocol_id, "AxisAuthority")
  assert_eq(choreography.location_bindings.length(), 2)
  assert_eq(choreography.steps.length(), 4)
  assert_eq(choreography.steps[0].label, "axis.lifecycle.enable")
}
```

This portable layer does not execute or introspect an opaque moonchor function. `Milky2018/moonchor@0.18.0` is currently incompatible with this workspace's MoonBit/async toolchain and exposes only closed Local/HTTP backend internals, so the native contract-envelope runner and open Sim/Bus/Observer/Zenoh backend seam remain tracked separately in `TASKS.md`.
