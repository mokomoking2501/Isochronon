///|
/// STM32 / ThreadX embedded live-transport backend.
///
/// Extends the open `LiveTransport`/`LiveTransportKind` extenums declared in
/// `mokomoking2501/lockwire/live_transport` with an STM32 ETH link-port backend, and
/// registers transport handler chains (in `init`) so the protocol adapters can
/// open/send/receive/close through the master `live_*` functions without ever
/// importing this package. This mirrors the native plugin
/// (`lockwire/driver/native/live_transport_plugin.mbt`) pattern: `+=` adds
/// variants, `init` adds behaviour.
///
/// On the host (native / wasm-gc) the handlers are MoonBit mocks so the extenum
/// dispatch is exercised in `moon test`. On real STM32 hardware the C stubs
/// under `c/` (compiled by an external arm-none-eabi-gcc / ThreadX build) would
/// back the same symbols; board-level bring-up is deferred to L2D. This package
/// therefore carries no `native-stub` in its `moon.pkg` — the C sources are
/// reference evidence for the cross-compile plan, not a host build input.

///|
/// Backend discriminator: ask for the STM32 ETH link-port backend.
pub(all) extenum @live.LiveTransportKind += {
  Stm32EthKind
}

///|
/// Host handle carrying the local MAC and live-opened flag captured at open
/// time. On hardware this would wrap a STM32 ETH DMA descriptor; on host it is
/// a MoonBit mock.
pub(all) extenum @live.LiveTransport += {
  Stm32EthLink(Bytes, Bool)
}

///|
fn stm32_kind_label(kind : @live.LiveTransportKind) -> String? {
  match kind {
    Stm32EthKind => Some("stm32-eth")
    _ => None
  }
}

///|
fn stm32_open(
  open : @live.LiveTransportOpen,
) -> @live.LiveTransport? raise @live.LiveTransportError {
  match open.kind {
    Stm32EthKind => {
      if !open.allow_live {
        raise @live.LiveTransportError::OpenFailed(
          "stm32-eth backend requires allow_live=true (board-level, deferred)",
        )
      }
      // Host mock: a locally-administered MAC. On hardware this is read from the
      // STM32 ETH MAC address registers (MACHR0/MACLR0).
      let mac = b"\x02\x00\x00\x00\x00\x01"
      Some(Stm32EthLink(mac, true))
    }
    _ => None
  }
}

///|
fn stm32_send(
  t : @live.LiveTransport,
  frame : Bytes,
) -> Int? raise @live.LiveTransportError {
  match t {
    Stm32EthLink(_, _) => {
      // Host mock: report the frame length as bytes "transmitted". On hardware
      // this would DMA the frame via the ETH descriptor ring. An empty frame is
      // rejected, exercising the raise path so the handler's `raise` effect is
      // not dead.
      if frame.length() == 0 {
        raise @live.LiveTransportError::IoFailed("send", -1, "empty frame")
      }
      Some(frame.length())
    }
    _ => None
  }
}

///|
fn stm32_receive(
  t : @live.LiveTransport,
  timeout_ms : Int,
) -> Bytes? raise @live.LiveTransportError {
  match t {
    Stm32EthLink(_, _) => {
      // Host mock: no frame available, surface as RecvTimeout. On hardware this
      // would poll the ETH RX descriptor ring for `timeout_ms`.
      ignore(timeout_ms)
      raise @live.LiveTransportError::RecvTimeout
    }
    _ => None
  }
}

///|
#warnings("-unused_error_type")
fn stm32_close(t : @live.LiveTransport) -> Bool raise @live.LiveTransportError {
  match t {
    Stm32EthLink(_, _) =>
      // Host mock: close succeeds. On hardware this would stop the ETH DMA and
      // release the descriptor ring.
      true
    _ => false
  }
}

///|
fn stm32_local_mac(t : @live.LiveTransport) -> Bytes? {
  match t {
    Stm32EthLink(mac, _) => Some(mac)
    _ => None
  }
}

///|
fn stm32_live_opened(t : @live.LiveTransport) -> Bool? {
  match t {
    Stm32EthLink(_, opened) => Some(opened)
    _ => None
  }
}

// ─── note on the embedded clock ─────────────────────────────────────────────
// On hardware, the highres clock is backed by `lockwire_threadx_clock_now`
// (see c/stub_stm32_eth.c, DWT cycle counter). On host the native plugin owns
// the global @live clock handlers, so this package does not register a clock
// handler — the STM32 clock is documented as a cross-compile-plan symbol, not
// a host-runnable one. Tests assert host clock non-negativity only.

///|
fn init {
  @live.register_live_transport_open(stm32_open)
  @live.register_live_transport_send(stm32_send)
  @live.register_live_transport_receive(stm32_receive)
  @live.register_live_transport_close(stm32_close)
  @live.register_live_transport_local_mac(stm32_local_mac)
  @live.register_live_transport_live_opened(stm32_live_opened)
  @live.register_live_transport_kind_label(stm32_kind_label)
}
