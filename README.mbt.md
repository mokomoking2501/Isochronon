# Isochronon

Isochronon is a MoonBit workspace and framework for deterministic run-test simulation, replay, fault injection, and conformance work. The first implemented workspace member is `lockwire`.

## Package Structure

| Workspace path | Layer | Current role |
| --- | --- | --- |
| `moon.work` | Workspace manifest | Lists MoonBit member modules |
| `lockwire/` | Lockwire module | Deterministic run-test substrate |
| `lockwire/core` | Core contracts | Frame/Endpoint/Medium/Reactor contracts, event ordering helpers |
| `lockwire/clock` | Clock layer | Typed `Instant[D]`, `ClockRelation`, and deterministic `VirtualClock` |
| `lockwire/sim` | Simulation | Deterministic P2P smoke runner |
| `lockwire/scenario` | Scenario layer | Deterministic SimEnv/Event/ProcessHandle combinators |
| `lockwire/trace` | Trace/replay | Recording/Replay/TraceLog digest and golden text |
| `lockwire/fault` | Fault injection | FaultPlan/FaultHit for delay/drop/corrupt/dup/reorder |
| `lockwire/resource` | Resource modeling | Resource/Container/Store capacity model |
| `lockwire/observe` | Observation | TraceSink/MetricSink/TimelineProbe hook |
| `lockwire/cmd/main` | CLI | Smoke entry point |

## Quick Start

```bash
moon check
moon test
moon run lockwire/cmd/main
```

## Current Boundary

P0 establishes the typed clock/domain layer and deterministic `VirtualClock` above the M1-M4 substrate. It does not implement OS/HAL/web clocks, PHC/PTP, `timerfd`, HLC/Allan servo logic, full `core.VTime` migration, real I/O, wasm visualization, object contracts, or MPST monitors.
