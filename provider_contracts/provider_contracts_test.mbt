///|
fn test_route() -> @provider_contracts.RunnerBackendRoute {
  test_route_with_backend("lockwire.sim")
}

///|
fn test_route_with_backend(
  lockwire_backend_id : String,
) -> @provider_contracts.RunnerBackendRoute {
  try! @provider_contracts.RunnerBackendRoute::new(
    project_backend_id="project.sim",
    project_mode=@model.Simulation,
    target=@model.Wasm,
    lockwire_backend_id~,
    lockwire_mode=@core.SimulationMode,
    fault_enabled=false,
  )
}

///|
fn test_bundle(
  provider_id : String,
  manifest_id : String,
) -> @provider_contracts.ProviderBundle {
  let manifest = try! @provider_contracts.ProviderManifest::new(
    provider_id~,
    manifest_id~,
    revision=1,
    interface_version=1,
    profiles=[],
    binding_ids=[],
    runner_ids=["cycle"],
    action_ids=["scan"],
  )
  let runner = try! @provider_contracts.RunnerAdapterRegistration::new(
    provider_id~,
    manifest_id~,
    manifest_revision=manifest.revision(),
    manifest_digest=manifest.digest_hex(),
    runner_id="cycle",
    routes=[test_route()],
    prepare_fn=fn(_configuration, _catalog) {
      @provider_contracts.RunnerWork::new(
        start_fn=fn() { () },
        poll_fn=fn() { false },
        stop_fn=() => {
          raise @provider_contracts.ProviderExecutionFailed("not executed")
        },
        cancel_fn=_reason => {
          raise @provider_contracts.ProviderExecutionFailed("not executed")
        },
        cleanup_fn=fn() { () },
      )
    },
  )
  let action = try! @provider_contracts.CommissioningActionRegistration::new(
    provider_id~,
    manifest_id~,
    manifest_revision=manifest.revision(),
    manifest_digest=manifest.digest_hex(),
    action_id="scan",
    effects=[@activation.OpenExternalInterface],
    routes=[test_route()],
    execute_fn=fn(_configuration, _catalog) {
      try! @provider_contracts.CommissioningWorkReceipt::new(
        summary="scan fixture",
        facts=[],
      )
    },
  )
  try! @provider_contracts.ProviderBundle::new(
    manifest~,
    bindings=[],
    runners=[runner],
    actions=[action],
  )
}

///|
test "typed manifest and catalog are order independent and defensive" {
  let first = test_bundle("provider.alpha", "manifest.alpha")
  let second = test_bundle("provider.beta", "manifest.beta")
  let forward = try! @provider_contracts.ProviderBundleCatalog::new([
    first, second,
  ])
  let reverse = try! @provider_contracts.ProviderBundleCatalog::new([
    second, first,
  ])
  assert_eq(forward.digest_hex(), reverse.digest_hex())
  let selected = try! forward.resolve(
    provider_id=try! @model.provider_id("provider.alpha"),
    manifest_id=try! @model.manifest_id("manifest.alpha"),
    revision=1,
    digest=first.manifest().digest_hex(),
  )
  assert_eq(selected.manifest().provider_id().value(), "provider.alpha")
  let runners = selected.runners()
  runners.clear()
  assert_eq(selected.runners().length(), 1)
  assert_eq(forward.count(), 2)
}

///|
test "manifest declaration order does not alter digest" {
  let profile_a = try! @provider_contracts.ProfileRequirement::new(
    profile_id="alpha",
    revision=1,
    digest="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
  )
  let profile_b = try! @provider_contracts.ProfileRequirement::new(
    profile_id="beta",
    revision=2,
    digest="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
  )
  let first = try! @provider_contracts.ProviderManifest::new(
    provider_id="provider.order",
    manifest_id="manifest.order",
    revision=1,
    interface_version=1,
    profiles=[profile_a, profile_b],
    binding_ids=["b", "a"],
    runner_ids=["r2", "r1"],
    action_ids=["z", "a"],
  )
  let second = try! @provider_contracts.ProviderManifest::new(
    provider_id="provider.order",
    manifest_id="manifest.order",
    revision=1,
    interface_version=1,
    profiles=[profile_b, profile_a],
    binding_ids=["a", "b"],
    runner_ids=["r1", "r2"],
    action_ids=["a", "z"],
  )
  assert_eq(first.digest_hex(), second.digest_hex())
  let bindings = first.binding_ids()
  bindings.clear()
  assert_eq(first.binding_ids(), ["a", "b"])
}

///|
test "bundle rejects declared entries that composition does not consume" {
  let manifest = try! @provider_contracts.ProviderManifest::new(
    provider_id="provider.missing",
    manifest_id="manifest.missing",
    revision=1,
    interface_version=1,
    profiles=[],
    binding_ids=[],
    runner_ids=["unconsumed"],
    action_ids=[],
  )
  try
    @provider_contracts.ProviderBundle::new(
      manifest~,
      bindings=[],
      runners=[],
      actions=[],
    )
  catch {
    @provider_contracts.ProviderIdentityMismatch(_) => ()
    _ => fail("expected exact entry consumption rejection")
  } noraise {
    _ => fail("expected bundle rejection")
  }
}

///|
test "digest fields require lowercase SHA-256 syntax" {
  for
    digest in [
      "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA", "gggggggggggggggggggggggggggggggggggggggggggggggggggggggggggggggg",
      "abc",
    ] {
    try
      @provider_contracts.ProfileRequirement::new(
        profile_id="profile.invalid",
        revision=1,
        digest~,
      )
    catch {
      @provider_contracts.InvalidProviderManifest(_) => ()
      _ => fail("expected strict digest rejection")
    } noraise {
      _ => fail("expected strict digest rejection")
    }
  }
}

