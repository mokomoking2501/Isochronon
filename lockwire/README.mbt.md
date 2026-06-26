# Lockwire

Lockwire is the first MoonBit workspace member in the Isochronon framework. It is a deterministic run-test substrate for simulation, replay, fault injection, and future native/wasm differential runs.

## Package Structure

| Package | Layer | Current role |
| --- | --- | --- |
| `core` | Core contracts | Frame/Endpoint/Medium/Reactor contracts, event ordering helpers |
| `clock` | Clock layer | Clock package placeholder for P0-CLOCK-KERNEL |
| `sim` | Simulation | Deterministic P2P smoke runner |
| `scenario` | Scenario layer | Deterministic SimEnv/Event/ProcessHandle combinators |
| `trace` | Trace/replay | Recording/Replay/TraceLog digest and golden text |
| `fault` | Fault injection | Fault package placeholder |
| `resource` | Resource modeling | Resource package placeholder |
| `observe` | Observation | TraceSink/MetricSink/TimelineProbe hook |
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

```mbt check
///|
test "scenario event smoke" {
  let env = SimEnv::new(seed=7)
  let slow = timeout(env, Duration::from_ns(10L))
  let fast = spawn(env, name="fast", fn(_env) { () })
  let race = any_of(env, [slow, fast.event()])
  let result = env.run_until_event(race)
  assert_eq(result.winner_id, fast.event().id())
  assert_true(slow.is_pending())
}
```

```mbt check
///|
test "trace replay smoke" {
  let frame = Frame::acquire(id=1).filled(payload=b"x")
  let tx = TxEvent::make(
    id=1,
    vtime=VTime::from_ns(0L),
    channel_id=ChannelId(1),
    seq=1,
    source=EndpointId(1),
    target=EndpointId(2),
    frame~,
  )
  let recording = Recording::new()
  ignore(
    recording.record_tx(
      tx,
      seed=42,
      rng_step=1,
      clock_domain="sim",
      node_id="n1",
      medium_id="p2p",
      backend=@core.SimNative,
    ),
  )
  let replay = Replay::from_log(recording.get_log())
  assert_eq(replay.remaining(), 1)
  assert_eq(
    replay.digest(seed=42).state_digest,
    recording.digest(seed=42).state_digest,
  )
}
```

## Current Boundary

M3 establishes the minimal offline trace/replay layer above the M1 core and M2 scenario/event layer. It does not implement full PDES parallelism, FramePool zero-copy ownership, pcapng import/export, fault injection, resource contention, native I/O, wasm visualization, object contracts, or MPST monitors.
