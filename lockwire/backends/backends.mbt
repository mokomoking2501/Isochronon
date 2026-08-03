///|
pub fn package_id() -> String {
  "lockwire/backends"
}

///|
/// Build a deterministic simulation registration. Every constructor invocation
/// owns a fresh SimulationKernel and MediumModel.
pub fn simulation_backend_registration(
  id~ : @runtime.BackendId,
  seed~ : Int,
  propagation_ns~ : Int64,
) -> @runtime.BackendRegistration raise @runtime.BackendError {
  let clock_domain = @clock.DomainId::new(name="simulation")
  @runtime.BackendRegistration::new(
    id~,
    interface_version=1,
    mode=@core.SimulationMode,
    clock_domain~,
    capabilities=@runtime.BackendCapabilities::new(
      max_frame_octets=1518,
      max_tx_leases=64,
      max_rx_leases=64,
      minimum_wire_octets=0,
      copy_capability=@runtime.Copied,
      deterministic=true,
      live_io=false,
    ),
    construct_fn=(_generation, _binding) => {
      let kernel = @sim.SimulationKernel::new(domain=clock_domain, seed~)
      let medium = @sim.segment_medium(propagation_ns~) catch {
        _ => raise @runtime.DriverFailure("invalid simulation medium")
      }
      let next_submission = [1L]
      let next_rx_sequence = [1L]
      @runtime.BackendDriver::new(
        open_fn=fn() { () },
        delay_fn=duration => {
          kernel.advance(kernel.now().ns() + duration.ns()) catch {
            _ => raise @runtime.DriverFailure("simulation delay failed")
          }
        },
        submit_fn=payload => {
          let submission_id = next_submission[0]
          next_submission[0] += 1L
          let submission = @sim.MediumSubmission::new(
            submission_id~,
            source="fixture.source",
            target="fixture.target",
            payload~,
            submitted_at_ns=kernel.now().ns(),
          ) catch {
            _ => raise @runtime.DriverFailure("invalid simulation submission")
          }
          medium.submit(submission) catch {
            _ => raise @runtime.DriverFailure("simulation submit failed")
          }
          guard medium.lookahead() is Some(ready_at) else {
            raise @runtime.DriverFailure("medium lost submitted frame")
          }
          ignore(
            kernel.schedule(
              logical_time_ns=ready_at,
              priority=0,
              label="medium.delivery",
            ),
          ) catch {
            _ => raise @runtime.DriverFailure("simulation schedule failed")
          }
        },
        poll_fn=deadline => {
          guard medium.lookahead() is Some(ready_at) else { return None }
          if ready_at > deadline.ns() {
            return None
          }
          kernel.advance(ready_at) catch {
            _ =>
              raise @runtime.DriverFailure("simulation kernel advance failed")
          }
          medium.advance(ready_at) catch {
            _ => raise @runtime.DriverFailure("simulation advance failed")
          }
          ignore(kernel.next_ready())
          match medium.next_outcome() {
            Some(outcome) => {
              let payload = outcome.payload()
              let sequence = next_rx_sequence[0]
              next_rx_sequence[0] += 1L
              Some(
                @runtime.RxObservation::new(
                  payload~,
                  captured_length=payload.length(),
                  original_length=payload.length(),
                  logical_length=payload.length(),
                  timestamp=kernel.now(),
                  direction=@runtime.UnknownDirection,
                  backend_sequence=sequence,
                  provenance=@runtime.CopiedBuffer,
                ),
              )
            }
            None => None
          }
        },
        drain_fn=() => {
          if medium.lookahead() is Some(_) {
            raise @runtime.DriverFailure("simulation medium remains")
          }
        },
        close_fn=fn() { () },
        now_fn=fn() { kernel.now() },
      )
    },
  )
}

