# D45N Native Live Evidence Bundle Checker 研究

## 范围

- 任务：为 D44N `bundle-summary.json` 增加独立 checker。
- 运行阶段：插网卡前和归档后二次审计；checker 本身必须 no-live。
- 证据类别：本地 JSON、stdout/stderr log、artifact SHA256、readiness summary、preflight manifest、live evidence plan。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D44N bundle wrapper | `scripts/native-live-evidence-bundle.ps1` | 顺序执行 readiness、plan、plan checker，并写 `bundle-summary.json`，其中包含 command records、artifact path/bytes/SHA256、`executes_live_io=false`。 | 采纳 | checker 的输入应是这份 summary，而不是重新推导目录结构。 |
| D42N plan checker | `scripts/check-native-live-evidence-plan.ps1` | 对 plan JSON、command text 和来源证据做 SHA256/policy 校验，输出 `plan_check=PASS`。 | 采纳 | bundle checker 应确认 D42N checker 已在同一个 bundle 中通过。 |
| D23N manifest checker | `scripts/check-native-preflight-manifest.ps1` | 对 manifest command log、hash、no-live/live policy 做二次审计。 | 采纳风格 | D45N 沿用 fail-fast 输出 `bundle_check=PASS/FAIL` 与 `error=...`。 |
| D1V locked evidence | `TASKS.md` | 真实 raw frame、pcap/tshark、权限实跑、设备互操作和认证仍 blocked。 | 保留 | D45N 只验证 bundle 自洽，不生成 live evidence。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| bundle schema gate | `scripts/check-native-live-evidence-bundle.ps1 -BundleSummaryPath PATH` | PowerShell checker | 与现有 preflight/plan checker 风格一致。 |
| artifact hash gate | 校验 summary 中每个 artifact 的 path、present、bytes、SHA256 | 本地文件系统 | 防止归档移动、复制或手工编辑后 summary 与文件脱节。 |
| policy gate | `-RequireReady`、`-AllowUnlistedInterface`、`-RequirePcapArtifactChecks`、`-RequirePcapTSharkChecks` | checker flags | 让 no-interface bundle 和 ready bundle 使用同一 checker，但实机前可强制 ready。 |
| failure bundle gate | `-AllowFailedPipeline` | checker flags | 允许审计负例 summary，但默认要求 pipeline passed。 |

## 风险与开放问题

- checker 只能证明 D44N bundle 与本地 artifacts 自洽；不会证明 live runner 执行结果。
- `ready` 状态取决于 D41N 从 Npcap discovery stdout 解析到的候选 interface；真实网卡是否接线、权限是否足够仍属于 D1V。
- `-RequirePcapTSharkChecks` 只证明计划要求 TShark gate；实际 TShark 解析仍发生在 live runner 之后。

## 实现目标

- `scripts/check-native-live-evidence-bundle.ps1`：新增 bundle summary checker。
- `scripts/native-live-evidence-bundle.ps1`：修正 D44N artifact array emission，确保 summary 真正列出每个 artifact。
- `lockwire/README.mbt.md`：Quick Start 与 native 说明补充 checker 命令。
- `TASKS.md`：归档 D45N，保留 D1V blocker。

## 来源

- `scripts/native-live-evidence-bundle.ps1`，访问日期 2026-07-02：D44N bundle summary schema。
- `scripts/check-native-live-evidence-plan.ps1`，访问日期 2026-07-02：plan checker 输出和 policy 风格。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-02：manifest checker fail-fast 风格。
- `TASKS.md`，访问日期 2026-07-02：D1V locked validation 边界。
