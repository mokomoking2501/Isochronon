# Isochronon 规范架构

本目录描述 Isochronon 的**目标架构**。它是后续 breaking migration 的规范输入，不代表当前代码已经完成迁移。

## 文档优先级

发生冲突时按以下顺序解释：

1. 本目录的规范架构；
2. 已接受且未被后续 ADR 取代的 `docs/adr/`；
3. `docs/status/current-capabilities.md` 中固定到具体提交的当前事实；
4. `docs/migration/architecture-reset.md` 中的迁移顺序；
5. 历史计划和研究记录。

`TASKS.md` 只表达工作状态，不重新定义领域语义。代码、公开 `.mbti` 和验证证据决定“当前实现了什么”。

## 阅读路径

- [职责边界](boundaries.md)
- [领域模型](domain-model.md)
- [项目检查与激活](project-activation.md)
- [运行与链路](runtime-and-link.md)
- [真实 Backend、验证运行与 Assurance](real-backend-and-assurance.md)
- [EtherCAT 与 MoonECAT 产品闭环](ethercat-and-moonecat.md)
- [组合与 provider](composition.md)
- [时间、TSN 与 802.1AS](time-and-tsn.md)
- [Object Contract、Concord 与一致性](conformance.md)
- [工件、证据与授权](artifacts-and-evidence.md)
- [Workbench 与应用端口](workbench.md)
- [模块依赖 DAG](module-dag.md)
- [术语入口](glossary.md)
- [裁决台账](decision-ledger.md)

当前状态和迁移：

- [当前能力基线](../status/current-capabilities.md)
- [架构重置迁移](../migration/architecture-reset.md)
- [历史架构入口](../Isochronon-architecture.md)
- [Lockwire 历史计划](../lockwire-plan.md)

## 规范写法

- `MUST` / “必须”：实现和测试必须满足；
- `MUST NOT` / “不得”：禁止出现；
- `SHOULD` / “应”：除非 ADR 记录例外，否则遵守；
- “当前”：只允许出现在 status、migration 或带提交锚点的证据中；
- “目标”：本目录定义的迁移终态。
