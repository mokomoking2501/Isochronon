///|
pub fn package_id() -> String {
  "provider_moonecat"
}

///|
pub let moonecat_provider_id : String = "provider.moonecat"

///|
pub let moonecat_manifest_id : String = "moonecat.typed"

///|
pub let moonecat_runner_id : String = "moonecat.cycle"

///|
pub let moonecat_count_slaves_action_id : String = "moonecat.count-slaves"

///|
pub fn moonecat_provider_manifest() -> @provider_contracts.ProviderManifest {
  let profile = @profile_cia402.cia402_profile_manifest()
  let binding_ids = @cia402.moonecat_cia402_bindings().map(binding => {
    binding.binding_id()
  })
  try! @provider_contracts.ProviderManifest::new(
    provider_id=moonecat_provider_id,
    manifest_id=moonecat_manifest_id,
    revision=1,
    interface_version=1,
    profiles=[
      try! @provider_contracts.ProfileRequirement::new(
        profile_id=profile.profile_id(),
        revision=profile.revision(),
        digest=profile.digest_hex(),
      ),
    ],
    binding_ids~,
    runner_ids=[moonecat_runner_id],
    action_ids=[moonecat_count_slaves_action_id],
  )
}

///|
pub fn moonecat_runner_routes() -> Array[@provider_contracts.RunnerBackendRoute] {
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
pub fn moonecat_runner_registration() -> @provider_contracts.RunnerAdapterRegistration {
  let manifest = moonecat_provider_manifest()
  try! @provider_contracts.RunnerAdapterRegistration::new(
    provider_id=moonecat_provider_id,
    manifest_id=moonecat_manifest_id,
    manifest_revision=manifest.revision(),
    manifest_digest=manifest.digest_hex(),
    runner_id=moonecat_runner_id,
    routes=moonecat_runner_routes(),
    prepare_fn=prepare_moonecat_cycle,
  )
}

///|
pub fn moonecat_count_slaves_registration() -> @provider_contracts.CommissioningActionRegistration {
  let manifest = moonecat_provider_manifest()
  try! @provider_contracts.CommissioningActionRegistration::new(
    provider_id=moonecat_provider_id,
    manifest_id=moonecat_manifest_id,
    manifest_revision=manifest.revision(),
    manifest_digest=manifest.digest_hex(),
    action_id=moonecat_count_slaves_action_id,
    effects=[
      @activation.OpenExternalInterface,
      @activation.TransmitExternalData,
      @activation.MutateVolatileExternalState,
    ],
    routes=moonecat_runner_routes(),
    execute_fn=execute_count_slaves,
  )
}

///|
pub fn moonecat_provider_bundle() -> @provider_contracts.ProviderBundle {
  try! @provider_contracts.ProviderBundle::new(
    manifest=moonecat_provider_manifest(),
    bindings=@cia402.moonecat_cia402_bindings(),
    runners=[moonecat_runner_registration()],
    actions=[moonecat_count_slaves_registration()],
  )
}

///|
priv struct LinkSessionNic {
  session : @runtime.LinkSession
}

///|
impl @hal.Nic for LinkSessionNic with fn open_(_name) {
  raise @hal.EcError::NotSupported(
    "LinkSessionNic requires an immutable prepared LinkSession",
  )
}

///|
impl @hal.Nic for LinkSessionNic with fn send(self, data) {
  let lease = self.session.acquire_tx(data.length()) catch {
    error => raise @hal.EcError::SendFailed("\{Repr(error)}")
  }
  lease.write(data) catch {
    error => raise @hal.EcError::SendFailed("\{Repr(error)}")
  }
  self.session.submit_tx(lease) catch {
    error => raise @hal.EcError::SendFailed("\{Repr(error)}")
  }
  data.length()
}

///|
impl @hal.Nic for LinkSessionNic with fn recv(self, timeout~) {
  let timeout_ns = match timeout {
    @hal.Duration(value) => value
  }
  let lease = self.session.poll_rx(
    deadline=self.session.now().add(@core.Duration::from_ns(timeout_ns)),
  ) catch {
    error => raise @hal.EcError::RecvFailed("\{Repr(error)}")
  }
  guard lease is Some(value) else { raise @hal.EcError::RecvTimeout }
  let payload = value.read() catch {
    error => raise @hal.EcError::RecvFailed("\{Repr(error)}")
  }
  self.session.release_rx(value) catch {
    error => raise @hal.EcError::RecvFailed("\{Repr(error)}")
  }
  payload
}

///|
impl @hal.Nic for LinkSessionNic with fn close(_self) {
  ()
}

///|
fn prepare_moonecat_cycle(
  configuration : @runtime.RunConfiguration,
  catalog : @runtime.BackendCatalog,
) -> @provider_contracts.RunnerWork raise @provider_contracts.ProviderCompositionError {
  let session = @runtime.LinkSession::prepare(configuration, catalog) catch {
    error => raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
  }
  let nic : LinkSessionNic = { session, }
  let polled = [false]
  @provider_contracts.RunnerWork::new(
    start_fn=() => {
      session.open() catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
    },
    poll_fn=() => {
      if polled[0] {
        return false
      }
      ignore(
        @protocol.read_register_fp(
          nic,
          1U,
          @protocol.reg_type,
          1,
          @hal.Duration(1_000_000L),
        ),
      ) catch {
        error =>
          raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
      }
      polled[0] = true
      false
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

///|
pub(all) struct MoonEcatCountSlavesResult {
  slave_count : Int
  trace : @trace.RunTraceArtifact
}

///|
fn count_slaves_with_configuration(
  configuration : @runtime.RunConfiguration,
  catalog : @runtime.BackendCatalog,
) -> MoonEcatCountSlavesResult raise @provider_contracts.ProviderCompositionError {
  let session = @runtime.LinkSession::prepare(configuration, catalog) catch {
    error => raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
  }
  session.open() catch {
    error => raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
  }
  let nic : LinkSessionNic = { session, }
  let slave_count = @protocol.count_slaves(nic, @hal.Duration(1_000_000L)) catch {
    error => {
      ignore(session.abort("count-slaves-failed")) catch {
        _ => ()
      }
      raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
    }
  }
  let trace = session.finish() catch {
    error => raise @provider_contracts.ProviderExecutionFailed("\{Repr(error)}")
  }
  { slave_count, trace }
}

///|
fn execute_count_slaves(
  configuration : @runtime.RunConfiguration,
  catalog : @runtime.BackendCatalog,
) -> @provider_contracts.CommissioningWorkReceipt raise @provider_contracts.ProviderCompositionError {
  let result = count_slaves_with_configuration(configuration, catalog)
  @provider_contracts.CommissioningWorkReceipt::new(
    summary="MoonECAT slave count completed",
    facts=["slave_count=" + result.slave_count.to_string()],
    trace=result.trace,
  )
}
