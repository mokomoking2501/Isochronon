///|
let ether_type_ethercat : Int = 0x88A4

///|
/// Transitional MoonECAT NIC adapter consuming Lockwire's terminal lease seam.
pub struct LockwireNic {
  priv session : @runtime.LinkSession
  priv interface_name_value : String
  priv backend_label : String
}

///|
pub fn LockwireNic::open_with_backend(
  kind : @native.NativeLinkSessionKind,
  interface_name : String,
  allow_live? : Bool = false,
) -> LockwireNic raise @hal.EcError {
  if interface_name == "" {
    raise @hal.EcError::ConfigMismatch(
      "EtherCAT live backend requires --iface <interface>",
    )
  }
  let base = @native.native_link_session_config(kind)
  let native_config : @native.NativeLinkSessionConfig = {
    ..base,
    interface_name,
    ethertype: ether_type_ethercat,
    promiscuous: true,
    allow_live_open: allow_live,
  }
  let registration = @native.native_backend_registration(native_config) catch {
    _ => raise @hal.EcError::LinkDown
  }
  let catalog = @runtime.BackendCatalog::new([registration]) catch {
    _ => raise @hal.EcError::LinkDown
  }
  let plan = @fault.FaultPlan::new(seed=0)
  let configuration = @runtime.RunConfiguration::new(
    session_id="moonecat-live-adapter",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=allow_live,
  ) catch {
    _ => raise @hal.EcError::LinkDown
  }
  let session = @runtime.LinkSession::prepare(configuration, catalog) catch {
    _ => raise @hal.EcError::LinkDown
  }
  session.open() catch {
    _ => raise @hal.EcError::LinkDown
  }
  { session, interface_name_value: interface_name, backend_label: kind.label() }
}

///|
pub fn LockwireNic::local_mac(_self : LockwireNic) -> Bytes {
  [0x02, 0x4c, 0x57, 0x00, 0x00, 0x02]
}

///|
pub fn LockwireNic::live_opened(self : LockwireNic) -> Bool {
  self.session.state() == @runtime.SessionRunning
}

///|
pub fn LockwireNic::backend(self : LockwireNic) -> String {
  self.backend_label
}

///|
pub fn LockwireNic::interface_name(self : LockwireNic) -> String {
  self.interface_name_value
}

///|
pub impl @hal.Nic for LockwireNic with fn open_(name) {
  ignore(name)
  raise @hal.EcError::ConfigMismatch(
    "LockwireNic requires open_with_backend(kind, interface_name, allow_live?)",
  )
}

///|
pub impl @hal.Nic for LockwireNic with fn send(self, data) {
  let lease = self.session.acquire_tx(data.length()) catch {
    _ => raise @hal.EcError::SendFailed("lockwire TX lease failed")
  }
  lease.write(data) catch {
    _ => raise @hal.EcError::SendFailed("lockwire TX write failed")
  }
  self.session.submit_tx(lease) catch {
    _ => raise @hal.EcError::SendFailed("lockwire TX submit failed")
  }
  data.length()
}

///|
pub impl @hal.Nic for LockwireNic with fn recv(self, timeout~) {
  ignore(timeout)
  let polled = self.session.poll_rx() catch {
    _ => raise @hal.EcError::RecvFailed("lockwire RX poll failed")
  }
  guard polled is Some(lease) else { raise @hal.EcError::RecvTimeout }
  let payload = lease.read() catch {
    _ => raise @hal.EcError::RecvFailed("lockwire RX read failed")
  }
  self.session.release_rx(lease) catch {
    _ => raise @hal.EcError::RecvFailed("lockwire RX release failed")
  }
  payload
}

///|
pub impl @hal.Nic for LockwireNic with fn close(self) {
  ignore(self.session.finish()) catch {
    _ => ()
  }
}
