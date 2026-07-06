///|
/// PROFINET raw-Ethernet adapter bridging profinet_master protocol frames to a
/// lockwire native link session. Owns the live NIC handle and local MAC; the
/// protocol stack stays in profinet_master and only emits/decodes bytes.
///
/// `allow_live_open=false` (the default) makes every open path raise, so the
/// wasm-gc fallback proves the no-live contract without touching a NIC.
pub(all) enum ProfinetLiveBackend {
  ProfinetBackendNpcap
  ProfinetBackendRawSocket
} derive(Eq, Debug)

///|
pub fn ProfinetLiveBackend::label(self : ProfinetLiveBackend) -> String {
  match self {
    ProfinetBackendNpcap => "npcap"
    ProfinetBackendRawSocket => "raw-socket"
  }
}

///|
pub(all) struct ProfinetLockwireRawEthernetAdapter {
  backend : ProfinetLiveBackend
  interface_name : String
  npcap_session : @native.NativeNpcapLinkSession?
  raw_session : @native.NativeRawSocketLinkSession?
  local_mac : Bytes
  live_opened : Bool
} derive(Debug)

///|
/// Builds a session config with the PROFINET ethertype and promiscuous capture.
fn profinet_raw_session_config(
  backend : ProfinetLiveBackend,
  interface_name : String,
  allow_live : Bool,
) -> @native.NativeLinkSessionConfig {
  let kind = match backend {
    ProfinetBackendNpcap => @native.NativeSessionNpcap
    ProfinetBackendRawSocket => @native.NativeSessionRawSocket
  }
  let base = @native.native_link_session_config(kind)
  {
    ..base,
    interface_name,
    ethertype: @dcp.ether_type_profinet,
    promiscuous: true,
    allow_live_open: allow_live,
  }
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::open_windows_npcap(
  interface_name : String,
  allow_live? : Bool = false,
  open_timeout_ms? : Int = 50,
  snaplen? : Int = 65_535,
) -> ProfinetLockwireRawEthernetAdapter raise @native.NativeLinkError {
  let base = profinet_raw_session_config(
    ProfinetBackendNpcap,
    interface_name,
    allow_live,
  )
  let config = { ..base, open_timeout_ms, snaplen }
  let session = @native.NativeNpcapLinkSession::open(config)
  let mac = @native.native_npcap_local_mac(interface_name)
  {
    backend: ProfinetBackendNpcap,
    interface_name,
    npcap_session: Some(session),
    raw_session: None,
    local_mac: if mac.length() == 6 {
      mac
    } else {
      profinet_default_local_mac()
    },
    live_opened: allow_live,
  }
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::open_linux_raw_socket(
  interface_name : String,
  allow_live? : Bool = false,
  open_timeout_ms? : Int = 50,
) -> ProfinetLockwireRawEthernetAdapter raise @native.NativeLinkError {
  let base = profinet_raw_session_config(
    ProfinetBackendRawSocket,
    interface_name,
    allow_live,
  )
  let config = { ..base, open_timeout_ms, }
  let session = @native.NativeRawSocketLinkSession::open(config)
  let mac = @native.native_raw_socket_local_mac(interface_name)
  {
    backend: ProfinetBackendRawSocket,
    interface_name,
    npcap_session: None,
    raw_session: Some(session),
    local_mac: if mac.length() == 6 {
      mac
    } else {
      profinet_default_local_mac()
    },
    live_opened: allow_live,
  }
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::local_mac(
  self : ProfinetLockwireRawEthernetAdapter,
) -> Bytes {
  self.local_mac
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::live_opened(
  self : ProfinetLockwireRawEthernetAdapter,
) -> Bool {
  self.live_opened
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::send_ethernet(
  self : ProfinetLockwireRawEthernetAdapter,
  frame : Bytes,
) -> Int raise @native.NativeLinkError {
  match self.npcap_session {
    Some(session) => session.send_frame(frame)
    None =>
      match self.raw_session {
        Some(session) => session.send_frame(frame)
        None =>
          raise @native.NativeLinkError::SystemError(
            "profinet_send", -1, "no live session",
          )
      }
  }
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::receive_ethernet(
  self : ProfinetLockwireRawEthernetAdapter,
  timeout_ms? : Int = 50,
) -> Bytes raise @native.NativeLinkError {
  match self.npcap_session {
    Some(session) => session.receive_frame(timeout_ms~)
    None =>
      match self.raw_session {
        Some(session) => session.receive_frame(timeout_ms~)
        None =>
          raise @native.NativeLinkError::SystemError(
            "profinet_receive", -1, "no live session",
          )
      }
  }
}

///|
pub fn ProfinetLockwireRawEthernetAdapter::close(
  self : ProfinetLockwireRawEthernetAdapter,
) -> Unit raise @native.NativeLinkError {
  match self.npcap_session {
    Some(session) => session.close()
    None =>
      match self.raw_session {
        Some(session) => session.close()
        None => ()
      }
  }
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
