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
| `lockwire/trace` | Trace/replay | Trace package placeholder |
| `lockwire/fault` | Fault injection | Fault package placeholder |
| `lockwire/resource` | Resource modeling | Resource package placeholder |
| `lockwire/observe` | Observation | Probe/metric package placeholder |
| `lockwire/cmd/main` | CLI | Smoke entry point |

## Quick Start

```bash
moon check
moon test
moon run lockwire/cmd/main
```

## Current Boundary

M2 establishes the minimal scenario/event layer above the M1 core and P2P smoke runner. It does not implement full PDES parallelism, FramePool zero-copy ownership, trace replay, fault injection, resource contention, native I/O, wasm visualization, object contracts, or MPST monitors.
