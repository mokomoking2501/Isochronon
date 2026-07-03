# D70 多目标链路证据交接套件研究

## 范围

- 任务：把 Windows/Npcap、Linux raw/UDP/pcap、STM32/ThreadX target handoff 与 D69 board evidence handoff 聚合成一个可归档 suite。
- 运行阶段：Lockwire 底层 link driver / target handoff / embedded board evidence 的 no-live 交接阶段。
- 证据类别：本地 PowerShell 脚本、本地 JSON suite、命令文本、日志哈希、target checker 与 ThreadX handoff checker 复验；不包含真实 NIC、Linux raw socket 权限实跑、STM32 BSP 编译、烧录、MAC/CAN/UART 运行、pcap/tshark 或设备互操作。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D57 readiness matrix | `lockwire/driver/driver.mbt` | 已把 `windows-npcap`、`linux-raw`、`stm32-threadx` 统一到 target matrix。 | 采纳 | D70 的 target 集合必须与 matrix 保持一致。 |
| D58 target handoff | `scripts/link-readiness-handoff-target-plan.ps1` | 可分别生成三目标 handoff plan；Windows/Linux 是 guarded future live command，STM32/ThreadX 是 blocked no-command plan。 | 采纳 | D70 不重新定义 target plan，只批量生成和检查。 |
| D58 target checker | `scripts/check-link-readiness-handoff-target-plan.ps1` | 校验 host target command shape、embedded blocked reason、commands text hash 与 plan digest。 | 采纳 | D70 对每个 target 复用现有 checker。 |
| D69 board evidence handoff | `scripts/threadx-board-evidence-handoff-plan.ps1` | 为 STM32/ThreadX board evidence 生成 blocked/no-live summary handoff。 | 采纳 | D58 只处理 target-level blocked plan；D70 需要额外附上 board evidence package。 |
| D69 handoff checker | `scripts/check-threadx-board-evidence-handoff-plan.ps1` | 校验 board evidence handoff 的 source summary、日志和 command shape。 | 采纳 | D70 复用它，而不是把 board evidence 规则复制进 suite。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| suite 生成 | `scripts/multitarget-link-evidence-handoff-suite.ps1` | `-OutDir ... -BoardId ...` | 一次生成三目标 handoff、ThreadX board evidence handoff、commands text、日志和 summary。 |
| suite 校验 | `scripts/check-multitarget-link-evidence-handoff-suite.ps1` | `-SummaryPath ... -RequireNoLiveExecution -RequireHostTargets -RequireEmbeddedBlocked` | 复算 suite/target/threadx/hash，并检查三目标状态与 no-live policy。 |
| host target policy | `windows-npcap` / `linux-raw` status `needs-interface` 或 `ready` | suite checker | 表达主机全链路还需真实接口名/权限，但 handoff 形状已经可审计。 |
| embedded policy | target `stm32-threadx` 为 `blocked`，board evidence 为 `blocked-template-ready` | suite checker | 区分 target-level BSP blocker 和 board evidence handoff contract。 |

## 风险与开放问题

- D70 只让三目标 handoff 一键生成和审计；不能证明真实 Npcap capture、Linux raw socket 权限、pcap/tshark、STM32/ThreadX build 或板级 I/O。
- Windows/Linux target plan 中包含 future guarded live command；suite 只检查这些命令形状，不执行它们。
- 后续如果增加 SocketCAN/TAP/serial live adapter，应该新增 target 或扩展 suite，而不是把它混入现有三目标状态。

## 实现目标

- `scripts/multitarget-link-evidence-handoff-suite.ps1`：批量生成 D58 三目标 handoff 和 D69 board evidence handoff，并输出 suite summary。
- `scripts/check-multitarget-link-evidence-handoff-suite.ps1`：校验 suite schema、三目标覆盖、hash、日志、target checker 与 no-live policy。
- `lockwire/README.mbt.md`：记录 suite 生成和校验命令。
- `TASKS.md`：归档 D70，并保留真实验证 blocker。

## 来源

- `lockwire/driver/driver.mbt`，访问日期 2026-07-03：D57 三目标 readiness matrix。
- `scripts/link-readiness-handoff-target-plan.ps1`，访问日期 2026-07-03：D58 target handoff 生成器。
- `scripts/check-link-readiness-handoff-target-plan.ps1`，访问日期 2026-07-03：D58 target handoff checker。
- `scripts/threadx-board-evidence-handoff-plan.ps1`，访问日期 2026-07-03：D69 board evidence handoff 生成器。
- `scripts/check-threadx-board-evidence-handoff-plan.ps1`，访问日期 2026-07-03：D69 board evidence handoff checker。
