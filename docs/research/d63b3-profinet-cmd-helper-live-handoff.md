# D63B3 PROFINET CMD Helper Live Handoff 研究

## 范围
- 任务：迁移 `profinet_master/cmd/main` 中 helper live CLI：`rpc-probe`、`snmp-get`、`lldp-capture`、`dhcp-discover-live`、`alarm-listen`。
- 运行阶段：Endpoint Mapper/UDP probe、SNMP UDP helper、LLDP raw Ethernet helper、DHCP UDP/raw helper、alarm path raw Ethernet listener。
- 证据类别：本地代码审计；不包含实机、pcap、tshark、真实设备或 AR 会话证据。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `TASKS.md` | `D63B3-PROFINET-CMD-HELPER-LIVE-HANDOFF` | 要求 `rpc-probe`、`dhcp-discover-live`、`lldp-capture`、`alarm-listen` 不再由 `cmd/main` 直接 import/use `ffi/udpnet` 或 `ffi/rawnet`。 | 采纳并扩展 | 审计发现 `snmp-get` 也直接打开 `@udpnet.UdpSocket`，应一并迁移。 |
| `profinet_master/cmd/main/main.mbt` | `run_rpc_probe` / `rpc_probe_endpoint` | `rpc-probe` 解析 IP/port/timeout 后直接打开 `@udpnet.UdpSocket`。 | 拒绝继续作为 CLI live path | helper UDP live I/O 应迁到 provider harness seam。 |
| `profinet_master/cmd/main/live_misc.mbt` | `run_snmp_get`、`run_lldp_capture`、`run_dhcp_discover_live` | `snmp-get` 直接打开 UDP；`lldp-capture` 直接打开 raw socket；`dhcp-discover-live` 读取 interface MAC 并打开 raw/UDP。 | 拒绝继续作为 CLI live path | 这些是底层 I/O helper，不应由协议栈 CLI 直接执行。 |
| `profinet_master/cmd/main/alarm_live.mbt` | `run_alarm_listen` | 打开 raw socket 监听 PROFINET alarm frame，可选发送 ACK。 | 拒绝继续作为 CLI live path | alarm raw I/O 需要 provider harness/Lockwire 负责 evidence 和授权。 |
| `profinet_master/cmd/main/pcap_baseline.mbt` | `run_baseline_scenario` | `pcap-baseline` 的 `snmp` / `lldp` scenario 复用 `snmp_get_endpoint` 与 `lldp_capture_endpoint`。 | 本轮保留 | D63B4 专门处理 `pcap-baseline` recording/live baseline；本轮不越界删除 endpoint 函数。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| helper live CLI handoff | `provider_harness_helper_handoff_text()` | `profinet_master/cmd/main` package-private helper | 让合法参数分支输出 command、stage、legacy surface 与参数摘要，不打开旧 FFI。 |
| provider handoff catalog | `profinet_helper_live_command_handoffs()` | `fieldbus_core/profinet_master_harness` | 父仓库记录 helper live command surface，保持协议栈零 Lockwire 依赖。 |
| AR 会话边界 | `rpc-probe` 只作为 UDP endpoint helper | 研究记录与 TASKS | 用户已说明 PROFINET AR 会话在另一分支由上位机托管，本轮不展开 AR Connect/RT。 |

## 风险与开放问题
- `cmd/main/moon.pkg` 仍保留 `ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump` import，因为 D63B4 的 `rpc-b4*` 与 `pcap-baseline` 尚未迁移。
- `live_misc.mbt` 中 `snmp_get_endpoint`、`lldp_capture_endpoint` 仍被 `pcap_baseline.mbt` 使用；删除旧 FFI 包必须等待 D63B4/D63D。
- 本轮输出 handoff，不提供真实 helper live evidence。

## 实现目标
- `profinet_master/cmd/main/main.mbt`：迁移 `rpc-probe` 为 helper handoff。
- `profinet_master/cmd/main/live_misc.mbt`：迁移 `snmp-get`、`lldp-capture`、`dhcp-discover-live` 的 CLI live 分支为 helper handoff。
- `profinet_master/cmd/main/alarm_live.mbt`：迁移 `alarm-listen` 的 CLI live 分支为 helper handoff。
- `profinet_master/cmd/main/handoff_wbtest.mbt`：覆盖 helper handoff 字段和参数摘要。
- `fieldbus_core/profinet_master_harness/harness.mbt` / `harness_test.mbt`：登记 helper live command handoff descriptor。

## 来源
- `TASKS.md`，访问日期 2026-07-02：D63B3 验收边界。
- `profinet_master/cmd/main/main.mbt`，访问日期 2026-07-02：`rpc-probe` dispatch 与 help surface。
- `profinet_master/cmd/main/live_misc.mbt`，访问日期 2026-07-02：SNMP、LLDP、DHCP helper live path。
- `profinet_master/cmd/main/alarm_live.mbt`，访问日期 2026-07-02：alarm listener live path。
- `profinet_master/cmd/main/pcap_baseline.mbt`，访问日期 2026-07-02：D63B4 仍复用 helper endpoint。

## 实施结果
- `fieldbus_core/profinet_master_harness` 新增 `profinet_helper_live_command_handoffs()`，登记 `rpc-probe`、`snmp-get`、`lldp-capture`、`dhcp-discover-live`、`alarm-listen` 五个 helper live command，全部 `live_open_default_allowed=false` 且 `lockwire_dependency_in_profinet=false`。
- `profinet_master/cmd/main` 的五个 helper CLI 合法参数分支改为输出 provider harness handoff，字段包含 `provider_harness_entry=profinet_helper_live_command_handoffs`、`legacy_surface`、参数摘要和 `live_open_attempted=false`。
- 删除不再被其他路径使用的 `rpc_probe_endpoint`、`dhcp_discover_endpoint`、`alarm_listen_endpoint` 及 DHCP command import；`snmp_get_endpoint` 与 `lldp_capture_endpoint` 仍由 `pcap_baseline.mbt` 复用，留给 D63B4。
- 本轮不打开 NIC，不声称 SNMP、LLDP、DHCP、alarm 或 Endpoint Mapper helper live evidence；PROFINET AR 会话后续不在本分支展开。
