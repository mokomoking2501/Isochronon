///|
/// Live-transport plugin boundary.
///
/// `LiveTransport` and `LiveTransportKind` are **open** ADTs (`extenum`):
/// a backend plugin (Windows npcap, Linux raw socket, STM32/ThreadX ETH, ...)
/// adds its own variants in its own package via `extenum @live_transport.X += { ... }`
/// without editing this file. Because the variant set is open, every `match` on
/// an extenum carries a `_` wildcard; that wildcard is also where plugin
/// dispatch lives.
///
/// Behaviour is open too: each plugin registers partial handler closures
/// (the open-world analogue of a `match` arm) in its `init` block. A handler
/// returns `None` ("not my variant — let the next plugin try") or `Some(v)`.
/// The core never learns about a plugin's variants statically; it picks them
/// up at runtime through these handler chains.

///|
/// Open transport handle. Plugins add session-carrying cases, e.g.
/// `NpcapLink(NativeNpcapLinkSession)`. The protocol adapters hold this opaque
/// value and operate on it only through the `live_*` master functions below.
pub(all) extenum LiveTransport {
  NoTransport
}

///|
/// Open backend discriminator: names *which* backend to open. Plugins add
/// their own kind (e.g. `NpcapKind`, `Stm32EthKind`) so the CLI/tests can ask
/// for a backend by type-safe tag without the protocol layer importing it.
pub(all) extenum LiveTransportKind {
  NoKind
}

///|
/// Open live-transport error. Plugins may add their own error variants.
pub(all) suberror LiveTransportError {
  OpenFailed(String)
  IoFailed(String, Int, String)
  RecvTimeout
  NoHandler(String)
}

///|
/// Open request: which backend to open and with what raw-Ethernet parameters.
pub(all) struct LiveTransportOpen {
  kind : LiveTransportKind
  interface_name : String
  ethertype : Int
  promiscuous : Bool
  allow_live : Bool
  open_timeout_ms : Int
  snaplen : Int
}

///|
pub fn LiveTransportOpen::make(
  kind~ : LiveTransportKind,
  interface_name~ : String,
  ethertype? : Int = 0,
  promiscuous? : Bool = true,
  allow_live? : Bool = false,
  open_timeout_ms? : Int = 50,
  snaplen? : Int = 65_535,
) -> LiveTransportOpen {
  {
    kind,
    interface_name,
    ethertype,
    promiscuous,
    allow_live,
    open_timeout_ms,
    snaplen,
  }
}

// ─── handler registries ────────────────────────────────────────────────────
// Each plugin registers a partial handler. `None` means "not my variant".

///|
let open_handlers : Array[
  (LiveTransportOpen) -> LiveTransport? raise LiveTransportError,
] = []

///|
let send_handlers : Array[
  (LiveTransport, Bytes) -> Int? raise LiveTransportError,
] = []

///|
let receive_handlers : Array[
  (LiveTransport, Int) -> Bytes? raise LiveTransportError,
] = []

///|
let close_handlers : Array[(LiveTransport) -> Bool raise LiveTransportError] = []

///|
let local_mac_handlers : Array[(LiveTransport) -> Bytes?] = []

///|
let live_opened_handlers : Array[(LiveTransport) -> Bool?] = []

///|
let label_handlers : Array[(LiveTransportKind) -> String?] = []

///|
let now_millis_handlers : Array[() -> Int64?] = []

///|
pub fn register_live_transport_open(
  h : (LiveTransportOpen) -> LiveTransport? raise LiveTransportError,
) -> Unit {
  open_handlers.push(h)
}

///|
pub fn register_live_transport_send(
  h : (LiveTransport, Bytes) -> Int? raise LiveTransportError,
) -> Unit {
  send_handlers.push(h)
}

///|
pub fn register_live_transport_receive(
  h : (LiveTransport, Int) -> Bytes? raise LiveTransportError,
) -> Unit {
  receive_handlers.push(h)
}

///|
pub fn register_live_transport_close(
  h : (LiveTransport) -> Bool raise LiveTransportError,
) -> Unit {
  close_handlers.push(h)
}

///|
pub fn register_live_transport_local_mac(h : (LiveTransport) -> Bytes?) -> Unit {
  local_mac_handlers.push(h)
}

///|
pub fn register_live_transport_live_opened(
  h : (LiveTransport) -> Bool?,
) -> Unit {
  live_opened_handlers.push(h)
}

///|
pub fn register_live_transport_kind_label(
  h : (LiveTransportKind) -> String?,
) -> Unit {
  label_handlers.push(h)
}

///|
pub fn register_live_now_millis(h : () -> Int64?) -> Unit {
  now_millis_handlers.push(h)
}

