///|
test "external multi-protocol composition crosses the backend matrix" {
  assert_true(provider_catalog_digest_is_order_independent())
  let digests = run_moonecat_backend_matrix()
  assert_eq(digests.length(), 4)
  for digest in digests {
    assert_eq(digest.length(), 64)
  }
  assert_eq(run_profinet_offline_from_multi_protocol_project().length(), 64)
}

///|
test "commissioning action remains outside runner assignments" {
  assert_eq(run_count_slaves_commissioning_action(), 0)
}

///|
test "selected runner lifecycle and configuration are fail closed" {
  let composition = external_composition(
    @model.Simulation,
    @model.Wasm,
    "composition.sim",
  )
  let provider_catalog = external_provider_catalog()
  let selected = try! provider_catalog.select_runner_for_activated(
    activated=composition.activated,
    provider_id=try! @model.provider_id(@provider_moonecat.moonecat_provider_id),
    runner_id=try! @model.runner_id(@provider_moonecat.moonecat_runner_id),
  )
  let backend_catalog = lockwire_catalog(@model.Simulation, "composition.sim")
  let configuration = lockwire_configuration(
    @model.Simulation,
    "composition.sim",
    backend_catalog,
  )
  let prepared = try! selected.prepare(
    runnable=composition.runnable,
    assignment=assignment_for(
      composition, @provider_moonecat.moonecat_runner_id,
    ),
    configuration~,
    catalog=backend_catalog,
  )
  try prepared.stop() catch {
    @provider_contracts.RunnerLifecycleMismatch(_) => ()
    _ => fail("expected stop-before-completion rejection")
  } noraise {
    _ => fail("expected stop-before-completion rejection")
  }
  try! prepared.start()
  assert_false(try! prepared.poll())
  try prepared.poll() catch {
    @provider_contracts.RunnerLifecycleMismatch(_) => ()
    _ => fail("expected poll-after-completion rejection")
  } noraise {
    _ => fail("expected poll-after-completion rejection")
  }
  ignore(try! prepared.stop())
  try! prepared.cleanup()
  let switched_catalog = lockwire_catalog(@model.Replay, "composition.replay")
  let switched_configuration = lockwire_configuration(
    @model.Replay,
    "composition.replay",
    switched_catalog,
  )
  try
    selected.prepare(
      runnable=composition.runnable,
      assignment=assignment_for(
        composition, @provider_moonecat.moonecat_runner_id,
      ),
      configuration=switched_configuration,
      catalog=switched_catalog,
    )
  catch {
    @provider_contracts.RunnerRouteMismatch(_) => ()
    _ => fail("expected pre-run route switch rejection")
  } noraise {
    _ => fail("expected pre-run route switch rejection")
  }
}

///|
test "catalog identity and commissioning permit are exact" {
  let composition = external_composition(
    @model.Simulation,
    @model.Wasm,
    "composition.sim",
  )
  let missing_catalog = try! @provider_contracts.ProviderBundleCatalog::new([
    @provider_modbus.modbus_provider_bundle(),
  ])
  try
    missing_catalog.select_runner_for_activated(
      activated=composition.activated,
      provider_id=try! @model.provider_id(
        @provider_moonecat.moonecat_provider_id,
      ),
      runner_id=try! @model.runner_id(@provider_moonecat.moonecat_runner_id),
    )
  catch {
    @provider_contracts.MissingProviderBundle(_, _) => ()
    _ => fail("expected missing selected provider rejection")
  } noraise {
    _ => fail("expected missing selected provider rejection")
  }
  try
    @provider_contracts.ProviderBundleCatalog::new([
      @provider_moonecat.moonecat_provider_bundle(),
      @provider_moonecat.moonecat_provider_bundle(),
    ])
  catch {
    @provider_contracts.DuplicateProviderEntry(_, _) => ()
    _ => fail("expected duplicate provider bundle rejection")
  } noraise {
    _ => fail("expected duplicate provider bundle rejection")
  }
  let provider_catalog = external_provider_catalog()
  let manifest = @provider_moonecat.moonecat_provider_manifest()
  try
    provider_catalog.resolve(
      provider_id=manifest.provider_id(),
      manifest_id=manifest.manifest_id(),
      revision=manifest.revision(),
      digest="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    )
  catch {
    @provider_contracts.ProviderIdentityMismatch(_) => ()
    _ => fail("expected provider digest rejection")
  } noraise {
    _ => fail("expected provider digest rejection")
  }
  let action = try! provider_catalog.select_action_for_activated(
    activated=composition.activated,
    provider_id=try! @model.provider_id(@provider_moonecat.moonecat_provider_id),
    action_id=@provider_moonecat.moonecat_count_slaves_action_id,
  )
  let backend_catalog = lockwire_catalog(@model.Simulation, "composition.sim")
  let configuration = lockwire_configuration(
    @model.Simulation,
    "composition.sim",
    backend_catalog,
  )
  let wrong_target_permit = try! @activation.RunPermit::new(
    purpose=@isoassurance.VerificationRun,
    activated_pin=composition.activated.pin(),
    backend_id=composition.activated.plan().backend_id(),
    subject=try! @activation.RunPermitSubject::provider_operation(
      @provider_moonecat.moonecat_count_slaves_action_id,
    ),
    resolved_backend_binding_digest=try! action.resolved_backend_binding_digest(
      activated=composition.activated,
      target_identity="other-link",
      configuration~,
      catalog=backend_catalog,
    ),
    run_configuration_digest=configuration.digest().to_hex(),
    target_identity="other-link",
    effects=[
      @activation.OpenExternalInterface,
      @activation.TransmitExternalData,
      @activation.MutateVolatileExternalState,
    ],
    expires_at_ns=100L,
    nonce="wrong-target",
  )
  try
    action.execute(
      purpose=@isoassurance.VerificationRun,
      activated=composition.activated,
      permit=wrong_target_permit,
      target_identity="fixture-link",
      now_ns=1L,
      configuration~,
      catalog=backend_catalog,
    )
  catch {
    @provider_contracts.CommissioningPermitRejected(_) => ()
    _ => fail("expected exact commissioning permit rejection")
  } noraise {
    _ => fail("expected exact commissioning permit rejection")
  }
  assert_false(wrong_target_permit.is_consumed())
}
