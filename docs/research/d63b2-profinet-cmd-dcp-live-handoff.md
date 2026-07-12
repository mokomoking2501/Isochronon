# D63B2 PROFINET CMD DCP Live Handoff 研究

## 范围
- 任务：迁移 `profinet_master/cmd/main` 中 DCP live CLI：`scan --iface`、`get --iface`、`set-name --iface`、`set-ip --iface`、`observe-set-* --iface` 与 `validate-device --iface/--set-*`。
- 运行阶段：DCP live raw Ethernet；设备扫描、Get/Set、observe 与 GSD validation 的 live 入口。
- 证据类别：本地代码审计；不包含实机、pcap、tshark 或真实设备证据。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `TASKS.md` | `D63B2-PROFINET-CMD-DCP-LIVE-HANDOFF` | 要求 DCP live CLI 不再直接通过根 facade 或 `ffi/rawnet` 打开 raw socket，改为 provider harness handoff/entry shape。 | 采纳 | 这是本轮验收边界。 |
| `profinet_master/cmd/main/main.mbt` | `run_get`、`run_set_name`、`run_set_ip`、`run_observe_set_name`、`run_observe_set_ip`、`run_scan`、`run_validate_device` | 带 `--iface` 的分支会调用 `@lib.live_*`、`@lib.scan_dcp_devices_text`、`@lib.validate_*live*` 或 `@lib.validate_scanned_devices_*`，再由根 facade 进入 native rawnet。 | 拒绝继续保留在 `cmd/main` | 这些入口属于 live I/O，迁移目标是由 `fieldbus_core/profinet_master_harness` 交付。 |
| `profinet_master/cmd/main/main.mbt` | `run_get`、`run_set_name`、`run_set_ip` 的无 `--iface` 分支；`scan --fixture/--fixtures`；`validate-device --fixture` | 仅做 encode、fixture parse 或 GSD fixture validation，不打开 NIC。 | 采纳并保留 | D63B2 只迁移 live path，离线路径不应回归。 |
| `fieldbus_core/profinet_master_harness/harness.mbt` | `profinet_lockwire_io_bindings()` | 已登记 `profinet.rawnet.*.to_lockwire_session`、`profinet.rawnet.interface_listing.to_lockwire_listing` 与 live 默认关闭边界。 | 采纳 | CLI handoff 应指向同一 provider harness seam，而不是让协议栈 import Lockwire。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| DCP live CLI 迁移 | `provider_harness_dcp_handoff_text()` | `profinet_master/cmd/main` 私有 helper | 子仓库保持零 `mokomoking2501/lockwire` 依赖，同时让用户看到应迁入的 harness 入口、legacy surface 与参数摘要。 |
| provider 交付件 | `profinet_dcp_live_command_handoffs()` | `fieldbus_core/profinet_master_harness` | 父仓库记录 DCP live command surface，Lockwire 只消费 descriptor，不认识具体协议栈命令实现。 |
| live evidence | `live_open_attempted=false`、`live_evidence_present=false` | CLI 输出、harness descriptor、`TASKS.md` | 本轮只证明迁移边界，不做 NIC open 或 DCP scan 实机声明。 |

## 风险与开放问题
- `cmd/main/moon.pkg` 仍保留 `ffi/rawnet` import，因为 D63B3/D63B4 的 helper、RT 与 pcap 命令尚未迁移。
- 根 facade `scan_native.mbt`、`gsd_native.mbt` 仍会留给 D63C 处理。
- 真实 DCP scan/get/set 的 harness executable 入口尚未实现；本轮只把协议栈 CLI 的 live 分支改为 handoff。

## 实现目标
- `profinet_master/cmd/main/main.mbt`：把 DCP `--iface` live 分支改为 provider harness handoff 输出，保留参数解析和离线路径。
- `profinet_master/cmd/main/handoff_wbtest.mbt`：覆盖 DCP handoff 字段与 legacy surface。
- `fieldbus_core/profinet_master_harness/harness.mbt`：登记 DCP live command handoff descriptor。
- `fieldbus_core/profinet_master_harness/harness_test.mbt`：覆盖 descriptor 数量、stage、live default gate 与 protocol import boundary。

## 来源
- `TASKS.md`，访问日期 2026-07-02：D63B2 验收边界。
- `profinet_master/cmd/main/main.mbt`，访问日期 2026-07-02：DCP live CLI 与离线 CLI 现状。
- `fieldbus_core/profinet_master_harness/harness.mbt`，访问日期 2026-07-02：provider harness binding descriptor 现状。

## 实施结果
- `fieldbus_core/profinet_master_harness` 新增 `ProfinetLiveCommandHandoff` 与 `profinet_dcp_live_command_handoffs()`，登记 7 个 DCP live CLI surface，全部 `live_open_default_allowed=false` 且 `lockwire_dependency_in_profinet=false`。
- `profinet_master/cmd/main` 的 `scan --iface`、`get --iface`、`set-name --iface`、`set-ip --iface`、`observe-set-* --iface`、`validate-device --iface/--set-*` 合法参数分支改为输出 provider harness handoff，字段包含 `provider_harness_entry=profinet_dcp_live_command_handoffs`、`protocol_stage=DCP` 与 `live_open_attempted=false`。
- `scan --fixture/--fixtures`、无 `--iface` 的 DCP encode 命令和 `validate-device --fixture` 保持离线路径；本轮不打开 NIC，不声称 DCP live scan/get/set evidence。