///|
/// Build a strict replay registration from one immutable expected transcript.
pub fn replay_backend_registration(
  id~ : @runtime.BackendId,
  expected_tx~ : Array[Bytes],
  replay_rx~ : Array[Bytes],
) -> @runtime.BackendRegistration raise @runtime.BackendError {
  let expected_snapshot = expected_tx.copy()
  let rx_snapshot = replay_rx.copy()
  let clock_domain = @clock.DomainId::new(name="replay")
  @runtime.BackendRegistration::new(
    id~,
    interface_version=1,
    mode=@core.ReplayMode,
    clock_domain~,
    capabilities=@runtime.BackendCapabilities::new(
      max_frame_octets=1518,
      max_tx_leases=64,
      max_rx_leases=64,
      minimum_wire_octets=0,
      copy_capability=@runtime.Copied,
      deterministic=true,
      live_io=false,
    ),
    construct_fn=(_generation, _binding) => {
      let expected = expected_snapshot.copy()
      let rx = rx_snapshot.copy()
      let tx_index = [0]
      let now_ns = [0L]
      let next_rx_sequence = [1L]
      @runtime.BackendDriver::new(
        open_fn=fn() { () },
        delay_fn=fn(duration) { now_ns[0] += duration.ns() },
        submit_fn=payload => {
          let index = tx_index[0]
          if index >= expected.length() || expected[index] != payload {
            raise @runtime.DriverFailure("replay TX mismatch")
          }
          tx_index[0] += 1
          now_ns[0] += 1L
        },
        poll_fn=deadline => {
          if rx.is_empty() {
            None
          } else if now_ns[0] + 1L > deadline.ns() {
            None
          } else {
            now_ns[0] += 1L
            let payload = rx.remove(0)
            let sequence = next_rx_sequence[0]
            next_rx_sequence[0] += 1L
            Some(
              @runtime.RxObservation::new(
                payload~,
                captured_length=payload.length(),
                original_length=payload.length(),
                logical_length=payload.length(),
                timestamp=@clock.DomainInstant::new(
                  domain=clock_domain,
                  ns=now_ns[0],
                ),
                direction=@runtime.UnknownDirection,
                backend_sequence=sequence,
                provenance=@runtime.CopiedBuffer,
              ),
            )
          }
        },
        drain_fn=() => {
          if tx_index[0] != expected.length() || !rx.is_empty() {
            raise @runtime.DriverFailure("replay transcript remains")
          }
        },
        close_fn=fn() { () },
        now_fn=fn() {
          @clock.DomainInstant::new(domain=clock_domain, ns=now_ns[0])
        },
      )
    },
  )
}

///|
/// A no-live contract registration for the native branch of the backend
/// matrix. It proves lifecycle and lease composition only; it cannot open a
/// NIC and never claims loopback/device evidence.
pub fn native_contract_backend_registration(
  id~ : @runtime.BackendId,
) -> @runtime.BackendRegistration raise @runtime.BackendError {
  let clock_domain = @clock.DomainId::new(name="native-contract")
  @runtime.BackendRegistration::new(
    id~,
    interface_version=1,
    mode=@core.NativeMode,
    clock_domain~,
    capabilities=@runtime.BackendCapabilities::new(
      max_frame_octets=1518,
      max_tx_leases=64,
      max_rx_leases=64,
      minimum_wire_octets=0,
      copy_capability=@runtime.Copied,
      deterministic=true,
      live_io=false,
    ),
    construct_fn=fn(_generation, _binding) {
      let loopback : Array[Bytes] = []
      let now_ns = [0L]
      let next_rx_sequence = [1L]
      @runtime.BackendDriver::new(
        open_fn=fn() { () },
        delay_fn=fn(duration) { now_ns[0] += duration.ns() },
        submit_fn=fn(payload) {
          loopback.push(payload)
          now_ns[0] += 1L
        },
        poll_fn=deadline => {
          if loopback.is_empty() {
            None
          } else if now_ns[0] + 1L > deadline.ns() {
            None
          } else {
            now_ns[0] += 1L
            let payload = loopback.remove(0)
            let sequence = next_rx_sequence[0]
            next_rx_sequence[0] += 1L
            Some(
              @runtime.RxObservation::new(
                payload~,
                captured_length=payload.length(),
                original_length=payload.length(),
                logical_length=payload.length(),
                timestamp=@clock.DomainInstant::new(
                  domain=clock_domain,
                  ns=now_ns[0],
                ),
                direction=@runtime.UnknownDirection,
                backend_sequence=sequence,
                provenance=@runtime.CopiedBuffer,
              ),
            )
          }
        },
        drain_fn=() => {
          if !loopback.is_empty() {
            raise @runtime.DriverFailure("native-contract loopback remains")
          }
        },
        close_fn=fn() { () },
        now_fn=fn() {
          @clock.DomainInstant::new(domain=clock_domain, ns=now_ns[0])
        },
      )
    },
  )
}
