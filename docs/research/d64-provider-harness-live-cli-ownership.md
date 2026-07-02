# D64 Provider Harness Live CLI Ownership 研究

## 范围
- 任务：审查并补齐 provider harness 的 live CLI ownership，保持 MoonECAT 与 profinet_master 协议栈零 `lockwire` 依赖。
- 运行阶段：`fieldbus_core/*_harness` provider delivery seam；本轮只登记 no-live handoff、capability 与 manual evidence slot。
- 证据类别：本地代码与本地参考协议栈；不包含真实 NIC、pcap/tshark、设备互操作、认证或 PROFINET AR 会话 evidence。

## 设计裁决
- 迁移面保持窄：MoonECAT 的 protocol/runtime 只依赖 `pub(open)` trait，profinet_master 的 DCP/RPC/frame 等协议包已经是 sans-I/O；两边只有 `cmd/main` 与少量 root facade 曾触碰自有 FFI。
- D1 的 `protocol_import_free` 边界保持对称：`lockwire` 不认识具体协议栈，协议栈也不依赖 `lockwire`，组合只发生在 `fieldbus_core/*_harness` provider seam。
- MoonECAT 保持独立模块身份与 LGPL 发布边界；不把 `lockwire` 作为协议栈依赖，便于后续独立发布和替换 provider delivery。
- 成本集中在 live CLI ownership：MoonECAT 的 `list-if`/`scan`/`run`/diagnostic 命令与 profinet_master 的 `rpc-b4*`/`pcap-baseline` 等入口需要从各栈 `cmd/main` 迁到 `fieldbus_core` provider harness 交付件；协议包本身不为这次迁移付依赖成本。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| MoonECAT harness | `fieldbus_core/moonecat_master_harness/harness.mbt` | 已有 `moonecat_minimal_master_harness()` 与 `moonecat_lockwire_session_bindings()`，能登记 `@hal.Nic`、`@hal.ZeroCopyNic`、`@hal.Clock` 到 Lockwire native session / FramePool / clock 的 provider wrapper 需求。 | 采纳并扩展 | 缺口不是底层 session binding，而是 `list-if`、`scan`、`run`、`run-zc` 等 live CLI ownership 没有在 provider seam 显式登记。 |
| MoonECAT CLI | `MoonECAT/cmd/main/discovery_commands.mbt` | `list-if` native backend 已输出 `moved-to-provider-harness`，help 说明 live native commands moved to provider-owned Lockwire session harnesses。 | 采纳为参考 | 子仓库保持本地参考资产，本轮不修改；父仓库 harness 需要把这些 live entry 的交付形状固化成可测描述。 |
| PROFINET harness | `fieldbus_core/profinet_master_harness/harness.mbt` | 已有 DCP/helper/RT+pcap/root facade handoff 表，覆盖 `rpc-b4*`、`pcap-baseline` 等 live CLI。 | 采纳并补字段 | 现有表已迁移 ownership，但缺少统一的 `capability` 与 `manual_evidence_slot` 字段，难以作为后续实机证据包入口。 |
| PROFINET CLI | `profinet_master/cmd/main/*.mbt` | live 命令默认输出 provider harness handoff，`lockwire_dependency_in_profinet=false`、`live_open_attempted=false`。 | 采纳为参考 | 证明协议栈 CLI 可以保留 no-live handoff，而真实 live open 由 provider harness 承接。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| MoonECAT live CLI ownership | `MoonEcatLiveCommandHandoff` | `fieldbus_core/moonecat_master_harness` | 将 `list-if`、`scan`、`validate`、`run`、`run-zc`、`read-sii`、`state`、`diagnosis`、`od`、`startup-trace` 从协议栈 CLI 语义映射到 provider harness 交付件。 |
| PROFINET handoff evidence slot | `capability` / `manual_evidence_slot` | `ProfinetLiveCommandHandoff` | 让 `rpc-b4*`、`pcap-baseline`、DCP/root facade handoff 不只是字符串列表，而能成为后续 manifest/report 的证据槽索引。 |
| 零依赖边界 | `lockwire_dependency_in_* = false` 与 import audit | harness report / tests / `rg` | 保持 D1 的对称边界：`lockwire` 不认识协议栈，协议栈不依赖 `lockwire`，组合只发生在 `fieldbus_core`。 |
| no-live 默认 | `live_open_default_allowed=false` | handoff/report/tests | 防止登记 live command 时误声称已打开 NIC 或已完成 pcap/tshark/设备 evidence。 |

## 风险与开放问题
- 本轮只补 provider-owned handoff descriptor，不实现 MoonECAT/PROFINET adapter wrapper 的真实 open/send/recv/close。
- `manual_evidence_slot` 是后续实机归档位置，不代表已有 live evidence。
- PROFINET AR 会话语义已由上位机分支托管，本轮只维护底层 I/O ownership 与 handoff 形状。
- `MoonECAT/` 与 `profinet_master/` 是父仓库未跟踪本地参考资产，本轮不把它们纳入父仓库提交。

## 实现目标
- `fieldbus_core/moonecat_master_harness/harness.mbt`：新增 MoonECAT live command handoff 与 ownership report。
- `fieldbus_core/profinet_master_harness/harness.mbt`：为 live handoff 补 `capability` 与 `manual_evidence_slot`。
- `fieldbus_core/*_harness/*_test.mbt`：覆盖 no-live、零依赖、evidence slot 与 provider entry。
- `fieldbus_core/README.mbt.md`：更新 provider harness seam 说明。
- `TASKS.md`：归档 D64，并保留 live NIC/pcap/tshark/设备互操作 blocker。

## 来源
- `TASKS.md`，访问日期 2026-07-02：D64 验收项与 provider harness seam 裁决。
- `fieldbus_core/moonecat_master_harness/harness.mbt`，访问日期 2026-07-02：MoonECAT session binding 现状。
- `fieldbus_core/profinet_master_harness/harness.mbt`，访问日期 2026-07-02：PROFINET live command handoff 现状。
- `MoonECAT/cmd/main/discovery_commands.mbt`，访问日期 2026-07-02：MoonECAT native CLI no-live handoff 参考。
- `profinet_master/cmd/main/*.mbt`、`profinet_master/scan_native.mbt`，访问日期 2026-07-02：PROFINET CLI/root facade no-live handoff 参考。
