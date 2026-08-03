///|
pub fn package_id() -> String {
  "lockwire/driver/embedded"
}

///|
/// Target-owned embedded facilities supplied by the board composition root.
///
/// AR2 defines the explicit registration boundary only. No host mock,
/// unsupported fallback, ThreadX claim, or board evidence is embedded here.
pub struct EmbeddedBackendFacilities {
  priv construct_fn : (Int64, @runtime.ResolvedBackendBinding) -> @runtime.BackendDriver raise @runtime.BackendError
}

///|
pub fn EmbeddedBackendFacilities::new(
  construct_fn~ : (Int64, @runtime.ResolvedBackendBinding) -> @runtime.BackendDriver raise @runtime.BackendError,
) -> EmbeddedBackendFacilities {
  { construct_fn, }
}

///|
pub fn embedded_backend_registration(
  id~ : @runtime.BackendId,
  clock_domain~ : @clock.DomainId,
  max_frame_octets~ : Int,
  facilities~ : EmbeddedBackendFacilities,
) -> @runtime.BackendRegistration raise @runtime.BackendError {
  @runtime.BackendRegistration::new(
    id~,
    interface_version=1,
    mode=@core.NativeMode,
    clock_domain~,
    capabilities=@runtime.BackendCapabilities::new(
      max_frame_octets~,
      max_tx_leases=32,
      max_rx_leases=32,
      minimum_wire_octets=0,
      copy_capability=@runtime.PoolBacked,
      deterministic=false,
      live_io=true,
    ),
    construct_fn=facilities.construct_fn,
  )
}
