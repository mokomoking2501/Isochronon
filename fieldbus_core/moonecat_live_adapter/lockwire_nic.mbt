///|
/// EtherCAT ethertype (0x88A4).
let ether_type_ethercat : Int = 0x88A4

///|
/// Lockwire-backed NIC implementing MoonECAT @hal.Nic trait.
/// Sends/receives raw EtherCAT frames through a pluggable live transport
/// (@live.LiveTransport). The NIC holds an opaque transport handle and
/// operates on it only through the master live_* functions in
/// mokomoking2501/lockwire/live_transport. It never imports
/// mokomoking2501/lockwire/driver/native: the concrete backend (Windows npcap, Linux
/// raw socket, STM32/ThreadX ETH, ...) is selected by the caller passing a
/// LiveTransportKind tag and dispatched at runtime by the handler chain the
/// backend plugin registered in its init. This is the extenum plugin
/// boundary -- see lockwire/live_transport.
///
/// allow_live=false (default) makes the open path raise on wasm-gc (no live
/// backend linked), proving the no-live contract without touching a NIC.
pub struct LockwireNic {
  transport : @live.LiveTransport
  interface_name : String
  backend_label : String
}

///|
/// Opens a LockwireNic for the given transport kind. The caller (CLI /
/// composition root) picks the backend by passing the extenum kind tag
/// (e.g. @native.NpcapKind); this package stays backend-agnostic.
pub fn LockwireNic::open_with_backend(
  kind : @live.LiveTransportKind,
  interface_name : String,
  allow_live? : Bool = false,
) -> LockwireNic raise @hal.EcError {
  if interface_name == "" {
    raise @hal.EcError::ConfigMismatch(
      "EtherCAT live backend requires --iface <interface>",
    )
  }
  let open = @live.LiveTransportOpen::make(
    kind~,
    interface_name~,
    ethertype=ether_type_ethercat,
    promiscuous=true,
    allow_live~,
    open_timeout_ms=50,
    snaplen=65_535,
  )
  let transport = @live.open_live_transport(open) catch {
    _ => raise @hal.EcError::LinkDown
  }
  {
    transport,
    interface_name,
    backend_label: @live.live_transport_kind_label(kind),
  }
}

///|
pub fn LockwireNic::local_mac(self : LockwireNic) -> Bytes {
  @live.live_local_mac(self.transport)
}

///|
pub fn LockwireNic::live_opened(self : LockwireNic) -> Bool {
  @live.live_live_opened(self.transport)
}

///|
/// @hal.Nic trait implementation bridging to the lockwire live transport.
pub impl @hal.Nic for LockwireNic with fn open_(name) {
  ignore(name)
  raise @hal.EcError::ConfigMismatch(
    "LockwireNic requires open_with_backend(kind, interface_name, allow_live?)",
  )
}

///|
pub impl @hal.Nic for LockwireNic with fn send(self, data) {
  @live.live_send(self.transport, data) catch {
    _ => raise @hal.EcError::SendFailed("lockwire transport send failed")
  }
}

///|
pub impl @hal.Nic for LockwireNic with fn recv(self, timeout~) {
  let timeout_ms = ethercat_duration_to_ms(timeout)
  @live.live_receive(self.transport, timeout_ms) catch {
    _ => raise @hal.EcError::RecvTimeout
  }
}

///|
pub impl @hal.Nic for LockwireNic with fn close(self) {
  @live.live_close(self.transport) catch {
    _ => ()
  }
}

///|
/// Converts a MoonECAT @hal.Duration (nanoseconds) to milliseconds for the
/// live transport receive timeout.
fn ethercat_duration_to_ms(timeout : @hal.Duration) -> Int {
  match timeout {
    @hal.Duration::Duration(ns) =>
      if ns <= 0L {
        50
      } else {
        (ns / 1_000_000L).to_int()
      }
  }
}
