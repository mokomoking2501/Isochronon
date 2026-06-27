# Isochronon

Isochronon is a MoonBit workspace and framework for deterministic run-test simulation, replay, fault injection, object contracts, protocol contracts, and conformance work. The first implemented runtime substrate is `lockwire`; W-1 adds local contract packages before publication.

## Package Structure

| Workspace path | Layer | Current role |
| --- | --- | --- |
| `moon.work` | Workspace manifest | Lists MoonBit member modules |
| `lockwire/` | Lockwire module | Deterministic run-test substrate |
| `lockwire/core` | Core contracts | Frame/Endpoint/Medium/Reactor contracts, event ordering helpers |
| `lockwire/clock` | Clock layer | Typed `Instant[D]`, `ClockRelation`, and deterministic `VirtualClock` |
| `lockwire/sim` | Simulation | Deterministic P2P and segment toy runners |
| `lockwire/scenario` | Scenario layer | Deterministic SimEnv/Event/ProcessHandle combinators |
| `lockwire/trace` | Trace/replay | Recording/Replay/TraceLog digest and golden text |
| `lockwire/fault` | Fault injection | FaultPlan/FaultHit for delay/drop/corrupt/dup/reorder |
| `lockwire/resource` | Resource modeling | Resource/Container/Store capacity model |
| `lockwire/observe` | Observation | TraceSink/MetricSink/TimelineProbe hook |
| `lockwire/wasm` | Wasm/diff runner | Portable trace digest for native/wasm comparison |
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
powershell -ExecutionPolicy Bypass -File scripts/m5-native-wasm-diff.ps1 -Seed 42
moon run lockwire/cmd/main -- m6-segment --seed 42
```

## Current Boundary

W0 establishes a local `fieldbus_core/profile_cia402` package on top of W-1 contracts. The current framework validates CiA 402 object contracts and an enable/fault/reset protocol flow over offline `TraceLog` data. It still does not publish mooncakes, implement a MoonECAT adapter package, run native/live I/O, or claim real-device conformance.
