# Isochronon

Isochronon is a MoonBit workspace and framework for deterministic run-test simulation, replay, fault injection, and conformance work. The first implemented workspace member is `lockwire`.

## Package Structure

| Workspace path | Layer | M0 role |
| --- | --- | --- |
| `moon.work` | Workspace manifest | Lists MoonBit member modules |
| `lockwire/` | Lockwire module | Deterministic run-test substrate skeleton |
| `lockwire/core` | Core contracts | MVP stage and backend profile vocabulary |
| `lockwire/clock` | Clock layer | Clock package placeholder for P0-CLOCK-KERNEL |
| `lockwire/sim` | Simulation | PDES package placeholder |
| `lockwire/scenario` | Scenario layer | Event/scenario package placeholder |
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

M0 only establishes package shape, public smoke vocabulary, and local validation. It does not implement PDES scheduling, trace replay, fault injection, resource contention, native I/O, wasm visualization, object contracts, or MPST monitors.
