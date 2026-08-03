# ADR-0009：Scoped Assurance 与 Live Authorization

## Status

Accepted — 2026-08-01

Amended — 2026-08-04：policy canonical schema v2 将 runnable-independent claim
requirement 与 admission scope 分离，消除 policy/runnable digest 循环；不保留 v1
compatibility alias。

Supersedes ADR-0006 中的全局 evidence level 和 `OperationPermit` 命名；保留 ADR-0006 的单一 `RunArtifactBundle`、三个持久端口和证据/权限分离原则。

## Context

`Compiled`、`ContractTested`、`LoopbackVerified`、`DeviceVerified` 被作为一个全局递增等级后，会把机制能力、测试 provenance、设备/操作 scope、环境约束和运行授权压成一个值。它既不能说明验证了哪个 operation，也可能被误用为 production/live 准入。

真实验证还存在 bootstrap 问题：首次采集证据不能要求自己尚未产生的 claim，但仍必须获得本次外部 effect 的明确授权。另一方面，已有 claim 也不能永久授权再次打开 NIC 或驱动物理设备。

## Decision

1. 删除目标架构中的 `BackendEvidenceLevel`、`RequiredEvidenceLevel` 和全局 `DeviceVerified`。
2. 引入窄 `isoassurance`，用 atomic scoped `VerificationClaim`、显式 `AssurancePolicy`、typed `AssuranceAssessment` 和短期 deterministic `AssuranceGrant` 表达外部验证。
3. claim 使用 Ed25519 v1 签名，支持 append-only signed revocation/supersession；private key 只存在于独立 verifier process。
4. 区分 `VerificationRun` 与 `ProductionRun`。VerificationRun 可以在没有既有 claim 时运行；ProductionRun 必须满足 exact AssuranceGrant。
5. 所有 live run 都另需一次性 exact `RunPermit`。permit 只授权封闭 `OperationEffect` set，不代表 evidence、capability 或 assurance。
6. admission 在外部 effect 发生前校验并原子消费 permit；permit 一旦消费，失败也必须留下 incomplete artifact。
7. runtime/provider/Workbench 不得自签 claim，也不得把 provider observation、capability boolean 或 UI override 当作 assurance。
8. `ClaimRequirement` 只固定 claim operation、environment 和 verifier；policy 另行固定
   production admission operation/environment。grant 派生时用请求的 exact runnable
   digest 合成每个完整 claim scope，wrong subject 和未消费 claim/disposition 都拒绝。
9. concrete policy 由 deployment/composition root 持有，Project/RunProfile 只保存 exact
   policy ref。placeholder digest 不能签发可用于 ProductionRun 的 claim。

## Consequences

- `RunnableRevision` 固定 implementation、binding、requirements 和 budgets，但不携带“已验证”等级，也不消费 permit；
- Workbench 分别展示 configured、permit、run、assessment、claim、grant 和 artifact；
- claim scope 可以独立覆盖 link I/O、identity operation、cyclic exchange、timing 等，不相互升级；
- production policy 只接受 exact compatible claims，拒绝 latest-wins、rank comparison 和缺失/corrupt evidence blob；
- 当前代码中的全局 evidence enum/field、`OperationPermit` 和相关 project gate 必须在 AR7 breaking migration 中替换，不保留 compatibility alias。

完整规范见 [真实 Backend、验证运行与 Assurance](../architecture/real-backend-and-assurance.md)。
