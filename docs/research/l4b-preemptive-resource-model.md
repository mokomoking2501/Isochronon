# L4B 抢占式资源模型研究

## 范围
- 任务：`L4B-PREEMPTIVE-RESOURCE-MODEL`
- 运行阶段：Lockwire 离线 simulation/resource 层
- 证据类别：本地

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `TASKS.md` | `L4B-PREEMPTIVE-RESOURCE-MODEL` | 要求 `PriorityResource` / `PreemptiveResource`、interrupt/cancel trace、deadline overrun、resource exhaustion report、同 seed 稳定，且不接真实 OS scheduler。 | 采纳 | 这是当前 dev-loop 的直接验收口径。 |
| `docs/lockwire-plan.md` | §6.4、§15 L4 | Resource 只表达节点内部 CPU、DMA、buffer、queue 等拥塞点，不替代 Medium；`PreemptiveResource` 抢占必须显式产生 interrupt/cancel 事件；Resource 不得调用真实时间或 OS 调度器。 | 采纳 | 限定 L4B 为离线确定性资源模型，避免把协议介质或 OS 调度混入 resource 层。 |
| `lockwire/resource/resource.mbt` | `Resource`、`Container`、`Store` | 已有 FIFO `Resource::request/release`、容量 snapshot、`preempt()` 计数，但没有 owner、priority、victim、deadline、cancel 事件或 report。 | 部分采纳 | 保持 M4 基础 API 兼容，在同包新增并行的抢占模型。 |
| `lockwire/scenario/scenario.mbt` | `Event`、`cancel`、`timeout` | 已有 deterministic `SimEnv` 和 event cancellation，但当前 `Resource` 抢占没有把 cancellation 映射为 resource trace。 | 采纳边界 | L4B 先把 resource-level interrupt/cancel 写进 trace/report；后续可再把等待 event 与 `AnyOf` 组合深化。 |
| `lockwire/trace/trace.mbt` | `TraceLog`、`TraceEvent`、`TraceDirection::Resource` | 已有 resource trace direction、portable digest 和 golden text。 | 采纳 | 复用 trace digest 证明同 seed 稳定。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 请求形状 | `PriorityResourceRequest` | owner、priority、amount、deadline、preemptible | 明确“谁在抢资源”和“是否可被抢占”，避免只有计数。 |
| 授权形状 | `PriorityResourceLease` | resource、owner、amount、priority、granted_at、deadline、preemptible | release、victim 选择和 report 都能引用同一 lease。 |
| 事件词汇 | `PreemptiveResourceEventKind` / `PreemptiveResourceEvent` | grant、queue、preempt、interrupt、cancel、deadline_overrun、resource_exhaustion、release | 把 plan 要求的 interrupt/cancel 与 deadline/resource exhaustion 变成一等 trace 证据。 |
| 模型本体 | `PriorityResource` / `PreemptiveResource` | priority FIFO、preemptive request/release/check_deadlines/report | `PriorityResource` 保留非抢占优先级队列；`PreemptiveResource` 负责高优先级抢占低优先级 lease。 |
| 报告 | `PreemptiveResourceReport` | `passes()`、`to_text()`、digest、trace | 让 L4B 可以像 L4A fault campaign 一样被本地测试和 TASKS 回填引用。 |

## 风险与开放问题
- 本轮不把 resource waiting event 与 `AnyOf` / timeout 做深度组合，只先把 resource-level queue/deadline/cancel 证据落进 trace/report。
- 本轮不接真实 OS scheduler，不声明 hard real-time、线程抢占或 live I/O evidence。
- 本轮只支持“单个 victim 释放后足以满足请求”的抢占；需要多个 victim 合并释放才够的请求会继续排队，避免产生半取消状态。
- `PriorityResource` 与 `PreemptiveResource` 的 priority 约定采用数值越小优先级越高，匹配 `docs/lockwire-plan.md` 示例中的 `priority = -10`。

## 实现目标
- `lockwire/resource/preemptive.mbt`：新增 priority/preemptive resource 模型、事件、报告和 fixture。
- `lockwire/resource/resource_test.mbt`：覆盖高优先级抢占、interrupt/cancel trace、deadline/resource exhaustion、同 seed 稳定和 no OS scheduler。
- `lockwire/Lockwire.mbt`：导出新增 public API。
- `lockwire/README.mbt.md`：更新 resource 包角色说明。

## 来源
- `TASKS.md`，访问日期 2026-07-03：当前 Open 任务 `L4B-PREEMPTIVE-RESOURCE-MODEL`。
- `docs/lockwire-plan.md`，访问日期 2026-07-03：Resource/PreemptiveResource 设计边界与 L4 验收。
- `lockwire/resource/resource.mbt`，访问日期 2026-07-03：基础 Resource/Container/Store 实现。
- `lockwire/scenario/scenario.mbt`，访问日期 2026-07-03：deterministic SimEnv/Event/cancel 行为。
- `lockwire/trace/trace.mbt`，访问日期 2026-07-03：resource trace 与 digest 行为。
