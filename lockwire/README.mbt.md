# Lockwire

Lockwire is the first MoonBit workspace member in the Isochronon framework. It is a deterministic run-test substrate for simulation, replay, fault injection, and future native/wasm differential runs.

## Package Structure

| Package | Layer | M0 role |
| --- | --- | --- |
| `core` | Core contracts | MVP stage and backend profile vocabulary |
| `clock` | Clock layer | Clock package placeholder for P0-CLOCK-KERNEL |
| `sim` | Simulation | PDES package placeholder |
| `scenario` | Scenario layer | Event/scenario package placeholder |
| `trace` | Trace/replay | Trace package placeholder |
| `fault` | Fault injection | Fault package placeholder |
| `resource` | Resource modeling | Resource package placeholder |
| `observe` | Observation | Probe/metric package placeholder |
| `cmd/main` | CLI | Smoke entry point |

## Quick Start

Run from the workspace root:

```bash
moon check
moon test
moon run lockwire/cmd/main
```

```mbt check
///|
test "readme smoke" {
  inspect(project_name, content="Lockwire")
  assert_eq(package_ids().length(), 8)
}
```

## Current Boundary

M0 only establishes package shape, public smoke vocabulary, and local validation. It does not implement PDES scheduling, trace replay, fault injection, resource contention, native I/O, wasm visualization, object contracts, or MPST monitors.

