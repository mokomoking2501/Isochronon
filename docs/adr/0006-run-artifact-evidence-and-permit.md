# ADR-0006：运行工件、证据与授权分离

## Status

Accepted — 2026-07-30

## Context

report、artifact bundle、operator evidence、policy report、file fact、capability flag 和 allow-live gate 曾在不同包中混合。证据如果能授权，或配置能自称 verified，就无法审计实际外部副作用。

## Decision

一次 terminal execution 只有一个 canonical `RunArtifactBundle`；所有 report/read view 是 projection。`EvidenceEntry` 只记录 typed claim 与 provenance；`OperationPermit` 才能授权 exact 外部 effect。

持久化端口只保留 `ProjectRevisionStore`、`RunJournalStore`、`ArtifactStore`。中断 live run 只固化 incomplete artifact，不自动恢复。证据等级固定为 `Compiled`、`ContractTested`、`LoopbackVerified`、`DeviceVerified`。

## Consequences

- 删除 self-proof boolean、production PolicyReport/SmokeReport/FileFact/source scanning；
- Rejection、ExecutionFailure、ConformanceVerdict、FaultOutcome 分离；
- budget exhaustion 不 silent clamp；
- trace 为 loss/terminal 预留容量；
- assurance tools 从生产 API 外验证 bundle。
