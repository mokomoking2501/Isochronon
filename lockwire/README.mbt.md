# Lockwire

Lockwire is Isochronon's protocol-neutral runtime substrate. It owns how frames
and bytes move, how time advances and is measured, how simultaneous events are
ordered, how bounded faults are injected, how scenarios resume, how runtime
facts are recorded and replayed, and how a backend is selected before a run.

It does not own PDO/SDO/WKC, CiA 402, PROFINET or Modbus state machines,
registers, object dictionaries, MPST, Object Contract, provider manifests, or
project models.

## Runtime chain

Every run uses the fixed order:

```text
LinkSession -> Recording -> Fault -> LinkBackend
                                  -> simulation | replay | native
```

The order is part of `RunConfiguration` and `RunTraceHeader`; it cannot be
reordered by a composition root. Backend selection is resolved from an explicit
immutable `BackendCatalog` before `LinkSession::prepare`. A
`BackendRegistration` is the sole source of backend mode and clock domain;
it contains no interface or loader choice. `RunConfiguration` additionally
pins an immutable `ResolvedBackendBinding` by backend id, interface version,
owner schema and domain-separated digest. A live registration rejects a
missing binding, and the selected binding cannot be re-resolved or switched
after session preparation.

The public I/O lifecycle is lease-oriented:

```text
capabilities
open
acquire_tx -> TxLease
submit_tx
poll_rx -> RxLease?
release_rx
drain
close
```

Every receive takes a caller-owned absolute `DomainInstant`. `RxObservation`
keeps captured/original/logical length, the observation clock domain,
optional direction, backend sequence and buffer provenance; its byte views are
defensive. TX leases separately expose capacity, logical length, wire length
and tailroom. Ethernet registrations may pad a short frame to 60 bytes without
FCS, while `TxSubmitted` retains the logical input and
`TxAcceptedByBackend` pins the exact padded bytes accepted by the driver. That
event is not a wire-completion claim.

Absolute scheduling uses `LinkSession::wait_until`. It accepts only the run's
clock domain, advances time through the already selected backend, rejects a
past deadline or an early-returning driver, and records the scheduled and
observed instants as a `ClockMeasurement`. Protocol stacks therefore do not
own a second sleep or virtual-time path.

`Copied`, `PoolBacked`, and `HardwareZeroCopy` are distinct capabilities.
They describe the transfer mechanism only. Backend registration does not carry
an assurance rank; any hardware behavior claim must be made separately against
an exact scoped artifact graph.

Normal completion requires all leases and fault-held outputs to drain. Abort
instead revokes outstanding leases and records every revoked lease or pending
fault output as an explicit loss before the terminal event.

## Canonical trace

`RunTrace` is the only mutable runtime journal. It records backend lifecycle,
decorator order, buffer lineage, TX/RX, fault decisions, clock measurements,
scenario transitions, resource results, loss, and terminal state.

`Replay`, pcap, timeline, metrics and conformance inputs are read-only
projections. A terminal `RunTraceArtifact` uses typed, domain-separated SHA-256
content identity from `mokomoking2501/isocontent`; simulation fingerprints are
not persistent artifact identities.

## Simulation

`SimulationKernel` exclusively owns virtual time, the deterministic event
queue, monotonic event ids, stable same-time ordering, seeded choices, and
`SimulationFingerprint`.

`MediumModel` has only:

```text
capabilities
submit
advance
next_outcome
lookahead
```

`segment_medium`, `fabric_medium`, and `arbitrated_bus_medium` are concrete
model factories, not shallow public family traits.

## Fault, scenario and resource

Fault execution has one chain:

```text
FaultPlan -> FaultProgram -> FaultEngine -> FaultOutcome
```

A live fault program additionally requires an exact `FaultPermit`.
The permit is bound to backend, session, generation, compiled program digest
and a positive hit bound, and is consumed by exactly one run. Delay advances
through the selected backend's time primitive; reorder is lane-local for TX
and RX. A compile-time fault extension without a bound provider operator is
rejected before a run.

`ScenarioProcess::poll` returns `ProcessReady`, `ProcessWaiting`, or
`ProcessFailed`. Scheduling and wake-up remain explicit.

The runtime resource vocabulary is limited to `CapacityPool`, `TokenBucket`,
and `BoundedQueue`. Exhaustion returns an explicit wait, rejection, or loss;
inputs are never silently clamped.

