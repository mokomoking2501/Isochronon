///|
/// PROFINET raw-Ethernet adapter bridging profinet_master protocol frames to a
/// **pluggable** live transport. The adapter holds an opaque
/// `@live.LiveTransport` handle (an open extenum) and operates on it only
/// through the master `live_*` functions in `mokomoking2501/lockwire/live_transport`.
///
/// It never imports `mokomoking2501/lockwire/driver/native`: the concrete backend
/// (Windows npcap, Linux raw socket, STM32/ThreadX ETH, ...) is selected by the
/// caller passing a `LiveTransportKind` tag and is dispatched at runtime by the
/// handler chain the backend plugin registered in its `init`. This is the
/// extenum plugin boundary — see `lockwire/live_transport`.
///
/// `allow_live=false` (default) makes the open path raise on wasm-gc (no live
/// backend linked), proving the no-live contract without touching a NIC.

///|
/// Live PROFINET raw-Ethernet adapter. `transport` is the opaque backend
/// handle; `backend_label` is the kind label captured at open time for reports.
pub(all) struct ProfinetLockwireRawEthernetAdapter {
  transport : @live.LiveTransport
  interface_name : String
  backend_label : String
}

///|
/// Opens a PROFINET raw-Ethernet adapter for the given transport `kind`. The
/// caller (CLI / composition root) picks the backend by passing the extenum
/// kind tag (e.g. `@native.NpcapKind`); this package stays backend-agnostic.
pub fn ProfinetLockwireRawEthernetAdapter::open(
  kind : @live.LiveTransportKind,
  interface_name : String,
  allow_live? : Bool = false,
  open_timeout_ms? : Int = 50,
  snaplen? : Int = 65_535,
) -> ProfinetLockwireRawEthernetAdapter raise @live.LiveTransportError {
  let open = @live.LiveTransportOpen::make(
    kind~,
    interface_name~,
    ethertype=@dcp.ether_type_profinet,
    promiscuous=true,
    allow_live~,
    open_timeout_ms~,
    snaplen~,
  )
  let transport = @live.open_live_transport(open)
  {
    transport,
    interface_name,
    backend_label: @live.live_transport_kind_label(kind),
  }
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::transport(
  self : ProfinetLockwireRawEthernetAdapter,
) -> @live.LiveTransport {
  self.transport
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
  self.interface_name
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::local_mac(
  self : ProfinetLockwireRawEthernetAdapter,
) -> Bytes {
  @live.live_local_mac(self.transport)
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::live_opened(
  self : ProfinetLockwireRawEthernetAdapter,
) -> Bool {
  @live.live_live_opened(self.transport)
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::send_ethernet(
  self : ProfinetLockwireRawEthernetAdapter,
  frame : Bytes,
) -> Int raise @live.LiveTransportError {
  @live.live_send(self.transport, frame)
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::receive_ethernet(
  self : ProfinetLockwireRawEthernetAdapter,
  timeout_ms? : Int = 50,
) -> Bytes raise @live.LiveTransportError {
  @live.live_receive(self.transport, timeout_ms)
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::close(
  self : ProfinetLockwireRawEthernetAdapter,
) -> Unit raise @live.LiveTransportError {
  @live.live_close(self.transport)
}

///|
fn profinet_default_local_mac() -> Bytes {
  [0x02, 0x4c, 0x57, 0x00, 0x00, 0x01]
}

///|
/// Builds a @frame.MacAddress from the adapter local MAC, falling back to a
/// placeholder when the adapter could not read it (non-Windows fallback path).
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
