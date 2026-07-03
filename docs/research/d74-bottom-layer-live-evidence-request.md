# D74 底层 live evidence 采集请求包研究

## 范围

- 任务：在 D73 completion gate 之后，生成面向实机验证人员的 evidence request package，列出 Windows/Npcap、Linux raw socket、STM32/ThreadX 需要提交的 artifact、命令顺序和最终 completion gate。
- 运行阶段：底层 live evidence 采集前的交接阶段。
- 证据类别：本地 JSON request、commands text、D72 kit hash/digest；不执行 live I/O。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D72 verification kit | `scripts/bottom-layer-live-verification-kit.ps1` | 生成 no-live 底层验证总包，记录三目标 handoff 与 provider seam。 | 采纳 | request 必须绑定某个 kit，避免采集命令脱离当前 workspace 状态。 |
| D73 completion gate | `scripts/bottom-layer-live-evidence-completion.ps1` | 检查 D72 kit、Windows guarded run、Linux guarded run、ThreadX complete summary，并输出 complete/blocked。 | 采纳 | request 的最终命令应直接调用 D73 completion gate。 |
| native live bundle/runner | `scripts/native-live-evidence-bundle.ps1`、`scripts/run-native-live-evidence-bundle.ps1` | 可为 Npcap/raw-socket 生成 bundle 并在显式授权后运行 guarded live command。 | 采纳 | request 需要给出 host 侧采集命令，但只作为 operator command。 |
| ThreadX board evidence | `scripts/threadx-board-evidence-summary-template.ps1`、`scripts/check-threadx-board-evidence-summary.ps1` | 可生成 blocked 模板，并在实机后要求 `-RequireCompleteEvidence`。 | 采纳 | request 区分模板起点与最终 complete checker。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| request 生成 | `scripts/bottom-layer-live-evidence-request.ps1` | `-KitPath ... -WindowsInterfaceName ... -LinuxInterfaceName ... -BoardId ...` | 输出所有采集命令和 artifact slot，不执行它们。 |
| request 校验 | `scripts/check-bottom-layer-live-evidence-request.ps1` | `-RequestPath ... -RequireVerificationKit -RequireAllTargets -RequireCompletionCommand` | 复核命令数量、目标覆盖、live command 标记、kit hash/digest 与 request digest。 |
| 命令文本 | `bottom-layer-live-evidence-request.commands.txt` | operator handoff | 让现场人员直接复制命令，同时保留 JSON 可审计结构。 |

## 风险与开放问题

- request 包中有两条 `may_open_device_when_run=true` 命令，但它们只在 operator 手动执行时打开设备；生成器/checker 本身不打开 NIC。
- ThreadX 模板命令仍只是 blocked 起点；真正完成必须由板级 runner 填入 10 项 artifact 后通过 `-RequireCompleteEvidence`。
- 如果后续增加 SocketCAN、TAP 或串口 live target，应扩展 request target 列表并同步 checker。

## 实现目标

- `scripts/bottom-layer-live-evidence-request.ps1`：生成 request JSON 和 commands text。
- `scripts/check-bottom-layer-live-evidence-request.ps1`：校验 request schema、kit hash/digest、三目标覆盖、10 条命令、live command 标记和 completion command。
- `lockwire/README.mbt.md`：记录 request 生成和校验命令。
- `TASKS.md`：归档 D74。

## 来源

- `scripts/bottom-layer-live-verification-kit.ps1`，访问日期 2026-07-03：D72 source kit。
- `scripts/bottom-layer-live-evidence-completion.ps1`，访问日期 2026-07-03：D73 final completion gate。
- `scripts/native-live-evidence-bundle.ps1`，访问日期 2026-07-03：host evidence bundle 生成。
- `scripts/run-native-live-evidence-bundle.ps1`，访问日期 2026-07-03：guarded live execution。
- `scripts/threadx-board-evidence-summary-template.ps1`，访问日期 2026-07-03：ThreadX board evidence template。
