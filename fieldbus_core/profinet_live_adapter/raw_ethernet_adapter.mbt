///|
/// PROFINET transitional adapter consuming the terminal Lockwire lease seam.
///
/// The protocol package still owns DCP frame encoding/decoding. Lockwire only
/// owns the selected native registration, buffer lifecycle, fault layer and
/// RunTrace. Provider ownership moves out of `fieldbus_core` in AR5.

///|
pub struct ProfinetLockwireRawEthernetAdapter {
  priv session : @runtime.LinkSession
  priv interface_name_value : String
  priv backend_label : String
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::open(
  kind : @native.NativeLinkSessionKind,
  interface_name : String,
  allow_live? : Bool = false,
  open_timeout_ms? : Int = 50,
  snaplen? : Int = 65_535,
) -> ProfinetLockwireRawEthernetAdapter raise @runtime.BackendError {
  let base = @native.native_link_session_config(kind)
  let native_config : @native.NativeLinkSessionConfig = {
    ..base,
    interface_name,
    ethertype: @dcp.ether_type_profinet,
    promiscuous: true,
    allow_live_open: allow_live,
    open_timeout_ms,
    snaplen,
  }
  let registration = @native.native_backend_registration(native_config)
  let catalog = @runtime.BackendCatalog::new([registration])
  let plan = @fault.FaultPlan::new(seed=0)
  let configuration = @runtime.RunConfiguration::new(
    session_id="profinet-live-adapter",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=allow_live,
  )
  let session = @runtime.LinkSession::prepare(configuration, catalog)
  session.open()
  { session, interface_name_value: interface_name, backend_label: kind.label() }
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::backend(
  self : ProfinetLockwireRawEthernetAdapter,
) -> String {
  self.backend_label
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::interface_name(
  self : ProfinetLockwireRawEthernetAdapter,
) -> String {
  self.interface_name_value
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::local_mac(
  _self : ProfinetLockwireRawEthernetAdapter,
) -> Bytes {
  profinet_default_local_mac()
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::live_opened(
  self : ProfinetLockwireRawEthernetAdapter,
) -> Bool {
  self.session.state() == @runtime.SessionRunning
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::send_ethernet(
  self : ProfinetLockwireRawEthernetAdapter,
  frame : Bytes,
) -> Int raise @runtime.BackendError {
  let lease = self.session.acquire_tx(frame.length())
  lease.write(frame)
  self.session.submit_tx(lease)
  frame.length()
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::receive_ethernet(
  self : ProfinetLockwireRawEthernetAdapter,
  timeout_ms? : Int = 50,
) -> Bytes raise @runtime.BackendError {
  ignore(timeout_ms)
  guard self.session.poll_rx() is Some(lease) else {
    raise @runtime.DriverFailure("receive timeout")
  }
  let payload = lease.read()
  self.session.release_rx(lease)
  payload
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::close(
  self : ProfinetLockwireRawEthernetAdapter,
) -> Unit raise @runtime.BackendError {
  ignore(self.session.finish())
}

///|
fn profinet_default_local_mac() -> Bytes {
  [0x02, 0x4c, 0x57, 0x00, 0x00, 0x01]
}

///|
fn adapter_local_mac_address(
  adapter : ProfinetLockwireRawEthernetAdapter,
) -> @frame.MacAddress {
  let mac = adapter.local_mac()
  if mac.length() == 6 {
    try @frame.MacAddress::new(mac) catch {
      _ => default_local_mac_address()
    } noraise {
      addr => addr
    }
  } else {
    default_local_mac_address()
  }
}

///|
fn default_local_mac_address() -> @frame.MacAddress {
  try @frame.MacAddress::new(profinet_default_local_mac()) catch {
    _ => @frame.MacAddress::broadcast()
  } noraise {
    addr => addr
  }
}
