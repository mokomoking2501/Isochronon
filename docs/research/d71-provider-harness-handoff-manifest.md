# D71 Provider Harness Handoff Manifest 研究

## 范围

- 任务：把 `fieldbus_core/cmd/main harness-handoffs` 的 no-live provider handoff inventory 变成可归档 manifest，并提供独立 checker。
- 运行阶段：`fieldbus_core/*_harness` provider delivery seam；承接 MoonECAT 与 PROFINET live CLI ownership，但不执行 live I/O。
- 证据类别：本地 MoonBit CLI、PowerShell manifest、stdout/stderr 日志、SHA256、manifest checker；不包含真实 NIC、pcap/tshark、设备互操作、认证、EtherCAT live run 或 PROFINET AR 会话 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D64 ownership report | `fieldbus_core/moonecat_master_harness/harness.mbt`、`fieldbus_core/profinet_master_harness/harness.mbt` | 已登记 MoonECAT 与 PROFINET live command handoff、capability、binding、manual evidence slot 与 no-live 默认。 | 采纳 | D71 不重新定义 ownership，只归档现有 descriptor 输出。 |
| D65 CLI entry | `fieldbus_core/cmd/main/main.mbt` | `harness-handoffs --provider all|moonecat|profinet` 输出 provider summary 与每个 handoff line。 | 采纳 | 这是 provider seam 的当前用户入口，适合作为 manifest source command。 |
| D70 suite pattern | `scripts/multitarget-link-evidence-handoff-suite.ps1` | 生成 summary JSON、commands text、日志 hash 与 checker。 | 采纳 | D71 复用同类归档形状，但只针对 provider harness CLI。 |
| 协议栈边界裁决 | `docs/research/d64-provider-harness-live-cli-ownership.md` | 协议栈保持零 `lockwire` 依赖；组合只发生在 `fieldbus_core/*_harness`。 | 采纳 | manifest 必须显式记录 `protocol_stack_dependency=none` 与 `provider_harness_boundary=fieldbus_core/*_harness`。 |
| package boundary checker | `scripts/check-package-boundaries.ps1` | `provider-harness-descriptor-only` 规则禁止 `fieldbus_core/*_harness` import `mokomoking2501/lockwire/driver/native`。 | 采纳并修正 | D71 归档 provider seam 时顺带把 harness descriptor 降为字符串级 session kind，避免 provider harness 直接依赖 native runtime。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| manifest 生成 | `scripts/provider-harness-handoff-manifest.ps1` | `-OutDir ... -Provider all -Target wasm-gc` | 运行 no-live CLI，归档 stdout/stderr、commands text、provider/handoff rows 与 digest。 |
| manifest 校验 | `scripts/check-provider-harness-handoff-manifest.ps1` | `-ManifestPath ... -RequireNoLiveExecution -RequireBothProviders -RequireEvidenceSlots` | 二次检查 no-live flags、两 provider 覆盖、evidence slot、hash 与 `fieldbus_core` seam。 |
| evidence slot policy | `manual_evidence_slot` 必填 | checker | 让后续实机人员能把 live run/pcap/checker 结果回填到稳定 slot，而不是散落在协议栈 CLI。 |
| 双向零依赖 | `protocol_stack_dependency=none`、provider summary `lockwire_dependency_count=0` | manifest/checker | 防止 provider handoff 归档误变成协议栈直接依赖 Lockwire 或 Lockwire 枚举协议栈。 |

## 风险与开放问题

- D71 只证明 provider handoff inventory 可归档和复验；不能证明 MoonECAT/PROFINET adapter wrapper 已真实 open/send/recv/close。
- `manual_evidence_slot` 只是未来 live evidence 的归档槽，不代表已有实机 evidence。
- PROFINET AR 会话语义继续由上位机分支托管；本轮只处理 fieldbus harness ownership 与证据入口。

## 实现目标

- `scripts/provider-harness-handoff-manifest.ps1`：运行 `moon run fieldbus_core/cmd/main --target wasm-gc -- harness-handoffs --provider ...` 并生成 manifest。
- `scripts/check-provider-harness-handoff-manifest.ps1`：校验 manifest schema、no-live policy、provider/handoff 覆盖、日志 hash、evidence slot 和 digest。
- `fieldbus_core/*_harness`：移除对 `mokomoking2501/lockwire/driver/native` 的直接 import，把 native session kind 改为 descriptor 字符串。
- `lockwire/README.mbt.md`：记录 provider harness manifest 生成和校验命令。
- `TASKS.md`：归档 D71，并保留真实验证 blocker。

## 来源

- `TASKS.md`，访问日期 2026-07-03：D64-D70 状态、真实验证 blocker 与无 Open 队列。
- `fieldbus_core/cmd/main/main.mbt`，访问日期 2026-07-03：provider handoff CLI 输出形状。
- `fieldbus_core/moonecat_master_harness/harness.mbt`，访问日期 2026-07-03：MoonECAT handoff descriptor。
- `fieldbus_core/profinet_master_harness/harness.mbt`，访问日期 2026-07-03：PROFINET handoff descriptor。
- `scripts/multitarget-link-evidence-handoff-suite.ps1`，访问日期 2026-07-03：manifest/log/hash/checker 归档样式参考。
- `scripts/check-package-boundaries.ps1`，访问日期 2026-07-03：provider harness descriptor-only 包边界规则。
