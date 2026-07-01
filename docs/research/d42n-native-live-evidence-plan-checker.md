# D42N Native Live Evidence Plan Checker 研究

## 范围
- 任务：为 D41N 生成的 live evidence plan 增加独立 checker。
- 运行阶段：native live validation 前置审计；checker 本身必须 no-live。
- 证据类别：本地 JSON、命令文本、SHA256、readiness summary、preflight manifest、Npcap discovery stdout。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| live plan generator | `scripts/native-live-evidence-plan.ps1` | 生成 `live-evidence-plan.json` 与 `live-evidence-plan.commands.txt`，记录 readiness/manifest/discovery hash、候选 interface、runner/checker 命令与 policy。 | 采纳并加固 | D42 要验证这些字段与外部文件仍一致。 |
| readiness gate | `scripts/native-readiness-gate.ps1` | `readiness-summary.json` 证明 no-live readiness 已通过。 | 采纳 | live plan 只能建立在 `status=passed` 的 readiness evidence 上。 |
| preflight manifest | `scripts/native-live-preflight.ps1` | no-live readiness manifest 记录 `live_attempt_permitted=false` 与 Npcap discovery stdout。 | 采纳 | checker 必须拒绝从 live-attempt manifest 生成的计划。 |
| manifest checker | `scripts/check-native-preflight-manifest.ps1` | live run 后可用 `-RequireLiveAttempt -RequireLiveEvidenceFields` 等 policy 审计 manifest。 | 采纳 | D42 plan checker 只审计将要执行的命令，不替代 live run 后的 manifest checker。 |
| D1V locked evidence | `TASKS.md` | 真实 raw frame、pcap/tshark、权限实跑、设备互操作与认证仍 blocked。 | 保留 | D42 不执行生成命令，不产生 live evidence。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 计划审计入口 | `scripts/check-native-live-evidence-plan.ps1` | PowerShell script | 与既有 manifest/pcap/TShark checker 风格一致，保持脚本层证据包审计。 |
| provenance 校验 | readiness/manifest/discovery/command text SHA256 | plan JSON | 证明计划没有脱离 D40N/D41N 生成时的输入。 |
| command text 一致性 | JSON command 与 `.commands.txt` exact-match | plan checker | 防止人工复制的命令文件与 JSON 里的审计字段漂移。 |
| ready gate | `-RequireReady` | checker switch | 允许 no-interface plan 作为草稿通过基础检查，也允许实机前强制已选中已发现 interface。 |

## 风险与开放问题
- checker 只能证明计划和输入证据包自洽；用户执行命令后的真实 NIC 行为仍必须由 live preflight manifest、pcap/TShark checker 和外部设备证据证明。
- `ready-unlisted-interface` 只在显式 `-AllowUnlistedInterface` 下允许；正常实机路径应优先选择 discovery 里已有的 Npcap interface。
- D42 不执行 `live-evidence-plan.commands.txt`，不应被记录为 live validation。

## 实现目标
- `scripts/check-native-live-evidence-plan.ps1`：校验 plan schema、hash、status、interface、runner/checker 参数、command text。
- `scripts/native-live-evidence-plan.ps1`：把 command text SHA256 写入 plan。
- `lockwire/README.mbt.md`：增加 live plan checker 命令。
- `TASKS.md`：归档 D42N，保留 D1V blocker。

## 来源
- `scripts/native-live-evidence-plan.ps1`，访问日期 2026-07-02：D41N plan schema 与 command text 输出。
- `scripts/native-readiness-gate.ps1`，访问日期 2026-07-02：readiness summary 来源。
- `scripts/native-live-preflight.ps1`，访问日期 2026-07-02：preflight manifest 与 live runner 命令。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-02：checker 风格与 live evidence policy。
- `TASKS.md`，访问日期 2026-07-02：D1V locked validation 边界。