///|
test "bundle and catalog digest cover binding implementation shape" {
  let manifest = try! @provider_contracts.ProviderManifest::new(
    provider_id="provider.binding",
    manifest_id="manifest.binding",
    revision=1,
    interface_version=1,
    profiles=[],
    binding_ids=["binding"],
    runner_ids=[],
    action_ids=[],
  )
  let first = try! @provider_contracts.ProviderBundle::new(
    manifest~,
    bindings=[test_binding("register:1")],
    runners=[],
    actions=[],
  )
  let second = try! @provider_contracts.ProviderBundle::new(
    manifest~,
    bindings=[test_binding("register:2")],
    runners=[],
    actions=[],
  )
  assert_true(first.digest_hex() != second.digest_hex())
  let first_catalog = try! @provider_contracts.ProviderBundleCatalog::new([
    first,
  ])
  let second_catalog = try! @provider_contracts.ProviderBundleCatalog::new([
    second,
  ])
  assert_true(first_catalog.digest_hex() != second_catalog.digest_hex())
}

///|
test "bundle digest covers runner routes and commissioning effects" {
  let manifest = try! @provider_contracts.ProviderManifest::new(
    provider_id="provider.execution-shape",
    manifest_id="manifest.execution-shape",
    revision=1,
    interface_version=1,
    profiles=[],
    binding_ids=[],
    runner_ids=["cycle"],
    action_ids=["commission"],
  )
  let runner_a = test_runner_registration(
    manifest,
    test_route_with_backend("lockwire.a"),
  )
  let runner_b = test_runner_registration(
    manifest,
    test_route_with_backend("lockwire.b"),
  )
  let open_action = test_action_registration(manifest, [
    @activation.OpenExternalInterface,
  ])
  let transmit_action = test_action_registration(manifest, [
    @activation.TransmitExternalData,
  ])
  let route_changed = try! @provider_contracts.ProviderBundle::new(
    manifest~,
    bindings=[],
    runners=[runner_a],
    actions=[open_action],
  )
  let second_route = try! @provider_contracts.ProviderBundle::new(
    manifest~,
    bindings=[],
    runners=[runner_b],
    actions=[open_action],
  )
  let effect_changed = try! @provider_contracts.ProviderBundle::new(
    manifest~,
    bindings=[],
    runners=[runner_a],
    actions=[transmit_action],
  )
  assert_true(route_changed.digest_hex() != second_route.digest_hex())
  assert_true(route_changed.digest_hex() != effect_changed.digest_hex())
}

///|
test "fault route is a decorator over an explicit base backend" {
  try
    @provider_contracts.RunnerBackendRoute::new(
      project_backend_id="project.fault",
      project_mode=@model.Fault,
      target=@model.Wasm,
      lockwire_backend_id="lockwire.sim",
      lockwire_mode=@core.SimulationMode,
      fault_enabled=false,
    )
  catch {
    @provider_contracts.RunnerRouteMismatch(_) => ()
    _ => fail("expected fault decorator mismatch rejection")
  } noraise {
    _ => fail("expected fault decorator mismatch rejection")
  }
  ignore(
    try! @provider_contracts.RunnerBackendRoute::new(
      project_backend_id="project.fault",
      project_mode=@model.Fault,
      target=@model.Wasm,
      lockwire_backend_id="lockwire.sim",
      lockwire_mode=@core.SimulationMode,
      fault_enabled=true,
    ),
  )
}

///|
fn test_binding(
  address : String,
) -> @provider_contracts.ResolvedProviderBinding {
  try! @provider_contracts.ResolvedProviderBinding::new(
    contract_id=try! @contract.ContractId::new("fixture.value"),
    binding_id="binding",
    provider_id="provider.binding",
    medium_id="fixture",
    label="fixture.value",
    direction=@trace.RxDirection,
    producer=try! @protocol.role(name="device"),
    address~,
    codec="fixture.integer",
    value_source=@provider_contracts.BlobInteger,
  )
}

///|
fn test_runner_registration(
  manifest : @provider_contracts.ProviderManifest,
  route : @provider_contracts.RunnerBackendRoute,
) -> @provider_contracts.RunnerAdapterRegistration {
  try! @provider_contracts.RunnerAdapterRegistration::new(
    provider_id=manifest.provider_id().value(),
    manifest_id=manifest.manifest_id().value(),
    manifest_revision=manifest.revision(),
    manifest_digest=manifest.digest_hex(),
    runner_id="cycle",
    routes=[route],
    prepare_fn=fn(_configuration, _catalog) {
      @provider_contracts.RunnerWork::new(
        start_fn=fn() { () },
        poll_fn=fn() { false },
        stop_fn=() => {
          raise @provider_contracts.ProviderExecutionFailed("not executed")
        },
        cancel_fn=_reason => {
          raise @provider_contracts.ProviderExecutionFailed("not executed")
        },
        cleanup_fn=fn() { () },
      )
    },
  )
}

///|
fn test_action_registration(
  manifest : @provider_contracts.ProviderManifest,
  effects : Array[@activation.OperationEffect],
) -> @provider_contracts.CommissioningActionRegistration {
  try! @provider_contracts.CommissioningActionRegistration::new(
    provider_id=manifest.provider_id().value(),
    manifest_id=manifest.manifest_id().value(),
    manifest_revision=manifest.revision(),
    manifest_digest=manifest.digest_hex(),
    action_id="commission",
    effects~,
    routes=[test_route()],
    execute_fn=fn(_configuration, _catalog) {
      try! @provider_contracts.CommissioningWorkReceipt::new(
        summary="commission fixture",
        facts=[],
      )
    },
  )
}
