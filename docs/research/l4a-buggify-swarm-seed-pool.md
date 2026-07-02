# L4A Buggify Swarm Seed Pool 研究

## 范围
- 任务：增加 deterministic buggify 与 seed-pool/fault-campaign runner。
- 运行阶段：offline fault campaign；不进入 real hot path，不接真实 I/O。
- 证据类别：本地 Lockwire fault/scenario/trace 代码、本地计划文档。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| fault 基础原语 | `lockwire/fault/fault.mbt` | 已有 `FaultPlan`、`FaultRule`、`FaultSchedule`、`FaultHit`、`FaultReport`，覆盖 delay/drop/corrupt/duplicate/reorder 与 topology partition/heal trace label。 | 采纳 | L4A 可复用现有 FaultPlan，不需要新建 medium 或协议语义。 |
| scenario 调度 | `lockwire/scenario/scenario.mbt` | `SimEnv` 提供 seed、事件调度、checkpoint。 | 暂不直接接入 | L4A 首轮只做 fault campaign report；后续 L4B/L4C 再把资源/coverage 接进 scenario。 |
| trace 证据 | `lockwire/trace/trace.mbt` | `TraceLog` 与 `SimDigest` 可生成稳定 digest。 | 采纳 | campaign 可输出 triggered buggify case 的 trace fixture，验证同 seed pool 稳定。 |
| Lockwire 计划 | `docs/lockwire-plan.md` §6.3/§9.3/§15 L4 | 要求 buggify、swarm、seed pool、失败 seed 报告、shrink/report，但 Fault 默认不进入生产热路径。 | 采纳 | 本轮实现本地 deterministic runner，并把 shrink 明确为可审计占位。 |
| 架构文档 | `docs/Isochronon-architecture.md` §5/§7 | 强调 seed 可复现、swarm、coverage 与 FaultNic/RecordingNic 运行期组合。 | 采纳边界 | 本轮只做 seed pool/report，不声称 coverage 或真实后端差分。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| buggify gate | `BuggifyGate` | `lockwire/fault` | 用 point id、threshold、FaultKind 声明逻辑路径扰动，不碰协议包。 |
| seed pool | `SwarmSeedPool` | campaign runner/tests | 明确 seed 集合，保证同一 seed pool 结果稳定。 |
| 单例结果 | `FaultCampaignCase` | report/text/trace | 记录 seed、point、triggered、fault hit、digest、failure summary。 |
| 战役报告 | `FaultCampaignReport` | `run_buggify_swarm_seed_pool` | 汇总 triggered point、first failure、digest、shrink placeholder 与 no-real-hot-path flag。 |
| trace fixture | `buggify_swarm_trace_fixture` | tests / 后续 observe | 只把 triggered case 写成 Fault trace event，不伪装 Tx/Rx。 |

## 风险与开放问题
- shrink 只实现可审计占位：返回 first failure seed，不声称完整最小化。
- coverage 统计另由 L4C 承接；本轮只记录触发点与 seed/failure histogram 的基础字段。
- buggify 编译消除机制仍未定；本轮 API 明确 `real_hot_path=false`，不进入 native/live 路径。

## 实现目标
- `lockwire/fault/fault.mbt`：新增 buggify gate、seed pool、campaign case/report、runner、trace fixture、text report。
- `lockwire/fault/fault_test.mbt`：覆盖同 seed pool 稳定、失败 seed/point/hit/digest、shrink placeholder、trace fixture。
- `lockwire/Lockwire.mbt`：re-export 新 API。
- `lockwire/README.mbt.md`：说明 L4A 离线 campaign 边界。
- `TASKS.md`：归档 L4A，保留 L4C coverage 与后续 real/live 边界。

## 来源
- `TASKS.md`，访问日期 2026-07-03：L4A 验收项。
- `lockwire/fault/fault.mbt`，访问日期 2026-07-03：现有 `FaultPlan` / `FaultHit` / `FaultReport`。
- `lockwire/scenario/scenario.mbt`，访问日期 2026-07-03：本轮暂不接入的 scenario seed/checkpoint 先例。
- `lockwire/trace/trace.mbt`，访问日期 2026-07-03：`TraceLog` 与 digest 证据形状。
- `docs/lockwire-plan.md`，访问日期 2026-07-03：§6.3 buggify、§9.3 swarm、§15 L4。
- `docs/Isochronon-architecture.md`，访问日期 2026-07-03：seed/swarm/coverage 与 FaultNic 边界。
