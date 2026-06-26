# Lockwire

Lockwire is the first MoonBit workspace member in the Isochronon framework. It is a deterministic run-test substrate for simulation, replay, fault injection, and future native/wasm differential runs.

## Package Structure

| Package | Layer | Current role |
| --- | --- | --- |
| `core` | Core contracts | Frame/Endpoint/Medium/Reactor contracts, event ordering helpers |
| `clock` | Clock layer | Clock package placeholder for P0-CLOCK-KERNEL |
| `sim` | Simulation | Deterministic P2P smoke runner |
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

```mbt check
///|
test "p2p digest smoke" {
  let run = run_p2p_demo(seed=42)
  assert_eq(run.events.length(), 2)
  assert_true(same_seed_digest_stable(seed=42))
}
```

## Current Boundary

M1 establishes the minimal protocol-agnostic core contracts and a deterministic P2P simulation smoke runner. It does not implement full PDES parallelism, FramePool zero-copy ownership, trace replay, fault injection, resource contention, native I/O, wasm visualization, object contracts, or MPST monitors.
