# Isochronon 架构文档入口

> 本文件自 2026-07-30 起只作为索引。此前 v2/v3.x 混合文档同时承担理论推导、目标架构、实现状态和路线图，已由分层文档取代。历史内容仍可通过 Git 历史查阅；不要把旧章节号作为当前规范。

## 当前规范

- [规范架构入口](architecture/README.md)
- [职责边界](architecture/boundaries.md)
- [领域模型](architecture/domain-model.md)
- [项目检查与激活](architecture/project-activation.md)
- [运行与链路](architecture/runtime-and-link.md)
- [组合与 provider](architecture/composition.md)
- [时间、TSN 与 IEEE 802.1AS](architecture/time-and-tsn.md)
- [Object Contract、Concord 与一致性](architecture/conformance.md)
- [工件、证据与授权](architecture/artifacts-and-evidence.md)
- [Workbench 与应用端口](architecture/workbench.md)
- [模块依赖 DAG](architecture/module-dag.md)
- [裁决台账](architecture/decision-ledger.md)

## 决策、状态与迁移

- [ADR 目录](adr/README.md)
- [当前能力基线](status/current-capabilities.md)
- [架构重置迁移计划](migration/architecture-reset.md)
- [规范术语](../CONTEXT.md)
- [AR0 研究记录](research/ar0-architecture-documentation-baseline.md)
- [任务状态](../TASKS.md)

## 历史计划

- [Lockwire v1.2 历史计划](lockwire-plan.md)
- `docs/clock-layer.md`
- `docs/research/`

历史计划只提供推导和实现背景。当前能力以代码、公开 `.mbti`、current status 和 `TASKS.md` 为准；目标架构以 `docs/architecture/` 和未被取代的 Accepted ADR 为准。
