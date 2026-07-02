# L4C 故障战役覆盖率报告研究

## 范围
- 任务：`L4C-COVERAGE-FAULT-CAMPAIGN-REPORT`
- 运行阶段：Lockwire 离线 fault/swarm report 层
- 证据类别：本地

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `TASKS.md` | `L4C-COVERAGE-FAULT-CAMPAIGN-REPORT` | 要求增加 scenario count、fault point coverage、branch label coverage、seed failure histogram、first-failure digest，不做完整代码覆盖工具。 | 采纳 | 这是当前 dev-loop 的直接验收口径。 |
| `docs/lockwire-plan.md` | §9.3、§9.4、§13.4、§15 L4 | swarm 输出包括 trace digest、rng step digest、coverage、fault hit map、safety/liveness verdict 和 shrunk seed；覆盖率应来自 scenario/fault/resource/event 组合。 | 采纳 | L4C 先实现 report-level coverage，不引入外部 fuzzing 或 live backend。 |
| `docs/Isochronon-architecture.md` | §4 清单、§7 路线图 | 长线提到 `moon coverage` 可作为 swarm 元指标，但本地任务明确不做编译器级 coverage。 | 拒绝进入本轮 | `moon coverage` 属于后续元指标，不应该冒充本轮 report evidence。 |
| `lockwire/fault/fault.mbt` | `FaultCampaignReport` / `FaultCampaignCase` | L4A 已有 seed pool、buggify gate、case digest、failure summary、first failure 和 trace fixture。 | 采纳 | 覆盖率可以从现有 case matrix 推导，避免新增 runner 语义。 |
| `lockwire/observe/observe.mbt` | `Probe` / `TraceSink` / `MetricSink` | observe 只记录事实，不解释协议语义。 | 采纳 | branch label coverage 只统计显式 label，不做协议 verdict。 |
| `lockwire/scenario/scenario.mbt` | `SimEnv` / `Event` / checkpoint | scenario 层已有 deterministic execution 与 digest 口径。 | 采纳 | `scenario_count` 可以先按 seed × fault point case 计数表达。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 覆盖报告 | `FaultCampaignCoverageReport` | `fault_campaign_coverage_report(report)` | 在 L4A report 上追加统计层，不改变 fault execution。 |
| 故障点覆盖 | `FaultPointCoverage` | point id、case count、triggered count、covered | 能比较 seed pool/gate 变化对 fault point hit 的影响。 |
| 分支标签覆盖 | `BranchLabelCoverage` | required/observed branch label hit count | 使用显式 label 统计 `triggered`、`not-triggered`、`failed`、`survived` 与 fault kind，不冒充代码覆盖。 |
| seed 失败直方图 | `SeedFailureHistogramBucket` | seed、case count、failure count、first failure digest | 让同一 campaign 的 failure 分布可归档、可比较。 |
| 证据边界 | `compiler_coverage_evidence=false` / `external_fuzzing_evidence=false` | report flags 与 README/TASKS | 明确本轮不运行 `moon coverage`、不接外部 fuzzing、不中断 D1V/W5V blocked 边界。 |

## 风险与开放问题
- 本轮 coverage 是 report-level label coverage，不是编译器语句/分支覆盖率。
- 本轮不实现 shrink 最小化，只沿用 L4A 的 first-failure placeholder。
- 本轮不接 live backend、real hot path、pcap/tshark 或外部 fuzzing。
- 后续如接 `moon coverage`，应作为独立元指标字段，不能覆盖本轮 label coverage 的含义。

## 实现目标
- `lockwire/fault/fault.mbt`：新增 coverage report 类型、统计函数、文本输出和 stable digest。
- `lockwire/fault/fault_test.mbt`：覆盖 coverage pass、文本 schema、seed pool 变化可比较。
- `lockwire/Lockwire.mbt`：导出新增 public API。
- `lockwire/README.mbt.md`：更新 fault 包角色与边界说明。
- `TASKS.md`：归档 L4C，保留非 live/non-compiler coverage 边界。

## 来源
- `TASKS.md`，访问日期 2026-07-03：当前 Open 任务 `L4C-COVERAGE-FAULT-CAMPAIGN-REPORT`。
- `docs/lockwire-plan.md`，访问日期 2026-07-03：swarm 输出、scenario fault campaign、L4 长线目标。
- `docs/Isochronon-architecture.md`，访问日期 2026-07-03：`moon coverage` 长线元指标边界。
- `lockwire/fault/fault.mbt`，访问日期 2026-07-03：L4A fault campaign case/report 结构。
- `lockwire/observe/observe.mbt`，访问日期 2026-07-03：Probe/TraceSink/MetricSink 只记录事实的边界。
- `lockwire/scenario/scenario.mbt`，访问日期 2026-07-03：deterministic scenario/checkpoint 口径。
