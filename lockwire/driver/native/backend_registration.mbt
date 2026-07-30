///|
/// Build the explicit target registration for one native transport.
///
/// Constructing the registration never opens an interface. `LinkSession` also
/// rejects this live-I/O registration unless its frozen RunConfiguration
/// explicitly allows native execution.
pub fn native_backend_registration(
  config : NativeLinkSessionConfig,
) -> @runtime.BackendRegistration raise @runtime.BackendError {
  match config.kind {
    NativeSessionNpcap => native_npcap_registration(config)
    NativeSessionRawSocket => native_raw_socket_registration(config)
    NativeSessionUdp => native_udp_registration(config)
  }
}

///|
fn native_capabilities() -> @runtime.BackendCapabilities raise @runtime.BackendError {
  @runtime.BackendCapabilities::new(
    max_frame_octets=65_535,
    max_tx_leases=64,
    max_rx_leases=64,
    copy_capability=@runtime.Copied,
    deterministic=false,
    live_io=true,
  )
}

///|
fn native_npcap_registration(
  config : NativeLinkSessionConfig,
) -> @runtime.BackendRegistration raise @runtime.BackendError {
  @runtime.BackendRegistration::new(
    id=@runtime.BackendId::new("native.npcap"),
    interface_version=1,
    mode=@core.NativeMode,
    clock_domain=@clock.DomainId::new(name="native-monotonic"),
    capabilities=native_capabilities(),
    evidence=@runtime.Compiled,
    construct_fn=_generation => {
      let state : Ref[NativeNpcapLinkSession?] = Ref(None)
      @runtime.BackendDriver::new(
        open_fn=() => {
          state.val = Some(
            NativeNpcapLinkSession::open(config) catch {
              _ => raise @runtime.DriverFailure("npcap open failed")
            },
          )
        },
        delay_fn=native_delay,
        submit_fn=payload => {
          guard state.val is Some(session) else {
            raise @runtime.BackendNotOpen
          }
          ignore(session.send_frame(payload)) catch {
            _ => raise @runtime.DriverFailure("npcap send failed")
          }
        },
        poll_fn=() => {
          guard state.val is Some(session) else {
            raise @runtime.BackendNotOpen
          }
          let frame = session.receive_frame(
            timeout_ms=config.receive_timeout_ms,
          ) catch {
            _ => raise @runtime.DriverFailure("npcap receive failed")
          }
          if frame.is_empty() {
            None
          } else {
            Some(frame)
          }
        },
        drain_fn=fn() { () },
        close_fn=() => {
          match state.val {
            Some(session) => {
              session.close() catch {
                _ => raise @runtime.DriverFailure("npcap close failed")
              }
              state.val = None
            }
            None => ()
          }
        },
        now_fn=native_now,
      )
    },
  )
}

///|
fn native_raw_socket_registration(
  config : NativeLinkSessionConfig,
) -> @runtime.BackendRegistration raise @runtime.BackendError {
  @runtime.BackendRegistration::new(
    id=@runtime.BackendId::new("native.raw-socket"),
    interface_version=1,
    mode=@core.NativeMode,
    clock_domain=@clock.DomainId::new(name="native-monotonic"),
    capabilities=native_capabilities(),
    evidence=@runtime.Compiled,
    construct_fn=_generation => {
      let state : Ref[NativeRawSocketLinkSession?] = Ref(None)
      @runtime.BackendDriver::new(
        open_fn=() => {
          state.val = Some(
            NativeRawSocketLinkSession::open(config) catch {
              _ => raise @runtime.DriverFailure("raw socket open failed")
            },
          )
        },
        delay_fn=native_delay,
        submit_fn=payload => {
          guard state.val is Some(session) else {
            raise @runtime.BackendNotOpen
          }
          ignore(session.send_frame(payload)) catch {
            _ => raise @runtime.DriverFailure("raw socket send failed")
          }
        },
        poll_fn=() => {
          guard state.val is Some(session) else {
            raise @runtime.BackendNotOpen
          }
          let frame = session.receive_frame(
            timeout_ms=config.receive_timeout_ms,
          ) catch {
            _ => raise @runtime.DriverFailure("raw socket receive failed")
          }
          if frame.is_empty() {
            None
          } else {
            Some(frame)
          }
        },
        drain_fn=fn() { () },
        close_fn=() => {
          match state.val {
            Some(session) => {
              session.close() catch {
                _ => raise @runtime.DriverFailure("raw socket close failed")
              }
              state.val = None
            }
            None => ()
          }
        },
        now_fn=native_now,
      )
    },
  )
}

///|
fn native_udp_registration(
  config : NativeLinkSessionConfig,
) -> @runtime.BackendRegistration raise @runtime.BackendError {
  @runtime.BackendRegistration::new(
    id=@runtime.BackendId::new("native.udp"),
    interface_version=1,
    mode=@core.NativeMode,
    clock_domain=@clock.DomainId::new(name="native-monotonic"),
    capabilities=native_capabilities(),
    evidence=@runtime.Compiled,
    construct_fn=_generation => {
      let state : Ref[NativeUdpLinkSession?] = Ref(None)
      @runtime.BackendDriver::new(
        open_fn=() => {
          state.val = Some(
            NativeUdpLinkSession::open(config) catch {
              _ => raise @runtime.DriverFailure("UDP open failed")
            },
          )
        },
        delay_fn=native_delay,
        submit_fn=payload => {
          guard state.val is Some(session) else {
            raise @runtime.BackendNotOpen
          }
          ignore(session.send_frame(payload)) catch {
            _ => raise @runtime.DriverFailure("UDP send failed")
          }
        },
        poll_fn=() => {
          guard state.val is Some(session) else {
            raise @runtime.BackendNotOpen
          }
          let frame = session.receive_frame(
            timeout_ms=config.receive_timeout_ms,
          ) catch {
            _ => raise @runtime.DriverFailure("UDP receive failed")
          }
          if frame.is_empty() {
            None
          } else {
            Some(frame)
          }
        },
        drain_fn=fn() { () },
        close_fn=() => {
          match state.val {
            Some(session) => {
              session.close() catch {
                _ => raise @runtime.DriverFailure("UDP close failed")
              }
              state.val = None
            }
            None => ()
          }
        },
        now_fn=native_now,
      )
    },
  )
}

///|
fn native_now() -> @clock.DomainInstant {
  @clock.DomainInstant::new(
    domain=@clock.DomainId::new(name="native-monotonic"),
    ns=highres_micros() * 1000L,
  )
}

///|
fn native_delay(duration : @core.Duration) -> Unit raise @runtime.BackendError {
  let micros = (duration.ns() + 999L) / 1000L
  if micros < 0L || sleep_until_micros(highres_micros() + micros) != 0 {
    raise @runtime.DriverFailure("native delay failed")
  }
}
