# D69 STM32/ThreadX 板级证据交接包研究

## 范围

- 任务：把 D68 的 blocked/no-live `board.evidence-summary.json` 模板和 D67 checker 串成可归档的 handoff artifact，让未来 EIDE/ThreadX board runner 有固定交接入口。
- 运行阶段：Lockwire `real-embedded` / `reactor.threadx` / HAL delivery 的 evidence handoff 阶段。
- 证据类别：本地 PowerShell 脚本、本地 JSON handoff、命令文本、日志哈希、D67 checker 复验；不包含真实 BSP 编译、烧录、MAC/CAN/UART 板级运行或外部 oracle。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D66 evidence plan | `lockwire/hal/threadx_evidence_plan.mbt` | 固定 10 个 STM32/ThreadX board evidence requirement、artifact slot 与 checker id。 | 采纳 | D69 的 handoff 只能引用这 10 项，不能自行扩大或缩小验收面。 |
| D67 summary checker | `scripts/check-threadx-board-evidence-summary.ps1` | 可校验 blocked/no-live summary，也为未来 complete evidence 包提供 `-RequireCompleteEvidence`。 | 采纳 | D69 checker 复用它验证 source summary，而不是复制 requirement 规则。 |
| D68 template generator | `scripts/threadx-board-evidence-summary-template.ps1` | 生成 blocked/no-live summary，并可用 `-Check` 立即调用 D67 checker。 | 采纳 | D69 以它作为 handoff 的 source artifact 生成步骤。 |
| D58 target handoff | `scripts/link-readiness-handoff-target-plan.ps1` | `stm32-threadx` 仍是 blocked/no-command target。 | 采纳并补强 | D69 不把它变成 live target，只补 board evidence handoff package。 |
| native live handoff 链 | `scripts/native-live-evidence-handoff-plan.ps1`、`scripts/check-native-live-evidence-handoff-plan.ps1` | 生成 JSON + commands text + checker，默认不执行 live I/O。 | 部分采纳 | D69 沿用 handoff/checker 形状，但所有命令均 `may_open_device_when_run=false`。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| handoff 生成 | `scripts/threadx-board-evidence-handoff-plan.ps1` | `-OutDir ... -BoardId ...` | 一次性生成 source summary、日志、commands text 和 handoff JSON。 |
| handoff 校验 | `scripts/check-threadx-board-evidence-handoff-plan.ps1` | `-PlanPath ... -RequireNoLiveExecution -RequireBlockedTemplate` | 复算 JSON/commands/log hash，并再次调用 D67 checker 验证 blocked/no-live summary。 |
| 未来实机交接 | `threadx complete board evidence summary checker` command | handoff commands text | 把未来 board-run package 的后置验收命令固定下来，但当前不执行、不声称完成。 |
| live 边界 | `executes_live_io=false`、`may_open_device_now=false`、所有 command `may_open_device_when_run=false` | handoff JSON/checker | 板级构建、烧录和 MAC/CAN/UART smoke 仍必须由未来 board runner 明确产出 evidence。 |

## 风险与开放问题

- D69 只证明 handoff artifact 可生成、可校验、可复跑；不能证明 BSP、ThreadX build、board smoke、embedded trace 或外部 oracle 已经存在。
- `-RequireCompleteEvidence` 命令只适用于未来 board-run package；对当前 blocked 模板直接运行应失败。
- 如果未来 runner 改写 summary schema，必须同步 D67/D69 checker，不能只改生成器。

## 实现目标

- `scripts/threadx-board-evidence-handoff-plan.ps1`：生成 D69 handoff JSON、commands text、source summary 与 no-live check logs。
- `scripts/check-threadx-board-evidence-handoff-plan.ps1`：校验 D69 handoff schema、hash、command shape、source summary 和 no-live policy。
- `lockwire/README.mbt.md`：记录 handoff 生成与校验命令。
- `TASKS.md`：归档 D69，并保留真实嵌入式验证 blocker。

## 来源

- `lockwire/hal/threadx_evidence_plan.mbt`，访问日期 2026-07-03：D66 requirement 固定集合。
- `scripts/check-threadx-board-evidence-summary.ps1`，访问日期 2026-07-03：D67 summary checker 与 complete-evidence policy。
- `scripts/threadx-board-evidence-summary-template.ps1`，访问日期 2026-07-03：D68 blocked/no-live summary 模板生成器。
- `scripts/link-readiness-handoff-target-plan.ps1`，访问日期 2026-07-03：`stm32-threadx` target-level blocked handoff 边界。
- `scripts/native-live-evidence-handoff-plan.ps1`，访问日期 2026-07-03：JSON + commands text + checker 的 handoff 形状参考。
