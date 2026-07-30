# isocontract

`mokomoking2501/isocontract` owns pure logical Object Contract semantics:
typed identity, value schema and constraints, authority, freshness, timeout and
validity. It has no Lockwire, wire-address, provider, payload-digest or trace
matching surface.

`ContractSet` is immutable and contract-order independent. Persistent contract
sets use the owner-defined versioned canonical JSON codec and
`ContractSetContentDomain` digest; provider manifests and project files only
reference that content identity.

```mbt check
///|
test "typed contract set" {
  let contracts = axis_authority_contracts()
  assert_eq(contracts.contract_count(), 4)
  assert_true(contracts.contains(try! ContractId::new("axis.target_position")))
  let decoded = try! contract_set_from_canonical_json(
    contracts.to_canonical_json(),
  )
  assert_eq(decoded.digest_hex(), contracts.digest_hex())
}
```
