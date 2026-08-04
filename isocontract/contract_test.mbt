///|
test "contract set is immutable typed and order independent" {
  let first = @isocontract.axis_authority_contracts()
  let reversed = try! @isocontract.ContractSet::new(first.contracts().rev())
  assert_eq(first.contract_count(), 4)
  assert_eq(
    first.contracts().map(contract => contract.id().value()),
    reversed.contracts().map(contract => contract.id().value()),
  )
  let copy = first.contracts()
  copy.clear()
  assert_eq(first.contract_count(), 4)
}

///|
test "contract set canonical codec round trips with stable typed digest" {
  let contracts = @isocontract.axis_authority_contracts()
  let canonical = contracts.to_canonical_json()
  let decoded = try! @isocontract.contract_set_from_canonical_json(canonical)
  assert_eq(decoded.to_canonical_json(), canonical)
  assert_eq(decoded.digest_hex(), contracts.digest_hex())
  assert_eq(contracts.digest_hex().length(), 64)
  let reversed = try! @isocontract.ContractSet::new(contracts.contracts().rev())
  assert_eq(reversed.digest_hex(), contracts.digest_hex())
}

///|
test "contract set codec rejects non-canonical JSON and unknown fields" {
  let canonical = @isocontract.axis_authority_contracts().to_canonical_json()
  try @isocontract.contract_set_from_canonical_json(" " + canonical) catch {
    @isocontract.ContractCodecError::NonCanonicalJson => ()
    _ => fail("expected non-canonical whitespace rejection")
  } noraise {
    _ => fail("expected non-canonical whitespace rejection")
  }
  let with_unknown = "{\"unknown\":false," + canonical[1:].to_owned()
  try @isocontract.contract_set_from_canonical_json(with_unknown) catch {
    @isocontract.ContractCodecError::InvalidJson(_)
    | @isocontract.ContractCodecError::NonCanonicalJson => ()
    _ => fail("expected unknown field rejection")
  } noraise {
    _ => fail("expected unknown field rejection")
  }
}

///|
test "contract set rejects duplicate identity and invalid command authority" {
  let id = try! @isocontract.ContractId::new("axis.command")
  let contract = try! @isocontract.ObjectContract::new(
    id~,
    kind=@isocontract.Command,
    schema=@isocontract.I32Value,
    authority=try! @isocontract.AuthorityPolicy::producer_role("controller"),
  )
  try @isocontract.ContractSet::new([contract, contract]) catch {
    @isocontract.ContractError::DuplicateContract(value) =>
      assert_eq(value, "axis.command")
    _ => fail("expected duplicate contract")
  } noraise {
    _ => fail("expected duplicate contract rejection")
  }
  try
    @isocontract.ObjectContract::new(
      id~,
      kind=@isocontract.Command,
      schema=@isocontract.I32Value,
      authority=@isocontract.ReadOnly,
    )
  catch {
    @isocontract.ContractError::InvalidContract(_) => ()
    _ => fail("expected invalid command contract")
  } noraise {
    _ => fail("expected read-only command rejection")
  }
  try
    @isocontract.ObjectContract::new(
      id~,
      kind=@isocontract.Command,
      schema=@isocontract.I32Value,
      authority=@isocontract.ProducerRole(""),
    )
  catch {
    @isocontract.ContractError::InvalidContract(_) => ()
    _ => fail("expected invalid producer identity")
  } noraise {
    _ => fail("expected invalid producer identity rejection")
  }
}

///|
test "logical values check schema constraints without payload or trace semantics" {
  let contract = try! @isocontract.ObjectContract::new(
    id=try! @isocontract.ContractId::new("axis.target"),
    kind=@isocontract.Command,
    schema=@isocontract.I32Value,
    constraints=[try! @isocontract.ValueConstraint::integer_range(-10L, 10L)],
    authority=try! @isocontract.AuthorityPolicy::producer_role("controller"),
  )
  assert_true(contract.accepts_value(@isocontract.Integer(7L)))
  assert_false(contract.accepts_value(@isocontract.Integer(11L)))
  assert_false(contract.accepts_value(@isocontract.Text("7")))
}

///|
test "signed 16-bit schema is exact and survives canonical codec" {
  let contract = try! @isocontract.ObjectContract::new(
    id=try! @isocontract.ContractId::new("axis.actual_torque"),
    kind=@isocontract.Signal,
    schema=@isocontract.I16Value,
    authority=@isocontract.ReadOnly,
  )
  assert_true(contract.accepts_value(@isocontract.Integer(-32_768L)))
  assert_true(contract.accepts_value(@isocontract.Integer(32_767L)))
  assert_false(contract.accepts_value(@isocontract.Integer(-32_769L)))
  assert_false(contract.accepts_value(@isocontract.Integer(32_768L)))
  let contracts = try! @isocontract.ContractSet::new([contract])
  let decoded = try! @isocontract.contract_set_from_canonical_json(
    contracts.to_canonical_json(),
  )
  assert_eq(decoded.digest_hex(), contracts.digest_hex())
}

///|
test "temporal policy rejects silent timeout action and invalid durations" {
  try
    @isocontract.TemporalPolicy::new(timeout_action=@isocontract.HoldLast)
  catch {
    @isocontract.ContractError::InvalidTemporalPolicy(_) => ()
    _ => fail("expected invalid temporal policy")
  } noraise {
    _ => fail("expected timeout action rejection")
  }
  try @isocontract.ValidityPolicy::valid_for(0L) catch {
    @isocontract.ContractError::InvalidTemporalPolicy(_) => ()
    _ => fail("expected invalid validity")
  } noraise {
    _ => fail("expected validity rejection")
  }
}
