# Isochronon

Isochronon is a MoonBit workspace and framework for deterministic run-test simulation, replay, fault injection, object contracts, protocol contracts, and conformance work. The first implemented runtime substrate is `lockwire`; W-1 adds local contract packages before publication.

## Package Structure

| Workspace path | Layer | Current role |
| --- | --- | --- |
| `moon.work` | Workspace manifest | Lists MoonBit member modules |
| `lockwire/` | Lockwire module | Deterministic run-test substrate |
| `lockwire/core` | Core contracts | Frame/Endpoint/Medium/Reactor contracts, event ordering helpers |
| `lockwire/clock` | Clock layer | Typed `Instant[D]`, `ClockRelation`, and deterministic `VirtualClock` |
| `lockwire/sim` | Simulation | Deterministic P2P, segment toy runners, and local benchmark reports |
| `lockwire/scenario` | Scenario layer | Deterministic SimEnv/Event/ProcessHandle combinators |
| `lockwire/trace` | Trace/replay | Recording/Replay/TraceLog digest, benchmark reports, golden text, and pcapng artifact bridge |
| `lockwire/fault` | Fault injection | FaultPlan/FaultHit for delay/drop/corrupt/dup/reorder |
| `lockwire/resource` | Resource modeling | Resource/Container/Store capacity model |
| `lockwire/observe` | Observation | TraceSink/MetricSink/TimelineProbe hook |
| `lockwire/wasm` | Wasm/diff runner | Portable trace digest and benchmark comparison for native/wasm |
| `lockwire/cmd/main` | CLI | Smoke entry point |
| `isocontract/` | Object Contract module | Protocol-neutral object contracts, bindings, lint, and ObjectMonitor |
| `concord/` | Protocol Contract module | Protocol AST facade |
| `concord/protocol_ast` | Protocol AST | Linear MPST-style messages, local projection, lint, and ProtocolMonitor |
| `fieldbus_core/` | Profile module | Protocol-neutral fieldbus profile facade |
| `fieldbus_core/profile_cia402` | CiA 402 profile | State machine, typestate wrappers, CoE object bindings, object contracts, and enable/fault/reset protocol |

## Quick Start

```bash
moon check
moon test
moon run lockwire/cmd/main
powershell -ExecutionPolicy Bypass -File scripts/check-package-boundaries.ps1
powershell -ExecutionPolicy Bypass -File scripts/m5-native-wasm-diff.ps1 -Seed 42
moon run lockwire/cmd/main -- m6-segment --seed 42
moon run --target wasm-gc lockwire/cmd/main -- cl7-pcapng-hex --seed 42
```

## Current Boundary

CL7 establishes a pure MoonBit pcapng bridge for offline `TraceLog` artifacts: synthetic Ethernet EPB packets make the file readable by Wireshark/tshark, and a custom block preserves the CL6 `TraceArtifact` sidecar for replay. The current framework still does not publish mooncakes, run native/live I/O, parse real captures, or claim protocol/device oracle conformance.

`scripts/check-package-boundaries.ps1` is the static capaudit entry for package boundaries. It scans tracked `moon.pkg` manifests and fails if sim/wasm/profile/protocol packages import OS, HAL, native FFI, live reactor, or provider implementation packages across the intended architecture layers.

Runtime benchmark reports are deterministic evidence artifacts, not wall-clock performance claims. `RuntimeBenchmarkReport` records measured local fields such as `events/run`, portable `trace-bytes/run`, and declared `copy/frame`, while `events/s`, `trace-throughput`, and `alloc/event` remain explicit `unsupported` fields until a real timer/allocation counter profile exists.
