///|
pub fn package_id() -> String {
  "provider_profinet"
}

///|
pub let profinet_provider_id : String = "provider.profinet"

///|
pub let profinet_manifest_id : String = "profinet.offline.typed"

///|
pub let profinet_runner_id : String = "profinet.offline-cycle"

///|
pub fn profinet_provider_manifest() -> @provider_contracts.ProviderManifest {
  let binding_ids = @trace_bridge.profinet_offline_bindings().map(binding => {
    binding.binding_id()
  })
  try! @provider_contracts.ProviderManifest::new(
    provider_id=profinet_provider_id,
    manifest_id=profinet_manifest_id,
    revision=1,
    interface_version=1,
    profiles=[],
    binding_ids~,
    runner_ids=[profinet_runner_id],
    action_ids=[],
  )
}

///|
pub fn profinet_runner_routes() -> Array[@provider_contracts.RunnerBackendRoute] {
  [
    try! @provider_contracts.RunnerBackendRoute::new(
      project_backend_id="composition.sim",
      project_mode=@model.Simulation,
      target=@model.Wasm,
      lockwire_backend_id="composition.sim",
      lockwire_mode=@core.SimulationMode,
      fault_enabled=false,
    ),
    try! @provider_contracts.RunnerBackendRoute::new(
      project_backend_id="composition.replay",
      project_mode=@model.Replay,
      target=@model.Wasm,
      lockwire_backend_id="composition.replay",
      lockwire_mode=@core.ReplayMode,
      fault_enabled=false,
    ),
    try! @provider_contracts.RunnerBackendRoute::new(
      project_backend_id="composition.fault",
      project_mode=@model.Fault,
      target=@model.Wasm,
      lockwire_backend_id="composition.fault",
      lockwire_mode=@core.SimulationMode,
      fault_enabled=true,
    ),
    try! @provider_contracts.RunnerBackendRoute::new(
      project_backend_id="composition.native-contract",
      project_mode=@model.Native,
      target=@model.NativeHost,
      lockwire_backend_id="composition.native-contract",
      lockwire_mode=@core.NativeMode,
      fault_enabled=false,
    ),
  ]
}

///|
pub fn profinet_runner_registration() -> @provider_contracts.RunnerAdapterRegistration {
  let manifest = profinet_provider_manifest()
  try! @provider_contracts.RunnerAdapterRegistration::new(
    provider_id=profinet_provider_id,
    manifest_id=profinet_manifest_id,
    manifest_revision=manifest.revision(),
    manifest_digest=manifest.digest_hex(),
    runner_id=profinet_runner_id,
    routes=profinet_runner_routes(),
    prepare_fn=prepare_profinet_cycle,
  )
}

///|
pub fn profinet_provider_bundle() -> @provider_contracts.ProviderBundle {
  try! @provider_contracts.ProviderBundle::new(
    manifest=profinet_provider_manifest(),
    bindings=@trace_bridge.profinet_offline_bindings(),
    runners=[profinet_runner_registration()],
    actions=[],
  )
}

///|
fn prepare_profinet_cycle(
  configuration : @runtime.RunConfiguration,
  catalog : @runtime.BackendCatalog,
) -> @provider_contracts.RunnerWork raise @provider_contracts.ProviderCompositionError {
  let session = @runtime.LinkSession::prepare(configuration, catalog) catch {
    error => raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
  }
  let scenario = @simulation.fixture_io_cyclic()
  let cursor = [0]
  @provider_contracts.RunnerWork::new(
    start_fn=() => {
      session.open() catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
    },
    poll_fn=() => {
      if cursor[0] >= scenario.steps.length() {
        return false
      }
      let step = scenario.steps[cursor[0]]
      let payload = Bytes::from_array(
        step.payload.map(value => value.to_byte()),
      )
      let tx = session.acquire_tx(payload.length()) catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
      tx.write(payload) catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
      session.submit_tx(tx) catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
      let polled = session.poll_rx(
        deadline=session.now().add(@core.Duration::from_ns(1_000_000L)),
      ) catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
      guard polled is Some(rx) else {
        raise @provider_contracts.ProviderExecutionFailed(
          "offline PROFINET backend returned no fixture frame",
        )
      }
      ignore(rx.read()) catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
      session.release_rx(rx) catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
      cursor[0] += 1
      cursor[0] < scenario.steps.length()
    },
    stop_fn=() => {
      session.finish() catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
    },
    cancel_fn=reason => {
      session.abort(reason) catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
    },
    cleanup_fn=() => {
      if session.state() != @runtime.SessionTerminal {
        ignore(session.abort("runner-cleanup")) catch {
          error =>
            raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
        }
      }
    },
  )
}
