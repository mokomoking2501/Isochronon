# IsoContract

`mokomoking2501/isocontract` is the local Object Contract package for Isochronon. It owns protocol-neutral object contracts, binding records, contract lint, and trace-backed object monitoring.

```mbt check
///|
test "axis contracts lint" {
  let registry = axis_authority_contracts()
  assert_true(registry.lint().passes())
}
```
