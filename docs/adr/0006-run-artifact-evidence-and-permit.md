# ADR-0006：运行工件、证据与授权分离

## Status

Accepted, partially superseded — 2026-08-01

全局 evidence level 和 `OperationPermit` 命名已由 [ADR-0009](0009-scoped-assurance-and-live-authorization.md) 取代。单一 `RunArtifactBundle`、三个持久端口、运行证据不自动授权等决定继续有效。

## Context

report、artifact bundle、operator evidence、policy report、file fact、capability flag 和 allow-live gate 曾在不同包中混合。证据如果能授权，或配置能自称 verified，就无法审计实际外部副作用。

## Decision

一次 terminal execution 只有一个 canonical `RunArtifactBundle`；所有 report/read view 是 projection。证据只记录 typed claim 与 provenance，不能自动授权。本文当时命名的 `OperationPermit` 已由 ADR-0009 收敛为 one-time exact `RunPermit`。

持久化端口只保留 `ProjectRevisionStore`、`RunJournalStore`、`ArtifactStore`。中断 live run 只固化 incomplete artifact，不自动恢复。

## Consequences

- 删除 self-proof boolean、production PolicyReport/SmokeReport/FileFact/source scanning；
- Rejection、ExecutionFailure、ConformanceVerdict、FaultOutcome 分离；
- budget exhaustion 不 silent clamp；
- trace 为 loss/terminal 预留容量；
- assurance tools 从生产 API 外验证 bundle。
- scoped claim、policy/grant 和一次性 `RunPermit` 的新口径见 ADR-0009。
