# D73 底层 live evidence 完成态验收研究

## 范围

- 任务：在 D72 no-live verification kit 之后，增加一个顶层 live evidence completion package/checker，用于未来实机人员提交 Windows/Npcap、Linux raw socket、STM32/ThreadX 三类真实证据后一次性验收。
- 运行阶段：底层 link driver / provider harness / embedded board evidence 的完成态验收阶段。
- 证据类别：本地 checker 编排、JSON summary、日志哈希、D72 kit checker、guarded live run checker、ThreadX board evidence checker；不直接执行 live I/O。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D72 verification kit | `scripts/bottom-layer-live-verification-kit.ps1` | 生成 no-live 顶层验证包，记录 D70 target suite、D71 provider manifest、blocked live evidence 和 provider CLI 迁移要求。 | 采纳 | D73 必须先确认交接包本身可复验，不能绕过 provider seam 和 no-live 边界。 |
| D72 kit checker | `scripts/check-bottom-layer-live-verification-kit.ps1` | 可校验 kit schema、hash、digest、blocked id、fieldbus seam 和 no-live flags。 | 采纳 | D73 复用它作为 source kit gate。 |
| guarded live run checker | `scripts/check-native-live-evidence-guarded-run.ps1` | 可要求 `-RequireLiveExecution`、`-RequireReadyBundle`、`-RequireExecutedLiveCommands`，并可要求 pcap artifact/TShark policy。 | 采纳 | Windows/Npcap 与 Linux raw 的完成态不应只看文件存在，必须复验真实 guarded live command 已执行。 |
| ThreadX board evidence checker | `scripts/check-threadx-board-evidence-summary.ps1` | 可用 `-RequireCompleteEvidence` 要求 10 项 board requirement 均 present 且 live evidence present。 | 采纳 | STM32/ThreadX 完成态由板级 evidence summary 证明。 |
| pcap/TShark checker | `scripts/check-native-pcap-tshark.ps1` | 对真实 pcap artifact 运行 Wireshark/TShark parser 并输出 `tshark_check=PASS`。 | 间接采纳 | D73 不直接解析 pcap，而是要求 guarded run checker 的 bundle/summary 已开启 TShark policy。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| completion 生成 | `scripts/bottom-layer-live-evidence-completion.ps1` | `-KitPath ... -WindowsGuardedRunSummaryPath ... -LinuxGuardedRunSummaryPath ... -ThreadXBoardEvidenceSummaryPath ...` | 只检查既有 evidence artifacts，不打开 NIC、不编译 BSP，可在无实机时输出 blocked summary。 |
| completion 校验 | `scripts/check-bottom-layer-live-evidence-completion.ps1` | `-SummaryPath ... -RequireComplete` 或 `-RequireBlocked` | 让 CI/人工审计区分“验收入口存在但证据缺失”和“真实底层已闭环”。 |
| Windows/Linux host evidence | guarded live run summary | completion generator | 复用现有 live runner safety gate，避免 D73 重新解释 live command stdout。 |
| STM32/ThreadX evidence | board evidence summary | completion generator | 复用 D66-D69 的 board evidence schema 和 10 项 requirement。 |

## 风险与开放问题

- D73 默认缺真实 evidence 时必须保持 `blocked-missing-evidence`，不能伪装成完成。
- `-RequireComplete` 只有在 D72 kit、Windows guarded live summary、Linux guarded live summary、STM32/ThreadX complete board summary 全部通过时才可 PASS。
- D73 本身不执行 live I/O；真实 NIC、Linux raw socket 权限、ThreadX BSP build/flash、TShark 和设备互操作仍必须由外部实机过程产出 artifacts。

## 实现目标

- `scripts/bottom-layer-live-evidence-completion.ps1`：编排 D72 kit checker、Windows/Linux guarded run checker 和 ThreadX board evidence checker，输出 completion summary。
- `scripts/check-bottom-layer-live-evidence-completion.ps1`：复核 completion summary、命令日志、artifact hash、target 覆盖和 complete/blocked policy。
- `lockwire/README.mbt.md`：记录 blocked dry-run 与未来 complete evidence 命令。
- `TASKS.md`：归档 D73，并保留真实 evidence blocker。

## 来源

- `scripts/check-bottom-layer-live-verification-kit.ps1`，访问日期 2026-07-03：D72 kit checker。
- `scripts/check-native-live-evidence-guarded-run.ps1`，访问日期 2026-07-03：host guarded live evidence checker。
- `scripts/check-threadx-board-evidence-summary.ps1`，访问日期 2026-07-03：STM32/ThreadX complete evidence checker。
- `scripts/check-native-pcap-tshark.ps1`，访问日期 2026-07-03：TShark artifact oracle。
