# D68 STM32/ThreadX 板级证据模板生成器研究

## 范围

- 任务：在 D67 checker 之后补一个 blocked/no-live `board.evidence-summary.json` 模板生成器，让后续板级实跑从固定 schema 开始，而不是手写 JSON。
- 运行阶段：Lockwire `real-embedded` / `reactor.threadx` / HAL delivery 的 evidence runbook 准备阶段。
- 证据类别：本地脚本、本地 JSON 模板、本地 checker 复验；不包含真实 BSP 编译、烧录、MAC/CAN/UART 板级运行或外部 oracle。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D66 evidence plan | `lockwire/hal/threadx_evidence_plan.mbt` | 10 个 requirement 已固定 id、kind、hook、artifact slot 和 checker id。 | 采纳 | D68 的模板必须镜像这 10 项，不新增或省略条目。 |
| D67 summary checker | `scripts/check-threadx-board-evidence-summary.ps1` | 校验 `lockwire.threadx-board-evidence-summary.v1`、blocked/no-live 和 future complete-evidence policy。 | 采纳 | D68 生成后可立刻用 `-RequireBlockedPlan -RequireNoLiveEvidence` 复验。 |
| D58 target handoff | `scripts/link-readiness-handoff-target-plan.ps1` | `stm32-threadx` 仍是 blocked/no-command target。 | 采纳 | D68 只生成 evidence template，不把 embedded target 变成 live command。 |
| native evidence 模板/计划脚本 | `scripts/native-live-evidence-plan.ps1` 等 | 先生成可归档 JSON，再由 checker 复验，live 执行另由 guarded runner 负责。 | 部分采纳 | D68 沿用“生成 artifact + checker”形状，但不实现 board runner。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 模板生成 | `scripts/threadx-board-evidence-summary-template.ps1` | `-OutDir ... -BoardId ... -Check` | 给后续 EIDE/ThreadX runner 一个稳定起点。 |
| 摘要 digest | `summary_digest` | checker 可复算 | 防止 evidence summary 在归档后静默漂移。 |
| no-live policy | 所有 requirement 默认 `status=blocked`、`live_evidence_present=false` | D68 本地验证 | 明确模板不是实机 evidence。 |

## 风险与开放问题

- 模板只证明 schema 和 checker wiring；不能证明 BSP、ThreadX build、MAC/CAN/UART、clock calibration 或 embedded trace 已经存在。
- 未来 complete summary 应由 board-runner 填写 `present`、artifact path、SHA256 与 bytes，而不是人工随意改模板。
- `BoardId` 默认是 placeholder；真实运行前必须替换为具体板卡/工程标识。

## 实现目标

- `scripts/threadx-board-evidence-summary-template.ps1`：生成 blocked/no-live summary，并可选调用 D67 checker。
- `lockwire/README.mbt.md`：记录模板生成和 checker 命令。
- `TASKS.md`：归档 D68，并保持真实嵌入式验证 blocker。

## 来源

- `lockwire/hal/threadx_evidence_plan.mbt`，访问日期 2026-07-03：D66 requirement 固定集合。
- `scripts/check-threadx-board-evidence-summary.ps1`，访问日期 2026-07-03：D67 checker schema 与 policy。
- `scripts/link-readiness-handoff-target-plan.ps1`，访问日期 2026-07-03：`stm32-threadx` blocked/no-command 目标边界。
- `scripts/native-live-evidence-plan.ps1`，访问日期 2026-07-03：生成 artifact 后再由 checker 复验的脚本形状。
