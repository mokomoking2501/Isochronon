# ADR-0008：Lockwire Ethernet gPTP 子系统

## Status

Accepted — 2026-07-30

## Context

IEEE 802.1AS 不只是 timestamp primitive：它包含时间同步协议、时钟源选择、port/state behavior 和时序损伤指示。与此同时，把工业 TSN profile、CNC/CUC 或 PROFINET 参数放入 Lockwire 会破坏协议中立边界。

## Decision

Lockwire 保留通用 clock/time-domain core，并增加通用 `time_sync` measurement/servo seam；可选 `lockwire/ethernet/gptp` 拥有 IEEE 802.1AS 协议引擎和 Ethernet timestamp binding。

gPTP 输出 offset、rate ratio、path delay、uncertainty、clock quality、time-base change、sync loss 等通用 facts 并写入 RunTrace。IEC/IEEE 60802、YANG/CNC/CUC、PROFINET mapping 和工程配置留在 profile/provider/IsoProject。

## Consequences

- TSN capability 不用单一 bool 表示；
- logical event order 仍由 SimulationKernel/event ID 决定；
- sim/loopback 不证明 hardware timestamp accuracy；
- gPTP 采用同一 sim/replay/fault/native backend matrix；
- 实现与真实测量安排在 AR7，AR2 只稳定 generic time-sync seam。
