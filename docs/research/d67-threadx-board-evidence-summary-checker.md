# D67 STM32/ThreadX 板级证据汇总校验器研究

## 范围

- 任务：把 D66 中的 `check-threadx-board-evidence-summary` 从 checker id 变成可运行脚本，校验未来板级 evidence summary 的 schema、requirement 覆盖、artifact/hash/status 与 live policy。
- 运行阶段：Lockwire `real-embedded` / `reactor.threadx` / HAL delivery 的证据归档阶段。
- 证据类别：本地脚本、本地 synthetic JSON/artifact 验证；不包含真实 BSP 编译、烧录、MAC/CAN/UART 板级运行或外部抓包。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D66 evidence plan | `lockwire/hal/threadx_evidence_plan.mbt` | 定义 10 个 ThreadX board evidence requirement，每项有 id、kind、hook、artifact slot、checker id 和 blocked reason。 | 采纳 | D67 的 checker 以这 10 个 requirement 为固定期望集合。 |
| D66 研究记录 | `docs/research/d66-embedded-threadx-evidence-plan.md` | 明确 D66 不执行 BSP/build/board smoke，后续需要 guarded board-runner/checker。 | 采纳 | D67 先补 checker，不构造 runner 或 live 执行。 |
| 目标 handoff checker | `scripts/check-link-readiness-handoff-target-plan.ps1` | PowerShell checker 使用 schema、target、digest、错误收集和 PASS/FAIL 输出。 | 采纳 | D67 沿用同类脚本风格，便于放进后续 handoff/runbook。 |
| native manifest checker | `scripts/check-native-preflight-manifest.ps1` | 支持 no-live/live policy switch、日志/artifact SHA256、字段级 policy 检查。 | 部分采纳 | D67 需要同样区分 `-RequireBlockedPlan`、`-RequireCompleteEvidence` 与 `-RequireNoLiveEvidence`。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 汇总 schema | `lockwire.threadx-board-evidence-summary.v1` | `scripts/check-threadx-board-evidence-summary.ps1 -SummaryPath ...` | 让未来 EIDE/ThreadX runner 输出可审计 JSON，而不是只散落日志。 |
| blocked plan policy | `-RequireBlockedPlan -RequireNoLiveEvidence` | 当前本地 synthetic 验证和 D58/D66 blocked handoff | 能证明 checker 不会把缺板子证据误判成通过。 |
| complete evidence policy | `-RequireCompleteEvidence` | 未来板级归档后运行 | 要求 10 项均 `present`、artifact 存在、SHA256/bytes 匹配、live evidence flag 为 true。 |

## 风险与开放问题

- checker 只能审计已归档 artifact，不会编译 EIDE/ThreadX 工程、烧录板子或打开外设。
- 当前 synthetic complete case 只验证脚本能力，不代表真实板级 MAC/CAN/UART/RS-485 或 clock calibration 已经存在。
- 后续若添加 board-runner，应让 runner 产出同一 schema，再由本 checker 作为后置验收。

## 实现目标

- `scripts/check-threadx-board-evidence-summary.ps1`：新增 board evidence summary checker。
- `lockwire/README.mbt.md`：登记 checker 用法和 live 边界。
- `TASKS.md`：归档 D67，并保持 `D57V`、`L2D`、`R1V` 的真实验证 blocker。

## 来源

- `lockwire/hal/threadx_evidence_plan.mbt`，访问日期 2026-07-03：D66 requirement 固定集合。
- `docs/research/d66-embedded-threadx-evidence-plan.md`，访问日期 2026-07-03：D66 后续 checker 边界。
- `scripts/check-link-readiness-handoff-target-plan.ps1`，访问日期 2026-07-03：PowerShell checker 输出形状。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-03：no-live/live policy switch 与 artifact hash 经验。
