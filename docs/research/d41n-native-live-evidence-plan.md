# D41N Native Live Evidence Plan 研究

## 范围
- 任务：在 D40N no-live readiness gate 之后，生成可审查的 live evidence command plan。
- 运行阶段：native live validation 前置计划；脚本本身必须 no-live。
- 证据类别：本地 readiness summary、preflight manifest、Npcap discovery stdout、计划 JSON、命令文本。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| readiness gate | `scripts/native-readiness-gate.ps1` | 生成 `readiness-summary.json`，强制 no-live preflight 与 checker policy 全通过。 | 采纳 | live plan 必须从已通过的 no-live readiness 证据包开始。 |
| preflight manifest | `scripts/native-live-preflight.ps1` | no-live 运行记录 `npcap interface discovery`、stdout 路径、环境快照、命令 hash 与 `live_attempt_permitted=false`。 | 采纳 | discovery stdout 可作为候选 interface 来源；manifest 可证明计划来源不是 live run。 |
| manifest checker | `scripts/check-native-preflight-manifest.ps1` | live 证据包可要求 `-RequireLiveAttempt -RequireLiveEvidenceFields -RequirePcapArtifactChecks -RequirePcapTSharkChecks`。 | 采纳 | live plan 应直接输出 runner 与 checker 两条命令，避免实机后漏审计 gate。 |
| README 手动命令 | `lockwire/README.mbt.md` | 已列出 readiness、live preflight、checker 命令，但 interface 选择和 checker 参数仍靠人工拼接。 | 扩展 | 用户目标是“随时连网卡验证”；需要把拼命令步骤变成可审查计划。 |
| D1V locked evidence | `TASKS.md` | live raw frame、pcap/tshark、权限实跑、设备互操作与认证仍 blocked。 | 保留 | D41N 只生成计划，不打开 NIC，不替代实机 evidence。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 计划入口 | `scripts/native-live-evidence-plan.ps1` | PowerShell script | 复用现有 runner/checker，不引入新 MoonBit API。 |
| interface 来源 | readiness manifest 的 `npcap interface discovery` stdout | `candidate_interfaces` | 避免重复探测；保留 discovery hash 与 provenance。 |
| 输出形态 | `live-evidence-plan.json` 与 `live-evidence-plan.commands.txt` | `_build/lockwire-live-preflight/plans` | JSON 可归档，命令文本可人工复核后执行。 |
| 安全边界 | `executes_live_io=false`、placeholder interface、warnings | plan schema | 计划生成器本身不打开 NIC；未传 interface 时不伪造 ready。 |

## 风险与开放问题
- 生成的命令文本被用户执行后会打开 NIC；脚本必须在输出中标记 `may_open_nic_when_run=true`。
- interface 的 `likely_physical` 只能基于名称启发式判断，不能替代用户确认实际网口接线。
- TShark、pcap artifact、权限实跑和设备互操作仍由 live run 后的 manifest/checker evidence 证明；D41N 本身不解除 D1V。

## 实现目标
- `scripts/native-live-evidence-plan.ps1`：读取 readiness 输出，生成 live runner/checker plan。
- `lockwire/README.mbt.md`：增加 D40N 之后、live run 之前的 plan 入口。
- `TASKS.md`：归档 D41N，回填 no-live 与 D1V 边界。

## 来源
- `scripts/native-readiness-gate.ps1`，访问日期 2026-07-02：D40N readiness summary 入口。
- `scripts/native-live-preflight.ps1`，访问日期 2026-07-02：live/no-live runner 与 manifest 生成入口。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-02：live evidence policy checker。
- `lockwire/README.mbt.md`，访问日期 2026-07-02：当前命令面。
- `TASKS.md`，访问日期 2026-07-02：D1V locked validation 边界。
