# Concord

`mokomoking2501/concord` is the local Protocol Contract package for Isochronon. The current W-1 surface re-exports `protocol_ast`, local projection, and trace-backed protocol monitoring.

```mbt check
///|
test "axis authority projection smoke" {
  let projection = axis_authority_protocol().project(role(name="controller"))
  assert_eq(projection.steps.length(), 4)
}
```
