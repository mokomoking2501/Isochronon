///|
/// Build one static native backend registration. The registration never
/// captures interface or loader configuration; construct accepts only the
/// exact ResolvedBackendBinding pinned by RunConfiguration.
pub fn native_backend_registration(
  kind : NativeLinkSessionKind,
) -> @runtime.BackendRegistration raise @runtime.BackendError {
  match kind {
    NativeSessionNpcap => native_npcap_registration()
    NativeSessionRawSocket => native_raw_socket_registration()
    NativeSessionUdp => native_udp_registration()
  }
}

///|
fn native_capabilities(
  minimum_wire_octets : Int,
) -> @runtime.BackendCapabilities raise @runtime.BackendError {
  @runtime.BackendCapabilities::new(
    max_frame_octets=65_535,
    max_tx_leases=64,
    max_rx_leases=64,
    minimum_wire_octets~,
    copy_capability=@runtime.Copied,
    deterministic=false,
    live_io=true,
  )
}

///|
fn native_npcap_registration() -> @runtime.BackendRegistration raise @runtime.BackendError {
  @runtime.BackendRegistration::new(
    id=@runtime.BackendId::new("native.npcap"),
    interface_version=2,
    mode=@core.NativeMode,
    clock_domain=@clock.DomainId::new(name="native-monotonic"),
    capabilities=native_capabilities(60),
    construct_fn=(_generation, binding) => {
      let decoded = decode_native_backend_binding(binding, NativeSessionNpcap)
      let config = decoded.config
      guard decoded.npcap is Some(npcap_facts) else {
        raise @runtime.InvalidIdentity("Npcap facts disappeared after decode")
      }
      let state : Ref[NativeNpcapLinkSession?] = Ref(None)
      let sequence = [1L]
      @runtime.BackendDriver::new(
        open_fn=() => {
          state.val = Some(
            NativeNpcapLinkSession::open_resolved(config, npcap_facts) catch {
              _ => raise @runtime.DriverFailure("Npcap open failed")
            },
          )
        },
        delay_fn=native_delay,
        submit_fn=payload => {
          guard state.val is Some(session) else {
            raise @runtime.BackendNotOpen
          }
          ignore(session.send_frame(payload)) catch {
            _ => raise @runtime.DriverFailure("Npcap send failed")
          }
        },
        poll_fn=deadline => {
          guard state.val is Some(session) else {
            raise @runtime.BackendNotOpen
          }
          let frame = session.receive_until(deadline.ns() / 1000L) catch {
            _ => raise @runtime.DriverFailure("Npcap receive failed")
          }
          if frame.is_empty() {
            None
          } else {
            let current = sequence[0]
            sequence[0] += 1L
            Some(
              @runtime.RxObservation::new(
                payload=frame,
                captured_length=frame.length(),
                original_length=session.adapter.last_original_length(),
                logical_length=frame.length(),
                timestamp=@clock.DomainInstant::new(
                  domain=@clock.DomainId::new(name="native-monotonic"),
                  ns=session.adapter.last_capture_micros() * 1000L,
                ),
                direction=session.adapter.last_direction(),
                backend_sequence=current,
                provenance=@runtime.CopiedBuffer,
              ),
            )
          }
        },
        drain_fn=fn() { () },
        close_fn=() => {
          match state.val {
            Some(session) => {
              session.close() catch {
                _ => raise @runtime.DriverFailure("Npcap close failed")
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
fn native_raw_socket_registration() -> @runtime.BackendRegistration raise @runtime.BackendError {
  @runtime.BackendRegistration::new(
    id=@runtime.BackendId::new("native.raw-socket"),
    interface_version=2,
    mode=@core.NativeMode,
    clock_domain=@clock.DomainId::new(name="native-monotonic"),
    capabilities=native_capabilities(60),
    construct_fn=(_generation, binding) => {
      let config = decode_native_backend_binding(
          binding,
          NativeSessionRawSocket,
        ).config
      let state : Ref[NativeRawSocketLinkSession?] = Ref(None)
      let sequence = [1L]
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
        poll_fn=deadline => {
          guard state.val is Some(session) else {
            raise @runtime.BackendNotOpen
          }
          let frame = session.receive_frame(
            timeout_ms=native_timeout_ms(deadline),
          ) catch {
            _ => raise @runtime.DriverFailure("raw socket receive failed")
          }
          if frame.is_empty() {
            None
          } else {
            let current = sequence[0]
            sequence[0] += 1L
            Some(
              @runtime.RxObservation::new(
                payload=frame,
                captured_length=frame.length(),
                original_length=frame.length(),
                logical_length=frame.length(),
                timestamp=@clock.DomainInstant::new(
                  domain=@clock.DomainId::new(name="native-monotonic"),
                  ns=session.adapter.last_capture_micros() * 1000L,
                ),
                direction=@runtime.UnknownDirection,
                backend_sequence=current,
                provenance=@runtime.CopiedBuffer,
              ),
            )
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
fn native_udp_registration() -> @runtime.BackendRegistration raise @runtime.BackendError {
  @runtime.BackendRegistration::new(
    id=@runtime.BackendId::new("native.udp"),
    interface_version=2,
    mode=@core.NativeMode,
    clock_domain=@clock.DomainId::new(name="native-monotonic"),
    capabilities=native_capabilities(0),
    construct_fn=(_generation, binding) => {
      let config = decode_native_backend_binding(binding, NativeSessionUdp).config
      let state : Ref[NativeUdpLinkSession?] = Ref(None)
      let sequence = [1L]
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
        poll_fn=deadline => {
          guard state.val is Some(session) else {
            raise @runtime.BackendNotOpen
          }
          let frame = session.receive_frame(
            timeout_ms=native_timeout_ms(deadline),
          ) catch {
            _ => raise @runtime.DriverFailure("UDP receive failed")
          }
          if frame.is_empty() {
            None
          } else {
            let current = sequence[0]
            sequence[0] += 1L
            Some(
              @runtime.RxObservation::new(
                payload=frame,
                captured_length=frame.length(),
                original_length=frame.length(),
                logical_length=frame.length(),
                timestamp=native_now(),
                direction=@runtime.UnknownDirection,
                backend_sequence=current,
                provenance=@runtime.CopiedBuffer,
              ),
            )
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
fn native_timeout_ms(deadline : @clock.DomainInstant) -> Int {
  let remaining_ns = deadline.ns() - native_now().ns()
  if remaining_ns <= 0L {
    0
  } else {
    let millis = (remaining_ns + 999_999L) / 1_000_000L
    if millis > 2_147_483_647L {
      2_147_483_647
    } else {
      millis.to_int()
    }
  }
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
