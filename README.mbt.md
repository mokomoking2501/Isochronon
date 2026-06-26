# Isochronon

Isochronon is a MoonBit workspace and framework for deterministic run-test simulation, replay, fault injection, and conformance work. The first implemented workspace member is `lockwire`.

## Package Structure

| Workspace path | Layer | Current role |
| --- | --- | --- |
| `moon.work` | Workspace manifest | Lists MoonBit member modules |
| `lockwire/` | Lockwire module | Deterministic run-test substrate |
| `lockwire/core` | Core contracts | Frame/Endpoint/Medium/Reactor contracts, event ordering helpers |
| `lockwire/clock` | Clock layer | Clock package placeholder for P0-CLOCK-KERNEL |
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

M4 establishes the minimal offline fault/resource layer above the M1-M3 core, scenario, and trace layers. It does not implement full PDES parallelism, FramePool zero-copy ownership, pcapng import/export, complete preemptive scheduling, partition/heal, clock-skew, buggify, native I/O, wasm visualization, object contracts, or MPST monitors.
