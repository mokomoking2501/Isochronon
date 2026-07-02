# D66 STM32/ThreadX 板级证据计划研究

## 范围

- 任务：把 D59 的 STM32/ThreadX HAL skeleton 进一步收束成可审计的板级证据计划，明确后续实机需要哪些 BSP、ThreadX build、MAC/CAN/UART smoke、trace artifact 和 oracle/checker。
- 运行阶段：Lockwire `real-embedded` / `reactor.threadx` / HAL delivery。
- 证据类别：本地代码、本地计划文档、已有 D57-D59 研究记录；不包含真实 BSP 编译、ThreadX 板级运行、MAC/CAN/UART 抓包、pcap/tshark 或设备互操作证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D57 readiness matrix | `lockwire/driver/driver.mbt` | 已把 `stm32-threadx` 作为目标放入 readiness matrix，但只记录 HAL/reactor gate 和 blocker。 | 采纳 | D66 继续沿用目标名，不重新定义 driver catalog。 |
| D58 target handoff plan | `scripts/link-readiness-handoff-target-plan.ps1` | `stm32-threadx` 只输出 `status=blocked` 和 no-command plan。 | 采纳 | D66 要解释 blocked plan 需要哪些 evidence slot，而不是生成 host live command。 |
| D59 HAL skeleton | `lockwire/hal/threadx_skeleton.mbt` | 已有 clock/irq/dma/mac/can-fd/uart/frame-pool 七类 hook、package trimming 和 no-sim/no-wasm 约束。 | 采纳 | D66 直接消费 hook catalog，形成 evidence requirement/report。 |
| `docs/clock-layer.md` | `P3` 与 ThreadX-R52 段落 | 真实 ThreadX 路径需要硬件计数器、比较中断、同片 ESC 夹逼和 δ_probe 标定。 | 部分采纳 | 当前只记录 clock evidence slot，不做实际标定。 |
| 本地 `rs485_tcp` 参考 | `docs/research/d59-embedded-threadx-hal-skeleton.md` 已引用 | ThreadX/NetX deferred call、SRAM DMA buffer、board stats、RTU queue 和协议/RTOS 分离经验。 | 采纳 | D66 把这些经验转成 board diagnostics / UART / trace artifact requirement。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 证据条目 | `ThreadxEvidenceRequirement` | `lockwire/hal` public API | 每个真实后续验收项都有 id、hook、artifact/checker、blocked reason。 |
| 证据类别 | `ThreadxEvidenceKind` | tests / root facade / README | 区分 BSP profile、ThreadX build、clock/irq/dma、MAC/CAN/UART smoke、trace artifact、oracle。 |
| 聚合报告 | `ThreadxEvidencePlanReport` | `threadx_evidence_plan_report()` | 本地报告能证明所有条目仍 blocked、hook 引用有效、无 live evidence claim。 |

## 风险与开放问题

- 真实 BSP/EIDE/ThreadX 工程不在本轮实现；任何 `present=true` 都必须等待板级命令、日志、trace artifact 和 checker。
- STM32F4 RS485 参考不能直接证明 MAC/CAN-FD；它只提供 ThreadX/NetX/UART/diagnostics 交付经验。
- 后续如果接 EIDE，需要另建 guarded board-runner/checker，而不是让 D66 report 直接执行编译或烧录。

## 实现目标

- `lockwire/hal/threadx_evidence_plan.mbt`：新增板级证据 requirement 与 report。
- `lockwire/hal/hal_test.mbt`：覆盖 evidence count、hook 引用、blocked/live 边界和必需 smoke/oracle 类别。
- `lockwire/Lockwire.mbt`、`lockwire/README.mbt.md`、`TASKS.md`：re-export、文档和任务回填。

## 来源

- `lockwire/hal/threadx_skeleton.mbt`，访问日期 2026-07-03：D59 hook skeleton 与裁剪边界。
- `docs/research/d59-embedded-threadx-hal-skeleton.md`，访问日期 2026-07-03：本地 `rs485_tcp` 参考采纳记录。
- `docs/research/d58-link-readiness-handoff-target-selector.md`，访问日期 2026-07-03：`stm32-threadx` blocked no-command handoff。
- `docs/clock-layer.md`，访问日期 2026-07-03：ThreadX clock/δ_probe/P3 实机标定边界。
