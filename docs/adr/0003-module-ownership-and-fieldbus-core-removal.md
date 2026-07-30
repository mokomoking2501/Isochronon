# ADR-0003：模块所有权与 fieldbus_core 删除

## Status

Accepted — 2026-07-30

## Context

`fieldbus_core` 同时拥有 profile、协议 adapter、provider harness、manifest asset、evidence 和命令入口。`ObserverBackend` 又让 Concord/协议 AST 承担动态 trace adapter。结果是协议、对象语义、执行和 assurance 的依赖方向不稳定。

## Decision

- 删除 `fieldbus_core`，不留 re-export；
- `isocontract` 拥有单对象语义；
- Concord 拥有持久 `GlobalProtocol` 和 projection；
- 新 `isoconformance` 消费 contract/protocol/Lockwire trace；
- provider 拥有 wire binding、normalization、manifest、runner 和 commissioning action；
- profile 独立拥有行业状态机和 reusable semantic assets；
- IsoProject 不依赖 provider；
- composition root 显式导入 provider；
- 新 `isocontent` 只拥有 canonical bytes/content digest。

## Consequences

- `ObserverBackend`、重复 choreography contract step 和 `profile_core` 设想删除；
- CIA 402 只保留 profile-owned state machine；
- workspace 外 fixture 验证公开 `.mbti`、SemVer 和 interface version；
- 实验阶段不提供 `Legacy`、`V2`、alias 或 `#deprecated`。