// ─── master dispatch ──────────────────────────────────────────────────────

///|
/// Opens a transport by walking registered open-handlers in order. The first
/// handler that recognises `open.kind` returns `Some(handle)`; the rest return
/// `None`. Raises `OpenFailed` when no plugin claims the kind.
pub fn open_live_transport(
  open : LiveTransportOpen,
) -> LiveTransport raise LiveTransportError {
  for h in open_handlers {
    match h(open) {
      Some(t) => return t
      None => continue
    }
  }
  raise OpenFailed("no open handler for transport kind")
}

///|
pub fn live_send(
  t : LiveTransport,
  frame : Bytes,
) -> Int raise LiveTransportError {
  for h in send_handlers {
    match h(t, frame) {
      Some(n) => return n
      None => continue
    }
  }
  raise NoHandler("live_send")
}

///|
pub fn live_receive(
  t : LiveTransport,
  timeout_ms : Int,
) -> Bytes raise LiveTransportError {
  for h in receive_handlers {
    match h(t, timeout_ms) {
      Some(b) => return b
      None => continue
    }
  }
  raise NoHandler("live_receive")
}

///|
pub fn live_close(t : LiveTransport) -> Unit raise LiveTransportError {
  for h in close_handlers {
    if h(t) {
      return
    }
  }
  raise NoHandler("live_close")
}

///|
/// Returns the local MAC for the transport, or an empty `Bytes` when no plugin
/// recognises the handle (lenient: a missing MAC is not fatal).
pub fn live_local_mac(t : LiveTransport) -> Bytes {
  for h in local_mac_handlers {
    match h(t) {
      Some(b) => return b
      None => continue
    }
  }
  b""
}

///|
/// Returns whether the transport was opened against a live NIC, or `false`
/// when no plugin recognises the handle.
pub fn live_live_opened(t : LiveTransport) -> Bool {
  for h in live_opened_handlers {
    match h(t) {
      Some(b) => return b
      None => continue
    }
  }
  false
}

///|
/// Label for a transport kind, or `"external"` when no plugin recognises it.
pub fn live_transport_kind_label(kind : LiveTransportKind) -> String {
  for h in label_handlers {
    match h(kind) {
      Some(s) => return s
      None => continue
    }
  }
  match kind {
    NoKind => "none"
    _ => "external"
  }
}

///|
/// Monotonic millisecond clock provided by a live plugin, or `0L` when no
/// plugin is registered (the wasm-gc fallback: no live clock available).
pub fn live_now_millis() -> Int64 {
  for h in now_millis_handlers {
    match h() {
      Some(n) => return n
      None => continue
    }
  }
  0L
}

// ─── live clock + RT surface ──────────────────────────────────────────────
// Same registry pattern: a live backend plugin provides the highres/monotonic
// clock, sleep, and (Windows) RT-affinity surfaces. On wasm-gc no plugin
// registers, so these return benign defaults (0 / unsupported).

///|
let highres_handlers : Array[() -> Int64?] = []

///|
let sleep_handlers : Array[(Int64) -> Int?] = []

///|
let rt_supported_handlers : Array[() -> Int?] = []

///|
let rt_affinity_handlers : Array[(UInt, Int) -> Int?] = []

///|
pub fn register_live_highres_micros(h : () -> Int64?) -> Unit {
  highres_handlers.push(h)
}

///|
pub fn register_live_sleep_until(h : (Int64) -> Int?) -> Unit {
  sleep_handlers.push(h)
}

///|
pub fn register_live_win_rt_supported(h : () -> Int?) -> Unit {
  rt_supported_handlers.push(h)
}

///|
pub fn register_live_win_rt_set_affinity(h : (UInt, Int) -> Int?) -> Unit {
  rt_affinity_handlers.push(h)
}

///|
pub fn live_highres_micros() -> Int64 {
  for h in highres_handlers {
    match h() {
      Some(n) => return n
      None => continue
    }
  }
  0L
}

///|
pub fn live_sleep_until(deadline_micros : Int64) -> Int {
  for h in sleep_handlers {
    match h(deadline_micros) {
      Some(n) => return n
      None => continue
    }
  }
  -1
}

///|
pub fn live_win_rt_supported() -> Int {
  for h in rt_supported_handlers {
    match h() {
      Some(n) => return n
      None => continue
    }
  }
  0
}

///|
pub fn live_win_rt_set_affinity(mask : UInt, priority : Int) -> Int {
  for h in rt_affinity_handlers {
    match h(mask, priority) {
      Some(n) => return n
      None => continue
    }
  }
  -1
}
