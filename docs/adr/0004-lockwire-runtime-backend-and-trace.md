# ADR-0004：Lockwire 运行、Backend 与 Trace

## Status

Accepted — 2026-07-30

## Context

现有 Lockwire 同时存在 Link Session、live transport、Medium family、trace/transcript、observe、reactor、OS/HAL descriptor、fault trace adapter 和多种测试/证据表面。ADR-0001 固定了 Frame-first Link Session，但未完成运行聚合、backend lifecycle 和单一事实日志的收敛。

## Decision

生产 I/O seam 统一为 lease-oriented `LinkBackend`。组合顺序固定为：

```text
LinkSession -> RecordingBackend -> FaultBackend
            -> SimBackend | ReplayBackend | NativeBackend
```

顺序进入运行配置和 trace。`MediumModel` 只用于离线 simulation，`SimulationKernel` 独占 virtual clock/event queue。运行事实只写 `RunTrace`，所有 replay/pcap/timeline/metric/conformance input 均为 projection。

fault、scenario 和 resource 分别收敛为单一 engine/process/等待模型。删除 `lockwire/observe`、生产通用 os/hal/reactor、旧 live transport 和全局 plugin/handler registry。

本 ADR 延续 ADR-0001 的 Frame-first seam，但取代其中作为目标架构的 `Run Epoch`、provider harness composition 和 transcript 多真相表达。

## Consequences

- buffer lease/copy/zero-copy 能力必须可审计；
- target facilities 由 target-specific registration 持有；
- host mock 仅能进入测试 composition；
- 同一 runner seam 必须覆盖 sim/replay/fault/native；
- native/device evidence 仍需独立证明。