## Example

```mbt check
///|
test {
  let registration = native_contract_backend_registration(
    id=BackendId::new("native.contract"),
  )
  let catalog = BackendCatalog::new([registration])
  let plan = FaultPlan::new(seed=1)
  let config = RunConfiguration::new(
    session_id="readme",
    generation=1L,
    backend_id=registration.id(),
    catalog~,
    fault_program=plan.compile(),
    fault_permit=None,
    allow_native_execution=false,
  )
  let session = LinkSession::prepare(config, catalog)
  session.open()
  let tx = session.acquire_tx(64)
  tx.write(b"frame")
  session.submit_tx(tx)
  guard session.poll_rx(
      deadline=session.now().add(Duration::from_ns(1_000_000L)),
    )
    is Some(rx) else {
    abort("expected contract loopback")
  }
  assert_eq(rx.read(), b"frame")
  session.release_rx(rx)
  let artifact = session.finish()
  assert_true(TraceChecker::new(artifact).passes())
}
```

The native-contract backend opens no NIC and proves no device, timing,
zero-copy, pcap, or interoperability evidence. Real target registrations and
their evidence remain separate work.

The Windows `native.npcap` registration remains a `Copied` backend. Its
run-before-start binding fixes the exact NPF GUID/LUID/index, current and
permanent MAC, connected Ethernet/media/speed facts, Npcap configuration, and
absolute `wpcap.dll`/`Packet.dll` paths plus SHA-256. The native boundary uses
restricted `LoadLibraryExW`, verifies loaded paths and post-load digests,
configures `pcap_create` before activation, requires `DLT_EN10MB`, validates
the interface through `MIB_IF_ROW2`/`GetIfEntry2`, and stores errors and RX
metadata per thread/handle. The automated tests compile this boundary but do
not enumerate or open an interface; live device and capture evidence remain
reserved for the explicitly permitted verification task.

`npcap-list-ifaces` without loader arguments is only an SDK Ethernet inventory
and keeps `runtime_available=false`. To prove the secure Npcap runtime in the
current process without opening an adapter, pass all four exact loader fields:

```powershell
moon run --target native lockwire/cmd/main -- npcap-list-ifaces `
  --wpcap-path 'C:\Windows\System32\Npcap\wpcap.dll' `
  --wpcap-sha256 '<lowercase sha256>' `
  --packet-path 'C:\Windows\System32\Npcap\Packet.dll' `
  --packet-sha256 '<lowercase sha256>'
```

The resolved form pins and verifies both DLLs but still does not call
`pcap_create`, open an interface, or send/capture frames.

`lockwire/capture/pcapng` provides bounded pcapng parsing/correlation and typed
dumpcap/tshark process plans. `lockwire/capture/native_process` implements the
Windows process boundary with no shell or inherited environment: exact absolute
image path, file version and SHA-256 are checked before and after suspended
spawn; only stdin/stdout/stderr handles are inherited; a kill-on-close job owns
the process; output and deadlines are bounded. `isoproject/verification_run`
uses this seam to stream dumpcap stdout and wait for the exact target IDB. The
automated AR7B3 tests use fake capture bytes or reject a missing tool identity;
they do not start a real capture or prove hardware behavior.

## Bounded pcapng capture contract

`lockwire/capture/pcapng` is the protocol-neutral capture boundary. It parses
one bounded pcapng section with one exact target IDB, ordered EPBs and a final
ISB. The verification policy fixes Ethernet link type, full 262144-byte
snaplen, 30 seconds, 8192 packets, 16384 blocks and 16 MiB. It rejects truncation, nonzero
aggregate `isb_ifdrop`, optional nonzero `isb_osdrop`, packet loss, unsupported
blocks, extra interfaces/sections and unconsumed trace or capture entries.

The package also defines composition-owned path/version/SHA-256
`HostToolIdentity`, no-shell typed
process requests, immutable provider-owned BPF assets and fixed dumpcap/tshark
argv plans. It does not implement a process adapter and does not start either
tool or verify an executable identity yet. Capture timestamps remain in a separate clock domain; correlation uses
explicit trace-event/packet mappings and exact frame bytes, never cross-clock
subtraction. A derived replay artifact pins the run trace, pcapng blob and
canonical mapping together; pcapng alone is never replay or run truth.
