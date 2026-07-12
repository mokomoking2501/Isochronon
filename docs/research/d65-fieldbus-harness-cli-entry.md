# D65 fieldbus harness CLI entry 研究

## 范围

- 来源：用户裁决协议栈迁移面应保持很窄，MoonECAT protocol/runtime 与 `profinet_master` sans-I/O 协议包保持零 `lockwire` 依赖；组合只发生在 `fieldbus_core` provider harness seam。
- 目标：把 D64 的 provider harness handoff inventory 推进成一个可运行的 `fieldbus_core/cmd/main` no-live 入口，用来列出 MoonECAT 与 PROFINET live CLI handoff，而不是让各协议栈 `cmd/main` 继续拥有底层 FFI 调度。
- 非目标：不打开 NIC，不执行 `list-if`/`scan`/`rpc-b4`/`pcap-baseline`，不导入 MoonECAT 或 `profinet_master` 协议实现，不声称 pcap/tshark、设备互操作、认证或 AR 会话证据。

## 现有实现综述

| 来源 | 现状 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- |
| `fieldbus_core/moonecat_master_harness/harness.mbt` | 已登记 `moonecat_live_command_handoffs()` 与 `MoonEcatLiveCommandOwnershipReport`。 | 采纳 | 可直接作为 CLI 输出来源，避免重新枚举 MoonECAT 命令。 |
| `fieldbus_core/profinet_master_harness/harness.mbt` | 已登记 DCP/helper/RT+pcap/root facade handoff 与 Lockwire I/O binding report。 | 采纳 | 可覆盖 `rpc-b4*`、`pcap-baseline` 和 root facade native scan/GSD handoff。 |
| `lockwire/cmd/main` | 已有 MoonBit `is-main` CLI 包惯例。 | 部分采纳 | 复用简单命令分发形状，但不把 provider handoff 加回 Lockwire CLI。 |
| `MoonECAT/cmd/main`、`profinet_master/cmd/main` | 仍是各协议栈历史 CLI 面。 | 拒绝作为新入口 | 这些包不应成为 Lockwire 底层 driver 的 ownership 位置；后续只保留 no-live handoff 或纯协议/fixture 命令。 |

## 抽象与接口提案

| 接口 | 位置 | 语义 |
| --- | --- | --- |
| `provider_handoff_lines(provider)` | `fieldbus_core/cmd/main` | 生成稳定文本行，供人工和脚本审查 provider handoff inventory。 |
| `harness-handoffs --provider all|moonecat|profinet` | `fieldbus_core/cmd/main` CLI | 只输出 handoff 摘要和每个命令的 capability、binding、manual evidence slot、harness entry。 |
| no-live boundary | CLI 输出首行 | 显式显示 `live_default_open_allowed_count=0`、`lockwire_dependency_count=0`、`live_evidence_present=false`。 |

## 实现目标

- 新增 `mokomoking2501/fieldbus_core/cmd/main`，只 import `fieldbus_core/*_harness` 与 `moonbitlang/core/env`。
- 测试覆盖默认 provider 列表、no-live 边界字段和未知 provider 拒绝。
- README 与 `TASKS.md` 回填：D65 只证明可运行 no-live harness entry，不证明真实网卡或协议栈 live evidence。

## 开放问题

- 后续若要真正执行 live 命令，应新建 guarded runner，复用 Lockwire native evidence bundle 和 provider wrapper，而不是在 D65 CLI 中直接打开 NIC。
